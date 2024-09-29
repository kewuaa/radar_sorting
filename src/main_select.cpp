#include <algorithm>
#include <cmath>
#ifdef DEBUG
#define MAIN_SELECT_PRINT(NUM) std::printf("main select %ld\n", NUM)
#else
#define MAIN_SELECT_PRINT(NUM)
#endif

#include "clustering/dbscan.h"

#include "utils.hpp"
#include "main_select.hpp"
#include "pulse_correlation.hpp"


namespace radar_sorting::main_select {
    void merge_clusters(
        const PDWStreamRef& stream,
        const DBSCAN<double>& dbscan,
        const MergeClustersConfig& config,
        std::vector<std::vector<int>>& out
    ) {
        int cluster_num = dbscan.nClusters();
        std::vector<int> labels;
        {
            labels.reserve(stream.size());
            for (auto& label : dbscan.labels()) {
                auto v = label.load();
                labels.push_back(v < 0 ? cluster_num : v);
            }
        }
        std::vector<int> count;
        std::vector<double> rf;
        std::vector<double> doa;
        count.resize(cluster_num + 1, 0);
        rf.resize(count.size(), 0.);
        doa.resize(count.size(), 0.);
        out.resize(count.size());
        for (size_t i = 0; i < labels.size(); i++) {
            auto label = labels[i];
            count[label] += 1;
            rf[label] += stream[i]->rf;
            doa[label] += stream[i]->doa;
            out[label].push_back(i);
        }
        bool changed = false;
        for (size_t label1 = 0; label1 < count.size() - 1; label1++) {
            if (count[label1] <= 0) {
                continue;
            }
            for (size_t label2 = label1 + 1; label2 < count.size(); label2++) {
                if (count[label2] <= 0) {
                    continue;
                }
                auto doa1 = doa[label1] / count[label1];
                auto doa2 = doa[label2] / count[label2];
                auto doa_diff = std::abs(doa1 - doa2);
                auto rf_diff = std::abs(rf[label1]/count[label1] - rf[label2]/count[label2]);
                bool merge = false;
                if (doa_diff > 300 && rf_diff < config.edge_rf_toler) {
                    doa_diff = doa1 + doa2 - 360;
                    if (doa_diff < 10) {
                        merge = true;
                    }
                } else if (doa_diff < 6 && rf_diff < config.inner_rf_toler) {
                    merge = true;
                }
                if (merge) {
                    changed = true;
                    rf[label1] += rf[label2];
                    doa[label1] += doa[label2];
                    count[label1] += count[label2];
                    for (auto idx : out[label2]) {
                        labels[idx] = label1;
                    }
                    count[label2] = 0;
                }
            }
        }
        if (!changed) {
            return;
        }
        for (size_t i = 0; i < out.size(); i++) {
            if (count[i] > 0) {
                out[i].clear();
                out[i].reserve(count[i]);
            } else {
                out[i].resize(0);
            }
        }
        for (size_t i = 0; i < labels.size(); i++) {
            out[labels[i]].push_back(i);
        }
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
                return a->rf < b->rf;
            }
        );
        auto rf_min = (*min_max_of_rf.first)->rf;
        auto rf_max = (*min_max_of_rf.second)->rf;
        auto rf_ptp = rf_max - rf_min;
        auto min_max_of_pa = std::minmax_element(
            stream.begin(),
            stream.end(),
            [](const PDW* a, const PDW* b) {
                return a->pa < b->pa;
            }
        );
        auto pa_min = (*min_max_of_pa.first)->pa;
        auto pa_max = (*min_max_of_pa.second)->pa;
        auto pa_ptp = pa_max - pa_min;
        auto min_max_of_doa = std::minmax_element(
            stream.begin(),
            stream.end(),
            [](const PDW* a, const PDW* b) {
                return a->doa < b->doa;
            }
        );
        auto doa_min = (*min_max_of_doa.first)->doa;
        auto doa_max = (*min_max_of_doa.second)->doa;
        auto doa_ptp = doa_max - doa_min;
        // create data for dbscan
        NDArray<double, 2> data({stream.size(), 3});
        for (size_t row = 0; row < stream.size(); row++) {
            data[row][0] = (stream[row]->rf - rf_min) / rf_ptp;
            data[row][1] = (stream[row]->pa - pa_min) / pa_ptp;
            data[row][2] = (stream[row]->doa - doa_min) / doa_ptp;
        }
        // split index by cluster labels
        std::vector<std::vector<int>> clusters;
        {
            // run dbscan clustering
            DBSCAN<double> dbscan{data, config.dbscan.eps, (size_t)config.dbscan.min_samples};
            dbscan.run();
            merge_clusters(stream, dbscan, config.merge_clusters, clusters);
        }
        assert(!clusters.empty() && "splits should not be empty");
        // get toa sequance from pdw stream
        std::vector<double> toa;
        toa.reserve(stream.size());
        for (auto& pdw : stream) {
            toa.push_back(pdw->toa);
        }
        // iterate each cluster
        for (size_t i = 0; i < clusters.size(); i++) {
            if (clusters[i].empty()) {
                continue;
            }
            if ((int)clusters[i].size() <= config.min_jitter_num) {
                for (auto pulse : clusters[i]) {
                    *labels[pulse] = label_num;
                }
                label_num += 1;
                MAIN_SELECT_PRINT(clusters[i].size());
                continue;
            }
            int count = 0;
            // do pulse correlation
            auto pulse_stream_list = pulse_correlation::run(toa, &clusters[i], config.pulse_correlation);
            for (auto& pulse_stream : pulse_stream_list) {
                count += pulse_stream.size();
                for (auto pulse : pulse_stream) {
                    *labels[pulse] = label_num;
                }
                label_num += 1;
                MAIN_SELECT_PRINT(pulse_stream.size());
            }
            // process remain pulse
            int remain_size = clusters[i].size() - count;
            if (remain_size > config.min_jitter_num) {
                std::vector<double> remain_part;
                std::vector<int*> cor_label;
                remain_part.reserve(remain_size);
                cor_label.reserve(remain_size);
                for (auto pulse : clusters[i]) {
                    if (*labels[pulse] < 0) {
                        remain_part.push_back(stream[pulse]->rf);
                        cor_label.push_back(labels[pulse]);
                    }
                }
                auto if_outlier = cal_outliers_params(remain_part);
                size_t num = 0;
                for (size_t i = 0; i < remain_part.size(); i++) {
                    if (!if_outlier(remain_part[i])) {
                        *cor_label[i] = label_num;
                        num += 1;
                    }
                }
                label_num += 1;
                MAIN_SELECT_PRINT(num);
            }
        }
    }
}
