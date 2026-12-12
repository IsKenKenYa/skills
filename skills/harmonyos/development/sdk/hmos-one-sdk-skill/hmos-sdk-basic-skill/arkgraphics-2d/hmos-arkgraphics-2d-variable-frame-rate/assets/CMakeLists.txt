cmake_minimum_required(VERSION 3.4.1)
project(entry)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(entry SHARED
    displaysoloist_complete_example.cpp
)

target_link_libraries(entry PUBLIC
    libace_napi.z.so
    libnative_drawing.so
    libnative_window.so
    libace_ndk.z.so
    libnative_display_soloist.so
)

target_include_directories(entry PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)

target_compile_options(entry PRIVATE
    -Wall
    -Wextra
    -Werror
    -O2
)

set_target_properties(entry PROPERTIES
    CXX_EXTENSIONS OFF
    CXX_STANDARD_REQUIRED ON
)
