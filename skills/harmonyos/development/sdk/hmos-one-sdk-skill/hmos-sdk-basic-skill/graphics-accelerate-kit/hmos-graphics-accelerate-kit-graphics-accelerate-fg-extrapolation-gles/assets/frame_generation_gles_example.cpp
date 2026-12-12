#include <graphics_game_sdk/frame_generation_gles.h>
#include <GLES3/gl3.h>
#include <iostream>
#include <chrono>

// OpenGL ES平台超帧外插模式：通过第N-1帧和第N帧真实渲染帧生成第N+0.5帧预测帧，提升游戏帧率
class FrameGenerationGLES {
private:
    FG_Context_GLES* context_;
    FG_ErrorCode errorCode_;
    bool isInitialized_;
    
    uint32_t frameNum_;
    FG_DispatchDescription_GLES dispatchDescriptionData_;
    
    uint32_t inputColor_;
    uint32_t inputDepthStencil_;
    uint32_t outputColor_;
    FG_Mat4x4 preViewProj_;
    FG_Mat4x4 preInvViewProj_;
    
public:
    FrameGenerationGLES() 
        : context_(nullptr)
        , errorCode_(FG_SUCCESS)
        , isInitialized_(false)
        , frameNum_(0)
        , inputColor_(0)
        , inputDepthStencil_(0)
        , outputColor_(0) {
    }
    
    ~FrameGenerationGLES() {
        Cleanup();
    }
    
    bool Initialize(int width, int height) {
        if (isInitialized_) {
            return true;
        }
        
        // 创建超帧上下文实例；返回nullptr说明当前硬件设备不支持开启超帧，需降级为普通渲染流程
        context_ = HMS_FG_CreateContext_GLES();
        if (context_ == nullptr) {
            std::cerr << "Failed to create frame generation context. Hardware may not support this feature." << std::endl;
            return false;
        }
        
        if (!ConfigureAlgorithmMode()) {
            Cleanup();
            return false;
        }
        
        if (!ConfigureResolution(width, height)) {
            Cleanup();
            return false;
        }
        
        if (!ConfigureOptionalSettings()) {
            Cleanup();
            return false;
        }
        
        // 激活超帧上下文实例；必须在所有属性配置完成后调用
        errorCode_ = HMS_FG_Activate_GLES(context_);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to activate frame generation context. Error code: " << errorCode_ << std::endl;
            Cleanup();
            return false;
        }
        
        isInitialized_ = true;
        std::cout << "Frame generation initialized successfully." << std::endl;
        return true;
    }
    
    // 真实帧和预测帧必须交替渲染，真实帧渲染后缓存信息，预测帧生成后送显
    void RenderFrameLoop() {
        frameNum_++;
        
        if ((frameNum_ & 1) != 0) {
            RenderRealFrame();
        } else {
            RenderPredictedFrame();
        }
    }
    
    // 销毁超帧上下文实例并释放内存资源
    void Cleanup() {
        if (context_ != nullptr) {
            errorCode_ = HMS_FG_DestroyContext_GLES(&context_);
            if (errorCode_ != FG_SUCCESS) {
                std::cerr << "Failed to destroy frame generation context. Error code: " << errorCode_ << std::endl;
            }
            context_ = nullptr;
        }
        isInitialized_ = false;
    }
    
    bool IsInitialized() const {
        return isInitialized_;
    }
    
