cmake_minimum_required(VERSION 3.4.1)
project(OEServerDemo)

set(CMAKE_CXX_STANDARD 17)

add_library(entry SHARED
    src/main.cpp
    src/oe_extension_callbacks.cpp
)

target_link_libraries(entry PUBLIC
    # content embed
    libcontent_embed_ndk.so
    # hilog
    libhilog_ndk.z.so
    # ace
    libace_napi.z.so
    # piexlmap
    libpixelmap.so
    # ability
    libability_runtime.so
    # want
    libability_base_want.so
    # fileuri
    libohfileuri.so
    # libimage_source
    libimage_source.so
)

target_include_directories(entry PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)