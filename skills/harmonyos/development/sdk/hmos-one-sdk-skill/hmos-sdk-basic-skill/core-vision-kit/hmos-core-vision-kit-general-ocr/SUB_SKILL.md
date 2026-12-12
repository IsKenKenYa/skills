---
name: hmos-core-vision-kit-general-ocr
description: 识别图片中的文字内容，支持简体中文、英文、日文、韩文、繁体中文五种语言，支持文字朝向检测，适用于文档扫描、票据识别、名片识别等场景
---

# 通用文字识别技能

## 功能描述

通用文字识别（OCR）服务提供图像信息转换为字符信息的能力。通过拍照、扫描等光学输入方式，将各种票据、卡证、表格、报刊、书籍等印刷品文字转化为图像信息，再利用文字识别技术将图像信息转化为计算机等设备可以使用的字符信息，便于用户提取字符内容、屏幕坐标及外框。

**核心能力**：
- 文本检测：自动检测图片中的文本区域
- 文字识别：识别图片中的文字内容
- 坐标定位：返回文本的外框坐标
- 多语言支持：支持简体中文、英文、日文、韩文、繁体中文
- 朝向检测：支持文字朝向检测（可选）

**适用场景**：
- 文档翻拍识别
- 街景文字识别
- 票据卡证识别
- 表格识别
- 名片识别

**技术特点**：
- 支持特定角度范围内的文本倾斜
- 支持拍摄角度倾斜
- 支持复杂光照条件
- 支持复杂文本背景

## 使用场景

### 触发词
- "OCR识别"
- "文字识别"
- "图片转文字"
- "文档扫描"
- "票据识别"
- "名片识别"
- "身份证识别"
- "银行卡识别"
- "通用文字识别"

### 能做
- 识别图片中的文字内容并返回文本字符串
- 检测图片中的文本区域位置
- 返回文本的外框坐标信息（角点坐标）
- 支持多语言文字识别（中英日韩繁）
- 处理倾斜文本和复杂背景的文字识别

### 绝不做
- 不支持手写体识别
- 不支持非印刷体文字识别
- 不支持超过限制分辨率的图片
- 不提供图片预处理功能（如去噪、增强等）
- 不提供翻译功能（仅识别文字）
- 不支持视频流文字识别（仅静态图片）

### 补充
- 需要先调用init()初始化服务，使用完毕后调用release()释放资源
- 图片数据必须为PixelMap格式，颜色格式为RGBA_8888
- 支持朝向检测功能，可通过配置项关闭以提升性能
- API起始版本：4.0.0(10)，init/release从5.0.0(12)开始
- 需要申请相机和存储权限

## 调用规范和规则

### 输入约束
- **图片格式**：PixelMap（RGBA_8888颜色格式）
- **图片来源**：相机拍照、图库选择、文件读取
- **图片大小**：根据设备性能和内存限制，建议不超过10MB
- **图片分辨率**：建议宽度不超过4096像素
- **语言支持**：简体中文、英文、日文、韩文、繁体中文

### 执行约束
- **初始化约束**：必须先调用init()初始化服务，返回true表示成功
- **资源释放**：使用完毕后必须调用release()释放资源
- **异步调用**：所有API均为异步调用，使用Promise或Callback
- **最大耗时**：单张图片识别建议不超过10秒
- **并发限制**：建议顺序调用，避免并发多次识别

### 内容约束
- **禁止生成**：不生成识别结果以外的信息
- **禁止操作**：不修改原始图片数据
- **禁止高危函数**：不使用eval、exec等高危函数
- **数据验证**：必须验证PixelMap对象是否有效

### 降级约束
- **初始化失败**：提示用户服务初始化失败，建议重试或重启应用
- **识别超时**：提示用户识别超时，建议检查图片大小并重试
- **识别失败**：提示用户识别失败，建议检查图片质量和网络连接
- **服务异常**：提示用户服务异常，建议稍后重试或联系客服

## 调用流程和步骤

### 步骤1：导入模块和权限声明

**导入必要模块**：
```typescript
import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
```

