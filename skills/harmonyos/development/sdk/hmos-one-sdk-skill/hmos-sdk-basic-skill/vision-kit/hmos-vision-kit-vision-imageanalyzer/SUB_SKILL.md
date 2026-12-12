---
name: hmos-vision-kit-vision-imageanalyzer
description: 实现图片AI识图分析+支持Image/Video/XComponent组件+需设备支持AI能力+适用于大图预览、文本提取、主体分割场景
---

# AI识图技能

## 功能描述

AI识图通过聚合OCR（Optical Character Recognition）、主体分割、实体识别、多目标识别等AI能力，提供场景化的文本识别、主体分割、识图搜索功能。该功能集成在基础控件API中，通过VisionImageAnalyzerController控制器实现对识图功能的细粒度控制。

**核心能力**：
- **文本识别**：识别图片中的文字，支持长按选取、实体识别（电话号码、邮箱、网址、地址、时间等）
- **主体分割**：识别图片中的主体对象，支持抠图、复制、分享、识图搜索
- **识图搜索**：基于抠出的主体进行视觉搜索，识别动物、植物、建筑物等目标
- **AIButton**：提供文本操作的快捷入口，包括翻译、表格提取等功能

**支持组件**：
- Image组件：静态图片识图
- Video组件：视频暂停帧识图
- XComponent组件：自定义渲染场景识图

## 使用场景

### 触发词
- "AI识图"
- "图片文字识别"
- "图片OCR"
- "图片主体分割"
- "图片抠图"
- "图片识图搜索"
- "Vision Kit"

### 能做
- 实现图片、视频帧的AI识图分析
- 提供文本识别和实体识别功能
- 实现主体分割和抠图功能
- 提供识图搜索能力
- 自定义识图交互和菜单项
- 监听识图分析结果和状态变化
- 判断设备是否支持AI识图能力

### 绝不做
- 不支持svg、gif等矢量图和动态图的分析
- 不处理图片宽高比例超过限制的图片（文本识别1:7，翻译1:3）
- 不在PC/2in1设备上启动视觉搜索功能
- 不在Swiper容器切换图场景下直接使用视觉搜索（需要特殊处理）
- 不分析小于100*100分辨率的图片

### 补充
- **文本语种支持**：简体中文、繁体中文、英文、维吾尔文、藏文
- **图片格式**：仅支持静态非矢量图，支持RGBA_8888类型的PixelMap
- **AIButton功耗**：开启AIButton会触发图片预分析，建议按需开启以平衡功耗和用户体验
- **大图预览场景推荐**：建议在大图预览场景都打开此能力，契合用户体验场景

## 调用规范和规则

### 输入约束
- 图片分辨率：最小100*100像素
- 图片格式：静态非矢量图（不支持svg、gif），支持RGBA_8888类型的PixelMap
- 图片宽高比例：
  - 文本识别：高度小于宽度的7倍（比例1:7）
  - 翻译功能：高度小于宽度的3倍（比例1:3）
- 文本语种：简体中文、繁体中文、英文、维吾尔文、藏文
- 自定义菜单项数量：最多3个（超过取前3个）
- 主体ID取值范围：[0, 6]

### 执行约束
- 主体识别调用前需确保设备支持主体识别功能
- 开启主体识别后需增加超时处理，避免一直等待
- 视觉搜索在文字选择或主体识别状态时无法启动
- maskData数据可能较大，JSON.stringify解析会耗时，按需打印
- 视觉搜索在Swiper容器切换图场景需在onAnimationStart置空index，onAnimationEnd恢复

### 内容约束
- 禁止在PC/2in1设备调用startObjectSearch和stopObjectSearch
- 禁止在文字选择或主体识别状态时拉起视觉搜索
- 禁止使用超过3个自定义菜单项
- 禁止对不支持的分析类型调用相关API

### 降级约束
- 设备不支持AI识图：返回空数组supportTypes，不启用enableAnalyzer
- 图片不满足条件：不触发相应分析功能
- 未识别到主体：增加超时处理避免一直等待
- AIButton预分析失败：AIButton不显示（需图片文本区域大于图片面积5%）

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 判断设备是否支持AI识图能力
2. 检查图片分辨率是否满足最小要求（100*100）
3. 验证图片格式是否为静态非矢量图
4. 检查图片宽高比例是否符合功能要求

