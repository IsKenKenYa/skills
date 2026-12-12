/**
 * @file game_controller_monitor_demo.cpp
 * @brief Game Controller Kit - 监听设备上下线完整示例
 * @version 1.0
 * @date 2026-07-03
 * 
 * 本示例展示如何使用Game Controller Kit的C API监听游戏设备的上下线事件，
 * 以及查询当前所有在线设备的信息。
 */

#include <GameControllerKit/game_device.h>
#include <hilog/log.h>
#include <cstdlib>
#include <string>

// 定义日志域和标签
#undef LOG_DOMAIN
#undef LOG_TAG
#define LOG_DOMAIN 0x3200  // Game domain
#define LOG_TAG "GameController"

/**
 * @brief 设备状态变化回调函数
 * @param deviceEvent 设备状态变化事件指针
 * 
 * 当设备上线或下线时，系统会调用此回调函数通知应用。
 * 注意：此函数可能在非主线程执行，需要注意线程安全。
 */
void OnDeviceChanged(const struct GameDevice_DeviceEvent *deviceEvent) {
    if (deviceEvent == nullptr) {
        OH_LOG_ERROR(LOG_APP, "OnDeviceChanged: deviceEvent is NULL");
        return;
    }
    
    // 获取状态变化类型(ONLINE=1/OFFLINE=0)
    GameDevice_StatusChangedType statusType;
    GameController_ErrorCode errorCode = 
        OH_GameDevice_DeviceEvent_GetChangedType(deviceEvent, &statusType);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "OnDeviceChanged: GetChangedType failed, error=%{public}d", 
            errorCode);
        return;
    }
    
    // 获取设备信息
    GameDevice_DeviceInfo *deviceInfo = nullptr;
    errorCode = OH_GameDevice_DeviceEvent_GetDeviceInfo(deviceEvent, &deviceInfo);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS || 
        deviceInfo == nullptr) {
        OH_LOG_ERROR(LOG_APP, 
            "OnDeviceChanged: GetDeviceInfo failed, error=%{public}d", 
            errorCode);
        return;
    }
    
    // 提取设备详细信息
    char *deviceId = nullptr;
    OH_GameDevice_DeviceInfo_GetDeviceId(deviceInfo, &deviceId);
    
    char *deviceName = nullptr;
    OH_GameDevice_DeviceInfo_GetName(deviceInfo, &deviceName);
    
    GameDevice_DeviceType deviceType;
    OH_GameDevice_DeviceInfo_GetDeviceType(deviceInfo, &deviceType);
    
    int32_t product = 0;
    OH_GameDevice_DeviceInfo_GetProduct(deviceInfo, &product);
    
    int32_t version = 0;
    OH_GameDevice_DeviceInfo_GetVersion(deviceInfo, &version);
    
    char *physicalAddress = nullptr;
    OH_GameDevice_DeviceInfo_GetPhysicalAddress(deviceInfo, &physicalAddress);
    
    // 记录设备状态变化
    const char* statusStr = (statusType == GameDevice_StatusChangedType::ONLINE) ? 
                            "ONLINE" : "OFFLINE";
    const char* typeStr = (deviceType == GameDevice_DeviceType::GAME_PAD) ? 
                          "GAME_PAD" : "UNKNOWN";
    
    OH_LOG_INFO(LOG_APP, 
        "Device changed: ID=%{public}s, Name=%{public}s, Type=%{public}s, "
        "Status=%{public}s, Product=%{public}d, Version=%{public}d, Address=%{public}s",
        deviceId ? deviceId : "NULL",
        deviceName ? deviceName : "NULL",
        typeStr,
        statusStr,
        product,
        version,
        physicalAddress ? physicalAddress : "NULL");
    
    // 释放字符串内存
    if (deviceId != nullptr) {
        free(deviceId);
        deviceId = nullptr;
    }
    if (deviceName != nullptr) {
        free(deviceName);
        deviceName = nullptr;
    }
    if (physicalAddress != nullptr) {
        free(physicalAddress);
        physicalAddress = nullptr;
    }
    
    // 销毁设备信息实例(重要:必须释放避免内存泄漏)
    OH_GameDevice_DestroyDeviceInfo(&deviceInfo);
    deviceInfo = nullptr;
}

/**
 * @brief 注册设备状态变化监听
 * @return GameController_ErrorCode 错误码
 * 
 * 注册后，当设备插拔时，系统会调用OnDeviceChanged回调函数。
 */
