# CMakeLists.txt
# Linx Kit 热点加速示例工程构建配置
#
# 使用方法：
#   mkdir build && cd build
#   cmake ..
#   make
#   ./hotspot_accelerate_example

cmake_minimum_required(VERSION 3.16)

project(hotspot_accelerate_example LANGUAGES C)

set(CMAKE_C_STANDARD 11)
set(CMAKE_C_STANDARD_REQUIRED ON)

# 查找 liblinx.so 库
find_library(linxkit-lib liblinx.so)

if(NOT linxkit-lib)
    message(FATAL_ERROR
        "liblinx.so not found. "
        "Please ensure Linx Kit is installed on the device.")
endif()

# 示例可执行目标
add_executable(hotspot_accelerate_example
    hotspot_accelerate_example.c
)

# 链接 Linx Kit 库
target_link_libraries(hotspot_accelerate_example PUBLIC ${linxkit-lib})

# 链接 pthread（多线程支持）
find_library(pthread-lib pthread)
if(pthread-lib)
    target_link_libraries(hotspot_accelerate_example PUBLIC ${pthread-lib})
endif()
