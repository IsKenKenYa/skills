---
name: hmos-media-kit-video-transcoding
description: 使用AVTranscoder实现视频转码，支持ArkTS同步、ArkTS异步Worker线程、C/C++ NDK三种开发方式，支持编码格式转换(AVC/HEVC)、音频编码转换(AAC)、封装格式转换(MP4)、码率调整、分辨率调整，目标分辨率不能大于源视频且必须为偶数，ArkTS最多2个并发实例，适用于视频压缩、格式转换、HDR转SDR、设备兼容性优化等场景
---

# 使用AVTranscoder实现视频转码技能

## 功能描述

本技能使用HarmonyOS Media Kit的AVTranscoder实现视频转码功能，提供三种开发方式的完整实现：
将源视频文件按指定参数转换为另一种格式的视频文件，支持修改视频编码格式、音频编码格式、
封装格式、码率、分辨率等参数。

**核心能力**：
- 支持视频编码格式转换：AVC(H.264)、HEVC(H.265)
- 支持音频编码格式转换：AAC
- 支持封装格式转换：MP4
- 支持码率调整与分辨率调整（240p-4K）
- 支持转码进度监听、状态回调、错误回调
- 支持暂停、恢复、取消转码操作
- 支持HDR VIVID/HLG/HDR10转SDR（C/C++）
- 支持B帧编码设置（C/C++）

**三种开发方式**：
- **ArkTS同步转码**：API 12+，在主线程或业务线程直接调用，流程简洁
- **ArkTS异步Worker线程转码**：API 12+，使用Worker线程避免阻塞UI，适合耗时转码
- **C/C++ NDK转码**：API 20+，使用NDK接口，性能更优，支持更多特性

**适用设备**：手机、平板、2in1设备，需通过`canIUse("SystemCapability.Multimedia.Media.AVTranscoder")`查询

## 使用场景

### 触发词
- "视频转码"
- "使用AVTranscoder"
- "视频格式转换"
- "视频压缩"
- "视频编码转换"
- "HEVC转AVC"
- "AVC转HEVC"
- "降低视频分辨率"
- "HDR转SDR"
- "修改视频码率"
- "异步视频转码"
- "Worker线程转码"
- "不阻塞UI转码"

### 能做
- 将视频文件转换为不同编码格式(AVC/HEVC)
- 降低视频分辨率(如4K转1080P)
- 调整视频和音频码率实现压缩
- 将HDR视频转换为SDR视频(C/C++)
- 修改视频封装格式(仅支持MP4)
- 实现转码进度监控和状态回调
- 支持暂停、恢复、取消转码操作
- 使用Worker线程在后台执行转码，避免阻塞UI主线程
- 通过码率压缩显著减小视频文件大小，节省存储空间

### 绝不做
- 不支持字幕轨道转码（字幕轨将被丢弃）
- 不支持多条视频/音频轨道转码（仅选择第一条）
- 不支持将分辨率上调（目标分辨率不能大于源分辨率）
- 不支持奇数分辨率设置
- 不支持除MP4外的其他封装格式
- 不支持除AVC/HEVC外的视频编码格式
- 不支持除AAC外的音频编码格式
- 不支持MJPEG、VP8/VP9等不支持的编码格式
- 不在转码过程中修改源文件fd
- 不能在Worker线程中直接操作UI组件
- 不能将同一个文件句柄传递给多个AVTranscoder实例
- 不能在转码未完成时提前关闭文件描述符

### 补充
- 转码完成后必须调用release()释放资源，才能对输出文件进行转发、上传等操作
- 使用前必须通过canIUse检查设备是否支持AVTranscoder能力
- 转码输出文件必须使用应用沙箱路径（ArkTS）或文件描述符FD（C/C++）
- C/C++方式不支持文件路径访问，必须使用FD
- 码率和分辨率的设置需参考计算公式，确保转码质量
- B帧编码需满足约束条件，否则将忽略B帧设置（C/C++）

## 调用规范和规则