**参数准备**：
```typescript
import { visionImageAnalyzer } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';

private visionImageAnalyzerController: visionImageAnalyzer.VisionImageAnalyzerController = 
  new visionImageAnalyzer.VisionImageAnalyzerController();
private isSupportImageAnalyzer: boolean = false;
```

### 步骤2：判断设备支持能力

**示例代码**：
```typescript
aboutToAppear(): void {
  let supportTypes = this.visionImageAnalyzerController.getImageAnalyzerSupportTypes();
  if (supportTypes.length > 0) {
    this.isSupportImageAnalyzer = true;
    this.registerListener();
  } else {
    console.warn('当前设备不支持AI识图能力');
  }
}
```

**返回格式说明**：
- 返回"SupportTypes: []"：当前设备不支持AI识图能力
- 返回"SupportTypes: [主体识别功能枚举值,文字识别功能枚举值,对象查找功能枚举值]"：当前设备支持对应能力

### 步骤3：注册事件监听

**示例代码**：
```typescript
registerListener(){
  this.visionImageAnalyzerController.on('imageAnalyzerVisibilityChange', (visibility: visionImageAnalyzer.ImageAnalyzerVisibility) => {
    console.info('DEMO_TAG', `imageAnalyzerVisibilityChange result: ${JSON.stringify(visibility)}`)
  });
  
  this.visionImageAnalyzerController.on('textAnalysis', (text: string) => {
    console.info('DEMO_TAG', `textAnalysis result: ${JSON.stringify(text)}`);
  });
  
  this.visionImageAnalyzerController.on('selectedTextChange', (selectedText: string) => {
    console.info('DEMO_TAG', `selectedTextChange result: ${JSON.stringify(selectedText)}`);
  });
  
  this.visionImageAnalyzerController.on('subjectAnalysis', (subjects: visionImageAnalyzer.Subject[]) => {
    console.info('DEMO_TAG', `subjectAnalysis result: ${JSON.stringify(subjects)}`);
  });
  
  this.visionImageAnalyzerController.on('selectedSubjectsChange', (subjects: visionImageAnalyzer.Subject[]) => {
    console.info('DEMO_TAG', `selectedSubjectsChange result: ${JSON.stringify(subjects)}`);
  });
  
  this.visionImageAnalyzerController.on('analyzerFailed', (error: BusinessError) => {
    console.error('DEMO_TAG', `analyzerFailed result: ${JSON.stringify(error)}`);
  });
}

aboutToDisappear(): void {
  this.visionImageAnalyzerController.off('imageAnalyzerVisibilityChange');
  this.visionImageAnalyzerController.off('textAnalysis');
  this.visionImageAnalyzerController.off('selectedTextChange');
  this.visionImageAnalyzerController.off('subjectAnalysis');
  this.visionImageAnalyzerController.off('selectedSubjectsChange');
  this.visionImageAnalyzerController.off('analyzerFailed');
}
```

### 步骤4：配置Image组件并启用AI识图

**示例代码**：
```typescript
build() {
  Stack() {
    Image($r('app.media.img'), {
      types: [ImageAnalyzerType.TEXT, ImageAnalyzerType.SUBJECT, ImageAnalyzerType.OBJECT_LOOKUP],
      aiController: this.visionImageAnalyzerController
    })
      .width('100%')
      .height('100%')
      .enableAnalyzer(this.isSupportImageAnalyzer ? true: false)
      .objectFit(ImageFit.Contain)
  }.width('100%').height('100%')
}
```

**参数说明**：
- `types`：设置分析类型，必须在supportTypes范围内
  - `ImageAnalyzerType.SUBJECT`：主体识别
  - `ImageAnalyzerType.TEXT`：文字识别
  - `ImageAnalyzerType.OBJECT_LOOKUP`：对象查找（视觉搜索）
- `aiController`：绑定VisionImageAnalyzerController控制器
- `enableAnalyzer`：启用AI识图功能（需判断设备支持）

