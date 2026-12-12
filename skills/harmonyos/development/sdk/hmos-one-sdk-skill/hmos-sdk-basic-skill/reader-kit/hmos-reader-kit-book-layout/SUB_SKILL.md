---
name: hmos-reader-kit-book-layout
description: 构建书籍阅读器页面并动态修改阅读设置（翻页方式、字体大小、行间距、深浅色模式、文本缩放因子），支持txt/epub/mobi/azw/azw3格式书籍的分页排版与进度感知，仅支持ArkTS且API版本>=5.0.4(16)，书籍文件需提前导入应用沙箱目录，适用于电子书阅读应用开发、个性化阅读体验配置及深浅色模式适配场景
---

# 书籍内容排版技能

## 功能描述

本技能基于HarmonyOS Reader Kit，提供书籍阅读器的构建与阅读设置的动态修改能力。通过ReadPageComponent组件、bookParser书籍解析能力和readerCore阅读核心能力，开发者可实现书籍的分页排版、翻页阅读、进度感知，以及翻页方式、字体大小、行间距、深浅色模式、文本缩放因子的动态适配。

**子功能概览**：

| 子功能 | 核心API | 说明 |
| --- | --- | --- |
| 构建阅读器 | ReadPageComponent、bookParser、readerCore.ReaderComponentController | 初始化阅读器、解析书籍、打开阅读、翻页、进度感知、资源释放 |
| 监听文本缩放因子变化 | display.on('change')、AppStorage、@StorageLink | 智慧多窗场景下检测系统文本缩放因子变化，退出并重新进入阅读页 |
| 适配深、浅色模式 | UIAbility.onConfigurationUpdate、AppStorage、@StorageLink | 监听系统颜色模式变化，动态切换阅读器主题色 |
| 修改翻页方式、字体大小及行间距 | ReaderSetting.flipMode/fontSize/lineHeight、setPageConfig | 实时修改排版属性并重新渲染界面 |

**技术特点**：
- 基于ReadPageComponent组件的声明式UI开发
- 通过ReaderComponentController控制器进行API调用
- 使用BookParserHandler进行书籍解析（支持txt/epub/mobi/azw/azw3）
- 支持异步API调用模式
- 提供页面展示和资源请求的回调监听
- 自动适配Phone、PC/2in1、Tablet设备（含横竖屏）

## 使用场景

### 触发词
- "构建阅读器"、"书籍阅读"、"阅读页"、"分页排版"
- "epub阅读"、"txt阅读"、"书籍解析"、"阅读进度"
- "监听文本缩放因子变化"、"智慧多窗场景阅读器"、"系统字体缩放监听"
- "适配深色模式"、"适配浅色模式"、"切换阅读器主题"、"阅读器夜间模式"
- "修改翻页方式"、"调整字体大小"、"修改行间距"、"设置阅读器样式"

### 能做
- 初始化和配置阅读器组件（ReadPageComponent）
- 解析txt/epub/mobi/azw/azw3格式的书籍文件
- 设置页面排版属性（字体、字号、颜色、主题背景、翻页方式、行间距等）
- 打开书籍并跳转到指定章节位置，监听阅读页面展示事件获取进度
- 手动触发翻页操作（上一页/下一页），退出时释放阅读器资源
- 获取书籍基本信息、目录和书脊内容列表
- 监听系统文本缩放因子变化，自动退出并重新进入阅读页
- 监听系统深色/浅色模式变化，自动切换阅读器主题色
- 动态修改翻页方式（仿真/横滑）、字体大小、行间距并实时更新界面

### 绝不做
- 不支持PDF、Word等其他格式书籍
- 不支持书籍内容的编辑和修改
- 不支持书籍文件的下载和网络加载（需提前导入到沙箱目录）
- 不支持书籍内容的搜索、笔记标注、音频朗读功能
- 不支持并发打开多本书籍（同一书籍文件禁止并发调用getDefaultHandler）
- 不直接修改系统级的文本缩放设置和颜色模式设置
- 不在阅读页内部直接调用setPageConfig处理缩放因子变化（需退出后重新进入）
- 不处理非颜色模式的配置变化（如语言、分辨率等）
- 不处理自定义主题配色方案（仅支持深色/浅色两种模式）