### 输入约束
- **源视频文件**：系统解码器和解封装支持的格式，分辨率不高于4K(3840x2160)
- **目标视频参数**：
  - 视频编码：仅"video/avc"(H.264)或"video/hevc"(H.265)
  - 音频编码：仅"audio/mp4a-latm"(AAC)
  - 封装格式：仅MP4(CFT_MPEG_4 / AV_OUTPUT_FORMAT_MPEG_4)
  - 视频码率：默认按分辨率自动设置，可手动指定
    - [240P,480P]: 默认1Mbps；(480P,720P]: 默认2Mbps
    - (720P,1080P]: 默认4Mbps；1080P及以上: 默认8Mbps
  - 音频码率：范围[1-500000]bps，默认48Kbps
  - 视频分辨率：宽度[240-3840]px，高度[240-2160]px，必须为偶数，不能大于源视频
- **文件描述符**：必须使用有效FD，源视频需提供FD、偏移量、长度

### 执行约束
- **状态约束**：
  - Prepare必须在Start之前调用
  - Start必须在Prepare成功后调用
  - Pause只能在STARTED状态调用
  - Resume只能在PAUSED状态调用
  - Cancel只能在STARTED或PAUSED状态调用
  - 所有回调必须在Prepare之前设置
- **API调用顺序**：create -> setFdSrc/fdDst -> prepare -> start -> pause/resume -> release
- **并发限制**：ArkTS最多2个转码实例；C/C++不支持同时运行多个转码实例
- **Worker线程数量**：建议同时运行的Worker线程不超过3个

### 内容约束
- 禁止在转码过程中对源/目标文件fd进行其他读写操作
- 禁止将同一fd传递给多个AVTranscoder实例
- 禁止在未调用release的情况下重复创建实例
- 禁止目标分辨率大于源视频分辨率
- 禁止在Worker线程中调用UI相关API
- 禁止在回调函数中执行耗时操作
- 禁止收到错误后继续转码（必须Release）

### ArkTS 语法约束
- **throw 类型限制（arkts-limited-throw）**：catch 块中的 error 是 unknown 类型，禁止 `throw error` 或 `throw error as BusinessError`，必须 `throw new Error(e.message)` 抛出编译时确定的 Error 实例
- **catch 变量类型**：catch 块中访问 error 属性前必须先 `const e: BusinessError = error as BusinessError`
- **getContext 废弃**：禁止使用 `getContext(this)`，在组件内改用 `this.getUIContext().getHostContext() as common.Context`
- **DocumentSelectOptions 属性限制**：仅支持 `maxSelectNumber` 和 `maxSelectFileSize`，禁止设置 `fileFilters`
- **picker.DocumentViewPicker 构造**：推荐传入 context 参数 `new picker.DocumentViewPicker(context)`
- **fileIo.statSync 参数**：接收 fd（number）而非路径，返回含 size 的 stat 对象，用于构造 fdSrc 的 length

### 降级约束
- 设备不支持AVTranscoder：提示用户设备不支持，建议使用其他设备
- 文件打开失败：提示文件路径错误或权限不足
- prepare失败：检查参数配置是否合法（分辨率、码率、编码格式）
- 转码过程IO错误：检查存储空间或文件读写权限
- 内存不足：释放内存或降低转码参数（分辨率/码率）
- 服务异常死亡：自动释放资源，提示用户重启应用或设备
- 格式不支持：提示用户更换视频格式
- Worker线程创建失败：降级为主线程执行，提示可能影响UI响应
- B帧不支持：自动降级为不使能B帧，继续转码

## 调用流程和步骤

### 方式一：ArkTS同步转码流程

#### 步骤1：检查设备能力与创建实例

**前置校验**：通过canIUse检查设备能力，确认源视频文件存在且可访问。

```typescript
import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';

if (!canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
  console.error('当前设备不支持AVTranscoder转码能力');
  return;
}
private avTranscoder: media.AVTranscoder | undefined = undefined;
this.avTranscoder = await media.createAVTranscoder();
```

#### 步骤2：设置监听事件

```typescript
this.avTranscoder.on('complete', async () => {
  console.info('AVTranscoder转码完成');
  await this.releaseTranscoderingProcess();
});
this.avTranscoder.on('error', (err: BusinessError) => {
  console.error(`AVTranscoder错误，错误码: ${err.code}, 错误信息: ${err.message}`);
});
this.avTranscoder.on('progressUpdate', (progress: number) => {
  console.info(`AVTranscoder转码进度: ${progress}%`);
  this.currentProgress = progress;
});
```

#### 步骤3：设置源/目标文件fd并配置参数开始转码

