#include <cstring>

#include "kdepp/kde.h"
#include "clustering/dbscan.h"

#include "param_extract.hpp"
#include "utils.hpp"


namespace radar_sorting::param_extract {
    using namespace radar_sorting::config;

    Detail extract_centers(const std::vector<double>& array, const ExtractCentersConfig& config) {
        NDArray<double, 2> data({array.size(), 1});
        std::memcpy(data.data(), array.data(), sizeof(double) * array.size());
        DBSCAN<double> dbscan(data, config.dbscan.eps, config.dbscan.min_samples);
        dbscan.run();
        if (dbscan.nClusters() < 1 || (int)dbscan.nClusters() > config.max_cluster_num) {
            double s = 0.;
            double min = array[0];
            double max = array[0];
            for (auto v : array) {
                s += v;
                if (v < min) {
                    min = v;
                }
                if (v > max) {
                    max = v;
                }
            }
            return {min, s / array.size(), max, {}};
        }
        std::vector<double> centers;
        std::vector<int> count;
        double sum = 0.;
        int size = array.size();
        centers.resize(dbscan.nClusters(), 0.);
        count.resize(dbscan.nClusters(), 0);
        for (size_t i = 0; i < array.size(); i++) {
            int label = dbscan.labels()[i];
            if (label < 0) {
                size -= 1;
                continue;
            }
            sum += array[i];
            centers[label] += array[i];
            count[label] += 1;
        }
        for (size_t i = 0; i < centers.size(); i++) {
            centers[i] /= count[i];
        }
        auto min_max = std::minmax_element(centers.begin(), centers.end());
        return {
            .min = *min_max.first,
            .mean = sum / size,
            .max = *min_max.second,
            .list = std::move(centers)
        };
    }

    Detail extract_pri(std::vector<double> toa, ExtractPRIConfig config) {
        if (toa.empty()) {
            throw std::runtime_error("empty toa");
        }
        if (toa.size() < 2) {
            return {};
        }
        auto dtoa = diff(toa);
        std::vector<double> dtoa_;
        if ((int)dtoa.size() > config.rmoutliers_threshold) {
            dtoa_ = rmoutliers(dtoa);
        } else {
            dtoa_.reserve(dtoa.size());
            for (auto v : dtoa) {
                if (v > config.min_pri && v < config.max_pri) {
                    dtoa_.push_back(v);
                }
            }
        }
        if (dtoa_.empty()) {
            double s = 0.;
            double min = dtoa[0];
            double max = dtoa[0];
            for (auto v : dtoa) {
                s += v;
                if (v < min) {
                    min = v;
                }
                if (v > max) {
                    max = v;
                }
            }
            return {
                .min = min,
                .mean = s / dtoa.size(),
                .max = max,
                .list = std::move(dtoa),
            };
        }
        dtoa_ = rmoutliers(dtoa_);
        auto min_max = std::minmax_element(dtoa_.begin(), dtoa_.end());
        auto ptp = *min_max.second - *min_max.first;
        if (ptp < config.ptp_threshold) {
            std::sort(dtoa_.begin(), dtoa_.end());
            auto mean = center(dtoa_);
            return {mean, mean, mean, {mean}};
        }
        ptp = (double)hist_ptp(dtoa_);
        if (ptp / dtoa_.size() < config.hist_ptp_threshold) {
            auto mean = (*min_max.first + *min_max.second) / 2.;
            return {
                .min = *min_max.first,
                .mean = mean,
                .max = *min_max.second,
                .list = {}
            };
        }
        return extract_centers(dtoa_, config.extract_centers);
    }

