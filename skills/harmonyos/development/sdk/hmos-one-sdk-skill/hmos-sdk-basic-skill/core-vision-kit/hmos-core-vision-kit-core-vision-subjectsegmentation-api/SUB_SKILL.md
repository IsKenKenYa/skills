---
name: hmos-core-vision-kit-core-vision-subjectsegmentation-api
description: 检测图片中显著性主体并将其从背景分离，支持最多20个主体，输出前景图和详细分割信息，适用于主体贴纸、背景替换、显著性检测场景
---

# 主体分割技能

## 功能描述

本技能提供基于Core Vision Kit的主体分割能力，通过AI算法检测图片中区别于背景的前景物体（显著性主体），并将其从背景中分离出来。支持配置最大主体个数、是否输出详细信息与前景图，分割后的信息包括图片整体的分割结果和每个显著物体的详细信息（边界框、前景图、掩码等）。

**核心能力**：
- 显著性主体检测：识别图片中最显著的物体或区域
- 主体背景分离：提取主体并去除背景，生成前景图
- 多主体分割：最多支持20个主体的同时检测和分割
- 详细信息输出：提供每个主体的边界框、掩码等详细信息

**适用API版本**：API version 5.0.0(12)及以上

## 使用场景

### 触发词
- "主体分割" - 对图片进行主体检测和背景分离
- "抠图" - 从图片中提取主体并去除背景
- "背景去除" - 分离主体和背景
- "前景提取" - 提取前景物体
- "显著性检测" - 定位图片中显著性区域
- "主体贴纸" - 制作主体贴纸效果
- "背景替换" - 替换主体背景

### 能做
- 检测图片中的显著性主体（前景物体或区域）
- 将主体从背景中分离，生成前景图
- 同时检测和分割多个主体（最多20个）
- 输出主体的边界框信息（位置、尺寸）
- 输出主体的掩码信息（像素级分割）
- 输出每个主体的详细分割信息
- 支持自定义最大主体个数
- 支持RGBA_8888格式PixelMap图片输入

### 绝不做
- 不处理非RGBA_8888格式的PixelMap图片
- 不处理损坏或无法打开的图片
- 不处理不存在显著性主体的图片（面积占比小于千分之五）
- 不处理超过系统内存限制的大图片
- 不执行图片编辑以外的操作（如背景替换、美化等）
- 不替代图片处理库（如裁剪、缩放等）

### 补充
- 输入图片必须为RGBA_8888格式的PixelMap
- 主体在原图中的面积占比必须大于千分之五才能被检测到
- 输出的主体按面积占比降序排序
- 前景图为PixelMap格式，可直接用于后续处理
- 使用完毕后必须调用release释放资源
- 建议在页面生命周期aboutToAppear中初始化，aboutToDisappear中释放

## 调用规范和规则

### 输入约束
- **图片格式**：必须为RGBA_8888格式的PixelMap
- **图片来源**：通过photoAccessHelper.PhotoViewPicker从图库选择，或通过image.createImageSource创建
- **主体数量限制**：最多输出主体个数[1,20]，默认为6
- **主体面积占比**：显著性主体在原图中的面积占比必须大于千分之五
- **内存限制**：图片像素数据大小建议不超过系统内存限制（具体限制参考Image Kit约束）

### 执行约束
- **初始化要求**：调用doSegmentation前必须先调用subjectSegmentation.init()初始化服务
- **资源释放**：使用完毕后必须调用subjectSegmentation.release()释放资源
- **异步调用**：所有API均为异步Promise方式，需要使用async/await或.then/.catch
- **错误处理**：必须捕获和处理错误码，特别是200、401、1011000001、1011000002等常见错误
- **并发限制**：建议避免同时处理大量图片，防止超时或服务异常

### 内容约束
- **禁止生成**：不生成虚假的分割结果或不存在的主体的前景图
- **禁止操作**：不修改原图PixelMap数据，不执行超出分割范围的图片处理
- **数据校验**：必须校验输入PixelMap是否为undefined或null
- **参数校验**：必须校验maxCount取值范围[1,20]

### 降级约束
- **初始化失败**：提示用户"初始化失败，请重试"，不继续执行分割
- **运行超时**：提示用户"运行超时，请稍后重试"，等待一段时间后重新执行
- **参数错误**：提示用户"参数错误，请检查输入图片和配置参数"
- **无显著性主体**：提示用户"图片中不存在显著性主体，请选择包含明显主体的图片"
- **服务异常**：提示用户"服务异常，建议重启应用或设备后重试"
- **内存不足**：提示用户"图片过大，请选择较小的图片或释放部分内存"

