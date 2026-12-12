---
name: hmos-camera-kit-camera-concurrent-open
description: 实现前置和后置相机同时预览录像的多摄同开功能，支持有限能力并发模式，仅支持闪光灯、曝光、变焦等七项基础功能，最大支持两路相机并发，适用于双摄录像、前后景同录等场景
---

# 多摄同开(ArkTS)技能

## 功能描述

实现HarmonyOS多摄同开功能，支持应用同时开启前置和后置相机进行预览和录像。该功能从API version 18开始支持，采用CAMERA_LIMITED_CAPABILITY并发模式，限制相机功能范围仅支持七项基础能力：闪光灯、曝光、变焦、曝光补偿、对焦、防抖和色彩空间。不支持前后相机同时拍照。

**核心能力**：
- 同时开启前置和后置相机设备
- 支持双路相机并发预览
- 支持双路相机并发录像（不支持并发拍照）
- 获取并发能力集并验证配置合法性
- 提供受限能力范围内的相机参数设置

**技术特点**：
- 使用CameraConcurrentType.CAMERA_LIMITED_CAPABILITY并发模式
- 必须先查询并发能力集再打开相机
- 所有配置必须在并发能力集范围内
- 返回空数组表示设备不支持多摄同开

## 使用场景

### 触发词
- "多摄同开"
- "同时开启前后相机"
- "双摄并发"
- "前后摄像头同时录像"
- "双路相机预览"

### 能做
- 实现前置后置相机同时预览和录像
- 查询设备是否支持多摄同开能力
- 获取并发能力集并验证配置参数
- 在受限能力范围内设置相机参数（闪光灯、曝光、变焦等七项）
- 分别控制前后相机的预览、录像和拍照（不支持同时拍照）
- 提供完整的错误处理和降级方案

### 绝不做
- 不支持前后相机同时拍照功能
- 不支持超出七项基础功能之外的相机设置（如专业模式、人像模式等）
- 不支持在未查询并发能力集的情况下直接打开相机
- 不支持使用并发能力集之外的输出配置
- 不支持CAMERA_FULL_CAPABILITY并发模式（当前仅支持受限能力模式）

### 补充
- 必须使用API version 18及以上版本
- 需要设备硬件支持多摄同开能力
- 如果getCameraConcurrentInfos返回空数组,表示设备不支持该功能
- 如果getCameraDevice返回undefined,表示设备不存在指定位置的相机
- 多摄同开状态下相机功能受限,请勿超出七项基础功能范围

## 调用规范和规则

### 输入约束
- 相机设备数量：必须提供前置和后置两个相机设备
- 输出配置：必须在并发能力集范围内选择配置参数
- 分辨率限制：必须在CameraConcurrentInfo.outputCapabilities范围内
- 帧率范围：必须在VideoProfile.frameRateRange范围内
- API版本：必须使用API version 18及以上

### 执行约束
- 最大相机并发数：2路（前置+后置）
- 并发模式：仅支持CAMERA_LIMITED_CAPABILITY（值为0）
- 配置验证耗时：建议不超过5秒
- 会话配置流程：必须完整执行beginConfig -> addInput/addOutput -> commitConfig
- 权限要求：必须申请ohos.permission.CAMERA权限

### 内容约束
- 禁止设置超出七项基础功能的参数
- 禁止在未查询并发能力集时调用cameraInput.open
- 禁止使用不在outputCapabilities中的Profile配置
- 禁止前后相机同时调用photoOutput.capture()
- 禁止使用CAMERA_FULL_CAPABILITY并发模式

### 降级约束
- 设备不支持多摄同开：提示用户并使用单摄模式
- getCameraDevice返回undefined：提示设备不支持指定位置相机
- getCameraConcurrentInfos返回空数组：提示设备不支持并发功能
- 配置参数不在并发能力集：自动选择能力集内默认配置
- 打开相机失败（错误码7400107）：提示相机冲突并引导用户关闭其他应用

## 调用流程和步骤

### 步骤1：准备阶段 - 导入依赖和获取CameraManager

**前置校验**：
1. 验证API版本是否>=18
2. 验证是否已申请ohos.permission.CAMERA权限
3. 验证设备是否支持多摄同开（通过getCameraConcurrentInfos判断）

**参数准备**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { camera } from '@kit.CameraKit';
import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

