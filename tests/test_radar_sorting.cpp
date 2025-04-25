#include <ranges>
#include <filesystem>
#include <fstream>
#include <getopt.h>

#include <spdlog/spdlog.h>

#include "data_loader.hpp"
#include "radar_sorting.hpp"
#include "types.hpp"
// #define OUTPUT_BINARY


#ifdef OUTPUT_BINARY
void init_head(const char* name, char* buf) {
    char* pos = buf;
    *((uint16_t*)pos) = 0xabab;
    pos += 2;
    *((uint16_t*)pos) = 2;
    pos += 6;
    std::memcpy(pos, name, std::strlen(name) * sizeof(char));
}

class EDWData {
    private:
        struct DataStruct {
            uint32_t id;
            uint32_t backup1;
            float rf_min, rf_mean, rf_max;
            uint32_t rf_list_count;
            float rf_list[32];
            float pri_min, pri_mean, pri_max;
            uint32_t pri_list_count;
            float pri_list[32];
            float pw_min, pw_mean, pw_max;
            uint32_t pw_list_count;
            float pw_list[32];
            float doa;
            float pa;
            uint16_t backup2;
            uint16_t backup3;
            uint32_t used_pdw_num;
        } __attribute__((packed));
    public:
        char* data;
        size_t size;
        EDWData(const radar_sorting::EDW& edw) {
            this->size = sizeof(DataStruct) + sizeof(uint64_t)*edw.id_list.size() + sizeof(uint32_t)*2;
            this->data = new char[this->size];
            char* ptr = data;
            *(DataStruct*)ptr = {
                .id = 0,
                .backup1 = 0,
                .rf_min = (float)edw.rf.min,
                .rf_mean = (float)edw.rf.mean,
                .rf_max = (float)edw.rf.max,
                .rf_list_count = 0,
                .rf_list = {0.},
                .pri_min = (float)edw.pri.min,
                .pri_mean = (float)edw.pri.mean,
                .pri_max = (float)edw.pri.max,
                .pri_list_count = 0,
                .pri_list = {0.},
                .pw_min = (float)edw.pw.min,
                .pw_mean = (float)edw.pw.mean,
                .pw_max = (float)edw.pw.max,
                .pw_list_count = 0,
                .pw_list = {0.},
                .doa = (float)edw.doa,
                .pa = (float)edw.pa,
                .backup2 = 0,
                .backup3 = 0,
                .used_pdw_num = (uint32_t)edw.used_pdw_num,
            };
#define FILL_LIST(name)                                                         \
            {                                                                   \
                size_t name##_size = std::min(edw.name.list.size(), (size_t)32);\
                (*(DataStruct*)ptr).name##_list_count = (uint32_t)name##_size;  \
                for (size_t i = 0; i < name##_size; i++) {                      \
                    (*(DataStruct*)ptr).name##_list[i] = edw.name.list[i];      \
                }                                                               \
            }
            FILL_LIST(rf);
            FILL_LIST(pri);
            FILL_LIST(pw);
            ptr += sizeof(DataStruct);
            for (auto v : edw.id_list) {
                *(uint64_t*)ptr = v;
                ptr += sizeof(uint64_t);
            }
            *(uint32_t*)ptr = 0;
            ptr += sizeof(uint32_t);
            *(uint32_t*)ptr = 0;
        }

        EDWData(EDWData&& edw_data) {
            data = edw_data.data;
            size = edw_data.size;
            edw_data.data = nullptr;
            edw_data.size = 0;
        }

        ~EDWData() {
            if (data != nullptr) {
                delete[] data;
            }
        }
};
#else
void write_info(std::ofstream& f, const radar_sorting::EDW::Detail& detail, const char* name) {
        f << name << ": MIN: " << detail.min << " MEAN: " << detail.mean << " MAX: " << detail.max << " LIST SIZE: " << detail.list.size() << " LIST: [ ";
        for (auto v : detail.list) {
            f << v << " ";
        }
        f << "]" << std::endl;
}
#endif


