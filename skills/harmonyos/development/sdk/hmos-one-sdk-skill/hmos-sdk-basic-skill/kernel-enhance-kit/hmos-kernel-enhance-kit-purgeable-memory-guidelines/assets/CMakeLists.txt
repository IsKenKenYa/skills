cmake_minimum_required(VERSION 3.4.1)
project(purgeable_memory_example)

set(CMAKE_C_STANDARD 99)

add_executable(${PROJECT_NAME} 
    example_purgeable_memory.c
)

target_include_directories(${PROJECT_NAME} PRIVATE
    ${OHOS_SDK}/native/sysroot/usr/include
)

target_link_libraries(${PROJECT_NAME} 
    libpurgeable_memory_ndk.z.so
    libc.so
)