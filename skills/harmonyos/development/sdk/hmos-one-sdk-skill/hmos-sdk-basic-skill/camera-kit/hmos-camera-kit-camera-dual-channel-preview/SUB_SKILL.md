---
name: hmos-camera-kit-camera-dual-channel-preview
description: 实现相机双路预览功能，一路用于图像处理，一路用于屏幕显示，不支持动态添加流需释放ImageBuffer，适用于实时图像处理、人脸识别、图像分析场景
---

# 双路预览(ArkTS)技能

## 功能描述

本技能用于实现HarmonyOS相机应用的双路预览功能。通过ImageReceiver和XComponent分别创建两路独立的预览流：第一路预览流通过ImageReceiver接收图像数据用于实时图像处理（如人脸识别、图像分析等），第二路预览流通过XComponent组件直接在屏幕上显示相机画面。双路预览架构可同时满足图像处理和画面显示的需求，提升处理效率。

### 核心特性

- **双流并行**：支持同时创建两路独立的预览流，互不干扰
- **实时处理**：第一路预览流通过ImageReceiver实时获取每帧图像数据进行处理
- **画面显示**：第二路预览流通过XComponent直接渲染显示相机画面
- **格式转换**：支持多种图像格式（JPEG、NV21、YCBCR_P010、YCRCB_P010）与PixelMap格式转换
- **旋转适配**：自动处理前置/后置摄像头的画面旋转和镜像翻转

## 使用场景

### 触发词
- "双路预览"
- "相机双流预览"
- "同时预览和处理"
- "实时图像处理预览"
- "ImageReceiver预览"

### 能做
- 创建两路独立的相机预览流
- 第一路预览流用于实时图像处理（人脸识别、二维码扫描、图像分析等）
- 第二路预览流用于屏幕显示相机画面
- 处理图像数据并转换为PixelMap格式
- 自动适配前置/后置摄像头的旋转和镜像
- 处理图像stride数据确保数据正确性

### 绝不做
- 不支持动态添加流（必须在session.stop后才能调用addOutput）
- 不支持三路及以上预览流
- 不直接进行图像识别或分析算法处理（仅提供图像数据）
- 不负责相机会话的创建和管理（需要调用者管理）

### 补充
- 应用需先申请相机相关权限（ohos.permission.CAMERA等）
- ImageReceiver获取的图像Buffer必须及时释放，确保Surface的BufferQueue正常轮转
- 第一路预览流图像处理完成后需要调用image.release()释放资源
- 需要处理图像宽度和行距不一致的情况（stride处理）
- 不同设备支持的预览输出流格式和尺寸有差异，需通过getSupportedOutputCapability查询

## 调用规范和规则

### 输入约束
- 预览流分辨率：需查询设备支持的previewProfile，建议使用1920x1080或1280x720
- 图像格式：JPEG、NV21、YCBCR_P010、YCRCB_P010
- ImageReceiver容量：建议设置为8（capacity参数）
- XComponent类型：必须使用XComponentType.SURFACE

### 执行约束
- 最大预览流数量：2路
- 图像处理耗时：建议单帧处理时间不超过33ms（30fps）
- 内存管理：Image对象使用完毕后必须调用release()释放
- Buffer释放：处理完图像数据后必须释放对应Buffer

### 内容约束
- 禁止在imageArrival回调中执行耗时操作阻塞相机流水线
- 禁止忘记释放Image和Buffer导致BufferQueue阻塞
- 禁止使用不支持的图像格式创建预览流
- 禁止动态添加第三路预览流

### 降级约束
- 不支持双路预览设备：降级为单路预览+定时截图方案
- 图像处理性能不足：降低预览分辨率或帧率
- 内存不足：减少ImageReceiver的capacity或降低图像分辨率
- 设备不支持指定格式：使用getSupportedOutputCapability查询并选择支持的格式

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查是否已申请相机权限（ohos.permission.CAMERA）
2. 检查相机设备是否可用
3. 查询设备支持的预览输出能力

**参数准备**：
```typescript
import { image } from '@kit.ImageKit';
import { camera } from '@kit.CameraKit';
import { display } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

interface DualPreviewConfig {
  size: camera.Size;              // 预览分辨率
  format: camera.CameraFormat;    // 图像格式
  cameraDevice: camera.CameraDevice; // 相机设备
  cameraManager: camera.CameraManager; // 相机管理器
  sceneMode: camera.SceneMode;    // 场景模式
}
```

