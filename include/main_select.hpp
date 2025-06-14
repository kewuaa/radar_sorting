#pragma once
#ifndef _MAIN_SELECT_HPP_
#define _MAIN_SELECT_HPP_
#include "radar_sorting_export.hpp"
#include "types.hpp"
#include "config.hpp"


namespace radar_sorting::main_select {
    using namespace radar_sorting::config;

    RADAR_SORTING_EXPORT void run(
        const PDWStreamView& stream,
        std::vector<int>& labels,
        int& label_num,
        const MainSelectConfig& config
    );
}
#endif
