---
name: hmos-vision-kit-document-scanning
description: 实现文档扫描功能，支持拍摄文档并转换为高清扫描件，支持JPEG/PDF/Excel格式保存和分享，支持表格识别，最大支持50张文档，适用于文档管理、票据扫描、教育办公场景
---

# 文档扫描技能

## 功能描述

文档扫描控件提供拍摄文档并转换为高清扫描件的服务。仅需拍摄文档，即可自动裁剪和优化，并支持图片、PDF格式保存和分享；同时支持拍摄或从图库选择图片识别表格，生成表格文档。可广泛用于教育办公场景，扫描文档、票据、课堂PPT和书籍等输出图片/PDF供用户完成发送、存档等操作。

**核心功能**：
- 文档拍摄与自动裁剪优化
- 表格识别与Excel导出
- 多格式保存（JPEG、PDF、Excel）
- 滤镜效果处理（原图、黑白、增强）
- 图库选择与分享功能

**技术规格**：
- API起始版本：5.0.0(12)
- 系统能力：SystemCapability.AI.Component.DocScan
- 支持设备：phone、tablet
- 支持语种：简体中文、英文
- 最大文档数量：50张

## 使用场景

### 触发词
- "文档扫描"
- "扫描文档"
- "票据扫描"
- "课堂PPT扫描"
- "书籍扫描"
- "表格识别"
- "文档拍照"
- "文档转PDF"

### 能做
- 拍摄文档并自动裁剪优化生成高清扫描件
- 从图库选择图片进行文档扫描
- 识别表格并导出为Excel文件
- 支持手动和自动拍摄模式
- 支持多种滤镜效果（原图、黑白、增强）
- 支持JPEG、PDF、Excel格式保存
- 支持文档分享功能
- 支持文档旋转、删除、重拍编辑操作

### 绝不做
- 不支持视频文件的扫描处理
- 不支持音频文件的处理
- 不支持实时视频流扫描
- 不支持非文档类图片的优化处理
- 不支持超出规格限制的图片（单边<224px或>8000px）

### 补充
- 部分设备不支持表格提取功能（SDK 不提供子能力查询接口，直接配置 supportType 含 SHEET 由控件处理，整体能力用 canIUse 查询）
- 文档扫描控件不允许被其他组件或窗口遮挡
- 表格类型仅在设备支持时才可使用DocType.SHEET
- 图片规格要求：单边长度224-8000px，宽高积≤6000*8000，高宽比或宽高比≤3

## 调用规范和规则

### 输入约束
- 文档数量：最大支持50张，取值范围[1,50]的整数
- 图片规格：
  - 单边长度：最小224px，最大8000px
  - 宽高积：≤6000*8000
  - 高宽比或宽高比：≤3
- 图片格式：JPEG
- 语种支持：简体中文、英文
- 设备支持：phone、tablet

### 执行约束
- 扫描过程不允许被其他组件或窗口遮挡
- 表格检测功能需先查询设备是否支持
- 拍摄模式支持自动和手动两种
- 滤镜效果支持原图、黑白、增强三种

### 内容约束
- 禁止扫描涉及隐私、敏感信息的文档
- 禁止处理超出规格限制的图片
- 禁止在不支持的设备上使用表格检测功能
- 禁止遮挡扫描控件界面

### 降级约束
- 设备不支持表格检测：降级为仅支持文档类型扫描
- 图片不符合规格：提示用户重新拍摄或选择
- 扫描失败：显示错误码并提示用户重试
- 分享失败：提供本地保存选项作为降级方案

## 调用流程和步骤

### 步骤1：导入模块并准备环境

**前置校验**：
1. 确认设备类型为phone或tablet
2. 确认HarmonyOS版本≥5.0.0(12)
3. 确认系统能力SystemCapability.AI.Component.DocScan可用

**模块导入**：
```typescript
import {
  DocType,
  DocumentScanner,
  DocumentScannerConfig,
  SaveOption,
  FilterId,
  ShootingMode,
  EditTab
} from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG: string = 'DocumentScanner';
const DOMAIN: number = 0x0001;
const SYS_CAP_DOC_SCAN: string = 'SystemCapability.AI.Component.DocScan';
```

> **重要**：实际 SDK（`@kit.VisionKit`）中**不存在** `DocumentScannerController` 类，也没有 `isSheetDetectionSupported()` 方法。能力查询应使用全局函数 `canIUse(SystemCapability)`。详见步骤2。

### 步骤2：检查设备能力