### 补充
- 书籍文件必须提前导入到应用沙箱目录（context.filesDir）
- 初始化接口init必须优先于其他接口调用
- registerBookParser必须在startPlay之前调用
- 相同路径的书籍文件禁止并发调用getDefaultHandler
- 视口宽度（viewPortWidth）和高度（viewPortHeight）需根据设备实际情况获取
- 监听文本缩放因子变化和适配深浅色模式的前提是已完成阅读器构建
- API起始版本：5.0.4(16)，支持元服务使用

## 调用规范和规则

### 输入约束
- 书籍文件格式：txt、epub、mobi、azw、azw3
- 书籍文件路径：必须是应用沙箱目录下的本地路径（context.filesDir）
- spineIndex参数：必须是从SpineItem.index获取的有效索引（从0开始）
- domPos参数：字符串类型，可为空字符串表示从头开始
- 视口尺寸：viewPortWidth和viewPortHeight必须根据设备实际情况设置（单位：px）
- 字体颜色：16进制颜色值只支持6位（不支持透明度），rgba颜色值透明度只支持1
- 翻页模式：flipMode只支持'0'（仿真）和'1'（横滑）
- fontSize值：有效正整数，单位px，建议范围12-36
- lineHeight值：有效正数，建议范围1.0-3.0，行高系数（实际行高=fontSize*lineHeight）
- colorMode值：ConfigurationConstant.ColorMode枚举值

### 执行约束
- API调用顺序：必须按照 init -> registerBookParser -> startPlay 的顺序执行
- 资源管理：退出阅读器时必须调用releaseBook释放资源
- 回调注册：必须在初始化完成后注册回调监听器
- 并发限制：同一书籍文件路径禁止并发调用getDefaultHandler
- 文本缩放因子比对必须使用!==严格不等比较
- 监听注册必须在aboutToAppear中完成，注销必须在aboutToDisappear中完成
- 重新进入阅读页必须在上级页面的onPageShow生命周期中触发
- onConfigurationUpdate回调中colorMode变化后需立即调用setPageConfig
- setPageConfig建议用户交互触发，避免连续高频调用（间隔500ms以上）

### 内容约束
- 禁止使用无效的书籍文件路径和超出范围的spineIndex值
- 禁止在未初始化时调用控制器其他接口
- 禁止在未注册解析器时调用startPlay
- 禁止硬编码视口尺寸（必须根据设备获取）
- 禁止在监听回调中直接调用setPageConfig进行缩放因子排版（需退出后重新进入）
- 禁止使用异步方式处理缩放因子变化（必须立即退出阅读页）
- 禁止跳过AppStorage状态通知直接操作页面跳转
- 禁止使用8位16进制颜色值或透明度不为1的rgba值
- 禁止硬编码颜色值（应根据colorMode动态设置）
- 禁止使用undefined或null作为ReaderSetting参数

### 降级约束
- 书籍文件不存在：提示用户导入书籍文件到沙箱目录
- 书籍格式不支持：提示用户支持的格式列表（txt/epub/mobi/azw/azw3）
- 书籍解析失败：检查书籍文件完整性，尝试重新导入
- 初始化失败：检查API版本是否>=5.0.4(16)，尝试重试
- display.getDefaultDisplaySync()调用失败：使用默认值1.0作为缩放因子
- display.on监听注册失败：记录错误日志并继续运行（不阻塞阅读功能）
- 系统未触发颜色模式变化：保持当前主题不变
- setPageConfig调用失败：记录错误日志，保持当前主题
- 颜色值格式错误：使用默认颜色（浅色模式：白色背景，黑色字体）

## 调用流程和步骤

### 子功能1：构建阅读器

**前置校验**：
1. 检查HarmonyOS API版本是否>=5.0.4(16)
2. 检查书籍文件是否已导入到应用沙箱目录
3. 检查设备屏幕尺寸是否可获取

**步骤1：导入模块和声明变量**

