#include <fstream>
#include <format>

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
        if (!file.is_open()) {
            throw std::runtime_error(std::format("failed to open file `{}`", path));
        }
        if (skip_head) {
            std::string line;
            std::getline(file, line);
        }
    }

    PDWStream Loader::read(double duration) {
        start += duration;
        double end = start;
        std::string line;
        PDWStream res;
        if (cache) {
            res.push_back(*cache);
            cache = std::nullopt;
        }
        while (!file.eof()) {
            std::getline(file, line);
            if (line.empty()) {
                break;
            }
            auto pdw = parse_line(line);
            if (pdw.toa > end) {
                cache = std::make_optional(pdw);
                break;
            }
            res.push_back(pdw);
        }
        res.shrink_to_fit();
        return res;
    }

    PDWStream Loader::read(size_t n) {
        size_t count = 0;
        std::string line;
        PDWStream res;
        while (count < n && !file.eof()) {
            std::getline(file, line);
            if (line.empty()) {
                break;
            }
            auto pdw = parse_line(line);
            res.push_back(pdw);
            count += 1;
        }
        if (!res.empty()) {
            start = res.back().toa;
        }
        return res;
    }
}
