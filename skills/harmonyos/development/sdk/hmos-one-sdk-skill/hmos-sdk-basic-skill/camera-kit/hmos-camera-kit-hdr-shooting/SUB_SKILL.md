---
name: hmos-camera-kit-hdr-shooting
description: 实现HDR Vivid相机拍照功能，设置DISPLAY_P3色彩空间拍摄层次细腻光影丰富的高动态范围照片，支持API version 12+，适用于专业摄影、高画质场景拍摄场景
---

# HDR Vivid相机拍照技能

## 功能描述

本技能实现HarmonyOS HDR Vivid相机拍照功能，通过设置色彩空间为DISPLAY_P3，拍摄出层次表现更细腻、光影细节更丰富的HDR照片，提升画面质感，呈现卓越的视觉效果。该功能需要在提交会话配置前设置色彩空间，其余流程遵循标准拍照流程。

**核心能力**：
- 查询设备支持的色彩空间
- 设置HDR色彩空间(DISPLAY_P3)或SDR色彩空间(SRGB)
- 完整的HDR拍照流程实现
- 照片保存到相册

**技术特点**：
- 支持P3广色域和HDR高动态范围成像
- API version 12+支持
- 需在会话配置前设置色彩空间
- 支持元服务使用(API version 19+)

## 使用场景

### 触发词
- "HDR拍照"
- "HDR Vivid拍照"
- "高动态范围拍照"
- "P3色域拍照"
- "广色域拍照"
- "设置色彩空间拍照"

### 能做
- 实现HDR Vivid拍照功能，拍摄高质量HDR照片
- 查询设备支持的色彩空间列表
- 设置DISPLAY_P3色彩空间实现HDR效果
- 设置SRGB色彩空间实现SDR效果
- 完整的相机拍照流程：相机管理、输入流创建、会话配置、拍照、保存
- 监听相机状态变化和错误事件

### 绝不做
- 不处理录像模式的HDR功能(录像HDR需要设置不同的CameraFormat和ColorSpace)
- 不处理非拍照模式的色彩空间设置
- 不跳过色彩空间查询直接设置
- 不在commitConfig之后设置色彩空间(会导致配置耗时增加)

### 补充
- 必须在addOutput之后、commitConfig之前调用setColorSpace
- 拍照模式下HDR使用DISPLAY_P3，SDR使用SRGB
- 录像模式HDR需要配置CameraFormat为CAMERA_FORMAT_YCRCB_P010或CAMERA_FORMAT_YCBCR_P010，ColorSpace为BT2020_HLG_LIMIT或BT2020_HLG
- 需要ohos.permission.READ_IMAGEVIDEO和ohos.permission.WRITE_IMAGEVIDEO权限保存照片

## 调用规范和规则

### 输入约束
- Context对象：必须提供有效的应用Context
- surfaceId：必须提供有效的XComponent surfaceId用于预览
- 设备要求：必须有可用的相机设备
- API版本：设备必须支持API version 12+

### 执行约束
- 最大耗时：相机初始化约2-5秒，拍照约0.5-2秒
- 执行顺序：必须按照beginConfig -> addInput -> addOutput -> setColorSpace -> commitConfig -> start的顺序执行
- 资源释放：拍照完成后必须释放相机输入流、预览输出流、拍照输出流和会话

### 内容约束
- 禁止在commitConfig后调用setColorSpace
- 禁止跳过getSupportedColorSpaces直接设置色彩空间
- 禁止使用不支持的色彩空间
- 禁止在拍照未完成时释放会话资源

### 降级约束
- 设备不支持DISPLAY_P3：使用SRGB色彩空间实现SDR拍照
- 相机设备不可用：提示用户检查相机权限和设备状态
- 色彩空间设置失败：继续使用默认色彩空间(SDR)完成拍照
- 保存照片失败：提示用户检查存储权限和空间

## 调用流程和步骤

### 步骤1：导入必要模块

```typescript
import { camera } from '@kit.CameraKit';
import { colorSpaceManager } from '@kit.ArkGraphics2D';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
```

