---
name: hmos-pdf-kit-pdfservice
description: 使用pdfService模块对PDF文档进行编辑处理，覆盖打开保存、加密检测与删除、书签管理、水印添加删除、页眉页脚、页面增删、文本图片批注、页面与区域转图片九大能力。要求HarmonyOS 5.0.0(12)及以上，文件不超过200MB/500页，仅支持应用沙箱路径，坐标单位为Points。适用于PDF编辑、文档保护、内容提取、文档数字化等场景
---

# pdfService PDF文档编辑处理技能

## 功能描述

本技能提供基于 `@kit.PDFKit` 的 `pdfService` 模块对PDF文档进行全流程编辑处理的能力，包含九大子功能：

| 子功能 | 核心接口 | 说明 |
|-------|---------|------|
| 打开和保存PDF文档 | loadDocument / saveDocument / releaseDocument | 加载、编辑、保存PDF文档，支持密码和进度回调 |
| 判断加密及删除加密 | isEncrypted / removeSecurity | 检测加密状态并移除加密保护（AES-256） |
| 添加删除书签 | createBookmark / insertBookmark / removeBookmark | 多层级书签管理，设置标题、颜色、跳转信息 |
| 添加删除水印 | addWatermark / removeWatermark / hasWatermark | 文本水印和图片水印，支持透明度、旋转、位置 |
| 添加删除页眉页脚 | addHeaderFooter / removeHeaderFooter | 6位置页眉页脚，支持日期页码占位符 |
| 添加删除PDF页 | insertBlankPage / insertPageFromDocument / deletePage | 空白页插入、跨文档合并、批量删除 |
| 页面文本图片批注 | addTextObject / addImageObject / addAnnotation | 13种批注类型，文本图片添加与删除 |
| 转换指定页面为图片 | getPagePixelMap / getCustomPagePixelMap / getAreaPixelMap | 单页、区域、多页合并转图片 |
| 转换整个文档为图片 | convertToImage | 批量转换所有页面为图片文件 |

**系统能力**：SystemCapability.OfficeService.PDFService.Core
**起始版本**：5.0.0(12)，部分接口需5.1.0(18)或26.0.0
**Kit**：@kit.PDFKit

## 使用场景

### 触发词
- "打开PDF"、"保存PDF"、"加载PDF文件"
- "PDF加密检测"、"删除PDF加密"、"PDF解密"
- "添加PDF书签"、"删除书签"、"PDF书签管理"
- "添加水印"、"删除水印"、"文本水印"、"图片水印"
- "添加PDF页眉"、"添加PDF页脚"、"删除页眉页脚"
- "添加PDF页"、"删除PDF页"、"PDF页面合并"
- "PDF添加文本"、"PDF添加图片"、"PDF添加批注"、"PDF删除批注"
- "转换PDF为图片"、"PDF转图片"、"PDF区域截图"、"PDF页面截图"

### 能做
- 加载本地PDF文档进行编辑并保存到指定路径，支持加密文档密码输入和进度回调
- 检测PDF文档加密状态并移除AES-256加密保护
- 创建多层级书签，设置标题、颜色、粗体斜体、跳转页面和缩放比例
- 为指定页面范围添加文本或图片水印，支持透明度、旋转、缩放、位置控制
- 添加包含文字、日期、页码的页眉页脚，支持6个位置和奇偶页控制
- 在指定位置插入空白页、从其他文档导入页面、批量删除页面
- 向页面添加文本、图片和13种批注（文本批注、下划线、高亮、删除线等）
- 将单页、指定区域或多页合并转换为PixelMap图片
- 将整个PDF文档所有页面批量转换为PNG/BMP/JPEG图片文件

### 绝不做
- 不处理非PDF格式的文档
- 不破解未知密码的加密PDF文档（仅支持AES-256解密）
- 不处理超过200MB或500页的PDF文档
- 不使用非应用沙箱路径（不支持外部存储或网络路径）
- 不支持PDF文档预览渲染和搜索（使用PdfView）
- 不在主线程执行耗时操作（水印、页眉页脚、批量转换需异步）
- 不重复调用loadDocument（必须先releaseDocument释放）

