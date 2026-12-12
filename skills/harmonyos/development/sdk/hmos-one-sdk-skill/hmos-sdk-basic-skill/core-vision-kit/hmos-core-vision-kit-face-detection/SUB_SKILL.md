---
name: hmos-core-vision-kit-face-detection
description: 检测图片中的人脸并返回人脸矩形框坐标、五官位置、人脸朝向和置信度，支持RGBA_8888格式PixelMap输入，仅适用于Stage模型和中国境内设备，适用于相册管理、照片美化、人脸聚类等场景
---

# 人脸检测技能

## 功能描述

本技能基于 HarmonyOS Core Vision Kit 的 faceDetector 模块，实现图片中人脸的检测功能。通过调用 `faceDetector.detect()` 接口，对输入的 PixelMap 图片进行人脸检测，返回人脸矩形框坐标（left/top/width/height）、人脸五官位置（左右眼中心、鼻子、左右嘴角）、人脸朝向（pitch/roll/yaw）和人脸置信度（probability）。检测结果按人脸框大小排序。

可选支持人脸遮挡检测功能（从 API 5.0.2(14) 开始），通过在初始化时传入 `FaceRecognitionConfiguration` 配置开启。

**核心能力**：
- 人脸数量检测
- 人脸矩形框定位（坐标+宽高）
- 人脸五官关键点定位（5个点：左眼中心、右眼中心、鼻子、左嘴角、右嘴角）
- 人脸朝向估计（pitch/roll/yaw，取值范围[-180,180]）
- 人脸置信度评估（0~1浮点数）
- 人脸遮挡检测（可选，API 5.0.2(14)+）

**API 版本**：5.0.0(12) 起支持，元服务从 5.0.2(14) 起支持

## 使用场景

### 触发词
- "人脸检测"
- "检测人脸"
- "face detection"
- "识别图片中的人脸"
- "人脸定位"
- "人脸位置"
- "人脸特征点"
- "人脸朝向"
- "美颜前置检测"
- "人脸聚类"

### 能做
- 检测单张图片中的多个人脸，返回每个人脸的矩形框、五官位置、朝向和置信度
- 通过图库选择图片并转换为 PixelMap 后进行人脸检测
- 可选开启人脸遮挡检测，判断人脸是否被遮挡
- 在组件生命周期中自动初始化和释放人脸检测服务

### 绝不做
- 不支持视频流中的人脸检测（视频人脸检测请使用 Vision Kit 的活体检测）
- 不支持实时人脸检测（接口调用耗时较久，不适合实时场景）
- 不支持人脸比对/识别（人脸比对请使用 faceComparator）
- 不支持在模拟器上运行
- 不支持在中国境外（香港特别行政区、澳门特别行政区、中国台湾除外）使用
- 不支持非 Stage 模型应用
- 不支持并发调用同一特性（同一进程同一时间多次调用返回系统繁忙错误）

### 补充
- 输入图片像素格式必须为 RGBA_8888
- 输入图片尺寸约束：224px < 高度 < 15210px，100px < 宽度 < 10000px，高宽比建议 10:1 以下
- 建议输入图片成像质量为 720p 以上
- 同一进程内只要有人脸检测服务开启了遮挡检测，在未 release 期间该进程内其他所有人脸检测服务都等同于开启了遮挡检测
- 设备支持：Phone、Tablet、PC/2in1

## 调用规范和规则

### 输入约束
- 图片格式：JPEG、JPG、PNG（通过 ImageSource 解码为 PixelMap）
- 像素格式：必须为 RGBA_8888
- 图片尺寸：224px < 高度 < 15210px，100px < 宽度 < 10000px
- 高宽比例：建议 10:1 以下（高度小于宽度的10倍）
- 成像质量：建议 720p 以上
- 图片数量：单次检测一张图片
- PixelMap 内存：最大 128MiB

