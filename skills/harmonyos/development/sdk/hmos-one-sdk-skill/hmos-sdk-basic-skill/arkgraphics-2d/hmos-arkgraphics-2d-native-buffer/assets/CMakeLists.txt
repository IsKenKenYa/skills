cmake_minimum_required(VERSION 3.10)
project(NativeBufferDemo)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_library(NATIVE_BUFFER_LIB native_buffer REQUIRED)
find_library(HIVIEW_HIVIEWER_LIB hiview_hiviewer REQUIRED)

add_executable(nativebuffer_demo native_buffer_demo.cpp)

target_include_directories(nativebuffer_demo PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

target_link_libraries(nativebuffer_demo
    ${NATIVE_BUFFER_LIB}
    ${HIVIEW_HIVIEWER_LIB}
)

install(TARGETS nativebuffer_demo DESTINATION bin)