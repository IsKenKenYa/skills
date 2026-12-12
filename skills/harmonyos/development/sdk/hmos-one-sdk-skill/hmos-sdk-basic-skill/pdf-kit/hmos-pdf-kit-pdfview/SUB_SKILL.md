---
name: hmos-pdf-kit-pdfview
description: 使用PdfView预览组件实现PDF文档打开保存、基础预览、预览效果设置、关键字搜索、文本高亮、批注标记、文档切换优化和缩略图转换图片等全流程操作，基于pdfViewManager.PdfController控制器，仅支持本地沙箱路径加载且起始版本5.0.0(12)，适用于文档阅读、批注编辑、内容检索、缩略图生成场景
---

# PdfView预览组件全流程操作技能

## 功能描述

本技能提供基于PdfView预览组件的PDF文档全流程操作能力，通过pdfViewManager.PdfController控制器管理文档的加载、预览、编辑和转换。涵盖八大子功能：

- **打开和保存PDF文档**：加载本地沙箱路径PDF文档并预览，支持批注后另存
- **预览PDF文档**：使用PdfView组件渲染显示PDF内容，支持页数监听
- **设置PDF文档预览效果**：单双页布局、连续滚动、页面适配、页面跳转、缩放
- **搜索关键字**：在PDF中搜索文本并高亮显示所有匹配结果，支持跳转和清除
- **高亮显示PDF文档**：对指定页面文本设置高亮，自定义ARGB颜色
- **批注**：进入批注模式，支持高亮、下划线、删除线三种类型
- **优化PDF文档切换体验**：通过状态管理控制PdfView渲染时机，避免视觉跳变
- **PDF缩略图转换为图片**：将PDF指定页面转换为PixelMap并保存为JPEG图片

**核心API**：pdfViewManager.PdfController（loadDocument、saveDocument、releaseDocument、setPageLayout、setPageFit、goToPage、setPageZoom、searchKey、setHighlightText、enableAnnotation、getPagePixelMap等）

**适用版本**：HarmonyOS API 5.0.0(12)及以上
**系统能力**：SystemCapability.OfficeService.PDFService.Core

## 使用场景

### 触发词
- "打开PDF文档" / "预览PDF文件" / "保存PDF文档"
- "设置PDF预览效果" / "PDF页面布局" / "PDF页面跳转" / "PDF页面缩放"
- "搜索PDF关键字" / "PDF关键字高亮"
- "高亮PDF文本" / "标记PDF重点"
- "PDF批注" / "高亮文本" / "下划线标记" / "删除线批注"
- "PDF文档切换" / "优化PDF切换体验"
- "PDF转图片" / "PDF缩略图"

### 能做
- 加载本地沙箱路径的PDF文档进行预览
- 保存带有批注的PDF文档到指定路径
- 设置单双页布局、连续滚动、页面适配模式
- 跳转到指定页面并设置缩放比例（0.1~10）
- 搜索关键字并高亮显示，跳转指定结果，清除搜索高亮
- 对指定页面文本设置高亮（自定义ARGB颜色）
- 进入批注模式（高亮、下划线、删除线），自定义批注颜色
- 通过状态管理优化多文档切换时的视觉体验
- 将PDF指定页面转换为PixelMap并保存为JPEG图片

### 绝不做
- 不支持直接打开网络URL的PDF文件（需先下载到本地）
- 不支持同时加载多个PDF文档到同一个PdfController
- 不支持覆盖保存到正在预览的文档（需创建临时文档过渡）
- 不支持在文档未加载时调用预览设置或搜索API
- 不支持跨页面批量高亮（需逐页调用）
- 不与searchKey和setHighlightText同时使用（两者互斥）
- 不支持批量转换整个PDF文档的所有页面（需逐页调用）
- 不处理PDF文档创建或格式转换（仅预览、编辑和缩略图）