### 步骤2：创建第一路预览流（图像处理流）

**通过ImageReceiver创建第一路预览流**：
```typescript
// 2.1 创建ImageReceiver对象
async createImageReceiverPreview(size: camera.Size, format: number = image.ImageFormat.JPEG, capacity: number = 8): Promise<string> {
  try {
    // 创建ImageReceiver实例
    const receiver = image.createImageReceiver(size, format, capacity);
    
    // 获取SurfaceId用于创建预览输出流
    const surfaceId = await receiver.getReceivingSurfaceId();
    
    // 注册图像到达监听
    this.registerImageArrivalListener(receiver);
    
    console.info(`ImageReceiver created successfully, surfaceId: ${surfaceId}`);
    return surfaceId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create ImageReceiver: code ${err.code}, message: ${err.message}`);
    throw error;
  }
}

// 2.2 注册图像到达监听
registerImageArrivalListener(receiver: image.ImageReceiver): void {
  receiver.on('imageArrival', () => {
    console.info('Image arrival event triggered');
    
    // 读取最新图像
    receiver.readNextImage((err: BusinessError, nextImage: image.Image) => {
      if (err || nextImage === undefined) {
        console.error('Failed to read next image');
        return;
      }
      
      // 获取图像组件
      nextImage.getComponent(image.ComponentType.JPEG, async (err: BusinessError, imgComponent: image.Component) => {
        if (err || imgComponent === undefined) {
          console.error('Failed to get image component');
          nextImage.release();
          return;
        }
        
        if (imgComponent.byteBuffer) {
          // 处理图像数据
          await this.processImageData(imgComponent, nextImage.size);
        } else {
          console.error('Image byteBuffer is null');
        }
        
        // 释放Image资源
        nextImage.release().then(() => {
          console.info('Image released successfully');
        }).catch((error: BusinessError) => {
          console.error(`Failed to release image: ${error.code}, ${error.message}`);
        });
      });
    });
  });
}
```

### 步骤3：处理图像数据并转换格式

**处理stride数据并创建PixelMap**：
```typescript
// 3.1 处理stride数据
async processImageData(imgComponent: image.Component, imageSize: image.Size): Promise<void> {
  try {
    const width = imageSize.width;
    const height = imageSize.height;
    const stride = imgComponent.rowStride;
    
    console.info(`Processing image: width=${width}, height=${height}, stride=${stride}`);
    
    // 方式一：处理stride不一致的情况
    const pixelMap = await this.createPixelMapWithStride(imgComponent, width, height, stride);
    
    // 进行图像处理（如人脸识别、二维码扫描等）
    // await this.performImageProcessing(pixelMap);
    
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to process image data: ${err.code}, ${err.message}`);
  }
}

// 3.2 创建PixelMap（处理stride）
async createPixelMapWithStride(imgComponent: image.Component, width: number, height: number, stride: number): Promise<image.PixelMap> {
  // 如果stride和width一致，直接创建PixelMap
  if (stride === width) {
    return await image.createPixelMap(imgComponent.byteBuffer, {
      size: { height: height, width: width },
      srcPixelFormat: image.PixelMapFormat.NV21,
    });
  }
  
  // 如果stride和width不一致，去除多余的stride数据
  const dstBufferSize = width * height * 1.5;
  const dstArr = new Uint8Array(dstBufferSize);
  
  for (let j = 0; j < height * 1.5; j++) {
    const srcBuf = new Uint8Array(imgComponent.byteBuffer, j * stride, width);
    dstArr.set(srcBuf, j * width);
  }
  
  return await image.createPixelMap(dstArr.buffer, {
    size: { height: height, width: width },
    srcPixelFormat: image.PixelMapFormat.NV21,
  });
}

// 3.3 或者使用cropSync方法处理stride
async createPixelMapWithCrop(imgComponent: image.Component, width: number, height: number, stride: number): Promise<image.PixelMap> {
  // 创建时width传入stride的值
  const pixelMap = await image.createPixelMap(imgComponent.byteBuffer, {
    size: { height: height, width: stride },
    srcPixelFormat: image.PixelMapFormat.NV21
  });
  
  // 裁剪多余的像素
  pixelMap.cropSync({ size: { width: width, height: height }, x: 0, y: 0 });
  
  return pixelMap;
}
```

### 步骤4：创建第二路预览流（显示流）

**通过XComponent创建第二路预览流**：
```typescript
// 4.1 XComponent组件定义
@Component
struct CameraPreview {
  @State surfaceId: string = '';
  private xComponentController: XComponentController = new XComponentController();
  private previewSize: camera.Size = { width: 1920, height: 1080 };
  
  build() {
    Column() {
      XComponent({
        type: XComponentType.SURFACE,
        controller: this.xComponentController
      })
        .size({ height: '100%', width: '100%' })
        .onLoad(async () => {
          // 获取XComponent的SurfaceId
          this.surfaceId = this.xComponentController.getXComponentSurfaceId();
          console.info(`XComponent surfaceId: ${this.surfaceId}`);
          
          // 设置预览尺寸
          this.setPreviewSize();
          
          // 设置Surface旋转锁定
          this.xComponentController.setXComponentSurfaceRotation({ lock: true });
        })
    }
  }
  
  setPreviewSize(): void {
    // 根据设备支持的预览尺寸设置
    console.info(`Preview size set to: ${this.previewSize.width}x${this.previewSize.height}`);
  }
}
```

### 步骤5：配置相机会话并启动预览

**创建预览输出并配置会话**：
```typescript
// 5.1 创建预览输出
async createPreviewOutputs(config: DualPreviewConfig): Promise<camera.PreviewOutput[]> {
  const previewOutputs: camera.PreviewOutput[] = [];
  
  try {
    // 查询设备支持的输出能力
    const cameraOutputCap = config.cameraManager.getSupportedOutputCapability(
      config.cameraDevice,
      config.sceneMode
    );
    
    // 查找匹配的previewProfile
    const displayRatio = config.size.width / config.size.height;
    const profileWidth = config.size.width;
    
    const previewProfile = cameraOutputCap.previewProfiles
      .sort((a, b) => Math.abs(a.size.width - profileWidth) - Math.abs(b.size.width - profileWidth))
      .find(pf => {
        const pfDisplayRatio = pf.size.width / pf.size.height;
        return pf.format === config.format &&
          Math.abs(pfDisplayRatio - displayRatio) <= 0.01; // PROFILE_DIFFERENCE
      });
    
    if (!previewProfile) {
      console.error('Failed to get supported preview profile');
      throw new Error('Unsupported preview profile');
    }
    
    console.info(`Selected preview profile: ${previewProfile.size.width}x${previewProfile.size.height}, format: ${previewProfile.format}`);
    
    // 创建第一路预览输出（ImageReceiver）
    const surfaceId1 = await this.createImageReceiverPreview(previewProfile.size);
    const previewOutput1 = config.cameraManager.createPreviewOutput(previewProfile, surfaceId1);
    previewOutputs.push(previewOutput1);
    
    // 创建第二路预览输出（XComponent）
    // 注意：XComponent的surfaceId需要从XComponentController获取
    // const previewOutput2 = config.cameraManager.createPreviewOutput(previewProfile, surfaceId2);
    // previewOutputs.push(previewOutput2);
    
    return previewOutputs;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create preview outputs: ${err.code}, ${err.message}`);
    throw error;
  }
}