### 步骤2：创建CameraManager并获取相机列表

**前置校验**：
1. 检查Context是否有效
2. 检查surfaceId是否有效
3. 检查相机权限是否已授予

**实现代码**：
```typescript
// 创建CameraManager对象
let cameraManager: camera.CameraManager = camera.getCameraManager(context);
if (!cameraManager) {
  console.error("camera.getCameraManager error");
  return;
}

// 监听相机状态变化
cameraManager.on('cameraStatus', (err: BusinessError, cameraStatusInfo: camera.CameraStatusInfo) => {
  if (err !== undefined && err.code !== 0) {
    console.error('cameraStatus with errorCode = ' + err.code);
    return;
  }
  console.info(`camera : ${cameraStatusInfo.camera.cameraId}`);
  console.info(`status: ${cameraStatusInfo.status}`);
});

// 获取相机列表
let cameraArray: Array<camera.CameraDevice> = cameraManager.getSupportedCameras();
if (cameraArray.length <= 0) {
  console.error("cameraManager.getSupportedCameras error");
  return;
}
```

### 步骤3：创建相机输入流并打开相机

**实现代码**：
```typescript
// 创建相机输入流
let cameraInput: camera.CameraInput | undefined = undefined;
try {
  cameraInput = cameraManager.createCameraInput(cameraArray[0]);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to createCameraInput errorCode = ' + err.code);
}
if (cameraInput === undefined) {
  return;
}

// 监听cameraInput错误信息
let cameraDevice: camera.CameraDevice = cameraArray[0];
cameraInput.on('error', cameraDevice, (error: BusinessError) => {
  console.error(`Camera input error code: ${error.code}`);
})

// 打开相机
await cameraInput.open();
```

### 步骤4：创建预览输出流和拍照输出流

**实现代码**：
```typescript
// 获取支持的模式类型
let sceneModes: Array<camera.SceneMode> = cameraManager.getSupportedSceneModes(cameraArray[0]);
let isSupportPhotoMode: boolean = sceneModes.indexOf(camera.SceneMode.NORMAL_PHOTO) >= 0;
if (!isSupportPhotoMode) {
  console.error('photo mode not support');
  return;
}

// 获取相机设备支持的输出流能力
let cameraOutputCap: camera.CameraOutputCapability = cameraManager.getSupportedOutputCapability(
  cameraArray[0], 
  camera.SceneMode.NORMAL_PHOTO
);
if (!cameraOutputCap) {
  console.error("cameraManager.getSupportedOutputCapability error");
  return;
}

let previewProfilesArray: Array<camera.Profile> = cameraOutputCap.previewProfiles;
if (!previewProfilesArray) {
  console.error("createOutput previewProfilesArray == null || undefined");
}

let photoProfilesArray: Array<camera.Profile> = cameraOutputCap.photoProfiles;
if (!photoProfilesArray) {
  console.error("createOutput photoProfilesArray == null || undefined");
}

// 创建预览输出流
let previewOutput: camera.PreviewOutput | undefined = undefined;
try {
  previewOutput = cameraManager.createPreviewOutput(previewProfilesArray[0], surfaceId);
} catch (error) {
  let err = error as BusinessError;
  console.error(`Failed to create the PreviewOutput instance. error code: ${err.code}`);
}
if (previewOutput === undefined) {
  return;
}

// 监听预览输出错误信息
previewOutput.on('error', (error: BusinessError) => {
  console.error(`Preview output error code: ${error.code}`);
});

// 创建拍照输出流
let photoOutput: camera.PhotoOutput | undefined = undefined;
try {
  photoOutput = cameraManager.createPhotoOutput(photoProfilesArray[0]);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to createPhotoOutput errorCode = ' + err.code);
}
if (photoOutput === undefined) {
  return;
}
```

### 步骤5：设置拍照输出回调并保存照片