**权限声明**（module.json5）：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.READ_MEDIA",
      "reason": "读取图片进行文字识别",
      "usedScene": {
        "abilities": ["EntryAbility"],
        "when": "inuse"
      }
    },
    {
      "name": "ohos.permission.WRITE_MEDIA",
      "reason": "保存识别结果",
      "usedScene": {
        "abilities": ["EntryAbility"],
        "when": "inuse"
      }
    }
  ]
}
```

### 步骤2：初始化OCR服务

**前置校验**：
1. 检查设备是否支持OCR服务
2. 检查应用权限是否已授予
3. 确认OCR服务未初始化

**初始化服务**：
```typescript
// 初始化标志
private isInitialized: boolean = false;

// 初始化OCR服务
async initializeOCR(): Promise<boolean> {
  if (this.isInitialized) {
    hilog.warn(0x0000, 'OCR', 'OCR service already initialized');
    return true;
  }
  
  try {
    const initResult = await textRecognition.init();
    if (initResult) {
      this.isInitialized = true;
      hilog.info(0x0000, 'OCR', 'OCR service initialized successfully');
      return true;
    } else {
      hilog.error(0x0000, 'OCR', 'OCR service initialization failed');
      return false;
    }
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'OCR', `Failed to initialize OCR: code=${err.code}, message=${err.message}`);
    return false;
  }
}
```

### 步骤3：准备图片数据

**通过图库选择图片**：
```typescript
// 图片相关变量
private imageSource: image.ImageSource | undefined = undefined;
private chooseImage: PixelMap | undefined = undefined;

// 选择图片
async selectImageFromGallery(): Promise<void> {
  try {
    const photoPicker = new photoAccessHelper.PhotoViewPicker();
    const selectResult = await photoPicker.select({
      MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
      maxSelectNumber: 1
    });
    
    const uri = selectResult.photoUris[0];
    if (uri) {
      await this.loadImageFromUri(uri);
    }
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'OCR', `Failed to select image: code=${err.code}, message=${err.message}`);
  }
}

// 从URI加载图片
async loadImageFromUri(uri: string): Promise<void> {
  try {
    const fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    this.imageSource = image.createImageSource(fileSource.fd);
    this.chooseImage = await this.imageSource.createPixelMap();
    await fileIo.close(fileSource);
    hilog.info(0x0000, 'OCR', 'Image loaded successfully');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'OCR', `Failed to load image: code=${err.code}, message=${err.message}`);
  }
}
```

### 步骤4：调用识别接口

**构造参数并识别**：
```typescript
// 文本识别结果
@State recognitionResult: string = '';

// 执行文字识别
async recognizeText(): Promise<void> {
  // 前置校验
  if (!this.isInitialized) {
    hilog.error(0x0000, 'OCR', 'OCR service not initialized');
    this.recognitionResult = '错误：OCR服务未初始化';
    return;
  }
  
  if (!this.chooseImage) {
    hilog.error(0x0000, 'OCR', 'No image selected');
    this.recognitionResult = '错误：未选择图片';
    return;
  }
  
  try {
    // 构造VisionInfo
    const visionInfo: textRecognition.VisionInfo = {
      pixelMap: this.chooseImage
    };
    
    // 配置项（可选）
    const textConfiguration: textRecognition.TextRecognitionConfiguration = {
      isDirectionDetectionSupported: false  // 关闭朝向检测以提升性能
    };
    
    // 调用识别接口
    const result = await textRecognition.recognizeText(visionInfo, textConfiguration);
    
    // 处理识别结果
    this.recognitionResult = result.value;
    hilog.info(0x0000, 'OCR', `Recognition succeeded: ${result.value}`);
    
    // 输出详细信息
    if (result.blocks && result.blocks.length > 0) {
      hilog.info(0x0000, 'OCR', `Text blocks count: ${result.blocks.length}`);
      result.blocks.forEach((block, index) => {
        hilog.info(0x0000, 'OCR', `Block ${index}: ${block.value}`);
      });
    }
    
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'OCR', `Recognition failed: code=${err.code}, message=${err.message}`);
    this.recognitionResult = `识别失败: ${err.message}`;
    
    // 错误处理
    this.handleRecognitionError(err);
  }
}

