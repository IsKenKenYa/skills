---
name: hmos-arkgraphics-2d-native-buffer
description: 提供NativeBuffer共享内存管理、NativeWindow图形Buffer生产消费、NativeImage Surface与OpenGL纹理绑定及NativeFence GPU/CPU同步能力+覆盖缓冲区申请映射、窗口Buffer流转、纹理消费、fence同步四个子模块+仅支持C/C++ Native层开发需配合EGL/XComponent使用+适用于图形处理、视频渲染、相机预览等共享内存与缓冲区同步场景
---

# ArkGraphics 2D图形缓冲区开发指导技能

## 功能描述

本技能涵盖HarmonyOS ArkGraphics 2D图形缓冲区的四大核心模块，为Native层C/C++开发提供完整的图形缓冲区管理能力：

**NativeBuffer**：共享内存模块，支持ION内存的申请、映射、查询和释放，提供引用计数管理和颜色空间/元数据配置。

**NativeWindow**：本地平台化窗口，作为图形队列生产者端，支持通过XComponent获取窗口实例、设置Buffer属性、申请和提交图形Buffer，适用于CPU渲染场景。

**NativeImage**：Surface与OpenGL外部纹理绑定模块，作为图形队列消费者端，将生产端写入的Buffer内容更新到OpenGL ES外部纹理，支持变换矩阵获取和丢帧模式。

**NativeFence**：GPU/CPU内存访问同步模块，管理fenceFd同步状态，支持阻塞等待、永久阻塞、关闭和有效性检查。

## 使用场景

### 触发词
- "NativeBuffer"、"共享内存"、"ION内存映射"
- "NativeWindow"、"图形Buffer"、"XComponent窗口"
- "NativeImage"、"Surface绑定OpenGL纹理"
- "NativeFence"、"fenceFd同步"、"GPU/CPU同步"

### 能做
- 创建和销毁OH_NativeBuffer实例，映射ION内存到进程空间
- 通过XComponent获取OHNativeWindow，设置Buffer属性并申请/提交Buffer
- 创建OH_NativeImage实例关联OpenGL纹理，获取NativeWindow生产端
- 检查fenceFd有效性，设置超时/永久阻塞等待，关闭fenceFd
- 管理引用计数、颜色空间、元数据属性
- 处理fenceFd同步机制防止花屏

### 绝不做
- 不处理纯ArkTS开发场景（仅支持C/C++）
- 不替代EGL/GLES渲染管线中的GPU渲染（CPU渲染场景才使用mmap写入）
- 不在OH_OnFrameAvailableListener回调中调用NativeImage其他接口
- 不跨进程传递NativeWindow或NativeBuffer指针
- 不忽略fenceFd等待（会导致花屏裂屏HEBC fault）
- 不手动销毁OH_NativeImage_AcquireNativeWindow获取的NativeWindow

### 补充
- NativeBuffer：API 9+，SystemCapability.Graphic.Graphic2D.NativeBuffer，非线程安全
- NativeWindow：API 8+，SystemCapability.Graphic.Graphic2D.NativeWindow，非线程安全
- NativeImage：API 9+，SystemCapability.Graphic.Graphic2D.NativeImage，需EGL环境，非线程安全
- NativeFence：API 20+，SystemCapability.Graphic.Graphic2D.NativeWindow，非线程安全
- Alloc/Create必须与Unreference/Destroy配对使用，否则内存泄漏
- Map与Unmap、mmap与munmap必须成对调用

## 调用规范和规则

### 输入约束
- width/height：必须大于0，单位像素
- format：有效的OH_NativeBuffer_Format / PixelFormat枚举值
- usage：有效的OH_NativeBuffer_Usage枚举值组合
- fenceFd：必须是有效的文件描述符（非负整数），通过系统接口创建
- textureId：有效的OpenGL ES纹理ID，textureTarget为GL_TEXTURE_2D或GL_TEXTURE_EXTERNAL_OES
- timeout：单位毫秒，-1表示永久等待，0表示立即返回

### 执行约束
- 单次内存映射操作：最大耗时100ms
- 引用计数：Reference与Unreference必须成对使用
- 内存映射：Map与Unmap、mmap与munmap必须成对使用
- fenceFd等待：建议timeout 3000ms，必须等待POLLIN事件
- 顺序约束：必须先设置宽高（SET_BUFFER_GEOMETRY）再申请Buffer
- NativeImage接口必须在OpenGL ES环境上下文的线程中调用
- NativeImage_UpdateSurfaceImage需在收到OH_OnFrameAvailableListener回调后调用

