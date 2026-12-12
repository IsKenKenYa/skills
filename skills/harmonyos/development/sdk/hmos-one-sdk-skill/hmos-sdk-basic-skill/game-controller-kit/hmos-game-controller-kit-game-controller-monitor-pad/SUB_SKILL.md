---
name: hmos-game-controller-kit-game-controller-monitor-pad
description: 监听游戏手柄按键和轴事件，支持所有按键和轴事件监听注册/取消注册，需先完成设备上下线监听，适用于游戏控制、玩家操作捕获场景
---

# 监听游戏手柄的轴和按键事件技能

## 功能描述

本技能提供游戏手柄按键事件和轴事件的监听能力，通过注册回调函数可以捕获玩家的按键操作和摇杆操作。支持以下功能：

1. **按键事件监听**：注册监听所有手柄按键事件（包括 LeftShoulder、RightShoulder、LeftTrigger、RightTrigger、ButtonMenu、ButtonHome、ButtonA、ButtonB、ButtonC、ButtonX、ButtonY、Dpad 各方向键、LeftThumbstick、RightThumbstick）

2. **轴事件监听**：注册监听所有手柄轴事件（包括 LeftThumbstick、RightThumbstick、DPAD、LeftTrigger、RightTrigger）

3. **事件信息获取**：从回调事件中获取按键编码、按键名称、按键动作类型（按下/抬起）、轴值、动作时间、设备ID等信息

4. **取消监听**：取消已注册的按键或轴事件监听

**前提条件**：必须先完成 [监听设备上下线](references/game-controller-monitor-device.md) 功能的开发。

## 使用场景

### 触发词
- "监听游戏手柄按键"
- "监听游戏手柄轴事件"
- "游戏手柄事件监听"
- "手柄按键监听"
- "手柄摇杆监听"
- "注册手柄事件回调"
- "取消手柄事件监听"
- "GamePad按键监听"
- "GamePad轴事件监听"

### 能做
- 注册监听所有手柄按键事件（16种按键）
- 注册监听所有手柄轴事件（5种轴事件源）
- 取消注册按键事件监听
- 取消注册轴事件监听
- 获取按键事件的详细信息（设备ID、按键编码、按键名称、动作类型、动作时间）
- 获取轴事件的详细信息（设备ID、轴值、轴事件来源类型、动作时间）
- 获取当前按下的所有按键信息

### 绝不做
- 不能在没有完成设备上下线监听的情况下注册事件监听
- 不能监听非游戏手柄设备的按键事件
- 不能在回调函数中执行阻塞操作或长时间耗时操作
- 不能多次注册同一个按键/轴事件监听而不取消之前的注册
- 不能使用已销毁的事件对象

### 补充
- 必须先完成监听设备上下线功能开发才能使用本技能
- 每个按键/轴事件需要单独注册监听
- 回调函数会在按键按下/抬起或摇杆操作时被调用，建议在回调中只做轻量级操作
- 注册监听前需要确保设备已上线
- 取消监听时无需提供回调函数参数
- 获取的字符串类型数据（如设备ID、按键名称）需要手动释放内存

## 调用规范和规则

### 输入约束
- 回调函数：必须提供有效的回调函数指针，不能为NULL
- 事件对象：回调函数中的事件对象指针不能为NULL
- 字符串指针：获取字符串类型数据时，需要提供有效的二级指针

### 执行约束
- 注册监听：每个按键/轴事件需要单独注册，不能批量注册
- 取消监听：取消监听时无需提供回调函数参数
- 内存释放：获取的字符串类型数据需要使用 free() 手动释放
- 错误处理：每次API调用后需要检查返回的错误码
- 资源释放：PressedButton 对象不再使用时需要调用 OH_GamePad_DestroyPressedButton() 销毁

### 内容约束
- 禁止在回调函数中：执行阻塞操作、长时间耗时操作、系统调用、内存分配/释放大量内存
- 禁止使用高危函数：禁止在回调中使用 sleep()、system()、exec() 等函数
- 禁止操作：不能修改事件对象的内容、不能销毁正在使用的事件对象
- 禁止重复注册：同一个按键/轴事件不能多次注册而不取消之前的注册