private:
    // 设置超帧算法模式（必选）；predictionMode为外插模式，meMode为运动估计基础模式（可选FG_ME_MODE_ENHANCED增强模式）
    bool ConfigureAlgorithmMode() {
        FG_AlgorithmModeInfo aInfo{};
        aInfo.predictionMode = FG_PREDICTION_MODE_EXTRAPOLATION;
        aInfo.meMode = FG_ME_MODE_BASIC;
        
        errorCode_ = HMS_FG_SetAlgorithmMode_GLES(context_, &aInfo);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to set algorithm mode. Error code: " << errorCode_ << std::endl;
            return false;
        }
        
        return true;
    }
    
    // 设置超帧输入输出图像分辨率（必选）；真实帧颜色缓冲区、深度模板缓冲区、预测帧缓冲区分辨率须一致且为有效值
    bool ConfigureResolution(int width, int height) {
        FG_Dimension2D inputColorResolution{};
        inputColorResolution.width = width;
        inputColorResolution.height = height;
        
        FG_Dimension2D inputDepthStencilResolution{};
        inputDepthStencilResolution.width = width;
        inputDepthStencilResolution.height = height;
        
        FG_Dimension2D outputColorResolution{};
        outputColorResolution.width = width;
        outputColorResolution.height = height;
        
        FG_ResolutionInfo rInfo{};
        rInfo.inputColorResolution = inputColorResolution;
        rInfo.inputDepthStencilResolution = inputDepthStencilResolution;
        rInfo.outputColorResolution = outputColorResolution;
        
        errorCode_ = HMS_FG_SetResolution_GLES(context_, &rInfo);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to set resolution. Error code: " << errorCode_ << std::endl;
            return false;
        }
        
        return true;
    }
    
    // 可选属性配置：齐次裁剪空间Z/W范围及深度测试模式（默认FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z）、颜色缓冲区图像格式（默认FG_FORMAT_R8G8B8A8_UNORM）、y轴翻转标志位（默认无翻转）
    bool ConfigureOptionalSettings() {
        errorCode_ = HMS_FG_SetCvvZSemantic_GLES(context_, FG_CVV_Z_SEMANTIC_MINUS_ONE_TO_ONE_FORWARD_Z);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to set CVV Z semantic. Error code: " << errorCode_ << std::endl;
            return false;
        }
        
        errorCode_ = HMS_FG_SetImageFormat_GLES(context_, FG_FORMAT_R8G8B8A8_UNORM);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to set image format. Error code: " << errorCode_ << std::endl;
            return false;
        }
        
        errorCode_ = HMS_FG_SetDepthStencilYDirectionInverted_GLES(context_, false);
        if (errorCode_ != FG_SUCCESS) {
            std::cerr << "Failed to set depth stencil Y direction. Error code: " << errorCode_ << std::endl;
            return false;
        }
        
        return true;
    }
    
    void RenderRealFrame() {
        std::cout << "Rendering real frame: " << frameNum_ << std::endl;
        
        GLuint colorBuffer = 0;
        GLuint depthStencilBuffer = 0;
        glGenTextures(1, &colorBuffer);
        glGenTextures(1, &depthStencilBuffer);
        
        glBindTexture(GL_TEXTURE_2D, colorBuffer);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, 1280, 720, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        
        glBindTexture(GL_TEXTURE_2D, depthStencilBuffer);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_DEPTH24_STENCIL8, 1280, 720, 0, GL_DEPTH_STENCIL, GL_UNSIGNED_INT_24_8, nullptr);
        
        glClearColor(0.2f, 0.3f, 0.4f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT | GL_STENCIL_BUFFER_BIT);
        
        // 静态物体所占区域的模板值标记为0xxx xxxx
        glStencilFunc(GL_ALWAYS, 0x00, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
        RenderStaticObjects();
        
        // 动态物体所占区域的模板值标记为1xxx xxxx
        glStencilFunc(GL_ALWAYS, 0x80, 0xFF);
        glStencilOp(GL_KEEP, GL_KEEP, GL_KEEP);
        RenderDynamicObjects();
        
        RenderUI();
        
        inputColor_ = colorBuffer;
        inputDepthStencil_ = depthStencilBuffer;
        
        GetCameraMatrix(&preViewProj_, &preInvViewProj_);
        
        PresentFrame(colorBuffer);
    }
    
    void RenderPredictedFrame() {
        std::cout << "Rendering predicted frame: " << frameNum_ << std::endl;
        
        // 传入上一帧真实渲染帧颜色缓冲区、深度模板缓冲区索引、预测帧缓冲区索引及视图投影矩阵
        dispatchDescriptionData_.inputColor = inputColor_;
        dispatchDescriptionData_.inputDepthStencil = inputDepthStencil_;
        dispatchDescriptionData_.outputColor = outputColor_;
        dispatchDescriptionData_.viewProj = preViewProj_;
        dispatchDescriptionData_.invViewProj = preInvViewProj_;
        
        // 生成预测帧，更新预测帧缓冲区的内存
        errorCode_ = HMS_FG_Dispatch_GLES(context_, &dispatchDescriptionData_);
        
        switch (errorCode_) {
            case FG_SUCCESS:
                // 预测帧生成成功，绘制UI并送显
                std::cout << "Predicted frame generated successfully." << std::endl;
                RenderUI();
                PresentFrame(outputColor_);
                break;
                
            case FG_COLLECTING_PREVIOUS_FRAMES:
                // 传入真实帧数量未达阈值（基础外插需至少3帧，增强外插需至少2帧），不送显预测帧，继续渲染真实帧
                std::cout << "Collecting previous frames. Not enough real frames yet." << std::endl;
                break;
                
            default:
                // 预测帧生成失败，跳过预测帧送显，等待下一帧真实帧
                std::cerr << "Failed to generate predicted frame. Error code: " << errorCode_ << std::endl;
                break;
        }
    }
    
    void RenderStaticObjects() {
        std::cout << "Rendering static objects with stencil value 0xxx xxxx" << std::endl;
    }
    
    void RenderDynamicObjects() {
        std::cout << "Rendering dynamic objects with stencil value 1xxx xxxx" << std::endl;
    }
    
    void RenderUI() {
        std::cout << "Rendering UI layer" << std::endl;
    }
    
    void GetCameraMatrix(FG_Mat4x4* viewProj, FG_Mat4x4* invViewProj) {
        for (int i = 0; i < 16; i++) {
            viewProj->matrix[i] = (i % 5 == 0) ? 1.0f : 0.0f;
            invViewProj->matrix[i] = (i % 5 == 0) ? 1.0f : 0.0f;
        }
    }
    
    void PresentFrame(uint32_t buffer) {
        std::cout << "Presenting frame buffer: " << buffer << std::endl;
    }
};

int main() {
    FrameGenerationGLES fg;
    
    if (!fg.Initialize(1280, 720)) {
        std::cerr << "Failed to initialize frame generation. Using normal rendering fallback." << std::endl;
        return -1;
    }
    
    for (int i = 0; i < 100; i++) {
        fg.RenderFrameLoop();
    }
    
    fg.Cleanup();
    
    std::cout << "Frame generation demo completed." << std::endl;
    return 0;
}