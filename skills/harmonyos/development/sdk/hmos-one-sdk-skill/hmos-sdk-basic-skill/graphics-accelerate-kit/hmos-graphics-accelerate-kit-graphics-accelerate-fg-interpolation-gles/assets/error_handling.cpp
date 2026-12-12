#include <graphics_game_sdk/frame_generation_gles.h>
#include <hilog/log.h>

using namespace OHOS::HiviewDFX;

constexpr int32_t LOG_DOMAIN = 0x0001;
constexpr const char* LOG_TAG = "FGErrorHandling";

// 超帧内插模式错误处理与降级方案：创建/配置/激活失败时均降级为正常渲染流程
class FGFallbackHandler {
public:
    enum class FallbackReason {
        NONE,
        CREATE_FAILED,
        CONFIG_FAILED,
        ACTIVATE_FAILED,
        DISPATCH_FAILED,
        DEVICE_NOT_SUPPORTED
    };
    
    FGFallbackHandler();
    ~FGFallbackHandler();
    
    bool InitializeWithFallback();
    void RenderWithFallback();
    void Cleanup();
    
    FallbackReason GetFallbackReason() const { return fallbackReason_; }
    bool IsUsingFrameGeneration() const { return useFrameGeneration_; }
    
private:
    FG_Context_GLES* context_ = nullptr;
    bool useFrameGeneration_ = false;
    FallbackReason fallbackReason_ = FallbackReason::NONE;
    
    bool TryCreateContext();
    bool TryConfigureContext();
    bool TryActivateContext();
    void FallbackToNormalRendering();
    void LogError(FG_ErrorCode errorCode, const char* operation);
};

FGFallbackHandler::FGFallbackHandler() {}

FGFallbackHandler::~FGFallbackHandler() {
    Cleanup();
}

bool FGFallbackHandler::InitializeWithFallback() {
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Initializing frame generation with fallback support");
    
    if (!TryCreateContext()) {
        fallbackReason_ = FallbackReason::CREATE_FAILED;
        FallbackToNormalRendering();
        return true;
    }
    
    if (!TryConfigureContext()) {
        fallbackReason_ = FallbackReason::CONFIG_FAILED;
        Cleanup();
        FallbackToNormalRendering();
        return true;
    }
    
    if (!TryActivateContext()) {
        fallbackReason_ = FallbackReason::ACTIVATE_FAILED;
        Cleanup();
        FallbackToNormalRendering();
        return true;
    }
    
    useFrameGeneration_ = true;
    fallbackReason_ = FallbackReason::NONE;
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Frame generation initialized successfully");
    return true;
}

// 创建超帧上下文实例；返回nullptr说明设备不支持超帧或资源不足，降级为正常渲染流程
bool FGFallbackHandler::TryCreateContext() {
    context_ = HMS_FG_CreateContext_GLES();
    
    if (context_ == nullptr) {
        HiLog::Error(LOG_DOMAIN, LOG_TAG, 
            "CreateContext failed: device may not support FG or insufficient resources");
        return false;
    }
    
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Context created successfully");
    return true;
}

// 配置超帧实例属性：算法模式（内插模式+基础运动估计）、分辨率、CVV Z范围、图像格式
bool FGFallbackHandler::TryConfigureContext() {
    FG_ErrorCode errorCode = FG_SUCCESS;
    
    FG_AlgorithmModeInfo aInfo{};
    // 内插模式 + 基础运动估计模式
    aInfo.predictionMode = FG_PREDICTION_MODE_INTERPOLATION;
    aInfo.meMode = FG_ME_MODE_BASIC;
    
    errorCode = HMS_FG_SetAlgorithmMode_GLES(context_, &aInfo);
    if (errorCode != FG_SUCCESS) {
        LogError(errorCode, "SetAlgorithmMode");
        return false;
    }
    
    FG_Dimension2D inputColorResolution{};
    inputColorResolution.width = 1280;
    inputColorResolution.height = 720;
    
    FG_Dimension2D inputDepthStencilResolution{};
    inputDepthStencilResolution.width = 1280;
    inputDepthStencilResolution.height = 720;
    
    FG_Dimension2D outputColorResolution{};
    outputColorResolution.width = 1280;
    outputColorResolution.height = 720;
    
    FG_ResolutionInfo rInfo{};
    rInfo.inputColorResolution = inputColorResolution;
    rInfo.inputDepthStencilResolution = inputDepthStencilResolution;
    rInfo.outputColorResolution = outputColorResolution;
    
    errorCode = HMS_FG_SetResolution_GLES(context_, &rInfo);
    if (errorCode != FG_SUCCESS) {
        LogError(errorCode, "SetResolution");
        return false;
    }
    
    errorCode = HMS_FG_SetCvvZSemantic_GLES(context_, FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z);
    if (errorCode != FG_SUCCESS) {
        LogError(errorCode, "SetCvvZSemantic");
        return false;
    }
    
    errorCode = HMS_FG_SetImageFormat_GLES(context_, FG_FORMAT_R8G8B8A8_UNORM);
    if (errorCode != FG_SUCCESS) {
        LogError(errorCode, "SetImageFormat");
        return false;
    }
    
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Context configured successfully");
    return true;
}