### 降级约束
- 注册失败：返回错误码时，记录错误日志并提示用户检查设备状态和权限
- 设备未上线：等待设备上线事件后再注册监听
- 回调执行异常：在回调中捕获异常并记录日志，不影响后续事件处理
- 内存不足：释放不必要的资源，提示用户检查内存状态

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认已完成设备上下线监听功能开发
2. 确认设备已上线（通过设备监听回调或查询设备列表）
3. 确认已链接动态库 libohgame_controller.z.so

**参数准备**：
```c
// 定义按键事件回调函数
void OnButtonEvent(const struct GamePad_ButtonEvent *buttonEvent) {
    // 处理按键事件
}

// 定义轴事件回调函数
void OnAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
    // 处理轴事件
}
```

### 步骤2：链接动态库和导入头文件

**链接动态库**：
```c
target_link_libraries(entry PUBLIC libohgame_controller.z.so)
```

**导入头文件**：
```c
#include <GameControllerKit/game_pad.h>
```

### 步骤3：注册按键事件监听

**示例代码（以 LeftShoulder 按键为例）**：
```c
napi_value LeftShoulder_RegisterButtonInputMonitor(napi_env env, napi_callback_info info) {
    napi_value result;
    GameController_ErrorCode errorCode =
        OH_GamePad_LeftShoulder_RegisterButtonInputMonitor(OnLeftShoulderButtonEvent);
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "LeftShoulder_RegisterButtonInputMonitor Failed, %{public}d", errorCode);
        napi_create_double(env, errorCode, &result);
        return result;
    }
    OH_LOG_INFO(LOG_APP, "LeftShoulder_RegisterButtonInputMonitor Success");
    napi_create_double(env, 0, &result);
    return result;
}

void OnLeftShoulderButtonEvent(const struct GamePad_ButtonEvent *buttonEvent) {
    char *deviceId;
    OH_GamePad_ButtonEvent_GetDeviceId(buttonEvent, &deviceId);
    
    GamePad_Button_ActionType action;
    OH_GamePad_ButtonEvent_GetButtonAction(buttonEvent, &action);
    
    std::int32_t buttonCode;
    OH_GamePad_ButtonEvent_GetButtonCode(buttonEvent, &buttonCode);
    
    char *buttonCodeName;
    OH_GamePad_ButtonEvent_GetButtonCodeName(buttonEvent, &buttonCodeName);
    
    std::int64_t actionTime;
    OH_GamePad_ButtonEvent_GetActionTime(buttonEvent, &actionTime);
    
    OH_LOG_INFO(LOG_APP, "OnButtonEvent: deviceId=%s, action=%d, code=%d, name=%s, time=%lld",
                deviceId, action, buttonCode, buttonCodeName, actionTime);
    
    free(deviceId);
    free(buttonCodeName);
}
```

**按键监听注册API列表**：
| API名称 | 描述 |
|--------|------|
| OH_GamePad_LeftShoulder_RegisterButtonInputMonitor | 注册 LeftShoulder 按键事件监听 |
| OH_GamePad_RightShoulder_RegisterButtonInputMonitor | 注册 RightShoulder 按键事件监听 |
| OH_GamePad_LeftTrigger_RegisterButtonInputMonitor | 注册 LeftTrigger 按键事件监听 |
| OH_GamePad_RightTrigger_RegisterButtonInputMonitor | 注册 RightTrigger 按键事件监听 |
| OH_GamePad_ButtonMenu_RegisterButtonInputMonitor | 注册 Menu 按键事件监听 |
| OH_GamePad_ButtonHome_RegisterButtonInputMonitor | 注册 Home 按键事件监听 |
| OH_GamePad_ButtonA_RegisterButtonInputMonitor | 注册 A 按键事件监听 |
| OH_GamePad_ButtonB_RegisterButtonInputMonitor | 注册 B 按键事件监听 |
| OH_GamePad_ButtonX_RegisterButtonInputMonitor | 注册 X 按键事件监听 |
| OH_GamePad_ButtonY_RegisterButtonInputMonitor | 注册 Y 按键事件监听 |
| OH_GamePad_ButtonC_RegisterButtonInputMonitor | 注册 C 按键事件监听 |
| OH_GamePad_Dpad_LeftButton_RegisterButtonInputMonitor | 注册方向按键向左事件监听 |
| OH_GamePad_Dpad_RightButton_RegisterButtonInputMonitor | 注册方向按键向右事件监听 |
| OH_GamePad_Dpad_UpButton_RegisterButtonInputMonitor | 注册方向按键向上事件监听 |
| OH_GamePad_Dpad_DownButton_RegisterButtonInputMonitor | 注册方向按键向下事件监听 |
| OH_GamePad_LeftThumbstick_RegisterButtonInputMonitor | 注册 LeftThumbstick 按键事件监听 |
| OH_GamePad_RightThumbstick_RegisterButtonInputMonitor | 注册 RightThumbstick 按键事件监听 |

