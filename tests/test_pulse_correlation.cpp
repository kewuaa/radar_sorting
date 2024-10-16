#include <iostream>
#include <filesystem>
#include <fstream>

#include "pulse_correlation.hpp"
#include "config.hpp"


std::vector<double> read_toa(std::string path) {
    std::ifstream f;
    if (!std::filesystem::exists(path)) {
        throw std::runtime_error("file not found");
    }
    f.open(path);
    double v;
    std::vector<double> toa;
    if (f.is_open()) {
        while (f >> v) {
            toa.push_back(v / 1e3);
        }
    } else {
        throw std::runtime_error("open file failed");
    }
    return toa;
}


int main(int argc, char** argv) {
    using namespace radar_sorting;
    if (argc < 2) {
        throw std::runtime_error("no arguments");
    }
    for (const auto& entry : std::filesystem::directory_iterator(argv[1])) {
        if (entry.is_regular_file()) {
            auto toa = read_toa(entry.path().string());
            std::vector<int> remain_index;
            auto radars = pulse_correlation::run(
                toa,
                remain_index,
                {
                    .min_pri = 0.,
                    .max_pri = 20000.,
                    .estimate_toler = 200.,
                    .threshold = 1000,
                    .bin_width = 1.,
                    .combine_width = 2,
                    .min_chain_length = 4,
                    .pulse_num_threshold = 4
                }
            );
        }
    }
}
