#include <GameControllerKit/game_pad.h>
#include <hilog/log.h>
#include <string>
#include <napi/native_api.h>

#define LOG_TAG "GamePadMonitor"
#define LOG_DOMAIN 0x0020

class GamePadMonitor {
public:
    // 注册所有手柄按键事件监听（每个按键需单独注册，回调在按键按下/抬起时被调用）
    static napi_value RegisterAllButtonMonitors(napi_env env, napi_callback_info info) {
        napi_value result;
        GameController_ErrorCode errorCode;
        
        // 注册LeftShoulder按键事件的监听回调
        errorCode = OH_GamePad_LeftShoulder_RegisterButtonInputMonitor(OnLeftShoulderButtonEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftShoulder_Register Failed: %{public}d", errorCode);
            napi_create_double(env, errorCode, &result);
            return result;
        }
        
        // 注册RightShoulder按键事件的监听回调
        errorCode = OH_GamePad_RightShoulder_RegisterButtonInputMonitor(OnRightShoulderButtonEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightShoulder_Register Failed: %{public}d", errorCode);
        }
        
        // 注册A按键事件的监听回调
        errorCode = OH_GamePad_ButtonA_RegisterButtonInputMonitor(OnButtonAEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonA_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonB_RegisterButtonInputMonitor(OnButtonBEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonB_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonX_RegisterButtonInputMonitor(OnButtonXEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonX_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonY_RegisterButtonInputMonitor(OnButtonYEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonY_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_UpButton_RegisterButtonInputMonitor(OnDpadUpEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadUp_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_DownButton_RegisterButtonInputMonitor(OnDpadDownEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadDown_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_LeftButton_RegisterButtonInputMonitor(OnDpadLeftEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadLeft_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_RightButton_RegisterButtonInputMonitor(OnDpadRightEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadRight_Register Failed: %{public}d", errorCode);
        }
        
        OH_LOG_INFO(LOG_APP, "All button monitors registered");
        napi_create_double(env, 0, &result);
        return result;
    }
    
    // 注册所有手柄轴事件监听（每个轴事件源需单独注册）
    static napi_value RegisterAllAxisMonitors(napi_env env, napi_callback_info info) {
        napi_value result;
        GameController_ErrorCode errorCode;
        
        // 注册LeftThumbstick轴事件的监听回调
        errorCode = OH_GamePad_LeftThumbstick_RegisterAxisInputMonitor(OnLeftThumbstickAxisEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftThumbstick_Register Failed: %{public}d", errorCode);
            napi_create_double(env, errorCode, &result);
            return result;
        }
        
        errorCode = OH_GamePad_RightThumbstick_RegisterAxisInputMonitor(OnRightThumbstickAxisEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightThumbstick_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_RegisterAxisInputMonitor(OnDpadAxisEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "Dpad_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_LeftTrigger_RegisterAxisInputMonitor(OnLeftTriggerAxisEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftTrigger_Register Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_RightTrigger_RegisterAxisInputMonitor(OnRightTriggerAxisEvent);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightTrigger_Register Failed: %{public}d", errorCode);
        }
        
        OH_LOG_INFO(LOG_APP, "All axis monitors registered");
        napi_create_double(env, 0, &result);
        return result;
    }
    
    // 取消注册所有按键事件监听（取消监听时无需提供回调函数参数）
    static napi_value UnregisterAllButtonMonitors(napi_env env, napi_callback_info info) {
        napi_value result;
        GameController_ErrorCode errorCode;
        
        // 取消注册LeftShoulder按键事件的监听回调
        errorCode = OH_GamePad_LeftShoulder_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftShoulder_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_RightShoulder_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightShoulder_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonA_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonA_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonB_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonB_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonX_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonX_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_ButtonY_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "ButtonY_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_UpButton_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadUp_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_DownButton_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadDown_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_LeftButton_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadLeft_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_RightButton_UnregisterButtonInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "DpadRight_Unregister Failed: %{public}d", errorCode);
        }
        
        OH_LOG_INFO(LOG_APP, "All button monitors unregistered");
        napi_create_double(env, 0, &result);
        return result;
    }
    
    // 取消注册所有轴事件监听
    static napi_value UnregisterAllAxisMonitors(napi_env env, napi_callback_info info) {
        napi_value result;
        GameController_ErrorCode errorCode;
        
        // 取消注册LeftThumbstick轴事件的监听回调
        errorCode = OH_GamePad_LeftThumbstick_UnregisterAxisInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftThumbstick_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_RightThumbstick_UnregisterAxisInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightThumbstick_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_Dpad_UnregisterAxisInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "Dpad_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_LeftTrigger_UnregisterAxisInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "LeftTrigger_Unregister Failed: %{public}d", errorCode);
        }
        
        errorCode = OH_GamePad_RightTrigger_UnregisterAxisInputMonitor();
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "RightTrigger_Unregister Failed: %{public}d", errorCode);
        }
        
        OH_LOG_INFO(LOG_APP, "All axis monitors unregistered");
        napi_create_double(env, 0, &result);
        return result;
    }

private:
    static void OnLeftShoulderButtonEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "LeftShoulder");
    }
    
    static void OnRightShoulderButtonEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "RightShoulder");
    }
    
    static void OnButtonAEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "ButtonA");
    }
    
    static void OnButtonBEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "ButtonB");
    }
    
    static void OnButtonXEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "ButtonX");
    }
    
    static void OnButtonYEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "ButtonY");
    }
    
    static void OnDpadUpEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "DpadUp");
    }
    
    static void OnDpadDownEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "DpadDown");
    }
    
    static void OnDpadLeftEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "DpadLeft");
    }
    
    static void OnDpadRightEvent(const struct GamePad_ButtonEvent *buttonEvent) {
        ProcessButtonEvent(buttonEvent, "DpadRight");
    }
    
    // LeftThumbstick轴事件回调，通过GetXAxisValue/GetYAxisValue获取X/Y轴值
    static void OnLeftThumbstickAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
        char *deviceId = nullptr;
        // 从轴事件中获取设备ID
        OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
        
        double xAxisValue = 0.0;
        // 从轴事件中获取X轴的轴值
        OH_GamePad_AxisEvent_GetXAxisValue(axisEvent, &xAxisValue);
        
        double yAxisValue = 0.0;
        // 从轴事件中获取Y轴的轴值
        OH_GamePad_AxisEvent_GetYAxisValue(axisEvent, &yAxisValue);
        
        std::int64_t actionTime = 0;
        // 从轴事件中获取动作时间
        OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
        
        OH_LOG_INFO(LOG_APP, "LeftThumbstick Axis: deviceId=%s, X=%.2f, Y=%.2f, time=%lld",
                    deviceId ? deviceId : "null", xAxisValue, yAxisValue, actionTime);
        
        // 获取的字符串类型数据需使用free()手动释放
        if (deviceId) {
            free(deviceId);
        }
    }
    
    // RightThumbstick轴事件回调，通过GetZAxisValue/GetRZAxisValue获取Z/RZ轴值
    static void OnRightThumbstickAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
        char *deviceId = nullptr;
        OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
        
        double zAxisValue = 0.0;
        // 从轴事件中获取Z轴的轴值
        OH_GamePad_AxisEvent_GetZAxisValue(axisEvent, &zAxisValue);
        
        double rzAxisValue = 0.0;
        // 从轴事件中获取RZ轴的轴值
        OH_GamePad_AxisEvent_GetRZAxisValue(axisEvent, &rzAxisValue);
        
        std::int64_t actionTime = 0;
        OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
        
        OH_LOG_INFO(LOG_APP, "RightThumbstick Axis: deviceId=%s, Z=%.2f, RZ=%.2f, time=%lld",
                    deviceId ? deviceId : "null", zAxisValue, rzAxisValue, actionTime);
        
        if (deviceId) {
            free(deviceId);
        }
    }
    
    // DPAD轴事件回调，通过GetHatXAxisValue/GetHatYAxisValue获取HatX/HatY轴值
    static void OnDpadAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
        char *deviceId = nullptr;
        OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
        
        double hatXAxisValue = 0.0;
        // 从轴事件中获取HatX轴的轴值
        OH_GamePad_AxisEvent_GetHatXAxisValue(axisEvent, &hatXAxisValue);
        
        double hatYAxisValue = 0.0;
        // 从轴事件中获取HatY轴的轴值
        OH_GamePad_AxisEvent_GetHatYAxisValue(axisEvent, &hatYAxisValue);
        
        std::int64_t actionTime = 0;
        OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
        
        OH_LOG_INFO(LOG_APP, "Dpad Axis: deviceId=%s, HatX=%.2f, HatY=%.2f, time=%lld",
                    deviceId ? deviceId : "null", hatXAxisValue, hatYAxisValue, actionTime);
        
        if (deviceId) {
            free(deviceId);
        }
    }
    
    // LeftTrigger轴事件回调，通过GetBrakeAxisValue获取Brake轴值
    static void OnLeftTriggerAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
        char *deviceId = nullptr;
        OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
        
        double brakeAxisValue = 0.0;
        // 从轴事件中获取Brake轴的轴值
        OH_GamePad_AxisEvent_GetBrakeAxisValue(axisEvent, &brakeAxisValue);
        
        std::int64_t actionTime = 0;
        OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
        
        OH_LOG_INFO(LOG_APP, "LeftTrigger Axis: deviceId=%s, Brake=%.2f, time=%lld",
                    deviceId ? deviceId : "null", brakeAxisValue, actionTime);
        
        if (deviceId) {
            free(deviceId);
        }
    }
    
    // RightTrigger轴事件回调，通过GetGasAxisValue获取Gas轴值
    static void OnRightTriggerAxisEvent(const struct GamePad_AxisEvent *axisEvent) {
        char *deviceId = nullptr;
        OH_GamePad_AxisEvent_GetDeviceId(axisEvent, &deviceId);
        
        double gasAxisValue = 0.0;
        // 从轴事件中获取Gas轴的轴值
        OH_GamePad_AxisEvent_GetGasAxisValue(axisEvent, &gasAxisValue);
        
        std::int64_t actionTime = 0;
        OH_GamePad_AxisEvent_GetActionTime(axisEvent, &actionTime);
        
        OH_LOG_INFO(LOG_APP, "RightTrigger Axis: deviceId=%s, Gas=%.2f, time=%lld",
                    deviceId ? deviceId : "null", gasAxisValue, actionTime);
        
        if (deviceId) {
            free(deviceId);
        }
    }
    
    // 处理按键事件：获取设备ID、动作类型、按键编码、按键名称、动作时间及当前按下按键信息
    static void ProcessButtonEvent(const struct GamePad_ButtonEvent *buttonEvent, const std::string &buttonName) {
        if (!buttonEvent) {
            OH_LOG_ERROR(LOG_APP, "ButtonEvent is null");
            return;
        }
        
        char *deviceId = nullptr;
        // 从按键事件中获取设备ID
        GameController_ErrorCode errorCode = OH_GamePad_ButtonEvent_GetDeviceId(buttonEvent, &deviceId);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetDeviceId Failed: %{public}d", errorCode);
            return;
        }
        
        GamePad_Button_ActionType action;
        // 从按键事件中获取按键动作类型（DOWN=按下，UP=抬起）
        errorCode = OH_GamePad_ButtonEvent_GetButtonAction(buttonEvent, &action);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetButtonAction Failed: %{public}d", errorCode);
            if (deviceId) free(deviceId);
            return;
        }
        
        std::int32_t buttonCode = 0;
        // 从按键事件中获取按键编码
        errorCode = OH_GamePad_ButtonEvent_GetButtonCode(buttonEvent, &buttonCode);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetButtonCode Failed: %{public}d", errorCode);
            if (deviceId) free(deviceId);
            return;
        }
        
        char *buttonCodeName = nullptr;
        // 从按键事件中获取按键的名称
        errorCode = OH_GamePad_ButtonEvent_GetButtonCodeName(buttonEvent, &buttonCodeName);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetButtonCodeName Failed: %{public}d", errorCode);
            if (deviceId) free(deviceId);
            return;
        }
        
        std::int64_t actionTime = 0;
        // 从按键事件中获取按键动作的时间
        errorCode = OH_GamePad_ButtonEvent_GetActionTime(buttonEvent, &actionTime);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetActionTime Failed: %{public}d", errorCode);
            if (deviceId) free(deviceId);
            if (buttonCodeName) free(buttonCodeName);
            return;
        }
        
        std::int32_t count = 0;
        // 从按键事件中获取按下的按键数量
        errorCode = OH_GamePad_PressedButtons_GetCount(buttonEvent, &count);
        if (errorCode != GAME_CONTROLLER_SUCCESS) {
            OH_LOG_ERROR(LOG_APP, "GetPressedButtonsCount Failed: %{public}d", errorCode);
            if (deviceId) free(deviceId);
            if (buttonCodeName) free(buttonCodeName);
            return;
        }
        
        std::string pressedButtonCodes;
        for (std::int32_t idx = 0; idx < count; idx++) {
            GamePad_PressedButton *pressedButton = nullptr;
            // 从按键事件中获取指定序号的按下的按键
            errorCode = OH_GamePad_PressedButtons_GetButtonInfo(buttonEvent, idx, &pressedButton);
            if (errorCode != GAME_CONTROLLER_SUCCESS || !pressedButton) {
                OH_LOG_ERROR(LOG_APP, "GetButtonInfo Failed: %{public}d", errorCode);
                continue;
            }
            
            int code = 0;
            // 从按下的按键中获取按键编码
            errorCode = OH_GamePad_PressedButton_GetButtonCode(pressedButton, &code);
            if (errorCode != GAME_CONTROLLER_SUCCESS) {
                OH_LOG_ERROR(LOG_APP, "GetPressedButtonCode Failed: %{public}d", errorCode);
                OH_GamePad_DestroyPressedButton(&pressedButton);
                continue;
            }
            
            char *name = nullptr;
            // 从按下的按键中获取按键的名称
            errorCode = OH_GamePad_PressedButton_GetButtonCodeName(pressedButton, &name);
            if (errorCode != GAME_CONTROLLER_SUCCESS) {
                OH_LOG_ERROR(LOG_APP, "GetPressedButtonName Failed: %{public}d", errorCode);
                OH_GamePad_DestroyPressedButton(&pressedButton);
                continue;
            }
            
            if (idx != 0) {
                pressedButtonCodes += ";";
            }
            pressedButtonCodes += std::to_string(code) + "|" + (name ? name : "null");
            
            if (name) {
                free(name);
            }
            // 当GamePad_PressedButton实例不再使用时销毁该实例
            OH_GamePad_DestroyPressedButton(&pressedButton);
        }
        
        OH_LOG_INFO(LOG_APP, "%{public}s: deviceId=%s, action=%d, code=%d, name=%s, time=%lld, pressedCount=%d, pressedButtons=%s",
                    buttonName.c_str(),
                    deviceId ? deviceId : "null",
                    action,
                    buttonCode,
                    buttonCodeName ? buttonCodeName : "null",
                    actionTime,
                    count,
                    pressedButtonCodes.c_str());
        
        if (deviceId) {
            free(deviceId);
        }
        if (buttonCodeName) {
            free(buttonCodeName);
        }
    }
};

