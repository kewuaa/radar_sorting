add_executable(test_kde)
target_include_directories(test_kde PRIVATE ../include)
target_sources(test_kde PRIVATE test_kde.cpp)
add_test(
    NAME test_kde
    COMMAND $<TARGET_FILE:test_kde>
)


add_executable(test_dbscan)
target_include_directories(test_dbscan PRIVATE ../include)
target_sources(test_dbscan PRIVATE test_dbscan.cpp)
target_link_libraries(test_dbscan PRIVATE clustering_header_lib)
add_test(
    NAME test_dbscan
    COMMAND $<TARGET_FILE:test_dbscan>
)
