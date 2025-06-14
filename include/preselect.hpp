#pragma once
#ifndef _PRESELECT_HPP_
#define _PRESELECT_HPP_
#include <vector>

#include "radar_sorting_export.hpp"
#include "types.hpp"
#include "config.hpp"


namespace radar_sorting::preselect {
    RADAR_SORTING_EXPORT std::vector<const EDWLibItem*> run(
        const PDWStream& stream,
        std::vector<int>& labels,
        const EDWLib& edw_lib,
        const config::PreselectConfig& config
    );
}
#endif
