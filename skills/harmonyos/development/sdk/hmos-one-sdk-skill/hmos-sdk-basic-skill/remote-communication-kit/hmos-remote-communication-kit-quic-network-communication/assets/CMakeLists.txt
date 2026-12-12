# CMakeLists.txt - QUIC 长连接示例编译配置
#
# 配合 assets/quic_persistent_connection_example.cpp 使用。
# 开发准备详见 ../references/remote-communication-preparations.md。

cmake_minimum_required(VERSION 3.5.0)
project(quic_persistent_connection)

set(CMAKE_CXX_STANDARD 17)

# HarmonyOS native sysroot 头文件路径
target_include_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/include)

# 动态库搜索路径（aarch64-linux-ohos）
target_link_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/lib/aarch64-linux-ohos)

# 链接 librcp_quic.so（QUIC 长连接所需库）
target_link_libraries(entry PUBLIC librcp_quic.so)

# 源文件
add_library(entry SHARED
    quic_persistent_connection_example.cpp
)

# 启用演示 main 入口（可选，仅本地验证时开启）
# add_definitions(-DQUIC_DEMO_MAIN)

# ──────────────────────────────────────────────────────────────────
# 备选方案：跨版本兼容编译（dlopen 动态加载）
# 当工程 compatibleSdkVersion < 26.0.0（SDK 中无 librcp_quic.so）时，
# 改用 dlopen/dlsym 运行期加载 librcp_quic.so，编译期不直接链接该库。
# dlopen/dlsym 符号由 musl libc 默认提供，无需链接 libdl.so。
#
# add_library(quicdemo SHARED dlopen_quic_demo.cpp)
# target_link_libraries(quicdemo PUBLIC libace_napi.z.so)   # 不链接 librcp_quic.so / libdl.so
# ──────────────────────────────────────────────────────────────────
