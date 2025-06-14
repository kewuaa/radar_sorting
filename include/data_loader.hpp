#pragma once
#ifndef _DATA_LOADER_HPP_
#define _DATA_LOADER_HPP_
#include <fstream>
#include <optional>
#include <functional>

#include "radar_sorting_export.hpp"
#include "types.hpp"

namespace radar_sorting::data {
    using ParseLineF = std::function<PDW(std::string_view)>;
    class RADAR_SORTING_EXPORT Loader {
        private:
            std::optional<PDW> cache;
            double start;
            ParseLineF parse_line;
            std::ifstream file;
        public:
            Loader(std::string path, bool skip_head = false, ParseLineF parse = nullptr);
            ~Loader();
            void skip(double duration);
            PDWStream read(double duration);
            PDWStream read(size_t n);
    };
}
#endif