### 步骤4：注册轴事件监听

**示例代码（以 LeftThumbstick 轴事件为例）**：
```c
napi_value LeftThumbstick_RegisterAxisInputMonitor(napi_env env, napi_callback_info info) {
    napi_value result;
    GameController_ErrorCode errorCode =
        OH_GamePad_LeftThumbstick_RegisterAxisInputMonitor(OnLeftThumbstickAxisEvent);
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "LeftThumbstick_RegisterAxisInputMonitor Failed, %{public}d", errorCode);
        napi_create_double(env, errorCode, &result);
        return result;
    }
    OH_LOG_INFO(LOG_APP, "LeftThumbstick_RegisterAxisInputMonitor Success");
    napi_create_double(env, 0, &result);
    return result;
}

void OnLeftThumbstickAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
    double xAxisValue;
    OH_GamePad_AxisEvent_GetXAxisValue(axisEvent, &xAxisValue);
    
    double yAxisValue;
    OH_GamePad_AxisEvent_GetYAxisValue(axisEvent, &yAxisValue);
    
    char *deviceId;
    OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
    
    std::int64_t actionTime;
    OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
    
    OH_LOG_INFO(LOG_APP, "OnAxisEvent: deviceId=%s, X=%.2f, Y=%.2f, time=%lld",
                deviceId, xAxisValue, yAxisValue, actionTime);
    
    free(deviceId);
}
```

**轴事件监听注册API列表**：
| API名称 | 描述 |
|--------|------|
| OH_GamePad_LeftTrigger_RegisterAxisInputMonitor | 注册 LeftTrigger 轴事件监听 |
| OH_GamePad_RightTrigger_RegisterAxisInputMonitor | 注册 RightTrigger 轴事件监听 |
| OH_GamePad_Dpad_RegisterAxisInputMonitor | 注册 DPAD 轴事件监听 |
| OH_GamePad_LeftThumbstick_RegisterAxisInputMonitor | 注册 LeftThumbstick 轴事件监听 |
| OH_GamePad_RightThumbstick_RegisterAxisInputMonitor | 注册 RightThumbstick 轴事件监听 |

**物理轴及其对应的轴值获取接口**：
| 物理轴 | 轴值获取接口 |
|--------|-------------|
| LeftThumbstick | OH_GamePad_AxisEvent_GetXAxisValue（X轴）、OH_GamePad_AxisEvent_GetYAxisValue（Y轴） |
| RightThumbstick | OH_GamePad_AxisEvent_GetZAxisValue（Z轴）、OH_GamePad_AxisEvent_GetRZAxisValue（RZ轴） |
| DPAD | OH_GamePad_AxisEvent_GetHatXAxisValue（HatX轴）、OH_GamePad_AxisEvent_GetHatYAxisValue（HatY轴） |
| LeftTrigger | OH_GamePad_AxisEvent_GetBrakeAxisValue（Brake轴） |
| RightTrigger | OH_GamePad_AxisEvent_GetGasAxisValue（Gas轴） |

### 步骤5：获取按键事件的详细信息

