// OpenGL ES时域AI超分完整示例
// 包含扩展查询、参数配置、抖动计算、超分渲染的完整流程
#include <cstring>
#include <cstdlib>
#include <cstdio>
// 头文件引用：XEngine OpenGL ES扩展查询接口与时域AI超分接口
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_temporal_upscale.h>

// XEngine OpenGL ES时域AI超分封装类
class XEngineGLESTemporalUpscale {
private:
    uint32_t lowResWidth;
    uint32_t lowResHeight;
    uint32_t highResWidth;
    uint32_t highResHeight;
    uint32_t jitterNum;
    uint64_t frameNum;
    
    GLuint upscaleFBO;
    GLuint lowLightColorTexture;
    GLuint lowGboDepth;
    GLuint motionVectorTexture;
    GLuint dynamicMaskTexture;
    
    float jitterX;
    float jitterY;
    bool isInitialized;
    
public:
    XEngineGLESTemporalUpscale() 
        : lowResWidth(800), lowResHeight(600)
        , highResWidth(1200), highResHeight(900)
        , jitterNum(8), frameNum(0)
        , upscaleFBO(0), lowLightColorTexture(0)
        , lowGboDepth(0), motionVectorTexture(0)
        , dynamicMaskTexture(0)
        , jitterX(0.0f), jitterY(0.0f)
        , isInitialized(false) {}
    
    // 初始化：依次完成扩展查询、参数配置、纹理创建
    bool Initialize() {
        if (!CheckTemporalUpscaleSupport()) {
            printf("Device does not support temporal AI upscale\n");
            return false;
        }
        
        if (!SetupParameters()) {
            printf("Failed to setup temporal upscale parameters\n");
            return false;
        }
        
        if (!CreateTextures()) {
            printf("Failed to create textures\n");
            return false;
        }
        
        isInitialized = true;
        printf("XEngine GLES temporal upscale initialized successfully\n");
        return true;
    }
    
    // 步骤4：调用时域AI超分渲染，每帧都需要调用
    void Render() {
        if (!isInitialized) {
            printf("Not initialized, cannot render\n");
            return;
        }
        
        CalculateJitter();
        
        // 这里表示第一帧使用超分的情况下设置resetHistory为true，否则设置为false
        GLboolean resetHistory = (frameNum == 0) ? GL_TRUE : GL_FALSE;
        // 每帧更新重置历史帧标志
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_RESET_HISTORY, &resetHistory);
        
        // 绑定超分输出FBO
        glBindFramebuffer(GL_FRAMEBUFFER, upscaleFBO);
        glViewport(0, 0, highResWidth, highResHeight);
        glScissor(0, 0, highResWidth, highResHeight);
        
        // 调用时域AI超分渲染接口
        // lowLightColorTexture为超分输入纹理（GL_TEXTURE_2D，mipLevels=1，最大尺寸2048*1024）
        // lowGboDepth为深度纹理
        // motionVectorTexture为运动矢量图像，运动矢量计算方式为当前渲染像素NDC坐标XY值减去上一帧NDC坐标XY值
        // dynamicMaskTexture为物体的动态遮罩图像，格式需为GL_RED或兼容格式
        //   R通道合法值为0.0、0.2或1.0（0.0表示静态物体，0.2表示运动物体如人物，1.0表示特效或半透明物体）
        // jitterX/jitterY为相机在X/Y方向上的抖动，在ndc坐标系下取值范围[-1/width,1/width]与[-1/height,1/height]
        HMS_XEG_RenderTemporalUpscale(
            lowLightColorTexture,
            lowGboDepth,
            motionVectorTexture,
            dynamicMaskTexture,
            -0.5f * jitterX,
            -0.5f * jitterY
        );
        
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        
        // 增加帧计数
        frameNum++;
        
        if (frameNum % 60 == 0) {
            printf("Rendered frame %llu with jitter (%.4f, %.4f)\n", 
                   frameNum, jitterX, jitterY);
        }
    }
    
    // 资源清理：OpenGL ES超分资源会自行释放
    void Cleanup() {
        if (upscaleFBO) glDeleteFramebuffers(1, &upscaleFBO);
        if (lowLightColorTexture) glDeleteTextures(1, &lowLightColorTexture);
        if (lowGboDepth) glDeleteTextures(1, &lowGboDepth);
        if (motionVectorTexture) glDeleteTextures(1, &motionVectorTexture);
        if (dynamicMaskTexture) glDeleteTextures(1, &dynamicMaskTexture);
        
        printf("Cleanup completed\n");
        isInitialized = false;
    }
    
