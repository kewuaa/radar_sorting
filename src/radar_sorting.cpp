#include "radar_sorting.hpp"


namespace radar_sorting {
    using namespace radar_sorting::config;

    std::vector<EDW> run(
        const PDWStream& stream,
        EDWLib& edw_lib,
        const Config& config
    ) {
        if (stream.empty()) {
            std::runtime_error("empty PDW stream");
        }
        printf("size of PDW stream: %ld\n", stream.size());
        std::vector<EDW> edws;
        int label_num = 0;
        int preselect_label_num = 0;
        std::vector<const EDWLibItem*> preselect_used_edw;
        std::vector<int> labels;
        labels.resize(stream.size(), -1);
        if (edw_lib.empty()) {
            printf("edw libary is empty, run main select directly\n");
            std::vector<int*> labels_ref;
            labels_ref.reserve(labels.size());
            for (auto& label : labels) {
                labels_ref.push_back(&label);
            }
            PDWStreamRef stream_ref;
            stream_ref.reserve(stream.size());
            for (auto& pdw : stream) {
                stream_ref.push_back(&pdw);
            }
            main_select::run(
                stream_ref,
                labels_ref,
                label_num,
                config.main_select
            );
        } else {
            printf("run preselect first\n");
            preselect_used_edw = preselect::run(stream, labels, edw_lib, config.preselect);
            label_num = preselect_label_num = preselect_used_edw.size();
            printf("successfully preselected %d\n", preselect_label_num);
            std::vector<int*> labels_ref;
            PDWStreamRef stream_ref;
            for (size_t i = 0; i < labels.size(); i++) {
                if (labels[i] < 0) {
                    labels_ref.push_back(&labels[i]);
                    stream_ref.push_back(&stream[i]);
                }
            }
            if (!stream_ref.empty()) {
                printf("remain stream size: %ld\n", stream_ref.size());
                printf("run main select\n");
                main_select::run(stream_ref, labels_ref, label_num, config.main_select);
                printf("main select %d\n", label_num - preselect_label_num);
            }
        }
        edws.reserve(label_num);
        std::vector<PDWStreamRef> splits;
        splits.resize(label_num);
        for (size_t i = 0; i < labels.size(); i++) {
            if (labels[i] < 0) {
                continue;
            }
            splits[labels[i]].push_back(&stream[i]);
        }
        printf("extract parameters\n");
        for (int label = 0; label < preselect_label_num; label++) {
            if (splits[label].empty()) {
                continue;
            }
            edws.push_back(param_extract::run(
                splits[label],
                config.param_extract,
                preselect_used_edw[label]
            ));
        }
        for (int label = preselect_label_num; label < label_num; label++) {
            auto edw = param_extract::run(
                splits[label],
                config.param_extract,
                nullptr
            );
            edw_update::run(edw_lib, edw, config.edw_update);
            edws.push_back(std::move(edw));
        }
        return edws;
    }
}
