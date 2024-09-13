#pragma once
#ifndef _RADAR_SORTING_HPP_
#define _RADAR_SORTING_HPP_
#include "visibility_define.hpp"
#include "types.hpp"
#include "config.hpp"
#include "preselect.hpp"
#include "main_select.hpp"
#include "param_extract.hpp"
#include "edw_update.hpp"


namespace radar_sorting {
    using namespace radar_sorting::config;

    DLL_EXPORT std::vector<EDW> run(
        const PDWStream& stream,
        EDWLib& edw_lib,
        const Config& config
    );
}
#endif