let cameraManager: camera.CameraManager | undefined = undefined;
try {
  cameraManager = camera.getCameraManager(globalContext);
} catch (error) {
  console.error('Failed to get CameraManager.');
}
```

### 步骤2：获取前置和后置相机设备

**示例代码**：
```typescript
function getCameraDevices(cameraManager: camera.CameraManager): {
  frontCamera: camera.CameraDevice | undefined,
  backCamera: camera.CameraDevice | undefined
} {
  let cameras = cameraManager.getSupportedCameras();
  
  // 如果相机数量少于2，说明只存在单侧相机，无法实现多摄同开
  if (cameras.length < 2) {
    console.warn('Device only has single camera, cannot support concurrent open.');
    return { frontCamera: undefined, backCamera: undefined };
  }
  
  // 获取逻辑后置和逻辑前置相机
  let backCamera = cameraManager.getCameraDevice(
    camera.CameraPosition.CAMERA_POSITION_BACK,
    camera.CameraType.CAMERA_TYPE_DEFAULT
  );
  
  let frontCamera = cameraManager.getCameraDevice(
    camera.CameraPosition.CAMERA_POSITION_FRONT,
    camera.CameraType.CAMERA_TYPE_DEFAULT
  );
  
  // 如果返回undefined，表示设备不支持指定位置的相机
  if (!backCamera || !frontCamera) {
    console.warn('Device does not support specified camera position.');
    return { frontCamera: undefined, backCamera: undefined };
  }
  
  return { frontCamera, backCamera };
}
```

### 步骤3：获取并发能力集

**示例代码**：
```typescript
function getConcurrentCapabilities(
  cameraManager: camera.CameraManager,
  frontCamera: camera.CameraDevice,
  backCamera: camera.CameraDevice
): Array<camera.CameraConcurrentInfo> {
  let deviceArray: Array<camera.CameraDevice> = [frontCamera, backCamera];
  let concurrentInfo: Array<camera.CameraConcurrentInfo> = 
    cameraManager.getCameraConcurrentInfos(deviceArray);
  
  // 如果返回空数组，表示设备不支持多摄同开
  if (concurrentInfo.length === 0) {
    console.warn('Device does not support camera concurrent open.');
    return [];
  }
  
  console.info(`Got ${concurrentInfo.length} concurrent info.`);
  return concurrentInfo;
}
```

### 步骤4：确定预览输出流

**示例代码**：
```typescript
function createPreviewOutput(
  cameraManager: camera.CameraManager,
  concurrentInfo: Array<camera.CameraConcurrentInfo>,
  surfaceId: string,
  position: camera.CameraPosition
): camera.PreviewOutput | undefined {
  // 从并发能力集中获取对应位置的输出能力
  let outputCapability: camera.CameraOutputCapability | undefined = undefined;
  for (let info of concurrentInfo) {
    if (info.device.cameraPosition === position) {
      outputCapability = info.outputCapabilities[0];
      break;
    }
  }
  
  if (!outputCapability) {
    console.error('No output capability found for specified position.');
    return undefined;
  }
  
  // 选择预览配置（示例使用1920x1080, format 1003）
  let targetProfile: camera.Profile = {
    format: 1003,
    size: { width: 1920, height: 1080 }
  };
  
  // 验证配置是否在能力集范围内
  let previewProfiles = outputCapability.previewProfiles;
  let found = previewProfiles.some(profile => 
    profile.size.width === targetProfile.size.width &&
    profile.size.height === targetProfile.size.height &&
    profile.format === targetProfile.format
  );
  
  if (!found) {
    console.error('Target preview profile not in concurrent capabilities.');
    // 降级：使用能力集中的第一个配置
    targetProfile = previewProfiles[0];
  }
  
  try {
    let previewOutput = cameraManager.createPreviewOutput(targetProfile, surfaceId);
    return previewOutput;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to create preview output. Error code: ${err.code}`);
    return undefined;
  }
}
```

### 步骤5：创建CameraInput并以并发模式打开

**示例代码**：
```typescript
async function openCameraConcurrent(
  cameraManager: camera.CameraManager,
  cameraDevice: camera.CameraDevice
): Promise<camera.CameraInput | undefined> {
  try {
    let cameraInput = cameraManager.createCameraInput(cameraDevice);
    
    // 使用CAMERA_LIMITED_CAPABILITY并发模式打开相机
    await cameraInput.open(camera.CameraConcurrentType.CAMERA_LIMITED_CAPABILITY);
    
    console.info('Camera opened with concurrent mode successfully.');
    return cameraInput;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to open camera with concurrent mode. Error code: ${err.code}`);
    
    // 错误处理
    if (err.code === 7400107) {
      console.error('Camera conflict detected. Please close other camera applications.');
    } else if (err.code === 7400108) {
      console.error('Camera disabled due to security reasons.');
    }
    
    return undefined;
  }
}
```

### 步骤6：创建录像输出流（可选）

**示例代码**：
```typescript
async function createVideoOutput(
  cameraManager: camera.CameraManager,
  concurrentInfo: Array<camera.CameraConcurrentInfo>,
  avRecorder: media.AVRecorder,
  position: camera.CameraPosition
): Promise<camera.VideoOutput | undefined> {
  // 从并发能力集获取录像输出能力（索引为1表示录像能力）
  let outputCapability: camera.CameraOutputCapability | undefined = undefined;
  for (let info of concurrentInfo) {
    if (info.device.cameraPosition === position) {
      outputCapability = info.outputCapabilities[1];
      break;
    }
  }
  
  if (!outputCapability || outputCapability.videoProfiles.length === 0) {
    console.error('No video output capability found.');
    return undefined;
  }
  
  // 选择录像配置
  let videoProfile = outputCapability.videoProfiles[0];
  
  try {
    let videoSurfaceId = await avRecorder.getInputSurface();
    let videoOutput = cameraManager.createVideoOutput(videoProfile, videoSurfaceId);
    return videoOutput;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to create video output. Error code: ${err.code}`);
    return undefined;
  }
}
```

### 步骤7：配置会话流程

**示例代码**：
```typescript
async function configureSession(
  cameraManager: camera.CameraManager,
  cameraInput: camera.CameraInput,
  previewOutput: camera.PreviewOutput,
  videoOutput?: camera.VideoOutput,
  sceneMode: camera.SceneMode = camera.SceneMode.NORMAL_VIDEO
): Promise<camera.VideoSession | undefined> {
  try {
    let session = cameraManager.createSession(sceneMode) as camera.VideoSession;
    
    // 开始配置会话
    session.beginConfig();
    
    // 添加相机输入流
    session.addInput(cameraInput);
    
    // 添加预览输出流
    session.addOutput(previewOutput);
    
    // 添加录像输出流（如果有）
    if (videoOutput) {
      session.addOutput(videoOutput);
    }
    
    // 提交配置
    await session.commitConfig();
    
    console.info('Session configured successfully.');
    return session;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to configure session. Error code: ${err.code}`);
    return undefined;
  }
}
```

### 步骤8：错误处理和降级方案

**示例代码**：
```typescript
async function handleConcurrentOpenError(
  error: BusinessError,
  cameraManager: camera.CameraManager
): Promise<void> {
  switch (error.code) {
    case 7400107: // 相机冲突
      console.error('Camera conflict detected.');
      console.info('Suggestion: Close other camera applications and try again.');
      break;
      
    case 7400108: // 安全原因禁用
      console.error('Camera disabled due to security reasons.');
      console.info('Suggestion: Check device security settings.');
      break;
      
    case 7400201: // 服务异常
      console.error('Camera service fatal error.');
      console.info('Suggestion: Restart application or device.');
      break;
      
    case 7400102: // 操作不允许
      console.error('Operation not allowed.');
      console.info('Suggestion: Check if concurrent capabilities were queried before opening camera.');
      break;
      
    default:
      console.error(`Unknown error: ${error.code}`);
      // 降级方案：使用单摄模式
      console.info('Fallback: Switching to single camera mode.');
      await fallbackToSingleCamera(cameraManager);
      break;
  }
}

