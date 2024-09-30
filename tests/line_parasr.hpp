#include <cassert>
#include <cstdio>

#include "data_loader.hpp"
using namespace radar_sorting;


static std::vector<double> split(const std::string_view str) {
    if (str.empty()) {
        return {};
    }
    std::vector<double> res;
    res.reserve(8);
    int length = (int)str.size();
    const char* pos = str.data();
    while (pos - str.data() < length && *pos != '\r' && *pos != '\n') {
        if (*pos == ' ') {
            pos += 1;
            continue;
        }
        char* end;
        res.push_back(std::strtod(pos, &end));
        pos = end;
    }
    return res;
}


inline PDW parse_line(const std::string_view line) {
    auto values = split(line);
    assert(values.size() > 6);
    return PDW {
        .toa = values[0] / 1e3,
        .doa = values[2],
        .rf = values[3],
        .pw = values[4],
        .pa = values[5],
        .id = (uint64_t)values[1]
    };
}
