cmake_minimum_required(VERSION 3.4.1)
project(AudioSessionExample CXX)

# 设置C++标准
set(CMAKE_CXX_STANDARD 11)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 添加源文件
add_executable(${PROJECT_NAME}
    audio_session_example.cpp
)

# 链接OHAudio动态库
target_link_libraries(${PROJECT_NAME} PUBLIC libohaudio.so)

# 添加头文件路径（如果需要）
target_include_directories(${PROJECT_NAME} PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
)

# 设置输出目录
set_target_properties(${PROJECT_NAME} PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
)

# 打印配置信息
message(STATUS "Project: ${PROJECT_NAME}")
message(STATUS "C++ Standard: ${CMAKE_CXX_STANDARD}")
message(STATUS "Linked Library: libohaudio.so")
message(STATUS "Output Directory: ${CMAKE_BINARY_DIR}/bin")

# 编译选项（可选）
if(CMAKE_BUILD_TYPE STREQUAL "Debug")
    target_compile_options(${PROJECT_NAME} PRIVATE -g -O0)
    message(STATUS "Build Type: Debug")
elseif(CMAKE_BUILD_TYPE STREQUAL "Release")
    target_compile_options(${PROJECT_NAME} PRIVATE -O2)
    message(STATUS "Build Type: Release")
endif()
