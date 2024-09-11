#include <stdexcept>

#include "config.hpp"


int main(int argc, const char** argv) {
    if (argc < 2) {
        throw std::runtime_error("no arguments");
    }
    auto config = radar_sorting::config::initialize(argv[1]);
}