### 补充
- 文件路径必须使用应用沙箱路径（context.filesDir、context.tempDir）；推荐将rawfile中的示例PDF拷贝到filesDir后加载，保证可读可写
- 获取Context推荐使用`this.getUIContext().getHostContext() as Context`，避免在组件中直接使用已废弃的getContext写法
- loadDocument不支持重复调用，二次调用前必须先调用releaseDocument
- 监听器注册时机：registerPageCountChangedListener**必须在loadDocument之前**调用一次；registerPageChangedListener、registerScaleChangedListener、registerPageFitChangedListener等**建议在loadDocument成功之后**注册，避免在控制器未就绪时调用
- 文档加载完成后不要立即设置PDF预览方式（建议在按钮点击事件中设置）
- 缩放比例超出范围时系统自动调整为边界值（大于10取10，小于0.1取0.1）
- 高亮颜色使用ARGB格式（0xAARRGGBB），搜索英文字符不区分大小写
- 批注默认颜色为白色（0xFFFFFFFF），批注操作需用户手动选择文本
- ArkTS strict模式下catch变量为unknown类型，访问message/code前需`const err = e as BusinessError`转换

## 调用规范和规则

### 输入约束
- 文件路径：必须是有效的沙箱路径字符串，仅支持.pdf格式
- 文件大小：建议不超过200MB，页数建议不超过500页
- 密码参数：可选，仅对加密PDF有效，默认空字符串
- 初始页码：可选，默认0（第一页），必须小于总页数
- 页面索引：≥0且小于总页数
- 缩放比例：0.1~10（超出自动调整）
- 颜色值：ARGB格式，范围0x00000000~0xFFFFFFFF
- 搜索关键字：1~500字符，不支持跨页面字符串
- 批注类型：仅支持HIGHLIGHT、UNDERLINE、STRIKETHROUGH
- 图片质量：0-100，建议98

### 执行约束
- 最大加载耗时：取决于文件大小，建议10秒内完成
- loadDocument不支持重复调用，必须先releaseDocument
- registerPageCountChangedListener必须在loadDocument前调用一次
- API调用顺序：loadDocument → 预览设置/搜索/高亮/批注 → releaseDocument
- 切换文档时：releaseDocument → loadDocument → setPageFit
- 同一时间只能启用一种批注类型
- searchKey与setHighlightText互斥，新搜索会中断旧高亮

### 内容约束
- 禁止使用网络URL加载代码
- 禁止在文档未加载时调用预览设置或搜索API
- 禁止在loadDocument回调中立即设置预览效果
- 禁止pageIndex超出文档页数范围
- 禁止与searchKey和setHighlightText同时使用
- 禁止使用UNKNOWN等不支持的批注类型
- 禁止在build方法中调用loadDocument

### 降级约束
- 文件不存在/读取失败：loadDocument返回PARSE_ERROR_FILE，提示用户检查文件路径与读写权限
- 文件格式不支持：loadDocument返回PARSE_ERROR_FORMAT，提示用户确认文件为标准PDF
- 密码错误：loadDocument返回PARSE_ERROR_PASSWORD，提示用户输入正确密码
- 处理程序冲突：loadDocument返回PARSE_ERROR_HANDLER，提示先releaseDocument释放旧文档
- 权限不足：以BusinessError异常形式抛出（非loadDocument返回值），需try/catch捕获并提示用户检查文件读写权限
- 页面索引超限：自动调整到有效范围或提示用户
- 缩放比例超限：自动调整到边界值（0.1或10）
- 搜索无结果：回调返回0，提示用户关键字不存在，不执行跳转
- 文本未找到：保持原状态，不显示高亮（API不返回错误）
- 文档切换失败：显示错误提示，保持当前文档或显示空白界面

> ⚠️ ParseResult枚举仅包含：PARSE_SUCCESS(0)、PARSE_ERROR_FILE(1)、PARSE_ERROR_FORMAT(2)、PARSE_ERROR_PASSWORD(3)、PARSE_ERROR_HANDLER(4)、PARSE_ERROR_CERT(5)。**不存在** PARSE_ERROR_PERMISSION / PARSE_ERROR_UNKNOWN，引用将导致编译错误。权限类问题以BusinessError异常抛出，需通过try/catch捕获。

## 调用流程和步骤

### 子功能1：打开和保存PDF文档

**核心步骤**：创建PdfController → loadDocument加载 → PdfView渲染 → saveDocument保存 → releaseDocument释放

**关键代码**：
```typescript
import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
private context = this.getUIContext().getHostContext() as Context;
private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;

// 加载文档
async loadPdfDocument(): Promise<void> {
  const filePath = this.context.resourceDir + '/input.pdf';
  this.loadResult = await this.controller.loadDocument(filePath);
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    hilog.info(0x0000, 'PdfView', `加载成功，页数: ${this.controller.getPageCount()}`);
  }
}

// 保存文档（需创建临时文件过渡，不可覆盖原文件）
async savePdfDocument(): Promise<void> {
  const savePath = this.context.filesDir + '/save.pdf';
  const result = await this.controller.saveDocument(savePath);
  hilog.info(0x0000, 'PdfView', `保存${result === 1 ? '成功' : '失败'}`);
}
```