**示例代码**：
```c
void OnButtonEvent(const struct GamePad_ButtonEvent *buttonEvent, const std::string &buttonName) {
    std::string temp;
    temp.append("OnButtonEvent:").append(buttonName);
    
    // 获取设备ID
    char *deviceId;
    OH_GamePad_ButtonEvent_GetDeviceId(buttonEvent, &deviceId);
    temp.append(" ,deviceId:").append(deviceId);
    free(deviceId);
    
    // 获取按键动作类型（按下/抬起）
    GamePad_Button_ActionType action;
    OH_GamePad_ButtonEvent_GetButtonAction(buttonEvent, &action);
    temp.append(" ,action:").append(std::to_string(action));
    
    // 获取按键编码
    std::int32_t buttonCode;
    OH_GamePad_ButtonEvent_GetButtonCode(buttonEvent, &buttonCode);
    temp.append(" ,code:").append(std::to_string(buttonCode));
    
    // 获取按键名称
    char *buttonCodeName;
    OH_GamePad_ButtonEvent_GetButtonCodeName(buttonEvent, &buttonCodeName);
    temp.append(" ,codeName:").append(buttonCodeName);
    free(buttonCodeName);
    
    // 获取动作时间
    std::int64_t actionTime;
    OH_GamePad_ButtonEvent_GetActionTime(buttonEvent, &actionTime);
    temp.append(" ,actionTime:").append(std::to_string(actionTime));
    
    // 获取当前按下的按键数量
    std::int32_t count;
    OH_GamePad_PressedButtons_GetCount(buttonEvent, &count);
    temp.append(" ,count:").append(std::to_string(count));
    
    // 获取所有按下的按键信息
    std::string pressedButtonCodes;
    for (std::int32_t idx = 0; idx < count; idx++) {
        GamePad_PressedButton *pressedButton;
        OH_GamePad_PressedButtons_GetButtonInfo(buttonEvent, idx, &pressedButton);
        
        int code;
        OH_GamePad_PressedButton_GetButtonCode(pressedButton, &code);
        
        char *name;
        OH_GamePad_PressedButton_GetButtonCodeName(pressedButton, &name);
        
        if (idx != 0) {
            pressedButtonCodes = pressedButtonCodes.append(";");
        }
        pressedButtonCodes = pressedButtonCodes.append(std::to_string(code) + "|").append(name);
        
        free(name);
        OH_GamePad_DestroyPressedButton(&pressedButton);
    }
    temp.append(" ,pressedButtonCodes:").append(pressedButtonCodes);
    
    OH_LOG_INFO(LOG_APP, "%{public}s", temp.c_str());
}
```

### 步骤6：取消注册监听

**取消按键事件监听示例（以 LeftShoulder 为例）**：
```c
napi_value LeftShoulder_UnregisterButtonInputMonitor(napi_env env, napi_callback_info info) {
    napi_value result;
    GameController_ErrorCode errorCode = OH_GamePad_LeftShoulder_UnregisterButtonInputMonitor();
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "LeftShoulder_UnregisterButtonInputMonitor Failed, %{public}d", errorCode);
        napi_create_double(env, errorCode, &result);
        return result;
    }
    OH_LOG_INFO(LOG_APP, "LeftShoulder_UnregisterButtonInputMonitor Success");
    napi_create_double(env, 0, &result);
    return result;
}
```

**取消轴事件监听示例（以 LeftThumbstick 为例）**：
```c
napi_value LeftThumbstick_UnregisterAxisInputMonitor(napi_env env, napi_callback_info info) {
    napi_value result;
    GameController_ErrorCode errorCode = OH_GamePad_LeftThumbstick_UnregisterAxisInputMonitor();
    if (errorCode != GameController_ErrorCode::GAME_CONTROLLER_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "LeftThumbstick_UnregisterAxisInputMonitor Failed, %{public}d", errorCode);
        napi_create_double(env, errorCode, &result);
        return result;
    }
    OH_LOG_INFO(LOG_APP, "LeftThumbstick_UnregisterAxisInputMonitor Success");
    napi_create_double(env, 0, &result);
    return result;
}
```

### 步骤7：错误处理

**错误处理代码**：
```c
GameController_ErrorCode errorCode = OH_GamePad_LeftShoulder_RegisterButtonInputMonitor(callback);
switch (errorCode) {
    case GameController_ErrorCode::GAME_CONTROLLER_SUCCESS:
        OH_LOG_INFO(LOG_APP, "RegisterButtonInputMonitor Success");
        break;
    case GameController_ErrorCode::GAME_CONTROLLER_PARAM_ERROR:
        OH_LOG_ERROR(LOG_APP, "RegisterButtonInputMonitor Failed: Parameter error (callback is null)");
        break;
    case GameController_ErrorCode::GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR:
        OH_LOG_ERROR(LOG_APP, "RegisterButtonInputMonitor Failed: Multimodal input error");
        break;
    case GameController_ErrorCode::GAME_CONTROLLER_NO_MEMORY:
        OH_LOG_ERROR(LOG_APP, "RegisterButtonInputMonitor Failed: No memory");
        break;
    default:
        OH_LOG_ERROR(LOG_APP, "RegisterButtonInputMonitor Failed: Unknown error %{public}d", errorCode);
        break;
}
```

