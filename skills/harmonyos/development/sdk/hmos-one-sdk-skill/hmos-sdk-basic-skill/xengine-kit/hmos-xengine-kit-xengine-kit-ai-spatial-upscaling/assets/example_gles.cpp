#include <cstring>
#include <cstdlib>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES2/gl2.h>
#include <GLES2/gl2ext.h>
#include <xengine/xeg_gles_extension.h>
#include <xengine/xeg_gles_neural_upscale.h>
#include <native_buffer/native_buffer.h>
#include <native_window/external_window.h>
#include <hilog/log.h>

#define LOG_TAG "XEngineAIUpscale"
#define LOG_DOMAIN 0x0001

class XEngineNeuralUpscaleGLES {
public:
    XEngineNeuralUpscaleGLES() 
        : m_renderWidth(800)
        , m_renderHeight(600)
        , m_displayWidth(1200)
        , m_displayHeight(900)
        , m_textureID(0)
        , m_fboID(0)
        , m_bufferHandle(nullptr)
        , m_nativeWindowBuffer(nullptr)
        , m_eglImage(EGL_NO_IMAGE_KHR)
        , m_fp_eglCreateImageKHR(nullptr)
        , m_fp_eglDestroyImageKHR(nullptr)
        , m_fp_glEGLImageTargetTexture2DOES(nullptr)
        , m_initialized(false) {}
    
    ~XEngineNeuralUpscaleGLES() {
        Cleanup();
    }

    bool Initialize() {
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Initialize XEngine Neural Upscale GLES");

        // 前置校验: 确认已获取EGL函数指针
        m_fp_eglCreateImageKHR = reinterpret_cast<PFNEGLCREATEIMAGEKHRPROC>(
            eglGetProcAddress("eglCreateImageKHR"));
        m_fp_eglDestroyImageKHR = reinterpret_cast<PFNEGLDESTROYIMAGEKHRPROC>(
            eglGetProcAddress("eglDestroyImageKHR"));
        m_fp_glEGLImageTargetTexture2DOES = reinterpret_cast<PFNGLEGLIMAGETARGETTEXTURE2DOESPROC>(
            eglGetProcAddress("glEGLImageTargetTexture2DOES"));

        if (!m_fp_eglCreateImageKHR || !m_fp_eglDestroyImageKHR || 
            !m_fp_glEGLImageTargetTexture2DOES) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to get EGL function pointers");
            return false;
        }

        // 查询XEngine支持的GLES扩展信息,只有在支持 XEG_NEURAL_UPSCALE_EXTENSION_NAME 扩展时才可以使用空域AI超分的相关接口
        const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
        if (!extensions) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to query XEngine extensions");
            return false;
        }

        if (!strstr(extensions, XEG_NEURAL_UPSCALE_EXTENSION_NAME)) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Neural upscale extension not supported");
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Neural upscale extension is supported");

        if (!CreateInputTexture()) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create input texture");
            return false;
        }

        if (!CreateFramebuffer()) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create framebuffer");
            Cleanup();
            return false;
        }

        m_initialized = true;
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "XEngine Neural Upscale GLES initialized successfully");
        return true;
    }

    bool ConfigureUpscale(float sharpness = 0.3f) {
        if (!m_initialized) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Not initialized");
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Configure upscale parameters: sharpness=%f", sharpness);

        // SHARPNESS: 锐化度参数,取值范围 [0,1],建议0.3-0.5(未设置时默认0.2)
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SHARPNESS, &sharpness);

        // SCISSOR: 裁剪窗口参数,格式为 [x, y, width, height],用于确定对输入图像采样的区域
        GLuint inputScissor[4] = {0, 0, m_renderWidth, m_renderHeight};
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SCISSOR, inputScissor);

        // INPUT_HANDLE: 设置与超分输入纹理关联的 OH_NativeBuffer handle
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_INPUT_HANDLE, m_bufferHandle);

        return true;
    }

    void RenderToInputTexture() {
        if (!m_initialized) {
            return;
        }

        glBindFramebuffer(GL_FRAMEBUFFER, m_fboID);
        glViewport(0, 0, m_renderWidth, m_renderHeight);

        glClearColor(0.5f, 0.5f, 0.5f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);

        glBindFramebuffer(GL_FRAMEBUFFER, 0);
    }

    void ExecuteUpscale() {
        if (!m_initialized) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Not initialized");
            return;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Execute neural upscale rendering");

        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        glViewport(0, 0, m_displayWidth, m_displayHeight);

        // 执行空域AI超分渲染命令,超分结果会写出到当前绑定的帧缓冲
        HMS_XEG_RenderNeuralUpscale(m_textureID);

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Neural upscale rendering completed");
    }

    // 游戏退出时释放游戏创建的资源(FBO/纹理/EGLImage/NativeWindowBuffer/NativeBuffer); GLES模式下XEngine内部资源会自行释放
    void Cleanup() {
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Cleanup resources");

        if (m_fboID != 0) {
            glDeleteFramebuffers(1, &m_fboID);
            m_fboID = 0;
        }

        if (m_textureID != 0) {
            glDeleteTextures(1, &m_textureID);
            m_textureID = 0;
        }

        if (m_eglImage != EGL_NO_IMAGE_KHR && m_fp_eglDestroyImageKHR) {
            m_fp_eglDestroyImageKHR(eglGetCurrentDisplay(), m_eglImage);
            m_eglImage = EGL_NO_IMAGE_KHR;
        }

        if (m_nativeWindowBuffer != nullptr) {
            OH_NativeWindow_DestroyNativeWindowBuffer(m_nativeWindowBuffer);
            m_nativeWindowBuffer = nullptr;
        }

        if (m_bufferHandle != nullptr) {
            OH_NativeBuffer_Unreference(m_bufferHandle);
            m_bufferHandle = nullptr;
        }

        m_initialized = false;
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Cleanup completed");
    }

    bool IsInitialized() const { return m_initialized; }