// 激活超帧上下文实例；必须在所有属性配置完成后调用
bool FGFallbackHandler::TryActivateContext() {
    FG_ErrorCode errorCode = HMS_FG_Activate_GLES(context_);
    
    if (errorCode != FG_SUCCESS) {
        LogError(errorCode, "Activate");
        return false;
    }
    
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Context activated successfully");
    return true;
}

// 降级为正常渲染流程：直接渲染真实帧、绘制UI并送显
void FGFallbackHandler::FallbackToNormalRendering() {
    useFrameGeneration_ = false;
    HiLog::Warn(LOG_DOMAIN, LOG_TAG, 
        "Falling back to normal rendering due to: %{public}d", static_cast<int>(fallbackReason_));
}

void FGFallbackHandler::RenderWithFallback() {
    if (!useFrameGeneration_) {
        HiLog::Debug(LOG_DOMAIN, LOG_TAG, "Rendering frame without FG (fallback mode)");
        RenderNormalFrame();
        return;
    }
    
    HiLog::Debug(LOG_DOMAIN, LOG_TAG, "Rendering frame with FG enabled");
    RenderFrameWithFG();
}

// 销毁超帧上下文实例并释放内存资源
void FGFallbackHandler::Cleanup() {
    if (context_ != nullptr) {
        FG_ErrorCode errorCode = HMS_FG_DestroyContext_GLES(&context_);
        
        if (errorCode != FG_SUCCESS) {
            LogError(errorCode, "DestroyContext");
        } else {
            HiLog::Info(LOG_DOMAIN, LOG_TAG, "Context destroyed successfully");
        }
        
        context_ = nullptr;
    }
    
    useFrameGeneration_ = false;
}

// 错误码映射：FG_INVALID_PARAMETER(401)参数检查失败；FG_CONTEXT_NOT_CONFIG(1009500001)未配置必选属性；FG_CONTEXT_NOT_ACTIVE(1009500002)上下文未激活；FG_COLLECTING_PREVIOUS_FRAMES(1009500003)历史帧不足
void FGFallbackHandler::LogError(FG_ErrorCode errorCode, const char* operation) {
    const char* errorDesc = "";
    
    switch (errorCode) {
        case FG_INVALID_PARAMETER:
            errorDesc = "Invalid parameter (401)";
            break;
        case FG_CONTEXT_NOT_CONFIG:
            errorDesc = "Context not configured (1009500001)";
            break;
        case FG_CONTEXT_NOT_ACTIVE:
            errorDesc = "Context not active (1009500002)";
            break;
        case FG_COLLECTING_PREVIOUS_FRAMES:
            errorDesc = "Collecting previous frames (1009500003)";
            break;
        default:
            errorDesc = "Unknown error";
            break;
    }
    
    HiLog::Error(LOG_DOMAIN, LOG_TAG, 
        "%{public}s failed: %{public}s (code: %{public}d)", operation, errorDesc, errorCode);
}

void RenderNormalFrame() {
}

void RenderFrameWithFG() {
}

int main() {
    FGFallbackHandler handler;
    
    if (!handler.InitializeWithFallback()) {
        HiLog::Error(LOG_DOMAIN, LOG_TAG, "Initialization failed completely");
        return -1;
    }
    
    if (!handler.IsUsingFrameGeneration()) {
        HiLog::Warn(LOG_DOMAIN, LOG_TAG, 
            "Using fallback mode, reason: %{public}d", 
            static_cast<int>(handler.GetFallbackReason()));
    }
    
    for (int i = 0; i < 100; i++) {
        handler.RenderWithFallback();
    }
    
    handler.Cleanup();
    
    return 0;
}