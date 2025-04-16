#include <fstream>
#include <format>

#include "data_loader.hpp"


std::vector<double> split(const std::string_view str) {
    if (str.empty()) {
        return {};
    }
    std::vector<double> res;
    res.reserve(8);
    int length = (int)str.size();
    const char* pos = str.data();
    while (pos - str.data() < length && *pos != '\r' && *pos != '\n') {
        if (*pos == ',' or *pos == ' ') {
            pos += 1;
            continue;
        }
        char* end;
        res.push_back(std::strtod(pos, &end));
        pos = end;
    }
    return res;
}


struct FieldMap {
    int toa { -1 };
    int doa { -1 };
    int rf { -1 };
    int pw { -1 };
    int pa { -1 };
};
FieldMap parse_header(std::string_view header) {
    FieldMap field_map;
    int begin = 0;
    int end;
    int idx = 0;
    while (begin < header.size()) {
        while (begin < header.size() && (header[begin] == ' ' || header[begin] == ',')) {
            begin++;
        }
        if (begin == header.size()) {
            break;
        }
        end = begin + 1;
        while (
            end < header.size()
            && (header[end] != ' '
            && header[end] != ','
            && header[end] != '\r'
            && header[end] != '\n')
        ) {
            end++;
        }
        auto name = header.substr(begin, end-begin);
        if (name == "TOA" || name == "toa") {
            field_map.toa = idx;
        } else if (name == "DOA" || name == "doa") {
            field_map.doa = idx;
        } else if (name == "RF" || name == "rf") {
            field_map.rf = idx;
        } else if (name == "PW" || name == "pw") {
            field_map.pw = idx;
        } else if (name == "PA" || name == "pa") {
            field_map.pa = idx;
        }
        begin = end + 1;
        idx++;
    }
    if (field_map.toa < 0) {
        throw std::runtime_error("`TOA` or `toa` not found in header");
    }
    if (field_map.doa < 0) {
        throw std::runtime_error("`DOA` or `doa` not found in header");
    }
    if (field_map.rf < 0) {
        throw std::runtime_error("`RF` or `rf` not found in header");
    }
    if (field_map.pw < 0) {
        throw std::runtime_error("`PW` or `pw` not found in header");
    }
    if (field_map.pa < 0) {
        throw std::runtime_error("`PA` or `pa` not found in header");
    }
    return field_map;
}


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
        if (!file.is_open()) {
            throw std::runtime_error(std::format("failed to open file `{}`", path));
        }
        if (!parse_line) {
            std::string header;
            std::getline(file, header);
            auto field_map = parse_header(header);
            parse_line = [field_map](std::string_view line) -> PDW {
                static uint64_t id = 0;
                id++;
                auto values = split(line);
                return PDW {
                    .toa = values[field_map.toa] / 1e3,
                    .doa = values[field_map.doa],
                    .rf = values[field_map.rf],
                    .pw = values[field_map.pw],
                    .pa = values[field_map.pa],
                    .id = id
                };
            };
        } else if (skip_head) {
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
