#include <ostream>
#include <vector>


template<typename T>
std::ostream& operator<<(std::ostream& cout, std::vector<T>& vec) {
    for (auto& v : vec) {
        cout << v << " ";
    }
    cout << std::endl;
    return cout;
}
