---
name: hmos-game-controller-kit-monitor-device
description: 监听游戏设备上下线事件并查询在线设备信息，支持实时设备状态变化回调通知，适用于游戏场景的设备管理
---

# 监听设备上下线技能

## 功能描述

本技能提供游戏设备的上下线事件监听和在线设备信息查询功能。通过注册监听回调，可实时获取设备插拔状态变化通知；同时支持查询当前所有在线游戏设备的详细信息，包括设备ID、名称、类型、产品信息等。适用于游戏应用中需要实时响应游戏手柄等外设连接/断开事件的场景。

## 使用场景

### 触发词
- "监听游戏设备"
- "游戏设备上下线"
- "检测游戏手柄连接"
- "查询在线游戏设备"
- "游戏设备状态监听"
- "Game Controller设备监听"

### 能做
- 注册设备状态变化事件的监听回调，实时接收设备上线/下线通知
- 从设备事件中获取状态变化类型(OFFLINE/ONLINE)
- 从设备事件中获取设备详细信息
- 查询当前所有在线游戏设备的信息
- 遍历所有在线设备并获取每个设备的详细信息
- 销毁不再使用的设备信息实例，释放内存
- 取消设备状态变化事件监听

### 绝不做
- 不监听游戏手柄按键事件(应使用按键监听技能)
- 不监听游戏手柄摇杆轴事件(应使用轴事件监听技能)
- 不处理设备输入数据处理
- 不进行设备配置或参数设置
- 不支持ArkTS语言实现(仅支持C/C++)

### 补充
- 需要链接libohgame_controller.z.so动态库
- 仅支持HarmonyOS API version 21及以上版本
- 回调函数在设备状态变化时被系统自动调用
- 获取的设备信息需要手动释放内存以避免内存泄漏

## 调用规范和规则

### 输入约束
- 回调函数指针: 不能为NULL，必须是有效的GameDevice_DeviceMonitorCallback类型函数指针
- 设备信息指针: 用于存储输出结果的二级指针不能为NULL
- 索引值: 查询设备信息时，索引必须 >= 0 且 < 设备总数
- 字符串指针: 用于获取字符串属性的输出参数不能为NULL

### 执行约束
- 注册监听: 只能注册一个监听回调，重复注册会覆盖之前的回调
- 取消监听: 取消监听后不会再收到设备变化通知，但已注册的回调不会被自动清理
- 内存释放: 所有通过API获取的设备信息结构体必须调用对应的销毁函数释放
- 内存释放顺序: 先销毁GameDevice_DeviceInfo，再销毁GameDevice_AllDeviceInfos
- 回调线程: 回调函数可能在非主线程执行，需要注意线程安全

### 内容约束
- 禁止在回调函数中执行耗时操作: 回调函数应尽快返回，避免阻塞系统
- 禁止在回调中调用取消监听API: 可能导致死锁或崩溃
- 禁止跳过内存释放: 所有获取的设备信息必须释放，否则导致内存泄漏
- 禁止使用已释放的指针: 释放后不能再访问该指针指向的内容
- 禁止假设回调时序: 回调时机由系统决定，不能假设立即或特定延迟

### 降级约束
- 注册失败: 返回错误码时，记录错误日志，提示用户检查系统状态或稍后重试
- 查询设备失败: 返回错误码时，使用缓存的设备列表(如果有)，或提示用户当前无法查询
- 内存不足: 返回GAME_CONTROLLER_NO_MEMORY时，清理已分配的内存，提示用户释放其他资源后重试
- 多模态输入错误: 返回GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR时，提示用户检查设备连接状态
- 回调未触发: 如果长时间未收到回调，可主动调用查询接口获取当前设备列表

## 调用流程和步骤

### 步骤1: 准备阶段

**前置校验**:
1. 检查HarmonyOS API版本 >= 21
2. 确认已正确链接libohgame_controller.z.so动态库
3. 确认已包含头文件<GameControllerKit/game_device.h>
4. 检查系统能力SystemCapability.Game.GameController是否可用

