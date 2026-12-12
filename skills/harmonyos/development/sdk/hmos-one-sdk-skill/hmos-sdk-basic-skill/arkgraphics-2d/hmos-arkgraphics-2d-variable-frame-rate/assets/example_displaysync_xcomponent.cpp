#include <ace/xcomponent/native_interface_xcomponent.h>
#include <native_window/external_window.h>
#include <native_drawing/drawing_bitmap.h>
#include <native_drawing/drawing_color.h>
#include <native_drawing/drawing_canvas.h>
#include <native_drawing/drawing_pen.h>
#include <native_drawing/drawing_brush.h>
#include <native_drawing/drawing_path.h>
#include <cstdint>
#include <map>
#include <string>
#include "napi/native_api.h"

class DisplaySyncXComponent {
public:
    DisplaySyncXComponent() : component_(nullptr), window_(nullptr), width_(0), height_(0), registered_(false) {}
    
    ~DisplaySyncXComponent() {
        if (registered_ && component_ != nullptr) {
            OH_NativeXComponent_UnregisterOnFrameCallback(component_);
            registered_ = false;
        }
    }
    
    void SetComponent(OH_NativeXComponent* component) {
        component_ = component;
    }
    
    void SetWindow(void* window) {
        window_ = window;
    }
    
    int32_t SetExpectedFrameRateRange(int32_t min, int32_t max, int32_t expected) {
        if (component_ == nullptr) {
            return OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER;
        }
        
        if (min > max || expected < min || expected > max) {
            return OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER;
        }
        
        OH_NativeXComponent_ExpectedRateRange range;
        range.min = min;
        range.max = max;
        range.expected = expected;
        
        int32_t result = OH_NativeXComponent_SetExpectedFrameRateRange(component_, &range);
        if (result == OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
            frameRateRange_ = range;
        }
        return result;
    }
    
    int32_t RegisterOnFrameCallback() {
        if (component_ == nullptr) {
            return OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER;
        }
        
        if (registered_) {
            return OH_NATIVEXCOMPONENT_RESULT_SUCCESS;
        }
        
        int32_t result = OH_NativeXComponent_RegisterOnFrameCallback(component_, OnFrameCallback);
        if (result == OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
            registered_ = true;
        }
        return result;
    }
    
    int32_t UnregisterOnFrameCallback() {
        if (component_ == nullptr) {
            return OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER;
        }
        
        if (!registered_) {
            return OH_NATIVEXCOMPONENT_RESULT_SUCCESS;
        }
        
        int32_t result = OH_NativeXComponent_UnregisterOnFrameCallback(component_);
        if (result == OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
            registered_ = false;
        }
        return result;
    }
    
    bool IsRegistered() const {
        return registered_;
    }
    
    const OH_NativeXComponent_ExpectedRateRange& GetFrameRateRange() const {
        return frameRateRange_;
    }

private:
    static void OnFrameCallback(OH_NativeXComponent* component, uint64_t timestamp, uint64_t targetTimestamp) {
        auto* instance = GetInstance(component);
        if (instance == nullptr) {
            return;
        }
        
        instance->RenderFrame(timestamp, targetTimestamp);
    }
    
    static DisplaySyncXComponent* GetInstance(OH_NativeXComponent* component) {
        char id[OH_XCOMPONENT_ID_LEN_MAX + 1] = {0};
        uint64_t size = OH_XCOMPONENT_ID_LEN_MAX + 1;
        
        int32_t result = OH_NativeXComponent_GetXComponentId(component, id, &size);
        if (result != OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
            return nullptr;
        }
        
        auto it = instances_.find(std::string(id));
        return (it != instances_.end()) ? it->second : nullptr;
    }
    
    void RenderFrame(uint64_t timestamp, uint64_t targetTimestamp) {
        int32_t result = OH_NativeXComponent_GetXComponentSize(component_, window_, &width_, &height_);
        if (result != OH_NATIVEXCOMPONENT_RESULT_SUCCESS || width_ == 0 || height_ == 0) {
            return;
        }
        
        PrepareDrawing();
        CreateDrawingContent();
        RenderDrawing(width_, height_);
    }
    
