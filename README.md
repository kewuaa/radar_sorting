# requirements

* cmake
* c++ compiler support c++20

# build

```sh
cmake -B build -S . -G "Ninja" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=path/to/install
cmake --build build
cmake --install build
```

executable will be installed to `path/to/install/bin`

# usage

```sh
test_radar_sorting [-c <config_path>] -f <data_path> [-d]
```

use `test_radar_sorting -h` for detail.

default config file is `config.toml`, you can modified it to fit you requirements.

result will saved in `path/to/data/../RESULT/002`