GameController_ErrorCode RegisterDeviceMonitor() {
    OH_LOG_INFO(LOG_APP, "Registering device monitor...");
    
    GameController_ErrorCode errorCode = 
        OH_GameDevice_RegisterDeviceMonitor(OnDeviceChanged);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "RegisterDeviceMonitor failed, error=%{public}d", 
            errorCode);
        HandleError(errorCode, "RegisterDeviceMonitor");
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "RegisterDeviceMonitor success");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}

/**
 * @brief 查询所有在线设备信息
 * @return GameController_ErrorCode 错误码
 * 
 * 获取当前所有在线设备的详细信息列表。
 */
GameController_ErrorCode QueryAllOnlineDevices() {
    OH_LOG_INFO(LOG_APP, "Querying all online devices...");
    
    GameDevice_AllDeviceInfos *allDeviceInfos = nullptr;
    
    // 获取所有在线设备信息
    GameController_ErrorCode errorCode = 
        OH_GameDevice_GetAllDeviceInfos(&allDeviceInfos);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "GetAllDeviceInfos failed, error=%{public}d", 
            errorCode);
        HandleError(errorCode, "GetAllDeviceInfos");
        return errorCode;
    }
    
    if (allDeviceInfos == nullptr) {
        OH_LOG_ERROR(LOG_APP, "AllDeviceInfos is NULL");
        return GameController_ErrorCode::GAME_CONTROLLER_PARAM_ERROR;
    }
    
    // 获取设备数量
    int32_t deviceCount = 0;
    errorCode = OH_GameDevice_AllDeviceInfos_GetCount(allDeviceInfos, &deviceCount);
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "GetCount failed, error=%{public}d", 
            errorCode);
        OH_GameDevice_DestroyAllDeviceInfos(&allDeviceInfos);
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "Total online devices: %{public}d", deviceCount);
    
    // 遍历所有设备并打印详细信息
    for (int32_t idx = 0; idx < deviceCount; idx++) {
        GameDevice_DeviceInfo *deviceInfo = nullptr;
        errorCode = OH_GameDevice_AllDeviceInfos_GetDeviceInfo(
            allDeviceInfos, idx, &deviceInfo);
        
        if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS || 
            deviceInfo == nullptr) {
            OH_LOG_ERROR(LOG_APP, 
                "GetDeviceInfo failed for index %{public}d, error=%{public}d", 
                idx, errorCode);
            continue;
        }
        
        // 提取并打印设备属性
        PrintDeviceInfo(deviceInfo, idx);
        
        // 销毁单个设备信息实例(重要:每个deviceInfo都需要单独释放)
        OH_GameDevice_DestroyDeviceInfo(&deviceInfo);
        deviceInfo = nullptr;
    }
    
    // 销毁所有设备信息实例(重要:最后释放)
    OH_GameDevice_DestroyAllDeviceInfos(&allDeviceInfos);
    allDeviceInfos = nullptr;
    
    OH_LOG_INFO(LOG_APP, "QueryAllOnlineDevices completed");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}

/**
 * @brief 打印单个设备的详细信息
 * @param deviceInfo 设备信息指针
 * @param index 设备索引
 */
void PrintDeviceInfo(GameDevice_DeviceInfo *deviceInfo, int32_t index) {
    if (deviceInfo == nullptr) {
        OH_LOG_ERROR(LOG_APP, "PrintDeviceInfo: deviceInfo is NULL");
        return;
    }
    
    char *deviceId = nullptr;
    OH_GameDevice_DeviceInfo_GetDeviceId(deviceInfo, &deviceId);
    
    char *deviceName = nullptr;
    OH_GameDevice_DeviceInfo_GetName(deviceInfo, &deviceName);
    
    GameDevice_DeviceType deviceType;
    OH_GameDevice_DeviceInfo_GetDeviceType(deviceInfo, &deviceType);
    
    int32_t product = 0;
    OH_GameDevice_DeviceInfo_GetProduct(deviceInfo, &product);
    
    int32_t version = 0;
    OH_GameDevice_DeviceInfo_GetVersion(deviceInfo, &version);
    
    char *physicalAddress = nullptr;
    OH_GameDevice_DeviceInfo_GetPhysicalAddress(deviceInfo, &physicalAddress);
    
    const char* typeStr = (deviceType == GameDevice_DeviceType::GAME_PAD) ? 
                          "GAME_PAD" : "UNKNOWN";
    
    OH_LOG_INFO(LOG_APP, 
        "Device[%{public}d]: ID=%{public}s, Name=%{public}s, Type=%{public}s, "
        "Product=%{public}d, Version=%{public}d, Address=%{public}s",
        index,
        deviceId ? deviceId : "NULL",
        deviceName ? deviceName : "NULL",
        typeStr,
        product,
        version,
        physicalAddress ? physicalAddress : "NULL");
    
    // 释放字符串内存
    if (deviceId != nullptr) {
        free(deviceId);
    }
    if (deviceName != nullptr) {
        free(deviceName);
    }
    if (physicalAddress != nullptr) {
        free(physicalAddress);
    }
}