```typescript
import { fileIo } from '@kit.CoreFileKit';

// 源文件：rawfile资源
let fileDescriptor = await this.context.resourceManager.getRawFd('H264_AAC.mp4');
this.avTranscoder.fdSrc = fileDescriptor;
// 目标文件：应用沙箱路径
let outputFilePath = this.context.filesDir + '/output.mp4';
let file = fileIo.openSync(outputFilePath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
this.avTranscoder.fdDst = file.fd;

let avConfig: media.AVTranscoderConfig = {
  audioBitrate: 100000,
  audioCodec: media.CodecMimeType.AUDIO_AAC,
  fileFormat: media.ContainerFormatType.CFT_MPEG_4,
  videoBitrate: 2000000,
  videoCodec: media.CodecMimeType.VIDEO_AVC,
  videoFrameWidth: 640,
  videoFrameHeight: 480,
};
await this.avTranscoder.prepare(avConfig);
await this.avTranscoder.start();
```

> **备选方案：使用 DocumentViewPicker 让用户选择源视频**
> 真实业务场景中，源视频通常来自用户选择而非 rawfile。可使用文件选择器获取 uri，再通过 fileIo 打开为 fd：
> ```typescript
> import { picker, fileIo } from '@kit.CoreFileKit';
> const options = new picker.DocumentSelectOptions();
> options.maxSelectNumber = 1;
> const uris: string[] = await new picker.DocumentViewPicker(this.context).select(options);
> const srcFile = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
> const stat = fileIo.statSync(srcFile.fd);
> this.avTranscoder.fdSrc = { fd: srcFile.fd, offset: 0, length: stat.size };
> ```
> 注意：`DocumentSelectOptions` 仅支持 `maxSelectNumber`、`maxSelectFileSize`，不支持 `fileFilters`；picker 方式无需声明权限。

#### 步骤4：暂停/恢复/释放资源

```typescript
// 暂停（仅start后可调用）
await this.avTranscoder.pause();
// 恢复（仅pause后可调用）
await this.avTranscoder.resume();
// 释放（complete事件后调用，释放后关闭fd）
async releaseTranscoderingProcess() {
  if (this.avTranscoder != undefined) {
    await this.avTranscoder.release();
    let lastFdDst = this.avTranscoder.fdDst;
    this.avTranscoder = undefined;
    if (lastFdDst != undefined) { fileIo.closeSync(lastFdDst); }
  }
}
```

### 方式二：ArkTS异步Worker线程转码流程

适用于耗时转码任务，避免阻塞UI主线程。核心思路：主线程创建Worker并注册回调，
通过Sendable对象传递Context到Worker线程，Worker线程执行转码逻辑并通过
workerPort.postMessage向主线程报告进度和完成状态。

#### 步骤1：创建Worker线程并注册回调

```typescript
import { worker, ErrorEvent, MessageEvents } from '@kit.ArkTS';
import { sendableContextManager } from '@kit.AbilityKit';

private workerInstance?: worker.ThreadWorker;
this.workerInstance = new worker.ThreadWorker('entry/ets/workers/task.ets');
this.workerInstance.onmessage = (e: MessageEvents) => {
  let data: string | number = e.data;
  if (typeof data === 'string' && data === 'complete') {
    this.workerInstance?.terminate();
  } else if (typeof data === 'number') {
    this.currentProgress = data;
  }
};
this.workerInstance.onerror = (err: ErrorEvent) => {
  console.info("workerInstance onerror message is: " + err.message);
};
```

#### 步骤2：创建Sendable参数对象并发送

```typescript
import { SendableObject } from '../util/SendableObject';
this.context = this.getUIContext().getHostContext();
if (this.context != undefined) {
  const sendableContext = sendableContextManager.convertFromContext(this.context);
  const sendableObject = new SendableObject(sendableContext, 'some information');
  this.workerInstance.postMessageWithSharedSendable(sendableObject);
}
```

#### 步骤3：Worker线程接收参数并执行转码

