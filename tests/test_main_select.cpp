#include "config.hpp"
#include "types.hpp"
#include "data_loader.hpp"
#include "main_select.hpp"
#include "line_parasr.hpp"
using namespace radar_sorting;


int main(int argc, char** argv) {
    if (argc < 3) {
        throw std::runtime_error("no enough arguments");
    }
    auto config = config::initialize(argv[1]);
    data::Loader loader(argv[2], true, parse_line);
    auto stream = loader.read(1e5);
    std::vector<int> labels;
    labels.resize(stream.size(), -1);
    int label_num = 0;
    main_select::run({stream}, labels, label_num, config.main_select);
}