## 调用流程和步骤

### 步骤1：导入模块并初始化服务

**前置校验**：
1. 验证设备API版本是否支持（>=5.0.0(12)）
2. 验证是否已导入必要的Kit模块

**导入模块**：
```typescript
import { subjectSegmentation } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
```

**初始化服务**（建议在aboutToAppear中调用）：
```typescript
async aboutToAppear(): Promise<void> {
  try {
    const initResult = await subjectSegmentation.init();
    if (initResult) {
      hilog.info(0x0000, 'SubjectSegmentation', '初始化成功');
    } else {
      hilog.error(0x0000, 'SubjectSegmentation', '初始化失败，请重试');
      // 降级处理：提示用户初始化失败
    }
  } catch (error) {
    hilog.error(0x0000, 'SubjectSegmentation', '初始化异常');
  }
}
```

### 步骤2：选择并加载图片

**通过PhotoViewPicker选择图片**：
```typescript
private async selectImage(): Promise<void> {
  try {
    let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    photoSelectOptions.maxSelectNumber = 1;
    
    let photoPicker = new photoAccessHelper.PhotoViewPicker();
    let photoSelectResult = await photoPicker.select(photoSelectOptions);
    
    if (photoSelectResult.photoUris.length > 0) {
      await this.loadImage(photoSelectResult.photoUris[0]);
    } else {
      hilog.warn(0x0000, 'SubjectSegmentation', '未选择图片');
    }
  } catch (error) {
    hilog.error(0x0000, 'SubjectSegmentation', '选择图片失败');
  }
}
```

**将URI转换为PixelMap**：
```typescript
private async loadImage(uri: string): Promise<void> {
  let fileSource: fileIo.File | undefined = undefined;
  try {
    fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    let imageSource = image.createImageSource(fileSource.fd);
    let pixelMap = await imageSource.createPixelMap();
    
    // 校验PixelMap是否有效
    if (pixelMap) {
      this.chooseImage = pixelMap;
      hilog.info(0x0000, 'SubjectSegmentation', '图片加载成功');
    } else {
      hilog.error(0x0000, 'SubjectSegmentation', '图片加载失败');
    }
  } catch (error) {
    hilog.error(0x0000, 'SubjectSegmentation', '图片加载异常');
  } finally {
    // 在 finally 中关闭文件，确保异常时也能释放资源
    if (fileSource) {
      try {
        await fileIo.close(fileSource);
      } catch (err) {
        hilog.error(0x0000, 'SubjectSegmentation', '关闭文件失败');
      }
    }
  }
}
```

### 步骤3：配置分割参数

**实例化VisionInfo和SegmentationConfig**：
```typescript
// 准备视觉信息
let visionInfo: subjectSegmentation.VisionInfo = {
  pixelMap: this.chooseImage  // 待分割的PixelMap图片
};

// 配置分割参数
let config: subjectSegmentation.SegmentationConfig = {
  maxCount: 6,                          // 最多输出主体个数（[1,20]，默认6）
  enableSubjectDetails: true,           // 是否输出每个主体的详细信息（默认false）
  enableSubjectForegroundImage: true    // 是否输出前景图（默认false）
};
```

**参数说明**：
- `maxCount`: 最多输出主体个数，取值范围[1,20]，按主体在原图中的面积占比降序排序
- `enableSubjectDetails`: true表示输出每个主体的前景信息（subjectDetails数组）
- `enableSubjectForegroundImage`: true表示输出前景图（foregroundImage）

### 步骤4：执行主体分割

**调用doSegmentation接口**：
```typescript
async performSegmentation(): Promise<void> {
  // 前置校验1：服务是否初始化完成
  if (!this.isInitialized) {
    hilog.error(0x0000, 'SubjectSegmentation', '服务未初始化，请等待初始化完成');
    return;
  }

  // 前置校验2：图片是否有效
  if (!this.chooseImage) {
    hilog.error(0x0000, 'SubjectSegmentation', '图片未加载或无效');
    return;
  }

  this.isLoading = true;
  try {
    let visionInfo: subjectSegmentation.VisionInfo = {
      pixelMap: this.chooseImage
    };

    let config: subjectSegmentation.SegmentationConfig = {
      maxCount: 6,
      enableSubjectDetails: true,
      enableSubjectForegroundImage: true
    };

    let result = await subjectSegmentation.doSegmentation(visionInfo, config);

    // 处理分割结果
    this.handleSegmentationResult(result, config);
  } catch (error) {
    let businessError = error as BusinessError;
    this.handleSegmentationError(businessError);
  } finally {
    this.isLoading = false;
  }
}
```