**注意事项**：文档不可同时读写，如需覆盖回原文档必须先复制到临时路径再保存。

**文件准备（推荐模式）**：示例PDF应放在`entry/src/main/resources/rawfile/`下，首次加载时拷贝到filesDir再加载，保证可读可写：
```typescript
private ensureFileInSandbox(rawfileName: string, sandboxPath: string): boolean {
  try {
    if (fileIo.accessSync(sandboxPath)) {
      return true;
    }
    const content: Uint8Array = this.context.resourceManager.getRawFileContentSync(rawfileName);
    const fd = fileIo.openSync(sandboxPath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(fd.fd, content.buffer);
    fileIo.closeSync(fd.fd);
    return true;
  } catch (e) {
    const err = e as BusinessError;
    hilog.error(0x0000, 'PdfView', `ensureFile failed: ${err.code} ${err.message}`);
    return false;
  }
}
// 调用：const path = `${context.filesDir}/sample.pdf`; this.ensureFileInSandbox('sample.pdf', path);
```

### 子功能2：预览PDF文档

**核心步骤**：创建PdfController → 注册页数监听 → loadDocument → 渲染PdfView组件 → aboutToDisappear释放

**关键代码**：
```typescript
aboutToAppear(): void {
  let filePath = this.context.resourceDir + '/input.pdf';
  (async () => {
    // 该监听必须在loadDocument之前调用一次
    this.controller.registerPageCountChangedListener((pageCount: number) => {
      hilog.info(0x0000, 'PdfPreview', `文档共${pageCount}页`);
    });
    this.loadResult = await this.controller.loadDocument(filePath);
    // 注意：这里刚加载文档，请不要立即设置PDF预览方式
  })();
}

build() {
  Row() {
    PdfView({
      controller: this.controller,
      pageFit: pdfService.PageFit.FIT_WIDTH,
      showScroll: true
    })
      .id('pdfview_app_view')
      .layoutWeight(1);
  }
}

aboutToDisappear(): void {
  this.controller.releaseDocument();
}
```

### 子功能3：设置PDF文档预览效果

**核心步骤**：确保文档已加载 → 在按钮点击事件中调用setPageLayout/setPageContinuous/setPageFit/goToPage/setPageZoom

**关键代码**：
```typescript
// 设置预览模式（在按钮点击中调用，不要在loadDocument回调中立即设置）
Button('setPreviewMode').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.setPageLayout(pdfService.PageLayout.LAYOUT_SINGLE); // 单页布局
    this.controller.setPageContinuous(true);  // 连续滚动
    this.controller.setPageFit(pdfService.PageFit.FIT_PAGE); // 页面适配
  }
})

// 跳转到第11页（索引从0开始）
Button('goToPage').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.goToPage(10);
  }
})

// 页面放大2倍（范围0.1~10，超出自动调整）
Button('zoomPage2').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.setPageZoom(2);
  }
})
```

**获取当前状态**：getPageLayout()、isPageContinuous()、getPageFit()、getPageZoom()、getPageIndex()

### 子功能4：搜索关键字

**核心步骤**：确保文档已加载 → searchKey搜索并获取匹配总数 → setSearchIndex跳转 → getSearchIndex获取索引 → clearSearch清除

**关键代码**：
```typescript
private searchIndex = 0;
private charCount = 0;

// 搜索关键字（英文字符不区分大小写）
Button('searchKey').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.searchKey('C++', (index: number) => {
      this.charCount = index; // 匹配总数
      hilog.info(0x0000, 'PdfPage', `找到${index}个匹配`);
    });
  }
})

// 上一个/下一个
Button('上一个').onClick(() => {
  if (this.searchIndex > 0) {
    this.controller.setSearchIndex(--this.searchIndex); // 自动跳转
  }
})
Button('下一个').onClick(() => {
  if (this.searchIndex < this.charCount - 1) {
    this.controller.setSearchIndex(++this.searchIndex);
  }
})

// 清除搜索高亮（等价于搜索空字符串）
Button('clearSearch').onClick(() => {
  this.controller.clearSearch();
})
```

### 子功能5：高亮显示PDF文档

