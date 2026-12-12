#include <graphics_game_sdk/frame_generation_gles.h>
#include <GLES3/gl3.h>
#include <hilog/log.h>

using namespace OHOS::HiviewDFX;

constexpr int32_t LOG_DOMAIN = 0x0001;
constexpr const char* LOG_TAG = "FrameGeneration";

// OpenGL ES平台超帧内插模式：通过第N-1帧和第N帧真实渲染帧生成第N-0.5帧预测帧，在不增加GPU渲染负载的情况下提升游戏帧率
class FrameGenerationManager {
public:
    FrameGenerationManager();
    ~FrameGenerationManager();
    
    bool Initialize();
    void RenderFrame();
    void Cleanup();
    
private:
    FG_Context_GLES* context_ = nullptr;
    FG_ErrorCode errorCode_ = FG_SUCCESS;
    bool useFrameGeneration_ = false;
    uint32_t frameNum_ = 0;
    
    uint32_t inputColor_ = 0;
    uint32_t inputDepthStencil_ = 0;
    uint32_t outputColor_ = 0;
    FG_Mat4x4 preViewProj_;
    FG_Mat4x4 preInvViewProj_;
    
    FG_DispatchDescription_GLES dispatchDescriptionData_;
    
    bool CreateContext();
    bool ConfigureContext();
    bool ActivateContext();
    void RenderPredictedFrame();
    void RenderRealFrame();
    void DrawPredictedFrame(uint32_t textureId);
    void DrawRealFrame(uint32_t textureId);
    void DrawUILayer();
    void PresentFrame();
    void CacheRealFrameInfo(uint32_t color, uint32_t depthStencil, FG_Mat4x4 viewProj, FG_Mat4x4 invViewProj);
    void HandleError(FG_ErrorCode errorCode);
};

FrameGenerationManager::FrameGenerationManager() {
    dispatchDescriptionData_ = {
        .inputColor = 0U,
        .inputDepthStencil = 0U,
        .viewProj{},
        .invViewProj{},
        .outputColor = 0U
    };
}

FrameGenerationManager::~FrameGenerationManager() {
    Cleanup();
}

bool FrameGenerationManager::Initialize() {
    if (!CreateContext()) {
        useFrameGeneration_ = false;
        return true;
    }
    
    if (!ConfigureContext()) {
        HMS_FG_DestroyContext_GLES(&context_);
        useFrameGeneration_ = false;
        return true;
    }
    
    if (!ActivateContext()) {
        HMS_FG_DestroyContext_GLES(&context_);
        useFrameGeneration_ = false;
        return true;
    }
    
    useFrameGeneration_ = true;
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Frame generation initialized successfully");
    return true;
}

// 创建超帧上下文实例；返回nullptr说明当前设备不支持超帧，需降级为正常渲染流程
bool FrameGenerationManager::CreateContext() {
    context_ = HMS_FG_CreateContext_GLES();
    if (context_ == nullptr) {
        HiLog::Error(LOG_DOMAIN, LOG_TAG, "Failed to create FG context");
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "FG context created successfully");
    return true;
}

// 配置超帧实例属性（激活后不能修改）：[必选]算法模式、分辨率；[可选]CVV Z范围、图像格式、y轴翻转标志位
bool FrameGenerationManager::ConfigureContext() {
    FG_AlgorithmModeInfo aInfo{};
    // 内插模式 + 基础运动估计模式
    aInfo.predictionMode = FG_PREDICTION_MODE_INTERPOLATION;
    aInfo.meMode = FG_ME_MODE_BASIC;
    
    errorCode_ = HMS_FG_SetAlgorithmMode_GLES(context_, &aInfo);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Algorithm mode set: INTERPOLATION + BASIC_ME");
    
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
    
    errorCode_ = HMS_FG_SetResolution_GLES(context_, &rInfo);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Resolution set: 1280x720");
    
    errorCode_ = HMS_FG_SetCvvZSemantic_GLES(context_, FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "CVV Z semantic set");
    
    errorCode_ = HMS_FG_SetImageFormat_GLES(context_, FG_FORMAT_R8G8B8A8_UNORM);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "Image format set: R8G8B8A8_UNORM");
    
    errorCode_ = HMS_FG_SetDepthStencilYDirectionInverted_GLES(context_, false);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "DepthStencil Y direction set");
    
    return true;
}

// 激活超帧上下文实例；必须在所有属性配置完成后调用，激活后不能修改属性
bool FrameGenerationManager::ActivateContext() {
    errorCode_ = HMS_FG_Activate_GLES(context_);
    if (errorCode_ != FG_SUCCESS) {
        HandleError(errorCode_);
        return false;
    }
    HiLog::Info(LOG_DOMAIN, LOG_TAG, "FG context activated");
    return true;
}

// 真实帧和预测帧交替渲染送显；内插模式真实帧需等待前一帧预测帧送显后再送显
void FrameGenerationManager::RenderFrame() {
    if (!useFrameGeneration_) {
        RenderRealFrame();
        PresentFrame();
        return;
    }
    
    frameNum_ += 1;
    
    if ((frameNum_ & 1) != 0) {
        RenderPredictedFrame();
    } else {
        RenderRealFrame();
    }
}

