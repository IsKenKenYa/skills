#include <iostream>
#include <string>
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl3.h>
#include <GLES2/gl2ext.h>
#include <sys/mman.h>
#include <native_image/native_image.h>
#include <native_window/external_window.h>
#include <native_buffer/native_buffer.h>
#include <hilog/log.h>

#define LOG_PRINT_DOMAIN 0xFF00
#define SUCCESS 0
#define FAILURE -1
#define INVALID_FD -1
#define BYTES_PER_PIXEL 4
#define MAX_COLOR_VALUE 255
#define MIN_INTENSITY 0.1
#define MAX_INTENSITY 1.0
#define INTENSITY_MULTIPLIER 2.0
#define INTENSITY_LIMIT 0.9
#define ANIMATION_SPEED_INCREMENT 0.05
#define ARROW_SIZE_DIVISOR 8
#define STEM_WIDTH_DIVISOR 16
#define HEAD_WIDTH_DIVISOR 8
#define HEAD_LENGTH_DIVISOR 4
#define HEAD_SLOPE_MULTIPLIER 1.5
#define ALPHA_SHIFT 24
#define RED_SHIFT 16
#define GREEN_SHIFT 8
#define BLUE_SHIFT 0

const char* g_vertexShaderSource = 
    "attribute vec4 aPosition;\n"
    "attribute vec2 aTexCoord;\n"
    "varying vec2 vTexCoord;\n"
    "uniform mat4 uTransformMatrix;\n"
    "void main() {\n"
    "    gl_Position = aPosition;\n"
    "    vTexCoord = (uTransformMatrix * vec4(aTexCoord, 0.0, 1.0)).xy;\n"
    "}\n";

const char* g_fragmentShaderSource = 
    "#extension GL_OES_EGL_image_external : require\n"
    "precision mediump float;\n"
    "varying vec2 vTexCoord;\n"
    "uniform samplerExternalOES uTexture;\n"
    "void main() {\n"
    "    gl_FragColor = texture2D(uTexture, vTexCoord);\n"
    "}\n";

class NativeImageRender {
private:
    EGLDisplay display_ = EGL_NO_DISPLAY;
    EGLContext context_ = EGL_NO_CONTEXT;
    EGLSurface surface_ = EGL_NO_SURFACE;
    EGLConfig config_ = nullptr;
    EGLNativeWindowType window_ = nullptr;
    uint64_t width_ = 0;
    uint64_t height_ = 0;
    
    OH_NativeImage* nativeImage_ = nullptr;
    OHNativeWindow* nativeWindow_ = nullptr;
    GLuint nativeImageTexId_ = 0;
    GLuint shaderProgram_ = 0;
    GLint positionAttrib_ = -1;
    GLint texCoordAttrib_ = -1;
    GLint textureUniform_ = -1;
    GLint transformMatrixUniform_ = -1;
    
public:
    bool Init(EGLNativeWindowType window, uint64_t width, uint64_t height) {
        window_ = window;
        width_ = width;
        height_ = height;
        
        if (!InitializeEGL()) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to initialize EGL");
            return false;
        }
        
