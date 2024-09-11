#include <future>
#include <cmath>

#include "utils.hpp"
#include "preselect.hpp"


namespace radar_sorting::preselect {
    std::vector<std::vector<int>> search_edw_in(
        const PDWStream& stream,
        const EDWLib& edw_lib,
        double rf_width,
        double pw_width
    ) {
        auto spawn = [rf_width, pw_width, &stream](const EDWLibItem& edw) -> std::vector<int> {
            std::vector<int> satisfy_index;
            for (size_t i = 0; i < stream.size(); i++) {
                bool rf_satisfy = false;
                for (auto rf : edw.rf) {
                    auto diff = std::abs(rf - stream[i].RF);
                    if (diff < rf_width) {
                        rf_satisfy = true;
                        break;
                    }
                }
                bool pw_satisfy = false;
                for (auto pw : edw.pw) {
                    auto diff = std::abs(pw - stream[i].PW);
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
        };
        std::vector<std::future<std::vector<int>>> futs;
        futs.reserve(edw_lib.size());
        for (auto& edw : edw_lib) {
            futs.push_back(std::async(spawn, edw));
        }
        std::vector<std::vector<int>> res;
        res.reserve(futs.size());
        for (auto& fut : futs) {
            res.push_back(fut.get());
        }
        return res;
    }

    std::vector<int> find(
        const PDWStream& stream,
        const EDWLibItem& edw,
        double rf_width,
        double pw_width
    ) {
        std::vector<int> satisfy_index;
        satisfy_index.reserve(stream.size());
        for (size_t i = 0; i < stream.size(); i++) {
            bool rf_satisfy = false;
            for (auto rf : edw.rf) {
                auto diff = std::abs(rf - stream[i].RF);
                if (diff < rf_width) {
                    rf_satisfy = true;
                    break;
                }
            }
            bool pw_satisfy = false;
            for (auto pw : edw.pw) {
                auto diff = std::abs(pw - stream[i].PW);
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

    int run(
        const PDWStream& stream,
        std::vector<int>& labels,
        const EDWLib& edw_lib,
        const config::PreselectConfig& config
    ) {
        labels.resize(stream.size(), -1);
        int label_num = 0;
        int pdw_size = stream.size();
        for (auto& edw : edw_lib) {
            auto index = find(stream, edw, config.rf_width, config.pw_width);
            if ((int)index.size() < config.min_size) {
                continue;
            }
            int count = 0;
            for (size_t i = 1; i < index.size(); i++) {
                double dtoa = stream[index[i]].TOA - stream[index[i-1]].TOA;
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
                list_set(labels, index, label_num);
                label_num += 1;
                pdw_size -= index.size();
                if (pdw_size < config.min_size) {
                    break;
                }
            }
        }
        return label_num;
    }
}