**参数准备**:
```c
// 定义设备状态变化回调函数
void OnDeviceChanged(const struct GameDevice_DeviceEvent *deviceEvent) {
    GameDevice_StatusChangedType type;
    OH_GameDevice_DeviceEvent_GetChangedType(deviceEvent, &type);
    
    GameDevice_DeviceInfo *deviceInfo = NULL;
    OH_GameDevice_DeviceEvent_GetDeviceInfo(deviceEvent, &deviceInfo);
    
    if (deviceInfo != NULL) {
        char *deviceId = NULL;
        OH_GameDevice_DeviceInfo_GetDeviceId(deviceInfo, &deviceId);
        OH_LOG_INFO(LOG_APP, "Device %{public}s status changed to %{public}d", 
                    deviceId, type);
        free(deviceId);
        OH_GameDevice_DestroyDeviceInfo(&deviceInfo);
    }
}
```

### 步骤2: 注册设备上下线监听

**示例代码**:
```c
#include <GameControllerKit/game_device.h>
#include <hilog/log.h>

// 注册设备状态变化监听
GameController_ErrorCode RegisterDeviceMonitor() {
    GameController_ErrorCode errorCode = 
        OH_GameDevice_RegisterDeviceMonitor(OnDeviceChanged);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "RegisterDeviceMonitor failed, error: %{public}d", 
                     errorCode);
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "RegisterDeviceMonitor success");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}
```

### 步骤3: 处理设备状态变化回调

**示例代码**:
```c
// 设备状态变化回调函数实现
void OnDeviceChanged(const struct GameDevice_DeviceEvent *deviceEvent) {
    if (deviceEvent == NULL) {
        OH_LOG_ERROR(LOG_APP, "DeviceEvent is NULL");
        return;
    }
    
    // 获取状态变化类型(ONLINE/OFFLINE)
    GameDevice_StatusChangedType statusType;
    GameController_ErrorCode errorCode = 
        OH_GameDevice_DeviceEvent_GetChangedType(deviceEvent, &statusType);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "GetChangedType failed: %{public}d", errorCode);
        return;
    }
    
    // 获取设备信息
    GameDevice_DeviceInfo *deviceInfo = NULL;
    errorCode = OH_GameDevice_DeviceEvent_GetDeviceInfo(deviceEvent, &deviceInfo);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS || 
        deviceInfo == NULL) {
        OH_LOG_ERROR(LOG_APP, "GetDeviceInfo failed: %{public}d", errorCode);
        return;
    }
    
    // 提取设备详细信息
    char *deviceId = NULL;
    OH_GameDevice_DeviceInfo_GetDeviceId(deviceInfo, &deviceId);
    
    char *deviceName = NULL;
    OH_GameDevice_DeviceInfo_GetName(deviceInfo, &deviceName);
    
    GameDevice_DeviceType deviceType;
    OH_GameDevice_DeviceInfo_GetDeviceType(deviceInfo, &deviceType);
    
    int32_t product = 0;
    OH_GameDevice_DeviceInfo_GetProduct(deviceInfo, &product);
    
    int32_t version = 0;
    OH_GameDevice_DeviceInfo_GetVersion(deviceInfo, &version);
    
    char *physicalAddress = NULL;
    OH_GameDevice_DeviceInfo_GetPhysicalAddress(deviceInfo, &physicalAddress);
    
    // 记录设备状态变化日志
    OH_LOG_INFO(LOG_APP, 
        "Device changed: ID=%{public}s, Name=%{public}s, Type=%{public}d, "
        "Status=%{public}d, Product=%{public}d, Version=%{public}d, Address=%{public}s",
        deviceId, deviceName, deviceType, statusType, product, version, physicalAddress);
    
    // 释放字符串内存
    if (deviceId != NULL) {
        free(deviceId);
    }
    if (deviceName != NULL) {
        free(deviceName);
    }
    if (physicalAddress != NULL) {
        free(physicalAddress);
    }
    
    // 销毁设备信息实例
    OH_GameDevice_DestroyDeviceInfo(&deviceInfo);
}
```

### 步骤4: 查询所有在线设备