        if (!CreateNativeImage()) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to create NativeImage");
            return false;
        }
        
        if (!CompileAndLinkShaders()) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to compile shaders");
            return false;
        }
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", 
                     "Init success, width: %{public}llu, height: %{public}llu", width, height);
        return true;
    }
    
    void ProduceAndConsume() {
        if (nativeWindow_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "NativeWindow is null");
            return;
        }
        
        OHNativeWindowBuffer* buffer = nullptr;
        int releaseFenceFd = INVALID_FD;
        
        // 从NativeWindow中获取OHNativeWindowBuffer
        int32_t result = OH_NativeWindow_NativeWindowRequestBuffer(nativeWindow_, &buffer, &releaseFenceFd);
        if (result != SUCCESS || buffer == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                         "Failed to request buffer, ret: %{public}d", result);
            return;
        }
        
        BufferHandle* handle = OH_NativeWindow_GetBufferHandleFromNative(buffer);
        if (handle == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to get buffer handle");
            return;
        }
        
        // 使用mmap获取虚拟地址
        void* mappedAddr = mmap(nullptr, handle->size, PROT_READ | PROT_WRITE, MAP_SHARED, handle->fd, 0);
        if (mappedAddr == MAP_FAILED) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to mmap buffer");
            return;
        }
        
        // 获取像素指针并绘制渐变内容
        uint32_t* pixel = static_cast<uint32_t*>(mappedAddr);
        DrawGradient(pixel, handle->stride / BYTES_PER_PIXEL, height_);
        
        // 解除内存映射
        int32_t munmapResult = munmap(mappedAddr, handle->size);
        if (munmapResult == FAILURE) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to munmap buffer");
        }
        
        // 设置刷新区域，将OHNativeWindowBuffer提交到NativeWindow（给消费者）
        Region region{nullptr, 0};
        result = OH_NativeWindow_NativeWindowFlushBuffer(nativeWindow_, buffer, releaseFenceFd, region);
        if (result != SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                         "Failed to flush buffer, ret: %{public}d", result);
            return;
        }
        
        // 通过OH_NativeImage获取最新帧更新相关联的OpenGL ES纹理
        int32_t updateRet = OH_NativeImage_UpdateSurfaceImage(nativeImage_);
        if (updateRet != SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                         "OH_NativeImage_UpdateSurfaceImage failed, ret: %{public}d", updateRet);
            return;
        }
        
        float matrix[16];
        // 获取最近调用UpdateSurfaceImage的纹理图像的变化矩阵
        updateRet = OH_NativeImage_GetTransformMatrixV2(nativeImage_, matrix);
        if (updateRet != SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                         "OH_NativeImage_GetTransformMatrixV2 failed, ret: %{public}d", updateRet);
            return;
        }
        
        Render(matrix);
    }
    
    void Cleanup() {
        if (nativeImage_ != nullptr) {
            // 销毁通过OH_NativeImage_Create创建的实例，销毁后该指针会被赋值为空；同时释放关联的NativeWindow
            OH_NativeImage_Destroy(&nativeImage_);
            nativeImage_ = nullptr;
            nativeWindow_ = nullptr;
            OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", "NativeImage destroyed");
        }
        
        if (shaderProgram_ != 0) {
            glDeleteProgram(shaderProgram_);
            shaderProgram_ = 0;
        }
        
        if (nativeImageTexId_ != 0) {
            glDeleteTextures(1, &nativeImageTexId_);
            nativeImageTexId_ = 0;
        }
        
        if (display_ != EGL_NO_DISPLAY) {
            eglMakeCurrent(display_, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
            if (surface_ != EGL_NO_SURFACE) {
                eglDestroySurface(display_, surface_);
                surface_ = EGL_NO_SURFACE;
            }
            if (context_ != EGL_NO_CONTEXT) {
                eglDestroyContext(display_, context_);
                context_ = EGL_NO_CONTEXT;
            }
            eglTerminate(display_);
            display_ = EGL_NO_DISPLAY;
        }
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", "Cleanup completed");
    }
    
private:
    bool InitializeEGL() {
        // 初始化EGL环境
        display_ = eglGetDisplay(EGL_DEFAULT_DISPLAY);
        if (display_ == EGL_NO_DISPLAY) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to get EGL display");
            return false;
        }
        
        if (!eglInitialize(display_, nullptr, nullptr)) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to initialize EGL");
            return false;
        }
        
        const EGLint attribs[] = {
            EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT,
            EGL_SURFACE_TYPE, EGL_WINDOW_BIT,
            EGL_RED_SIZE, 8,
            EGL_GREEN_SIZE, 8,
            EGL_BLUE_SIZE, 8,
            EGL_ALPHA_SIZE, 8,
            EGL_NONE
        };
        
        EGLint numConfigs;
        if (!eglChooseConfig(display_, attribs, &config_, 1, &numConfigs) || numConfigs == 0) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to choose EGL config");
            return false;
        }
        
        const EGLint contextAttribs[] = { EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE };
        context_ = eglCreateContext(display_, config_, EGL_NO_CONTEXT, contextAttribs);
        if (context_ == EGL_NO_CONTEXT) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to create EGL context");
            return false;
        }
        
        surface_ = eglCreateWindowSurface(display_, config_, window_, nullptr);
        if (surface_ == EGL_NO_SURFACE) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to create EGL surface");
            return false;
        }
        
        if (!eglMakeCurrent(display_, surface_, surface_, context_)) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to make EGL context current");
            return false;
        }
        
        glViewport(0, 0, static_cast<GLsizei>(width_), static_cast<GLsizei>(height_));
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", 
                     "EGL initialized, viewport: %{public}llu x %{public}llu", width_, height_);
        return true;
    }
    
    bool CreateNativeImage() {
        glGenTextures(1, &nativeImageTexId_);
        glBindTexture(GL_TEXTURE_EXTERNAL_OES, nativeImageTexId_);
        glTexParameteri(GL_TEXTURE_EXTERNAL_OES, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_EXTERNAL_OES, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
        glTexParameteri(GL_TEXTURE_EXTERNAL_OES, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
        glTexParameteri(GL_TEXTURE_EXTERNAL_OES, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
        
        // 创建OH_NativeImage实例，与OpenGL ES的纹理ID和纹理目标相关联；需与Destroy配合使用，否则内存泄露
        nativeImage_ = OH_NativeImage_Create(nativeImageTexId_, GL_TEXTURE_EXTERNAL_OES);
        if (nativeImage_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to create OH_NativeImage");
            return false;
        }
        
        // 获取与OH_NativeImage相关联的OHNativeWindow指针作为生产者端；Destroy时会自动释放，不要调用DestroyNativeWindow
        nativeWindow_ = OH_NativeImage_AcquireNativeWindow(nativeImage_);
        if (nativeWindow_ == nullptr) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", "Failed to acquire NativeWindow");
            return false;
        }
        
        // 设置NativeWindow的宽高
        int32_t result = OH_NativeWindow_NativeWindowHandleOpt(nativeWindow_, SET_BUFFER_GEOMETRY,
            static_cast<int32_t>(width_), static_cast<int32_t>(height_));
        if (result != SUCCESS) {
            OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                         "Failed to set buffer geometry, ret: %{public}d", result);
            return false;
        }
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", 
                     "NativeImage created, texId: %{public}u", nativeImageTexId_);
        return true;
    }
    
    bool CompileAndLinkShaders() {
        GLuint vertexShader = CompileShader(GL_VERTEX_SHADER, g_vertexShaderSource);
        if (vertexShader == 0) {
            return false;
        }
        
        GLuint fragmentShader = CompileShader(GL_FRAGMENT_SHADER, g_fragmentShaderSource);
        if (fragmentShader == 0) {
            glDeleteShader(vertexShader);
            return false;
        }
        
        shaderProgram_ = glCreateProgram();
        glAttachShader(shaderProgram_, vertexShader);
        glAttachShader(shaderProgram_, fragmentShader);
        glLinkProgram(shaderProgram_);
        
        GLint linked;
        glGetProgramiv(shaderProgram_, GL_LINK_STATUS, &linked);
        if (!linked) {
            GLint infoLen = 0;
            glGetProgramiv(shaderProgram_, GL_INFO_LOG_LENGTH, &infoLen);
            if (infoLen > 1) {
                std::unique_ptr<char[]> infoLog = std::make_unique<char[]>(infoLen);
                glGetProgramInfoLog(shaderProgram_, infoLen, nullptr, infoLog.get());
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                             "Error linking program: %{public}s", infoLog.get());
            }
            glDeleteProgram(shaderProgram_);
            glDeleteShader(vertexShader);
            glDeleteShader(fragmentShader);
            return false;
        }
        
        glUseProgram(shaderProgram_);
        positionAttrib_ = glGetAttribLocation(shaderProgram_, "aPosition");
        texCoordAttrib_ = glGetAttribLocation(shaderProgram_, "aTexCoord");
        textureUniform_ = glGetUniformLocation(shaderProgram_, "uTexture");
        transformMatrixUniform_ = glGetUniformLocation(shaderProgram_, "uTransformMatrix");
        
        glDeleteShader(vertexShader);
        glDeleteShader(fragmentShader);
        
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "NativeImageRender", "Shaders compiled and linked");
        return true;
    }
    
    GLuint CompileShader(GLenum type, const char* source) {
        GLuint shader = glCreateShader(type);
        glShaderSource(shader, 1, &source, nullptr);
        glCompileShader(shader);
        
        GLint compiled;
        glGetShaderiv(shader, GL_COMPILE_STATUS, &compiled);
        if (!compiled) {
            GLint infoLen = 0;
            glGetShaderiv(shader, GL_INFO_LOG_LENGTH, &infoLen);
            if (infoLen > 1) {
                std::unique_ptr<char[]> infoLog = std::make_unique<char[]>(infoLen);
                glGetShaderInfoLog(shader, infoLen, nullptr, infoLog.get());
                OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "NativeImageRender", 
                             "Error compiling shader: %{public}s", infoLog.get());
            }
            glDeleteShader(shader);
            return 0;
        }
        return shader;
    }
    
    void DrawGradient(uint32_t* pixel, uint64_t width, uint64_t height) {
        static double time = 0.0;
        time += ANIMATION_SPEED_INCREMENT;
        double offset = (sin(time) + MAX_INTENSITY) / INTENSITY_MULTIPLIER;
        
        for (uint64_t y = 0; y < height; y++) {
            for (uint64_t x = 0; x < width; x++) {
                double normalizedX = static_cast<double>(x) / static_cast<double>(width - 1);
                
                uint8_t red = static_cast<uint8_t>((1.0 - normalizedX) * MAX_COLOR_VALUE);
                uint8_t blue = static_cast<uint8_t>(normalizedX * MAX_COLOR_VALUE);
                uint8_t green = 0;
                uint8_t alpha = MAX_COLOR_VALUE;
                
                double intensity = fabs(normalizedX - offset);
                intensity = MAX_INTENSITY - std::min(INTENSITY_MULTIPLIER * intensity, INTENSITY_LIMIT);
                intensity = std::max(intensity, MIN_INTENSITY);
                
                red = static_cast<uint8_t>(red * intensity);
                green = static_cast<uint8_t>(green * intensity);
                blue = static_cast<uint8_t>(blue * intensity);
                
                *pixel++ = (static_cast<uint32_t>(alpha) << ALPHA_SHIFT) | 
                           (static_cast<uint32_t>(red) << RED_SHIFT) |
                           (static_cast<uint32_t>(green) << GREEN_SHIFT) | 
                           (static_cast<uint32_t>(blue) << BLUE_SHIFT);
            }
        }
    }
    
    void Render(float matrix[16]) {
        glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);
        
        glUseProgram(shaderProgram_);
        
        glUniformMatrix4fv(transformMatrixUniform_, 1, GL_FALSE, matrix);
        glUniform1i(textureUniform_, 0);
        
        GLfloat vertices[] = {
            -1.0f, -1.0f, 0.0f,
             1.0f, -1.0f, 0.0f,
            -1.0f,  1.0f, 0.0f,
             1.0f,  1.0f, 0.0f
        };
        
        GLfloat texCoords[] = {
            0.0f, 0.0f,
            1.0f, 0.0f,
            0.0f, 1.0f,
            1.0f, 1.0f
        };
        
        glVertexAttribPointer(positionAttrib_, 3, GL_FLOAT, GL_FALSE, 0, vertices);
        glEnableVertexAttribArray(positionAttrib_);
        
        glVertexAttribPointer(texCoordAttrib_, 2, GL_FLOAT, GL_FALSE, 0, texCoords);
        glEnableVertexAttribArray(texCoordAttrib_);
        
        glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
        
        glDisableVertexAttribArray(positionAttrib_);
        glDisableVertexAttribArray(texCoordAttrib_);
        
        eglSwapBuffers(display_, surface_);
    }
};

int main() {
    NativeImageRender render;
    
    EGLNativeWindowType window = nullptr;
    uint64_t width = 1920;
    uint64_t height = 1080;
    
    if (!render.Init(window, width, height)) {
        OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_PRINT_DOMAIN, "Main", "Failed to initialize NativeImageRender");
        return FAILURE;
    }
    
    for (int i = 0; i < 100; i++) {
        render.ProduceAndConsume();
        OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "Main", "Frame %{public}d rendered", i);
    }
    
    render.Cleanup();
    
    OH_LOG_Print(LOG_APP, LOG_INFO, LOG_PRINT_DOMAIN, "Main", "NativeImage demo completed");
    return SUCCESS;
}