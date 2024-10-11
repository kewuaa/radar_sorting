#pragma once
#ifndef _PULSE_CORRELATION_HPP_
#define _PULSE_CORRELATION_HPP_
#include <array>
#include <vector>
#include <optional>

#include "visibility_define.hpp"
#include "config.hpp"


namespace radar_sorting::pulse_correlation {
    using namespace radar_sorting::config;

    struct Pair {
        int head, tail;
    };
    using StatBin = std::vector<Pair>;
    using Stat = std::vector<StatBin>;
    using Chain = std::vector<int>;
    using RawPulseStream = std::vector<Chain>;
    using PulseStream = std::vector<int>;

    // calculate stat of toa
    std::vector<StatBin> cal_stat(
        const std::vector<double>& toa,
        const std::vector<int>* index,
        const std::array<double, 2>& stat_range,
        double bin_width,
        int combine_width
    );
    void combine(std::vector<RawPulseStream>& stream_list);
    PulseStream flatten(RawPulseStream& raw_stream);
    DLL_EXPORT std::vector<PulseStream> run(
        const std::vector<double>& toa,
        const std::vector<int>* index,
        std::vector<int>& remain_index,
        const PulseCorrelationConfig& config
    );

    // pulse correlation model
    class Model {
        private:
            size_t min_chain_length;
            size_t pulse_num_threshold;
            Chain search_chain(StatBin& bin, std::vector<bool>& mark);
            RawPulseStream search_stream(StatBin& bin, std::vector<bool>& mark);

        public:
            // normal initialize
            Model(size_t min_chain_length, size_t pulse_num_threshold);
            std::optional<RawPulseStream> fit(Stat& stat, std::vector<bool>& mark);
    };
}
#endif