**示例代码**:
```c
// 查询所有在线设备信息
GameController_ErrorCode QueryAllOnlineDevices() {
    GameDevice_AllDeviceInfos *allDeviceInfos = NULL;
    
    // 获取所有在线设备信息
    GameController_ErrorCode errorCode = 
        OH_GameDevice_GetAllDeviceInfos(&allDeviceInfos);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "GetAllDeviceInfos failed: %{public}d", errorCode);
        return errorCode;
    }
    
    if (allDeviceInfos == NULL) {
        OH_LOG_ERROR(LOG_APP, "AllDeviceInfos is NULL");
        return GameController_ErrorCode::GAME_CONTROLLER_PARAM_ERROR;
    }
    
    // 获取设备数量
    int32_t deviceCount = 0;
    errorCode = OH_GameDevice_AllDeviceInfos_GetCount(allDeviceInfos, &deviceCount);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "GetCount failed: %{public}d", errorCode);
        OH_GameDevice_DestroyAllDeviceInfos(&allDeviceInfos);
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "Total online devices: %{public}d", deviceCount);
    
    // 遍历所有设备信息
    for (int32_t idx = 0; idx < deviceCount; idx++) {
        GameDevice_DeviceInfo *deviceInfo = NULL;
        errorCode = OH_GameDevice_AllDeviceInfos_GetDeviceInfo(
            allDeviceInfos, idx, &deviceInfo);
        
        if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS || 
            deviceInfo == NULL) {
            OH_LOG_ERROR(LOG_APP, 
                "GetDeviceInfo failed for index %{public}d: %{public}d", 
                idx, errorCode);
            continue;
        }
        
        // 获取设备属性
        char *deviceId = NULL;
        OH_GameDevice_DeviceInfo_GetDeviceId(deviceInfo, &deviceId);
        
        char *deviceName = NULL;
        OH_GameDevice_DeviceInfo_GetName(deviceInfo, &deviceName);
        
        GameDevice_DeviceType deviceType;
        OH_GameDevice_DeviceInfo_GetDeviceType(deviceInfo, &deviceType);
        
        OH_LOG_INFO(LOG_APP, 
            "Device[%{public}d]: ID=%{public}s, Name=%{public}s, Type=%{public}d",
            idx, deviceId, deviceName, deviceType);
        
        // 释放字符串内存
        if (deviceId != NULL) {
            free(deviceId);
        }
        if (deviceName != NULL) {
            free(deviceName);
        }
        
        // 销毁单个设备信息实例
        OH_GameDevice_DestroyDeviceInfo(&deviceInfo);
    }
    
    // 销毁所有设备信息实例
    OH_GameDevice_DestroyAllDeviceInfos(&allDeviceInfos);
    
    OH_LOG_INFO(LOG_APP, "QueryAllOnlineDevices completed");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}
```

### 步骤5: 取消设备监听

**示例代码**:
```c
// 取消设备状态变化监听
GameController_ErrorCode UnregisterDeviceMonitor() {
    GameController_ErrorCode errorCode = OH_GameDevice_UnregisterDeviceMonitor();
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "UnregisterDeviceMonitor failed: %{public}d", errorCode);
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "UnregisterDeviceMonitor success");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}
```

### 步骤6: 错误处理

**示例代码**:
```c
// 错误处理函数
void HandleGameControllerError(GameController_ErrorCode errorCode, 
                               const char* operation) {
    switch (errorCode) {
        case GameController_ErrorCode::GAME_CONTROLLER_SUCCESS:
            OH_LOG_INFO(LOG_APP, "%{public}s success", operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_PARAM_ERROR:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s failed: Parameter error (invalid NULL pointer)", 
                operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s failed: Multimodal input system error", 
                operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_NO_MEMORY:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s failed: No memory available", 
                operation);
            break;
            
        default:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s failed: Unknown error %{public}d", 
                operation, errorCode);
            break;
    }
}
```

### 步骤7: 降级处理