// 5.2 配置相机会话
async configureCameraSession(
  cameraManager: camera.CameraManager,
  cameraDevice: camera.CameraDevice,
  previewOutputs: camera.PreviewOutput[]
): Promise<camera.PhotoSession> {
  let photoSession: camera.PhotoSession | undefined;
  
  try {
    // 创建CameraInput
    const cameraInput = cameraManager.createCameraInput(cameraDevice);
    
    // 创建PhotoSession
    photoSession = cameraManager.createSession(camera.SceneMode.NORMAL_PHOTO) as camera.PhotoSession;
    
    // 开始配置
    photoSession.beginConfig();
    
    // 添加输入
    photoSession.addInput(cameraInput);
    
    // 添加预览输出
    for (const previewOutput of previewOutputs) {
      photoSession.addOutput(previewOutput);
    }
    
    // 提交配置
    await photoSession.commitConfig();
    
    // 启动会话
    await photoSession.start();
    
    console.info('Camera session started successfully');
    
    return photoSession;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to configure camera session: ${err.code}, ${err.message}`);
    if (photoSession) {
      await photoSession.release();
    }
    throw error;
  }
}
```

### 步骤6：处理画面旋转和镜像

**适配前置/后置摄像头**：
```typescript
// 6.1 处理画面旋转
async handleImageRotation(
  pixelMap: image.PixelMap,
  previewOutput: camera.PreviewOutput,
  cameraPosition: camera.CameraPosition
): Promise<void> {
  try {
    // 获取设备显示旋转角度
    const displayRotation = display.getDefaultDisplaySync().rotation * camera.ImageRotation.ROTATION_90;
    
    // 获取预览旋转角度
    const rotation = previewOutput.getPreviewRotation(displayRotation);
    
    if (cameraPosition === camera.CameraPosition.CAMERA_POSITION_FRONT) {
      // 前置摄像头：需要特殊处理
      if (displayRotation === 90 || displayRotation === 270) {
        await pixelMap.rotate((rotation + 180) % 360);
      } else {
        await pixelMap.rotate(rotation);
      }
      // 前置摄像头需要水平翻转
      await pixelMap.flip(true, false);
    } else {
      // 后置摄像头：直接旋转
      await pixelMap.rotate(rotation);
    }
    
    console.info(`Image rotation handled: ${rotation}°, camera position: ${cameraPosition}`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to handle image rotation: ${err.code}, ${err.message}`);
  }
}
```

### 步骤7：资源释放

**释放资源**：
```typescript
// 7.1 释放ImageReceiver
async releaseImageReceiver(receiver: image.ImageReceiver): Promise<void> {
  try {
    if (receiver) {
      await receiver.release();
      console.info('ImageReceiver released successfully');
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to release ImageReceiver: ${err.code}, ${err.message}`);
  }
}

// 7.2 释放PreviewOutput
async releasePreviewOutput(output: camera.PreviewOutput): Promise<void> {
  try {
    if (output) {
      await output.release();
      console.info('PreviewOutput released successfully');
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to release PreviewOutput: ${err.code}, ${err.message}`);
  }
}

