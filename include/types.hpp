#pragma once
#ifndef _TYPES_HPP_
#define _TYPES_HPP_
#include <vector>
#include <cstdint>


namespace radar_sorting {
    struct PDW {
        double TOA;
        double DOA;
        double RF;
        double PW;
        double PA;
        uint64_t ID;
    };

    using PDWStream = std::vector<PDW>;
    using PDWStreamRef = std::vector<const PDW*>;

    struct Detail {
        double min, mean, max;
        std::vector<double> list;
    };

    struct EDW {
        Detail pri, rf, pw;
        double doa, pa;
        size_t used_pdw_num;
        std::vector<uint64_t> id_list;
    };

    struct EDWLibItem {
        std::vector<double> pri, rf, pw;
    };

    using EDWLib = std::vector<EDWLibItem>;
}
#endif
