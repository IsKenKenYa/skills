cmake_minimum_required(VERSION 3.5.2)
project(ipc_capi_demo)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

include_directories(${NATIVERENDER_ROOT_PATH})

# NAPI主库（主进程侧：Proxy代码 + NAPI导出函数）
# 库名为entry，编译后生成libentry.so，对应ArkTS中 import { ... } from 'libentry.so'
add_library(entry SHARED
    napi_init.cpp
    ipc_proxy.cpp
)

target_link_libraries(entry PUBLIC
    libace_napi.z.so        # NAPI运行时库（必需）
    libipc_c_api.so          # IPC C API库
    libchild_process.so     # 子进程管理库（OH_Ability_CreateNativeChildProcess）
)

# 子进程动态库（Stub侧）
# 库名为childprocesssample，编译后生成libchildprocesssample.so
# OH_Ability_CreateNativeChildProcess("libchildprocesssample.so", ...) 加载此库
add_library(childprocesssample SHARED
    ipc_stub.cpp
)

target_link_libraries(childprocesssample PUBLIC
    libipc_c_api.so
)
