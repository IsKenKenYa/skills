#include <native_display_soloist/native_display_soloist.h>
#include <ace/xcomponent/native_interface_xcomponent.h>
#include <native_window/external_window.h>
#include <native_drawing/drawing_bitmap.h>
#include <native_drawing/drawing_canvas.h>
#include <native_drawing/drawing_pen.h>
#include <native_drawing/drawing_brush.h>
#include <native_drawing/drawing_path.h>
#include <native_drawing/drawing_color.h>
#include <native_drawing/drawing_types.h>
#include "napi/native_api.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <map>
#include <string>

#define SAMPLE_LOGI(...) printf(__VA_ARGS__); printf("\n")
#define SAMPLE_LOGE(...) printf("[ERROR] "); printf(__VA_ARGS__); printf("\n")
#define SAMPLE_LOGW(...) printf("[WARN] "); printf(__VA_ARGS__); printf("\n")

#define OH_XCOMPONENT_ID_LEN_MAX 128
#define OH_NATIVEXCOMPONENT_RESULT_SUCCESS 0

struct UserData {
    OH_NativeXComponent* xComponent;
    OHNativeWindow* nativeWindow;
    std::string id;
    int instanceId;
};

static std::map<std::string, OH_DisplaySoloist*> g_displaySoloistMap;
static std::map<std::string, UserData*> g_userDataMap;

static int PrepareDrawingResources(UserData* userData, uint64_t* width, uint64_t* height);
static void DrawFrame(UserData* userData, uint64_t width, uint64_t height, long long timestamp);

static void OnFrameCallback(long long timestamp, long long targetTimestamp, void* data) {
    if (data == nullptr) {
        SAMPLE_LOGE("OnFrameCallback: data is NULL");
        return;
    }

    UserData* userData = static_cast<UserData*>(data);
    OH_NativeXComponent* xComponent = userData->xComponent;
    
    if (xComponent == nullptr) {
        SAMPLE_LOGE("OnFrameCallback: xComponent is NULL");
        return;
    }

    uint64_t width = 0;
    uint64_t height = 0;
    
    OHNativeWindow* nativeWindow = userData->nativeWindow;
    int32_t result = OH_NativeXComponent_GetXComponentSize(xComponent, nativeWindow, &width, &height);
    
    if (result == OH_NATIVEXCOMPONENT_RESULT_SUCCESS && width > 0 && height > 0) {
        DrawFrame(userData, width, height, timestamp);
    } else {
        SAMPLE_LOGE("OnFrameCallback: Failed to get XComponent size");
    }
}

static int PrepareDrawingResources(UserData* userData, uint64_t* width, uint64_t* height) {
    if (userData == nullptr || userData->xComponent == nullptr) {
        SAMPLE_LOGE("PrepareDrawingResources: Invalid parameters");
        return -1;
    }

    int32_t result = OH_NativeXComponent_GetXComponentSize(
        userData->xComponent, 
        userData->nativeWindow, 
        width, 
        height
    );
    
    if (result != OH_NATIVEXCOMPONENT_RESULT_SUCCESS) {
        SAMPLE_LOGE("PrepareDrawingResources: Failed to get XComponent size");
        return -1;
    }

    SAMPLE_LOGI("PrepareDrawingResources: width=%llu, height=%llu", *width, *height);
    return 0;
}

static void DrawFrame(UserData* userData, uint64_t width, uint64_t height, long long timestamp) {
    if (userData == nullptr || userData->nativeWindow == nullptr) {
        return;
    }

    OH_Drawing_Bitmap* bitmap = OH_Drawing_BitmapCreate();
    OH_Drawing_BitmapFormat format = {COLOR_FORMAT_RGBA_8888, ALPHA_FORMAT_OPAQUE};
    OH_Drawing_BitmapBuild(bitmap, width, height, &format);

    OH_Drawing_Canvas* canvas = OH_Drawing_CanvasCreate();
    OH_Drawing_CanvasBind(canvas, bitmap);
    
    OH_Drawing_CanvasClear(canvas, OH_Drawing_ColorSetArgb(0xFF, 0xFF, 0xFF, 0xFF));

    OH_Drawing_Pen* pen = OH_Drawing_PenCreate();
    OH_Drawing_PenSetAntiAlias(pen, true);
    OH_Drawing_PenSetColor(pen, OH_Drawing_ColorSetArgb(0xFF, 0x00, 0x00, 0xFF));
    OH_Drawing_PenSetWidth(pen, 10);
    OH_Drawing_CanvasAttachPen(canvas, pen);

    OH_Drawing_Brush* brush = OH_Drawing_BrushCreate();
    OH_Drawing_BrushSetColor(brush, OH_Drawing_ColorSetArgb(0xFF, 0xFF, 0x00, 0x00));
    OH_Drawing_CanvasAttachBrush(canvas, brush);

    OH_Drawing_Path* path = OH_Drawing_PathCreate();
    
    long long offset = (timestamp / 1000000) % 100;
    float x = static_cast<float>((offset * width) / 100);
    float y = static_cast<float>(height / 2);
    
    OH_Drawing_PathMoveTo(path, x - 50, y);
    OH_Drawing_PathLineTo(path, x + 50, y);
    OH_Drawing_CanvasDrawPath(canvas, path);

    OH_Drawing_PathDestroy(path);
    OH_Drawing_BrushDestroy(brush);
    OH_Drawing_PenDestroy(pen);
    OH_Drawing_CanvasDestroy(canvas);
    OH_Drawing_BitmapDestroy(bitmap);
}