async function fallbackToSingleCamera(cameraManager: camera.CameraManager): Promise<void> {
  // 降级到单摄模式的逻辑
  let cameras = cameraManager.getSupportedCameras();
  if (cameras.length > 0) {
    console.info('Using single camera mode with back camera.');
    // 实现单摄模式的逻辑...
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400101 | 参数缺失或参数类型错误 | 检查API参数是否正确，确保传入正确的CameraDevice对象 |
| 7400102 | 操作不允许 | 确保先调用getCameraConcurrentInfos查询并发能力集，再使用并发模式打开相机 |
| 7400107 | 相机冲突，设备重复打开 | 关闭其他正在使用相机的应用，确保相机资源未被占用 |
| 7400108 | 安全原因相机被禁用 | 检查设备安全设置，确认相机权限未被系统禁用 |
| 7400109 | 相机被抢占 | 等待相机资源释放，或引导用户关闭抢占相机的应用 |
| 7400201 | 相机服务异常 | 重启应用或设备，检查相机服务是否正常运行 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CameraKit": ">=18",
    "@kit.MediaKit": ">=18",
    "@kit.MediaLibraryKit": ">=18",
    "@kit.CoreFileKit": ">=18",
    "@kit.AbilityKit": ">=18",
    "@kit.BasicServicesKit": ">=18"
  }
}
```

### 环境要求
- HarmonyOS API version: >=18
- 设备硬件: 支持多摄同开的设备
- 权限配置: ohos.permission.CAMERA

### 常见编译问题

**问题1：API version不支持**
```
Property 'getCameraConcurrentInfos' does not exist on type 'CameraManager'
```
**解决方法**：确保编译目标API version >= 18，在build-profile.json5中配置正确的compileSdkVersion

**问题2：权限未配置**
```
Error: Permission denied: ohos.permission.CAMERA
```
**解决方法**：在module.json5中添加权限声明：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.CAMERA"
    }
  ]
}
```