**实现代码**：
```typescript
// 设置拍照回调
function setPhotoOutputCb(photoOutput: camera.PhotoOutput, context: Context): void {
  photoOutput.on('photoAvailable', (errCode: BusinessError, photo: camera.Photo): void => {
    console.info('getPhoto start');
    console.info(`err: ${JSON.stringify(errCode)}`);
    if (errCode || photo === undefined) {
      console.error('getPhoto failed');
      return;
    }
    let imageObj = photo.main;
    imageObj.getComponent(image.ComponentType.JPEG, (errCode: BusinessError, component: image.Component): void => {
      console.info('getComponent start');
      if (errCode || component === undefined) {
        console.error('getComponent failed');
        return;
      }
      let buffer: ArrayBuffer;
      if (component.byteBuffer) {
        buffer = component.byteBuffer;
      } else {
        console.error('byteBuffer is null');
        return;
      }
      savePicture(buffer, imageObj, context);
    });
  });
}

// 保存照片到相册
async function savePicture(buffer: ArrayBuffer, img: image.Image, context: Context): Promise<void> {
  let accessHelper: photoAccessHelper.PhotoAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
  let options: photoAccessHelper.CreateOptions = {
    title: Date.now().toString()
  };
  let photoUri: string = await accessHelper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg', options);
  // 需要ohos.permission.READ_IMAGEVIDEO和ohos.permission.WRITE_IMAGEVIDEO权限
  let file: fileIo.File = fileIo.openSync(photoUri, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
  await fileIo.write(file.fd, buffer);
  fileIo.closeSync(file);
  img.release();
}

// 调用回调函数
setPhotoOutputCb(photoOutput, context);
```

### 步骤6：创建会话并配置(关键：设置HDR色彩空间)

**实现代码**：
```typescript
// 创建拍照会话
let photoSession: camera.PhotoSession | undefined = undefined;
try {
  photoSession = cameraManager.createSession(camera.SceneMode.NORMAL_PHOTO) as camera.PhotoSession;
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to create the session instance. errorCode = ' + err.code);
}
if (photoSession === undefined) {
  return;
}

// 监听session错误信息
photoSession.on('error', (error: BusinessError) => {
  console.error(`Capture session error code: ${error.code}`);
});

// 开始配置会话
try {
  photoSession.beginConfig();
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to beginConfig. errorCode = ' + err.code);
}

// 向会话中添加相机输入流
try {
  photoSession.addInput(cameraInput);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to addInput. errorCode = ' + err.code);
}

// 向会话中添加预览输出流
try {
  photoSession.addOutput(previewOutput);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to addOutput(previewOutput). errorCode = ' + err.code);
}

// 向会话中添加拍照输出流
try {
  photoSession.addOutput(photoOutput);
} catch (error) {
  let err = error as BusinessError;
  console.error('Failed to addOutput(photoOutput). errorCode = ' + err.code);
}

// 设置HDR色彩空间(关键步骤)
setColorSpaceBeforeCommitConfig(photoSession, true);
```

### 步骤7：查询和设置色彩空间(核心功能)

**实现代码**：
```typescript
// 查询支持的色彩空间
function getSupportedColorSpaces(session: camera.PhotoSession): Array<colorSpaceManager.ColorSpace> {
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = [];
  try {
    colorSpaces = session.getSupportedColorSpaces();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`The getSupportedColorSpaces call failed. error code: ${err.code}`);
  }
  return colorSpaces;
}

// 设置色彩空间(HDR或SDR)
function setColorSpaceBeforeCommitConfig(session: camera.PhotoSession, isHdr: boolean): void {
  // HDR使用DISPLAY_P3，SDR使用SRGB
  let colorSpace: colorSpaceManager.ColorSpace = isHdr 
    ? colorSpaceManager.ColorSpace.DISPLAY_P3 
    : colorSpaceManager.ColorSpace.SRGB;
  
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = getSupportedColorSpaces(session);
  let isSupportedColorSpaces = colorSpaces.indexOf(colorSpace) >= 0;
  
  if (isSupportedColorSpaces) {
    console.info(`setColorSpace: ${colorSpace}`);
    session.setColorSpace(colorSpace);
    let activeColorSpace: colorSpaceManager.ColorSpace = session.getActiveColorSpace();
    console.info(`activeColorSpace: ${activeColorSpace}`);
  } else {
    console.info(`colorSpace: ${colorSpace} is not support`);
    // 降级处理：使用默认色彩空间
  }
}
```

