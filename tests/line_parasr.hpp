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
        .TOA = values[0] / 1e3,
        .DOA = values[2],
        .RF = values[3],
        .PW = values[4],
        .PA = values[5],
        .ID = (uint64_t)values[1]
    };
}