**问题3：并发能力集返回空数组**
```
Warning: Device does not support camera concurrent open
```
**解决方法**：这是设备硬件限制，需要降级到单摄模式，提示用户设备不支持多摄同开功能

## 常见问题与解决方法

### Q1：如何判断设备是否支持多摄同开？
**方法**：
- 调用getCameraConcurrentInfos查询并发能力集
- 如果返回空数组，表示设备不支持
- 如果返回非空数组，检查是否包含前置和后置相机的并发信息

### Q2：为什么打开相机时出现7400107错误？
**原因**：
- 相机资源被其他应用占用
- 未正确查询并发能力集就尝试打开相机
- 使用了不在并发能力集范围内的配置

**解决方法**：
- 关闭其他使用相机的应用
- 确保先调用getCameraConcurrentInfos
- 检查配置参数是否在outputCapabilities范围内

### Q3：多摄同开状态下支持哪些相机功能？
**支持的功能**（七项基础功能）：
1. 闪光灯设置
2. 曝光模式设置
3. 变焦设置
4. 曝光补偿设置
5. 对焦模式设置
6. 防抖设置
7. 色彩空间设置

**不支持的功能**：
- 专业模式
- 人像模式
- 夜景模式
- AI场景识别
- 前后相机同时拍照

### Q4：如何选择正确的输出配置？
**方法**：
- 从CameraConcurrentInfo.outputCapabilities中获取支持的配置列表
- 根据需求选择预览/拍照/录像配置
- 验证配置参数是否在范围内
- 如果目标配置不在范围，使用能力集中的默认配置

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "concurrentMode": "CAMERA_LIMITED_CAPABILITY",
  "cameras": [
    {
      "position": "CAMERA_POSITION_FRONT",
      "cameraId": "front-camera-id",
      "status": "opened"
    },
    {
      "position": "CAMERA_POSITION_BACK",
      "cameraId": "back-camera-id",
      "status": "opened"
    }
  ],
  "outputConfigurations": {
    "preview": {
      "format": 1003,
      "size": "1920x1080"
    },
    "video": {
      "format": 1003,
      "size": "1920x1080",
      "frameRate": "30-60"
    }
  },
  "apiUsed": [
    "getCameraManager",
    "getSupportedCameras",
    "getCameraDevice",
    "getCameraConcurrentInfos",
    "createCameraInput",
    "createPreviewOutput",
    "createVideoOutput",
    "createSession",
    "CameraInput.open"
  ]
}
```

## 参考文档

- [多摄同开开发指南](references/camera-concurrent-open-guide.md)
- [CameraManager API参考](references/arkts-apis-camera-cameramanager.md)
- [CameraInput API参考](references/arkts-apis-camera-camerainput.md)
- [CameraConcurrentInfo接口定义](references/arkts-apis-camera-i.md)
- [CameraConcurrentType枚举定义](references/arkts-apis-camera-e.md)
- [Camera错误码说明](references/errorcode-camera.md)

## 完整示例代码

- [ArkTS完整示例](assets/camera-concurrent-open-example.ets)