### 步骤5：处理分割结果

**解析SegmentationResult**：
```typescript
private handleSegmentationResult(
  data: subjectSegmentation.SegmentationResult,
  config: subjectSegmentation.SegmentationConfig
): void {
  // 输出基本信息
  hilog.info(0x0000, 'SubjectSegmentation', 
    `主体个数: ${data.subjectCount}, 配置最大主体数: ${config.maxCount}`);
  
  // 处理整体主体信息
  if (data.fullSubject) {
    let segBox = data.fullSubject.subjectRectangle;
    hilog.info(0x0000, 'SubjectSegmentation', 
      `整体主体边界框: left=${segBox.left}, top=${segBox.top}, ` +
      `width=${segBox.width}, height=${segBox.height}`);
    
    // 获取前景图（如果配置了enableSubjectForegroundImage）
    if (data.fullSubject.foregroundImage) {
      this.segmentedImage = data.fullSubject.foregroundImage;
      hilog.info(0x0000, 'SubjectSegmentation', '前景图已生成');
    }
  }
  
  // 处理每个主体的详细信息（如果配置了enableSubjectDetails）
  if (config.enableSubjectDetails && data.subjectDetails) {
    for (let i = 0; i < data.subjectDetails.length; i++) {
      let detailSubject = data.subjectDetails[i];
      let detailBox = detailSubject.subjectRectangle;
      
      hilog.info(0x0000, 'SubjectSegmentation', 
        `主体${i+1}: left=${detailBox.left}, top=${detailBox.top}, ` +
        `width=${detailBox.width}, height=${detailBox.height}`);
      
      // 可选：获取每个主体的前景图
      if (detailSubject.foregroundImage) {
        // 处理单个主体的前景图
      }
    }
  }
}
```

**结果数据结构**：
- `subjectCount`: 实际检测到的主体个数
- `fullSubject`: 整张图所有显著性主体的合并信息
  - `foregroundImage`: 整体前景图（PixelMap）
  - `mattingList`: 整体掩码（Int32Array，0-255取值）
  - `subjectRectangle`: 整体边界框
- `subjectDetails`: 每个主体的详细信息数组（可选）
  - 每个元素包含foregroundImage、mattingList、subjectRectangle

### 步骤6：错误处理

**处理常见错误码**：
```typescript
private handleSegmentationError(error: BusinessError): void {
  switch (error.code) {
    case 200:
      hilog.error(0x0000, 'SubjectSegmentation', '运行超时，请稍后重试');
      // 降级：提示用户等待后重试
      break;
      
    case 401:
      hilog.error(0x0000, 'SubjectSegmentation', 
        '参数错误，请检查输入图片和配置参数');
      // 降级：提示用户检查图片格式和参数值
      break;
      
    case 1011000001:
      hilog.error(0x0000, 'SubjectSegmentation', 
        '运行失败，图片中可能不存在显著性主体');
      // 降级：提示用户选择包含明显主体的图片
      break;
      
    case 1011000002:
      hilog.error(0x0000, 'SubjectSegmentation', '服务异常');
      // 降级：建议重启应用或设备
      break;
      
    case 1011000003:
      hilog.error(0x0000, 'SubjectSegmentation', '模型运行失败，请稍后重试');
      break;
      
    case 1011000004:
      hilog.error(0x0000, 'SubjectSegmentation', '模型运行超时，请稍后重试');
      break;
      
    default:
      hilog.error(0x0000, 'SubjectSegmentation', 
        `未知错误: code=${error.code}, message=${error.message}`);
  }
}
```

### 步骤7：释放资源

**在aboutToDisappear中释放资源**：
```typescript
async aboutToDisappear(): Promise<void> {
  try {
    await subjectSegmentation.release();
    hilog.info(0x0000, 'SubjectSegmentation', '资源释放成功');
  } catch (error) {
    hilog.error(0x0000, 'SubjectSegmentation', '资源释放失败');
  }
  
  // 释放PixelMap资源（如果使用完毕）
  if (this.chooseImage) {
    // 根据实际需求决定是否释放
  }
  
  if (this.segmentedImage) {
    // 根据实际需求决定是否释放前景图
  }
}
```

## 错误码说明

