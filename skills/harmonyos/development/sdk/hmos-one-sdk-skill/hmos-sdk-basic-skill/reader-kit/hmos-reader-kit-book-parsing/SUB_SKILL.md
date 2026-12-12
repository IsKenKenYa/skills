---
name: hmos-reader-kit-book-parsing
description: 解析本地书籍文件获取书籍基本信息(书名/作者/书封)和目录列表(章节名称/层级/跳转位置),支持txt/epub/mobi/azw/azw3格式,需先将书籍文件导入应用沙箱目录且禁止并发解析同一文件,适用于书架展示/书籍管理/阅读器目录跳转场景
---

# 获取书籍信息与目录列表技能

## 功能描述

本技能基于 Reader Kit 的 bookParser 模块，提供本地书籍文件解析能力。通过解析已导入应用沙箱目录的书籍文件(txt/epub/mobi/azw/azw3 格式)，提取书籍基本信息(书名、作者、书封图片等)和目录列表(章节名称、层级、跳转位置)，用于书架内容展示、书籍管理和阅读器目录跳转。

**核心能力**:
- 子功能一: 获取书籍基本信息 - 提取书名(bookTitle)、作者(bookCreator)、语言(bookLanguage)、格式(bookType)、封面图片(bookCoverImage)
- 子功能二: 获取目录列表 - 获取目录节点(CatalogItem)、书脊内容(SpineItem)、章节跳转位置(domPos)

**适用范围**:
- 已导入应用沙箱目录的本地书籍文件
- API 版本: 5.0.4(16) 及以上
- 系统能力: SystemCapability.Reader.ReaderService.BookParser
- 支持元服务使用(从版本 5.0.4(16) 开始)

**技术特点**:
- 异步初始化(getDefaultHandler 返回 Promise) + 同步数据读取(getBookInfo/getCatalogList 等)
- 统一解析 txt/epub/mobi/azw/azw3 五种格式
- 需配合 DocumentViewPicker 导入书籍文件到沙箱目录

## 使用场景

### 触发词
- "获取书籍信息" / "解析书籍" / "提取书名作者" / "显示书封" / "书籍元数据"
- "获取书籍目录" / "展示目录列表" / "目录跳转" / "电子书目录" / "bookParser 目录"

### 能做
- 解析 txt、epub、mobi、azw、azw3 格式的书籍文件
- 提取书籍书名(bookTitle)、作者(bookCreator)、语言(bookLanguage)、格式类型(bookType)
- 获取书籍封面图片(bookCoverImage)并转为 PixelMap 展示
- 获取书籍内容资源(ArrayBuffer 格式，可用于书封/图片等)
- 获取目录节点列表(CatalogItem[])，含 catalogId、catalogName、catalogLevel、href、resourceFile
- 获取书脊内容列表(SpineItem[])，用于资源索引和定位
- 计算目录跳转位置(domPos)，配合 ReaderComponent 实现章节跳转
- 根据目录层级(catalogLevel)实现目录缩进展示

### 绝不做
- 不解析在线书籍 URL(仅支持本地沙箱文件)
- 不解析 PDF 格式书籍(不支持 pdf 格式)
- 不直接访问用户文件系统(需通过 DocumentViewPicker 导入)
- 不对相同路径书籍文件并发调用 getDefaultHandler
- 不修改书籍文件内容
- 不自行实现阅读器排版渲染(需配合 ReaderComponent 使用)
- 不处理书籍下载或导入流程(需提前将书籍文件导入沙箱目录)
- 不在 UI 线程执行大量文件解析操作

### 补充
- 书籍文件需先通过 DocumentViewPicker 导入到应用沙箱目录(context.filesDir)
- 禁止对相同路径书籍文件并发调用 getDefaultHandler 接口
- 获取书封时 spineIndex 参数传 -1，不需要指定具体章节索引
- BookInfo 中部分字段为预留字段暂不支持: bookPublishDate、bookCharset、isRtl、renditionLayout、renditionOrientation、renditionSpread
- CatalogItem 与 SpineItem 并非一一对应: 多个 CatalogItem 可能对应同一个 SpineItem 文件，两者通过 CatalogItem.resourceFile 及 SpineItem.href 对应

## 调用规范和规则

