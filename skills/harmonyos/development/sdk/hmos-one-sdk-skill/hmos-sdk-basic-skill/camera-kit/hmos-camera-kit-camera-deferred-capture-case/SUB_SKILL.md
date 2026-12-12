---
name: hmos-camera-kit-camera-deferred-capture-case
description: 实现分段式拍照功能，先快速返回低质量图片再异步处理高质量图片，支持闪光灯、对焦、变焦设置，适用于快速拍照、连拍场景
---

# 分段式拍照实践技能

## 功能描述

本技能实现HarmonyOS的分段式拍照功能，采用两阶段拍照策略：第一阶段快速返回低质量图片供用户预览，第二阶段异步处理高质量图片并自动替换。支持闪光灯、对焦、变焦等相机参数设置，并自动保存照片到媒体库。

**核心特性**：
- 分段式拍照：先返回低质量图，后处理高质量图
- 媒体库自动保存：一阶段落盘低质量图，二阶段自动替换高质量图
- 相机参数配置：闪光灯、对焦、变焦等
- 完整生命周期管理：会话创建、启动、释放

## 使用场景

### 触发词
- "分段式拍照"
- "deferred capture"
- "快速拍照"
- "先返回低质量图再处理高质量图"
- "两阶段拍照"

### 能做
- 实现分段式拍照流程（低质量图+高质量图）
- 配置闪光灯模式（自动/开/关）
- 配置对焦模式（连续自动对焦/手动对焦）
- 配置变焦比例
- 自动保存照片到系统媒体库
- 处理拍照回调并获取PhotoAsset

### 绝不做
- 不支持视频录制（仅支持拍照）
- 不支持RAW格式拍照
- 不支持多镜头同时拍照
- 不在拍照前释放session（会导致无法出图）

### 补充
- 需先申请相机权限：ohos.permission.CAMERA
- 需在XComponent加载完成后获取surfaceId
- 拍照buffer获取后再释放session，提前释放会导致无法出图

## 调用规范和规则

### 输入约束
- Context对象：必须是UIAbility的上下文
- surfaceId：必须是XComponent提供的有效surfaceId
- 相机权限：必须已申请ohos.permission.CAMERA权限
- 图片质量：支持QUALITY_LEVEL_HIGH/QUALITY_LEVEL_LOW/QUALITY_LEVEL_MEDIUM
- 旋转角度：支持ROTATION_0/ROTATION_90/ROTATION_180/ROTATION_270

### 执行约束
- 会话启动耗时：最大10秒
- 拍照触发耗时：最大5秒
- 必须按顺序调用：创建Manager -> 获取相机 -> 创建Input -> 创建Session -> 配置Session -> 启动Session -> 拍照
- 拍照后必须等待photoAssetAvailable回调，不能立即释放session

### 内容约束
- 禁止在photoAssetAvailable回调前释放session
- 禁止使用已释放的CameraInput/PhotoOutput对象
- 禁止重复创建相同模式的session
- 禁止在session未启动时触发拍照

### 降级约束
- 相机设备不可用：提示用户检查设备
- 权限未授予：引导用户申请权限
- surfaceId无效：提示XComponent加载失败
- 媒体库保存失败：尝试重新保存或提示用户手动保存

## 调用流程和步骤

### 步骤1：权限申请和准备阶段

**前置校验**：
1. 检查是否已申请ohos.permission.CAMERA权限
2. 检查Context对象是否有效
3. 检查surfaceId是否已从XComponent获取

**权限申请示例**：
```typescript
import { abilityAccessCtrl, Permissions } from '@kit.AbilityKit';

async function requestPermissionsFn(context: Context): Promise<void> {
  let atManager = abilityAccessCtrl.createAtManager();
  let cameraPermission: Permissions = 'ohos.permission.CAMERA';
  let res = await atManager.requestPermissionsFromUser(context, [cameraPermission]);
  for (let i = 0; i < res.permissions.length; i++) {
    if (cameraPermission.toString() === res.permissions[i] && res.authResults[i] === 0) {
      console.info('Camera permission granted');
    }
  }
}
```