class DisplaySoloistManager {
public:
    static DisplaySoloistManager& GetInstance() {
        static DisplaySoloistManager instance;
        return instance;
    }

    int CreateDisplaySoloist(const std::string& id, bool useExclusiveThread) {
        if (g_displaySoloistMap.find(id) != g_displaySoloistMap.end()) {
            SAMPLE_LOGW("DisplaySoloistManager: Instance %s already exists", id.c_str());
            return 0;
        }

        OH_DisplaySoloist* displaySoloist = OH_DisplaySoloist_Create(useExclusiveThread);
        if (displaySoloist == nullptr) {
            SAMPLE_LOGE("DisplaySoloistManager: Failed to create DisplaySoloist for %s", id.c_str());
            return -1;
        }

        g_displaySoloistMap[id] = displaySoloist;
        SAMPLE_LOGI("DisplaySoloistManager: Created DisplaySoloist for %s", id.c_str());
        return 0;
    }

    int SetFrameRateRange(const std::string& id, int32_t min, int32_t max, int32_t expected) {
        auto it = g_displaySoloistMap.find(id);
        if (it == g_displaySoloistMap.end()) {
            SAMPLE_LOGE("DisplaySoloistManager: Instance %s not found", id.c_str());
            return -1;
        }

        if (min < 0 || max > 120 || expected < 0 || expected > 120) {
            SAMPLE_LOGE("DisplaySoloistManager: Invalid frame rate range");
            return -1;
        }

        DisplaySoloist_ExpectedRateRange range = {min, max, expected};
        int32_t result = OH_DisplaySoloist_SetExpectedFrameRateRange(it->second, &range);
        
        if (result != 0) {
            SAMPLE_LOGE("DisplaySoloistManager: Failed to set frame rate range for %s", id.c_str());
            return -1;
        }

        SAMPLE_LOGI("DisplaySoloistManager: Set frame rate range for %s: min=%d, max=%d, expected=%d", 
                    id.c_str(), min, max, expected);
        return 0;
    }

    int StartFrameCallback(const std::string& id, OH_NativeXComponent* xComponent, OHNativeWindow* nativeWindow) {
        auto it = g_displaySoloistMap.find(id);
        if (it == g_displaySoloistMap.end()) {
            SAMPLE_LOGE("DisplaySoloistManager: Instance %s not found", id.c_str());
            return -1;
        }

        if (g_userDataMap.find(id) != g_userDataMap.end()) {
            SAMPLE_LOGW("DisplaySoloistManager: UserData for %s already exists", id.c_str());
            return 0;
        }

        UserData* userData = new UserData();
        userData->xComponent = xComponent;
        userData->nativeWindow = nativeWindow;
        userData->id = id;
        g_userDataMap[id] = userData;

        int32_t result = OH_DisplaySoloist_Start(it->second, OnFrameCallback, userData);
        if (result != 0) {
            SAMPLE_LOGE("DisplaySoloistManager: Failed to start frame callback for %s", id.c_str());
            delete userData;
            g_userDataMap.erase(id);
            return -1;
        }

        SAMPLE_LOGI("DisplaySoloistManager: Started frame callback for %s", id.c_str());
        return 0;
    }

    int StopFrameCallback(const std::string& id) {
        auto it = g_displaySoloistMap.find(id);
        if (it == g_displaySoloistMap.end()) {
            SAMPLE_LOGE("DisplaySoloistManager: Instance %s not found", id.c_str());
            return -1;
        }

        int32_t result = OH_DisplaySoloist_Stop(it->second);
        if (result != 0) {
            SAMPLE_LOGE("DisplaySoloistManager: Failed to stop frame callback for %s", id.c_str());
            return -1;
        }

        SAMPLE_LOGI("DisplaySoloistManager: Stopped frame callback for %s", id.c_str());
        return 0;
    }

