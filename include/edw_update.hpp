#pragma once
#ifndef _EDW_UPDATE_HPP_
#define _EDW_UPDATE_HPP_
#include "radar_sorting_export.hpp"
#include "config.hpp"
#include "types.hpp"


namespace radar_sorting::edw_update {
    using namespace radar_sorting::config;

    RADAR_SORTING_EXPORT void run(EDWLib& edw_lib, const EDW& edw, const EDWUpdateConfig& config);
}
#endif