### 内容约束
- 禁止使用已释放的NativeBuffer/NativeWindow/NativeImage指针
- 禁止在未Map/mmap的情况下访问内存
- 禁止跨进程传递指针
- 禁止超出内存边界访问
- 禁止acquireFenceFd与releaseFenceFd使用相同值
- 禁止在回调函数中调用NativeImage其他接口
- 禁止OH_NativeImage_AcquireNativeWindowBuffer与UpdateSurfaceImage同时使用

### 降级约束
- Alloc失败：返回NULL，检查usage/format参数和系统内存
- Map/mmap失败：检查usage是否含CPU_READ/CPU_WRITE，检查BufferHandle的fd和size
- RequestBuffer失败：使用AbortBuffer返还Buffer，检查消费端状态
- fenceFd无效/超时：返回false，记录日志，可选择重试或降级为非同步
- NativeImage Create失败：检查纹理ID是否有效
- 无可用Buffer：返回NATIVE_ERROR_NO_BUFFER，等待生产端提交

## 调用流程和步骤

### 一、NativeBuffer开发流程

#### 步骤1：添加依赖和头文件

CMakeLists.txt添加：`libnative_buffer.so`

```c
#include <native_buffer/native_buffer.h>
#include <native_buffer/buffer_common.h>
```

#### 步骤2：创建实例并映射内存

```c
OH_NativeBuffer_Config config = {
    .width = 1920, .height = 1080,
    .format = NATIVEBUFFER_PIXEL_FMT_RGBA_8888,
    .usage = NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_WRITE | NATIVEBUFFER_USAGE_MEM_DMA,
};
OH_NativeBuffer *buffer = OH_NativeBuffer_Alloc(&config);
if (buffer == nullptr) { return -1; }

void* virAddr = nullptr;
int32_t ret = OH_NativeBuffer_Map(buffer, &virAddr);
if (ret != 0) { OH_NativeBuffer_Unreference(buffer); return -1; }

// 使用virAddr读写缓冲区内容
memset(virAddr, 0x80, config.width * config.height * 4);

OH_NativeBuffer_Unmap(buffer);
OH_NativeBuffer_Unreference(buffer);  // 引用计数为0时自动析构
```

#### 步骤3：属性查询与高级配置（可选）

```c
OH_NativeBuffer_Config getConfig = {};
OH_NativeBuffer_GetConfig(buffer, &getConfig);
uint32_t seqNum = OH_NativeBuffer_GetSeqNum(buffer);

// 颜色空间（API 11+）
OH_NativeBuffer_SetColorSpace(buffer, OH_COLORSPACE_BT709_FULL);

// 元数据
OH_NativeBuffer_MetadataType metadataType = OH_VIDEO_HDR_HLG;
OH_NativeBuffer_SetMetadataValue(buffer, OH_HDR_METADATA_TYPE,
    sizeof(OH_NativeBuffer_MetadataType), (uint8_t*)&metadataType);
```

### 二、NativeWindow开发流程

#### 步骤1：通过XComponent获取窗口实例

在ArkTS层添加XComponent组件，在Native层注册回调获取OHNativeWindow：

```cpp
// ArkTS层
XComponent({ id: 'xcomponentId', type: 'texture', libraryname: 'nativerender' })

// Native C++层注册回调
void OnSurfaceCreatedCB(OH_NativeXComponent* component, void* window) {
    OHNativeWindow* nativeWindow = static_cast<OHNativeWindow*>(window);
    // 保存nativeWindow供后续使用
}
OH_NativeXComponent_RegisterCallback(nativeXComponent, &callback_);
```

#### 步骤2：设置属性、申请Buffer、写入并提交