> **资源准备（务必）**：`$r('app.media.img')` 仅为占位，开发者需将一张真实图片（命名为 `img.png` 或 `sample_image.png` 等）放入工程的 `entry/src/main/resources/base/media/` 目录。图片需满足：最小分辨率 100*100、静态非矢量图（不支持 svg/gif）。若资源缺失，Image 组件无图源，AI识图不会触发。

### 步骤5：配置AIButton（可选）

**示例代码**：
```typescript
aboutToAppear(): void {
  if (this.isSupportImageAnalyzer) {
    this.visionImageAnalyzerController.setAIButtonVisibility(true);
    this.visionImageAnalyzerController.setAIButtonPosition({ bottom: 300 });
  }
}
```

**说明**：
- AIButton可见后会触发图片预分析
- 当图片文本区域大于图片面积5%时AIButton才显示
- 建议在关注文本内容的场景按需开启

### 步骤6：自定义菜单项（可选）

**示例代码**：
```typescript
this.visionImageAnalyzerController.setCustomTextMenuItems([
  {
    value: "自定义菜单",
    action: (param: string | visionImageAnalyzer.Subject[]) => {
      console.info("DEMO_TAG", "text menu clicked")
    }
  }
]);
```

### 步骤7：主动触发主体识别（可选）

**示例代码**：
```typescript
startSubjectAnalyzer(): void {
  let supportTypes = this.visionImageAnalyzerController.getImageAnalyzerSupportTypes();
  if (supportTypes.includes(ImageAnalyzerType.SUBJECT)) {
    this.visionImageAnalyzerController.startSubjectAnalyzer();
  }
}
```

**注意**：
- 需确保设备支持主体识别功能
- 需增加超时处理避免一直等待

### 步骤8：获取分析结果

> **类型导入提示**：`getSubject` 入参的 `Point` 类型来自 `@kit.CoreVisionKit`，需 `import { visionBase } from '@kit.CoreVisionKit'` 后使用 `visionBase.Point`；`getSubjectsImage` 返回值 `PixelMap` 类型来自 `@kit.ImageKit`，需 `import { image } from '@kit.ImageKit'` 后使用 `image.PixelMap`（或直接使用全局 `PixelMap` 类型）。

**示例代码**：
```typescript
import { visionBase } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';

getSelectedSubjects(): void {
  this.visionImageAnalyzerController.getSelectedSubjects()
    .then((subjects: visionImageAnalyzer.Subject[] | null) => {
      console.info("DEMO_TAG", `getSelectedSubjects result: ${JSON.stringify(subjects)}`);
    })
    .catch((error: Error) => {
      console.error('Failed to get selected subjects: ', error);
    });
}

getSubject(point: visionBase.Point): void {
  let searchPoint: visionBase.Point = { x: 100, y: 100 };
  this.visionImageAnalyzerController.getSubject(searchPoint)
    .then((subject: visionImageAnalyzer.Subject | null) => {
      console.info("DEMO_TAG", `getSubject result: ${JSON.stringify(subject)}`);
    });
}

getSubjectsImage(subjectIds: number[]): void {
  this.visionImageAnalyzerController.getSubjectsImage(subjectIds)
    .then((pixelMap: image.PixelMap | null) => {
      console.info('Image data obtained successfully: ', pixelMap);
    });
}
```

### 步骤9：视觉搜索（可选）

**示例代码**：
```typescript
startObjectSearch(): void {
  this.visionImageAnalyzerController.startObjectSearch()
    .then((result: boolean) => {
      if (result) {
        console.info('视觉搜索已开启');
      } else {
        console.warn('在文字选择或主体识别状态，无法开启视觉搜索');
      }
    });
}

stopObjectSearch(): void {
  this.visionImageAnalyzerController.stopObjectSearch();
}
```

**注意**：
- PC/2in1设备上此功能无效
- 在文字选择或主体识别状态时无法开启
- Swiper容器切换图场景需特殊处理

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限校验失败 | 检查是否申请了必要的权限 |
| 401 | 参数错误 | 检查参数类型和取值范围是否正确 |
| 100001 | 设备不支持AI识图能力 | 通过getImageAnalyzerSupportTypes判断，不启用enableAnalyzer |
| 100002 | 图片分辨率不满足要求 | 确保图片最小分辨率100*100 |
| 100003 | 图片格式不支持 | 使用静态非矢量图，不支持svg/gif |
| 100004 | 图片宽高比例不符合要求 | 文本识别要求比例1:7，翻译要求比例1:3 |
| 100005 | 主体识别超时 | 增加超时处理逻辑，避免一直等待 |
| 100006 | 视觉搜索启动失败 | 检查是否在文字选择或主体识别状态 |
| 100007 | AIButton预分析失败 | 图片文本区域需大于图片面积5% |