```typescript
import { worker, workerPort } from '@kit.ArkTS';
import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { common, sendableContextManager } from '@kit.AbilityKit';

workerPort.onmessage = (e: MessageEvents) => {
  const sendableObject: SendableObject = e.data;
  const sendableContext = sendableObject.getSendableContext() as sendableContextManager.SendableContext;
  const context = sendableContextManager.convertToContext(sendableContext) as common.Context;
  doSome(context);
  workerPort.postMessage('start end');
};

async function doSome(context: common.Context) {
  let transcoder = await media.createAVTranscoder();
  transcoder.on('complete', async () => {
    await transcoder?.release();
    if (transcoder.fdDst != undefined) { fileIo.closeSync(transcoder.fdDst); }
    workerPort.postMessage('complete');
  });
  transcoder.on('error', async (err: BusinessError) => {
    await transcoder?.release();
    workerPort.postMessage(`error: ${err.message}`);
  });
  transcoder.on('progressUpdate', (progress: number) => {
    workerPort.postMessage(progress);
  });
  let fileDescriptor = await context.resourceManager.getRawFd('H264_AAC.mp4');
  transcoder.fdSrc = fileDescriptor;
  let fdPath = context.filesDir + "/VID_" + Date.parse(new Date().toString()) + ".mp4";
  let file = fileIo.openSync(fdPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
  transcoder.fdDst = file.fd;
  let config: media.AVTranscoderConfig = {
    fileFormat: media.ContainerFormatType.CFT_MPEG_4,
    audioCodec: media.CodecMimeType.AUDIO_AAC,
    videoCodec: media.CodecMimeType.VIDEO_AVC,
    videoBitrate: 200000,
  };
  await transcoder?.prepare(config);
  await transcoder?.start();
}
```

#### 步骤4：配置build-profile.json5

Worker线程文件路径必须在build-profile.json5中配置：
```json5
{
  "modules": {
    "entry": {
      "srcPath": "./entry",
      "worker": {
        "sourceUrl": "entry/ets/workers/task.ets",
        "type": "path"
      }
    }
  }
}
```

### 方式三：C/C++ NDK转码流程

#### 步骤1：依赖配置与头文件引入

```cmake
# CMakeLists.txt
target_link_libraries(entry PUBLIC
    libavtranscoder.so
    libace_napi.z.so
    libhilog_ndk.z.so
)
```
```cpp
#include <multimedia/player_framework/avtranscoder.h>
#include <multimedia/player_framework/avtranscoder_base.h>
```

#### 步骤2：创建实例并设置回调

```cpp
OH_AVTranscoder *transcoder = OH_AVTranscoder_Create();
OH_AVTranscoder_Config *config = OH_AVTranscoderConfig_Create();

// 设置状态回调（必须在Prepare之前）
OH_AVTranscoder_SetStateCallback(transcoder,
    [](OH_AVTranscoder *t, OH_AVTranscoder_State state, void *userData) {
        // 处理状态变化：PREPARED/STARTED/PAUSED/CANCELLED/COMPLETED
    }, userData);
OH_AVTranscoder_SetErrorCallback(transcoder,
    [](OH_AVTranscoder *t, int32_t errorCode, const char *errorMsg, void *userData) {
        // 收到错误后必须调用Release退出
    }, userData);
OH_AVTranscoder_SetProgressUpdateCallback(transcoder,
    [](OH_AVTranscoder *t, int32_t progress, void *userData) {
        // 处理进度更新
    }, userData);
```

#### 步骤3：配置转码参数

```cpp
// 设置源/目标FD
OH_AVTranscoderConfig_SetSrcFD(config, srcFd, srcOffset, srcLength);
OH_AVTranscoderConfig_SetDstFD(config, dstFd);
// 设置编码和封装格式
OH_AVTranscoderConfig_SetDstVideoType(config, "video/avc");   // H.264
OH_AVTranscoderConfig_SetDstAudioType(config, "audio/mp4a-latm"); // AAC
OH_AVTranscoderConfig_SetDstFileType(config, AV_OUTPUT_FORMAT_MPEG_4);
// 设置码率和分辨率（必须为偶数）
OH_AVTranscoderConfig_SetDstVideoBitrate(config, 3000000);
OH_AVTranscoderConfig_SetDstAudioBitrate(config, 200000);
OH_AVTranscoderConfig_SetDstVideoResolution(config, 1280, 720);
// 可选：设置B帧编码
OH_AVTranscoderConfig_EnableBFrame(config, true);
```

#### 步骤4：准备、开始、控制与释放