// 错误处理
private handleRecognitionError(error: BusinessError): void {
  switch (error.code) {
    case 200:
      hilog.error(0x0000, 'OCR', 'Recognition timeout, please try again');
      break;
    case 401:
      hilog.error(0x0000, 'OCR', 'Parameter check failed');
      break;
    case 1001400001:
      hilog.error(0x0000, 'OCR', 'Recognition failed, please try again');
      break;
    case 1001400002:
      hilog.error(0x0000, 'OCR', 'Service is abnormal');
      break;
    default:
      hilog.error(0x0000, 'OCR', `Unknown error: ${error.code}`);
  }
}
```

### 步骤5：处理识别结果

**解析识别结果结构**：
```typescript
// 解析并展示识别结果
function parseRecognitionResult(result: textRecognition.TextRecognitionResult): void {
  // 获取完整识别文本
  const fullText = result.value;
  console.log('Full text:', fullText);
  
  // 遍历文本块
  if (result.blocks) {
    result.blocks.forEach((block, blockIndex) => {
      console.log(`Block ${blockIndex}:`, block.value);
      
      // 遍历文本行
      if (block.lines) {
        block.lines.forEach((line, lineIndex) => {
          console.log(`  Line ${lineIndex}:`, line.value);
          
          // 获取行的角点坐标
          if (line.cornerPoints) {
            console.log(`  Corner points:`, JSON.stringify(line.cornerPoints));
          }
          
          // 遍历单词
          if (line.words) {
            line.words.forEach((word, wordIndex) => {
              console.log(`    Word ${wordIndex}:`, word.value);
              
              // 获取单词的角点坐标
              if (word.cornerPoints) {
                console.log(`    Word corners:`, JSON.stringify(word.cornerPoints));
              }
            });
          }
        });
      }
    });
  }
}
```

### 步骤6：释放资源

**生命周期管理**：
```typescript
// 页面出现时初始化
async aboutToAppear(): Promise<void> {
  await this.initializeOCR();
}

// 页面消失时释放资源
async aboutToDisappear(): Promise<void> {
  await this.releaseOCR();
}

