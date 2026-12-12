#ifndef IPC_COMMON_H
#define IPC_COMMON_H

#include <cstdint>

// 接口描述符（Proxy和Stub端必须一致）
constexpr const char* INTERFACE_TOKEN = "NativeChildIPCStubSample";

// 命令字code定义（范围：[0x01, 0x00ffffff]）
constexpr uint32_t IPC_ID_ADD = 0x01;
constexpr uint32_t IPC_ID_REQUEST_EXIT_PROCESS = 0x02;

// 数据序列化大小上限
constexpr int32_t MAX_DATA_SIZE = 204800;

#endif
