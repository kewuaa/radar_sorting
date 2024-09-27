#include <cmath>

#include "edw_update.hpp"


namespace radar_sorting::edw_update {
    using namespace radar_sorting::config;

    std::vector<double> find_unsimilar(
        const std::vector<double>& vec1,
        const std::vector<double>& vec2,
        double toler
    ) {
        std::vector<double> res;
        for (auto v1 : vec1) {
            bool similar = false;
            for (auto v2 : vec2) {
                if (std::abs(v1 - v2) < toler) {
                    similar = true;
                    break;
                }
            }
            if (!similar) {
                res.push_back(v1);
            }
        }
        return res;
    }

    void run(EDWLib& edw_lib, const EDW& edw, const EDWUpdateConfig& config) {
        if (
                edw.pri.list.empty()
                || (int64_t)edw.used_pdw_num <= config.threshold
                || edw.rf.list.empty()
                || edw.pw.list.empty()
        ) {
            return;
        }
        for (auto& item : edw_lib) {
            auto unsimilar_rf = find_unsimilar(edw.rf.list, item.rf, config.rf_toler);
            auto unsimilar_pw = find_unsimilar(edw.pw.list, item.pw, config.pw_toler);
            auto similar_rf_num = edw.rf.list.size() - unsimilar_rf.size();
            auto similar_pw_num = edw.pw.list.size() - unsimilar_pw.size();
            if (
                    (double)similar_rf_num / (item.rf.size() + edw.rf.list.size() - similar_rf_num) >= 0.5 &&
                    (double)similar_pw_num / (item.pw.size() + edw.pw.list.size() - similar_pw_num) >= 0.5
               ) {
                if (!unsimilar_rf.empty()) {
                    item.rf.insert(item.rf.end(), unsimilar_rf.begin(), unsimilar_rf.end());
                }
                if (!unsimilar_pw.empty()) {
                    item.pw.insert(item.pw.end(), unsimilar_pw.begin(), unsimilar_pw.end());
                }
                auto unsimilar_pri = find_unsimilar(edw.pri.list, item.pri, config.pri_toler);
                if (!unsimilar_pri.empty()) {
                    item.pri.insert(item.pri.end(), unsimilar_pri.begin(), unsimilar_pri.end());
                }
                return;
            }
        }
        edw_lib.emplace_back();
        edw_lib.back().pri = edw.pri.list;
        edw_lib.back().rf = edw.rf.list;
        edw_lib.back().pw = edw.pw.list;
    }
}