```cpp
OH_AVTranscoder_Prepare(transcoder, config);  // 状态变为PREPARED
OH_AVTranscoder_Start(transcoder);             // 状态变为STARTED
// 可选控制（需检查当前状态）
OH_AVTranscoder_Pause(transcoder);             // 仅STARTED状态，变为PAUSED
OH_AVTranscoder_Resume(transcoder);           // 仅PAUSED状态，变为STARTED
OH_AVTranscoder_Cancel(transcoder);            // 仅STARTED或PAUSED状态
// 释放资源（complete事件后或错误后调用）
OH_AVTranscoderConfig_Release(config);
OH_AVTranscoder_Release(transcoder);
close(srcFd); close(dstFd);
```

## 错误码说明

### ArkTS错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数检查失败，目标分辨率大于源视频或参数超出范围 | 检查AVTranscoderConfig参数，确保目标分辨率不超过源视频分辨率 |
| 801 | 能力不支持 | 使用canIUse检查设备是否支持AVTranscoder能力 |
| 5400101 | 内存不足 | 关闭其他应用释放内存，降低码率或分辨率 |
| 5400102 | 操作不允许，在错误的转码状态下调用API | 确保按正确顺序调用API（prepare→start→pause→resume→release） |
| 5400103 | I/O错误，文件读写失败 | 检查文件路径、权限和文件描述符是否正确 |
| 5400104 | 超时错误 | 检查文件访问速度，降低视频文件大小 |
| 5400105 | 服务异常，Media服务死亡 | 重启应用或设备，重新创建AVTranscoder实例 |
| 5400106 | 不支持的格式 | 检查编码格式是否在支持列表中，更换为支持的格式 |

### C/C++ NDK错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| AV_ERR_OK (0) | 操作成功 | 无需处理 |
| AV_ERR_NO_MEMORY (1) | 无内存可用 | 释放内存或降低转码参数 |
| AV_ERR_OPERATE_NOT_PERMIT (2) | 操作不允许 | 检查当前状态是否允许该操作 |
| AV_ERR_INVALID_VAL (3) | 参数检查失败 | 检查参数是否为空指针、是否在有效范围内 |
| AV_ERR_IO (4) | IO错误 | 检查文件描述符是否有效、是否有读写权限 |
| AV_ERR_INVALID_STATE (8) | 当前状态不支持此操作 | 检查状态流转顺序是否正确 |
| AV_ERR_UNSUPPORT (9) | 不支持的接口或格式 | 检查编码/封装格式是否在支持范围内 |
| AV_ERR_SERVICE_DIED | 媒体服务已停止 | 重启应用或设备，检查媒体服务状态 |

## 编译和修复问题

### 依赖声明

ArkTS:
```json
{
  "dependencies": {
    "@kit.MediaKit": "API 12+",
    "@kit.CoreFileKit": "API 12+",
    "@kit.BasicServicesKit": "API 12+",
    "@kit.ArkTS": "API 12+",
    "@kit.AbilityKit": "API 12+"
  }
}
```

C/C++:
```cmake
target_link_libraries(entry PUBLIC
    libavtranscoder.so
    libace_napi.z.so
    libhilog_ndk.z.so
    libc.so
)
```

### 环境要求
- ArkTS：HarmonyOS API 12+，DevEco Studio 3.1+
- C/C++：HarmonyOS API 20+，CMake 3.4.1+
- 系统能力：SystemCapability.Multimedia.Media.AVTranscoder

### 编译验证基线
本技能示例已通过以下环境的实际编译验证（ArkTS 同步方式）：
- DevEco Studio：6.1.1
- HarmonyOS SDK：6.1.1(24)（API Level 24）
- 编译结果：`BUILD SUCCESSFUL`，零 error、零 warning

### 常见编译问题

**问题1：找不到@kit.MediaKit模块或AVTranscoder类型**
- 确保项目API版本不低于12（ArkTS）或20（C/C++）
- 在oh-package.json5中添加依赖声明

**问题2：Worker线程文件找不到（ArkTS异步）**
- 确保Worker线程文件位于entry/src/main/ets/workers/目录
- 在build-profile.json5中正确配置worker字段
- 使用正确的相对路径格式：entry/ets/workers/task.ets

**问题3：Sendable对象无法序列化（ArkTS异步）**
- 确保SendableObject类使用@Sendable装饰器标注
- 使用postMessageWithSharedSendable方法发送Sendable对象

**问题4：C/C++链接库失败**
- 确保CMakeLists.txt中已添加libavtranscoder.so
- 检查SDK版本是否>=API 20