```typescript
import { bookParser, ReadPageComponent, readerCore } from '@kit.ReaderKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct ReaderPage {
  private readerComponentController: readerCore.ReaderComponentController =
    new readerCore.ReaderComponentController();
  private readerSetting: readerCore.ReaderSetting = {
    fontName: '系统字体',
    fontPath: '',
    fontSize: 18,
    fontColor: '#000000',
    fontWeight: 400,
    lineHeight: 1.9,
    nightMode: false,
    themeColor: 'rgba(248, 249, 250, 1)',
    themeBgImg: '',
    flipMode: '0',
    scaledDensity: display.getDefaultDisplaySync().scaledDensity > 0 ?
      display.getDefaultDisplaySync().scaledDensity : 1,
    viewPortWidth: 1260,
    viewPortHeight: 2720,
  };
  private bookParserHandler: bookParser.BookParserHandler | null = null;
  @State isLoading: boolean = true;
}
```

**步骤2：初始化阅读器、注册监听器并打开书籍**

```typescript
aboutToAppear(): void {
  let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
  let filePath: string = `${context.filesDir}/abc.epub`;
  this.registerListener();
  this.startPlay(filePath, 0, '');
}

private registerListener(): void {
  this.readerComponentController.on('pageShow', (data: readerCore.PageDataInfo): void => {
    if (data.state === readerCore.PageState.PAGE_ON_SHOW) {
      this.isLoading = false;
      // 保存阅读进度：data.resourceIndex和data.startDomPos
    }
  });
}

private async startPlay(filePath: string, spineIndex: number, domPos: string): void {
  try {
    let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    // 并行执行初始化和解析
    let result: [bookParser.BookParserHandler, void] =
      await Promise.all([bookParser.getDefaultHandler(filePath), this.readerComponentController.init(context)]);
    this.bookParserHandler = result[0];
    this.readerComponentController.setPageConfig(this.readerSetting);
    this.readerComponentController.registerBookParser(this.bookParserHandler);
    await this.readerComponentController.startPlay(spineIndex || 0, domPos);
  } catch (err) {
    let error = err as BusinessError;
    hilog.error(0x0000, 'ReaderPage', `startPlay failed, code: ${error.code}, message: ${error.message}`);
  }
}

aboutToDisappear(): void {
  this.readerComponentController.off('pageShow');
  this.readerComponentController.releaseBook();
  this.bookParserHandler = null;
}
```

**步骤3：构建ReadPageComponent组件**

```typescript
build() {
  Stack() {
    ReadPageComponent({
      controller: this.readerComponentController,
      readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
        if (err) {
          hilog.error(0x0000, 'ReaderPage', `readerCallback failed, code: ${err.code}`);
          return;
        }
        this.readerComponentController = data;
      }
    })
  }
  .width('100%')
  .height('100%')
}
```

**步骤4（可选）：手动翻页与获取书籍信息**

```typescript
// 翻页：flipPage(true)下一页，flipPage(false)上一页
this.readerComponentController.flipPage(true);

// 获取书籍信息
let bookInfo = this.bookParserHandler.getBookInfo();
let catalogList = this.bookParserHandler.getCatalogList();
let spineList = this.bookParserHandler.getSpineList();
```

### 子功能2：监听文本缩放因子变化

**前置校验**：
1. 确认阅读器已构建完成，ReaderComponentController已初始化
2. 确认ReaderSetting对象已创建并设置scaledDensity属性
3. 确认上级页面已配置@StorageLink监听isDensityChange状态

**步骤1：在阅读页aboutToAppear中注册display监听**

```typescript
import { display } from '@kit.ArkUI';

private screenDensityCallBack: Callback<number> | null = null;

aboutToAppear(): void {
  this.registerScreenDensityChange();
}

registerScreenDensityChange(): void {
  try {
    this.screenDensityCallBack = (data: number) => {
      try {
        let scaledDensity = display.getDefaultDisplaySync().scaledDensity;
        if (scaledDensity !== this.readerSetting.scaledDensity) {
          AppStorage.setOrCreate('isDensityChange', true);
          this.getUIContext().getRouter().back();
        }
      } catch (err) {
        hilog.error(0x0000, 'testTag', `Failed to get scaledDensity: ${err.message}`);
      }
    };
    display.on('change', this.screenDensityCallBack);
  } catch (err) {
    hilog.error(0x0000, 'testTag', `Failed to register listener: ${err.message}`);
  }
}

aboutToDisappear(): void {
  if (this.screenDensityCallBack) {
    display.off('change', this.screenDensityCallBack);
  }
}
```

