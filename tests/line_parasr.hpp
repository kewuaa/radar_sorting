#include <sstream>

#include "data_loader.hpp"
using namespace radar_sorting;


inline PDW parse_line(std::string line) {
    std::stringstream s(line);
    std::vector<double> values;
    std::string v;
    while (std::getline(s, v, ' ')) {
        if (v.empty()) {
            continue;
        }
        values.push_back(std::stod(v));
    }
    return PDW {
        .toa = values[0] / 1e3,
        .doa = values[2],
        .rf = values[3],
        .pw = values[4],
        .pa = values[5],
        .id = (uint64_t)values[1]
    };
}