### 步骤8：提交会话配置并启动会话

**实现代码**：
```typescript
// 提交会话配置
await photoSession.commitConfig();

// 启动会话
await photoSession.start().then(() => {
  console.info('Promise returned to indicate the session start success.');
});
```

### 步骤9：执行拍照

**实现代码**：
```typescript
let photoCaptureSetting: camera.PhotoCaptureSetting = {
  quality: camera.QualityLevel.QUALITY_LEVEL_HIGH, // 设置图片质量高
  rotation: camera.ImageRotation.ROTATION_0 // 设置图片旋转角度0
}

// 使用当前拍照设置进行拍照
photoOutput.capture(photoCaptureSetting, (err: BusinessError) => {
  if (err) {
    console.error(`Failed to capture the photo ${err.message}`);
    return;
  }
  console.info('Callback invoked to indicate the photo capture request success.');
});
```

### 步骤10：释放资源

**实现代码**：
```typescript
// 需要在拍照结束之后调用以下关闭摄像头和释放会话流程
// 停止当前会话
await photoSession.stop();

// 释放相机输入流
await cameraInput.close();

// 释放预览输出流
await previewOutput.release();

// 释放拍照输出流
await photoOutput.release();

// 释放会话
await photoSession.release();

// 会话置空
photoSession = undefined;
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400101 | 参数缺失或参数类型错误 | 检查传入的参数类型和值是否正确 |
| 7400102 | 色彩空间与格式不匹配 | 拍照模式下使用DISPLAY_P3或SRGB，录像模式下需匹配CameraFormat和ColorSpace |
| 7400103 | 会话未配置 | 先调用beginConfig和commitConfig配置会话 |
| 7400104 | 会话未运行 | 先调用start启动会话 |
| 7400201 | 相机服务严重错误 | 检查相机设备状态，重启应用或设备 |

**错误码详细说明**：

**7400101 - 参数缺失或参数类型错误**
- 原因：传入参数无效，值不在边界范围内
- 解决：根据接口文档传入正确参数

**7400102 - 色彩空间与格式不匹配**
- 原因：ColorSpace与CameraFormat不匹配
- 解决：拍照模式使用DISPLAY_P3(SDR)或SRGB(HDR)，录像模式需按表格配置

**7400103 - 会话未配置**
- 原因：未调用beginConfig或commitConfig
- 解决：先配置会话再执行其他操作

**7400104 - 会话未运行**
- 原因：未调用start启动会话
- 解决：先启动会话再执行capture

**7400201 - 相机服务严重错误**
- 原因：相机服务异常
- 解决：检查相机设备，重启应用或设备

## 编译和修复问题

### 依赖声明

**oh-package.json5**：
```json
{
  "dependencies": {
    "@kit.CameraKit": "latest",
    "@kit.ArkGraphics2D": "latest",
    "@kit.ImageKit": "latest",
    "@kit.CoreFileKit": "latest",
    "@kit.MediaLibraryKit": "latest",
    "@kit.BasicServicesKit": "latest"
  }
}
```

### 权限配置

**module.json5**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_IMAGEVIDEO",
        "reason": "保存照片到相册需要读取权限"
      },
      {
        "name": "ohos.permission.WRITE_IMAGEVIDEO",
        "reason": "保存照片到相册需要写入权限"
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS API version 12+ (setColorSpace/getActiveColorSpace/getSupportedColorSpaces)
- HarmonyOS API version 19+ (元服务支持)
- 设备必须有可用的相机设备
- 设备必须支持DISPLAY_P3色彩空间(用于HDR)

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.CameraKit' or its corresponding type declarations.
```
**解决方法**：确保HarmonyOS SDK版本≥API 12，检查oh-package.json5依赖配置

