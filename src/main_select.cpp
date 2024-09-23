#include <algorithm>
#include <cmath>

#include "clustering/dbscan.h"

#include "utils.hpp"
#include "main_select.hpp"
#include "pulse_correlation.hpp"


namespace radar_sorting::main_select {
    void run(
        const PDWStreamRef& stream,
        std::vector<int*>& labels,
        int& label_num,
        const config::MainSelectConfig& config
    ) {
        if (stream.empty()) {
            throw std::runtime_error("empty pdw stream");
        }
        auto min_max_of_rf = std::minmax_element(
            stream.begin(),
            stream.end(),
            [](const PDW* a, const PDW* b) {
                return a->RF < b->RF;
            }
        );
        auto rf_min = (*min_max_of_rf.first)->RF;
        auto rf_max = (*min_max_of_rf.second)->RF;
        auto rf_ptp = rf_max - rf_min;
        auto min_max_of_pa = std::minmax_element(
            stream.begin(),
            stream.end(),
            [](const PDW* a, const PDW* b) {
                return a->PA < b->PA;
            }
        );
        auto pa_min = (*min_max_of_pa.first)->PA;
        auto pa_max = (*min_max_of_pa.second)->PA;
        auto pa_ptp = pa_max - pa_min;
        // create data for dbscan
        NDArray<double, 2> data({stream.size(), 4});
        for (size_t row = 0; row < stream.size(); row++) {
            data[row][0] = (stream[row]->RF - rf_min) / rf_ptp;
            data[row][1] = (stream[row]->PA - pa_min) / pa_ptp;
            auto radians = stream[row]->DOA / 180. * M_PI;
            data[row][2] = (std::sin(radians) + 1) / 2.;
            data[row][3] = (std::cos(radians) + 1) / 2.;
        }
        // run dbscan clustering
        DBSCAN<double> dbscan(data, config.dbscan.eps, config.dbscan.min_samples);
        dbscan.run();
        // split index by cluster labels
        auto splits = split_by_labels(dbscan.labels(), dbscan.nClusters());
        // get toa sequance from pdw stream
        std::vector<double> toa;
        toa.reserve(stream.size());
        for (auto& pdw : stream) {
            toa.push_back(pdw->TOA);
        }
        // iterate each cluster
        for (size_t i = 0; i < dbscan.nClusters(); i++) {
            int count = 0;
            // do pulse correlation
            auto pulse_stream_list = pulse_correlation::run(toa, &splits[i], config.pulse_correlation);
            for (auto& pulse_stream : pulse_stream_list) {
                count += pulse_stream.size();
                for (auto pulse : pulse_stream) {
                    *labels[pulse] = label_num;
                }
                label_num += 1;
            }
            // process remain pulse
            int remain_size = splits[i].size() - count;
            if (remain_size > config.min_jitter_num) {
                std::vector<double> remain_part;
                std::vector<int*> cor_label;
                remain_part.reserve(remain_size);
                cor_label.reserve(remain_size);
                for (auto pulse : splits[i]) {
                    if (*labels[pulse] < 0) {
                        remain_part.push_back(stream[pulse]->RF);
                        cor_label.push_back(labels[pulse]);
                    }
                }
                auto res = rmoutliers(remain_part);
                for (auto i : res.first) {
                    *cor_label[i] = label_num;
                }
                label_num += 1;
            }
        }
    }
}
