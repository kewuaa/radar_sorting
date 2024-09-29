#include <cmath>
#include <optional>

#ifdef DEBUG
#include <cstdio>
#else
#include "tiny_thread_pool.hpp"
#endif

#include "utils.hpp"
#include "preselect.hpp"


namespace radar_sorting::preselect {
    using namespace radar_sorting::config;

    std::vector<int> find_satisfy_index(
        const PDWStream& stream,
        const EDWLibItem& edw,
        double rf_width,
        double pw_width
    ) {
        std::vector<int> satisfy_index;
        for (size_t i = 0; i < stream.size(); i++) {
            bool rf_satisfy = false;
            for (auto rf : edw.rf) {
                auto diff = std::abs(rf - stream[i].rf);
                if (diff < rf_width) {
                    rf_satisfy = true;
                    break;
                }
            }
            bool pw_satisfy = false;
            for (auto pw : edw.pw) {
                auto diff = std::abs(pw - stream[i].pw);
                if (diff < pw_width) {
                    pw_satisfy = true;
                    break;
                }
            }
            if (rf_satisfy && pw_satisfy) {
                satisfy_index.push_back(i);
            }
        }
        return satisfy_index;
    }

    std::optional<std::vector<int>> preselect_single_edw(
        const PDWStream& stream,
        const EDWLibItem& edw,
        const PreselectConfig& config
    ) {
        auto index = find_satisfy_index(stream, edw, config.rf_width, config.pw_width);
        if ((int)index.size() < config.min_size) {
            return std::nullopt;
        }
        int count = 0;
        for (size_t i = 1; i < index.size(); i++) {
            double dtoa = stream[index[i]].toa - stream[index[i-1]].toa;
            for (auto pri : edw.pri) {
                auto diff = std::abs(dtoa - pri);
                if (diff < config.pri_toler) {
                    count += 1;
                    break;
                }
            }
        }
        double perc = (double)count / (double)(index.size() - 1);
        if (perc > config.threshold) {
            return std::make_optional(std::move(index));
        }
        return std::nullopt;
    }

    std::vector<const EDWLibItem*> run(
        const PDWStream& stream,
        std::vector<int>& labels,
        const EDWLib& edw_lib,
        const PreselectConfig& config
    ) {
        labels.resize(stream.size(), -1);
        std::vector<const EDWLibItem*> used_edw;
        used_edw.resize(edw_lib.size(), nullptr);
        int label_num = 0;

#ifdef DEBUG
        for (auto& edw : edw_lib) {
            auto index = preselect_single_edw(stream, edw, config);
            if (index) {
                std::printf("preselect %ld\n", index->size());
                list_set(labels, *index, label_num);
                used_edw[label_num] = &edw;
                label_num += 1;
            }
        }
#else
        TinyThreadPool pool{
            std::min(
                (int)edw_lib.size(),
                (int)(std::thread::hardware_concurrency() - 1)
            ),
        };
        std::vector<std::future<void>> futs;
        futs.reserve(edw_lib.size());
        std::mutex lock;
        for (auto& edw : edw_lib) {
            auto fut = pool.submit(
                [&stream, &labels, &config, &edw, &label_num, &used_edw, &lock]() {
                    auto index = preselect_single_edw(stream, edw, config);
                    if (index) {
                        int label;
                        {
                            std::lock_guard<std::mutex> guard{lock};
                            label = label_num;
                            label_num += 1;
                        }
                        used_edw[label] = &edw;
                        list_set(labels, *index, label);
                    }
                }
            );
            futs.push_back(std::move(fut));
        }
        for (auto& fut : futs) {
            fut.get();
        }
#endif
        used_edw.resize(label_num);
        return used_edw;
    }
}