### 补充
- 所有尺寸和坐标单位为Points（1英寸=72Points）
- 页面索引从0开始，书签插入位置从1开始
- loadDocument不支持重复调用，二次调用前必须先releaseDocument
- 编辑操作后必须调用saveDocument才能生效
- 覆盖保存需使用临时文件过渡（文档不可同时读写）
- 添加文本功能建议使用5.0.0.126(SP8)及以上版本
- getPixelMapWithPages需API version 26.0.0，getAreaPixelMapWithOptions需5.1.0(18)
- PdfPage无独立release方法，仅需调用pdfDocument.releaseDocument()释放文档资源即可，不要调用page.release()
- 字体路径获取应使用可选链`font.getFontByName('HarmonyOS Sans')?.path`并添加fallback（如`'/system/fonts/HarmonyOS_Sans.ttf'`），避免getFontByName返回undefined导致运行时异常
- loadDocument的password参数为可选（默认空字符串），无密码文档可传''或省略

## 公共调用规范

### 模块导入与路径准备

所有子功能共享以下导入和路径准备模式：

```typescript
import { pdfService } from '@kit.PDFKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Font } from '@kit.ArkUI';

let context = this.getUIContext().getHostContext() as Context;
let pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();

// 沙箱路径（文件须已存在于此）
let filePath = context.resourceDir + '/input.pdf';   // 资源文件
let outputPath = context.filesDir + '/output.pdf';     // 输出文件
let tempPath = context.tempDir + '/temp.pdf';          // 临时文件
```

### 标准加载-编辑-保存-释放流程

```typescript
// 1. 加载文档（覆盖原文档时先复制到临时路径）
let loadResult = pdfDocument.loadDocument(filePath, '');
if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
  hilog.error(0x0000, 'PDF', '加载失败，错误码：%{public}d', loadResult);
  return;
}
// 2. 执行编辑操作（addWatermark / addHeaderFooter / insertBlankPage 等）
// 3. 保存文档
let saveResult = pdfDocument.saveDocument(outputPath);
// 4. 释放资源
pdfDocument.releaseDocument();
```

### 输入约束（通用）
- 文件格式：仅支持PDF（.pdf扩展名）
- 文件路径：必须是应用沙箱路径（context.filesDir / resourceDir / tempDir）
- 文件大小：最大200MB
- 页面数量：最大500页
- 密码长度：0-127个ASCII字符

## 子功能1：打开和保存PDF文档

### 核心步骤
1. 检查文件路径是否为沙箱路径且文件存在
2. 创建PdfDocument对象，调用loadDocument加载（可选密码和进度回调）
3. 执行编辑操作后调用saveDocument保存到指定路径
4. 覆盖原文件时先复制到临时路径，加载临时文件编辑后保存回原路径
5. 操作完成后调用releaseDocument释放资源

### 示例代码
```typescript
// 加载文档（带进度回调）
let onProgress = (progress: number): number => {
  hilog.info(0x0000, 'PDF', '加载进度：%{public}d%%', progress);
  return progress;
};
let loadResult = pdfDocument.loadDocument(filePath, '', onProgress);

if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
  let pageCount = pdfDocument.getPageCount();
  // 执行编辑操作...
  let result = pdfDocument.saveDocument(outputPath);
  hilog.info(0x0000, 'PDF', '保存%{public}s', result ? '成功' : '失败');
}
pdfDocument.releaseDocument();
```

## 子功能2：判断PDF文档是否加密及删除加密

### 核心步骤
1. 加载PDF文档（loadDocument）
2. 调用isEncrypted(filePath)判断文档是否已加密
3. 若已加密，调用removeSecurity()删除加密锁（仅支持AES-256）
4. 删除加密后必须调用saveDocument保存到新路径
5. 释放文档资源

### 示例代码
```typescript
pdfDocument.loadDocument(filePath, '');

let isEncrypted = pdfDocument.isEncrypted(filePath);
if (isEncrypted) {
  let hasRemove = pdfDocument.removeSecurity();
  if (hasRemove) {
    let saveResult = pdfDocument.saveDocument(context.filesDir + '/decrypted.pdf');
    hilog.info(0x0000, 'PDF', '解密保存%{public}s', saveResult ? '成功' : '失败');
  } else {
    hilog.error(0x0000, 'PDF', '删除加密失败，可能加密类型不支持');
  }
} else {
  hilog.info(0x0000, 'PDF', '文档未加密');
}
pdfDocument.releaseDocument();
```

## 子功能3：添加、删除书签

