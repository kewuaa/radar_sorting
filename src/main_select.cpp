#include <algorithm>
#include <cmath>

#include "clustering/dbscan.h"

#include "utils.hpp"
#include "main_select.hpp"
#include "pulse_correlation.hpp"


namespace radar_sorting::main_select {
    std::vector<std::vector<int>> merge_clusters(const PDWStreamRef& stream, DBSCAN<double>& dbscan) {
        std::vector<int> count;
        std::vector<double> rf;
        std::vector<double> doa;
        std::vector<std::vector<int>> index;
        count.resize(dbscan.nClusters() + 1, 0);
        rf.resize(count.size(), 0.);
        doa.resize(count.size(), 0.);
        index.resize(count.size());
        std::vector<int> labels;
        {
            labels.reserve(stream.size());
            for (auto& label : dbscan.labels()) {
                labels.push_back(static_cast<int>(label));
            }
        }
        for (size_t i = 0; i < labels.size(); i++) {
            if (labels[i] < 0) {
                count.back() += 1;
                rf.back() += stream[i]->RF;
                doa.back() += stream[i]->DOA;
                index.back().push_back(i);
                continue;
            }
            auto label = labels[i];
            count[label] += 1;
            rf[label] += stream[i]->RF;
            doa[label] += stream[i]->DOA;
            index[label].push_back(i);
        }
        for (size_t i = 0; i < count.size() - 1; i++) {
            if (count[i] <= 0) {
                continue;
            }
            for (size_t j = i + 1; j < count.size(); j++) {
                if (count[j] <= 0) {
                    continue;
                }
                auto doa_i = doa[i] / count[i];
                auto doa_j = doa[j] / count[j];
                auto doa_diff = std::abs(doa_i - doa_j);
                auto rf_diff = std::abs(rf[i]/count[i] - rf[j]/count[j]);
                bool merge = false;
                if (doa_diff > 300 && rf_diff < 2000) {
                    doa_diff = doa_i + doa_j - 360;
                    if (doa_diff < 10) {
                        merge = true;
                    }
                } else if (doa_diff < 6 && rf_diff < 200) {
                    merge = true;
                }
                if (merge) {
                    rf[i] += rf[j];
                    doa[i] += doa[j];
                    count[i] += count[j];
                    for (auto idx : index[j]) {
                        labels[idx] = i;
                    }
                    count[j] = 0;
                }
            }
        }
        std::vector<std::vector<int>> res;
        res.resize(index.size());
        for (size_t i = 0; i < count.size(); i++) {
            res.push_back({});
            if (count[i] > 0) {
                res[i].reserve(count[i]);
            }
        }
        for (size_t i = 0; i < labels.size(); i++) {
            res[labels[i]].push_back(i);
        }
        return res;
    }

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
        auto min_max_of_doa = std::minmax_element(
            stream.begin(),
            stream.end(),
            [](const PDW* a, const PDW* b) {
                return a->DOA < b->DOA;
            }
        );
        auto doa_min = (*min_max_of_doa.first)->DOA;
        auto doa_max = (*min_max_of_doa.second)->DOA;
        auto doa_ptp = doa_max - doa_min;
        // create data for dbscan
        NDArray<double, 2> data({stream.size(), 3});
        for (size_t row = 0; row < stream.size(); row++) {
            data[row][0] = (stream[row]->RF - rf_min) / rf_ptp;
            data[row][1] = (stream[row]->PA - pa_min) / pa_ptp;
            data[row][2] = (stream[row]->DOA - doa_min) / doa_ptp;
        }
        // run dbscan clustering
        DBSCAN<double> dbscan(data, config.dbscan.eps, config.dbscan.min_samples);
        dbscan.run();
        // split index by cluster labels
        auto splits = merge_clusters(stream, dbscan);
        // get toa sequance from pdw stream
        std::vector<double> toa;
        toa.reserve(stream.size());
        for (auto& pdw : stream) {
            toa.push_back(pdw->TOA);
        }
        // iterate each cluster
        for (size_t i = 0; i < splits.size(); i++) {
            if (splits[i].empty()) {
                continue;
            }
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
