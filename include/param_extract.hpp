#pragma once
#ifndef _PARAM_EXTRACT_HPP_
#define _PARAM_EXTRACT_HPP_
#include "config.hpp"
#include "types.hpp"

namespace radar_sorting::param_extract {
    using namespace radar_sorting::config;

    EDW run(
        const PDWStreamRef& stream,
        const ParamExtractConfig& config
    );
}
#endif
