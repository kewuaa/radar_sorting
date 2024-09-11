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
    data::Loader loader(argv[1], true, parse_line);
    auto config = config::initialize(argv[2]);
    auto stream = loader.read(1e5);
    PDWStreamRef ref;
    ref.reserve(stream.size());
    for (auto& pdw : stream) {
        ref.push_back(&pdw);
    }
    std::vector<int> labels;
    labels.resize(stream.size(), -1);
    std::vector<int*> labels_ref;
    labels_ref.reserve(labels.size());
    for (auto& label : labels) {
        labels_ref.push_back(&label);
    }
    int label_num = 0;
    main_select::run(ref, labels_ref, label_num, config.main_select);
}
