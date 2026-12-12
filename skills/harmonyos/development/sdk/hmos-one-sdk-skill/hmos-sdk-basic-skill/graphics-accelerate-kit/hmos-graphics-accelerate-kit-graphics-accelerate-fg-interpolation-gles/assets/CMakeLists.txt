cmake_minimum_required(VERSION 3.10.2)
project(frame_generation_gles_demo)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_library(
    framegeneration-lib
    libframegeneration.so
)

find_library(
   gles-lib
    libGLESv3.so
)

add_executable(entry
    frame_generation_gles_example.cpp
)

target_link_libraries(entry PUBLIC
    ${framegeneration-lib}
    ${gles-lib}
)

target_include_directories(entry PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}
)