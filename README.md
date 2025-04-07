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
