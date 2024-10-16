#pragma once
#ifndef _DATA_VIEW_HPP_
#define _DATA_VIEW_HPP_
#include <vector>
#include <numeric>


template<typename T, typename IndexT = int>
class DataView {
    public:
        using BaseType = std::vector<T>;
    private:
        std::vector<IndexT> __index;
    protected:
        const BaseType& _base;
        const std::vector<IndexT>& _index;
    public:
        DataView() = delete;
        DataView& operator=(const DataView<T, IndexT>& view) = delete;

        DataView(const BaseType& base):
            __index{},
            _base{base},
            _index{__index}
        {
            __index.resize(base.size());
            std::iota(__index.begin(), __index.end(), 0);
        }

        DataView(const BaseType& base, const std::vector<IndexT>& index):
            __index{},
            _base{base},
            _index{index}
        {
            //
        }

        DataView(const BaseType& base, std::vector<IndexT>&& index):
            __index{std::move(index)},
            _base{base},
            _index{__index}
        {
            //
        }

        DataView(DataView<T, IndexT>&& view):
            __index{std::move(view.__index)},
            _base{view._base},
            _index{view._index}
        {
            //
        }

        [[nodiscard]] const T& operator[](IndexT i) const noexcept {
            return _base[_index[i]];
        }

        [[nodiscard]] DataView<T, IndexT> operator[](const std::vector<IndexT>& index) const noexcept {
            std::vector<IndexT> new_index;
            new_index.reserve(index.size());
            for (auto i : index) {
                new_index.push_back(_index[i]);
            }
            return {_base, std::move(new_index)};
        }

        [[nodiscard]] size_t size() const noexcept {
            return _index.size();
        }

        [[nodiscard]] bool empty() const noexcept {
            return _index.empty();
        }

        [[nodiscard]] const BaseType& base() const noexcept {
            return _base;
        }

        [[nodiscard]] const std::vector<IndexT>& index() const noexcept {
            return _index;
        }
};
#endif
