---
name: hmos-camera-kit-hdr-vivid-recording
description: 录制HDR Vivid视频，通过Camera Kit设置P010格式输出流、BT2020_HLG_LIMIT色彩空间和视频防抖，搭配Media Kit的AVRecorder实现HDR录像，适用于高质量视频录制场景
---

# HDR Vivid相机录像(ArkTS)技能

## 功能描述

本技能实现HarmonyOS平台上通过Camera Kit调用相机接口录制HDR Vivid视频。HDR Vivid视频具有层次表现更细腻、光影细节更丰富的画面，提升画面质感，呈现更卓越的视觉效果。

核心流程包括：
1. 获取10bit P010格式的预览和录像输出流配置项
2. 查询并设置视频防抖模式
3. 查询并设置HDR色彩空间（BT2020_HLG_LIMIT）
4. 创建AVRecorder录制器并配置HDR参数
5. 组装会话、启动录像、停止录像及资源释放

关键技术约束：
- 预览流与录像输出流的分辨率宽高比必须一致
- HDR录像输出格式必须为10bit的`CAMERA_FORMAT_YCRCB_P010`
- HDR色彩空间设置为`BT2020_HLG_LIMIT`，SDR为`BT709_LIMIT`
- 建议在`commitConfig`之前调用`setColorSpace`
- 建议在`commitConfig`之后、`start`之前设置视频防抖

## 使用场景

### 触发词
- "HDR录像"
- "HDR Vivid录制"
- "高动态范围录像"
- "HDR相机录像"
- "P010格式录像"
- "BT2020 HLG录像"

### 能做
- 录制HDR Vivid视频（10bit P010格式输出）
- 设置HDR色彩空间（BT2020_HLG_LIMIT）和SDR色彩空间（BT709_LIMIT）
- 查询并设置视频防抖模式
- 通过AVRecorder配置HDR录制参数（isHdr: true, VIDEO_HEVC编码）
- 将录像保存为MP4文件到媒体库

### 绝不做
- 不处理普通拍照流程（仅录像）
- 不处理非P010格式的HDR录像
- 不处理C/C++ Native层相机录像
- 不处理照片模式的HDR拍摄

### 补充
- 需要申请相机权限`ohos.permission.CAMERA`和麦克风权限`ohos.permission.MICROPHONE`
- 需要申请媒体写入权限`ohos.permission.WRITE_MEDIA`
- 支持的最低API版本：12（ColorManagement/Stabilization接口）
- `setColorSpace`和`setVideoStabilizationMode`在`commitConfig`后调用时，必须先设置防抖再设置色彩空间

## 调用规范和规则

### 输入约束
- surfaceId：XComponent组件提供的有效surfaceId字符串
- videoSize：预览和录像分辨率宽高比必须一致（如16:9对应1920x1080或640x360）
- 录像时长：建议单次录制不超过30分钟
- 文件格式：MP4（ContainerFormatType.CFT_MPEG_4）

### 执行约束
- 最大耗时：录像启动到首帧输出不超过10秒
- API调用顺序严格：beginConfig → addInput → addOutput → setColorSpace → commitConfig → setVideoStabilizationMode → start
- 异步API必须await等待完成

### 内容约束
- 禁止使用eval、exec等高危函数
- 禁止硬编码文件路径，必须通过photoAccessHelper创建媒体资源
- 视频编码必须使用VIDEO_HEVC（H.265）以支持HDR
- 录像输出源类型必须为VIDEO_SOURCE_TYPE_SURFACE_YUV

### 降级约束
- 设备不支持P010格式：降级为SDR录像（YUV_420_SP + BT709_LIMIT）
- 设备不支持视频防抖：跳过防抖设置，仅打印日志
- 设备不支持BT2020_HLG_LIMIT色彩空间：降级为SDR模式
- AVRecorder创建失败：终止录像流程并释放已创建资源
- 相机被抢占（7400107/7400109）：等待冲突释放后重试

## 调用流程和步骤

### 步骤1：导入接口

**前置校验**：确认API version >= 12，设备支持Camera Kit。

```typescript
import { camera } from '@kit.CameraKit';
import { colorSpaceManager } from '@kit.ArkGraphics2D';
import { BusinessError } from '@kit.BasicServicesKit';
import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';
```

### 步骤2：获取P010格式的预览和录像配置项

**判定条件**：输出流必须为`CAMERA_FORMAT_YCRCB_P010`格式，分辨率宽高匹配。

