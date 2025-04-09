#include <cassert>
#include <cmath>

#include <spdlog/spdlog.h>

#include "utils.hpp"
#include "preselect.hpp"


namespace radar_sorting::preselect {
    using namespace radar_sorting::config;

    bool belong(
        const PDW& pdw,
        const EDWLibItem& edw,
        double rf_width,
        double pw_width
    ) {
        bool rf_satisfy = false;
        for (auto rf : edw.rf) {
            auto diff = std::abs(rf - pdw.rf);
            if (diff < rf_width) {
                rf_satisfy = true;
                break;
            }
        }
        bool pw_satisfy = false;
        for (auto pw : edw.pw) {
            auto diff = std::abs(pw - pdw.pw);
            if (diff < pw_width) {
                pw_satisfy = true;
                break;
            }
        }
        return rf_satisfy && pw_satisfy;
    }

    void mark_stream(
        std::vector<int>& mark,
        const PDWStream& stream,
        const EDWLib& edw_lib,
        int begin,
        int end,
        double rf_width,
        double pw_width
    ) {
        assert(stream.size() == mark.size() && "size of stream and mark must be the same");
        for (int pdw_idx = begin; pdw_idx < end; pdw_idx++) {
            for (size_t edw_idx = 0; edw_idx < edw_lib.size(); edw_idx++) {
                if (belong(stream[pdw_idx], edw_lib[edw_idx], rf_width, pw_width)) {
                    mark[pdw_idx] = edw_idx;
                    break;
                }
            }
        }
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

        std::vector<int> edw_mark;
        edw_mark.resize(stream.size(), -1);
        mark_stream(edw_mark, stream, edw_lib, 0, stream.size(), config.rf_width, config.pw_width);

        std::vector<std::vector<int>> splits;
        splits.resize(edw_lib.size());
        for (size_t i = 0; i < edw_mark.size(); i++) {
            if (edw_mark[i] < 0) {
                continue;
            }
            splits[edw_mark[i]].push_back(i);
        }

        for (size_t i = 0; i < splits.size(); i++) {
            const std::vector<int>& part = splits[i];
            const EDWLibItem& edw = edw_lib[i];
            if ((int)part.size() < config.min_size) {
                continue;
            }
            int count = 0;
            for (size_t j = 1; j < part.size(); j++) {
                double dtoa = stream[part[j]].toa - stream[part[j-1]].toa;
                for (auto pri : edw.pri) {
                    auto diff = std::abs(dtoa - pri);
                    if (diff < config.pri_toler) {
                        count += 1;
                        break;
                    }
                }
            }
            double perc = (double)count / (double)(part.size() - 1);
            if (perc > config.threshold) {
                list_set(labels, part, label_num);
                used_edw[label_num] = &edw;
                label_num += 1;
                SPDLOG_INFO("preselect %ld", part.size());
            } else {
                SPDLOG_DEBUG("skip for percent %lf < %lf", perc, config.threshold);
            }
        }

        used_edw.resize(label_num);
        return used_edw;
    }
}
