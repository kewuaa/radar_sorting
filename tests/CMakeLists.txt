ADD_EXECUTABLE(test_kde)
TARGET_INCLUDE_DIRECTORIES(test_kde PRIVATE ../include)
TARGET_SOURCES(test_kde PRIVATE test_kde.cpp)
ADD_TEST(
    NAME test_kde
    COMMAND $<TARGET_FILE:test_kde>
)


ADD_EXECUTABLE(test_dbscan)
TARGET_INCLUDE_DIRECTORIES(test_dbscan PRIVATE ../include)
TARGET_SOURCES(test_dbscan PRIVATE test_dbscan.cpp)
TARGET_LINK_LIBRARIES(test_dbscan PRIVATE clustering_header_lib)
ADD_TEST(
    NAME test_dbscan
    COMMAND $<TARGET_FILE:test_dbscan>
)