**步骤2：在上级页面监听状态并重新进入阅读页**

```typescript
@Entry
@Component
struct Index {
  @StorageLink('isDensityChange') isDensityChange: boolean = false;

  onPageShow(): void {
    if (this.isDensityChange) {
      this.jumper();
      AppStorage.setOrCreate('isDensityChange', false);
    }
  }

  private jumper(): void {
    this.getUIContext().getRouter().pushUrl({ url: "pages/Reader" });
  }
}
```

### 子功能3：适配深、浅色模式

**前置校验**：
1. 确认已导入@kit.ReaderKit、@kit.AbilityKit模块
2. 确认已构建阅读器（已调用init接口）
3. 确认ReaderComponentController实例有效

**步骤1：在UIAbility中监听系统配置变化**

```typescript
import { Configuration, UIAbility } from '@kit.AbilityKit';

export default class EntryAbility extends UIAbility {
  onConfigurationUpdate(newConfig: Configuration): void {
    if (newConfig.colorMode !== undefined) {
      AppStorage.setOrCreate('colorMode', newConfig.colorMode);
    }
  }
}
```

**步骤2：阅读页监听colorMode变化并更新主题**

```typescript
import { ConfigurationConstant } from '@kit.AbilityKit';

@StorageLink('colorMode') @Watch('colorModeChange') colorMode: ConfigurationConstant.ColorMode =
  ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;

colorModeChange() {
  try {
    if (this.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET) {
      return;
    }
    if (this.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
      // 深色模式：白色字体，深色背景
      this.readerSetting.nightMode = true;
      this.readerSetting.fontColor = '#ffffff';
      this.readerSetting.themeColor = '#202224';
    } else {
      // 浅色模式：黑色字体，浅色背景
      this.readerSetting.nightMode = false;
      this.readerSetting.fontColor = '#000000';
      this.readerSetting.themeColor = '#FFFFFF';
    }
    this.readerComponentController.setPageConfig(this.readerSetting);
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'ReaderColorMode', `Error code: ${err.code}, message: ${err.message}`);
    // 降级处理：使用默认浅色主题
    this.readerSetting.nightMode = false;
    this.readerSetting.fontColor = '#000000';
    this.readerSetting.themeColor = '#FFFFFF';
    this.readerComponentController.setPageConfig(this.readerSetting);
  }
}
```

### 子功能4：修改翻页方式、字体大小及行间距

**前置校验**：
1. 检查ReaderComponentController是否已初始化（已调用init接口）
2. 检查书籍解析器是否已注册（已调用registerBookParser接口）
3. 验证flipMode、fontSize、lineHeight值是否符合规范

**步骤1：修改排版属性并调用setPageConfig**

