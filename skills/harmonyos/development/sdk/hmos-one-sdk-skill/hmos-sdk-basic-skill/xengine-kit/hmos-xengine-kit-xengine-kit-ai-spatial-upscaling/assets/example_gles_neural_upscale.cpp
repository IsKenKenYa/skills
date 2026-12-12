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

enum XEngineNeuralUpscaleError {
    SUCCESS = 0,
    ERROR_EXTENSION_QUERY_FAILED = 1001,
    ERROR_EXTENSION_NOT_SUPPORTED = 1002,
    ERROR_FUNCTION_POINTER_NOT_FOUND = 1003,
    ERROR_NATIVE_BUFFER_ALLOC_FAILED = 1004,
    ERROR_NATIVE_WINDOW_BUFFER_CREATE_FAILED = 1005,
    ERROR_EGL_IMAGE_CREATE_FAILED = 1006,
    ERROR_FRAMEBUFFER_INCOMPLETE = 1007,
    ERROR_INVALID_PARAMETER = 1010
};

class GLESNeuralUpscaler {
private:
    uint32_t renderWidth;
    uint32_t renderHeight;
    uint32_t displayWidth;
    uint32_t displayHeight;
    
    OH_NativeBuffer* bufferHandle;
    OHNativeWindowBuffer* nativeWindowBuffer;
    EGLImageKHR eglImage;
    GLuint textureID;
    GLuint fboID;
    
    PFNEGLCREATEIMAGEKHRPROC fp_eglCreateImageKHR;
    PFNEGLDESTROYIMAGEKHRPROC fp_eglDestroyImageKHR;
    PFNGLEGLIMAGETARGETTEXTURE2DOESPROC fp_glEGLImageTargetTexture2DOES;

public:
    GLESNeuralUpscaler(uint32_t renderW, uint32_t renderH, uint32_t displayW, uint32_t displayH)
        : renderWidth(renderW), renderHeight(renderH), displayWidth(displayW), displayHeight(displayH),
          bufferHandle(nullptr), nativeWindowBuffer(nullptr), eglImage(EGL_NO_IMAGE_KHR),
          textureID(0), fboID(0) {
    }
    
    ~GLESNeuralUpscaler() {
        cleanup();
    }

    XEngineNeuralUpscaleError initialize() {
        XEngineNeuralUpscaleError error = queryExtension();
        if (error != SUCCESS) {
            return error;
        }
        
        error = getFunctionPointers();
        if (error != SUCCESS) {
            return error;
        }
        
        error = createInputTexture();
        if (error != SUCCESS) {
            return error;
        }
        
        error = configureUpscaleParameters();
        if (error != SUCCESS) {
            return error;
        }
        
        return SUCCESS;
    }

    // 查询XEngine支持的GLES扩展信息,只有在支持 XEG_NEURAL_UPSCALE_EXTENSION_NAME 扩展时才可以使用空域AI超分的相关接口
    XEngineNeuralUpscaleError queryExtension() {
        const char* extensions = (const char*)HMS_XEG_GetString(XEG_EXTENSIONS);
        if (extensions == nullptr) {
            return ERROR_EXTENSION_QUERY_FAILED;
        }
        
        if (!strstr(extensions, XEG_NEURAL_UPSCALE_EXTENSION_NAME)) {
            return ERROR_EXTENSION_NOT_SUPPORTED;
        }
        
        return SUCCESS;
    }

    XEngineNeuralUpscaleError getFunctionPointers() {
        fp_eglCreateImageKHR = reinterpret_cast<PFNEGLCREATEIMAGEKHRPROC>(
            eglGetProcAddress("eglCreateImageKHR"));
        fp_eglDestroyImageKHR = reinterpret_cast<PFNEGLDESTROYIMAGEKHRPROC>(
            eglGetProcAddress("eglDestroyImageKHR"));
        fp_glEGLImageTargetTexture2DOES = reinterpret_cast<PFNGLEGLIMAGETARGETTEXTURE2DOESPROC>(
            eglGetProcAddress("glEGLImageTargetTexture2DOES"));
        
        if (!fp_eglCreateImageKHR || !fp_eglDestroyImageKHR || !fp_glEGLImageTargetTexture2DOES) {
            return ERROR_FUNCTION_POINTER_NOT_FOUND;
        }
        
        return SUCCESS;
    }