**问题5：canIUse未定义**
- 从@kit.BasicServicesKit导入，或使用系统提供的全局canIUse函数

**问题6：arkts-limited-throw（throw 语句类型限制）**
- 报错信息：`"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)`
- 原因：ArkTS 中 `catch (error)` 的 `error` 是 `unknown` 类型，直接 `throw error` 或 `throw error as BusinessError` 都不被允许，throw 必须接受编译时已知的 Error 类型。
- 解决方法：在 catch 块中先将 error 转为 BusinessError，再用 `throw new Error(e.message)` 抛出一个全新的 Error 对象：
  ```typescript
  } catch (error) {
    const e: BusinessError = error as BusinessError;
    console.error('转码失败: ' + e.message);
    throw new Error(e.message);
  }
  ```

**问题7：DocumentSelectOptions 不存在 fileFilters 属性**
- 报错信息：`Property 'fileFilters' does not exist on type 'DocumentSelectOptions'`
- 原因：`picker.DocumentSelectOptions` 仅支持 `maxSelectNumber` 和 `maxSelectFileSize` 两个属性，不支持按 MIME 类型过滤文件。
- 解决方法：移除 `documentSelectOptions.fileFilters = ['video/*']` 这一行，让用户在系统文件选择器中自行选择视频文件；如需获取文件大小可设置 `maxSelectFileSize`。

**问题8：getContext 已废弃警告**
- 报错信息：`'getContext' has been deprecated.`
- 原因：ArkTS 新版本废弃了全局 `getContext(this)` 函数。
- 解决方法：在 @Entry/@Component 组件中改用 `this.getUIContext().getHostContext()` 获取 Context：
  ```typescript
  const context = this.getUIContext().getHostContext() as common.Context;
  ```

**问题11：签名配置缺失警告（不影响编译）**
- 警告信息：`Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.`
- 原因：build-profile.json5 未配置 signingConfigs。
- 解决方法：仅编译验证时可忽略；如需安装运行，配置签名。

## 常见问题与解决方法

### Q1：转码进度一直是0%
**原因**：未正确监听progressUpdate事件，或转码未真正开始。
**解决方法**：检查是否正确设置了监听事件，检查start()是否成功调用，检查fdSrc/fdDst是否正确设置。

### Q2：转码完成后文件无法播放
**原因**：未调用release()释放资源，导致文件未完整写入。
**解决方法**：在complete事件回调中调用release()，等待release()完成后再使用输出文件，确保关闭目标文件fd。

### Q3：转码过程中出现IO错误（5400103/AV_ERR_IO）
**原因**：文件路径错误、权限不足或存储空间不足。
**解决方法**：检查源/目标文件路径是否在应用沙箱目录下，检查应用文件读写权限，检查存储空间是否充足。

### Q4：目标分辨率大于源视频导致401错误
**原因**：AVTranscoder不支持分辨率放大。
**解决方法**：先获取源视频分辨率信息，设置目标分辨率不超过源视频，或使用默认分辨率（不设置videoFrameWidth/Height）。

### Q5：无法创建第二个转码实例（ArkTS）
**原因**：ArkTS最多支持2个并发转码实例。
**解决方法**：等待其他转码任务完成并释放资源后重试，或调用cancel取消正在进行的转码任务。

### Q6：Worker线程中如何获取Context（ArkTS异步）
**原因**：Worker线程无法直接访问主线程的Context对象。
**解决方法**：使用SendableContext将Context传递给Worker线程，主线程调用sendableContextManager.convertFromContext，Worker线程接收调用convertToContext。

### Q7：如何计算合适的码率
**原因**：码率和分辨率需根据源视频和目标视频参数计算。
**解决方法**：使用码率计算公式 R_tar = R_ref × (w_tar × h_tar × fps_tar) / (w_ref × h_ref × fps_ref)，确保目标码率比源视频有所降低。参考：720P/30fps动态内容推荐3.5-5Mbps，静态内容推荐1-2Mbps。

### Q8：C/C++收到错误回调后如何处理
**原因**：转码过程发生错误。
**解决方法**：立即调用OH_AVTranscoder_Release释放资源，根据错误码判断具体原因，不要继续调用其他转码API。

