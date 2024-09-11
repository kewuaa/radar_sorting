#include <cstdio>
#define TOML_IMPLEMENTATION
#include "config.hpp"


namespace radar_sorting::config {
    bool loaded = false;
    Config config;
    const Config& initialize(const std::string_view config_path) {
        if (!loaded) {
            toml::table data;
            try {
                data = toml::parse_file(config_path);
            } catch (const toml::parse_error& err) {
                throw err;
            }
            config.load_from_toml(data);
            loaded = true;
        }
        return config;
    }
}