| 错误码 | 错误信息 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 200 | Run timed out, please try again later. | 运行超时 | 等待一段时间后重试，避免同时处理大量请求 |
| 401 | The parameter check failed. | 参数错误 | 检查输入图片是否为RGBA_8888格式PixelMap，参数值是否正确 |
| 501 | Resource unavailable. | 资源不可用 | PixelMap跨Worker调用后原线程访问、或资源已被释放，仅在拥有所有权的线程中操作 |
| 1011000001 | Failed to run, please try again. | 运行失败 | 检查图片是否存在显著性主体（面积占比>千分之五），避免传入损坏图片 |
| 1011000002 | The service is abnormal. | 服务异常 | 重启应用或设备后重试 |
| 1011000003 | Failed to run the model, please try again. | 模型运行失败 | 稍后重试 |
| 1011000004 | Running the model timed out. Try again later. | 模型运行超时 | 稍后重试 |

**错误码详细说明**：
- **200（运行超时）**：当前存在大量请求无法及时处理，建议等待后重试
- **401（参数错误）**：输入图片类型错误或参数值错误，确保PixelMap为RGBA_8888格式且参数值在有效范围内
- **501（资源不可用）**：常见于 PixelMap 跨 Worker 调用场景，原线程对该 PixelMap 的接口调用会返回此错误；或资源已被释放仍在使用
- **1011000001（运行失败）**：输入不符合要求（如传入无显著性主体的图片、损坏图片、非图片），重新传入存在显著性主体的图片
- **1011000002（服务异常）**：系统异常，建议重启设备重试
- **1011000003（模型运行失败）**：模型加载异常，稍后重试
- **1011000004（模型运行超时）**：模型加载超时，稍后重试

## 编译和修复问题

### 依赖声明

`@kit.*` 模块是 HarmonyOS 系统 Kit，通过 `import` 直接引用即可，**无需**在 `oh-package.json5` 的 `dependencies` 中声明。系统会根据 `compatibleSdkVersion` 自动解析这些 Kit。

```typescript
// 直接在代码中导入系统 Kit，无需在 oh-package.json5 中添加依赖
import { subjectSegmentation } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
```

> **注意**：不要将 `@kit.*` 写入 `oh-package.json5` 的 `dependencies`，否则 ohpm 安装时会因找不到包而报错。

### 环境要求
- **API版本**：HarmonyOS API version 5.0.0(12)及以上
- **系统能力**：SystemCapability.AI.Vision.SubjectSegmentation
- **开发环境**：DevEco Studio 5.0及以上
- **运行环境**：HarmonyOS设备（支持Core Vision Kit）

### 编译命令

在项目根目录执行：

### 常见编译问题

**问题1：找不到@kit.CoreVisionKit模块**
```
Error: Cannot find module '@kit.CoreVisionKit'
```
**解决方法**：
- 确认项目 `compatibleSdkVersion` >= 5.0.0(12)（在 `build-profile.json5` 中配置）
- 确认 `entry/src/main/module.json5` 的 `deviceTypes` 包含目标设备类型
- 更新 DevEco Studio 到最新版本

> **注意**：`module.json5` 中**不要**添加 `systemCapabilities` 字段，该字段不是 module 级别的合法属性，会导致 hvigor 构建时 Schema validate failed 错误。系统能力 `SystemCapability.AI.Vision.SubjectSegmentation` 由 SDK 根据 `compatibleSdkVersion` 自动管理。

**问题2：PixelMap类型不匹配**
```
Error: Type 'image.PixelMap | undefined' is not assignable to type 'PixelMap'
```
**解决方法**：
- 在调用前校验PixelMap是否为undefined
- 使用类型守卫或非空断言（谨慎使用）

**问题3：异步调用未正确处理**
```
Error: await is only allowed in async function
```
**解决方法**：
- 确保调用异步API的函数声明为async
- 使用.then/.catch处理Promise结果

**问题4：权限未配置**
```
Error: Permission denied for photo access
```
**解决方法**：
- 使用 `photoAccessHelper.PhotoViewPicker.select()` 选择图片时，系统通过 Picker UI 授权，**无需**在 `module.json5` 中声明媒体读取权限
- 若需直接访问媒体库（不通过 Picker），在 `module.json5` 中声明权限：
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_IMAGEVIDEO",
        "reason": "$string:reason_read_image",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

> **注意**：`ohos.permission.READ_MEDIA` 已废弃，API 12+ 请使用 `ohos.permission.READ_IMAGEVIDEO`。`usedScene.abilities` 中的值应与 `module.json5` 中 `abilities[].name` 一致（如 `EntryAbility`）。

**问题5：资源未释放导致内存泄漏**
```
Warning: Memory leak detected
```
**解决方法**：
- 在aboutToDisappear中调用subjectSegmentation.release()
- 及时释放不再使用的PixelMap对象
- 确保所有异步操作完成后再释放资源

## 常见问题与解决方法

