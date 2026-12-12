cmake_minimum_required(VERSION 3.5.0)
project(DlpApiTest)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()

include_directories(
    ${NATIVERENDER_ROOT_PATH}
    ${NATIVERENDER_ROOT_PATH}/include
)

add_library(entry SHARED
    dlp_permission_example.cpp
)

target_link_libraries(entry PUBLIC
    libace_napi.z.so
    libohdlp_permission.so
)