### 输入约束
- 书籍文件路径: 必须为应用沙箱目录下的本地文件路径(string 类型)，禁止使用外部存储路径
- 书籍文件格式: 仅支持 txt、epub、mobi、azw、azw3 格式，不支持 PDF
- 文件大小: 无明确限制，建议不超过 500MB 以保证性能
- 文件状态: 文件必须存在且可访问

### 执行约束
- API 调用频次: 禁止对同一书籍文件路径并发调用 getDefaultHandler
- 最大耗时: 单次解析建议不超过 10 秒(大文件可能更长)
- 异步模式: getDefaultHandler 为 Promise 异步调用，getBookInfo/getCatalogList/getSpineList 等为同步调用
- 调用顺序: 必须先调用 getDefaultHandler 初始化解析器，再调用其他方法
- 错误处理: 必须使用 try-catch 捕获异常并处理错误码

### 内容约束
- 禁止直接访问外部存储路径(必须使用应用沙箱路径)
- 禁止在未初始化 BookParserHandler 前调用 getBookInfo/getCatalogList 等方法
- 禁止使用硬编码的书籍文件路径(应动态获取 context.filesDir)
- 禁止忽略错误码处理(必须处理 1017000001、1017010003、1017010004 等错误)
- 禁止在 UI 线程执行大量文件解析操作
- 禁止生成虚构的目录节点

### 降级约束
- 文件不存在: 返回错误码 1017010004，提示用户重新选择书籍文件并导入沙箱目录
- 格式不支持: 返回错误码 1017010003，提示用户该格式不支持(仅支持 txt/epub/mobi/azw/azw3)
- 解析器未初始化: 返回错误码 1017000001，检查 getDefaultHandler 调用结果
- 封面图片获取失败: 使用默认封面图片或跳过封面展示(置为 null)
- 目录列表为空: 尝试使用 getSpineList 获取书脊列表作为替代方案
- getDomPosByCatalogHref 返回空: 使用默认起始位置
- SpineItem 匹配失败: 默认返回第一个 SpineItem

## 调用流程和步骤

### 步骤1: 导入必要模块

```typescript
import { common } from '@kit.AbilityKit';
import { bookParser } from '@kit.ReaderKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 步骤2: 初始化书籍解析器(共享步骤)

两个子功能均需先调用 getDefaultHandler 初始化 BookParserHandler。

**前置校验**:
1. 确保书籍文件已通过 DocumentViewPicker 导入到应用沙箱目录
2. 确保正确获取 UIAbilityContext
3. 验证书籍文件路径非空

```typescript
private defaultHandler: bookParser.BookParserHandler | null = null;

private async initBookParser(): Promise<void> {
  try {
    let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    let filePath: string = `${context.filesDir}/abc.epub`;

    if (!filePath || filePath.trim() === '') {
      hilog.error(0x0000, 'BookReader', 'Book file path is empty');
      return;
    }

    this.defaultHandler = await bookParser.getDefaultHandler(filePath);
    hilog.info(0x0000, 'BookReader', 'Book parser initialized successfully');
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getDefaultHandler failed, Code: ${err.code}, Message: ${err.message}`);
    switch (err.code) {
      case 1017010003:
        hilog.error(0x0000, 'BookReader', 'Book file format is not supported');
        break;
      case 1017010004:
        hilog.error(0x0000, 'BookReader', 'Book file does not exist');
        break;
      case 401:
        hilog.error(0x0000, 'BookReader', 'Invalid parameter: file path error');
        break;
      default:
        hilog.error(0x0000, 'BookReader', `Unknown error: ${err.code}`);
    }
  }
}
```

注意: 对于相同路径的书籍文件，禁止并发调用 getDefaultHandler 接口。

### 步骤3: 获取书籍基本信息(子功能一)

调用 getBookInfo API 提取书名、作者、语言、格式等元数据。

```typescript
@State bookTitle: string = '';
@State author: string = '';
@State bookLanguage: string = '';
@State bookType: string = '';

private getBookInfo(): void {
  if (!this.defaultHandler) {
    hilog.error(0x0000, 'BookReader', 'Book parser is not initialized');
    return;
  }

  try {
    let bookInfo: bookParser.BookInfo = this.defaultHandler.getBookInfo();
    this.bookTitle = bookInfo.bookTitle || '未知书名';
    this.author = bookInfo.bookCreator || '未知作者';
    this.bookLanguage = bookInfo.bookLanguage || 'zh';
    this.bookType = bookInfo.bookType || 'unknown';
    hilog.info(0x0000, 'BookReader', `Book info: Title=${this.bookTitle}, Author=${this.author}`);
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getBookInfo failed, Code: ${err.code}, Message: ${err.message}`);
    if (err.code === 1017000001) {
      hilog.error(0x0000, 'BookReader', 'Book parser is not initialized');
    }
  }
}
```

### 步骤4: 获取书籍封面图片(子功能一)

调用 getResourceContent API，spineIndex 传 -1 获取书封二进制数据，再转为 PixelMap 展示。

```typescript
@State bookCover: image.PixelMap | null = null;