    void PrepareDrawing() {
        // 初始化Drawing资源
        // 参考Drawing API文档进行具体实现
    }
    
    void CreateDrawingContent() {
        // 创建绘制内容
        // 根据业务需求实现具体绘制逻辑
    }
    
    void RenderDrawing(uint64_t width, uint64_t height) {
        // 执行绘制渲染
        // 使用Drawing API将内容渲染到NativeWindow
    }
    
    OH_NativeXComponent* component_;
    void* window_;
    uint64_t width_;
    uint64_t height_;
    bool registered_;
    OH_NativeXComponent_ExpectedRateRange frameRateRange_;
    
    static std::map<std::string, DisplaySyncXComponent*> instances_;
};

std::map<std::string, DisplaySyncXComponent*> DisplaySyncXComponent::instances_;

static napi_value NapiRegister(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    char id[OH_XCOMPONENT_ID_LEN_MAX + 1] = {0};
    size_t idSize = 0;
    napi_get_value_string_utf8(env, argv[0], id, OH_XCOMPONENT_ID_LEN_MAX + 1, &idSize);
    
    auto it = DisplaySyncXComponent::instances_.find(std::string(id));
    if (it != DisplaySyncXComponent::instances_.end()) {
        int32_t result = it->second->RegisterOnFrameCallback();
        napi_value ret;
        napi_create_int32(env, result, &ret);
        return ret;
    }
    
    napi_value ret;
    napi_create_int32(env, OH_NATIVEXCOMPONENT_RESULT_FAILED, &ret);
    return ret;
}

static napi_value NapiUnregister(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    char id[OH_XCOMPONENT_ID_LEN_MAX + 1] = {0};
    size_t idSize = 0;
    napi_get_value_string_utf8(env, argv[0], id, OH_XCOMPONENT_ID_LEN_MAX + 1, &idSize);
    
    auto it = DisplaySyncXComponent::instances_.find(std::string(id));
    if (it != DisplaySyncXComponent::instances_.end()) {
        int32_t result = it->second->UnregisterOnFrameCallback();
        napi_value ret;
        napi_create_int32(env, result, &ret);
        return ret;
    }
    
    napi_value ret;
    napi_create_int32(env, OH_NATIVEXCOMPONENT_RESULT_FAILED, &ret);
    return ret;
}

static napi_value NapiSetFrameRate(napi_env env, napi_callback_info info) {
    size_t argc = 4;
    napi_value argv[4] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    char id[OH_XCOMPONENT_ID_LEN_MAX + 1] = {0};
    size_t idSize = 0;
    napi_get_value_string_utf8(env, argv[0], id, OH_XCOMPONENT_ID_LEN_MAX + 1, &idSize);
    
    int32_t min = 0;
    napi_get_value_int32(env, argv[1], &min);
    
    int32_t max = 0;
    napi_get_value_int32(env, argv[2], &max);
    
    int32_t expected = 0;
    napi_get_value_int32(env, argv[3], &expected);
    
    auto it = DisplaySyncXComponent::instances_.find(std::string(id));
    if (it != DisplaySyncXComponent::instances_.end()) {
        int32_t result = it->second->SetExpectedFrameRateRange(min, max, expected);
        napi_value ret;
        napi_create_int32(env, result, &ret);
        return ret;
    }
    
    napi_value ret;
    napi_create_int32(env, OH_NATIVEXCOMPONENT_RESULT_FAILED, &ret);
    return ret;
}

extern "C" {
    __attribute__((visibility("default"))) void Init(napi_env env, napi_value exports) {
        napi_property_descriptor desc[] = {
            {"register", nullptr, NapiRegister, nullptr, nullptr, nullptr, napi_default, nullptr},
            {"unregister", nullptr, NapiUnregister, nullptr, nullptr, nullptr, napi_default, nullptr},
            {"setFrameRate", nullptr, NapiSetFrameRate, nullptr, nullptr, nullptr, napi_default, nullptr},
        };
        napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    }
    
    __attribute__((visibility("default"))) napi_value NAPI_GetABIVersion() {
        return nullptr;
    }
    
    __attribute__((visibility("default"))) napi_value ModuleImport(napi_env env) {
        return nullptr;
    }
}