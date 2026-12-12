cmake_minimum_required(VERSION 3.4.1)
project(qos_example)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})
include_directories(
    ${NATIVERENDER_ROOT_PATH}
    ${NATIVERENDER_ROOT_PATH}/include
)

add_library(qos_basic SHARED qos_basic_example.c)
# 链接libqos.so（NDK中已包含，无需额外声明路径）
target_link_libraries(qos_basic PUBLIC libqos.so)

add_library(qos_multithread SHARED qos_multithread_example.c)
# 链接libqos.so（NDK中已包含，无需额外声明路径）
target_link_libraries(qos_multithread PUBLIC libqos.so pthread)