### 步骤2：创建CameraManager并获取相机设备

**创建CameraManager**：
```typescript
import { camera } from '@kit.CameraKit';
import { BusinessError } from '@kit.BasicServicesKit';

let cameraManager: camera.CameraManager = camera.getCameraManager(context);
if (!cameraManager) {
  console.error('camera.getCameraManager error');
  return;
}
```

**监听相机状态**：
```typescript
cameraManager.on('cameraStatus', (err: BusinessError, cameraStatusInfo: camera.CameraStatusInfo) => {
  if (err !== undefined && err.code !== 0) {
    console.error('cameraStatus with errorCode = ' + err.code);
    return;
  }
  console.info(`camera : ${cameraStatusInfo.camera.cameraId}`);
  console.info(`status: ${cameraStatusInfo.status}`);
});
```

**获取相机列表**：
```typescript
let cameraArray: Array<camera.CameraDevice> = cameraManager.getSupportedCameras();
if (cameraArray.length <= 0) {
  console.error('cameraManager.getSupportedCameras error');
  return;
}
```

### 步骤3：创建CameraInput并打开相机

**创建CameraInput**：
```typescript
let cameraInput: camera.CameraInput | undefined = undefined;
try {
  cameraInput = cameraManager.createCameraInput(cameraArray[0]);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to createCameraInput errorCode = ' + err.code);
}
```

**监听错误并打开相机**：
```typescript
let cameraDevice: camera.CameraDevice = cameraArray[0];
cameraInput.on('error', cameraDevice, (error: BusinessError) => {
  console.error(`Camera input error code: ${error.code}`);
});

await cameraInput.open();
```

### 步骤4：创建PreviewOutput和PhotoOutput

**获取输出能力**：
```typescript
let sceneModes: Array<camera.SceneMode> = cameraManager.getSupportedSceneModes(cameraArray[0]);
let isSupportPhotoMode: boolean = sceneModes.indexOf(camera.SceneMode.NORMAL_PHOTO) >= 0;
if (!isSupportPhotoMode) {
  console.error('photo mode not support');
  return;
}

let cameraOutputCap: camera.CameraOutputCapability =
  cameraManager.getSupportedOutputCapability(cameraArray[0], camera.SceneMode.NORMAL_PHOTO);
```

**创建PreviewOutput**：
```typescript
let previewProfilesArray: Array<camera.Profile> = cameraOutputCap.previewProfiles;
let previewOutput: camera.PreviewOutput = cameraManager.createPreviewOutput(previewProfilesArray[0], surfaceId);

previewOutput.on('error', (error: BusinessError) => {
  console.error(`Preview output error code: ${error.code}`);
});
```

**创建PhotoOutput**：
```typescript
let photoProfilesArray: Array<camera.Profile> = cameraOutputCap.photoProfiles;
let photoOutput: camera.PhotoOutput = cameraManager.createPhotoOutput(photoProfilesArray[0]);
```

### 步骤5：注册photoAssetAvailable回调

**定义MediaDataHandler**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';

class MediaDataHandler implements photoAccessHelper.MediaAssetDataHandler<ArrayBuffer> {
  onDataPrepared(data: ArrayBuffer) {
    if (data === undefined) {
      console.error('Error occurred when preparing data');
      return;
    }
    console.info('on image data prepared');
    releaseCamSession();
  }
}
```

**保存照片到媒体库**：
```typescript
function getPhotoAccessHelper(context: Context): photoAccessHelper.PhotoAccessHelper {
  let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
  return phAccessHelper;
}