```cpp
#include <native_window/external_window.h>
#include <sys/mman.h>
#include <sys/poll.h>

// 1. 设置宽高和格式
int32_t ret = OH_NativeWindow_NativeWindowHandleOpt(nativeWindow, SET_BUFFER_GEOMETRY, 1920, 1080);
ret = OH_NativeWindow_NativeWindowHandleOpt(nativeWindow, SET_USAGE,
    NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_WRITE);

// 2. 申请Buffer
int fenceFd = -1;
OHNativeWindowBuffer *nativeWindowBuffer = nullptr;
ret = OH_NativeWindow_NativeWindowRequestBuffer(nativeWindow, &nativeWindowBuffer, &fenceFd);
if (ret != NATIVE_ERROR_OK || nativeWindowBuffer == nullptr) { return; }

BufferHandle *handle = OH_NativeWindow_GetBufferHandleFromNative(nativeWindowBuffer);

// 3. mmap映射并等待fence
void *mappedAddr = mmap(handle->virAddr, handle->size, PROT_READ | PROT_WRITE, MAP_SHARED, handle->fd, 0);
if (fenceFd != -1) {
    struct pollfd pfd = {.fd = fenceFd, .events = POLLIN};
    poll(&pfd, 1, 3000);  // 等待releaseFenceFd
    close(fenceFd);
}

// 4. 写入像素数据并提交
uint32_t *pixel = static_cast<uint32_t*>(mappedAddr);
for (uint64_t i = 0; i < (uint64_t)handle->width * handle->height; i++) {
    *pixel++ = 0xFF00FF00;  // 绿色
}

Region region{nullptr, 0};
OH_NativeWindow_NativeWindowFlushBuffer(nativeWindow, nativeWindowBuffer, -1, region);
munmap(mappedAddr, handle->size);  // 提交后解除映射
```

### 三、NativeImage开发流程

#### 步骤1：初始化EGL并创建实例

```cpp
#include <native_image/native_image.h>
#include <EGL/egl.h>
#include <GLES3/gl3.h>

// 初始化EGL环境（eglGetDisplay/eglInitialize/eglCreateContext/eglMakeCurrent）
GLuint texId = 0;
glGenTextures(1, &texId);
glBindTexture(GL_TEXTURE_EXTERNAL_OES, texId);
glTexParameteri(GL_TEXTURE_EXTERNAL_OES, GL_TEXTURE_MIN_FILTER, GL_LINEAR);

OH_NativeImage *nativeImage = OH_NativeImage_Create(texId, GL_TEXTURE_EXTERNAL_OES);
OHNativeWindow *nativeWindow = OH_NativeImage_AcquireNativeWindow(nativeImage);
OH_NativeWindow_NativeWindowHandleOpt(nativeWindow, SET_BUFFER_GEOMETRY,
    static_cast<int32_t>(width), static_cast<int32_t>(height));
```

#### 步骤2：生产内容并更新到纹理

```cpp
// 生产端通过NativeWindow写入Buffer内容（RequestBuffer -> mmap -> FlushBuffer）
// 然后消费端更新到OpenGL纹理
int32_t ret = OH_NativeImage_UpdateSurfaceImage(nativeImage);
if (ret != NATIVE_ERROR_OK) { return; }

float matrix[16];
OH_NativeImage_GetTransformMatrixV2(nativeImage, matrix);
// 使用matrix渲染纹理

// 销毁时
OH_NativeImage_Destroy(&nativeImage);
nativeWindow = nullptr;  // NativeWindow由Destroy释放，置空防野指针
```

### 四、NativeFence开发流程

#### 步骤1：创建fenceFd并验证

```cpp
#include <native_fence/native_fence.h>
#include <sys/signalfd.h>

sigset_t mask;
sigemptyset(&mask);
sigaddset(&mask, SIGINT);
sigprocmask(SIG_BLOCK, &mask, NULL);
int sfd = signalfd(-1, &mask, 0);

if (!OH_NativeFence_IsValid(sfd)) {
    OH_NativeFence_Close(sfd);
    return -1;
}
```

#### 步骤2：等待与关闭

```cpp
// 超时等待
bool result = OH_NativeFence_Wait(sfd, 5000);  // 最长5秒
if (!result) {
    // 超时或失败，可选择重试或降级
}

// 或永久阻塞等待
// bool result = OH_NativeFence_WaitForever(sfd);

OH_NativeFence_Close(sfd);  // 必须手动关闭防泄漏
```

## 错误码说明

### NativeBuffer错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 0 | 成功 | - |
| -1 | 参数无效 | 检查指针是否为空、枚举值是否有效 |
| -2 | Buffer为空 | 确认Alloc返回值是否为NULL |
| -3 | 内存分配失败 | 检查系统内存，调整width/height/format/usage |
| -4 | 映射操作失败 | 确认usage含CPU_READ/CPU_WRITE，检查内存权限 |

