cmake_minimum_required(VERSION 3.4.1)
project(avtranscoder_demo)

# 设置C++标准
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 设置头文件路径
include_directories(
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${OHOS_SDK_ROOT}/native/sysroot/usr/include
)

# 设置库文件路径
link_directories(
    ${OHOS_SDK_ROOT}/native/sysroot/usr/lib
)

# 定义源文件
set(SOURCE_FILES
    avtranscoder_demo.cpp
)

# 创建可执行文件
add_executable(avtranscoder_demo ${SOURCE_FILES})

# 链接动态库
target_link_libraries(avtranscoder_demo
    libavtranscoder.so          # AVTranscoder核心库
    libace_napi.z.so            # NAPI接口库
    libhilog_ndk.z.so           # 系统日志库
    libc.so                     # C标准库(文件操作)
)

# 设置编译选项
target_compile_options(avtranscoder_demo PRIVATE
    -Wall                       # 显示所有警告
    -Wextra                     # 显示额外警告
    -O2                         # 优化等级2
    -fPIC                       # 生成位置无关代码
    -std=c++14                  # C++14标准
)

# 设置输出目录
set_target_properties(avtranscoder_demo PROPERTIES
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/bin"
)

# 添加调试信息(可选)
if(CMAKE_BUILD_TYPE MATCHES "Debug")
    target_compile_options(avtranscoder_demo PRIVATE -g -DDEBUG)
endif()

# 添加安装规则(可选)
install(TARGETS avtranscoder_demo
    RUNTIME DESTINATION bin
)