**核心步骤**：确保文档已加载 → 校验页码范围 → setHighlightText设置高亮（与searchKey互斥）

**关键代码**：
```typescript
// 高亮指定页面文本（pageIndex从0开始，color为ARGB格式）
Button('setHighlightText').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    const pageIndex = 0;
    const textArray: string[] = ['白皮书', '关键技术'];
    const color: number = 0xAAF9CC00; // 半透明黄色
    this.controller.setHighlightText(pageIndex, textArray, color);
  }
})
```

**注意事项**：
- setHighlightText与searchKey功能互斥，执行高亮会中断搜索
- 高亮效果仅预览显示，不保存到PDF文件
- 文本匹配区分大小写，释放文档后高亮丢失

### 子功能6：批注

**核心步骤**：确保文档已加载 → enableAnnotation进入批注模式 → 用户手动选择文本 → disableAnnotation退出

**关键代码**：
```typescript
import { pdfViewManager } from '@kit.PDFKit';

// 进入高亮批注模式
Button('高亮批注').onClick(() => {
  if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.enableAnnotation(
      pdfViewManager.SupportedAnnotationType.HIGHLIGHT,
      0xAAEEEEEE // ARGB颜色
    );
  }
})

// 进入下划线批注模式
Button('下划线批注').onClick(() => {
  this.controller.enableAnnotation(
    pdfViewManager.SupportedAnnotationType.UNDERLINE, 0xAA666666);
})

// 进入删除线批注模式
Button('删除线批注').onClick(() => {
  this.controller.enableAnnotation(
    pdfViewManager.SupportedAnnotationType.STRIKETHROUGH, 0xAAFF0000);
})

// 退出批注模式
Button('disableAnnotation').onClick(() => {
  this.controller.disableAnnotation();
})
```

**注意事项**：批注需用户在PdfView中手动选择文本，批注可通过saveDocument保存到文件。

### 子功能7：优化PDF文档切换体验

**核心步骤**：准备多个PDF路径 → @State isLoading控制渲染时机 → releaseDocument释放 → loadDocument加载新文档 → setPageFit设置适配

**关键代码**：
```typescript
@State isLoading: boolean = false;
private switchFlag: boolean = true;

// 切换文档
Button('SwitchDocument').onClick(async () => {
  this.switchFlag = !this.switchFlag;
  let filePath = this.switchFlag ? this.filePath1 : this.filePath2;

  this.controller.releaseDocument(); // 必须先释放当前文档
  this.isLoading = true; // 显示加载界面，隐藏PdfView

  let loadResult = await this.controller.loadDocument(filePath);
  this.isLoading = false; // 加载完成，显示PdfView

  if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
    this.controller.setPageFit(pdfService.PageFit.FIT_WIDTH);
  }
})

build() {
  Stack({ alignContent: Alignment.TopStart }) {
    if (!this.isLoading) {
      PdfView({ controller: this.controller, pageFit: pdfService.PageFit.FIT_WIDTH })
        .width('100%').height('100%')
    } else {
      Column() { Text('加载中...').fontSize(20) }
        .width('100%').height('100%').justifyContent(FlexAlign.Center)
    }
  }
}
```

### 子功能8：PDF缩略图转换为图片

**核心步骤**：loadDocument加载 → getPagePixelMap获取缩略图 → image.createImagePacker打包 → fileIo写入文件 → releaseDocument释放

**关键代码**：
```typescript
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';

// 获取PDF页面缩略图（isSync: true同步, false异步）
async getPageThumbnail(pageIndex: number): Promise<image.PixelMap | null> {
  if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) return null;
  const pageCount = this.controller.getPageCount();
  if (pageIndex < 0 || pageIndex >= pageCount) return null;
  return await this.controller.getPagePixelMap(pageIndex, false);
}

// 将PixelMap保存为JPEG图片
async pixelMapToImageFile(pixelMap: image.PixelMap, outputPath: string): Promise<boolean> {
  const packOpts: image.PackingOption = { format: 'image/jpeg', quality: 98 };
  const imagePackerApi = image.createImagePacker();
  const buffer: ArrayBuffer = await imagePackerApi.packToData(pixelMap, packOpts);
  const file = fileIo.openSync(outputPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
  await fileIo.write(file.fd, buffer);
  await fileIo.close(file.fd);
  return true;
}
```

## 错误码说明

PDF Kit的错误分为两类，务必区分使用：**ParseResult是loadDocument的Promise返回值**，**BusinessError是接口异常抛出（需try/catch捕获）**。

