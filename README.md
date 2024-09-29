# dependency

run `git clone submodule update --init --recursive` to get `clustering`

`fftw3` is also needed, for linux, it will automaticly detect system installed fftw,
for windows, you could set customize fftw path by pass -Dfftw_dir=/path/to/fftw_dir.

# build

```
# setup build directory, set buildtype to release(debug/debugoptimized/release)
meson setup build_release --buildtype=release
# compile
meson compile -C build_release
# run test
meson test -C build_release test_radar_sorting --test-args /path/to/dataset
```

result will saved in /path/to/dataset/../RESULT/002/