EXTERN_C_START
static napi_value RegisterAllButtonMonitors(napi_env env, napi_callback_info info) {
    return GamePadMonitor::RegisterAllButtonMonitors(env, info);
}

static napi_value RegisterAllAxisMonitors(napi_env env, napi_callback_info info) {
    return GamePadMonitor::RegisterAllAxisMonitors(env, info);
}

static napi_value UnregisterAllButtonMonitors(napi_env env, napi_callback_info info) {
    return GamePadMonitor::UnregisterAllButtonMonitors(env, info);
}

static napi_value UnregisterAllAxisMonitors(napi_env env, napi_callback_info info) {
    return GamePadMonitor::UnregisterAllAxisMonitors(env, info);
}
EXTERN_C_END

static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        { "registerAllButtonMonitors", nullptr, RegisterAllButtonMonitors, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "registerAllAxisMonitors", nullptr, RegisterAllAxisMonitors, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "unregisterAllButtonMonitors", nullptr, UnregisterAllButtonMonitors, nullptr, nullptr, nullptr, napi_default, nullptr },
        { "unregisterAllAxisMonitors", nullptr, UnregisterAllAxisMonitors, nullptr, nullptr, nullptr, napi_default, nullptr },
    };
    
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}

static napi_module module = {
    .nm_version = 1,
    .nm_flags = NAPI_AUTO,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "gamepadmonitor",
    .nm_priv = nullptr,
    .reserved = { 0 },
};

extern "C" __attribute__((visibility("default"))) void NAPI_gamepadmonitor_GetModule(napi_module* module) {
    *module = module;
}