### 核心步骤
1. 加载PDF文档
2. 调用createBookmark()创建书签对象
3. 通过getDestInfo/setDestInfo设置跳转信息（fitMode、pageIndex、left、top、zoom）
4. 通过getBookmarkInfo/setBookmarkInfo设置样式（title、titleColor、isBold、isItalic）
5. 调用insertBookmark(bookmark, parent, position)插入（parent为null插到根，position从1开始）
6. 删除书签：getRootBookmarks()获取后调用removeBookmark(bookmark)
7. 保存并释放

### 示例代码
```typescript
pdfDocument.loadDocument(filePath, '');

// 创建并配置书签
let bookmark = pdfDocument.createBookmark();
let destInfo = bookmark.getDestInfo();
destInfo.fitMode = pdfService.FitMode.FIT_MODE_XYZ;
destInfo.pageIndex = 1;
destInfo.left = 20;
destInfo.top = 30;
destInfo.zoom = 1.5;
bookmark.setDestInfo(destInfo);

let info = bookmark.getBookmarkInfo();
info.title = '章节标题';
info.titleColor = 0xFF0000;
info.isBold = true;
bookmark.setBookmarkInfo(info);

pdfDocument.insertBookmark(bookmark, null, 1); // 插入到根书签第一位

// 删除书签
let roots = pdfDocument.getRootBookmarks();
for (let b of roots) { pdfDocument.removeBookmark(b); }

pdfDocument.saveDocument(outputPath);
pdfDocument.releaseDocument();
```

## 子功能4：添加、删除水印

### 核心步骤
1. 加载PDF文档
2. 创建TextWatermarkInfo或ImageWatermarkInfo对象
3. 设置水印属性：watermarkType、content/imagePath、opacity、rotation、scale、isOnTop、对齐方式
4. 文本水印需设置fontInfo（推荐HarmonyOS Sans），图片水印需设置imagePath（PNG/JPG/BMP）
5. 调用addWatermark(info, startIndex, endIndex, oddPages, evenPages)添加
6. 删除水印：hasWatermark()检查后调用removeWatermark()
7. 保存并释放（addWatermark为耗时操作，建议异步）

### 示例代码
```typescript
pdfDocument.loadDocument(filePath);

// 文本水印
let wmInfo = new pdfService.TextWatermarkInfo();
wmInfo.watermarkType = pdfService.WatermarkType.WATERMARK_TEXT;
wmInfo.content = 'Confidential';
wmInfo.textSize = 30;
wmInfo.textColor = 200;
wmInfo.fontInfo = new pdfService.FontInfo();
let font = new Font();
wmInfo.fontInfo.fontPath = font.getFontByName('HarmonyOS Sans')?.path ?? '/system/fonts/HarmonyOS_Sans.ttf';
wmInfo.fontInfo.fontName = '';
wmInfo.opacity = 0.5;
wmInfo.rotation = 45;
wmInfo.isOnTop = true;
wmInfo.verticalAlignment = pdfService.WatermarkAlignment.WATERMARK_ALIGNMENT_TOP;
wmInfo.horizontalAlignment = pdfService.WatermarkAlignment.WATERMARK_ALIGNMENT_LEFT;

pdfDocument.addWatermark(wmInfo, 0, 5, true, true); // 0-5页，奇偶页都加

// 删除水印
if (pdfDocument.hasWatermark()) { pdfDocument.removeWatermark(); }

pdfDocument.saveDocument(outputPath);
pdfDocument.releaseDocument();
```

## 子功能5：添加、删除页眉页脚

### 核心步骤
1. 加载PDF文档
2. 创建HeaderFooterInfo对象，设置fontInfo、textSize、textColor、charset、margins
3. 设置6个位置文本：headerLeft/Center/RightText、footerLeft/Center/RightText
4. 支持占位符：<<dd.mm.yyyy>>(日期)、<<m/d/yyyy>>(日期)、<<1/n>>(页码)、<<1>>(页码)
5. 调用addHeaderFooter(info, startIndex, endIndex, oddPages, evenPages)添加
6. 删除：hasHeaderFooter()检查后调用removeHeaderFooter()
7. 保存并释放（页面数>50时必须使用后台线程）

