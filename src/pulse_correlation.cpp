#include <algorithm>
#include <numeric>
#include <stdexcept>
#include <cmath>

#ifdef INCLUDE_FFTW3_API_DIRECTORY
#include "api/fftw3.h"
#else
#include "fftw3.h"
#endif

#include "utils.hpp"
#include "pulse_correlation.hpp"


namespace radar_sorting::pulse_correlation {
    double estimate_t(const std::vector<double>& toa, const std::vector<int>& index) {
        auto pri = diff(toa, index);
        int out_len = pri.size() / 2 + 1;
        auto out = (fftw_complex*)fftw_malloc(pri.size() * sizeof(fftw_complex));
        auto plan = fftw_plan_dft_r2c_1d(pri.size(), pri.data(), out, FFTW_ESTIMATE);
        fftw_execute(plan);
        fftw_destroy_plan(plan);
        double max_ele = 0.;
        int max_i = -1;
        for (int i = 1; i < out_len; i++) {
            auto real = out[i][0];
            auto img = out[i][1];
            auto v = std::pow(real, 2) + std::pow(img, 2);
            if (v > max_ele) {
                max_ele = v;
                max_i = i;
            }
        }
        fftw_free(out);
        if (max_i == 1) {
            return 0.;
        }
        auto t = (double)pri.size() / max_i;
        auto t_num = (double)pri.size() / t;
        return std::accumulate(pri.begin(), pri.begin() + int(t_num * t), 0.) / t_num;
    }

    std::vector<StatBin> cal_stat(
        const std::vector<double>& toa,
        const std::vector<int>* index,
        const std::array<double, 2>& stat_range,
        double bin_width,
        int combine_width
    ) {
        std::unique_ptr<std::vector<int>> index_ptr;
        if (index == nullptr) {
            index_ptr = std::make_unique<std::vector<int>>();
            index_ptr.get()->resize(toa.size());
            std::iota(index_ptr.get()->begin(), index_ptr.get()->end(), 0);
            index = index_ptr.get();
        }
        int bin_num = (stat_range[1] - stat_range[0]) / bin_width + 1;
        std::vector<StatBin> stat;
        stat.resize(bin_num);
        for (auto head = index->rbegin() + 1; head != index->rend(); head++) {
            for (auto tail = index->rbegin(); tail != head; tail++) {
                auto diff = toa[*tail] - toa[*head];
                if (diff > stat_range[1]) {
                    continue;
                } else if (diff < stat_range[0]) {
                    break;
                }
                int index = (int)floor((diff - stat_range[0]) / bin_width);
                int max_offset = std::min(index, combine_width);
                for (int offset = 0; offset < max_offset; offset++) {
                    int i = index - offset;
                    stat[i].emplace_back(
                        *head, *tail
                    );
                }
            }
        }
        return stat;
    }

    bool judge_overlap(const RawPulseStream& stream1, const RawPulseStream& stream2) {
        for (auto& chain1 : stream1) {
            for (auto& chain2 : stream2) {
                if (!(chain1.back() < chain2[0] || chain1[0] > chain2.back())) {
                    return true;
                }
            }
        }
        return false;
    }

    void combine(std::vector<RawPulseStream>& stream_list) {
        if (stream_list.size() < 2) {
            throw std::runtime_error("stream combination need stream_list.len() > 1");
        }
        size_t i = 0;
        while (i < stream_list.size() - 1) {
            RawPulseStream& stream1 = stream_list[i];
            size_t j = i + 1;
            while (j < stream_list.size()) {
                RawPulseStream& stream2 = stream_list[j];
                if (!judge_overlap(stream1, stream2)) {
                    stream1.reserve(stream1.size() + stream2.size());
                    for (auto& chain : stream2) {
                        stream1.push_back(std::move(chain));
                    }
                    std::swap(stream2, stream_list.back());
                    stream_list.pop_back();
                } else {
                    j += 1;
                }
            }
            i += 1;
        }
    }

    std::vector<int> flatten(RawPulseStream& stream) {
        auto res = std::move(stream[0]);
        if (stream.size() > 1) {
            size_t len = 0;
            for (auto& chain : stream) {
                len += chain.size();
            }
            res.reserve(len);
            for (size_t i = 0; i < stream.size(); i++) {
                res.insert(res.end(), stream[i].begin(), stream[i].end());
            }
        }
        return res;
    }

    Model::Model(
        size_t min_chain_length,
        size_t pulse_num_threshold
    ):
        min_chain_length(min_chain_length),
        pulse_num_threshold(pulse_num_threshold)
    {
        //
    }