### NativeWindow/NativeImage错误码（OHNativeErrorCode）

| 错误码 | 常量名称 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 0 | NATIVE_ERROR_OK | 成功 | - |
| 30001000 | NATIVE_ERROR_MEM_OPERATION_ERROR | 内存操作错误 | 检查mmap是否正确 |
| 40001000 | NATIVE_ERROR_INVALID_ARGUMENTS | 入参无效 | 检查参数类型和取值范围 |
| 40301000 | NATIVE_ERROR_NO_PERMISSION | 无权限 | 检查权限声明 |
| 40601000 | NATIVE_ERROR_NO_BUFFER | 无空闲Buffer | 等待Buffer释放或增加队列大小 |
| 41207000 | NATIVE_ERROR_BUFFER_STATE_INVALID | Buffer状态非法 | 检查Buffer状态流转 |
| 41209000 | NATIVE_ERROR_BUFFER_QUEUE_FULL | 队列已满 | 等待消费或增加队列大小 |
| 41202000 | NATIVE_ERROR_NO_CONSUMER | 消费端不存在 | 确保消费端已初始化 |
| 50102000 | NATIVE_ERROR_UNSUPPORTED | 设备不支持 | 检查设备支持情况 |
| 50002000 | NATIVE_ERROR_UNKNOWN | 未知错误 | 查看系统日志 |

### NativeFence错误情况

API通过返回值bool表示成功或失败，false原因包括：fenceFd为负整数、超时无信号触发、底层poll失败、timeout=0立即返回无信号、文件描述符复制失败。

详细错误码请参考 [OHNativeErrorCode](references/capi-graphic-error-code-h.md)。

## 编译和修复问题

### 依赖声明

**CMakeLists.txt（全模块综合配置）**：
```cmake
cmake_minimum_required(VERSION 3.10)
project(graphics_buffer_demo)
set(CMAKE_CXX_STANDARD 17)

# 根据使用的模块按需链接
target_link_libraries(your_target
    libnative_buffer.so      # NativeBuffer
    libnative_window.so      # NativeWindow
    libnative_image.so       # NativeImage
    libnative_fence.so       # NativeFence
    libace_ndk.z.so          # XComponent
    libEGL.so               # EGL（NativeImage必需）
    libGLESv3.so            # OpenGL ES（NativeImage必需）
)
```

### 环境要求
- NativeBuffer/NativeImage：HarmonyOS API 9+
- NativeWindow：HarmonyOS API 8+
- NativeFence：HarmonyOS API 20+
- NDK版本：支持Native API的HarmonyOS NDK
- 开发环境：DevEco Studio 3.1+

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: native_buffer/native_buffer.h: No such file or directory
```
解决：确认NDK版本支持Native API，在CMakeLists.txt中添加正确的include目录。

**问题2：链接错误**
```
undefined reference to `OH_NativeBuffer_Alloc'
```
解决：在CMakeLists.txt中添加对应lib：`find_library(NATIVE_BUFFER_LIB native_buffer)` 并 `target_link_libraries(your_target ${NATIVE_BUFFER_LIB})`。

**问题3：枚举值未定义**
```
error: 'NATIVEBUFFER_PIXEL_FMT_RGBA_8888' was not declared in this scope
```
解决：包含正确头文件`#include <native_buffer/buffer_common.h>`，检查API版本（部分枚举从API 12开始）。

**问题4：EGL初始化失败**
```
Failed to get EGL display
```
解决：检查XComponent是否正确配置，确认已获取EGLNativeWindowType。

**问题5：mmap返回MAP_FAILED**
解决：检查bufferHandle->fd是否有效（>=0）、size是否大于0、virAddr和权限参数是否正确。

## 常见问题与解决方法

### Q1：OH_NativeBuffer_Alloc返回NULL
原因：width/height为0、usage或format无效、系统内存/ION内存不足。
解决：检查config参数，确认format和usage是有效枚举值，减小buffer大小。

### Q2：OH_NativeBuffer_Map失败
原因：buffer指针为空、usage未含CPU_READ/CPU_WRITE、已映射未unmap。
解决：在usage中添加NATIVEBUFFER_USAGE_CPU_READ或CPU_WRITE，确保Map和Unmap成对使用。

### Q3：内存泄漏
原因：未调用Unreference/Destroy、Reference与Unreference不成对、Map后未Unmap。
解决：确保每个Alloc对应Unreference，Map/Unmap成对，使用RAII或智能指针管理生命周期。

