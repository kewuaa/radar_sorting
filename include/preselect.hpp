#pragma once
#ifndef _PRESELECT_HPP_
#define _PRESELECT_HPP_
#include <vector>

#include "visibility_define.hpp"
#include "types.hpp"
#include "config.hpp"


namespace radar_sorting::preselect {
    DLL_EXPORT int run(
        const PDWStream& stream,
        std::vector<int>& labels,
        const EDWLib& edw_lib,
        const config::PreselectConfig& config
    );
}
#endif
