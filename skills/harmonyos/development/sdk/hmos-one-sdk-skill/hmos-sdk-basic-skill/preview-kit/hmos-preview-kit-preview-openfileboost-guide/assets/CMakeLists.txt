cmake_minimum_required(VERSION 3.5)
project(OpenFileBoostExample)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# libopen_file_boost.so 位于 HMS native sysroot，不在 OpenHarmony 默认 sysroot，
# 必须显式指定 PATHS，否则链接报 unable to find library -lopen_file_boost。
# HMOS_SDK_NATIVE 由 HarmonyOS CMake 工具链注入（sdk/default/hms/native）
if(NOT HMOS_SDK_NATIVE)
    set(HMOS_SDK_NATIVE "$ENV{DEVECO_HOME}/sdk/default/hms/native")
endif()

# ABI→目录名映射：arm64-v8a→aarch64-linux-ohos；armeabi-v7a→arm-linux-ohos；x86_64→x86_64-linux-ohos
if(OHOS_ARCH STREQUAL "arm64-v8a")
    set(HMS_LIB_ARCH "aarch64-linux-ohos")
elseif(OHOS_ARCH STREQUAL "armeabi-v7a")
    set(HMS_LIB_ARCH "arm-linux-ohos")
elseif(OHOS_ARCH STREQUAL "x86_64")
    set(HMS_LIB_ARCH "x86_64-linux-ohos")
else()
    set(HMS_LIB_ARCH "${OHOS_ARCH}")
endif()

find_library(open_file_boost-lib
    open_file_boost
    PATHS "${HMOS_SDK_NATIVE}/sysroot/usr/lib/${HMS_LIB_ARCH}"
    NO_DEFAULT_PATH)

add_executable(open_file_boost_example
    example_complete.cpp
)

target_include_directories(open_file_boost_example PRIVATE
    "${HMOS_SDK_NATIVE}/sysroot/usr/include"
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(open_file_boost_example
    ${open_file_boost-lib}
)