private:
    // 步骤1：查询扩展特性 - 仅在支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME时才可使用时域AI超分接口
    bool CheckTemporalUpscaleSupport() {
        // 查询XEngine支持的GLES扩展信息
        const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
        if (!extensions) {
            printf("Failed to get XEngine extensions\n");
            return false;
        }
        
        // 检查是否支持时域AI超分
        if (!strstr(extensions, XEG_TEMPORAL_UPSCALE_EXTENSION_NAME)) {
            printf("Temporal AI upscale extension not found\n");
            return false;
        }
        
        printf("Temporal AI upscale is supported\n");
        return true;
    }
    
    // 步骤2：设置时域AI超分输入参数
    bool SetupParameters() {
        GLsizei inputSize[2] = {
            static_cast<GLsizei>(lowResWidth),
            static_cast<GLsizei>(lowResHeight)
        };
        // 设置超分输入纹理的真实宽高
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_INPUT_SIZE, inputSize);
        
        // 设置相机抖动的周期数，取值范围[4, 16]，推荐8
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_JITTER_NUM, &jitterNum);
        
        // 设置是否存在深度反转，此处为不存在深度反转
        GLboolean isDepthReversed = GL_FALSE;
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_DEPTH_REVERSED, &isDepthReversed);
        
        // 设置是否重置历史帧数据，true表示重置；历史帧未使用超分且当前帧开始使用超分时建议设置为true
        GLboolean resetHistory = GL_TRUE;
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_RESET_HISTORY, &resetHistory);
        
        // 设置画面偏向当前帧（鬼影少但可能闪烁）还是历史帧（鬼影多但更稳定）的平衡程度，取值范围[0.0, 1.0]
        GLfloat steadyLevel = 0.5f;
        HMS_XEG_TemporalUpscaleParameter(XEG_TEMPORAL_UPSCALE_STEADY_LEVEL, &steadyLevel);
        
        printf("Parameters configured: inputSize(%u,%u), jitterNum=%u\n", 
               lowResWidth, lowResHeight, jitterNum);
        return true;
    }
    
    // 创建超分所需的输入纹理：颜色、深度、运动矢量、动态遮罩（均需GL_TEXTURE_2D，mipLevels=1）
    bool CreateTextures() {
        glGenFramebuffers(1, &upscaleFBO);
        
        // 超分输入纹理（lowLightColorTexture）
        glGenTextures(1, &lowLightColorTexture);
        glBindTexture(GL_TEXTURE_2D, lowLightColorTexture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, lowResWidth, lowResHeight,
                     0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        
        // 深度纹理（lowGboDepth）
        glGenTextures(1, &lowGboDepth);
        glBindTexture(GL_TEXTURE_2D, lowGboDepth);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_DEPTH_COMPONENT24, lowResWidth, lowResHeight,
                     0, GL_DEPTH_COMPONENT, GL_UNSIGNED_INT, nullptr);
        
        // 运动矢量图像（motionVectorTexture），运动矢量计算方式为当前渲染像素NDC坐标XY值减去上一帧NDC坐标XY值
        glGenTextures(1, &motionVectorTexture);
        glBindTexture(GL_TEXTURE_2D, motionVectorTexture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RG16F, lowResWidth, lowResHeight,
                     0, GL_RG, GL_HALF_FLOAT, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        
        // 物体的动态遮罩图像（dynamicMaskTexture），格式需为GL_RED或兼容格式
        // R通道合法值为0.0、0.2或1.0：0.0表示静态物体，0.2表示运动物体如人物，1.0表示特效或半透明物体
        glGenTextures(1, &dynamicMaskTexture);
        glBindTexture(GL_TEXTURE_2D, dynamicMaskTexture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_R8, lowResWidth, lowResHeight,
                     0, GL_RED, GL_UNSIGNED_BYTE, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        
        glBindTexture(GL_TEXTURE_2D, 0);
        
        printf("Textures created successfully\n");
        return true;
    }
    
    // Halton序列生成函数，使用Halton算法生成[0.0, 1.0]的低差异序列
    float GetHaltonSequence(uint32_t index, uint32_t base) {
        float result = 0.0f;
        float fraction = 1.0f / base;
        
        while (index > 0) {
            result += fraction * (index % base);
            index /= base;
            fraction /= base;
        }
        
        return result;
    }
    
    // 步骤3：生成Jitter序列 - 保证低差异序列长度与jitterNum一致且在[-0.5, 0.5]范围内，再转换到UV坐标系
    void CalculateJitter() {
        // 此处需要保证生成的低差异序列长度与jitterNum保持一致，且在[-0.5, 0.5]的范围内
        jitterX = GetHaltonSequence((frameNum % jitterNum) + 1, 2) - 0.5f;
        jitterY = GetHaltonSequence((frameNum % jitterNum) + 1, 3) - 0.5f;
        
        // 转换到UV坐标系
        jitterX /= static_cast<float>(lowResWidth);
        jitterY /= static_cast<float>(lowResHeight);
    }
};

int main() {
    XEngineGLESTemporalUpscale upscale;
    
    if (!upscale.Initialize()) {
        printf("Initialization failed\n");
        return -1;
    }
    
    printf("Rendering 100 frames...\n");
    for (int i = 0; i < 100; i++) {
        upscale.Render();
    }
    
    upscale.Cleanup();
    
    printf("Demo completed successfully\n");
    return 0;
}