async function mediaLibSavePhoto(photoAsset: photoAccessHelper.PhotoAsset,
  phAccessHelper: photoAccessHelper.PhotoAccessHelper): Promise<void> {
  try {
    let assetChangeRequest: photoAccessHelper.MediaAssetChangeRequest =
      new photoAccessHelper.MediaAssetChangeRequest(photoAsset);
    assetChangeRequest.saveCameraPhoto();
    await phAccessHelper.applyChanges(assetChangeRequest);
    console.info('apply saveCameraPhoto successfully');
  } catch (err) {
    console.error(`apply saveCameraPhoto failed with error: ${err.code}, ${err.message}`);
  }
}
```

**注册回调**：
```typescript
function setPhotoOutputCb(photoOutput: camera.PhotoOutput, context: Context): void {
  photoOutput.on('photoAssetAvailable', async (err: BusinessError, photoAsset: photoAccessHelper.PhotoAsset): Promise<void> => {
    console.info('getPhotoAsset start');
    if ((err !== undefined && err.code !== 0) || photoAsset === undefined) {
      console.error('getPhotoAsset failed');
      return;
    }
    await mediaLibSavePhoto(photoAsset, getPhotoAccessHelper(context));
  });
}
```

### 步骤6：创建PhotoSession并配置

**创建Session**：
```typescript
let photoSession: camera.PhotoSession = cameraManager.createSession(camera.SceneMode.NORMAL_PHOTO) as camera.PhotoSession;

photoSession.on('error', (error: BusinessError) => {
  console.error(`Capture session error code: ${error.code}`);
});
```

**配置Session**：
```typescript
photoSession.beginConfig();
photoSession.addInput(cameraInput);
photoSession.addOutput(previewOutput);
photoSession.addOutput(photoOutput);
await photoSession.commitConfig();
await photoSession.start();
```

### 步骤7：配置闪光灯、对焦、变焦

**闪光灯配置**：
```typescript
let flashStatus: boolean = photoSession.hasFlash();
if (flashStatus) {
  let flashModeStatus: boolean = photoSession.isFlashModeSupported(camera.FlashMode.FLASH_MODE_AUTO);
  if (flashModeStatus) {
    photoSession.setFlashMode(camera.FlashMode.FLASH_MODE_AUTO);
  }
}
```

**对焦配置**：
```typescript
let focusModeStatus: boolean = photoSession.isFocusModeSupported(camera.FocusMode.FOCUS_MODE_CONTINUOUS_AUTO);
if (focusModeStatus) {
  photoSession.setFocusMode(camera.FocusMode.FOCUS_MODE_CONTINUOUS_AUTO);
}
```

**变焦配置**：
```typescript
let zoomRatioRange: Array<number> = photoSession.getZoomRatioRange();
if (zoomRatioRange.length > 0) {
  photoSession.setZoomRatio(zoomRatioRange[0]);
}
```

### 步骤8：触发拍照

**拍照设置**：
```typescript
let photoCaptureSetting: camera.PhotoCaptureSetting = {
  quality: camera.QualityLevel.QUALITY_LEVEL_HIGH,
  rotation: camera.ImageRotation.ROTATION_0
}

