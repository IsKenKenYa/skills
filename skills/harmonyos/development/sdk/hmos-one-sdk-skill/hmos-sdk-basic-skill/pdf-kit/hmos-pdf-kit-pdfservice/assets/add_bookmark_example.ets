import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Entry
@Component
struct AddBookmarkExample {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;

  build() {
    Column() {
      Button('添加书签示例').onClick(async () => {
        await this.addBookmarkExample();
      })
    }
  }

  async addBookmarkExample(): void {
    try {
      // 确保在工程目录src/main/resources/resfile里有input.pdf文档
      let filePath = this.context.resourceDir + '/input.pdf';
      
      // 加载PDF文档
      let loadResult = pdfService.ParseResult.PARSE_SUCCESS;
      try {
        loadResult = this.pdfDocument.loadDocument(filePath, '');
      } catch (error) {
        hilog.error(0x0000, 'AddBookmark', 'Load document failed: %{public}s', error.message);
        return;
      }

      // 检查加载结果
      if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.error(0x0000, 'AddBookmark', 'Document load error: %{public}d', loadResult);
        this.handleLoadError(loadResult);
        return;
      }

      hilog.info(0x0000, 'AddBookmark', 'Document loaded successfully');

      // 创建书签
      let bookmark: pdfService.Bookmark = this.pdfDocument.createBookmark();
      if (!bookmark) {
        hilog.error(0x0000, 'AddBookmark', 'Failed to create bookmark');
        return;
      }

      // 设置书签跳转信息
      let destInfo: pdfService.DestInfo = bookmark.getDestInfo();
      destInfo.fitMode = pdfService.FitMode.FIT_MODE_XYZ;
      destInfo.pageIndex = 1;
      destInfo.left = 20;
      destInfo.top = 30;
      destInfo.zoom = 1.5;
      bookmark.setDestInfo(destInfo);

      // 设置书签内容及样式
      let bookInfo: pdfService.BookmarkInfo = bookmark.getBookmarkInfo();
      bookInfo.title = '这里是跳到第一页的书签';
      bookInfo.titleColor = 12;
      bookInfo.isBold = true;
      bookInfo.isItalic = true;
      bookmark.setBookmarkInfo(bookInfo);

      // 把创建的书签插入到PDF页面（插入到根书签位置）
      let insertResult = this.pdfDocument.insertBookmark(bookmark, null, 1);
      if (!insertResult) {
        hilog.error(0x0000, 'AddBookmark', 'Failed to insert bookmark');
        return;
      }

      hilog.info(0x0000, 'AddBookmark', 'Bookmark inserted successfully');

      // 设置保存文档沙箱路径并保存
      let outPdfPath = this.context.filesDir + '/testAddBookmark.pdf';
      let saveResult = this.pdfDocument.saveDocument(outPdfPath);
      
      if (!saveResult) {
        hilog.error(0x0000, 'AddBookmark', 'Failed to save document');
        return;
      }

      hilog.info(0x0000, 'AddBookmark', 'Document saved to: %{public}s', outPdfPath);

      // 释放文档资源
      this.pdfDocument.releaseDocument();

      // 输出结果报告
      this.printResultReport(filePath, outPdfPath, 1);

    } catch (error) {
      hilog.error(0x0000, 'AddBookmark', 'Error: %{public}s', error.message);
      this.pdfDocument.releaseDocument();
    }
  }

  handleLoadError(errorCode: pdfService.ParseResult): void {
    switch (errorCode) {
      case pdfService.ParseResult.PARSE_ERROR_FILE:
        hilog.error(0x0000, 'AddBookmark', 'File error: check file path');
        break;
      case pdfService.ParseResult.PARSE_ERROR_FORMAT:
        hilog.error(0x0000, 'AddBookmark', 'Format error: invalid PDF format');
        break;
      case pdfService.ParseResult.PARSE_ERROR_PASSWORD:
        hilog.error(0x0000, 'AddBookmark', 'Password error: provide correct password');
        break;
      case pdfService.ParseResult.PARSE_ERROR_HANDLER:
        hilog.error(0x0000, 'AddBookmark', 'Handler error: processing failed');
        break;
      case pdfService.ParseResult.PARSE_ERROR_CERT:
        hilog.error(0x0000, 'AddBookmark', 'Certificate error: cert verification failed');
        break;
      default:
        hilog.error(0x0000, 'AddBookmark', 'Unknown error: %{public}d', errorCode);
        break;
    }
  }

  printResultReport(inputPath: string, outputPath: string, bookmarkCount: number): void {
    hilog.info(0x0000, 'AddBookmark', '=== Result Report ===');
    hilog.info(0x0000, 'AddBookmark', 'Status: success');
    hilog.info(0x0000, 'AddBookmark', 'Input: %{public}s', inputPath);
    hilog.info(0x0000, 'AddBookmark', 'Output: %{public}s', outputPath);
    hilog.info(0x0000, 'AddBookmark', 'Bookmark count: %{public}d', bookmarkCount);
    hilog.info(0x0000, 'AddBookmark', 'API used: loadDocument, createBookmark, setDestInfo, setBookmarkInfo, insertBookmark, saveDocument, releaseDocument');
  }
}