### Q1：初始化失败怎么办？
**原因**：服务初始化可能因设备不支持、API版本过低或系统异常导致失败
**解决方法**：
- 检查设备API版本是否>=5.0.0(12)（在 `build-profile.json5` 的 `compatibleSdkVersion` 中配置）
- 确认设备支持 `SystemCapability.AI.Vision.SubjectSegmentation` 系统能力（由 SDK 根据 `compatibleSdkVersion` 自动管理，**不要**在 `module.json5` 中声明 `systemCapabilities` 字段，否则会导致 hvigor 构建时 Schema validate failed）
- 如果init()返回false，提示用户重试或检查设备支持情况
- 捕获初始化异常，记录日志便于排查

### Q2：分割结果为空或主体个数为0怎么办？
**原因**：图片中不存在显著性主体（面积占比<千分之五）或图片损坏
**解决方法**：
- 确认图片是否包含明显的物体或区域（如人物、动物、物品等）
- 检查图片是否损坏或无法正常打开
- 尝试更换包含明显主体的图片
- 检查错误码1011000001，按提示处理

### Q3：运行超时怎么办？
**原因**：当前请求量大，系统无法及时处理，或图片过大处理耗时
**解决方法**：
- 等待一段时间（建议5-10秒）后重试
- 避免同时处理多张图片
- 选择较小的图片进行分割
- 检查是否有其他长时间运行的操作占用资源

### Q4：如何处理分割后的前景图？
**原因**：前景图为PixelMap格式，需要正确使用和释放
**解决方法**：
- 前景图可直接用于UI显示（Image组件）
- 可通过image.ImagePacker编码保存为文件
- 使用完毕后及时释放，避免内存占用
- 不修改前景图数据，如需编辑应创建副本

### Q5：多个主体如何区分和显示？
**原因**：enableSubjectDetails为true时会输出每个主体的详细信息
**解决方法**：
- subjectDetails数组按面积占比降序排序
- 每个元素包含独立的边界框、前景图、掩码
- 可根据业务需求选择显示第几个主体
- 可结合边界框信息进行后续定位或标注

### Q6：如何在Worker中调用？
**原因**：从API version 11开始，PixelMap支持跨Worker调用
**解决方法**：
- PixelMap通过Worker跨线程后，原线程的PixelMap接口不能调用
- 确保只在Worker线程中操作PixelMap
- 使用完毕后在Worker线程释放资源
- 注意错误码501（资源不可用）的处理

### Q7：如何避免内存泄漏？
**原因**：PixelMap和分割结果占用较大内存，未及时释放
**解决方法**：
- 在aboutToDisappear中调用subjectSegmentation.release()
- 不再使用的PixelMap及时释放（可调用release方法，具体参考Image Kit）
- 避免保留不必要的分割结果引用
- 确保异步操作完成后再释放资源

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "subjectCount": 3,
  "maxCount": 6,
  "enableSubjectDetails": true,
  "enableSubjectForegroundImage": true,
  "fullSubject": {
    "rectangle": {
      "left": 120,
      "top": 85,
      "width": 240,
      "height": 320
    },
    "hasForegroundImage": true
  },
  "subjectDetails": [
    {
      "index": 1,
      "rectangle": {
        "left": 120,
        "top": 85,
        "width": 240,
        "height": 320
      },
      "hasForegroundImage": true
    }
  ],
  "apiUsed": [
    "subjectSegmentation.init",
    "subjectSegmentation.doSegmentation",
    "subjectSegmentation.release",
    "image.createImageSource",
    "image.createPixelMap",
    "photoAccessHelper.PhotoViewPicker.select",
    "fileIo.open",
    "fileIo.close"
  ],
  "errors": []
}
```

**输出字段说明**：
- `status`: 执行状态（success/error）
- `subjectCount`: 检测到的主体个数
- `fullSubject`: 整体主体信息（边界框、是否包含前景图）
- `subjectDetails`: 每个主体的详细信息列表（如果配置输出）
- `apiUsed`: 本次调用使用的API列表
- `errors`: 错误信息列表（如果有）

## 参考文档

- [主体分割开发指南](references/core-vision-subject-segmentation.md)
- [subjectSegmentation API参考说明](references/core-vision-subjectsegmentation-api.md)
- [Core Vision Kit错误码](references/core-vision-error-code.md)
- [Core Vision Kit简介](references/core-vision-introduction.md)

## 完整示例代码

- [ArkTS完整示例](assets/subject-segmentation-example.ets) - 包含初始化、图片选择、分割处理、结果展示、错误处理、资源释放的完整流程
