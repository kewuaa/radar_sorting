#include <fstream>

#include "data_loader.hpp"


namespace radar_sorting::data {
    Loader::~Loader() {
        if (file.is_open()) {
            file.close();
        }
    }

    Loader::Loader(
        std::string path,
        bool skip_head,
        ParseLineF parse
    ): cache(std::nullopt), start(0.), parse_line(parse), file(path) {
        if (parse == nullptr) {
            throw std::runtime_error("parse line function could not be null");
        }
        if (skip_head) {
            std::string line;
            std::getline(file, line);
        }
        if (!file.is_open()) {
            throw std::runtime_error("open file error");
        }
    }

    PDWStream Loader::read(double duration) {
        double end = start + duration;
        std::string line;
        PDWStream res;
        if (cache) {
            res.push_back(*cache);
            cache = std::nullopt;
        }
        while (std::getline(file, line)) {
            auto pdw = parse_line(line);
            if (pdw.TOA > end) {
                start = res.back().TOA;
                cache = std::make_optional(pdw);
                break;
            }
            res.push_back(pdw);
        }
        return res;
    }
}