### 示例代码
```typescript
pdfDocument.loadDocument(filePath);

let hfInfo = new pdfService.HeaderFooterInfo();
hfInfo.fontInfo = new pdfService.FontInfo();
let font = new Font();
hfInfo.fontInfo.fontPath = font.getFontByName('HarmonyOS Sans')?.path;
hfInfo.textSize = 10;
hfInfo.textColor = 0x00000000;
hfInfo.leftMargin = 1.0; hfInfo.topMargin = 40.0;
hfInfo.rightMargin = 1.0; hfInfo.bottomMargin = 40.0;
hfInfo.headerLeftText = '<<dd.mm.yyyy>> <<1/n>>';
hfInfo.footerCenterText = '<<1>>';

pdfDocument.addHeaderFooter(hfInfo, 0, pdfDocument.getPageCount() - 1, true, true);

if (pdfDocument.hasHeaderFooter()) { pdfDocument.removeHeaderFooter(); }

pdfDocument.saveDocument(outputPath);
pdfDocument.releaseDocument();
```

## 子功能6：添加、删除PDF页

### 核心步骤
1. 加载PDF文档（覆盖原文档时先复制到临时路径）
2. 插入空白页：先getPage(0)获取参考页面尺寸，再insertBlankPage(index, width, height)
3. 跨文档导入：加载源文档后insertPageFromDocument(sourceDoc, fromIndex, pageCount, targetIndex)
4. 删除页面：deletePage(index, count)
5. 保存并释放（注意释放源文档资源）

### 示例代码
```typescript
let tempPath = context.tempDir + '/temp.pdf';
fileIo.copyFileSync(filePath, tempPath);
pdfDocument.loadDocument(tempPath, '');

let refPage = pdfDocument.getPage(0);
pdfDocument.insertBlankPage(2, refPage.getWidth(), refPage.getHeight()); // 在索引2插入空白页

// 跨文档导入
let sourceDoc = new pdfService.PdfDocument();
sourceDoc.loadDocument(context.resourceDir + '/input2.pdf', '');
pdfDocument.insertPageFromDocument(sourceDoc, 1, 3, 0); // 源文档1-3页导入到索引0

pdfDocument.deletePage(2, 2); // 从索引2删除2页

pdfDocument.saveDocument(outputPath);
pdfDocument.releaseDocument();
sourceDoc.releaseDocument();
```

## 子功能7：页面文本、图片和批注

### 核心步骤
1. 加载文档并getPage(index)获取页面对象
2. 添加文本：创建TextStyle（textColor、textSize、fontInfo），调用page.addTextObject(str, x, y, style)
3. 添加图片：page.addImageObject(imagePath, x, y, width, height)
4. 添加批注：创建TextAnnotationInfo等，设置iconName/content/subject/title/state/x/y/color/flag，调用page.addAnnotation(info)
5. 删除图形对象：page.getGraphicsObjects()获取后page.deleteGraphicsObject(obj)
6. 删除批注：page.getAnnotations()获取后page.removeAnnotation(annot)
7. 保存并释放文档资源（仅pdfDocument.releaseDocument()，PdfPage无独立release方法）

### 示例代码
```typescript
pdfDocument.loadDocument(filePath, '');
let page = pdfDocument.getPage(0);

// 添加文本
let style: pdfService.TextStyle = { textColor: 0x000000, textSize: 30,
  fontInfo: (() => { let f = new pdfService.FontInfo(); let font = new Font();
    f.fontPath = font.getFontByName('HarmonyOS Sans')?.path; return f; })() };
page.addTextObject('Hello PDF', 10, 10, style);

// 添加批注
let aInfo = new pdfService.TextAnnotationInfo();
aInfo.content = '批注内容'; aInfo.title = '标题';
aInfo.x = 200; aInfo.y = 200; aInfo.color = 0xf9b1b1;
aInfo.state = pdfService.TextAnnotationState.MARKED;
aInfo.flag = pdfService.AnnotationFlag.PRINTED;
page.addAnnotation(aInfo);

// 删除批注
let annots = page.getAnnotations();
if (annots.length > 0) { page.removeAnnotation(annots[0]); }

pdfDocument.saveDocument(outputPath);
pdfDocument.releaseDocument();
```

## 子功能8：转换指定页面或区域为图片

### 核心步骤
1. 加载文档并getPage(index)获取页面对象
2. 整页转换：page.getPagePixelMap()返回image.PixelMap
3. 区域转换：创建PdfMatrix(x, y, width, height, rotate)，调用page.getCustomPagePixelMap(matrix, isGray, drawAnnotations)
4. 指定尺寸：page.getAreaPixelMap(matrix, bitmapWidth, bitmapHeight, isGray, drawAnnotations)
5. 高级参数：page.getAreaPixelMapWithOptions(matrix, w, h, PixelOptions)支持isTransparent
6. 多页合并：pdfDocument.getPixelMapWithPages(pageIndices, matrices, w, h, options)（API 26.0.0）
7. 使用image.createImagePacker().packToData将PixelMap转为图片文件保存

