cmake_minimum_required(VERSION 3.5.0)
project(contentembeddemo)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

include_directories(${NATIVERENDER_ROOT_PATH})

add_library(contentembeddemo SHARED
    napi_init.cpp
    content_embed_client.cpp)

target_link_libraries(contentembeddemo PUBLIC
    libcontent_embed_ndk.so    # content embed
    libhilog_ndk.z.so          # hilog
    libace_napi.z.so           # ace napi
    libpixelmap.so             # pixelmap
)