// 7.3 释放相机会话
async releaseCameraSession(session: camera.Session): Promise<void> {
  try {
    if (session) {
      await session.stop();
      await session.release();
      console.info('Camera session released successfully');
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to release camera session: ${err.code}, ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 7400101 | 参数缺失或参数类型错误 | 检查传入参数是否完整且类型正确 |
| 7400102 | 操作不支持 | 检查当前设备是否支持该操作，使用getSupportedOutputCapability查询设备能力 |
| 7400103 | 会话配置失败 | 确保在beginConfig和commitConfig之间正确配置输入输出 |
| 7400201 | 相机服务致命错误 | 重启应用或设备，检查相机硬件是否正常 |
| 7400202 | 相机设备被禁用 | 检查相机权限是否已授予，设备相机是否可用 |
| 7400203 | 相机设备冲突 | 关闭其他正在使用相机的应用，确保相机资源独占 |
| 7400204 | 相机设备会话已配置 | 确保在beginConfig之后才能添加输入输出，避免重复配置 |
| 62980096 | ImageReceiver操作失败 | 检查ImageReceiver是否已正确创建和初始化 |
| 62980103 | 图像数据格式不支持 | 检查图像格式是否为JPEG、NV21等支持的格式 |
| 62980104 | 图像数据为空 | 检查图像Buffer是否正确获取，确认图像数据已正确传输 |

## 编译和修复问题

### 依赖声明
```json
{
  "name": "camera_dual_preview",
  "version": "1.0.0",
  "dependencies": {
    "@kit.ImageKit": "^1.0.0",
    "@kit.CameraKit": "^1.0.0",
    "@kit.ArkUI": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0"
  }
}
```

### 权限配置
在`module.json5`中配置相机权限：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.CAMERA",
        "reason": "用于相机双路预览功能"
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS API版本：10及以上
- 开发环境：DevEco Studio 3.1及以上
- 设备要求：支持双路预览的相机设备

### 常见编译问题

**问题1：ImageReceiver未正确创建**
```
Error: ImageReceiver creation failed
```
**解决方法**：
- 检查传入的size参数是否正确
- 确认format参数使用image.ImageFormat.JPEG等枚举值
- 检查capacity参数是否在合理范围（建议8）

**问题2：PreviewOutput创建失败**
```
Error: Failed to create preview output
```
**解决方法**：
- 使用getSupportedOutputCapability查询设备支持的previewProfile
- 确保surfaceId有效且不为空
- 检查previewProfile的format和size是否设备支持

**问题3：相机会话配置失败**
```
Error: Session configuration failed
```
**解决方法**：
- 确保在beginConfig和commitConfig之间配置
- 检查CameraInput是否已正确添加
- 确认所有PreviewOutput都已正确添加

**问题4：图像数据stride处理错误**
```
Error: Image distortion or incorrect display
```
**解决方法**：
- 检查图像宽度和rowStride是否一致
- 使用提供的createPixelMapWithStride方法正确处理stride数据
- 或使用cropSync方法裁剪多余像素

## 常见问题与解决方法

### Q1：ImageReceiver接收不到图像数据
**原因**：
- Surface的BufferQueue已满，未及时释放Image资源
- 未正确注册imageArrival监听
- 相机会话未正确启动

**解决方法**：
- 确保每帧图像处理完成后调用nextImage.release()释放资源
- 确认已在获取surfaceId后注册监听
- 检查相机会话是否已调用start()方法

### Q2：双路预流画面卡顿或黑屏
**原因**：
- 图像处理耗时过长阻塞相机流水线
- BufferQueue阻塞，Buffer未及时释放
- 预览分辨率过高导致性能不足

**解决方法**：
- 将图像处理放到异步线程中执行
- 确保及时释放Image和Buffer资源
- 降低预览分辨率或帧率

### Q3：前置摄像头画面方向不正确
**原因**：
- 未正确处理前置摄像头的旋转和镜像
- 显示旋转角度计算错误

**解决方法**：
- 使用提供的handleImageRotation方法处理旋转
- 前置摄像头需要额外的水平翻转操作
- 使用getPreviewRotation获取正确的旋转角度

### Q4：设备不支持指定的预览格式或分辨率
**原因**：
- 不同设备支持的预览能力有差异
- 未查询设备支持的输出能力就直接创建

**解决方法**：
- 使用getSupportedOutputCapability查询设备支持的能力
- 根据查询结果选择合适的previewProfile
- 提供降级方案，选择设备支持的格式和分辨率

### Q5：动态添加第三路预览流失败
**原因**：
- HarmonyOS不支持动态添加流
- 必须在session.stop后才能调用addOutput

**解决方法**：
- 在创建相机会话时就规划好所有需要的流
- 如需修改流配置，先调用session.stop()停止会话
- 修改完成后重新调用session.start()启动会话

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "previewStreams": {
    "imageReceiverStream": {
      "surfaceId": "string",
      "size": "1920x1080",
      "format": "JPEG",
      "isActive": true
    },
    "xcomponentStream": {
      "surfaceId": "string",
      "size": "1920x1080",
      "isActive": true
    }
  },
  "apiUsed": [
    "image.createImageReceiver",
    "image.ImageReceiver.getReceivingSurfaceId",
    "image.ImageReceiver.on('imageArrival')",
    "image.ImageReceiver.readNextImage",
    "image.Image.getComponent",
    "image.createPixelMap",
    "image.PixelMap.rotate",
    "image.PixelMap.flip",
    "camera.CameraManager.getSupportedOutputCapability",
    "camera.CameraManager.createPreviewOutput",
    "camera.PreviewOutput.getPreviewRotation",
    "XComponentController.getXComponentSurfaceId"
  ]
}
```

## 参考文档

- [双路预览开发指南](references/camera-dual-channel-preview.md)
- [PreviewOutput API参考](references/arkts-apis-camera-previewoutput.md)
- [CameraManager API参考](references/arkts-apis-camera-cameramanager.md)
- [@ohos.multimedia.camera API参考](references/arkts-apis-camera.md)

## 完整示例代码

- [ArkTS完整示例](assets/dual-channel-preview.ets)
- [配置文件示例](assets/module.json5)