### 执行约束
- 最大耗时：接口调用可能较久，需设置合理超时
- 并发限制：同一进程不支持并发调用同一特性
- 调用顺序：必须先调用 init() 初始化，再调用 detect() 检测，最后调用 release() 释放
- 资源管理：PixelMap 和 ImageSource 使用完毕后必须主动 release
- 文件管理：fileIo 打开的文件描述符使用完毕后必须 close

### 内容约束
- 禁止使用 eval、exec 等高危函数
- 禁止在非 Stage 模型中使用
- 禁止在模拟器上运行
- 禁止跳过 init() 直接调用 detect()
- 禁止在 detect() 未完成时调用 release()

### 降级约束
- 初始化失败：提示用户稍后重试，检查设备是否支持
- 检测超时（错误码200）：过一段时间重试，设置合理重试间隔
- 服务异常（错误码1008800002）：建议重启设备
- 图片格式不支持：提示用户选择 JPEG/PNG 格式图片
- 图片尺寸不符合要求：提示用户选择合适尺寸的图片
- 未检测到人脸：返回提示信息，建议用户选择包含人脸的图片

## 调用流程和步骤

### 步骤1：导入必要模块并初始化

**前置校验**：
1. 确认应用为 Stage 模型
2. 确认运行设备为 Phone/Tablet/PC（非模拟器）
3. 确认 API 版本 ≥ 5.0.0(12)

**导入模块**：
```typescript
import { faceDetector } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
```

**初始化人脸检测服务**：
```typescript
async function initFaceDetector(): Promise<boolean> {
  const initResult = await faceDetector.init();
  hilog.info(0x0000, 'faceDetectorSample', `Face detector initialization result:${initResult}`);
  return initResult;
}
```

**可选：初始化带人脸遮挡检测的服务**（API 5.0.2(14)+）：
```typescript
async function initFaceDetectorWithBlock(): Promise<boolean> {
  let config: faceDetector.FaceRecognitionConfiguration = {
    faceBlock: true
  };
  const initResult = await faceDetector.init(config);
  hilog.info(0x0000, 'faceDetectorSample', `Face detector init with block config: ${initResult}`);
  return initResult;
}
```

### 步骤2：选择图片并转换为 PixelMap

**通过图库选择图片**：
```typescript
private async openPhoto(): Promise<string> {
  return new Promise<string>((resolve) => {
    let photoPicker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
    photoPicker.select({
      MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
      maxSelectNumber: 1
    }).then(res => {
      resolve(res.photoUris[0]);
    }).catch((err: BusinessError) => {
      hilog.error(0x0000, 'faceDetectorSample', `Failed to get photo uri. code: ${err.code}, message: ${err.message}`);
      resolve('');
    });
  });
}
```

**将 URI 转换为 PixelMap**：
```typescript
private async loadImageToPixelMap(uri: string): Promise<image.PixelMap | undefined> {
  let fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
  let imageSource: image.ImageSource = image.createImageSource(fileSource.fd);
  let pixelMap = await imageSource.createPixelMap();
  await fileIo.close(fileSource);
  return pixelMap;
}
```

### 步骤3：调用人脸检测接口

**构造 VisionInfo 并调用 detect**：
```typescript
async function detectFaces(pixelMap: image.PixelMap): Promise<faceDetector.Face[]> {
  let visionInfo: faceDetector.VisionInfo = {
    pixelMap: pixelMap
  };
  try {
    let data: faceDetector.Face[] = await faceDetector.detect(visionInfo);
    if (data.length === 0) {
      hilog.info(0x0000, 'faceDetectorSample', 'No face is detected in the image.');
    } else {
      let faceString = JSON.stringify(data);
      hilog.info(0x0000, 'faceDetectorSample', `Detected ${data.length} faces: ${faceString}`);
    }
    return data;
  } catch (error) {
    let businessError = error as BusinessError;
    hilog.error(0x0000, 'faceDetectorSample', `Face detection failed. Code: ${businessError.code}, message: ${businessError.message}`);
    throw businessError;
  }
}
```

### 步骤4：处理检测结果

