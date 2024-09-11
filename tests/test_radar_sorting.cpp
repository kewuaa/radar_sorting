#include <ranges>
#include <fstream>

#include "data_loader.hpp"
#include "radar_sorting.hpp"
#include "line_parasr.hpp"


void write_info(std::ofstream& f, const Detail& detail, const char* name) {
        f << name << ": MIN: " << detail.min << " MEAN: " << detail.mean << " MAX: " << detail.max << " LIST SIZE: " << detail.list.size() << " LIST: [ ";
        for (auto v : detail.list) {
            f << v << " ";
        }
        f << "]" << std::endl;
}


int main(int argc, char** argv) {
    using namespace radar_sorting;

    if (argc < 3) {
        throw std::runtime_error("no arguments");
    }
    data::Loader loader(argv[1], true, parse_line);
    EDWLib edw_lib;
    auto config = radar_sorting::config::initialize(argv[2]);
    auto out_path = argv[3];
    std::ofstream f;
    f.open(out_path);
    for (auto beat : std::views::iota(1)) {
        printf("BEAT: %d\n", beat);
        auto stream = loader.read(1e5);
        if (stream.empty()) {
            break;
        }
        auto edws = radar_sorting::run(stream, edw_lib, config);
        f << "==================================================" << std::endl;
        f << "BEAT: " << beat << " RADAR NUMBER: " << edws.size() << std::endl;
        for (size_t i = 0; i < edws.size(); i++) {
            f << "RADAR: " << i << std::endl;
            write_info(f, edws[i].rf, "RF");
            write_info(f, edws[i].pri, "PRI");
            write_info(f, edws[i].pw, "PW");
            f << "DOA: " << edws[i].doa << std::endl;
            f << "PA: " << edws[i].pa << std::endl;
            f << "SIZE: " << edws[i].size << std::endl;
            f << std::endl;
        }
    }
    f.close();
}
