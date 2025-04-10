CMAKE_MINIMUM_REQUIRED(VERSION 3.15)

PROJECT(radar_sorting LANGUAGES CXX)

SET(CMAKE_CXX_STANDARD 20)
SET(CMAKE_EXPORT_COMPILE_COMMANDS ON)
SET(CMAKE_POLICY_VERSION_MINIMUM 3.5)

SET(BUILD_TESTS ON CACHE BOOL "if to build test")

if (NOT CMAKE_BUILD_TYPE)
    SET(CMAKE_BUILD_TYPE Debug)
endif()

INCLUDE(FetchContent)

FetchContent_Declare(
    fftw3
    URL "https://www.fftw.org/fftw-3.3.10.tar.gz"
)
FetchContent_Declare(
    tomlplusplus
    URL "https://github.com/marzer/tomlplusplus/archive/v3.4.0.tar.gz"
)
FetchContent_Declare(
    clustering
    GIT_REPOSITORY "https://github.com/kewuaa/clustering.git"
    GIT_TAG main
)
FetchContent_Declare(
    spdlog
    GIT_REPOSITORY "https://github.com/gabime/spdlog.git"
    GIT_TAG v1.15.2
)

SET(BUILD_TESTS_OLD ${BUILD_TESTS})
SET(BUILD_TESTS OFF)
FetchContent_MakeAvailable(fftw3 tomlplusplus clustering spdlog)
SET(BUILD_TESTS ${BUILD_TESTS_OLD})

ADD_LIBRARY(radar_sorting)
TARGET_COMPILE_DEFINITIONS(
    radar_sorting
    PRIVATE
        SPDLOG_ACTIVE_LEVEL=SPDLOG_LEVEL_DEBUG
)
TARGET_INCLUDE_DIRECTORIES(
    radar_sorting
    PUBLIC
        include
        ${fftw3_SOURCE_DIR}/api
)
TARGET_SOURCES(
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
TARGET_LINK_LIBRARIES(
    radar_sorting
    PUBLIC
        fftw3
        tomlplusplus::tomlplusplus
        clustering_header_lib
        spdlog::spdlog
)

ADD_EXECUTABLE(test_radar_sorting)
TARGET_SOURCES(
    test_radar_sorting
    PRIVATE
        tests/test_radar_sorting.cpp
)
TARGET_LINK_LIBRARIES(test_radar_sorting PRIVATE radar_sorting)

if (BUILD_TESTS)
    ENABLE_TESTING()
    ADD_SUBDIRECTORY(tests)
endif()

INSTALL(
    TARGETS radar_sorting test_radar_sorting
)
INSTALL(FILES config.toml TYPE BIN)