private async getBookCover(): Promise<void> {
  if (!this.defaultHandler) {
    hilog.error(0x0000, 'BookReader', 'Book parser is not initialized');
    return;
  }

  try {
    let bookInfo: bookParser.BookInfo = this.defaultHandler.getBookInfo();
    if (bookInfo.bookCoverImage && bookInfo.bookCoverImage.trim() !== '') {
      // spineIndex 传 -1 表示获取书封，不需要指定具体章节索引
      let buffer: ArrayBuffer = this.defaultHandler.getResourceContent(-1, bookInfo.bookCoverImage);
      let imageSource: image.ImageSource = image.createImageSource(buffer);
      this.bookCover = await imageSource.createPixelMap();
      imageSource.release();
      hilog.info(0x0000, 'BookReader', 'Book cover loaded successfully');
    } else {
      hilog.warn(0x0000, 'BookReader', 'No book cover image found');
    }
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getBookCover failed, Code: ${err.code}, Message: ${err.message}`);
    this.bookCover = null; // 降级: 使用默认封面或跳过
  }
}
```

### 步骤5: 获取目录列表(子功能二)

调用 getCatalogList API 获取目录节点数组，根据 catalogLevel 计算缩进实现层级展示。

```typescript
@State catalogItemList: bookParser.CatalogItem[] = [];

private getCatalogList(): void {
  if (!this.defaultHandler) {
    hilog.error(0x0000, 'BookReader', 'Book parser is not initialized');
    return;
  }

  try {
    this.catalogItemList = this.defaultHandler.getCatalogList();
    hilog.info(0x0000, 'BookReader', `Catalog count: ${this.catalogItemList.length}`);
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getCatalogList failed, Code: ${err.code}, Message: ${err.message}`);
  }
}
```

目录列表展示示例(List + ForEach，按 catalogLevel 缩进):

```typescript
build() {
  Column() {
    List() {
      ForEach(this.catalogItemList, (item: bookParser.CatalogItem) => {
        ListItem() {
          Column() {
            Row() {
              Text(' · ').fontSize(14)
              Text(item.catalogName)
                .fontSize(14)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .maxLines(2)
                .layoutWeight(1)
            }
            .width('100%')
            .height(48)
            .justifyContent(FlexAlign.Center)
            .alignItems(VerticalAlign.Center)
            Divider()
          }
          .padding({
            left: (item.catalogLevel ?? 0) * 26 + 10,
            right: 10,
            top: 6,
            bottom: 6
          })
          .onClick(() => { this.jumpToCatalogItem(item); })
        }
      }, (item: bookParser.CatalogItem) => item.catalogId.toString())
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }
}
```

### 步骤6: 获取跳转位置及资源信息(子功能二)

调用 getDomPosByCatalogHref 获取 domPos，调用 getSpineList 匹配 CatalogItem 对应的 SpineItem。

```typescript
private jumpToCatalogItem(catalogItem: bookParser.CatalogItem): void {
  let domPos = this.getDomPos(catalogItem);
  let resourceIndex = this.getResourceItemByCatalog(catalogItem).index;
  hilog.info(0x0000, 'BookReader', `jumpToCatalogItem domPos:${domPos}, resourceIndex:${resourceIndex}`);
  // 通过 domPos 及 resourceIndex，可配合 ReaderComponent 的 startPlay 接口跳转到指定位置
}

private getDomPos(catalogItem: bookParser.CatalogItem): string {
  if (!this.defaultHandler) {
    return '';
  }
  try {
    return this.defaultHandler.getDomPosByCatalogHref(catalogItem.href || '') || '';
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getDomPos failed, Code: ${err.code}, Message: ${err.message}`);
    return '';
  }
}

private getResourceItemByCatalog(catalogItem: bookParser.CatalogItem): bookParser.SpineItem {
  let resourceFile = catalogItem.resourceFile || '';
  try {
    if (!this.defaultHandler) {
      throw new Error('Handler not initialized');
    }
    let spineList: bookParser.SpineItem[] = this.defaultHandler.getSpineList();
    let resourceItemArr = spineList.filter(item => item.href === resourceFile);
    if (resourceItemArr.length > 0) {
      return resourceItemArr[0];
    } else if (spineList.length > 0) {
      // 匹配失败时默认返回第一个 SpineItem
      return spineList[0];
    }
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0000, 'BookReader', `getSpineList failed, Code: ${err.code}, Message: ${err.message}`);
  }
  return { idRef: '', index: 0, href: '', properties: '' };
}
```

执行说明:
- 通过 getDomPosByCatalogHref 获取章节的 domPos 位置信息
- 通过 getSpineList 获取书脊内容列表
- 根据 catalogItem.resourceFile 匹配对应的 SpineItem 资源(注意 resourceFile 不带锚点，href 可能以 /OEBPS 开头)
- 如果匹配失败，默认返回第一个 SpineItem
- 通过 domPos 和 resourceIndex 可配合 ReaderComponent 的 startPlay 接口实现章节跳转

### 步骤7: 完整流程整合

```typescript
aboutToAppear(): void {
  this.initBookParser().then(() => {
    if (this.defaultHandler) {
      this.getBookInfo();
      this.getCatalogList();
      this.getBookCover();
    }
  });
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误(类型错误或超出范围) | 检查文件路径是否为 string 类型，路径是否合法 |
| 1017000001 | 书籍解析器未初始化 | 确保先调用 getDefaultHandler 成功后再调用其他方法 |
| 1017000999 | 其他错误 | 查看详细错误信息，检查书籍文件完整性 |
| 1017010001 | 无效的书脊项(SpineItem) | 检查 spineIndex 参数是否在有效范围内(0 到 spineList.length-1) |
| 1017010002 | 无效请求 | 检查 API 调用参数是否符合规范 |
| 1017010003 | 书籍文件格式不符合预期 | 确认书籍格式是否为 txt/epub/mobi/azw/azw3，不支持 PDF |
| 1017010004 | 文件不存在 | 检查书籍文件路径是否正确，文件是否已导入沙箱目录 |

## 编译和修复问题

### 依赖声明

oh-package.json5 中需声明对 Reader Kit 的依赖(API 5.0.4(16) 及以上):

```json
{
  "dependencies": {
    "@kit.ReaderKit": "^5.0.4",
    "@kit.AbilityKit": "^5.0.0",
    "@kit.ImageKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS API 版本: 5.0.4(16) 及以上
- 开发环境: DevEco Studio 5.0 及以上
- 系统能力: SystemCapability.Reader.ReaderService.BookParser
- 支持设备: Phone、Tablet、2in1 等支持 ReaderKit 的设备
- 支持元服务使用(从版本 5.0.4(16) 开始)

### 常见编译问题

**问题1: 导入模块失败**
```
Error: Cannot find module '@kit.ReaderKit' or its corresponding type declarations.
```
解决方法: 确认 HarmonyOS API 版本为 5.0.4(16) 及以上，在 module.json5 中配置正确的 compileSdkVersion，确认 DevEco Studio 版本为 3.1 及以上。

**问题2: BookParserHandler 类型错误**
```
Error: Type 'BookParserHandler | null' is not assignable to type 'BookParserHandler'.
```
解决方法: 在调用方法前添加 null 检查: `this.defaultHandler?.getCatalogList()`，或使用 if 判断: `if (this.defaultHandler) { this.defaultHandler.getCatalogList() }`。

**问题3: getHostContext 返回 undefined**
```
Error: getHostContext returns undefined
```
解决方法: 确保在 UI 组件的 build 方法或生命周期方法(aboutToAppear)中调用 getHostContext()，且当前环境为 UIAbility。也可使用 `this.getContext(this)` 替代。

**问题4: ImageSource 创建失败**
```
Error: createImageSource failed with invalid buffer
```
解决方法: 确保 getResourceContent 返回的 ArrayBuffer 有效(byteLength > 0)，检查 bookCoverImage 路径是否正确。

## 常见问题与解决方法

### Q1: 书籍文件如何导入到应用沙箱目录?
原因: bookParser 仅支持解析应用沙箱目录下的书籍文件，不能直接访问外部存储。
解决方法:
- 使用 DocumentViewPicker 选择书籍文件
- 通过文件 API 将书籍文件复制到 context.filesDir 目录
- 参考应用沙箱目录文档了解沙箱路径

### Q2: 获取书籍封面时 spineIndex 参数应该如何设置?
原因: 书封不属于具体章节内容，需要特殊索引标识。
解决方法:
- 获取书封时 spineIndex 传 -1(负数)
- 获取章节资源时 spineIndex 传具体的 SpineItem.index 值(从 spineList 获取)
- filePath 参数传入 bookInfo.bookCoverImage 路径

### Q3: 为什么禁止并发调用 getDefaultHandler?
原因: 相同书籍文件路径的并发解析可能导致资源冲突和解析错误。
解决方法:
- 确保对同一书籍文件路径的解析请求串行执行
- 使用异步锁或队列机制控制并发
- 在解析完成后再发起下一次解析请求

### Q4: BookInfo 的哪些字段暂不支持?
原因: 部分字段为预留字段，当前版本未完全实现。
解决方法:
- 以下字段暂不支持，避免依赖: bookPublishDate(出版日期)、bookCharset(字符集)、isRtl(阅读方向)、renditionLayout/renditionOrientation/renditionSpread(排版方式)
- 使用支持的字段: bookTitle、bookCreator、bookLanguage、bookCoverImage、bookType

### Q5: getCatalogList 返回空数组怎么办?
原因: 部分书籍(如 txt 格式)可能没有目录信息。
解决方法:
- 检查书籍文件是否包含目录信息
- 使用 getSpineList 获取书脊列表作为备选方案
- 确认书籍文件格式正确(EPUB/MOBI/AZW/AZW3/TXT)

### Q6: 目录层级显示不正确?
原因: catalogLevel 字段理解错误或计算 padding 方式不对。
解决方法:
- catalogLevel 从 0 开始，第 1 级为 0，第 2 级为 1，依次递增
- 使用 `item.catalogLevel * 缩进值` 计算左侧 padding
- 例如: 第 1 级缩进 0px，第 2 级缩进 26px，第 3 级缩进 52px
- **注意**: catalogLevel 为 0（第 1 级）时，使用 `item.catalogLevel ? item.catalogLevel * 26 : 10` 的 falsy 判断会错误地走 else 分支（因为 0 是 falsy），导致第 1 级反而缩进 10px。应使用空值合并运算符 `item.catalogLevel ?? 0` 或显式判断 `item.catalogLevel !== undefined ? item.catalogLevel : 0`，仅在字段为 undefined 时取默认值，避免把 0 当作无层级处理。推荐写法: `left: (item.catalogLevel ?? 0) * 26 + 10`（基础内边距 10 + 层级缩进 catalogLevel*26）。

### Q7: SpineItem 与 CatalogItem 匹配失败?
原因: resourceFile 字段与 SpineItem.href 路径格式不同。
解决方法:
- CatalogItem.resourceFile 是不带锚点的相对路径
- SpineItem.href 是完整的资源路径(可能以 /OEBPS 开头)
- 匹配时注意处理路径前缀差异
- 如果匹配失败，可使用第一个 SpineItem 作为默认值

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "bookInfo": {
    "bookTitle": "书籍名称",
    "bookCreator": "作者名称",
    "bookLanguage": "zh_CN",
    "bookType": "epub",
    "bookCoverImage": "OEBPS/images/coverpage.jpg",
    "hasCover": true
  },
  "catalogCount": 10,
  "spineCount": 15,
  "apiUsed": [
    "bookParser.getDefaultHandler",
    "BookParserHandler.getBookInfo",
    "BookParserHandler.getResourceContent",
    "BookParserHandler.getCatalogList",
    "BookParserHandler.getDomPosByCatalogHref",
    "BookParserHandler.getSpineList"
  ],
  "errorHandled": [
    "1017000001-解析器未初始化",
    "1017010003-格式不支持",
    "1017010004-文件不存在"
  ]
}
```

## 参考文档

- [获取书籍信息开发指南](references/reader-book-info.md)
- [获取目录列表开发指南](references/reader-catalog-list-guide.md)
- [bookParser API 参考说明](references/reader-book-parser.md)
- [Reader Kit 简介](references/reader-introduction.md)

## 完整示例代码

- [获取书籍信息完整示例](assets/get-book-info-example.ets)
- [获取目录列表完整示例](assets/reader-catalog-example.ets)
- [错误处理示例](assets/error-handling-example.ets)