```typescript
function getPreviewProfile(previewProfiles: Array<camera.Profile>, size: camera.Size): camera.Profile | undefined {
  return previewProfiles.find((profile: camera.Profile) => {
    return profile.format === camera.CameraFormat.CAMERA_FORMAT_YCRCB_P010 &&
      profile.size.width === size.width && profile.size.height === size.height;
  });
}

function getVideoProfile(videoProfiles: Array<camera.VideoProfile>, size: camera.Size): camera.VideoProfile | undefined {
  return videoProfiles.find((profile: camera.VideoProfile) => {
    return profile.format === camera.CameraFormat.CAMERA_FORMAT_YCRCB_P010 &&
      profile.size.width === size.width && profile.size.height === size.height;
  });
}
```

> 详细API参考：[Interface (ColorManagement)](references/interface-colormanagement.md) 中录像模式的CameraFormat与ColorSpace对应关系

### 步骤3：查询是否支持视频防抖

**判定条件**：HDR录像需要支持视频防抖，通过`isVideoStabilizationModeSupported`查询。

```typescript
function isVideoStabilizationModeSupported(session: camera.VideoSession, mode: camera.VideoStabilizationMode): boolean {
  let isSupported: boolean = false;
  try {
    isSupported = session.isVideoStabilizationModeSupported(mode);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`isVideoStabilizationModeSupported failed. code: ${err.code}`);
  }
  return isSupported;
}
```

> 详细API参考：[Interface (StabilizationQuery)](references/interface-stabilizationquery.md)

### 步骤4：设置视频防抖

**判定条件**：仅当步骤3返回true时执行设置。建议在`commitConfig`之后调用。

```typescript
function setVideoStabilizationMode(session: camera.VideoSession): void {
  let mode: camera.VideoStabilizationMode = camera.VideoStabilizationMode.AUTO;
  let isSupported: boolean = isVideoStabilizationModeSupported(session, mode);
  if (isSupported) {
    try {
      session.setVideoStabilizationMode(mode);
    } catch (error) {
      let err = error as BusinessError;
      console.error(`setVideoStabilizationMode failed. code: ${err.code}`);
    }
    let activeMode = session.getActiveVideoStabilizationMode();
    console.info(`activeVideoStabilizationMode: ${activeMode}`);
  }
}
```

> 详细API参考：[Interface (Stabilization)](references/interface-stabilization.md)

### 步骤5：查询支持的色彩空间

```typescript
function getSupportedColorSpaces(session: camera.VideoSession): Array<colorSpaceManager.ColorSpace> {
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = [];
  try {
    colorSpaces = session.getSupportedColorSpaces();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`getSupportedColorSpaces failed. code: ${err.code}`);
  }
  return colorSpaces;
}
```

> 详细API参考：[Interface (ColorManagementQuery)](references/interface-colormanagementquery.md)

### 步骤6：设置色彩空间

**判定条件**：HDR录像设置`BT2020_HLG_LIMIT`，SDR录像设置`BT709_LIMIT`。建议在`commitConfig`之前调用。

```typescript
function setColorSpaceBeforeCommitConfig(session: camera.VideoSession, isHdr: boolean): void {
  let colorSpace: colorSpaceManager.ColorSpace = isHdr
    ? colorSpaceManager.ColorSpace.BT2020_HLG_LIMIT
    : colorSpaceManager.ColorSpace.BT709_LIMIT;
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = session.getSupportedColorSpaces();
  let isSupportedColorSpaces = colorSpaces.indexOf(colorSpace) >= 0;
  if (isSupportedColorSpaces) {
    try {
      session.setColorSpace(colorSpace);
    } catch (error) {
      let err = error as BusinessError;
      console.error(`setColorSpace failed. code: ${err.code}`);
    }
    let activeColorSpace = session.getActiveColorSpace();
    console.info(`activeColorSpace: ${activeColorSpace}`);
  } else {
    console.info(`colorSpace: ${colorSpace} is not supported`);
  }
}
```

> 详细API参考：[Interface (ColorManagement)](references/interface-colormanagement.md)

### 步骤7：完整HDR录像流程

**执行顺序**：
1. 创建CameraManager → 获取相机列表 → 检查VIDEO模式支持
2. 获取输出流能力 → 筛选P010格式的preview/video profile
3. 配置AVRecorderProfile（isHdr: true）→ 创建AVRecorder → prepare → getInputSurface
4. 创建VideoOutput → 创建VideoSession → beginConfig
5. createCameraInput → open → addInput
6. createPreviewOutput → addOutput(previewOutput) → addOutput(videoOutput)
7. **setColorSpace（HDR）** → commitConfig → **setVideoStabilizationMode**
8. session.start → videoOutput.start → avRecorder.start
9. 录制... → videoOutput.stop → avRecorder.stop → session.stop
10. 释放资源：fileIo.closeSync → cameraInput.close → previewOutput.release → videoOutput.release → session.release

