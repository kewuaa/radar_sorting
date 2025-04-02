#pragma once
#ifndef _DATA_LOADER_HPP_
#define _DATA_LOADER_HPP_
#include <fstream>
#include <optional>

#include "visibility_define.hpp"
#include "types.hpp"

namespace radar_sorting::data {
    using ParseLineF = PDW (*)(std::string_view);
    class DLL_EXPORT Loader {
        private:
            std::optional<PDW> cache;
            double start;
            ParseLineF parse_line;
            std::ifstream file;
        public:
            Loader(std::string path, bool skip_head, ParseLineF parse);
            ~Loader();
            void skip(double duration);
            PDWStream read(double duration);
            PDWStream read(size_t n);
    };
}
#endif
