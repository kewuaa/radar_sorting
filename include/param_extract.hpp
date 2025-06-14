#pragma once
#ifndef _PARAM_EXTRACT_HPP_
#define _PARAM_EXTRACT_HPP_
#include "radar_sorting_export.hpp"
#include "config.hpp"
#include "types.hpp"

namespace radar_sorting::param_extract {
    using namespace radar_sorting::config;

    RADAR_SORTING_EXPORT EDW run(
        const PDWStreamView& stream,
        const ParamExtractConfig& config,
        const EDWLibItem* used_edw
    );
}
#endif
