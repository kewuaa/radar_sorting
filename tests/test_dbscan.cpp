#include <cstring>
#include <iostream>

#include "print_helper.hpp"
#include "clustering/dbscan.h"


int main() {
    NDArray<double, 2> points = {10, 2};
    std::vector<double> vec;
    vec.resize(20, 100);
    memcpy(points.data(), vec.data(), 8 * 20);
    for (size_t row = 0; row < 10; row++) {
        for (size_t col = 0; col < 2; col++) {
            std::cout << points[row][col] << std::endl;
        }
    }
    DBSCAN<double> dbscan(points, 0.25, 4);
    dbscan.run();
    std::cout << dbscan.labels().size() << std::endl;
    std::cout << dbscan.nClusters() << std::endl;
}