```typescript
import { readerCore } from '@kit.ReaderKit';
import { BusinessError } from '@kit.BasicServicesKit';

private updateFlipMode(mode: string): void {
  if (mode === '0' || mode === '1') {
    this.readerSetting.flipMode = mode;
    this.applySettings();
  }
}

private updateFontSize(size: number): void {
  if (size >= 12 && size <= 36) {
    this.readerSetting.fontSize = size;
    this.applySettings();
  }
}

private updateLineHeight(height: number): void {
  if (height >= 1.0 && height <= 3.0) {
    this.readerSetting.lineHeight = height;
    this.applySettings();
  }
}

private applySettings(): void {
  try {
    this.readerComponentController.setPageConfig(this.readerSetting);
    hilog.info(0x0000, 'testTag', 'Settings applied successfully');
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'testTag', `Failed: code ${err.code}, message ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 401 | 参数错误 | 检查ReaderSetting对象字段是否完整，颜色值格式是否正确，flipMode/fontSize/lineHeight值是否合法 |
| 1400001 | Invalid display or screen | 检查设备屏幕状态，确保屏幕正常工作 |
| 1016900002 | ReadPageComponent未初始化 | 先调用init接口初始化控制器 |
| 1016900003 | 无效请求 | 重试操作或检查API调用顺序和参数值 |
| 1016900999 | 其他错误 | 查看详细日志，根据具体错误信息处理 |
| 1016910001 | 无效的spine item | 检查书籍内容资源索引是否有效 |
| 1016910002 | 异常的内容资源数据 | 检查书籍文件完整性 |
| 1016910003 | spine item资源数据超出范围 | 检查资源数据是否在解析范围内 |
| 1017000001 | 书籍解析器未初始化 | 先调用getDefaultHandler初始化解析器 |
| 1017010001 | 无效的spine item | 检查书籍内容资源索引 |
| 1017010003 | 书籍格式异常 | 检查书籍格式是否为txt/epub/mobi/azw/azw3 |
| 1017010004 | 文件不存在 | 检查书籍文件是否导入到沙箱目录 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ReaderKit": ">=5.0.4(16)",
    "@kit.ArkUI": ">=5.0.0",
    "@kit.AbilityKit": ">=5.0.0",
    "@kit.BasicServicesKit": ">=5.0.0",
    "@kit.PerformanceAnalysisKit": ">=5.0.0"
  }
}
```

### 环境要求
- HarmonyOS API版本：>=5.0.4(16)
- 设备类型：Phone、PC/2in1、Tablet
- 支持元服务使用
- 语言支持：仅支持ArkTS

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.ReaderKit'
```
解决方法：确保HarmonyOS API版本>=5.0.4(16)，Reader Kit从该版本开始提供。

**问题2：视口尺寸设置错误导致排版错乱**
解决方法：viewPortWidth和viewPortHeight必须根据设备实际屏幕尺寸获取，不要硬编码固定值。

**问题3：书籍文件找不到（Error code: 1017010004）**
解决方法：书籍文件必须提前导入到应用沙箱目录（context.filesDir），路径格式：`${context.filesDir}/书籍文件名`。

**问题4：初始化顺序错误（Error code: 1016900002）**
解决方法：必须先调用init接口初始化控制器，再调用setPageConfig、registerBookParser、startPlay等接口。

**问题5：并发调用getDefaultHandler导致数据异常**
解决方法：相同书籍文件路径禁止并发调用getDefaultHandler，确保串行调用。

**问题6：找不到ConfigurationConstant模块**
解决方法：确保导入@kit.AbilityKit模块：`import { Configuration, UIAbility, ConfigurationConstant } from '@kit.AbilityKit';`

**问题7：setPageConfig属性不存在**
解决方法：确保正确导入readerCore模块：`import { readerCore } from '@kit.ReaderKit';`

**问题8：@Watch或@StorageLink装饰器未生效**
解决方法：确保@Watch装饰器参数与回调函数名称一致，@StorageLink参数为字符串类型的AppStorage键名。

**问题9：Callback类型未从@kit.ArkUI导出**
```
error TS2305: Module '"@kit.ArkUI"' has no exported member 'Callback'.
```
解决方法：`Callback<T>`是ArkUI框架的全局类型，无需（也不能）从`@kit.ArkUI`导入。导入语句应写为`import { display } from '@kit.ArkUI';`，类型注解直接使用`Callback<number>`即可。不要写`import { display, Callback } from '@kit.ArkUI';`。

**问题10：使用了common.UIAbilityContext但未导入common**
```
error: Cannot find name 'common'.
```
解决方法：当通过`this.getUIContext().getHostContext() as common.UIAbilityContext`获取上下文时，必须导入common：`import { common } from '@kit.AbilityKit';`（或与其他AbilityKit类型合并导入，如`import { common, ConfigurationConstant } from '@kit.AbilityKit';`）。

## 常见问题与解决方法

### Q1：如何将书籍文件导入到应用沙箱目录？
书籍文件必须提前导入到沙箱目录才能被解析器访问。使用文件管理API将书籍文件复制到`context.filesDir`目录，或在应用启动时从网络下载到沙箱目录。

### Q2：如何保存和恢复阅读进度？
在pageShow回调中获取PageDataInfo数据（包含resourceIndex和startDomPos），将其保存到本地存储（如Preferences）。下次打开书籍时使用保存的数据调用startPlay接口恢复进度。

