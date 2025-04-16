#include <algorithm>
#include <cmath>

#include <spdlog/spdlog.h>

#include "clustering/dbscan.h"

#include "utils.hpp"
#include "main_select.hpp"
#include "pulse_correlation.hpp"


namespace radar_sorting::main_select {
    void merge_clusters(
        const PDWStreamView& stream,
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
            rf[label] += stream[i].rf;
            doa[label] += stream[i].doa;
            out[label].push_back(i);
        }
        bool changed = false;
        for (size_t label1 = 0; label1 < count.size() - 1; label1++) {
            if (count[label1] <= 0) {
                continue;
            }
            auto doa1 = doa[label1] / count[label1];
            auto rf1 = rf[label1] / count[label1];
            SPDLOG_DEBUG("cluster {} -> (DOA: {}, RF: {})", label1, doa1, rf1);
            for (size_t label2 = label1 + 1; label2 < count.size(); label2++) {
                if (count[label2] <= 0) {
                    continue;
                }
                auto doa2 = doa[label2] / count[label2];
                auto doa_diff = std::abs(doa1 - doa2);
                auto rf2 = rf[label2] / count[label2];
                auto rf_diff = std::abs(rf1 - rf2);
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
                    SPDLOG_DEBUG("cluster(DOA: {}, RF: {}) merge to cluster(DOA: {}, RF: {})", doa2, rf2, doa1, rf1);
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

    std::vector<std::vector<int>> search_clusters(
        const PDWStreamView& stream,
        const DBSCANConfig& dbscan_config,
        const MergeClustersConfig& merge_clusters_config
    ) {
        const auto& base_stream = stream.base();
        auto min_max_of_rf = std::minmax_element(
            base_stream.begin(),
            base_stream.end(),
            [](const PDW& a, const PDW& b) {
                return a.rf < b.rf;
            }
        );
        auto rf_min = (*min_max_of_rf.first).rf;
        auto rf_max = (*min_max_of_rf.second).rf;
        auto rf_ptp = rf_max - rf_min;
        if (rf_ptp < 1e-6) {
            rf_ptp = 1.;
        }
        auto min_max_of_pa = std::minmax_element(
            base_stream.begin(),
            base_stream.end(),
            [](const PDW& a, const PDW& b) {
                return a.pa < b.pa;
            }
        );
        auto pa_min = (*min_max_of_pa.first).pa;
        auto pa_max = (*min_max_of_pa.second).pa;
        auto pa_ptp = pa_max - pa_min;
        if (pa_ptp < 1e-6) {
            pa_ptp = 1.;
        }
        auto min_max_of_doa = std::minmax_element(
            base_stream.begin(),
            base_stream.end(),
            [](const PDW& a, const PDW& b) {
                return a.doa < b.doa;
            }
        );
        auto doa_min = (*min_max_of_doa.first).doa;
        auto doa_max = (*min_max_of_doa.second).doa;
        auto doa_ptp = doa_max - doa_min;
        if (doa_ptp < 1e-6) {
            doa_ptp = 1.;
        }
        // create data for dbscan
        NDArray<double, 2> data({stream.size(), 3});
        for (size_t row = 0; row < stream.size(); row++) {
            data[row][0] = (stream[row].rf - rf_min) / rf_ptp;
            data[row][1] = (stream[row].pa - pa_min) / pa_ptp;
            data[row][2] = (stream[row].doa - doa_min) / doa_ptp;
        }
        // split index by cluster labels
        std::vector<std::vector<int>> clusters;
        {
            // run dbscan clustering
            DBSCAN<double> dbscan{data, dbscan_config.eps, (size_t)dbscan_config.min_samples};
            dbscan.run();
            SPDLOG_DEBUG("DBSCAN to {} cluster", dbscan.nClusters());
            merge_clusters(stream, dbscan, merge_clusters_config, clusters);
        }
        return clusters;
    }

    void run(
        const PDWStreamView& stream,
        std::vector<int>& labels,
        int& label_num,
        const config::MainSelectConfig& config
    ) {
        if (stream.empty()) {
            throw std::runtime_error("empty pdw stream");
        }
        std::vector<std::vector<int>> clusters;
        clusters = search_clusters(
            stream,
            config.dbscan,
            config.merge_clusters
        );
        std::vector<double> toa;
        toa.reserve(stream.size());
        for (size_t i = 0; i < stream.size(); i++) {
            toa.push_back(stream[i].toa);
        }
        // iterate each cluster
        for (auto& cluster : clusters) {
            if (cluster.empty()) {
                continue;
            }
            if ((int)cluster.size() <= config.min_jitter_num) {
                for (auto pulse : cluster) {
                    labels[stream.index()[pulse]] = label_num;
                }
                label_num += 1;
                SPDLOG_INFO("mainselect {}", cluster.size());
                continue;
            }
            // do pulse correlation
            std::vector<int> remain_index;
            auto pulse_stream_list = pulse_correlation::run(
                {toa, cluster},
                remain_index,
                config.pulse_correlation
            );
            // if pulse_stream_list is empty, all remained
            if (pulse_stream_list.empty()) {
                remain_index = std::move(cluster);
            }
            for (auto& pulse_stream : pulse_stream_list) {
                for (auto pulse : pulse_stream) {
                    labels[stream.index()[pulse]] = label_num;
                }
                label_num += 1;
                SPDLOG_INFO("mainselect {}", pulse_stream.size());
            }
            // process remained pulse
            if ((int)remain_index.size() > config.min_jitter_num) {
                std::vector<double> rf;
                rf.reserve(remain_index.size());
                for (auto pulse : remain_index) {
                    rf.push_back(stream[pulse].rf);
                }
                auto if_outlier = cal_outliers_params(rf);
                size_t num = 0;
                for (size_t j = 0; j < remain_index.size(); j++) {
                    if (!if_outlier(rf[j])) {
                        labels[stream.index()[remain_index[j]]] = label_num;
                        num += 1;
                    }
                }
                label_num += 1;
                SPDLOG_INFO("mainselect {}", num);
            }
        }
    }
}