**问题2：ColorSpace类型未定义**
```
Cannot find name 'colorSpaceManager'.
```
**解决方法**：导入@kit.ArkGraphics2D模块：`import { colorSpaceManager } from '@kit.ArkGraphics2D';`

**问题3：PhotoSession类型错误**
```
Property 'setColorSpace' does not exist on type 'PhotoSession'.
```
**解决方法**：确保API version ≥ 12，setColorSpace从API 12开始支持

**问题4：权限缺失导致保存失败**
```
Failed to createAsset, permission denied.
```
**解决方法**：在module.json5中配置ohos.permission.READ_IMAGEVIDEO和ohos.permission.WRITE_IMAGEVIDEO权限

## 常见问题与解决方法

### Q1：设备不支持DISPLAY_P3色彩空间
**原因**：设备硬件不支持HDR或P3广色域
**解决方法**：
- 先调用getSupportedColorSpaces查询支持的色彩空间
- 如果不支持DISPLAY_P3，降级使用SRGB实现SDR拍照
- 提示用户设备不支持HDR功能

### Q2：色彩空间设置失败
**原因**：色彩空间设置时机错误或不支持
**解决方法**：
- 必须在addOutput之后、commitConfig之前调用setColorSpace
- 先查询支持的色彩空间，确认设备支持DISPLAY_P3
- 错误码7400102表示色彩空间与格式不匹配，检查配置

### Q3：拍照无法保存到相册
**原因**：缺少存储权限或存储空间不足
**解决方法**：
- 检查module.json5是否配置READ_IMAGEVIDEO和WRITE_IMAGEVIDEO权限
- 运行时动态申请权限
- 检查设备存储空间是否充足

### Q4：会话启动失败
**原因**：会话配置不完整或相机设备异常
**解决方法**：
- 确保完整执行beginConfig -> addInput -> addOutput -> setColorSpace -> commitConfig流程
- 监听cameraInput和photoSession的error事件
- 检查相机设备是否被其他应用占用

### Q5：拍照完成后预览异常
**原因**：资源释放时机错误
**解决方法**：
- 确保拍照完成后再释放资源
- 不要在capture回调未触发时释放会话
- 按照stop -> close -> release顺序释放资源

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "function": "HDR Vivid相机拍照",
  "colorSpace": "DISPLAY_P3",
  "photoSaved": true,
  "photoUri": "file://...",
  "apiUsed": [
    "camera.getCameraManager",
    "cameraManager.getSupportedCameras",
    "cameraManager.createCameraInput",
    "cameraManager.getSupportedSceneModes",
    "cameraManager.getSupportedOutputCapability",
    "cameraManager.createPreviewOutput",
    "cameraManager.createPhotoOutput",
    "cameraManager.createSession",
    "photoSession.getSupportedColorSpaces",
    "photoSession.setColorSpace",
    "photoSession.getActiveColorSpace",
    "photoSession.beginConfig",
    "photoSession.addInput",
    "photoSession.addOutput",
    "photoSession.commitConfig",
    "photoSession.start",
    "photoOutput.capture",
    "photoAccessHelper.createAsset",
    "fileIo.write"
  ],
  "deviceSupport": {
    "hdrSupport": true,
    "colorSpaces": ["SRGB", "DISPLAY_P3"]
  }
}
```

## 参考文档

- [HDR Vivid相机拍照开发指南](references/camera-hdr-shooting.md)
- [相机开发指导(ArkTS)](references/camera-device-management.md)
- [设备输入(ArkTS)](references/camera-device-input.md)
- [会话管理(ArkTS)](references/camera-session-management.md)
- [拍照(ArkTS)](references/camera-shooting.md)
- [ColorManagement接口](references/arkts-apis-camera-colormanagement.md)
- [PhotoSession接口](references/arkts-apis-camera-photosession.md)
- [PhotoOutput接口](references/arkts-apis-camera-photooutput.md)
- [Camera错误码](references/errorcode-camera.md)

## 完整示例代码

- [ArkTS完整示例](assets/hdr_shooting_example.ets) - 包含完整的HDR拍照流程
- [配置文件示例](assets/module.json5) - 权限配置示例
