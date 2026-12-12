cmake_minimum_required(VERSION 3.10)
project(drm_avcodec_playback_example)

set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

if(NOT DEFINED OHOS_NDK)
    message(FATAL_ERROR "OHOS_NDK environment variable is not set. Please set it to the HarmonyOS NDK path.")
endif()

include_directories(
    ${OHOS_NDK}/native/sysroot/usr/include
)

link_directories(
    ${OHOS_NDK}/native/sysroot/usr/lib
)

add_executable(drm_avcodec_example
    example.cpp
)

# 链接动态库：libnative_drm.so为DRM Kit核心库（SystemCapability.Multimedia.Drm.Core）
target_link_libraries(drm_avcodec_example
    libnative_drm.so
    libhilog.so
)

if(DEFINED CMAKE_BUILD_TYPE)
    if(CMAKE_BUILD_TYPE STREQUAL "Debug")
        target_compile_options(drm_avcodec_example PRIVATE -g -O0)
    elseif(CMAKE_BUILD_TYPE STREQUAL "Release")
        target_compile_options(drm_avcodec_example PRIVATE -O2)
    endif()
endif()

message(STATUS "DRM AVCodec Playback Example Configuration:")
message(STATUS "  - NDK Path: ${OHOS_NDK}")
message(STATUS "  - C++ Standard: ${CMAKE_CXX_STANDARD}")
message(STATUS "  - Linked Libraries: libnative_drm.so, libhilog.so")