### 示例代码
```typescript
import { image } from '@kit.ImageKit';
pdfDocument.loadDocument(filePath, '');
let page = pdfDocument.getPage(0);

// 区域转换
let matrix = new pdfService.PdfMatrix();
matrix.x = 100; matrix.y = 100; matrix.width = 500; matrix.height = 500; matrix.rotate = 0;
let pixelMap = page.getCustomPagePixelMap(matrix, false, true);

// PixelMap转图片文件
let packer = image.createImagePacker();
let buffer = await packer.packToData(pixelMap, { format: 'image/jpeg', quality: 98 });
let file = fileIo.openSync(context.filesDir + '/page.jpeg',
  fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
await fileIo.write(file.fd, buffer);
await fileIo.close(file.fd);

pdfDocument.releaseDocument();
```

## 子功能9：转换整个PDF文档为图片

### 核心步骤
1. 加载PDF文档
2. 检查并创建输出目录（fileIo.mkdir）
3. 调用pdfDocument.convertToImage(outputDir, imageFormat)批量转换所有页面
4. imageFormat支持PNG(0)、BMP(1)、JPEG(2)
5. 可选进度回调参数监控转换进度
6. 释放文档资源（建议不超过200页，大文档考虑拆分）

### 示例代码
```typescript
let outputDir = context.filesDir + '/output/';
if (!fileIo.access(outputDir)) { fileIo.mkdir(outputDir); }

pdfDocument.loadDocument(filePath, '');
let result = pdfDocument.convertToImage(outputDir, pdfService.ImageFormat.PNG);
if (result) {
  hilog.info(0x0000, 'PDF', '转换成功，共%{public}d页', pdfDocument.getPageCount());
}
pdfDocument.releaseDocument();
```

## 错误码说明

### ParseResult 枚举（loadDocument返回值）

| 错误码 | 名称 | 说明 | 解决方法 |
|-------|------|------|---------|
| 0 | PARSE_SUCCESS | 解析成功 | 继续执行后续操作 |
| 1 | PARSE_ERROR_FILE / PARSE_FILE_NOT_FOUND | 文件错误 | 检查文件路径是否正确，文件是否存在 |
| 2 | PARSE_ERROR_FORMAT / PARSE_FILE_INVALID | 格式错误 | 确认文件为有效PDF格式 |
| 3 | PARSE_ERROR_PASSWORD / PARSE_PASSWORD_INCORRECT | 密码错误 | 提供正确密码或先解除加密 |
| 4 | PARSE_ERROR_HANDLER | 处理程序错误 | 检查系统环境，确认PDFService正常 |
| 5 | PARSE_ERROR_CERT | 证书错误 | 检查文档证书有效性 |

### 其他错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 检查应用文件读写权限配置 |
| 401 | 参数无效 | 检查文件路径和参数格式 |
| 17700001 | PDF服务内部错误 | 重试操作或重启应用 |
| 17700003 | 文件不存在 | 使用fileIo.accessSync验证 |
| 17700004 | PDF格式无效 | 确认文件为有效PDF |
| 17700005 | 密码错误 | 提供正确密码 |
| 17700007 | 内存不足 | 释放其他文档资源后重试 |
| 17700008 | 文件过大 | 超过200MB限制，拆分或压缩 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.PDFKit": "^5.0.0",
    "@kit.CoreFileKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0",
    "@kit.ArkUI": "^5.0.0",
    "@kit.ImageKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12)及以上（添加文本建议5.0.0.126 SP8）
- getAreaPixelMapWithOptions：5.1.0(18)及以上
- getPixelMapWithPages：API version 26.0.0及以上
- DevEco Studio：5.0及以上
- 系统能力：SystemCapability.OfficeService.PDFService.Core

### 常见编译问题

**问题1：找不到@kit.PDFKit模块**
- 确保HarmonyOS SDK版本不低于5.0.0(12)
- 在build-profile.json5中配置compatibleSdkVersion为5.0.0(12)

**问题2：Font类导入失败**
- 确保导入：`import { Font } from '@kit.ArkUI';`

**问题3：loadDocument重复调用失败**
- 二次调用loadDocument前必须先调用releaseDocument释放当前文档

