cmake_minimum_required(VERSION 3.4.1)
project(game_controller_monitor_demo)

# 设置C++标准
set(CMAKE_CXX_STANDARD 17)

# 添加源文件
add_library(entry STATIC
    game_controller_monitor_demo.cpp
)

# 包含头文件目录
include_directories(
    ${OHOS_INCLUDE_DIRS}/GameControllerKit
)

# 链接必要的动态库
target_link_libraries(entry PUBLIC
    libohgame_controller.z.so    # Game Controller Kit库
    libhilog_ndk.z.so            # HiLog日志库
    libc++.so                    # C++标准库
)

# 设置编译选项
target_compile_options(entry PRIVATE
    -Wall
    -Wextra
    -Werror
    -fPIC
)

# 设置链接选项
target_link_options(entry PRIVATE
    -Wl,--no-undefined
)