**解析检测结果**：
```typescript
function processDetectionResult(faces: faceDetector.Face[]): string {
  if (faces.length === 0) {
    return 'No face is detected in the image. Select an image that contains a face.';
  }
  let results: string[] = [];
  for (let i = 0; i < faces.length; i++) {
    let face = faces[i];
    let faceInfo = `Face ${i + 1}: ` +
      `rect(${face.rect.left}, ${face.rect.top}, ${face.rect.width}x${face.rect.height}), ` +
      `probability=${face.probability.toFixed(2)}, ` +
      `pose(yaw=${face.pose.yaw}, pitch=${face.pose.pitch}, roll=${face.pose.roll}), ` +
      `points=${face.points.length}`;
    if (face.block !== undefined) {
      faceInfo += `, block=${face.block}`;
    }
    results.push(faceInfo);
  }
  return results.join('\n');
}
```

### 步骤5：错误处理

```typescript
try {
  let faces = await detectFaces(pixelMap);
  let resultText = processDetectionResult(faces);
  hilog.info(0x0000, 'faceDetectorSample', resultText);
} catch (error) {
  let businessError = error as BusinessError;
  switch (businessError.code) {
    case 200:
      hilog.error(0x0000, 'faceDetectorSample', 'Detection timed out, please try again later.');
      break;
    case 401:
      hilog.error(0x0000, 'faceDetectorSample', 'Parameter check failed. Ensure the image is valid.');
      break;
    case 1008800001:
      hilog.error(0x0000, 'faceDetectorSample', 'Failed to run face detector, please try again.');
      break;
    case 1008800002:
      hilog.error(0x0000, 'faceDetectorSample', 'Face detector service is abnormal. Restart device recommended.');
      break;
    default:
      hilog.error(0x0000, 'faceDetectorSample', `Unknown error: ${businessError.code}, ${businessError.message}`);
  }
}
```

### 步骤6：降级处理

```typescript
async function detectFacesWithFallback(pixelMap: image.PixelMap): Promise<faceDetector.Face[]> {
  try {
    return await detectFaces(pixelMap);
  } catch (error) {
    let businessError = error as BusinessError;
    if (businessError.code === 200) {
      hilog.warn(0x0000, 'faceDetectorSample', 'Retrying face detection after timeout...');
      await new Promise(resolve => setTimeout(resolve, 2000));
      return await detectFaces(pixelMap);
    }
    throw businessError;
  }
}
```

### 步骤7：释放资源

```typescript
async function releaseFaceDetector(): Promise<void> {
  await faceDetector.release();
  hilog.info(0x0000, 'faceDetectorSample', 'Face detector released successfully');
}
```

**释放 PixelMap 和 ImageSource**：
```typescript
async function releaseImageResources(pixelMap: image.PixelMap | undefined, imageSource: image.ImageSource | undefined): Promise<void> {
  if (pixelMap) {
    await pixelMap.release();
  }
  if (imageSource) {
    await imageSource.release();
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 200 | 运行超时，当前存在大量请求无法及时处理 | 过一段时间重试，做好相关逻辑判断 |
| 401 | 参数错误，输入图片类型错误或参数值错误 | 确保输入的图片类型正确并且参数值无误，图片符合约束要求 |
| 1008800001 | 人脸检测运行失败，输入不符合要求或服务异常 | 过一段时间重试，做好相关逻辑判断 |
| 1008800002 | 人脸检测服务异常 | 建议重启设备重试 |

详细错误码说明请参见 [Core Vision Kit 错误码](references/core-vision-errorcode.md)。

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {},
  "devDependencies": {}
}
```

**模块依赖**（通过 @kit 隐式导入，无需 ohpm 安装）：
- `@kit.CoreVisionKit` - faceDetector 人脸检测模块
- `@kit.ImageKit` - image 图片处理模块
- `@kit.PerformanceAnalysisKit` - hilog 日志模块
- `@kit.BasicServicesKit` - BusinessError 错误类型
- `@kit.CoreFileKit` - fileIo 文件操作模块
- `@kit.MediaLibraryKit` - photoAccessHelper 图库访问模块