**问题4：字体路径无效**
- 使用Font.getFontByName('HarmonyOS Sans')?.path获取系统字体路径

**问题5：覆盖原文档保存失败**
- 文档不可同时读写，先复制到临时路径，加载临时文件编辑后保存回原路径

**问题6：page.release()方法不存在**
- PdfPage类没有release方法，不要调用page.release()
- 仅需调用pdfDocument.releaseDocument()即可释放文档及页面资源
- 若编译报错"Property 'release' does not exist on type 'PdfPage'"，删除page.release()调用即可

**问题7：getFontByName返回undefined导致运行时异常**
- 使用可选链`font.getFontByName('HarmonyOS Sans')?.path`避免空指针
- 添加fallback路径：`?? '/system/fonts/HarmonyOS_Sans.ttf'`
- 使用try-catch包裹Font相关调用，确保字体获取失败时仍能使用默认字体

## 常见问题与解决方法

### Q1：加载PDF文档时提示文件不存在
- 使用context.filesDir/resourceDir获取正确的沙箱路径
- 确保文件已通过resourceManager复制到沙箱目录
- 使用fileIo.accessSync验证文件是否存在

### Q2：添加水印/页眉页脚后未生效
- addWatermark/addHeaderFooter后必须调用saveDocument保存
- 检查saveDocument返回值是否为true
- 确认输出路径有效且有写入权限

### Q3：文本水印字体显示异常
- 使用系统字体HarmonyOS Sans：font.getFontByName('HarmonyOS Sans').path
- 确认字体文件路径存在且可访问

### Q4：跨文档导入页面后批注丢失
- insertPageFromDocument不支持批注同步导入，属API技术限制
- 如需保留批注需手动处理批注数据

### Q5：转换图片速度慢
- PDF页数建议不超过200页
- 大文档考虑拆分为多个小PDF
- 将转换任务放在后台线程执行

### Q6：批注坐标位置有偏差
- 批注坐标系统底层做了处理，传值和取值会有偏差，属正常现象
- 使用getAnnotationInfo获取实际位置

### Q7：removeSecurity返回false
- 检查文档是否已成功加载
- 确认加密算法是否为AES-256（仅支持AES-256解密）

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operationType": "pdf_edit_operation",
  "inputPath": "/data/storage/el2/base/files/input.pdf",
  "outputPath": "/data/storage/el2/base/files/output.pdf",
  "pageCount": 10,
  "operations": {
    "documentLoaded": true,
    "bookmarkAdded": false,
    "watermarkAdded": true,
    "headerFooterAdded": false,
    "pageInserted": false,
    "textAdded": false,
    "annotationAdded": false,
    "imageConverted": false
  },
  "apiUsed": ["loadDocument", "addWatermark", "saveDocument", "releaseDocument"],
  "errors": []
}
```

## 参考文档

- [pdfService API参考](references/pdf-arkts-pdfservice.md) - pdfService模块完整API参考
- [打开和保存PDF文档指南](references/pdf-open-document.md) - 文档加载保存开发指南
- [判断加密及删除加密指南](references/pdf-isencrypt-removesecurity.md) - 加密检测与解密指南
- [添加删除水印指南](references/pdf-add-watermark-guide.md) - 水印添加删除开发指南
- [页面文本图片批注指南](references/pdf-add-txt-img-annot.md) - 文本图片批注开发指南
- [转换指定页面为图片指南](references/pdf-convert-page-guide.md) - 页面区域转图片开发指南

## 完整示例代码

- [打开和保存PDF文档](assets/pdf-open-save-example.ets) - 加载编辑保存完整流程
- [判断加密及删除加密](assets/pdf_encrypt_check_remove.ets) - 加密检测与解密示例
- [添加书签](assets/add_bookmark_example.ets) - 书签创建与插入示例
- [添加文本水印](assets/add-text-watermark.ets) - 文本水印添加示例
- [添加页眉页脚](assets/add_header_footer.ets) - 页眉页脚添加示例
- [添加删除PDF页](assets/example_arkts.ets) - 页面增删与跨文档合并
- [页面文本图片批注](assets/example_complete.ets) - 文本图片批注完整示例
- [转换指定页面为图片](assets/pdf-convert-page-full.ets) - 页面区域转图片示例
- [转换整个文档为图片](assets/pdf_convert_image_example.ets) - 批量转图片示例