/**
 * @brief 取消设备状态变化监听
 * @return GameController_ErrorCode 错误码
 * 
 * 取消监听后不会再收到设备变化通知。
 */
GameController_ErrorCode UnregisterDeviceMonitor() {
    OH_LOG_INFO(LOG_APP, "Unregistering device monitor...");
    
    GameController_ErrorCode errorCode = OH_GameDevice_UnregisterDeviceMonitor();
    
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, 
            "UnregisterDeviceMonitor failed, error=%{public}d", 
            errorCode);
        HandleError(errorCode, "UnregisterDeviceMonitor");
        return errorCode;
    }
    
    OH_LOG_INFO(LOG_APP, "UnregisterDeviceMonitor success");
    return GameController_ErrorCode::GAME_CONTROLLER_SUCCESS;
}

/**
 * @brief 处理GameController错误码
 * @param errorCode 错误码
 * @param operation 操作名称
 */
void HandleError(GameController_ErrorCode errorCode, const char* operation) {
    switch (errorCode) {
        case GameController_ErrorCode::GAME_CONTROLLER_SUCCESS:
            OH_LOG_INFO(LOG_APP, "%{public}s: Success", operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_PARAM_ERROR:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s: Parameter error (invalid NULL pointer)", 
                operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s: Multimodal input system error", 
                operation);
            break;
            
        case GameController_ErrorCode::GAME_CONTROLLER_NO_MEMORY:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s: No memory available", 
                operation);
            break;
            
        default:
            OH_LOG_ERROR(LOG_APP, 
                "%{public}s: Unknown error %{public}d", 
                operation, static_cast<int>(errorCode));
            break;
    }
}

/**
 * @brief 完整演示流程
 * 
 * 1. 注册设备监听
 * 2. 查询当前在线设备
 * 3. 等待设备状态变化(模拟)
 * 4. 再次查询设备列表
 * 5. 取消设备监听
 */
void RunDemo() {
    OH_LOG_INFO(LOG_APP, "=== Game Controller Device Monitor Demo ===");
    
    // 步骤1: 注册设备状态变化监听
    GameController_ErrorCode errorCode = RegisterDeviceMonitor();
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Demo failed at RegisterDeviceMonitor");
        return;
    }
    
    // 步骤2: 查询当前所有在线设备
    errorCode = QueryAllOnlineDevices();
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_WARN(LOG_APP, "QueryAllOnlineDevices failed, but monitor is active");
    }
    
    // 步骤3: 模拟等待设备状态变化
    // 实际应用中，当用户插拔设备时，OnDeviceChanged会被自动调用
    OH_LOG_INFO(LOG_APP, 
        "Monitor active. Plug/unplug devices to see status changes...");
    // 在实际应用中，这里可以等待用户操作或继续其他业务逻辑
    
    // 步骤4: 再次查询设备列表验证变化
    OH_LOG_INFO(LOG_APP, "Re-querying devices after potential changes...");
    errorCode = QueryAllOnlineDevices();
    
    // 步骤5: 取消设备监听
    errorCode = UnregisterDeviceMonitor();
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "Demo failed at UnregisterDeviceMonitor");
    }
    
    OH_LOG_INFO(LOG_APP, "=== Demo completed ===");
}

/**
 * @brief 主函数入口
 * @return int 执行结果
 */
int main() {
    OH_LOG_INFO(LOG_APP, "Starting Game Controller Monitor Demo...");
    
    // 运行完整演示
    RunDemo();
    
    OH_LOG_INFO(LOG_APP, "Demo finished");
    return 0;
}