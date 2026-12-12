cmake_minimum_required(VERSION 3.4.1)
project(effectkit_filter_example)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(effect_single SHARED
    assets/effect_single.cpp
)

add_library(effect_combined SHARED
    assets/effect_combined.cpp
)

add_library(effect_safe_wrapper SHARED
    assets/effect_safe_wrapper.cpp
)

target_link_libraries(effect_single PUBLIC
    libhilog_ndk.z.so
    libnative_effect.so
    libpixelmap.so
)

target_link_libraries(effect_combined PUBLIC
    libhilog_ndk.z.so
    libnative_effect.so
    libpixelmap.so
)

target_link_libraries(effect_safe_wrapper PUBLIC
    libhilog_ndk.z.so
    libnative_effect.so
    libpixelmap.so
)

target_include_directories(effect_single PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_include_directories(effect_combined PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_include_directories(effect_safe_wrapper PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)
