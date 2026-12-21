# Small helper for the bundled-data demo: runs the repository's BALM feature
# extraction (include/gen_BALM_feature.hpp) on each PCD file given.
cmake_minimum_required(VERSION 3.5)
project(lidar2ins_feature_check CXX)
set(CMAKE_CXX_STANDARD 14)
find_package(PCL REQUIRED COMPONENTS common io filters)
include_directories(${CMAKE_CURRENT_SOURCE_DIR}/../../include ${PCL_INCLUDE_DIRS})
add_definitions(${PCL_DEFINITIONS})
add_executable(feature_check feature_check.cpp)
target_link_libraries(feature_check ${PCL_LIBRARIES})