    // 空域AI超分的输入纹理需要使用OH_NativeBuffer来创建; 输入纹理宽度有效范围 [448, 1728],超出该范围AI推理结果可能不正确
    XEngineNeuralUpscaleError createInputTexture() {
        OH_NativeBuffer_Config config = {};
        config.width = renderWidth;
        config.height = renderHeight;
        // OH_NativeBuffer使用标志: CPU_READ | CPU_READ_OFTEN | HW_TEXTURE | HW_RENDER | ALIGNMENT_512
        config.usage = NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_READ_OFTEN |
                       NATIVEBUFFER_USAGE_HW_TEXTURE | NATIVEBUFFER_USAGE_HW_RENDER |
                       NATIVEBUFFER_USAGE_ALIGNMENT_512;
        config.format = NATIVEBUFFER_PIXEL_FMT_RGBA_8888;
        
        bufferHandle = OH_NativeBuffer_Alloc(&config);
        if (bufferHandle == nullptr) {
            return ERROR_NATIVE_BUFFER_ALLOC_FAILED;
        }
        
        nativeWindowBuffer = OH_NativeWindow_CreateNativeWindowBufferFromNativeBuffer(bufferHandle);
        if (nativeWindowBuffer == nullptr) {
            OH_NativeBuffer_Unreference(bufferHandle);
            bufferHandle = nullptr;
            return ERROR_NATIVE_WINDOW_BUFFER_CREATE_FAILED;
        }
        
        eglImage = fp_eglCreateImageKHR(
            eglGetCurrentDisplay(),
            EGL_NO_CONTEXT,
            EGL_NATIVE_BUFFER_OHOS,
            static_cast<EGLClientBuffer>(nativeWindowBuffer),
            nullptr
        );
        
        if (eglImage == EGL_NO_IMAGE_KHR) {
            OH_NativeWindow_DestroyNativeWindowBuffer(nativeWindowBuffer);
            nativeWindowBuffer = nullptr;
            OH_NativeBuffer_Unreference(bufferHandle);
            bufferHandle = nullptr;
            return ERROR_EGL_IMAGE_CREATE_FAILED;
        }
        
        glGenTextures(1, &textureID);
        glBindTexture(GL_TEXTURE_2D, textureID);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        // 关联超分输入纹理和eglImage
        fp_glEGLImageTargetTexture2DOES(GL_TEXTURE_2D, eglImage);
        
        glGenFramebuffers(1, &fboID);
        glBindFramebuffer(GL_FRAMEBUFFER, fboID);
        glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, textureID, 0);
        
        if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) {
            cleanup();
            return ERROR_FRAMEBUFFER_INCOMPLETE;
        }
        
        glViewport(0, 0, renderWidth, renderHeight);
        return SUCCESS;
    }

    XEngineNeuralUpscaleError configureUpscaleParameters() {
        float sharpness = 0.3f;
        // SHARPNESS: 锐化度参数,取值范围 [0,1],建议0.3-0.5(未设置时默认0.2)
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SHARPNESS, &sharpness);
        
        // SCISSOR: 裁剪窗口参数,格式为 [x, y, width, height],用于确定对输入图像采样的区域
        GLuint inputScissor[4] = {0, 0, renderWidth, renderHeight};
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_SCISSOR, inputScissor);
        
        // INPUT_HANDLE: 设置与超分输入纹理关联的 OH_NativeBuffer handle
        HMS_XEG_NeuralUpscaleParameter(XEG_NEURAL_UPSCALE_INPUT_HANDLE, bufferHandle);
        
        return SUCCESS;
    }

    void renderUpscale() {
        glBindFramebuffer(GL_FRAMEBUFFER, fboID);
        glViewport(0, 0, renderWidth, renderHeight);
        
        glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);
        
        glBindFramebuffer(GL_FRAMEBUFFER, 0);
        glViewport(0, 0, displayWidth, displayHeight);
        
        // 执行空域AI超分渲染命令,超分结果会写出到当前绑定的帧缓冲
        HMS_XEG_RenderNeuralUpscale(textureID);
    }

    // 游戏退出时释放游戏创建的资源(FBO/纹理/EGLImage/NativeWindowBuffer/NativeBuffer); GLES模式下XEngine内部资源会自行释放
    void cleanup() {
        if (fboID != 0) {
            glDeleteFramebuffers(1, &fboID);
            fboID = 0;
        }
        
        if (textureID != 0) {
            glDeleteTextures(1, &textureID);
            textureID = 0;
        }
        
        if (eglImage != EGL_NO_IMAGE_KHR && fp_eglDestroyImageKHR) {
            fp_eglDestroyImageKHR(eglGetCurrentDisplay(), eglImage);
            eglImage = EGL_NO_IMAGE_KHR;
        }
        
        if (nativeWindowBuffer != nullptr) {
            OH_NativeWindow_DestroyNativeWindowBuffer(nativeWindowBuffer);
            nativeWindowBuffer = nullptr;
        }
        
        if (bufferHandle != nullptr) {
            OH_NativeBuffer_Unreference(bufferHandle);
            bufferHandle = nullptr;
        }
    }
};

int main() {
    uint32_t renderWidth = 800;
    uint32_t renderHeight = 600;
    uint32_t displayWidth = 1200;
    uint32_t displayHeight = 900;
    
    GLESNeuralUpscaler upscaler(renderWidth, renderHeight, displayWidth, displayHeight);
    
    XEngineNeuralUpscaleError error = upscaler.initialize();
    if (error != SUCCESS) {
        printf("Initialization failed with error code: %d\n", error);
        return -1;
    }
    
    upscaler.renderUpscale();
    
    printf("Neural upscale completed successfully\n");
    
    return 0;
}