### Q9：B帧设置不生效（C/C++）
**原因**：当前不符合B帧编码的约束条件，自动降级为不使能B帧。
**解决方法**：查看B帧视频编码约束文档，确保满足B帧编码条件，即使不满足条件转码仍会继续。

### Q10：如何让用户从相册/文件管理器选择源视频（替代 rawfile）
**原因**：rawfile 中放置示例视频不便于真实业务使用，且打包体积大。
**解决方法**：使用 `picker.DocumentViewPicker` 让用户选择视频文件，再通过 `fileIo.openSync` 打开 uri 获取 fd：
```typescript
import { picker, fileIo } from '@kit.CoreFileKit';
const options = new picker.DocumentSelectOptions();
options.maxSelectNumber = 1;
const uris: string[] = await new picker.DocumentViewPicker(context).select(options);
const srcFile = fileIo.openSync(uris[0], fileIo.OpenMode.READ_ONLY);
const stat = fileIo.statSync(srcFile.fd);
avTranscoder.fdSrc = { fd: srcFile.fd, offset: 0, length: stat.size };
```
注意：`DocumentSelectOptions` 不存在 `fileFilters` 属性，不能按 MIME 过滤；picker 选取方式无需额外声明权限。

### Q11：catch 块中直接 `throw error` 编译失败
**原因**：ArkTS 限制 throw 语句必须接受编译时已知的 Error 类型，catch 块的 error 是 unknown 类型。
**解决方法**：用 `throw new Error((error as BusinessError).message)` 替代 `throw error`，确保抛出的是 Error 实例。

### Q12：`getContext(this)` 被标记为已废弃
**原因**：新版本 ArkTS 废弃了全局 getContext 函数。
**解决方法**：在组件内使用 `this.getUIContext().getHostContext() as common.Context` 获取 Context。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "transcodingCompleted": true,
  "sourceFile": "H264_AAC.mp4",
  "outputFile": "output.mp4",
  "videoCodec": "VIDEO_AVC (H.264)",
  "audioCodec": "AUDIO_AAC",
  "containerFormat": "MPEG_4",
  "videoBitrate": "2000000 bps",
  "audioBitrate": "100000 bps",
  "resolution": "640x480",
  "finalProgress": 100,
  "resourcesReleased": true,
  "apiUsed": [
    "media.createAVTranscoder()",
    "avTranscoder.on('complete'/'error'/'progressUpdate')",
    "avTranscoder.fdSrc / avTranscoder.fdDst",
    "avTranscoder.prepare(config)",
    "avTranscoder.start() / pause() / resume()",
    "avTranscoder.release()",
    "fileIo.openSync() / fileIo.closeSync()",
    "worker.ThreadWorker() (异步方式)",
    "OH_AVTranscoder_Create() (C/C++方式)",
    "OH_AVTranscoder_Prepare() / OH_AVTranscoder_Start()",
    "OH_AVTranscoder_Release() (C/C++方式)"
  ]
}
```

## 参考文档

- [API开发指南：创建异步线程执行AVTranscoder视频转码(ArkTS)](references/avtranscoder-practice.md)
- [API开发指南：使用AVTranscoder实现视频转码(ArkTS)](references/using-avtranscoder-for-transcodering.md)
- [API参考：AVTranscoder接口(ArkTS)](references/arkts-apis-media-avtranscoder.md)
- [API开发指南：使用AVTranscoder实现视频转码(C/C++)](references/using-ndk-avtranscoder-for-transcodering.md)
- [API参考：AVTranscoder模块(C/C++)](references/capi-avtranscoder.md)
- [开发指南：Media Kit简介](references/media-kit-intro.md)

## 完整示例代码

- [ArkTS同步转码示例](assets/AVTranscoderDemo.ets)：包含创建、监听、配置、暂停/恢复、释放的完整流程
- [ArkTS异步Worker线程转码任务](assets/worker_transcoder_task.ets)：Worker线程中执行转码的完整实现
- [ArkTS Sendable对象定义](assets/SendableObject.ets)：Worker线程参数传递的Sendable对象
- [ArkTS Worker线程配置](assets/build-profile.json5)：build-profile.json5中Worker字段配置
- [C/C++转码完整示例](assets/avtranscoder_demo.cpp)：包含创建、回调、配置、控制、释放的完整C++示例
- [C/C++ CMake配置](assets/CMakeLists.txt)：项目编译配置文件