**示例代码**：
```typescript
// 使用全局函数 canIUse 查询文档扫描整体能力（注意：SDK 不提供查询表格检测子能力的接口）
let isCapSupported: boolean = canIUse(SYS_CAP_DOC_SCAN);
hilog.info(DOMAIN, TAG, `canIUse(${SYS_CAP_DOC_SCAN}): ${isCapSupported}`);
```

**说明**：
- 使用全局函数 `canIUse('SystemCapability.AI.Component.DocScan')` 查询当前设备是否支持文档扫描能力
- 实际 SDK 未提供运行时查询"表格检测子能力"的接口，推荐直接将 `supportType` 配置为 `[DocType.DOC, DocType.SHEET]`，由控件根据设备能力自行处理
- 如 `canIUse` 返回 `false`，应在 UI 上提示用户设备不支持，避免直接进入扫描页

### 步骤3：配置文档扫描参数

**示例代码**：
```typescript
@Entry
@Component
struct DocumentScannerPage {
  private docScanConfig = new DocumentScannerConfig();
   
  aboutToAppear() {
    // 1. 检查文档扫描整体能力（SDK 不提供查询表格检测子能力的接口）
    let isCapSupported = canIUse(SYS_CAP_DOC_SCAN);
    hilog.info(DOMAIN, TAG, `canIUse: ${isCapSupported}`);
    
    // 2. 配置支持的文档类型：直接包含文档与表格，由控件根据设备能力自行处理
    this.docScanConfig.supportType = [DocType.DOC, DocType.SHEET];
    
    // 3. 配置基本参数
    this.docScanConfig.isGallerySupported = true; // 支持从图库选择
    this.docScanConfig.editTabs = []; // 使用默认编辑功能（旋转、删除、重拍）
    this.docScanConfig.maxShotCount = 3; // 最大拍摄张数
    this.docScanConfig.defaultFilterId = FilterId.ORIGINAL; // 默认滤镜为原图
    this.docScanConfig.defaultShootingMode = ShootingMode.MANUAL; // 默认手动拍摄
    this.docScanConfig.isShareable = true; // 支持分享
    this.docScanConfig.originalUris = []; // 初始图片URI列表
    this.docScanConfig.saveOptions = [SaveOption.JPG, SaveOption.PDF]; // 保存格式
  }
}
```

**参数说明**：
- `supportType`: 文档类型数组，DOC(文档)或SHEET(表格)
- `isGallerySupported`: 是否支持从图库选择图片
- `editTabs`: 编辑按钮配置，[]表示使用默认配置
- `maxShotCount`: 最大拍摄张数，范围[1,50]
- `defaultFilterId`: 默认滤镜（ORIGINAL/MONOCHROME/STRENGTHEN）
- `defaultShootingMode`: 默认拍摄模式（AUTO/MANUAL）
- `isShareable`: 是否支持分享
- `originalUris`: 初始图片URI列表，最大长度50
- `saveOptions`: 保存格式数组（JPG/PDF/EXCEL）

### 步骤4：集成文档扫描控件

**示例代码**：
```typescript
@Entry
@Component
struct DocumentScannerPage {
  @State docImageUris: string[] = [];
  @Consume('pathStack') pathStack: NavPathStack;
  private docScanConfig = new DocumentScannerConfig();
  
  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        // 展示文档扫描结果
        List() {
          ForEach(this.docImageUris, (uri: string) => {
            ListItem() {
              Image(uri)
                .objectFit(ImageFit.Contain)
                .width(100)
                .height(100)
            }
          })
        }
        .listDirection(Axis.Vertical)
        .alignListItem(ListItemAlign.Center)
        .margin({ top: 50 })
        .width('80%')
        .height('80%')
        
        // 文档扫描控件
        DocumentScanner({
          scannerConfig: this.docScanConfig,
          onResult: (code: number, saveType: SaveOption, uris: string[]) => {
            hilog.info(DOMAIN, TAG, `result code: ${code}, saveType: ${saveType}`);
            
            // 处理扫描结果
            if (code === -1) {
              // 无结果返回，用户取消
              this.pathStack.pop();
              return;
            }
            
            if (code === 200) {
              // 扫描成功
              uris.forEach(uriString => {
                hilog.info(DOMAIN, TAG, `uri: ${uriString}`);
              });
              this.docImageUris = uris;
            } else {
              // 扫描失败
              hilog.error(DOMAIN, TAG, `Scan failed with code: ${code}`);
            }
          }
        })
        .size({ width: '100%', height: '100%' })
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .hideTitleBar(true)
  }
}
```