    Detail extract_rf(const std::vector<double>& rf, const ExtractRFConfig& config) {
        if (rf.empty()) {
            throw std::runtime_error("empty rf");
        }
        if (rf.size() < 2) {
            auto v = rf[0];
            return {v, v, v, {v}};
        }
        std::vector<double> rf_;
        if ((int)rf.size() > config.rmoutliers_threshold) {
            rf_ = rmoutliers(rf);
            if (rf_.empty()) {
                double s = 0.;
                double min = rf[0];
                double max = rf[0];
                for (auto v : rf) {
                    s += v;
                    if (v < min) {
                        min = v;
                    }
                    if (v > max) {
                        max = v;
                    }
                }
                return {min, s / rf.size(), max, rf};
            }
        } else {
            rf_ = rf;
        }
        auto min_max = std::minmax_element(rf_.begin(), rf_.end());
        auto min = *min_max.first;
        auto max = *min_max.second;
        auto ptp = max - min;
        if (ptp < config.ptp_threshold) {
            auto sum = std::accumulate(rf_.begin(), rf_.end(), 0.);
            auto mean = sum / rf_.size();
            return {mean, mean, mean, {mean}};
        }
        // normalize
        auto rf_norm = rmoutliers(rf_);
        min_max = std::minmax_element(rf_norm.begin(), rf_norm.end());
        min = *min_max.first;
        max = *min_max.second;
        ptp = max - min;
        std::for_each(
            rf_norm.begin(),
            rf_norm.end(),
            [min, ptp](auto& v) {
                v = (v - min) / ptp;
            }
        );
        kdepp::Kde1d_d kde(rf_norm);
        double max_pdf = 0.;
        for (double point = 0.01; point < 1; point += 0.01) {
            auto pdf = kde.eval(point);
            if (pdf > max_pdf) {
                max_pdf = pdf;
            }
        }
        if (max_pdf > config.ptp_threshold) {
            auto mean = (min + max) / 2.;
            return {min, mean, max, {}};
        }
        return extract_centers(rf_, config.extract_centers);
    }

    Detail extract_pw(const std::vector<double>& pw, const ExtractPWConfig& config) {
        if (pw.empty()) {
            throw std::runtime_error("empty pw");
        }
        if (pw.size() < 2) {
            auto v = pw[0];
            return {v, v, v, {v}};
        }
        std::vector<double> pw_;
        if ((int)pw.size() > config.rmoutliers_threshold) {
            pw_ = rmoutliers(pw);
            if (pw_.empty()) {
                double s = 0.;
                double min = pw[0];
                double max = pw[0];
                for (auto v : pw) {
                    s += v;
                    if (v < min) {
                        min = v;
                    }
                    if (v > max) {
                        max = v;
                    }
                }
                return { min, s / pw.size(), max, pw };
            }
        } else {
            pw_ = pw;
        }
        auto min_max = std::minmax_element(pw_.begin(), pw_.end());
        auto min = *min_max.first;
        auto max = *min_max.second;
        auto ptp = max - min;
        if (ptp < config.ptp_threshold) {
            auto sum = std::accumulate(pw_.begin(), pw_.end(), 0.);
            auto mean = sum / pw_.size();
            return {mean, mean, mean, {mean}};
        }
        return extract_centers(pw_, config.extract_centers);
    }

    EDW run(const PDWStreamRef& stream, const ParamExtractConfig& config) {
        if (stream.empty()) {
            throw std::runtime_error("empty PDW stream");
        }
        std::vector<double> toa, doa, rf, pw;
        std::vector<uint64_t> id_list;
        toa.reserve(stream.size());
        doa.reserve(stream.size());
        rf.reserve(stream.size());
        pw.reserve(stream.size());
        id_list.reserve(stream.size());
        double pa_sum = 0.;
        double base_doa = stream[0]->doa;
        double doa_offset = 0.;
        for (size_t i = 0; i < stream.size(); i++) {
            toa.push_back(stream[i]->toa);
            doa.push_back(stream[i]->doa);
            rf.push_back(stream[i]->rf);
            pw.push_back(stream[i]->pw);
            id_list.push_back(stream[i]->id);
            pa_sum += stream[i]->pa;
            auto offset = stream[i]->doa - base_doa;
            if (offset > 180.) {
                offset -= 360.;
            } else if (offset < -180.) {
                offset += 360.;
            }
            doa_offset += offset;
        }
        auto doa_mean = base_doa + doa_offset / stream.size();
        if (doa_mean > 360.) {
            doa_mean -= 360.;
        } else if (doa_mean < 0.) {
            doa_mean += 360.;
        }
        return {
            .pri = extract_pri(toa, config.pri),
            .rf = extract_rf(rf, config.rf),
            .pw = extract_pw(pw, config.pw),
            .doa = doa_mean,
            .pa = pa_sum / stream.size(),
            .used_pdw_num = stream.size(),
            .id_list = std::move(id_list)
        };
    }
}
