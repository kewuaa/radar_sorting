cmake_minimum_required(VERSION 3.15)

project(radar_sorting LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)
set(CMAKE_POLICY_VERSION_MINIMUM 3.5)
set(CMAKE_CXX_FLAGS_DEBUG "-Wall -O0 -g -ggdb")
set(CMAKE_VISIBILITY_INLINES_HIDDEN TRUE)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)

set(BUILD_TESTS ON CACHE BOOL "if to build test")

if (NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Debug)
endif()

include(cmake/CPM.cmake)
include(GenerateExportHeader)

CPMAddPackage(
    NAME fftw3
    URL "https://www.fftw.org/fftw-3.3.10.tar.gz"
    OPTIONS
        "BUILD_TESTS OFF"
)
CPMAddPackage("gh:marzer/tomlplusplus#v3.4.0")
CPMAddPackage("gh:gabime/spdlog#v1.15.2")
CPMAddPackage(
    NAME clustering
    GIT_REPOSITORY "https://github.com/kewuaa/clustering.git"
    GIT_TAG main
)
CPMAddPackage("gh:CLIUtils/CLI11@2.5.0")

add_library(radar_sorting)
generate_export_header(radar_sorting EXPORT_FILE_NAME ${CMAKE_CURRENT_BINARY_DIR}/radar_sorting_export.hpp)
target_compile_definitions(
    radar_sorting
    PRIVATE
        SPDLOG_ACTIVE_LEVEL=SPDLOG_LEVEL_DEBUG
)
target_include_directories(
    radar_sorting
    PUBLIC
        include
        ${fftw3_SOURCE_DIR}/api
        ${CMAKE_CURRENT_BINARY_DIR}
)
target_sources(
    radar_sorting
    PRIVATE
        src/config_loader.cpp
        src/data_loader.cpp
        src/edw.cpp
        src/edw_update.cpp
        src/main_select.cpp
        src/param_extract.cpp
        src/preselect.cpp
        src/pulse_correlation.cpp
        src/radar_sorting.cpp
)
target_link_libraries(
    radar_sorting
    PUBLIC
        fftw3
        tomlplusplus::tomlplusplus
        clustering_header_lib
        spdlog::spdlog
)

add_executable(test_radar_sorting)
target_sources(
    test_radar_sorting
    PRIVATE
        tests/test_radar_sorting.cpp
)
target_link_libraries(test_radar_sorting PRIVATE radar_sorting CLI11::CLI11)

if (BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

install(
    TARGETS radar_sorting test_radar_sorting
)
install(FILES config.toml TYPE BIN)