## 错误码说明

| 错误码 | 数值 | 说明 | 解决方法 |
|-------|------|------|---------|
| GAME_CONTROLLER_SUCCESS | 0 | 成功 | 无需处理 |
| GAME_CONTROLLER_PARAM_ERROR | 401 | 参数非法 | 检查回调函数是否为NULL，检查事件对象指针是否为NULL |
| GAME_CONTROLLER_MULTIMODAL_INPUT_ERROR | 32200001 | 查询多模输入中所有设备信息失败 | 检查设备是否已连接，检查多模输入服务状态 |
| GAME_CONTROLLER_NO_MEMORY | 32200002 | 设备内存不足 | 释放不必要的资源，检查内存使用情况 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "libohgame_controller.z.so": "系统库"
  }
}
```

**CMakeLists.txt 配置**：
```cmake
target_link_libraries(entry PUBLIC libohgame_controller.z.so)
```

### 环境要求
- HarmonyOS API版本：>= 21
- 系统能力：SystemCapability.Game.GameController
- 开发语言：C/C++
- NDK版本：支持 HarmonyOS Native API

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: GameControllerKit/game_pad.h: No such file or directory
```
**解决方法**：
- 确认已安装 HarmonyOS NDK
- 确认头文件路径正确：`GameControllerKit/game_pad.h`
- 检查 CMakeLists.txt 中的 include 路径配置

**问题2：链接库失败**
```
undefined reference to 'OH_GamePad_LeftShoulder_RegisterButtonInputMonitor'
```
**解决方法**：
- 确认已在 CMakeLists.txt 中添加链接库：`target_link_libraries(entry PUBLIC libohgame_controller.z.so)`
- 确认系统已安装 libohgame_controller.z.so 动态库

**问题3：回调函数类型不匹配**
```
error: cannot convert 'void (*)(GamePad_ButtonEvent*)' to 'GamePad_ButtonInputMonitorCallback'
```
**解决方法**：
- 确认回调函数签名正确：`void (*)(const struct GamePad_ButtonEvent *)`
- 回调函数参数必须使用 `const struct GamePad_ButtonEvent *` 类型

**问题4：内存泄漏**
```
Memory leak detected in callback function
```
**解决方法**：
- 确保所有通过 `OH_GamePad_ButtonEvent_GetDeviceId()` 等函数获取的字符串都已使用 `free()` 释放
- 确保 PressedButton 对象使用 `OH_GamePad_DestroyPressedButton()` 销毁

## 常见问题与解决方法

### Q1：注册监听失败，返回参数错误
**原因**：回调函数参数为NULL或回调函数签名不正确
**解决方法**：
- 检查回调函数指针是否为NULL
- 确认回调函数签名正确：`void callback(const struct GamePad_ButtonEvent *)` 或 `void callback(const struct GamePad_AxisEvent *)`
- 确认回调函数已正确定义

### Q2：回调函数没有被调用
**原因**：设备未上线或监听未注册成功
**解决方法**：
- 确认设备已通过设备监听回调检测到上线
- 检查注册监听的返回值是否为 GAME_CONTROLLER_SUCCESS
- 确认回调函数已正确传递给注册接口

### Q3：获取的字符串数据导致内存泄漏
**原因**：获取的字符串类型数据没有手动释放内存
**解决方法**：
- 所有通过 `OH_GamePad_ButtonEvent_GetDeviceId()`、`OH_GamePad_ButtonEvent_GetButtonCodeName()` 等函数获取的字符串必须使用 `free()` 释放
- 释放时机：在使用完字符串数据后立即释放，不要在回调函数返回后再释放