### 环境要求
- HarmonyOS API：≥ 5.0.0(12)
- 模型约束：仅 Stage 模型
- 设备支持：Phone、Tablet、PC/2in1
- 地区限制：仅中国境内（香港特别行政区、澳门特别行政区、中国台湾除外）
- 模拟器：不支持

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.CoreVisionKit'
```
**解决方法**：确保 DevEco Studio 版本支持 API 5.0.0(12)+，检查 `build-profile.json5` 中的 `compatibleSdkVersion` 配置。

**问题2：faceDetector 类型未定义**
```
Error: Property 'faceDetector' does not exist on type 'typeof import("@kit.CoreVisionKit")'
```
**解决方法**：确认 SDK 版本 ≥ 5.0.0(12)，清理项目缓存后重新 sync。

**问题3：PixelMap 类型不匹配**
```
Error: Type 'PixelMap' is not assignable to type 'image.PixelMap'
```
**解决方法**：确保使用 `image.PixelMap` 类型而非全局 `PixelMap` 类型，在声明变量时明确类型。

## 常见问题与解决方法

### Q1：初始化返回 false
**原因**：设备不支持、系统服务异常或 API 版本不满足要求
**解决方法**：
- 检查设备是否为 Phone/Tablet/PC
- 确认不在模拟器上运行
- 确认 API 版本 ≥ 5.0.0(12)
- 检查系统服务是否正常

### Q2：检测返回空数组（未检测到人脸）
**原因**：图片中无人脸、人脸过小、图片质量差或角度过大
**解决方法**：
- 确认图片中包含清晰的人脸
- 确保人脸占比适中（不要太小）
- 建议图片成像质量 720p 以上
- 图片尺寸满足约束：224px < 高度 < 15210px，100px < 宽度 < 10000px

### Q3：检测超时（错误码200）
**原因**：系统负载高，大量请求无法及时处理
**解决方法**：
- 等待一段时间后重试
- 避免频繁调用检测接口
- 添加重试逻辑和超时处理

### Q4：服务异常（错误码1008800002）
**原因**：人脸检测系统服务异常
**解决方法**：
- 建议用户重启设备
- 检查系统更新

### Q5：参数错误（错误码401）
**原因**：输入图片类型错误、PixelMap 已释放或参数值不正确
**解决方法**：
- 确保 PixelMap 格式为 RGBA_8888
- 确保 PixelMap 未被释放
- 检查图片尺寸是否在约束范围内
- 确保 VisionInfo 对象的 pixelMap 属性正确赋值

### Q6：内存泄漏
**原因**：未及时释放 PixelMap、ImageSource 或 faceDetector 资源
**解决方法**：
- 在 `aboutToDisappear` 中调用 `faceDetector.release()`
- PixelMap 使用完毕后调用 `pixelMap.release()`
- ImageSource 使用完毕后调用 `imageSource.release()`
- fileIo 打开的文件使用完毕后调用 `fileIo.close()`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "faceCount": 0,
  "faces": [
    {
      "rect": {"left": 0, "top": 0, "width": 0, "height": 0},
      "probability": 0.0,
      "pose": {"yaw": 0, "pitch": 0, "roll": 0},
      "points": [{"x": 0, "y": 0}],
      "block": -1
    }
  ],
  "apiUsed": [
    "faceDetector.init",
    "faceDetector.detect",
    "faceDetector.release"
  ],
  "errorCode": null,
  "errorMessage": null
}
```

## 参考文档

- [人脸检测开发指南](references/core-vision-face-detector-guide.md)
- [faceDetector API 参考](references/facedetector-api-reference.md)
- [Core Vision Kit 简介与约束](references/core-vision-introduction.md)
- [Core Vision Kit 错误码](references/core-vision-errorcode.md)
- [PixelMap API 参考](references/arkts-apis-image-pixelmap.md)
- [ImageSource API 参考](references/arkts-apis-image-imagesource.md)

## 完整示例代码

- [ArkTS 完整示例](assets/FaceDetectorExample.ets)