**示例代码**:
```c
// 带降级处理的注册监听
GameController_ErrorCode RegisterMonitorWithFallback() {
    GameController_ErrorCode errorCode = 
        OH_GameDevice_RegisterDeviceMonitor(OnDeviceChanged);
    
    if (errorCode == GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_INFO(LOG_APP, "Register success, real-time monitoring enabled");
        return errorCode;
    }
    
    // 降级方案: 注册失败时，定期主动查询设备列表
    OH_LOG_WARN(LOG_APP, 
        "Register failed %{public}d, fallback to periodic polling", 
        errorCode);
    
    // 可以启动一个定时器，定期调用QueryAllOnlineDevices()
    // 这里仅记录日志，实际应用中需要实现定时查询机制
    
    return errorCode;
}

// 带降级处理的查询设备
GameController_ErrorCode QueryDevicesWithFallback(
    GameDevice_AllDeviceInfos** cachedInfos) {
    
    GameDevice_AllDeviceInfos *newInfos = NULL;
    GameController_ErrorCode errorCode = OH_GameDevice_GetAllDeviceInfos(&newInfos);
    
    if (errorCode == GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        // 查询成功，更新缓存
        if (*cachedInfos != NULL) {
            OH_GameDevice_DestroyAllDeviceInfos(cachedInfos);
        }
        *cachedInfos = newInfos;
        return errorCode;
    }
    
    // 降级方案: 查询失败时使用缓存的设备列表
    if (*cachedInfos != NULL) {
        OH_LOG_WARN(LOG_APP, 
            "Query failed %{public}d, using cached device list", 
            errorCode);
        return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
    }
    
    // 无缓存时返回错误
    OH_LOG_ERROR(LOG_APP, 
        "Query failed %{public}d and no cache available", 
        errorCode);
    return errorCode;
}
```

## 错误码说明

| 错误码 | 错误值 | 说明 | 解决方法 |
|-------|-------|------|---------|
| GAME_CONTROLLER_SUCCESS | 0 | 操作成功 | 无需处理 |
| GAME_CONTROLLER_PARAM_ERROR | 401 | 参数错误，通常为NULL指针 | 检查传入的指针参数是否为NULL |
| GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR | 32200001 | 多模态输入系统错误 | 检查设备连接状态，重试操作 |
| GAME_CONTROLLER_NO_MEMORY | 32200002 | 内存不足 | 释放其他资源后重试，或使用降级方案 |

## 编译和修复问题

### 依赖声明

**CMake配置示例**:
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(game_controller_demo)

# 链接GameController动态库
target_link_libraries(entry PUBLIC libohgame_controller.z.so)

# 链接hilog日志库
target_link_libraries(entry PUBLIC libhilog_ndk.z.so)
```

**build-profile.json5配置示例**:
```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": ""
    }
  },
  "targets": [
    {
      "name": "default",
      "runtimeOS": "HarmonyOS"
    }
  ]
}
```

### 环境要求
- HarmonyOS API Version: >= 21
- DevEco Studio: >= 3.1
- CMake: >= 3.4.1
- 系统能力: SystemCapability.Game.GameController

### 常见编译问题

**问题1: 头文件找不到**
```
fatal error: GameControllerKit/game_device.h: No such file or directory
```
**解决方法**:
- 确认HarmonyOS SDK版本 >= 21
- 确认已正确配置SDK路径
- 检查是否包含正确的头文件路径

**问题2: 动态库链接失败**
```
ld: cannot find -llibohgame_controller.z.so
```
**解决方法**:
- 确认CMakeLists.txt中正确添加了target_link_libraries
- 确认HarmonyOS NDK路径正确配置
- 检查库文件是否存在于SDK目录中

**问题3: 日志宏编译错误**
```
error: 'LOG_APP' was not declared in this scope
```
**解决方法**:
- 添加头文件: `#include <hilog/log.h>`
- 链接hilog库: `target_link_libraries(entry PUBLIC libhilog_ndk.z.so)`
- 确认日志域和标签已定义

**问题4: free()函数未声明**
```
error: 'free' was not declared in this scope
```
**解决方法**:
- 添加头文件: `#include <stdlib.h>` 或 `#include <cstdlib>`

## 常见问题与解决方法

### Q1: 注册监听后没有收到回调
**原因**: 设备状态未发生变化，或系统权限未授予
**解决方法**:
- 确认游戏手柄等设备已正确连接
- 检查应用是否有GameController系统能力权限
- 尝试插拔设备触发状态变化
- 使用查询接口主动获取设备列表验证功能