photoOutput.capture(photoCaptureSetting, (err: BusinessError) => {
  if (err) {
    console.error(`Failed to capture the photo ${err.message}`);
    return;
  }
  console.info('Callback invoked to indicate the photo capture request success.');
});
```

### 步骤9：释放会话

**释放资源**：
```typescript
async function releaseCamSession() {
  await photoSession?.stop();
  await photoOutput?.release();
  await previewOutput?.release();
  await cameraInput?.close();
  await photoSession?.release();
  photoSession = undefined;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400101 | 参数缺失或参数类型错误 | 检查参数类型和必填参数 |
| 7400102 | 操作符无效 | 检查相机状态和操作顺序 |
| 7400103 | 会话未配置 | 调用beginConfig和commitConfig |
| 7400104 | 会话未运行 | 先调用session.start()启动会话 |
| 7400105 | 相机设备被锁定 | 检查相机是否被其他应用占用 |
| 7400201 | 相机服务严重错误 | 重启应用或设备 |

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限拒绝 | 申请ohos.permission.CAMERA权限 |
| 13900020 | 无效参数 | 检查参数格式和取值范围 |
| 14000011 | 系统内部错误 | 检查系统状态，重启应用 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CameraKit": "latest",
    "@kit.MediaLibraryKit": "latest",
    "@kit.BasicServicesKit": "latest",
    "@kit.AbilityKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS API version: >= 10
- DevEco Studio: >= 3.1
- ArkTS语言支持

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.CameraKit'
```
**解决方法**：确保项目依赖已正确配置，运行`npm install`或`ohpm install`

**问题2：类型定义缺失**
```
Error: Property 'PhotoSession' does not exist on type 'camera'
```
**解决方法**：检查API version，PhotoSession从API version 11开始支持

**问题3：权限未申请**
```
Error: Permission denied
```
**解决方法**：在module.json5中声明权限：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.CAMERA"
    }
  ]
}
```

## 常见问题与解决方法

### Q1：拍照后没有收到photoAssetAvailable回调
**原因**：session在回调前被释放，或PhotoOutput未正确注册回调
**解决方法**：
- 确保在收到回调后再释放session
- 检查setPhotoOutputCb是否正确调用
- 确认session已启动（调用start()）

### Q2：照片保存到媒体库失败
**原因**：权限不足或PhotoAccessHelper未正确初始化
**解决方法**：
- 检查是否有媒体库写入权限
- 确认Context对象有效
- 检查applyChanges调用是否成功

### Q3：闪光灯/对焦设置失败
**原因**：设备不支持该模式或session未启动
**解决方法**：
- 先调用hasFlash/isFlashModeSupported检查支持情况
- 确保session已启动
- 使用正确的模式枚举值

### Q4：PreviewOutput创建失败
**原因**：surfaceId无效或previewProfiles不匹配
**解决方法**：
- 确保XComponent已加载并获取到surfaceId
- 检查previewProfilesArray是否有效
- 验证surfaceId格式

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "photoAsset": "photoAccessHelper.PhotoAsset对象",
  "photoSaved": "true/false",
  "sessionReleased": "true/false",
  "apiUsed": [
    "camera.getCameraManager",
    "cameraManager.getSupportedCameras",
    "cameraManager.createCameraInput",
    "cameraManager.createPreviewOutput",
    "cameraManager.createPhotoOutput",
    "cameraManager.createSession",
    "photoSession.beginConfig",
    "photoSession.addInput",
    "photoSession.addOutput",
    "photoSession.commitConfig",
    "photoSession.start",
    "photoOutput.capture",
    "photoAccessHelper.getPhotoAccessHelper",
    "MediaAssetChangeRequest.saveCameraPhoto",
    "photoAccessHelper.applyChanges"
  ]
}
```

## 参考文档

- [分段式拍照实践开发指南](references/camera-deferred-capture-case.md)
- [申请相机开发权限](references/camera-preparation.md)
- [分段式拍照详细说明](references/camera-deferred-capture.md)
- [设备输入](references/camera-device-input.md)
- [会话管理](references/camera-session-management.md)
- [拍照功能](references/camera-shooting.md)

**API参考文档**：
- [CameraManager接口](references/arkts-apis-camera-cameramanager.md)
- [PhotoSession接口](references/arkts-apis-camera-photosession.md)
- [PhotoOutput接口](references/arkts-apis-camera-photooutput.md)
- [CameraInput接口](references/arkts-apis-camera-camerainput.md)
- [Camera错误码](references/errorcode-camera.md)

## 完整示例代码

- [ArkTS完整示例](assets/camera-deferred-capture-demo.ets) - 包含UI界面、权限申请、相机初始化、拍照、保存照片的完整流程
- [配置文件示例](assets/module.json5) - 权限配置和模块配置