### 步骤5：处理扫描结果和错误

**错误处理代码**：
```typescript
onResult: (code: number, saveType: SaveOption, uris: string[]) => {
  try {
    hilog.info(DOMAIN, TAG, `result code: ${code}, saveType: ${saveType}`);
    
    switch (code) {
      case -1:
        // 用户取消扫描
        hilog.info(DOMAIN, TAG, 'User cancelled the scan');
        this.pathStack.pop();
        break;
        
      case 200:
        // 扫描成功
        hilog.info(DOMAIN, TAG, 'Scan succeeded');
        if (uris && uris.length > 0) {
          uris.forEach((uri, index) => {
            hilog.info(DOMAIN, TAG, `Document ${index + 1}: ${uri}`);
          });
          this.docImageUris = uris;
          
          // 根据保存类型处理
          switch (saveType) {
            case SaveOption.JPG:
              hilog.info(DOMAIN, TAG, 'Saved as JPEG');
              break;
            case SaveOption.PDF:
              hilog.info(DOMAIN, TAG, 'Saved as PDF');
              break;
            case SaveOption.EXCEL:
              hilog.info(DOMAIN, TAG, 'Saved as Excel');
              break;
          }
        } else {
          hilog.warn(DOMAIN, TAG, 'No document URIs returned');
        }
        break;
        
      case 1008601001:
        // URI无效错误
        hilog.error(DOMAIN, TAG, 'Invalid URI provided');
        // 提示用户重新选择图片
        break;
        
      default:
        // 其他错误
        hilog.error(DOMAIN, TAG, `Unknown error code: ${code}`);
        break;
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Error processing scan result: ${error.message}`);
  }
}
```

### 步骤6：完整示例实现

**入口页面（MainPage.ets）**：
```typescript
import { DocDemoPage } from './DocDemoPage';

@Entry
@Component
struct MainPage {
  @Provide('pathStack') pathStack: NavPathStack = new NavPathStack();
  
  @Builder
  PageMap(name: string) {
    if (name === 'documentScanner') {
      DocDemoPage()
    }
  }
  
  build() {
    Navigation(this.pathStack) {
      Button('DocumentScanner', { stateEffect: true, type: ButtonType.Capsule })
        .width('50%')
        .height(40)
        .onClick(() => {
          this.pathStack.pushPath({ name: 'documentScanner' });
        })
    }
    .title('文档扫描控件demo')
    .navDestination(this.PageMap)
    .mode(NavigationMode.Stack)
  }
}
```

**扫描页面（DocDemoPage.ets）**：
```typescript
import {
  DocType,
  DocumentScanner,
  DocumentScannerConfig,
  SaveOption,
  FilterId,
  ShootingMode
} from '@kit.VisionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG: string = 'DocDemoPage';
const DOMAIN: number = 0x0001;
const SYS_CAP_DOC_SCAN: string = 'SystemCapability.AI.Component.DocScan';

@Component
export struct DocDemoPage {
  @State docImageUris: string[] = [];
  @State resultInfo: string = '';
  @State isCapSupported: boolean = false;
  @State hasResult: boolean = false;
  @Consume('pathStack') pathStack: NavPathStack;
  private docScanConfig: DocumentScannerConfig = new DocumentScannerConfig();