### ParseResult（loadDocument返回值，pdfService.ParseResult枚举）

| 枚举值 | 数值 | 说明 | 解决方法 |
|-------------|------|---------|---------|
| PARSE_SUCCESS | 0 | 文档加载成功 | 正常处理 |
| PARSE_ERROR_FILE | 1 | 文件错误（不存在/读取失败） | 检查文件路径是否存在、是否有读权限 |
| PARSE_ERROR_FORMAT | 2 | 格式错误 | 确认文件为标准PDF格式 |
| PARSE_ERROR_PASSWORD | 3 | 密码错误 | 在loadDocument第二参数传入正确password |
| PARSE_ERROR_HANDLER | 4 | 处理程序错误 | 先调用releaseDocument释放旧文档再加载 |
| PARSE_ERROR_CERT | 5 | 证书错误 | 检查文件证书状态，可能文件损坏 |

### saveDocument返回值（Promise\<number\>）

| 返回值 | 说明 | 解决方法 |
|--------|------|---------|
| 1 | 保存成功 | 正常处理 |
| 0 | 保存失败 | 检查保存路径（沙箱路径）与读写权限 |

### BusinessError异常码（接口调用抛出，需try/catch捕获）

| 错误码 | 说明 | 解决方法 |
|--------|------|---------|
| 17100001 | PDF文档未加载 | 先调用loadDocument加载PDF文档 |
| 17100002 | 页面索引越界 | 确保pageIndex在0到getPageCount()-1范围内 |
| 17100003 | 文件读取失败 | 检查文件路径和权限 |
| 17100004 | 内存不足 | 调用releaseDocument释放已加载文档 |
| 401 | 无效输入参数 | 检查参数类型与取值是否正确 |

> ⚠️ 常见误区：**不要**把`17100001`~`17100004`当作ParseResult的值来switch判断，它们是接口（如goToPage、getPagePixelMap、setHighlightText等）抛出的BusinessError.code，必须通过`try { ... } catch (e) { const err = e as BusinessError; err.code }`捕获。

## 编译和修复问题

### 依赖声明
PDF Kit相关能力均为系统Kit，无需在oh-package.json5中声明依赖，直接import即可。以下导入语句已在API 24（6.1.1）环境编译通过：

```typescript
import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';      // 核心PDF预览
import { image } from '@kit.ImageKit';                                  // 缩略图转图片
import { fileIo } from '@kit.CoreFileKit';                              // 文件读写
import { hilog } from '@kit.PerformanceAnalysisKit';                    // 日志
import { BusinessError } from '@kit.BasicServicesKit';                  // 异常类型
import { common, Context } from '@kit.AbilityKit';                      // Context（可选）
```

> ⚠️ BusinessError必须从`@kit.BasicServicesKit`导入，**不要**使用已废弃的`@ohos.base`路径，否则在strictMode下会触发废弃告警。

### 环境要求
- HarmonyOS API版本：5.0.0(12)及以上（已在API 24 / 6.1.1环境编译验证通过）
- 开发环境：DevEco Studio 5.0及以上
- 运行环境：支持SystemCapability.OfficeService.PDFService.Core的设备
- 模型：Stage模型

### 常见编译问题

**问题1：找不到@kit.PDFKit模块**
```
Error: Cannot find module '@kit.PDFKit'
```
**解决方法**：确保HarmonyOS SDK版本为5.0.0(12)及以上，在build-profile.json5中配置正确的compileSdkVersion。

**问题2：PdfController未定义**
```
Error: PdfController is not defined
```
**解决方法**：确保正确导入pdfViewManager模块：`import { pdfViewManager } from '@kit.PDFKit';`

**问题3：文件路径错误**
```
文件加载失败: PARSE_ERROR_FORMAT
```
**解决方法**：使用沙箱路径，如context.filesDir、context.resourceDir、context.tempDir。

**问题4：loadDocument不支持重复调用**
```
Error: loadDocument不支持重复调用
```
**解决方法**：在调用loadDocument前必须先调用releaseDocument释放当前文档。

**问题5：批注类型枚举未定义**
```
Error: Property 'HIGHLIGHT' does not exist
```
**解决方法**：使用完整枚举路径`pdfViewManager.SupportedAnnotationType.HIGHLIGHT`。