// 释放OCR服务资源
async releaseOCR(): Promise<void> {
  if (!this.isInitialized) {
    return;
  }
  
  try {
    await textRecognition.release();
    this.isInitialized = false;
    hilog.info(0x0000, 'OCR', 'OCR service released successfully');
    
    // 释放图片资源
    if (this.chooseImage) {
      await this.chooseImage.release();
      this.chooseImage = undefined;
    }
    
    if (this.imageSource) {
      await this.imageSource.release();
      this.imageSource = undefined;
    }
    
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'OCR', `Failed to release OCR: code=${err.code}, message=${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 200 | 识别超时，请稍后重试 | 检查图片大小，减少图片分辨率，重试 |
| 401 | 参数校验失败 | 检查VisionInfo和PixelMap参数是否正确 |
| 1001400001 | 运行失败，请重试 | 检查服务状态，重试或重启应用 |
| 1001400002 | 服务异常 | 检查系统版本，重启应用或设备 |

## 编译和修复问题

### 依赖声明
```json
{
  "name": "ocr-demo",
  "version": "1.0.0",
  "dependencies": {
    "@kit.CoreVisionKit": "^5.0.0",
    "@kit.ImageKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0",
    "@kit.BasicServicesKit": "^5.0.0",
    "@kit.CoreFileKit": "^5.0.0",
    "@kit.MediaLibraryKit": "^5.0.0"
  }
}
```

### 环境要求
- **HarmonyOS API**：4.0.0(10) 或更高版本
- **init/release API**：5.0.0(12) 或更高版本
- **DevEco Studio**：3.1 或更高版本
- **设备要求**：支持Core Vision Kit的HarmonyOS设备

### 常见编译问题

**问题1：找不到@kit.CoreVisionKit模块**
```
Error: Cannot find module '@kit.CoreVisionKit'
```
**解决方法**：
- 检查HarmonyOS SDK版本是否为4.0.0(10)或更高
- 在build-profile.json5中配置正确的SDK版本
- 同步项目依赖

**问题2：PixelMap类型错误**
```
Error: Type 'PixelMap' is not defined
```
**解决方法**：
- 确保导入了`import { image } from '@kit.ImageKit'`
- 使用`image.PixelMap`类型或确保TypeScript版本支持

**问题3：权限缺失导致应用崩溃**
```
Error: Permission denied
```
**解决方法**：
- 在module.json5中添加必要的权限声明
- 运行时动态申请权限
- 检查用户是否授予权限

**问题4：初始化失败**
```
OCR service initialization failed
```
**解决方法**：
- 检查设备是否支持Core Vision Kit
- 检查系统版本是否满足要求
- 确保没有重复初始化

## 常见问题与解决方法

### Q1：识别结果为空或识别失败
**原因**：
- 图片质量不佳（模糊、光照不足、角度倾斜过大）
- 图片格式不支持
- 未初始化OCR服务
- 图片尺寸超出限制

**解决方法**：
- 提高图片拍摄质量，确保光线充足、对焦清晰
- 使用RGBA_8888格式的PixelMap
- 确保调用init()初始化服务
- 压缩图片尺寸至建议范围内

### Q2：识别速度慢或超时
**原因**：
- 图片分辨率过高
- 图片文件过大
- 设备性能不足
- 开启了朝向检测

**解决方法**：
- 压缩图片至合适尺寸（建议宽度≤2048像素）
- 关闭朝向检测功能（设置`isDirectionDetectionSupported: false`）
- 优化图片质量，去除冗余信息
- 在性能较好的设备上运行

### Q3：如何判断图片是否适合识别
**原因**：缺乏图片质量预检机制

**解决方法**：
```typescript
function checkImageQuality(pixelMap: PixelMap): boolean {
  const imageInfo = pixelMap.getImageInfo();
  
  // 检查分辨率
  if (imageInfo.size.width > 4096 || imageInfo.size.height > 4096) {
    console.warn('Image resolution too high');
    return false;
  }
  
  // 检查颜色格式
  if (imageInfo.pixelMapFormat !== image.PixelMapFormat.RGBA_8888) {
    console.warn('Invalid pixel format');
    return false;
  }
  
  return true;
}
```

### Q4：如何获取支持的语言列表
**原因**：需要动态获取OCR支持的语言

**解决方法**：
```typescript
async function getSupportedLanguages(): Promise<void> {
  try {
    const languages = await textRecognition.getSupportedLanguages();
    console.log('Supported languages:', languages.join(', '));
    // 输出: zh-CN, en, ja, ko, zh-TW
  } catch (error) {
    console.error('Failed to get supported languages:', error);
  }
}
```

### Q5：识别结果如何获取具体坐标
**原因**：需要精确定位文字位置

**解决方法**：
```typescript
function getTextCoordinates(result: textRecognition.TextRecognitionResult): void {
  result.blocks.forEach((block) => {
    block.lines.forEach((line) => {
      console.log('Line text:', line.value);
      console.log('Line corners:', line.cornerPoints);
      // cornerPoints包含4个点，按顺时针方向排列
      
      line.words.forEach((word) => {
        console.log('Word text:', word.value);
        console.log('Word corners:', word.cornerPoints);
        // 每个cornerPoint包含x和y坐标
      });
    });
  });
}
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "text_recognition",
  "result": {
    "fullText": "识别的完整文本内容",
    "blockCount": 3,
    "blocks": [
      {
        "text": "第一段文本",
        "lineCount": 2,
        "cornerPoints": [
          {"x": 10, "y": 20},
          {"x": 200, "y": 20},
          {"x": 200, "y": 50},
          {"x": 10, "y": 50}
        ]
      }
    ]
  },
  "apiUsed": [
    "textRecognition.init()",
    "textRecognition.recognizeText()",
    "textRecognition.release()"
  ],
  "supportedLanguages": ["zh-CN", "en", "ja", "ko", "zh-TW"],
  "imageInfo": {
    "width": 1920,
    "height": 1080,
    "format": "RGBA_8888"
  }
}
```

## 参考文档

- [API开发指南 - 通用文字识别](references/core-vision-text-recognition.md)
- [API参考说明 - textRecognition](references/core-vision-text-recognition-api.md)
- [Core Vision Kit错误码](references/core-vision-error-code.md)

## 完整示例代码

- [ArkTS完整示例 - 图库选择图片并识别](assets/ocr-gallery-example.ets)
- [配置文件示例](assets/module.json5)