**完整示例代码**：参见 [assets/hdr_recording_example.ets](assets/hdr_recording_example.ets)

### 步骤8：错误处理

```typescript
try {
  await videoSession.start();
} catch (error) {
  let err = error as BusinessError;
  switch (err.code) {
    case 7400102:
      console.error('Operation not allowed - check API call order');
      break;
    case 7400103:
      console.error('Session not config - call commitConfig first');
      break;
    case 7400201:
      console.error('Camera service fatal error - retry');
      break;
    default:
      console.error(`Unknown error: ${err.code} - ${err.message}`);
  }
}
```

### 步骤9：降级处理

```typescript
// 降级到SDR录像
function fallbackToSDRRecording(): void {
  let sdrProfile: media.AVRecorderProfile = {
    audioBitrate: 48000,
    audioChannels: 2,
    audioCodec: media.CodecMimeType.AUDIO_AAC,
    audioSampleRate: 48000,
    fileFormat: media.ContainerFormatType.CFT_MPEG_4,
    videoBitrate: 2000000,
    videoCodec: media.CodecMimeType.VIDEO_HEVC,
    videoFrameWidth: 1920,
    videoFrameHeight: 1080,
    videoFrameRate: 30,
    isHdr: false
  };
  console.warn('Falling back to SDR recording mode');
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400101 | 参数缺失或类型不正确 | 检查传入参数类型和值是否匹配API文档要求 |
| 7400102 | 操作不被允许 | 检查API调用顺序，确保beginConfig在commitConfig之前 |
| 7400103 | 会话未配置 | 先调用beginConfig和commitConfig完成会话配置 |
| 7400104 | 会话未运行 | 先调用session.start()启动会话 |
| 7400105 | 会话配置被锁定 | 等待其他线程释放会话配置锁 |
| 7400107 | 相机冲突 | 关闭冲突的相机设备后重试 |
| 7400108 | 安全策略禁用相机 | 确保应用在前台运行时打开相机 |
| 7400109 | 相机被抢占 | 关闭其他应用占用的相机 |
| 7400110 | 配置冲突 | 检查预览流与录像流宽高比是否一致，format是否匹配 |
| 7400201 | 相机服务异常 | 重建业务流程，重新创建CameraManager实例 |

> 完整错误码参考：[Camera错误码](references/camera-errorcodes.md)

## 编译和修复问题

### 依赖声明

**module.json5权限配置**：参见 [assets/module.json5](assets/module.json5)

必需权限：
- `ohos.permission.CAMERA` - 相机访问
- `ohos.permission.MICROPHONE` - 麦克风访问
- `ohos.permission.WRITE_MEDIA` - 媒体文件写入

必需Kit导入：
- `@kit.CameraKit` - camera模块
- `@kit.ArkGraphics2D` - colorSpaceManager模块
- `@kit.BasicServicesKit` - BusinessError类型
- `@kit.MediaKit` - media模块
- `@kit.AbilityKit` - common上下文
- `@kit.MediaLibraryKit` - photoAccessHelper
- `@kit.CoreFileKit` - fileIo文件操作

### 环境要求
- HarmonyOS API version >= 12（ColorManagement和Stabilization接口）
- 设备需支持CAMERA_FORMAT_YCRCB_P010格式输出
- 设备需支持BT2020_HLG_LIMIT色彩空间

### 常见编译问题

**问题1：import找不到模块**
```
Error: Cannot find module '@kit.CameraKit'
```
**解决方法**：确保DevEco Studio版本支持API 12+，检查oh-package.json5中依赖配置。

**问题2：类型不匹配错误**
```
Error: Type 'CameraFormat' is not assignable to type 'number'
```
**解决方法**：确保profile.format使用`camera.CameraFormat.CAMERA_FORMAT_YCRCB_P010`枚举值。

**问题3：setColorSpace接口未定义**
```
Error: Property 'setColorSpace' does not exist on type 'VideoSession'
```
**解决方法**：确认API version >= 12，ColorManagement接口从API 12开始支持。

## 常见问题与解决方法

### Q1：HDR录像画面预览异常（花屏/偏色）
**原因**：预览流与录像流宽高比不一致，或CameraFormat与ColorSpace不匹配。
**解决方法**：
- 确保预previewProfile和videoProfile的size宽高比一致
- 确认录像模式：HDR_VIVID需使用CAMERA_FORMAT_YCRCB_P010 + BT2020_HLG_LIMIT
- 参考对应关系表：[Interface (ColorManagement)](references/interface-colormanagement.md)

### Q2：setColorSpace返回7400102错误
**原因**：色彩空间与输出流format不匹配。
**解决方法**：
- HDR录像：format=CAMERA_FORMAT_YCRCB_P010，colorSpace=BT2020_HLG_LIMIT
- SDR录像：format=CAMERA_FORMAT_YUV_420_SP，colorSpace=BT709_LIMIT

### Q3：commitConfig后设置防抖和色彩空间导致异常
**原因**：commitConfig后必须先设置防抖再设置色彩空间，否则相机输出流配置异常。
**解决方法**：
- 先调用`setVideoStabilizationMode`
- 再调用`setColorSpace`
- 建议在commitConfig前设置色彩空间，commitConfig后设置防抖

### Q4：AVRecorder prepare失败
**原因**：AVRecorderProfile参数配置不当，如videoCodec不支持HDR。
**解决方法**：
- 确认videoCodec为`media.CodecMimeType.VIDEO_HEVC`（H.265支持HDR）
- 确认isHdr设为true
- 确认videoSourceType为`VIDEO_SOURCE_TYPE_SURFACE_YUV`

### Q5：录像文件无法保存
**原因**：权限不足或文件fd传递错误。
**解决方法**：
- 确认已申请`ohos.permission.WRITE_MEDIA`权限
- 确认通过photoAccessHelper.createAsset创建媒体资源
- 确认url格式为`fd://${file.fd.toString()}`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | fallback_sdr | failed",
  "recordingMode": "HDR_VIVID | SDR",
  "videoFormat": "CAMERA_FORMAT_YCRCB_P010",
  "colorSpace": "BT2020_HLG_LIMIT",
  "resolution": "1920x1080",
  "duration": "recording_seconds",
  "filePath": "media_library_video_uri",
  "apiUsed": [
    "camera.getCameraManager",
    "cameraManager.getSupportedCameras",
    "cameraManager.getSupportedSceneModes",
    "cameraManager.getSupportedOutputCapability",
    "cameraManager.createCameraInput",
    "cameraManager.createPreviewOutput",
    "cameraManager.createVideoOutput",
    "cameraManager.createSession",
    "session.getSupportedColorSpaces",
    "session.setColorSpace",
    "session.getActiveColorSpace",
    "session.isVideoStabilizationModeSupported",
    "session.setVideoStabilizationMode",
    "session.getActiveVideoStabilizationMode",
    "session.beginConfig",
    "session.addInput",
    "session.addOutput",
    "session.commitConfig",
    "session.start",
    "session.stop",
    "session.release",
    "media.createAVRecorder",
    "avRecorder.prepare",
    "avRecorder.getInputSurface",
    "avRecorder.start",
    "avRecorder.stop",
    "photoAccessHelper.createAsset",
    "fileIo.openSync",
    "fileIo.closeSync"
  ]
}
```

## 参考文档

### API开发指南
- [HDR Vivid相机录像开发指南](references/camera-hdr-recording-guide.md)
- [使用HDR Vivid特性开发媒体应用](references/multimedia-hdr-vivid-guide.md)
- [相机开发指导](references/camera-device-management-guide.md)
- [设备输入指导](references/camera-device-input-guide.md)
- [会话管理指导](references/camera-session-management-guide.md)
- [录像指导](references/camera-recording-guide.md)

### API参考说明
- [Interface (CameraManager)](references/interface-cameramanager.md) - 相机管理器，创建输入/输出流和会话
- [Interface (VideoSession)](references/interface-videosession.md) - 录像会话类，继承Session/Stabilization/ColorManagement等
- [Interface (Session)](references/interface-session.md) - 会话基类，beginConfig/commitConfig/start/stop/release
- [Interface (ColorManagement)](references/interface-colormanagement.md) - 色彩空间设置，setColorSpace/getActiveColorSpace
- [Interface (ColorManagementQuery)](references/interface-colormanagementquery.md) - 色彩空间查询，getSupportedColorSpaces
- [Interface (Stabilization)](references/interface-stabilization.md) - 视频防抖设置，setVideoStabilizationMode/getActiveVideoStabilizationMode
- [Interface (StabilizationQuery)](references/interface-stabilizationquery.md) - 防抖模式查询，isVideoStabilizationModeSupported
- [Interface (CameraInput)](references/interface-camerainput.md) - 相机输入流，open/close
- [Interface (VideoOutput)](references/interface-videooutput.md) - 录像输出流，start/stop/release
- [Interface (PreviewOutput)](references/interface-previewoutput.md) - 预览输出流，release
- [Camera错误码](references/camera-errorcodes.md) - 完整错误码定义和解决方法

## 完整示例代码

- [ArkTS HDR录像完整示例](assets/hdr_recording_example.ets) - 包含完整HDR录像流程的可编译运行代码
- [模块配置示例](assets/module.json5) - module.json5权限和依赖配置
