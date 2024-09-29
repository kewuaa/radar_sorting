#pragma once
#ifndef _UTILS_HPP_
#define _UTILS_HPP_
#include <stdexcept>
#include <functional>
#include <algorithm>
#include <vector>
#include <cmath>


template<typename T>
T center(const std::vector<T>& array) noexcept {
    int i = array.size() / 2;
    return array.size() % 2 == 0 ?
        (array[i] + array[i-1]) / 2. : array[i];
}


template<typename T>
std::function<double(T)> gaussian_kde(const std::vector<T>& array) {
    // (4/((d+2)*n))**(1./(d+4))
    // 1D scotts bandwidth
    double bandwidth = std::pow(4./(3.*array.size()), 0.2);
    double mad;
    {
        auto copy = array;
        std::sort(copy.begin(), copy.end());
        auto median = center(copy);
        std::for_each(
            copy.begin(),
            copy.end(),
            [median](auto& v) {
                v =  std::abs(v - median);
            }
        );
        std::sort(copy.begin(), copy.end());
        mad = center(copy);
    }
    auto sig = mad / 0.6745;
    bandwidth *= sig;

    double norm = std::pow(2 * M_PI, -0.5);
    return [&array, bandwidth, norm](T x) {
        double sum = 0.;
        for (auto v : array) {
            auto residual = v - x;
            residual /= bandwidth;
            sum += norm * std::exp(-0.5 * residual * residual);
        }
        return sum / array.size() / bandwidth;
    };
}


template<typename LabelT>
std::vector<std::vector<int>> split_by_labels(const std::vector<LabelT>& labels, int label_num) {
    std::vector<std::vector<int>> splits;
    splits.resize(label_num);
    for (size_t i = 0; i < labels.size(); i++) {
        if (labels[i] < 0) {
            continue;
        }
        splits[labels[i]].push_back(i);
    }
    return splits;
}

template<typename T>
void list_set(std::vector<T>& array, const std::vector<int>& index, T v) {
    for (auto i : index) {
        array[i] = v;
    }
}


template<typename T>
std::vector<T> diff(const std::vector<T>& array) {
    if (array.empty()) {
        throw std::runtime_error("array could not be empty");
    }
    std::vector<T> res;
    res.reserve(array.size() - 1);
    for (size_t i = 1; i < array.size(); i++) {
        res.push_back(array[i] - array[i-1]);
    }
    return res;
}


template<typename T>
std::vector<T> diff(const std::vector<T>& array, const std::vector<int>& index) {
    if (index.empty()) {
        throw std::runtime_error("index could not be empty");
    }
    std::vector<T> res;
    res.reserve(index.size() - 1);
    for (size_t i = 1; i < index.size(); i++) {
        res.push_back(array[index[i]] - array[index[i-1]]);
    }
    return res;
}


template<typename T>
std::function<bool(T)> cal_outliers_params(const std::vector<T>& array) {
    if (array.empty()) {
        throw std::runtime_error("array could not be empty");
    }
    auto copy = array;
    std::sort(copy.begin(), copy.end());
    T median = center(copy);
    std::vector<T> diff;
    diff.reserve(copy.size());
    for (auto v : copy) {
        diff.push_back(std::abs(v - median));
    }
    std::sort(diff.begin(), diff.end());
    // c=-1/(sqrt(2)*erfcinv(3/2))
    double c = 1.4826022185056018;
    double mad = (c * center(diff));
    double threshold = std::max(mad * 3., 1e-9);
    return [median, threshold](T v) {
        return std::abs(median - v) > threshold;
    };
}


template<typename T>
std::vector<T> rmoutliers(const std::vector<T>& array) {
    auto if_outlier = cal_outliers_params(array);
    std::vector<T> values;
    for (size_t i = 0; i < array.size(); i++) {
        if (!if_outlier(array[i])) {
            values.push_back(array[i]);
        }
    }
    return values;
}


template<typename T>
int hist_ptp(const std::vector<T>& array) {
    if (array.empty()) {
        throw std::runtime_error("array could not be empty");
    }
    if (array.size() < 3) {
        return 0;
    }
    auto min_max_of_data = std::minmax_element(array.begin(), array.end());
    auto min = min_max_of_data.first;
    auto max = min_max_of_data.second;
    double width = (*max - *min) / 10.;
    if (width < 1e-6) {
        return 0;
    }
    size_t stat[10] = {0};
    for (auto v : array) {
        int i = std::floor((v - *min) / width);
        if (i < 10) {
            stat[i] += 1;
        }
    }
    auto min_max_of_stat = std::minmax_element(stat, stat + 10);
    return *min_max_of_stat.second - *min_max_of_stat.first;
}
#endif