### Q4：写入Buffer后花屏或裂屏
原因：未正确等待releaseFenceFd就开始写入。
解决：必须用poll等待fenceFd的POLLIN事件，fenceFd不等于-1时才需要等待。

### Q5：运行一段时间后内存耗尽
原因：申请Buffer后未提交或未正确释放。
解决：确保每次RequestBuffer后都调用FlushBuffer或AbortBuffer，mmap后都调用munmap。

### Q6：acquireFenceFd和releaseFenceFd混淆
解决：releaseFenceFd从RequestBuffer获取（生产者等待消费者释放）；acquireFenceFd传给FlushBuffer（消费者等待生产者完成）；CPU渲染场景acquireFenceFd传-1；不能用同一个fenceFd。

### Q7：OH_NativeImage_Create返回NULL
原因：纹理ID无效、textureTarget错误、内存不足。
解决：检查glGenTextures是否成功，确认textureTarget为GL_TEXTURE_2D或GL_TEXTURE_EXTERNAL_OES。

### Q8：获取的NativeWindow使用后崩溃
原因：OH_NativeImage_Destroy已释放NativeWindow，使用了野指针。
解决：Destroy后立即将nativeWindow_置空，不要调用OH_NativeWindow_DestroyNativeWindow。

### Q9：fenceFd忘记关闭
原因：文件描述符是有限资源，不关闭导致泄漏。
解决：每次使用后必须调用OH_NativeFence_Close()，在异常处理路径中也要关闭，使用RAII管理生命周期。

### Q10：多线程访问崩溃
原因：所有模块API均为非线程安全。
解决：使用互斥锁保护访问，避免跨线程共享指针，每个线程独立管理生命周期。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "module": "NativeBuffer/NativeWindow/NativeImage/NativeFence",
  "bufferInfo": {
    "width": 1920,
    "height": 1080,
    "format": "NATIVEBUFFER_PIXEL_FMT_RGBA_8888",
    "usage": "NATIVEBUFFER_USAGE_CPU_READ | NATIVEBUFFER_USAGE_CPU_WRITE | NATIVEBUFFER_USAGE_MEM_DMA",
    "stride": 7680,
    "sequenceNumber": 12345
  },
  "fenceInfo": {
    "fenceFd": "文件描述符值",
    "operation": "wait/waitForever/close",
    "result": "true/false",
    "duration": "等待时长(ms)"
  },
  "apiUsed": [
    "OH_NativeBuffer_Alloc",
    "OH_NativeBuffer_Map",
    "OH_NativeWindow_NativeWindowRequestBuffer",
    "OH_NativeWindow_NativeWindowFlushBuffer",
    "OH_NativeImage_Create",
    "OH_NativeImage_UpdateSurfaceImage",
    "OH_NativeFence_IsValid",
    "OH_NativeFence_Wait",
    "OH_NativeFence_Close"
  ],
  "errors": []
}
```

## 参考文档

### NativeBuffer
- [NativeBuffer开发指导](references/native-buffer-guidelines.md)
- [native_buffer.h API参考](references/capi-native-buffer-h.md)

### NativeWindow
- [NativeWindow开发指导](references/native-window-guidelines.md)
- [external_window.h API参考](references/capi-external-window-h.md)
- [OHNativeErrorCode错误码](references/capi-graphic-error-code-h.md)

### NativeImage
- [NativeImage开发指导](references/native-image-guidelines.md)
- [native_image.h API参考](references/capi-native-image-h.md)

### NativeFence
- [GPU/CPU内存访问同步操作开发指南](references/native-fence-guidelines.md)
- [native_fence.h API参考](references/capi-native-fence-h.md)

## 完整示例代码

- [NativeBuffer完整示例](assets/native_buffer_demo.cpp) - 创建、映射、使用和释放流程
- [NativeWindow完整示例](assets/example_nativewindow.cpp) - 申请、写入、提交流程
- [NativeFence完整示例](assets/example_nativefence.cpp) - fenceFd创建、验证、等待、关闭流程
- [NativeImage完整示例](assets/native_image_example.cpp) - EGL初始化、NativeImage创建、Buffer生产消费、纹理渲染
- [CMakeLists.txt构建配置](assets/CMakeLists.txt) - 综合编译配置示例