private:
    // 空域AI超分的输入纹理需要使用OH_NativeBuffer来创建; 输入纹理宽度有效范围 [448, 1728],超出该范围AI推理结果可能不正确
    bool CreateInputTexture() {
        OH_NativeBuffer_Config config = {};
        config.width = m_renderWidth;
        config.height = m_renderHeight;
        // OH_NativeBuffer使用标志: CPU_READ | CPU_READ_OFTEN | HW_TEXTURE | HW_RENDER | ALIGNMENT_512
        config.usage = NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_READ_OFTEN | 
                       NATIVEBUFFER_USAGE_HW_TEXTURE | NATIVEBUFFER_USAGE_HW_RENDER | 
                       NATIVEBUFFER_USAGE_ALIGNMENT_512;
        config.format = NATIVEBUFFER_PIXEL_FMT_RGBA_8888;

        m_bufferHandle = OH_NativeBuffer_Alloc(&config);
        if (m_bufferHandle == nullptr) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to allocate OH_NativeBuffer");
            return false;
        }

        m_nativeWindowBuffer = OH_NativeWindow_CreateNativeWindowBufferFromNativeBuffer(m_bufferHandle);
        if (m_nativeWindowBuffer == nullptr) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create NativeWindowBuffer");
            OH_NativeBuffer_Unreference(m_bufferHandle);
            m_bufferHandle = nullptr;
            return false;
        }

        m_eglImage = m_fp_eglCreateImageKHR(
            eglGetCurrentDisplay(), EGL_NO_CONTEXT, EGL_NATIVE_BUFFER_OHOS, 
            static_cast<EGLClientBuffer>(m_nativeWindowBuffer), nullptr);

        if (m_eglImage == EGL_NO_IMAGE_KHR) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create EGLImage");
            OH_NativeWindow_DestroyNativeWindowBuffer(m_nativeWindowBuffer);
            m_nativeWindowBuffer = nullptr;
            OH_NativeBuffer_Unreference(m_bufferHandle);
            m_bufferHandle = nullptr;
            return false;
        }

        glGenTextures(1, &m_textureID);
        glBindTexture(GL_TEXTURE_2D, m_textureID);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

        // 关联超分输入纹理和eglImage
        m_fp_glEGLImageTargetTexture2DOES(GL_TEXTURE_2D, m_eglImage);

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Input texture created successfully");
        return true;
    }

    // 创建FBO用于在输入纹理上渲染
    bool CreateFramebuffer() {
        glGenFramebuffers(1, &m_fboID);
        glBindFramebuffer(GL_FRAMEBUFFER, m_fboID);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, m_textureID, 0);

        GLenum status = glCheckFramebufferStatus(GL_FRAMEBUFFER);
        if (status != GL_FRAMEBUFFER_COMPLETE) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Framebuffer is not complete: %d", status);
            glDeleteFramebuffers(1, &m_fboID);
            m_fboID = 0;
            return false;
        }

        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Framebuffer created successfully");
        return true;
    }

private:
    uint32_t m_renderWidth;
    uint32_t m_renderHeight;
    uint32_t m_displayWidth;
    uint32_t m_displayHeight;

    GLuint m_textureID;
    GLuint m_fboID;
    OH_NativeBuffer* m_bufferHandle;
    OHNativeWindowBuffer* m_nativeWindowBuffer;
    EGLImageKHR m_eglImage;

    PFNEGLCREATEIMAGEKHRPROC m_fp_eglCreateImageKHR;
    PFNEGLDESTROYIMAGEKHRPROC m_fp_eglDestroyImageKHR;
    PFNGLEGLIMAGETARGETTEXTURE2DOESPROC m_fp_glEGLImageTargetTexture2DOES;

    bool m_initialized;
};

int main() {
    OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "XEngine Neural Upscale GLES Demo");

    XEngineNeuralUpscaleGLES upscale;

    if (!upscale.Initialize()) {
        OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Initialization failed");
        return -1;
    }

    if (!upscale.ConfigureUpscale(0.3f)) {
        OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Configuration failed");
        return -1;
    }

    upscale.RenderToInputTexture();
    upscale.ExecuteUpscale();

    upscale.Cleanup();

    OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Demo completed successfully");
    return 0;
}