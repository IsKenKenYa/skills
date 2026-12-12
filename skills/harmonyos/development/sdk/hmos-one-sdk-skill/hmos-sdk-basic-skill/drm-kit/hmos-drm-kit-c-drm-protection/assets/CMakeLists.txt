cmake_minimum_required(VERSION 3.4.1)
project(drm_protection_example)

set(CMAKE_CXX_STANDARD 11)

add_executable(drm_protection_example drm_protection_example.cpp)

target_link_libraries(drm_protection_example PUBLIC libnative_drm.so)

if(DEFINED OHOS_SDK_PATH)
    target_include_directories(drm_protection_example PRIVATE
        ${OHOS_SDK_PATH}/native/sysroot/usr/include
    )
endif()