### Q2: 回调函数中访问设备信息崩溃
**原因**: 未正确处理NULL指针，或在释放后继续访问
**解决方法**:
- 在访问deviceInfo前检查是否为NULL
- 使用OH_GameDevice_DeviceEvent_GetDeviceInfo后立即检查errorCode
- 释放deviceInfo后不要再访问其内容
- 字符串属性用完后调用free()释放

### Q3: 查询设备返回MULTIMODAL_INPUT_ERROR
**原因**: 多模态输入子系统异常或设备状态异常
**解决方法**:
- 检查设备物理连接是否正常
- 尝试重新插拔设备
- 检查系统日志确认多模态输入服务状态
- 使用降级方案，缓存上次成功查询的结果

### Q4: 内存泄漏问题
**原因**: 未调用销毁函数释放设备信息实例
**解决方法**:
- 每次OH_GameDevice_DeviceEvent_GetDeviceInfo后必须调用OH_GameDevice_DestroyDeviceInfo
- 每次OH_GameDevice_GetAllDeviceInfos后必须调用OH_GameDevice_DestroyAllDeviceInfos
- OH_GameDevice_AllDeviceInfos_GetDeviceInfo获取的每个deviceInfo也需要单独销毁
- 字符串属性(deviceId、name等)需要调用free()释放

### Q5: 如何区分设备上线和下线
**原因**: 不清楚GameDevice_StatusChangedType枚举含义
**解决方法**:
- ONLINE (值为1): 设备上线，新设备连接
- OFFLINE (值为0): 设备下线，设备断开连接
- 在回调中调用OH_GameDevice_DeviceEvent_GetChangedType获取状态类型
- 根据状态类型执行不同的业务逻辑

### Q6: 多个设备同时插拔如何处理
**原因**: 每个设备状态变化都会触发一次回调
**解决方法**:
- 回调函数会被多次调用，每次对应一个设备
- 使用设备ID区分不同设备
- 如果需要批量处理，可以在回调中收集变化事件，延迟统一处理
- 注意回调执行时间，避免阻塞后续回调

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "operation": "monitor_device_status",
  "registered": true,
  "deviceCount": 2,
  "devices": [
    {
      "deviceId": "device_001",
      "name": "GamePad Controller",
      "type": "GAME_PAD",
      "product": 12345,
      "version": 100,
      "physicalAddress": "USB:01:02"
    },
    {
      "deviceId": "device_002",
      "name": "Xbox Controller",
      "type": "GAME_PAD",
      "product": 67890,
      "version": 200,
      "physicalAddress": "USB:03:04"
    }
  ],
  "apiUsed": [
    "OH_GameDevice_RegisterDeviceMonitor",
    "OH_GameDevice_GetAllDeviceInfos",
    "OH_GameDevice_AllDeviceInfos_GetCount",
    "OH_GameDevice_AllDeviceInfos_GetDeviceInfo",
    "OH_GameDevice_DeviceInfo_GetDeviceId",
    "OH_GameDevice_DeviceInfo_GetName",
    "OH_GameDevice_DeviceInfo_GetDeviceType",
    "OH_GameDevice_DeviceInfo_GetProduct",
    "OH_GameDevice_DeviceInfo_GetVersion",
    "OH_GameDevice_DeviceInfo_GetPhysicalAddress",
    "OH_GameDevice_DestroyDeviceInfo",
    "OH_GameDevice_DestroyAllDeviceInfos",
    "OH_GameDevice_UnregisterDeviceMonitor"
  ]
}
```

## 参考文档

- [API开发指南](references/game-controller-monitor-device.md)
- [game_device.h头文件参考](references/capi-game-device.md)
- [game_device_event.h头文件参考](references/capi-game-device-event.md)
- [GameController模块API参考](references/capi-game-controller.md)

## 完整示例代码

- [C++完整示例](assets/game_controller_monitor_demo.cpp)
- [CMakeLists.txt配置示例](assets/CMakeLists.txt)
- [module.json5配置示例](assets/module.json5)