void ensure_directory(const std::filesystem::path& dest_dir) {
    namespace fs = std::filesystem;
    if (fs::exists(dest_dir)) {
        return;
    }
    if (!fs::exists(dest_dir.parent_path())) {
        ensure_directory(dest_dir.parent_path());
    }
    fs::create_directory(dest_dir);
}


int main(int argc, char** argv) {
    using namespace radar_sorting;

    const radar_sorting::config::Config* config = nullptr;
    std::filesystem::path data_file;

    int c;
    while ((c = getopt(argc, argv, ":c:f:dh")) != -1) {
        switch (c) {
            case 'c': {
                config = &radar_sorting::config::initialize(
                    std::filesystem::absolute(optarg).string()
                );
                break;
            }
            case 'f': {
                data_file = std::filesystem::absolute(optarg);
                break;
            }
            case 'd': {
                // ENABLE DEBUG MODE
                spdlog::default_logger()->set_level(spdlog::level::debug);
                break;
            }
            case '?':
            case 'h': {
                fprintf(
                    stderr,
                    "%s -c <config_file> -f <data_file> [-d]\n"
                    "   -c config file path, default to `config.toml` in current work directory\n"
                    "   -f data file path\n"
                    "   -d enable debug mode\n",
                    argv[0]
                );
                exit(EXIT_FAILURE);
                break;
            }
            case ':': {
                fprintf(
                    stderr,
                    "`-%c` need argument, `%s -h` to get help string\n",
                    optopt,
                    argv[0]
                );
                exit(EXIT_FAILURE);
                break;
            }
        }
    }
    if (!config) {
        config = &radar_sorting::config::initialize(
            std::filesystem::absolute("config.toml").string()
        );
    }
    if (data_file.empty()) {
        throw std::runtime_error("data file is not specified");
    }
    data::Loader loader(data_file.string());
    EDWLib edw_lib;
    std::ofstream f;
    const std::string name = "002";
    auto dest_dir = data_file.parent_path() / "RESULT" / name;
    ensure_directory(dest_dir);
#ifdef OUTPUT_BINARY
    auto out_path = dest_dir / (name + "_" + data_file.stem().string() + ".EDW");
    f.open(out_path, std::ios::binary);
    char head[32] = {0};
    init_head(name.c_str(), head);
#else
    auto out_path = dest_dir / (name + "_" + data_file.stem().string() + ".txt");
    f.open(out_path, std::ios::out);
#endif
    if (!f.is_open()) {
        throw std::runtime_error("open file failed");
    }
    for (auto beat : std::views::iota(1)) {
        auto stream = loader.read(1e5);
        if (stream.empty()) {
            break;
        }
        SPDLOG_INFO("BEAT: {}\n", beat);
        auto edws = radar_sorting::run(stream, edw_lib, *config);
#ifdef OUTPUT_BINARY
        size_t total_size = sizeof(head) + sizeof(uint32_t);
        uint32_t edw_num = edws.size();
        std::vector<EDWData> edw_data;
        for (size_t i = 0; i < edws.size(); i++) {
            edw_data.emplace_back(edws[i]);
            total_size += edw_data.back().size;
        }
        *((uint32_t*)head + 1) = total_size;
        f.write(head, sizeof(head));
        f.write((char*)&edw_num, sizeof(uint32_t));
        for (auto& data : edw_data) {
            f.write(data.data, data.size);
        }
        uint32_t backup = 0;
        f.write((char*)&backup, sizeof(uint32_t));
#else
        f << "==================================================" << std::endl;
        f << "BEAT: " << beat << " RADAR NUMBER: " << edws.size() << std::endl;
        for (size_t i = 0; i < edws.size(); i++) {
            f << "RADAR: " << i+1 << std::endl;
            write_info(f, edws[i].rf, "RF");
            write_info(f, edws[i].pri, "PRI");
            write_info(f, edws[i].pw, "PW");
            f << "DOA: " << edws[i].doa << std::endl;
            f << "PA: " << edws[i].pa << std::endl;
            f << "USED PDW NUMBER: " << edws[i].used_pdw_num << std::endl;
            f << "PULSE ID: [ ";
            for (auto id : edws[i].id_list) {
                f << id << " ";
            }
            f << "]" << std::endl;
            f << std::endl;
        }
#endif
    }
    f.close();
}