    Chain Model::search_chain(StatBin& bin, std::vector<bool>& mark) {
        Chain chain;
        std::vector<Pair*> pos;
        while (!bin.empty()) {
            auto cur = bin.rbegin();
            if (mark[cur->head] || mark[cur->tail]) {
                bin.pop_back();
                continue;
            }
            chain.insert(chain.end(), (int*)&*cur, (int*)&*cur + 2);
            pos.push_back(&*cur);
            do {
                cur++;
                if (cur == bin.rend()) {
                    if (chain.size() < min_chain_length) {
                        chain.clear();
                    }
                    break;
                }
                if (cur->head > chain.back()) {
                    if (chain.size() >= min_chain_length) {
                        break;
                    } else {
                        chain.pop_back();
                        cur = bin.rbegin() + (&*bin.rbegin() - pos.back());
                        pos.pop_back();
                        continue;
                    }
                } else if (cur->head == chain.back()) {
                    if (mark[cur->tail]) {
                        continue;
                    }
                    chain.push_back(cur->tail);
                    pos.push_back(&*cur);
                }
            } while (cur != bin.rbegin());
            if (cur == bin.rbegin()) {
                chain.clear();
                bin.pop_back();
            } else {
                break;
            }
        }
        return chain;
    }

    RawPulseStream Model::search_stream(StatBin& bin, std::vector<bool>& mark) {
        RawPulseStream stream;
        size_t len = 0;
        auto mark_backup = mark;
        while (1) {
            auto chain = search_chain(bin, mark);
            if (!chain.empty()) {
                len += chain.size();
                for (auto pulse : chain) {
                    mark[pulse] = true;
                }
                stream.push_back(std::move(chain));
            } else {
                break;
            }
        }
        if (len > pulse_num_threshold) {
            return stream;
        } else {
            mark = mark_backup;
            return {};
        }
    }

    std::optional<RawPulseStream> Model::fit(Stat& stat, std::vector<bool>& mark) {
        std::sort(
            stat.begin(),
            stat.end(),
            [](StatBin& a, StatBin& b) {
                return a.size() < b.size();
            }
        );
        while (!stat.empty()) {
            if (stat.back().size() < min_chain_length) {
                stat.clear();
                break;
            }
            auto raw_stream = search_stream(stat.back(), mark);
            if (!raw_stream.empty()) {
                return raw_stream;
            }
            stat.pop_back();
        }
        return std::nullopt;
    }

    // NOTE: the remain_index is valid only when return list not empty
    std::vector<PulseStream> run(
        const std::vector<double>& toa,
        const std::vector<int>* index,
        std::vector<int>& remain_index,
        const radar_sorting::config::PulseCorrelationConfig& config
    ) {
        std::unique_ptr<std::vector<int>> index_ptr;
        if (index == nullptr) {
            index_ptr = std::make_unique<std::vector<int>>();
            index_ptr.get()->resize(toa.size());
            std::iota(index_ptr.get()->begin(), index_ptr.get()->end(), 0);
            index = index_ptr.get();
        }
        if ((int)index->size() < config.pulse_num_threshold) {
            return {};
        }
        std::array<double, 2> pri_range = {config.min_pri, config.max_pri};
        auto T = estimate_t(toa, *index);
        if (T < pri_range[1]) {
            pri_range[0] = std::max(0., T-config.estimate_toler);
            pri_range[1] = std::min(pri_range[1], T+config.estimate_toler);
        }
        auto stat = cal_stat(
            toa,
            index,
            (int)index->size() < config.threshold ?
                std::array<double, 2>({config.min_pri, config.max_pri}) : pri_range,
            config.bin_width,
            config.combine_width
        );
        Model model(config.min_chain_length, config.pulse_num_threshold);
        std::vector<bool> mark;
        mark.resize(toa.size(), false);
        std::vector<RawPulseStream> stream_list;
        size_t remain_size = index->size();
        remain_index.clear();
        while (1) {
            auto raw_stream = model.fit(stat, mark);
            if (raw_stream) {
                stream_list.push_back(std::move(*raw_stream));
                size_t size = 0;
                for (auto& chain : stream_list.back()) {
                    size += chain.size();
                }
                // calculate remained index
                remain_size -= size;
                if (remain_index.empty()) {
                    remain_index.reserve(remain_size);
                    for (auto i : *index) {
                        if (!mark[i]) {
                            remain_index.push_back(i);
                        }
                    }
                } else {
                    std::vector<int> tmp;
                    tmp.reserve(remain_size);
                    for (auto pulse : remain_index) {
                        if (!mark[pulse]) {
                            tmp.push_back(pulse);
                        }
                    }
                    remain_index = std::move(tmp);
                }
                if ((int)remain_size > config.pulse_num_threshold) {
                    stat = cal_stat(
                        toa,
                        &remain_index,
                        (int)remain_size < config.threshold ?
                            std::array<double, 2>({config.min_pri, config.max_pri}) : pri_range,
                        config.bin_width,
                        config.combine_width
                    );
                } else {
                    break;
                }
            } else {
                break;
            }
        }
        if (stream_list.size() > 1) {
            combine(stream_list);
        }
        std::vector<PulseStream> res;
        res.reserve(stream_list.size());
        for (auto& stream : stream_list) {
            res.push_back(flatten(stream));
        }
        return res;
    }
}