  aboutToAppear(): void {
    try {
      this.isCapSupported = canIUse(SYS_CAP_DOC_SCAN);
      hilog.info(DOMAIN, TAG, `canIUse(${SYS_CAP_DOC_SCAN}): ${this.isCapSupported}`);

      // 配置支持的文档类型：包含文档与表格，由控件根据设备能力自行处理
      this.docScanConfig.supportType = [DocType.DOC, DocType.SHEET];
      this.docScanConfig.isGallerySupported = true;
      this.docScanConfig.editTabs = [];
      this.docScanConfig.maxShotCount = 3;
      this.docScanConfig.defaultFilterId = FilterId.ORIGINAL;
      this.docScanConfig.defaultShootingMode = ShootingMode.MANUAL;
      this.docScanConfig.isShareable = true;
      this.docScanConfig.originalUris = [];
      this.docScanConfig.saveOptions = [SaveOption.JPG, SaveOption.PDF];

      this.resultInfo = this.isCapSupported
        ? '文档扫描能力可用，已配置文档+表格模式，点击控件开始拍摄'
        : '当前设备不支持文档扫描能力(SystemCapability.AI.Component.DocScan)';
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `初始化异常: ${err.code}, ${err.message}`);
      this.resultInfo = `初始化异常: ${err.message}`;
    }
  }

  private handleResult(code: number, saveType: SaveOption, uris: string[]): void {
    hilog.info(DOMAIN, TAG, `result code: ${code}, saveType: ${saveType}, uriCount: ${uris.length}`);
    switch (code) {
      case -1: // 用户取消
        this.resultInfo = '用户已取消扫描';
        this.hasResult = false;
        this.pathStack.pop();
        break;
      case 200: // 扫描成功
        if (uris && uris.length > 0) {
          this.docImageUris = uris;
          this.hasResult = true;
          this.resultInfo = `扫描成功，共 ${uris.length} 张文档，保存格式: ${saveType}`;
        }
        break;
      case 1008601001: // URI无效
        this.resultInfo = '扫描失败: 提供的URI无效，请检查图片规格';
        this.hasResult = false;
        break;
      default:
        this.resultInfo = `扫描失败: 未知错误码 ${code}`;
        this.hasResult = false;
        break;
    }
  }

  build() {
    NavDestination() {
      Stack({ alignContent: Alignment.Top }) {
        if (this.hasResult && this.docImageUris.length > 0) {
          List() {
            ForEach(this.docImageUris, (uri: string) => {
              ListItem() {
                Image(uri).objectFit(ImageFit.Contain).width(100).height(100)
              }
            }, (uri: string) => uri)
          }
          .listDirection(Axis.Vertical).alignListItem(ListItemAlign.Center)
          .margin({ top: 50 }).width('80%').height('30%')
        }

        Text(this.resultInfo).fontSize(14).margin({ top: 10 }).width('90%').textAlign(TextAlign.Center)

        DocumentScanner({
          scannerConfig: this.docScanConfig,
          onResult: (code: number, saveType: SaveOption, uris: string[]) => {
            this.handleResult(code, saveType, uris);
          }
        }).size({ width: '100%', height: '100%' })
      }.width('100%').height('100%')
    }.width('100%').height('100%').hideTitleBar(true)
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| -1 | 无结果返回，用户取消扫描 | 正常流程，无需处理 |
| 200 | 扫描成功 | 处理返回的文档URI列表 |
| 1008601001 | 提供的URI无效 | 检查originalUris参数，确保图片URI符合规格要求 |

## 编译和修复问题

### 依赖声明
```json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "description": "$string:module_desc",
    "mainElement": "EntryAbility",
    "deviceTypes": [
      "phone",
      "tablet"
    ],
    "deliveryWithInstall": true,
    "installationFree": false,
    "pages": "$profile:main_pages",
    "abilities": [
      {
        "name": "EntryAbility",
        "srcEntry": "./ets/entryability/EntryAbility.ets",
        "description": "$string:EntryAbility_desc",
        "icon": "$media:layered_image",
        "label": "$string:EntryAbility_label",
        "startWindowIcon": "$media:startIcon",
        "startWindowBackground": "$color:start_window_background",
        "exported": true,
        "skills": [
          {
            "entities": [
              "entity.system.home"
            ],
            "actions": [
              "ohos.want.action.home"
            ]
          }
        ]
      }
    ]
  }
}
```

> **注意**：`actions` 取值必须为 `ohos.want.action.home`（与工程模板一致），写成 `action.system.home` 会导致配置无效。DocumentScanner 为系统提供的 UI 组件，相机访问由组件内部处理，应用通常无需单独声明相机权限。

### 页面注册（main_pages.json）

只有带 `@Entry` 装饰器的入口页面才需注册在 `main_pages.json` 的 `src` 数组中：

```json
{
  "src": [
    "pages/Index"
  ]
}
```

> **关键**：`DocDemoPage` 作为 `NavDestination` 页面通过 `@Builder PageMap` 动态加载，**不能**注册在 `main_pages.json` 中。若误将其注册，编译会报错：`A page configured in 'main_pages.json or build-profile.json5' must have one and only one '@Entry' decorator`（因为 NavDestination 页面使用 `@Component` 而非 `@Entry`）。

### 环境要求
- HarmonyOS：≥5.0.0(12)
- DevEco Studio：≥4.0
- 设备类型：phone、tablet

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.VisionKit'
```
**解决方法**：
1. 确认HarmonyOS SDK版本≥5.0.0(12)
2. 在build-profile.json5中配置正确的compileSdkVersion/targetSdkVersion（本例为6.1.1(24)）
3. 同步项目依赖（hvigor sync / ohpm install）

**问题2：DocumentScannerController 不存在**
```
ERROR: 10505001 ArkTS Compiler Error
"@kit.VisionKit" has no exported member named 'DocumentScannerController'.
ERROR: 10311006 ArkTS: ERROR
'DocumentScannerController' is not exported from Kit '@kit.VisionKit'.
```
**解决方法**：
1. 实际 SDK（`@kit.VisionKit`）**未导出** `DocumentScannerController` 类，也不存在 `isSheetDetectionSupported()` 方法
2. 从导入清单中移除 `DocumentScannerController`
3. 设备能力查询改用全局函数 `canIUse('SystemCapability.AI.Component.DocScan')`
4. 表格检测支持情况由 `DocumentScanner` 控件根据设备能力自行处理，直接配置 `supportType: [DocType.DOC, DocType.SHEET]` 即可

**问题3：NavDestination 页面被错误注册导致 @Entry 报错**
```
ERROR: 10905402 ArkTS Compiler Error
A page configured in 'main_pages.json or build-profile.json5' must have one and only one '@Entry' decorator.
```
**解决方法**：
1. `DocDemoPage` 作为 `NavDestination` 页面使用 `@Component` 装饰器，**不能**注册在 `main_pages.json` 的 `src` 数组中
2. `main_pages.json` 只注册入口页 `pages/Index`（带 `@Entry`）
3. `DocDemoPage` 通过 `@Builder PageMap` 在 `Navigation` 中动态加载

**问题4：系统能力不支持**
```
Error: SystemCapability.AI.Component.DocScan is not supported
```
**解决方法**：
1. 确认设备类型为phone或tablet
2. 检查HarmonyOS版本是否≥5.0.0(12)
3. 使用 `canIUse('SystemCapability.AI.Component.DocScan')` 判断能力是否可用，返回 false 时给出 UI 提示

## 常见问题与解决方法

### Q1：扫描结果返回空URI列表
**原因**：用户取消扫描或扫描过程中出现错误
**解决方法**：
- 检查返回码code是否为-1（用户取消）
- 检查code是否为200（成功）但uris为空
- 添加错误处理逻辑，提示用户重试

### Q2：无法使用表格检测功能
**原因**：设备不支持表格检测
**解决方法**：
- SDK 不提供运行时查询表格检测子能力的接口，整体能力用 `canIUse('SystemCapability.AI.Component.DocScan')` 查询
- 直接配置 `supportType: [DocType.DOC, DocType.SHEET]`，由 `DocumentScanner` 控件根据设备能力自行处理
- 若整体能力不可用，在UI上提示用户设备限制

### Q3：图片不符合规格导致扫描失败
**原因**：图片尺寸或宽高比超出限制
**解决方法**：
- 检查图片规格：单边224-8000px，宽高积≤6000*8000，高宽比≤3
- 提示用户重新拍摄或选择其他图片
- 对originalUris中的图片进行预检查

### Q4：扫描控件被遮挡无法使用
**原因**：其他组件或窗口遮挡了扫描控件
**解决方法**：
- 确保扫描控件不被其他组件遮挡
- 调整UI布局，确保扫描控件完全可见
- 使用全屏模式展示扫描控件

### Q5：多张文档扫描时性能下降
**原因**：maxShotCount设置过大
**解决方法**：
- 根据实际需求设置合理的maxShotCount（建议≤10）
- 分批次扫描处理大量文档
- 提供进度提示，优化用户体验

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "scanResult": {
    "code": 200,
    "saveType": "JPG",
    "documentCount": 3,
    "documentUris": [
      "file://docs/doc1.jpg",
      "file://docs/doc2.jpg",
      "file://docs/doc3.jpg"
    ]
  },
  "apiUsed": [
    "DocumentScanner",
    "DocumentScannerConfig",
    "DocType",
    "SaveOption",
    "FilterId",
    "ShootingMode",
    "EditTab",
    "canIUse"
  ],
  "deviceCapabilities": {
    "sheetDetectionSupported": true,
    "deviceType": "phone",
    "osVersion": "5.0.0(12)"
  }
}
```

## 参考文档

- [API开发指南](references/vision-documentscanner.md)
- [API参考说明](references/vision-document-scanner.md)

## 完整示例代码

- [ArkTS示例（入口页面）](assets/MainPage.ets)
- [ArkTS示例（扫描页面）](assets/DocDemoPage.ets)
- [配置文件示例](assets/module.json5)