## 编译和修复问题

### 依赖声明
`@kit.VisionKit`、`@kit.CoreVisionKit`、`@kit.BasicServicesKit` 均为 HarmonyOS SDK 提供的**系统 Kit**，通过 `import { ... } from '@kit.VisionKit'` 直接导入即可，**无需也不能**在 `oh-package.json5` 的 `dependencies` 中声明。系统 Kit 由 SDK 在编译期解析，不经过 ohpm 仓库；若错误地将其写入 `dependencies`，ohpm 会因找不到包而报错（`ohpm install` 失败）。工程 `oh-package.json5` 的 `dependencies` 保持为空对象 `{}` 即可正常编译。
```json5
// oh-package.json5（系统 Kit 无需声明，dependencies 留空）
{
  "modelVersion": "6.1.1",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API版本：5.0.0(12)及以上（系统 Kit 随 SDK 提供，无需额外安装）
- 设备类型：手机、平板（PC/2in1不支持视觉搜索）
- 设备能力：需支持AI识图能力（可通过getImageAnalyzerSupportTypes判断）

### 常见编译问题

**问题1：导入VisionKit失败**
```
Error: Cannot find module '@kit.VisionKit'
```
**解决方法**：`@kit.VisionKit` 是系统 Kit，由 HarmonyOS SDK 提供，**不要**在 `oh-package.json5` 中添加为 ohpm 依赖。确保 DevEco Studio 安装的 SDK 版本≥5.0.0(12)（API 12+），SDK 会自动解析系统 Kit 导入路径。

**问题2：ImageAnalyzerType未定义**
```
Error: 'ImageAnalyzerType' is not defined
```
**解决方法**：`ImageAnalyzerType` 是全局枚举，无需 `import`，直接使用 `ImageAnalyzerType.TEXT` / `ImageAnalyzerType.SUBJECT` / `ImageAnalyzerType.OBJECT_LOOKUP`。

**问题3：类型不匹配**
```
Error: Type 'string' is not assignable to type 'ImageAnalyzerType[]'
```
**解决方法**：Image 组件的 `types` 参数必须是 `ImageAnalyzerType` 枚举值数组，如 `[ImageAnalyzerType.TEXT, ImageAnalyzerType.SUBJECT]`。

**问题4：图片资源找不到（运行期白图/识图不生效）**
```
Error: $r('app.media.img') 引用的资源不存在
```
**解决方法**：示例中的 `$r('app.media.img')` / `$r('app.media.sample_image')` 仅为占位，开发者必须将一张真实图片（如 `img.png`/`sample_image.png`）放入 `entry/src/main/resources/base/media/` 目录，否则 Image 组件无图源、AI识图无法分析。图片需满足最小分辨率 100*100、静态非矢量图（不支持 svg/gif）。

**问题5：visionBase / PixelMap 未定义**
```
Error: Cannot find name 'visionBase' / 'PixelMap'
```
**解决方法**：`getSubject` 用到的 `Point` 类型来自 `@kit.CoreVisionKit`（`import { visionBase } from '@kit.CoreVisionKit'` 后用 `visionBase.Point`）；`getSubjectsImage` 返回值 `PixelMap` 类型来自 `@kit.ImageKit`（`import { image } from '@kit.ImageKit'` 后用 `image.PixelMap`，或使用全局 `PixelMap` 类型）。

## 常见问题与解决方法

### Q1：如何判断设备是否支持AI识图？
**原因**：不同设备AI能力支持情况不同
**解决方法**：
- 调用`getImageAnalyzerSupportTypes()`获取支持的分析类型
- 返回空数组表示不支持，返回枚举值数组表示支持对应能力
- 根据返回结果动态设置enableAnalyzer

### Q2：AIButton不显示怎么办？
**原因**：AIButton显示需要满足特定条件
**解决方法**：
- 已调用setAIButtonVisibility(true)设置为可见
- 图片必须包含文本且文本区域大于图片面积的5%
- 确认图片已成功加载和分析

### Q3：主体识别一直等待不返回结果？
**原因**：主体识别可能无法识别到主体
**解决方法**：
- 在调用startSubjectAnalyzer后增加超时处理
- 设置定时器，超时后停止等待
- 监听subjectAnalysis事件获取结果

### Q4：视觉搜索在Swiper容器中不生效？
**原因**：Swiper容器切换图时overlay未正确跟随
**解决方法**：
- 在onAnimationStart中置空当前选中图片的index
- 在onAnimationEnd中将index置成当前index
- 确保overlay跟随图片变动而变动

### Q5：PC/2in1设备上视觉搜索无效？
**原因**：设备行为差异，PC/2in1不支持视觉搜索
**解决方法**：
- 通过设备类型判断，不调用startObjectSearch/stopObjectSearch
- 或调用后检查返回结果，在PC设备上会无效果

### Q6：maskData数据解析耗时影响性能？
**原因**：maskData参数数据可能较大
**解决方法**：
- 避免使用JSON.stringify()解析打印maskData
- 按需打印，仅在必要时解析
- 使用其他方式处理掩码数据

## 输出结果报告

执行完成后输出以下信息：

```typescript
{
  "status": "success",
  "deviceSupport": {
    "textRecognition": true,
    "subjectSegmentation": true,
    "objectSearch": true
  },
  "analysisResults": {
    "text": "识别到的文本内容",
    "subjects": [
      {
        "id": 0,
        "boundingBox": { "left": 100, "top": 100, "right": 200, "bottom": 200 }
      }
    ],
    "selectedText": "选中的文本",
    "selectedSubjects": [0, 1]
  },
  "uiStatus": "TEXT_SELECTED",
  "aiButtonStatus": "SELECTED"
}
```

## 参考文档

- [AI识图开发指南](references/vision-imageanalyzer.md)
- [VisionImageAnalyzerController API参考](references/vision-image-analyzer.md)

## 完整示例代码

### Index.ets
```typescript
import { visionImageAnalyzer } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ImageDemo {
  private visionImageAnalyzerController: visionImageAnalyzer.VisionImageAnalyzerController = 
    new visionImageAnalyzer.VisionImageAnalyzerController();
  private isSupportImageAnalyzer: boolean = false;

  aboutToAppear(): void {
    let supportTypes = this.visionImageAnalyzerController.getImageAnalyzerSupportTypes();
    if (supportTypes.length > 0) {
      this.isSupportImageAnalyzer = true;
      this.registerListener();
    } else {
      console.warn('当前设备不支持AI识图能力');
    }
  }

  registerListener(){
    this.visionImageAnalyzerController.on('imageAnalyzerVisibilityChange', (visibility: visionImageAnalyzer.ImageAnalyzerVisibility) => {
      console.info('DEMO_TAG', `imageAnalyzerVisibilityChange result: ${JSON.stringify(visibility)}`)
    });
    
    this.visionImageAnalyzerController.on('textAnalysis', (text: string) => {
      console.info('DEMO_TAG', `textAnalysis result: ${JSON.stringify(text)}`);
    });
    
    this.visionImageAnalyzerController.on('selectedTextChange', (selectedText: string) => {
      console.info('DEMO_TAG', `selectedTextChange result: ${JSON.stringify(selectedText)}`);
    });
    
    this.visionImageAnalyzerController.on('subjectAnalysis', (subjects: visionImageAnalyzer.Subject[]) => {
      console.info('DEMO_TAG', `subjectAnalysis result: ${JSON.stringify(subjects)}`);
    });
    
    this.visionImageAnalyzerController.on('selectedSubjectsChange', (subjects: visionImageAnalyzer.Subject[]) => {
      console.info('DEMO_TAG', `selectedSubjectsChange result: ${JSON.stringify(subjects)}`);
    });
    
    this.visionImageAnalyzerController.on('analyzerFailed', (error: BusinessError) => {
      console.error('DEMO_TAG', `analyzerFailed result: ${JSON.stringify(error)}`);
    });
  }

  aboutToDisappear(): void {
    this.visionImageAnalyzerController.off('imageAnalyzerVisibilityChange');
    this.visionImageAnalyzerController.off('textAnalysis');
    this.visionImageAnalyzerController.off('selectedTextChange');
    this.visionImageAnalyzerController.off('subjectAnalysis');
    this.visionImageAnalyzerController.off('selectedSubjectsChange');
    this.visionImageAnalyzerController.off('analyzerFailed');
  }

  build() {
    Stack() {
      Image($r('app.media.img'), {
        types: [ImageAnalyzerType.TEXT, ImageAnalyzerType.SUBJECT, ImageAnalyzerType.OBJECT_LOOKUP],
        aiController: this.visionImageAnalyzerController
      })
        .width('100%')
        .height('100%')
        .enableAnalyzer(this.isSupportImageAnalyzer ? true : false)
        .objectFit(ImageFit.Contain)
    }.width('100%').height('100%')
  }
}
```

### 带AIButton的完整示例
```typescript
import { visionImageAnalyzer } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ImageDemoWithAIButton {
  private visionImageAnalyzerController: visionImageAnalyzer.VisionImageAnalyzerController = 
    new visionImageAnalyzer.VisionImageAnalyzerController();
  private isSupportImageAnalyzer: boolean = false;

  aboutToAppear(): void {
    let supportTypes = this.visionImageAnalyzerController.getImageAnalyzerSupportTypes();
    if (supportTypes.length > 0) {
      this.isSupportImageAnalyzer = true;
      
      this.visionImageAnalyzerController.setAIButtonVisibility(true);
      this.visionImageAnalyzerController.setAIButtonPosition({ bottom: 300 });
      
      this.visionImageAnalyzerController.setCustomTextMenuItems([
        {
          value: "复制全文",
          action: (param: string | visionImageAnalyzer.Subject[]) => {
            console.info("DEMO_TAG", "Copy all text menu clicked");
          }
        },
        {
          value: "导出文本",
          action: (param: string | visionImageAnalyzer.Subject[]) => {
            console.info("DEMO_TAG", "Export text menu clicked");
          }
        }
      ]);
      
      this.registerListener();
    }
  }

  registerListener(){
    this.visionImageAnalyzerController.on('aiButtonStatusChange', (aiButtonState: visionImageAnalyzer.AIButtonStatus) => {
      console.info("DEMO_TAG", `aiButtonStatusChange: ${JSON.stringify(aiButtonState)}`);
    });
    
    this.visionImageAnalyzerController.on('textAnalysis', (text: string) => {
      console.info("DEMO_TAG", `textAnalysis result: ${JSON.stringify(text)}`);
    });
    
    this.visionImageAnalyzerController.on('subjectAnalysis', (subjects: visionImageAnalyzer.Subject[]) => {
      console.info("DEMO_TAG", `subjectAnalysis result: ${JSON.stringify(subjects)}`);
      if (subjects.length > 0) {
        this.visionImageAnalyzerController.setSelectedSubjects([subjects[0].id]);
      }
    });
    
    this.visionImageAnalyzerController.on('analyzerFailed', (error: BusinessError) => {
      console.error('DEMO_TAG', `analyzerFailed: ${JSON.stringify(error)}`);
    });
  }

  aboutToDisappear(): void {
    this.visionImageAnalyzerController.off('aiButtonStatusChange');
    this.visionImageAnalyzerController.off('textAnalysis');
    this.visionImageAnalyzerController.off('subjectAnalysis');
    this.visionImageAnalyzerController.off('analyzerFailed');
  }

  build() {
    Stack() {
      Image($r('app.media.img'), {
        types: [ImageAnalyzerType.TEXT, ImageAnalyzerType.SUBJECT, ImageAnalyzerType.OBJECT_LOOKUP],
        aiController: this.visionImageAnalyzerController
      })
        .width('100%')
        .height('100%')
        .enableAnalyzer(this.isSupportImageAnalyzer ? true : false)
        .objectFit(ImageFit.Contain)
    }.width('100%').height('100%')
  }
}
```