    int DestroyDisplaySoloist(const std::string& id) {
        auto it = g_displaySoloistMap.find(id);
        if (it == g_displaySoloistMap.end()) {
            SAMPLE_LOGW("DisplaySoloistManager: Instance %s not found", id.c_str());
            return 0;
        }

        int32_t result = OH_DisplaySoloist_Destroy(it->second);
        if (result != 0) {
            SAMPLE_LOGE("DisplaySoloistManager: Failed to destroy DisplaySoloist for %s", id.c_str());
            return -1;
        }

        g_displaySoloistMap.erase(it);

        auto userDataIt = g_userDataMap.find(id);
        if (userDataIt != g_userDataMap.end()) {
            delete userDataIt->second;
            g_userDataMap.erase(userDataIt);
        }

        SAMPLE_LOGI("DisplaySoloistManager: Destroyed DisplaySoloist for %s", id.c_str());
        return 0;
    }

private:
    DisplaySoloistManager() {}
    ~DisplaySoloistManager() {
        for (auto& pair : g_displaySoloistMap) {
            OH_DisplaySoloist_Destroy(pair.second);
        }
        g_displaySoloistMap.clear();

        for (auto& pair : g_userDataMap) {
            delete pair.second;
        }
        g_userDataMap.clear();
    }
};

static napi_value NapiRegister(napi_env env, napi_callback_info info) {
    napi_value thisArg;
    napi_get_cb_info(env, info, nullptr, nullptr, &thisArg, nullptr);

    napi_value exportInstance;
    napi_get_named_property(env, thisArg, OH_NATIVE_XCOMPONENT_OBJ, &exportInstance);

    OH_NativeXComponent* nativeXComponent = nullptr;
    napi_unwrap(env, exportInstance, reinterpret_cast<void**>(&nativeXComponent));

    char idStr[OH_XCOMPONENT_ID_LEN_MAX + 1] = {'\0'};
    uint64_t idSize = OH_XCOMPONENT_ID_LEN_MAX + 1;
    OH_NativeXComponent_GetXComponentId(nativeXComponent, idStr, &idSize);

    std::string id(idStr);
    SAMPLE_LOGI("NapiRegister: Registering %s", id.c_str());

    bool useExclusiveThread = false;
    int32_t min = 30, max = 120, expected = 60;

    if (id == "xcomponentId_30") {
        expected = 30;
    } else if (id == "xcomponentId_60") {
        expected = 60;
    } else if (id == "xcomponentId_120") {
        expected = 120;
    }

    DisplaySoloistManager::GetInstance().CreateDisplaySoloist(id, useExclusiveThread);
    DisplaySoloistManager::GetInstance().SetFrameRateRange(id, min, max, expected);
    
    OHNativeWindow* nativeWindow = nullptr;
    DisplaySoloistManager::GetInstance().StartFrameCallback(id, nativeXComponent, nativeWindow);

    return nullptr;
}

static napi_value NapiUnregister(napi_env env, napi_callback_info info) {
    napi_value thisArg;
    napi_get_cb_info(env, info, nullptr, nullptr, &thisArg, nullptr);

    napi_value exportInstance;
    napi_get_named_property(env, thisArg, OH_NATIVE_XCOMPONENT_OBJ, &exportInstance);

    OH_NativeXComponent* nativeXComponent = nullptr;
    napi_unwrap(env, exportInstance, reinterpret_cast<void**>(&nativeXComponent));

    char idStr[OH_XCOMPONENT_ID_LEN_MAX + 1] = {'\0'};
    uint64_t idSize = OH_XCOMPONENT_ID_LEN_MAX + 1;
    OH_NativeXComponent_GetXComponentId(nativeXComponent, idStr, &idSize);

    std::string id(idStr);
    SAMPLE_LOGI("NapiUnregister: Unregistering %s", id.c_str());

    DisplaySoloistManager::GetInstance().StopFrameCallback(id);

    return nullptr;
}

static napi_value NapiDestroy(napi_env env, napi_callback_info info) {
    napi_value thisArg;
    napi_get_cb_info(env, info, nullptr, nullptr, &thisArg, nullptr);

    napi_value exportInstance;
    napi_get_named_property(env, thisArg, OH_NATIVE_XCOMPONENT_OBJ, &exportInstance);

    OH_NativeXComponent* nativeXComponent = nullptr;
    napi_unwrap(env, exportInstance, reinterpret_cast<void**>(&nativeXComponent));

    char idStr[OH_XCOMPONENT_ID_LEN_MAX + 1] = {'\0'};
    uint64_t idSize = OH_XCOMPONENT_ID_LEN_MAX + 1;
    OH_NativeXComponent_GetXComponentId(nativeXComponent, idStr, &idSize);

    std::string id(idStr);
    SAMPLE_LOGI("NapiDestroy: Destroying %s", id.c_str());

    DisplaySoloistManager::GetInstance().DestroyDisplaySoloist(id);

    return nullptr;
}

EXTERN_C_START
NAPI_MODULE_EXPORT napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"register", nullptr, NapiRegister, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"unregister", nullptr, NapiUnregister, nullptr, nullptr, nullptr, napi_default, nullptr},
        {"destroy", nullptr, NapiDestroy, nullptr, nullptr, nullptr, napi_default, nullptr}
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module nativeModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "entry",
    .nm_priv = nullptr,
    .reserved = {0}
};

extern "C" __attribute__((constructor)) void RegisterModule(void) {
    napi_module_register(&nativeModule);
}