### Q4：PressedButton 对象导致程序崩溃
**原因**：PressedButton 对象使用后没有销毁或销毁时机不对
**解决方法**：
- 使用 `OH_GamePad_DestroyPressedButton()` 销毁 PressedButton 对象
- 销毁时机：在使用完 PressedButton 对象后立即销毁
- 不要销毁正在使用的 PressedButton 对象

### Q5：多次注册同一个按键监听导致异常
**原因**：同一个按键事件监听被多次注册
**解决方法**：
- 注册前先取消之前的监听：调用 `OH_GamePad_xxx_UnregisterButtonInputMonitor()` 取消监听
- 避免重复注册同一个按键事件监听
- 使用全局状态管理监听状态

### Q6：回调函数执行时间过长导致性能问题
**原因**：回调函数中执行了耗时操作
**解决方法**：
- 回调函数中只执行轻量级操作（如记录日志、更新状态）
- 避免在回调中执行阻塞操作、系统调用、大量内存分配
- 耗时操作应该异步处理或放到其他线程

### Q7：轴值获取不正确
**原因**：使用了错误的轴值获取接口
**解决方法**：
- 确认轴事件来源类型（通过 `OH_GamePad_AxisEvent_GetAxisSourceType()`）
- 根据轴事件来源类型选择正确的轴值获取接口：
  - LeftThumbstick：使用 `GetXAxisValue` 和 `GetYAxisValue`
  - RightThumbstick：使用 `GetZAxisValue` 和 `GetRZAxisValue`
  - DPAD：使用 `GetHatXAxisValue` 和 `GetHatYAxisValue`
  - LeftTrigger：使用 `GetBrakeAxisValue`
  - RightTrigger：使用 `GetGasAxisValue`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "buttonMonitors": [
    {
      "buttonName": "LeftShoulder",
      "errorCode": 0,
      "message": "RegisterButtonInputMonitor Success"
    }
  ],
  "axisMonitors": [
    {
      "axisName": "LeftThumbstick",
      "errorCode": 0,
      "message": "RegisterAxisInputMonitor Success"
    }
  ],
  "apiUsed": [
    "OH_GamePad_LeftShoulder_RegisterButtonInputMonitor",
    "OH_GamePad_LeftThumbstick_RegisterAxisInputMonitor",
    "OH_GamePad_ButtonEvent_GetDeviceId",
    "OH_GamePad_ButtonEvent_GetButtonAction",
    "OH_GamePad_ButtonEvent_GetButtonCode",
    "OH_GamePad_ButtonEvent_GetButtonCodeName",
    "OH_GamePad_ButtonEvent_GetActionTime",
    "OH_GamePad_PressedButtons_GetCount",
    "OH_GamePad_PressedButtons_GetButtonInfo",
    "OH_GamePad_PressedButton_GetButtonCode",
    "OH_GamePad_PressedButton_GetButtonCodeName",
    "OH_GamePad_DestroyPressedButton",
    "OH_GamePad_AxisEvent_GetDeviceId",
    "OH_GamePad_AxisEvent_GetAxisSourceType",
    "OH_GamePad_AxisEvent_GetXAxisValue",
    "OH_GamePad_AxisEvent_GetYAxisValue",
    "OH_GamePad_AxisEvent_GetZAxisValue",
    "OH_GamePad_AxisEvent_GetRZAxisValue",
    "OH_GamePad_AxisEvent_GetHatXAxisValue",
    "OH_GamePad_AxisEvent_GetHatYAxisValue",
    "OH_GamePad_AxisEvent_GetBrakeAxisValue",
    "OH_GamePad_AxisEvent_GetGasAxisValue",
    "OH_GamePad_AxisEvent_GetActionTime",
    "OH_GamePad_LeftShoulder_UnregisterButtonInputMonitor",
    "OH_GamePad_LeftThumbstick_UnregisterAxisInputMonitor"
  ]
}
```

## 参考文档

- [API开发指南](references/game-controller-monitor-pad.md) - 监听游戏手柄的轴和按键事件开发指南
- [API参考说明](references/capi-game-controller.md) - GameController模块API参考

## 完整示例代码

- [C++示例代码](assets/game_pad_monitor_example.cpp) - 完整的游戏手柄按键和轴事件监听示例
- [配置文件示例](assets/cmakelists_example.txt) - CMakeLists.txt配置示例