// 预测帧渲染阶段：传入上一帧真实渲染帧信息，生成预测帧并送显
void FrameGenerationManager::RenderPredictedFrame() {
    // 传入上一帧真实渲染帧的颜色缓冲区、深度模板缓冲区纹理索引、预测帧缓冲区索引及视图投影矩阵
    dispatchDescriptionData_.inputColor = inputColor_;
    dispatchDescriptionData_.inputDepthStencil = inputDepthStencil_;
    dispatchDescriptionData_.outputColor = outputColor_;
    dispatchDescriptionData_.viewProj = preViewProj_;
    dispatchDescriptionData_.invViewProj = preInvViewProj_;
    
    // 生成预测帧，更新预测帧缓冲区的内存
    errorCode_ = HMS_FG_Dispatch_GLES(context_, &dispatchDescriptionData_);
    
    switch (errorCode_) {
        case FG_SUCCESS:
            // 预测帧生成成功，绘制预测帧、UI层并送显
            HiLog::Debug(LOG_DOMAIN, LOG_TAG, "Predicted frame generated");
            DrawPredictedFrame(outputColor_);
            DrawUILayer();
            PresentFrame();
            break;
            
        case FG_COLLECTING_PREVIOUS_FRAMES:
            // 传入真实帧数量未达阈值（基础内插模式需至少2帧），无预测帧生成，不送显预测帧，继续渲染真实帧
            HiLog::Debug(LOG_DOMAIN, LOG_TAG, "Collecting previous frames");
            break;
            
        default:
            // 预测帧生成失败，记录错误并转为正常渲染流程
            HandleError(errorCode_);
            break;
    }
}

// 真实帧渲染阶段：绘制缓存真实帧、渲染当前场景并缓存真实帧信息用于下一预测帧生成
void FrameGenerationManager::RenderRealFrame() {
    DrawRealFrame(inputColor_);
    DrawUILayer();
    
    RenderGameScene();
    
    uint32_t currentColor = GetCurrentColorTexture();
    uint32_t currentDepthStencil = GetCurrentDepthStencilTexture();
    FG_Mat4x4 currentViewProj = GetCurrentViewProjMatrix();
    FG_Mat4x4 currentInvViewProj = GetCurrentInvViewProjMatrix();
    
    CacheRealFrameInfo(currentColor, currentDepthStencil, currentViewProj, currentInvViewProj);
    
    PresentFrame();
}

// 销毁超帧上下文实例并释放内存资源
void FrameGenerationManager::Cleanup() {
    if (context_ != nullptr) {
        errorCode_ = HMS_FG_DestroyContext_GLES(&context_);
        if (errorCode_ != FG_SUCCESS) {
            HandleError(errorCode_);
        } else {
            HiLog::Info(LOG_DOMAIN, LOG_TAG, "FG context destroyed");
        }
        context_ = nullptr;
    }
    useFrameGeneration_ = false;
}

void FrameGenerationManager::CacheRealFrameInfo(uint32_t color, uint32_t depthStencil, 
                                                  FG_Mat4x4 viewProj, FG_Mat4x4 invViewProj) {
    inputColor_ = color;
    inputDepthStencil_ = depthStencil;
    preViewProj_ = viewProj;
    preInvViewProj_ = invViewProj;
}

// 错误码处理：FG_SUCCESS成功；FG_INVALID_PARAMETER参数错误(401)；FG_CONTEXT_NOT_CONFIG未配置(1009500001)；FG_CONTEXT_NOT_ACTIVE未激活(1009500002)；FG_COLLECTING_PREVIOUS_FRAMES历史帧不足(1009500003)
void FrameGenerationManager::HandleError(FG_ErrorCode errorCode) {
    switch (errorCode) {
        case FG_SUCCESS:
            HiLog::Info(LOG_DOMAIN, LOG_TAG, "Operation succeeded");
            break;
            
        case FG_INVALID_PARAMETER:
            HiLog::Error(LOG_DOMAIN, LOG_TAG, "Invalid parameter");
            break;
            
        case FG_CONTEXT_NOT_CONFIG:
            HiLog::Error(LOG_DOMAIN, LOG_TAG, "Context not configured");
            break;
            
        case FG_CONTEXT_NOT_ACTIVE:
            HiLog::Error(LOG_DOMAIN, LOG_TAG, "Context not active");
            break;
            
        case FG_COLLECTING_PREVIOUS_FRAMES:
            HiLog::Warn(LOG_DOMAIN, LOG_TAG, "Collecting previous frames");
            break;
            
        default:
            HiLog::Error(LOG_DOMAIN, LOG_TAG, "Unknown error: %{public}d", errorCode);
            break;
    }
}

void FrameGenerationManager::DrawPredictedFrame(uint32_t textureId) {
    glBindTexture(GL_TEXTURE_2D, textureId);
    glDrawArrays(GL_TRIANGLES, 0, 6);
}

void FrameGenerationManager::DrawRealFrame(uint32_t textureId) {
    glBindTexture(GL_TEXTURE_2D, textureId);
    glDrawArrays(GL_TRIANGLES, 0, 6);
}

void FrameGenerationManager::DrawUILayer() {
}

void FrameGenerationManager::PresentFrame() {
}

void RenderGameScene() {
}

uint32_t GetCurrentColorTexture() {
    return 0;
}

uint32_t GetCurrentDepthStencilTexture() {
    return 0;
}

FG_Mat4x4 GetCurrentViewProjMatrix() {
    FG_Mat4x4 mat{};
    return mat;
}

FG_Mat4x4 GetCurrentInvViewProjMatrix() {
    FG_Mat4x4 mat{};
    return mat;
}

int main() {
    FrameGenerationManager manager;
    
    if (!manager.Initialize()) {
        HiLog::Error(LOG_DOMAIN, LOG_TAG, "Initialization failed");
        return -1;
    }
    
    for (int i = 0; i < 1000; i++) {
        manager.RenderFrame();
    }
    
    manager.Cleanup();
    
    return 0;
}