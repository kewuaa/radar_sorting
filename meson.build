project(
  'radar_sorting',
  'cpp',
  version : '0.1',
  default_options : [
    'warning_level=3',
    'cpp_std=c++20'
  ]
)

source_root = meson.global_source_root()
system = host_machine.system()

if 'debug' in get_option('buildtype')
  add_project_arguments('-DDEBUG', language: 'cpp')
endif

include_dirs = [
  include_directories('include')
]

cmake = import('cmake')
clustering_opts = cmake.subproject_options()
clustering_opts.add_cmake_defines({
  'CLUSTERING_USE_AVX2': false,
  'CLUSTERING_BUILD_BENCHMARK': false
})
clustering = cmake.subproject('clustering', options: clustering_opts)

clustering_dep = clustering.dependency('clustering_header_lib')
tomlplusplus_dep = dependency('tomlplusplus')
fftw_dep = dependency('fftw3', required: false)

fftw_dir = get_option('fftw_dir')
if not fftw_dep.found() and system == 'windows'
  compiler = meson.get_compiler('cpp')
  fftw_dep = compiler.find_library(
    'fftw3-3',
    dirs: [fftw_dir],
    has_headers: ['fftw3.h'],
    header_args: ['-I'+fftw_dir],
    required: true
  )
endif

if system == 'windows'
  add_project_arguments('-D_USE_MATH_DEFINES', language: 'cpp')
  python = import('python').find_installation()
  run_command(
    python,
    source_root / 'scripts/preprocess.py',
    source_root / 'subprojects/clustering/include/clustering/ndarray.h',
    check: true
  )
endif

#############################
# define libraries
#############################

data_loader_lib = library(
  'data_loader',
  sources: ['src/data_loader.cpp'],
  include_directories: include_dirs,
  gnu_symbol_visibility: 'hidden'
)

config_loader_lib = library(
  'config_loader',
  sources: ['src/config_loader.cpp'],
  include_directories: include_dirs,
  dependencies: [tomlplusplus_dep],
  gnu_symbol_visibility: 'hidden'
)

pulse_correlation_lib = library(
  'pulse_correlation',
  sources: ['src/pulse_correlation.cpp'],
  include_directories: include_dirs,
  dependencies: [tomlplusplus_dep, fftw_dep],
  cpp_args: fftw_dir == '' ? [] : ['-I' + get_option('fftw_dir')],
  gnu_symbol_visibility: 'hidden'
)

preselect_lib = library(
  'preselect',
  sources: ['src/preselect.cpp',],
  include_directories: include_dirs,
  dependencies: [tomlplusplus_dep],
  gnu_symbol_visibility: 'hidden'
)

main_select_lib = library(
  'main_select',
  sources: ['src/main_select.cpp'],
  include_directories: include_dirs,
  link_with: [pulse_correlation_lib],
  dependencies: [tomlplusplus_dep, clustering_dep],
  gnu_symbol_visibility: 'hidden'
)

param_extract_lib = library(
  'param_extract',
  sources: [
    'src/param_extract.cpp',
    'src/edw.cpp'
  ],
  include_directories: include_dirs,
  dependencies: [clustering_dep, tomlplusplus_dep],
  gnu_symbol_visibility: 'hidden'
)

edw_update_lib = library(
  'edw_update',
  sources: [
    'src/edw_update.cpp',
    'src/edw.cpp'
  ],
  include_directories: include_dirs,
  dependencies: [tomlplusplus_dep],
  gnu_symbol_visibility: 'hidden'
)

radar_sorting_lib = library(
  'radar_sorting',
  sources: [
    'src/radar_sorting.cpp',
    'src/edw.cpp'
  ],
  include_directories: include_dirs,
  link_with: [
    preselect_lib,
    main_select_lib,
    param_extract_lib,
    edw_update_lib
  ],
  dependencies: [tomlplusplus_dep],
  gnu_symbol_visibility: 'hidden'
)

################################
# below are tests
################################

test_kde = executable(
  'test_kde',
  sources: ['tests/test_kde.cpp'],
  include_directories: include_dirs,
)

test_data_loader = executable(
  'test_data_loader',
  sources: ['tests/test_data_loader.cpp'],
  include_directories: include_dirs,
  link_with: [data_loader_lib],
)

test_config_loader = executable(
  'test_config_loader',
  sources: ['tests/test_config_loader.cpp'],
  include_directories: include_dirs,
  link_with: [config_loader_lib],
  dependencies: [tomlplusplus_dep]
)

test_pulse_correlation = executable(
  'test_pulse_correlation',
  sources: ['tests/test_pulse_correlation.cpp'],
  include_directories: include_dirs,
  link_with: [pulse_correlation_lib],
  dependencies: [tomlplusplus_dep]
)

test_dbscan = executable(
  'test_dbscan',
  sources: ['tests/test_dbscan.cpp'],
  include_directories: include_dirs,
  dependencies: [clustering_dep]
)

test_main_select = executable(
  'test_main_select',
  sources: ['tests/test_main_select.cpp'],
  include_directories: include_dirs,
  link_with: [main_select_lib, data_loader_lib, config_loader_lib],
  dependencies: [tomlplusplus_dep]
)

test_radar_sorting = executable(
  'test_radar_sorting',
  sources: ['tests/test_radar_sorting.cpp'],
  include_directories: include_dirs,
  link_with: [
    data_loader_lib,
    config_loader_lib,
    radar_sorting_lib
  ],
  dependencies: [tomlplusplus_dep]
)

##############################
# start tests
##############################

test(
  'test_kde',
  test_kde
)

test(
  'test_data_loader',
  test_data_loader,
  suite: 'need_args'
)

test(
  'test_config_loader',
  test_config_loader,
  args: [source_root / 'config.toml']
)

test(
  'test_pulse_correlation',
  test_pulse_correlation,
  args: [source_root / 'tests/toa_data']
)

test(
  'test_dbscan',
  test_dbscan
)

test(
  'test_main_select',
  test_main_select,
  args: [
    source_root / 'config.toml',
  ],
  suite: 'need_args'
)

test(
  'test_radar_sorting',
  test_radar_sorting,
  args: [
    source_root / 'config.toml',
  ],
  suite: 'need_args',
  timeout: 1000
)

compiler = meson.get_compiler('c')
profiler_dep = compiler.find_library('profiler', required: false)
if profiler_dep.found()
  test(
    'profile',
    test_radar_sorting,
    args: [
      source_root / 'config.toml',
      source_root / 'data/PC_Competition_Data_1.txt'
    ],
    env: {
      'LD_PRELOAD': 'libprofiler.so',
      'CPUPROFILE': meson.project_build_root() / 'radar_sorting.prof'
    },
    timeout: 1000
  )
else
  message('profiler library not found, disable profiler')
endif
