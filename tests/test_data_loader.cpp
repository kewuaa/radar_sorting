#include "data_loader.hpp"
#include "line_parasr.hpp"
using namespace radar_sorting;


int main(int argc, char** argv) {
    if (argc < 2) {
        throw std::runtime_error("no arguments");
    }
    data::Loader loader(argv[1], true, parse_line);
    auto data = loader.read(1e5);
    if (data.empty()) {
        throw std::runtime_error("load data failed");
    }
}