### Q3：如何支持自定义字体？
将字体文件（.ttf、.woff2、.otf格式）放到resources/rawfile文件夹或沙箱目录，在ReaderSetting.fontPath中设置字体文件路径，注册resourceRequest回调监听器返回字体文件的ArrayBuffer数据。

### Q4：监听文本缩放因子变化后为何需要退出重新进入？
文本缩放因子变化后，直接在阅读页内部调用setPageConfig无法完全生效。需要通过AppStorage通知上级页面，退出阅读页后重新进入，在重新构建时使用最新的scaledDensity值。

### Q5：深色模式下仿真翻页背面颜色不正确？
确保深色模式下设置nightMode为true，themeColor设置为深色值（如'#202224'），且颜色值为6位16进制格式。

### Q6：颜色值格式错误导致setPageConfig失败？
使用6位16进制颜色值（如'#ffffff'，不支持透明度）或rgba格式且透明度为1（如'rgba(255, 255, 255, 1)'），避免使用8位16进制或透明度不为1的rgba值。

### Q7：多次调用setPageConfig导致性能问题？
避免连续高频调用，建议间隔500ms以上。合理设置防抖逻辑，一次性修改多个属性后再调用setPageConfig。

### Q8：如何处理横竖屏切换？
监听设备屏幕方向变化事件，获取新的屏幕尺寸和scaledDensity值，调用setPageConfig接口更新ReaderSetting中的viewPortWidth、viewPortHeight和scaledDensity，阅读器会自动重新排版。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "subFunction": "build_reader | monitor_density | color_mode | page_config",
  "apiUsed": [
    "bookParser.getDefaultHandler",
    "readerCore.ReaderComponentController.init",
    "readerCore.ReaderComponentController.setPageConfig",
    "readerCore.ReaderComponentController.registerBookParser",
    "readerCore.ReaderComponentController.startPlay",
    "readerCore.ReaderComponentController.on('pageShow')",
    "readerCore.ReaderComponentController.releaseBook",
    "ReadPageComponent",
    "display.on('change')",
    "AppStorage.setOrCreate",
    "@StorageLink"
  ],
  "bookInfo": {
    "title": "书籍名称",
    "author": "作者",
    "format": "epub"
  },
  "readerSetting": {
    "flipMode": "0",
    "fontSize": 18,
    "lineHeight": 1.9,
    "nightMode": false,
    "fontColor": "#000000",
    "themeColor": "#FFFFFF",
    "scaledDensity": 1.0
  },
  "currentProgress": {
    "resourceIndex": 0,
    "startDomPos": "章节内位置标识",
    "state": "PAGE_ON_SHOW"
  }
}
```

## 参考文档

- [构建阅读器开发指南](references/reader-read-page-guide.md)
- [bookParser（书籍解析能力）API参考](references/reader-book-parser.md)
- [readerCore（阅读核心能力）API参考](references/reader-read-core.md)
- [ReadPageComponent（阅读页组件）API参考](references/reader-api-readpagecomponent.md)
- [监听文本缩放因子变化开发指南](references/reader-setting-scaled-density.md)
- [适配深、浅色模式开发指南](references/reader-setting-color-mode.md)
- [修改翻页方式、字体大小及行间距开发指南](references/reader-setting-other.md)
- [ArkTS API错误码参考](references/reader-error-code.md)

## 完整示例代码

### 子功能1：构建阅读器
- [阅读器页面完整示例](assets/reader-page-example.ets) - 包含完整的阅读器页面实现，含初始化、解析、翻页、进度感知、资源释放
- [阅读进度保存和恢复示例](assets/progress-save-example.ets) - 使用Preferences保存和恢复阅读进度

### 子功能2：监听文本缩放因子变化
- [监听缩放因子变化示例](assets/reader-monitor-density.ets) - 包含阅读页监听和上级页面重新进入逻辑

### 子功能3：适配深、浅色模式
- [适配深浅色模式示例](assets/reader-color-mode-example.ets) - 包含UIAbility监听和阅读页主题切换逻辑

### 子功能4：修改翻页方式、字体大小及行间距
- [修改阅读器排版属性示例](assets/example_reader_setting.ets) - 包含翻页方式、字体大小、行间距的动态修改和错误处理
