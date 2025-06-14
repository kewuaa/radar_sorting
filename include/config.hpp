#pragma once
#ifndef _CONFIG_HPP_
#define _CONFIG_HPP_
#define COUNT_VA_ARGS_NUM(...) _COUNT_VA_ARGS_NUM(__VA_ARGS__, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1)
#define _COUNT_VA_ARGS_NUM(_0, _1, _2, _3, _4, _5, _6, _7, _8, _9, COUNT, ...) COUNT
#define CONCAT_IMPL(A, B) A##B
#define CONCAT(A, B) CONCAT_IMPL(A, B)
#define FIELD(...) CONCAT(PAIR, COUNT_VA_ARGS_NUM(__VA_ARGS__)) (__VA_ARGS__)
#define PAIR(T, V) T V
#define PAIR1(P) PAIR P;
#define PAIR2(P, ...) PAIR P;PAIR1(__VA_ARGS__)
#define PAIR3(P, ...) PAIR P;PAIR2(__VA_ARGS__)
#define PAIR4(P, ...) PAIR P;PAIR3(__VA_ARGS__)
#define PAIR5(P, ...) PAIR P;PAIR4(__VA_ARGS__)
#define PAIR6(P, ...) PAIR P;PAIR5(__VA_ARGS__)
#define PAIR7(P, ...) PAIR P;PAIR6(__VA_ARGS__)
#define PAIR8(P, ...) PAIR P;PAIR7(__VA_ARGS__)
#define PAIR9(P, ...) PAIR P;PAIR8(__VA_ARGS__)
#define PAIR10(P, ...) PAIR P;PAIR9(__VA_ARGS__)
#define CODE(...) CONCAT(LINE, COUNT_VA_ARGS_NUM(__VA_ARGS__)) (__VA_ARGS__)
#define LINE(T, V) load<T>(#V, data, V)
#define LINE1(P) LINE P;
#define LINE2(P, ...) LINE P;LINE1(__VA_ARGS__)
#define LINE3(P, ...) LINE P;LINE2(__VA_ARGS__)
#define LINE4(P, ...) LINE P;LINE3(__VA_ARGS__)
#define LINE5(P, ...) LINE P;LINE4(__VA_ARGS__)
#define LINE6(P, ...) LINE P;LINE5(__VA_ARGS__)
#define LINE7(P, ...) LINE P;LINE6(__VA_ARGS__)
#define LINE8(P, ...) LINE P;LINE7(__VA_ARGS__)
#define LINE9(P, ...) LINE P;LINE8(__VA_ARGS__)
#define LINE10(P, ...) LINE P;LINE9(__VA_ARGS__)
#define DEFINE_CONFIG(NAME, ...)                                                \
    struct NAME {                                                               \
        FIELD(__VA_ARGS__)                                                      \
                                                                                \
        void load_from_toml(const toml::table& data) {                          \
            CODE(__VA_ARGS__)                                                   \
        }                                                                       \
    };                                                                          \
    template<>                                                                  \
    inline void load<NAME>(const char *name, const toml::table &data, NAME& v) {\
        if (!data[name].is_table()) {                                           \
            char buf[100];                                                      \
            auto pos = std::sprintf(buf, "load config of `%s` failed", name);   \
            buf[pos] = '\0';                                                    \
            throw std::runtime_error(buf);                                      \
        }                                                                       \
        auto tbl = data[name].as_table();                                       \
        v.load_from_toml(*tbl);                                                 \
    }
#define TOML_HEADER_ONLY 0
#include "radar_sorting_export.hpp"
#include "toml++/toml.hpp"


namespace radar_sorting::config {
    extern bool loaded;

    template<typename T>
    void load(const char* name, const toml::table& data, T& v) {
        auto value = data[name].value<T>();
        if (!value) {
            char buf[100];
            auto pos = std::sprintf(buf, "load `%s` failed", name);
            buf[pos] = '\0';
            throw std::runtime_error(buf);
        }
        v = *value;
    }

    DEFINE_CONFIG(
        PreselectConfig,
        (double, rf_width),
        (double, pw_width),
        (double, threshold),
        (double, pri_toler),
        (int64_t, min_size)
    )

    DEFINE_CONFIG(
        DBSCANConfig,
        (double, eps),
        (int64_t, min_samples)
    )

    DEFINE_CONFIG(
        ExtractCentersConfig,
        (DBSCANConfig, dbscan),
        (int64_t, max_cluster_num)
    )

    DEFINE_CONFIG(
        ExtractPRIConfig,
        (ExtractCentersConfig, extract_centers),
        (int64_t, rmoutliers_threshold),
        (double, min_pri),
        (double, max_pri),
        (double, ptp_threshold),
        (double, hist_ptp_threshold)
    )

    DEFINE_CONFIG(
        ExtractRFConfig,
        (ExtractCentersConfig, extract_centers),
        (int64_t, rmoutliers_threshold),
        (double, ptp_threshold),
        (double, min_pdf),
        (double, max_pdf)
    )

    DEFINE_CONFIG(
        ExtractPWConfig,
        (ExtractCentersConfig, extract_centers),
        (int64_t, rmoutliers_threshold),
        (double, ptp_threshold)
    )

    DEFINE_CONFIG(
        ParamExtractConfig,
        (ExtractPRIConfig, pri),
        (ExtractRFConfig, rf),
        (ExtractPWConfig, pw)
    )

    DEFINE_CONFIG(
        EDWUpdateConfig,
        (int64_t, threshold),
        (double, rf_toler),
        (double, pw_toler),
        (double, pri_toler)
    )

    DEFINE_CONFIG(
        MergeClustersConfig,
        (double, inner_rf_toler),
        (double, edge_rf_toler)
    )

    DEFINE_CONFIG(
        PulseCorrelationConfig,
        (double, min_pri),
        (double, max_pri),
        (double, estimate_toler),
        (int64_t, threshold),
        (double, bin_width),
        (int64_t, combine_width),
        (int64_t, min_chain_length),
        (int64_t, pulse_num_threshold)
    )

    DEFINE_CONFIG(
        MainSelectConfig,
        (DBSCANConfig, dbscan),
        (MergeClustersConfig, merge_clusters),
        (PulseCorrelationConfig, pulse_correlation),
        (int64_t, min_jitter_num)
    )

    DEFINE_CONFIG(
        Config,
        (PreselectConfig, preselect),
        (MainSelectConfig, main_select),
        (ParamExtractConfig, param_extract),
        (EDWUpdateConfig, edw_update)
    )

    RADAR_SORTING_EXPORT const Config& initialize(const std::string_view config_path);
}
#endif
