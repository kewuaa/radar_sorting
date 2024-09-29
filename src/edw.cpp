#include "types.hpp"


namespace radar_sorting {
    EDW::Detail::Detail(double min, double mean, double max, std::vector<double>&& list):
        min{min}, mean{mean}, max{max},
        list{list} {}

    EDW::Detail::Detail(Detail&& other):
        min{other.min},
        mean{other.mean},
        max{other.max},
        list{std::move(other.list)} {}

    EDW::Detail& EDW::Detail::operator=(Detail&& other) {
        min = other.min;
        mean = other.mean;
        max = other.max;
        list = std::move(other.list);
        return *this;
    }

    EDW::EDW(
        Detail&& pri,
        Detail&& rf,
        Detail&& pw,
        double doa,
        double pa,
        size_t used_pdw_num,
        std::vector<uint64_t>&& id_list
    ):
        pri{std::move(pri)},
        rf{std::move(rf)},
        pw{std::move(pw)},
        doa{doa},
        pa{pa},
        used_pdw_num{used_pdw_num},
        id_list{id_list} {}

    EDW::EDW(EDW&& other):
        pri{std::move(other.pri)},
        rf{std::move(other.rf)},
        pw{std::move(other.pw)},
        doa{other.doa},
        pa{other.pa},
        used_pdw_num{other.used_pdw_num},
        id_list{other.id_list} {}

    EDW& EDW::operator=(EDW&& other) {
        pri = std::move(other.pri);
        rf = std::move(other.rf);
        pw = std::move(other.pw);
        doa = other.doa;
        pa = other.pa;
        id_list = std::move(other.id_list);
        return *this;
    }

    EDWLibItem::EDWLibItem(EDWLibItem&& other):
        pri{other.pri},
        rf{other.rf},
        pw{other.pw} {}

    EDWLibItem& EDWLibItem::operator=(EDWLibItem&& other) {
        pri = std::move(other.pri);
        rf = std::move(other.rf);
        pw = std::move(other.pw);
        return *this;
    }
}