**问题6：引用了不存在的ParseResult枚举值**
```
Error: Property 'PARSE_ERROR_UNKNOWN' does not exist / Property 'PARSE_ERROR_PERMISSION' does not exist
```
**解决方法**：ParseResult枚举仅包含PARSE_SUCCESS、PARSE_ERROR_FILE、PARSE_ERROR_FORMAT、PARSE_ERROR_PASSWORD、PARSE_ERROR_HANDLER、PARSE_ERROR_CERT六个值。**删除**对PARSE_ERROR_UNKNOWN、PARSE_ERROR_PERMISSION的引用；权限问题应通过try/catch捕获BusinessError处理。

**问题7：BusinessError导入路径废弃**
```
Error: '@ohos.base' is deprecated
```
**解决方法**：将`import { BusinessError } from '@ohos.base'`改为`import { BusinessError } from '@kit.BasicServicesKit'`。

## 常见问题与解决方法

### Q1：如何打开加密的PDF文档？
**解决方法**：在调用loadDocument时传入password参数：`await controller.loadDocument(filePath, 'your_password');`

### Q2：如何保存批注后的PDF文档？
**解决方法**：文档不可同时读写，需先将源文档复制到临时路径，加载临时文档，编辑批注后调用saveDocument保存到目标路径。

### Q3：为什么第二次加载文档失败？
**解决方法**：loadDocument不支持重复调用，二次调用前必须先调用releaseDocument释放资源。

### Q4：设置预览效果不生效？
**解决方法**：确认loadResult === PARSE_SUCCESS，不要在loadDocument回调中立即设置，应在按钮点击等事件中设置。

### Q5：searchKey和setHighlightText冲突？
**解决方法**：两者互斥，如需切换使用，先调用clearSearch清除搜索结果再使用setHighlightText。

### Q6：PDF缩略图获取返回null？
**解决方法**：检查loadResult是否为PARSE_SUCCESS，使用getPageCount()获取总页数确保索引有效，尝试其他页面索引。

### Q7：文档切换时出现空白界面？
**解决方法**：使用@State isLoading控制PdfView渲染时机，在loadDocument前设为true显示加载界面，完成后设为false显示文档。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "documentLoaded": true,
  "loadResult": "PARSE_SUCCESS",
  "pageCount": 10,
  "currentPage": 0,
  "pageLayout": "LAYOUT_SINGLE",
  "pageFit": "FIT_WIDTH",
  "pageZoom": 1.0,
  "searchMatchCount": 0,
  "highlightApplied": false,
  "annotationEnabled": false,
  "thumbnailGenerated": false,
  "apiUsed": [
    "pdfViewManager.PdfController",
    "loadDocument",
    "saveDocument",
    "releaseDocument",
    "setPageLayout",
    "setPageFit",
    "goToPage",
    "setPageZoom",
    "searchKey",
    "setHighlightText",
    "enableAnnotation",
    "getPagePixelMap"
  ]
}
```

## 参考文档

- [打开和保存PDF文档开发指南](references/pdf-pdfview-open.md)
- [设置PDF文档预览效果开发指南](references/pdf-pdfview-preview-method.md)
- [高亮显示PDF文档开发指南](references/pdf-pdfview-highlight-guide.md)
- [PDF批注开发指南](references/pdf-pdfview-annotation-guide.md)
- [搜索关键字开发指南](references/pdf-pdfview-search.md)
- [文档切换优化参考](references/api-reference.md)
- [pdfViewManager API参考](references/pdf-arkts-pdfviewmanage-reference.md)
- [pdfViewManager在线文档](references/pdf-arkts-pdfviewmanage.md)
- [pdfService在线文档](references/pdf-arkts-pdfservice.md)
- [PdfView组件在线文档](references/pdf-arkts-pdfview-component.md)
- [PDF Kit错误码](references/pdf-error-code.md)

## 完整示例代码

- [打开和保存PDF文档示例](assets/pdf_view_open_save_example.ets)
- [预览PDF文档示例](assets/pdf_preview_basic_example.ets)
- [设置预览效果示例](assets/pdf_preview_settings_example.ets)
- [搜索关键字示例](assets/pdf_search_example.ets)
- [高亮显示PDF文档示例](assets/pdf_highlight_demo.ets)
- [PDF批注示例](assets/pdf_annotation_example.ets)
- [文档切换优化示例](assets/pdf_switch_document_example.ets)
- [PDF缩略图转换图片示例](assets/pdf_page_to_image_example.ets)
