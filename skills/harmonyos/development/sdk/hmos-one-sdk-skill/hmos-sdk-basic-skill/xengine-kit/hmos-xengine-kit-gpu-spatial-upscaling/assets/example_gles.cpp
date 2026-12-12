#include <cstring>
#include <cstdlib>
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_spatial_upscale.h>

class GLESSpatialUpscaler {
private:
    bool m_supported;
    uint32_t m_renderWidth;
    uint32_t m_renderHeight;
    uint32_t m_upscaleWidth;
    uint32_t m_upscaleHeight;
    float m_sharpness;
    GLuint m_inputTexture;
    GLuint m_outputFramebuffer;
    GLuint m_outputTexture;
    
public:
    GLESSpatialUpscaler(uint32_t renderWidth, uint32_t renderHeight,
                        uint32_t upscaleWidth, uint32_t upscaleHeight)
        : m_renderWidth(renderWidth), m_renderHeight(renderHeight),
          m_upscaleWidth(upscaleWidth), m_upscaleHeight(upscaleHeight),
          m_sharpness(0.3f), m_inputTexture(0), m_outputFramebuffer(0),
          m_outputTexture(0) {
        
        m_supported = checkExtensionSupport();
        
        if (m_supported) {
            createTextures();
            configureParameters();
        }
    }
    
    ~GLESSpatialUpscaler() {
        cleanupResources();
    }
    
    // 使用此头文件接口前必须通过 HMS_XEG_GetString 查询 XEG_SPATIAL_UPSCALE_EXTENSION_NAME 扩展可用; HMS_XEG_GetString 依赖当前线程已绑定有效的 OpenGL ES 上下文(已 eglMakeCurrent),否则返回 nullptr
    bool checkExtensionSupport() {
        const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
        if (!extensions) {
            return false;
        }
        
        bool supported = strstr(extensions, XEG_SPATIAL_UPSCALE_EXTENSION_NAME) != nullptr;
        
        if (!supported) {
            printf("Warning: XEG_SPATIAL_UPSCALE_EXTENSION_NAME not supported\n");
        }
        
        return supported;
    }
    
    void createTextures() {
        glGenTextures(1, &m_inputTexture);
        glBindTexture(GL_TEXTURE_2D, m_inputTexture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, m_renderWidth, m_renderHeight,
                     0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        
        glGenTextures(1, &m_outputTexture);
        glBindTexture(GL_TEXTURE_2D, m_outputTexture);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, m_upscaleWidth, m_upscaleHeight,
                     0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        
        glGenFramebuffers(1, &m_outputFramebuffer);
        glBindFramebuffer(GL_FRAMEBUFFER, m_outputFramebuffer);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0,
                                GL_TEXTURE_2D, m_outputTexture, 0);
        
        if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) {
            printf("Error: Framebuffer not complete\n");
            cleanupResources();
        }
        
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
    }
    
    void configureParameters() {
        // SHARPNESS: 锐化度参数,取值范围 [0,1],param 必须指向 float 类型变量
        HMS_XEG_SpatialUpscaleParameter(XEG_SPATIAL_UPSCALE_SHARPNESS, &m_sharpness);

        // SCISSOR 必须传入无符号整型数组 GLuint[4] (不能用 int[])
        GLuint scissor[4] = {0, 0, m_renderWidth, m_renderHeight};
        HMS_XEG_SpatialUpscaleParameter(XEG_SPATIAL_UPSCALE_SCISSOR, scissor);
    }
    
    void setSharpness(float sharpness) {
        if (sharpness < 0.0f || sharpness > 1.0f) {
            printf("Warning: Sharpness out of range [0,1], using default 0.3\n");
            sharpness = 0.3f;
        }
        
        m_sharpness = sharpness;
        HMS_XEG_SpatialUpscaleParameter(XEG_SPATIAL_UPSCALE_SHARPNESS, &m_sharpness);
    }
    
    // 执行空域GPU超分渲染命令: 超分接口调用后绘制到当前绑定的帧缓冲; 必须在渲染前完成参数配置
    void performUpscale() {
        if (!m_supported) {
            fallbackUpscale();
            return;
        }
        
        glBindFramebuffer(GL_FRAMEBUFFER, m_outputFramebuffer);
        glViewport(0, 0, m_upscaleWidth, m_upscaleHeight);
        glScissor(0, 0, m_upscaleWidth, m_upscaleHeight);
        
        HMS_XEG_RenderSpatialUpscale(m_inputTexture); // 执行空域GPU超分渲染命令
        
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
    }
    
    // 降级渲染: 设备不支持超分扩展时跳过超分处理,使用 glBlitFramebuffer 以原始分辨率渲染
    void fallbackUpscale() {
        GLuint tempFBO;
        glGenFramebuffers(1, &tempFBO);
        glBindFramebuffer(GL_READ_FRAMEBUFFER, tempFBO);
        glFramebufferTexture2D(GL_READ_FRAMEBUFFER, GL_COLOR_ATTACHMENT0,
                                GL_TEXTURE_2D, m_inputTexture, 0);
        
        glBindFramebuffer(GL_DRAW_FRAMEBUFFER, m_outputFramebuffer);
        glBlitFramebuffer(0, 0, m_renderWidth, m_renderHeight,
                          0, 0, m_upscaleWidth, m_upscaleHeight,
                          GL_COLOR_BUFFER_BIT, GL_LINEAR);
        
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        glDeleteFramebuffers(1, &tempFBO);
    }
    
    GLuint getInputTexture() const { return m_inputTexture; }
    GLuint getOutputTexture() const { return m_outputTexture; }
    bool isSupported() const { return m_supported; }
    
private:
    void cleanupResources() {
        if (m_inputTexture) {
            glDeleteTextures(1, &m_inputTexture);
            m_inputTexture = 0;
        }
        if (m_outputTexture) {
            glDeleteTextures(1, &m_outputTexture);
            m_outputTexture = 0;
        }
        if (m_outputFramebuffer) {
            glDeleteFramebuffers(1, &m_outputFramebuffer);
            m_outputFramebuffer = 0;
        }
    }
};

int main() {
    uint32_t renderWidth = 800;
    uint32_t renderHeight = 600;
    uint32_t upscaleWidth = 1200;
    uint32_t upscaleHeight = 900;
    
    GLESSpatialUpscaler upscaler(renderWidth, renderHeight, upscaleWidth, upscaleHeight);
    
    if (!upscaler.isSupported()) {
        printf("Using fallback upscale mode\n");
    }
    
    upscaler.setSharpness(0.3f);
    
    GLuint inputTexture = upscaler.getInputTexture();
    glBindTexture(GL_TEXTURE_2D, inputTexture);
    unsigned char* data = new unsigned char[renderWidth * renderHeight * 4];
    for (uint32_t i = 0; i < renderWidth * renderHeight * 4; i++) {
        data[i] = (i % 256);
    }
    glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, renderWidth, renderHeight,
                    GL_RGBA, GL_UNSIGNED_BYTE, data);
    delete[] data;
    
    upscaler.performUpscale();
    
    GLuint outputTexture = upscaler.getOutputTexture();
    glBindTexture(GL_TEXTURE_2D, outputTexture);
    
    printf("Upscale completed: %ux%u -> %ux%u\n", 
           renderWidth, renderHeight, upscaleWidth, upscaleHeight);
    
    return 0;
}