#pragma once
#ifndef _TYPES_HPP_
#define _TYPES_HPP_
#include <vector>
#include <cstdint>

#include "data_view.hpp"


namespace radar_sorting {
    struct PDW {
        double toa;
        double doa;
        double rf;
        double pw;
        double pa;
        uint64_t id;
    };

    using PDWStreamView = DataView<PDW>;
    using PDWStream = PDWStreamView::BaseType;

    struct EDW {
        struct Detail {
            double min, mean, max;
            std::vector<double> list;

            Detail() = default;
            Detail(double min, double mean, double max, std::vector<double>&& list);
            Detail(Detail&& other);
            Detail& operator=(Detail&& other);
        };

        Detail pri, rf, pw;
        double doa, pa;
        size_t used_pdw_num;
        std::vector<uint64_t> id_list;

        EDW() = default;
        EDW(
            Detail&& pri,
            Detail&& rf,
            Detail&& pw,
            double doa,
            double pa,
            size_t used_pdw_num,
            std::vector<uint64_t>&& id_list
        );
        EDW(EDW&& other);
        EDW& operator=(EDW&& other);
    };

    struct EDWLibItem {
        std::vector<double> pri, rf, pw;

        EDWLibItem() = default;
        EDWLibItem(EDWLibItem&& other);
        EDWLibItem& operator=(EDWLibItem&& other);
    };

    using EDWLib = std::vector<EDWLibItem>;
}
#endif
