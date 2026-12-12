import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct PdfViewExample {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  // 获取Context推荐使用this.getUIContext().getHostContext() as Context，避免使用已废弃的getContext写法
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  private pageCount: number = 0;

  aboutToAppear(): void {
    this.loadPdfDocument();
  }

  // aboutToDisappear释放文档资源
  aboutToDisappear(): void {
    this.controller.releaseDocument();
  }

  // 加载文档：loadDocument加载本地沙箱路径PDF文档
  async loadPdfDocument(): Promise<void> {
    try {
      const filePath = this.context.resourceDir + '/input.pdf';
      const result = await this.controller.loadDocument(filePath);
      this.loadResult = result;

      if (result === pdfService.ParseResult.PARSE_SUCCESS) {
        this.pageCount = this.controller.getPageCount();
        hilog.info(0x0000, 'PdfViewExample', `PDF加载成功，总页数: ${this.pageCount}`);
      } else {
        const errorMsg = this.handleLoadError(result);
        hilog.error(0x0000, 'PdfViewExample', `PDF加载失败: ${errorMsg}`);
      }
    } catch (error) {
      hilog.error(0x0000, 'PdfViewExample', `加载异常: ${error.message}`);
      this.loadResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
    }
  }

  async savePdfDocument(): Promise<void> {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.error(0x0000, 'PdfViewExample', '文档未加载，无法保存');
      return;
    }

    try {
      const filePath = this.context.filesDir + '/input.pdf';
      const tempDir = this.context.tempDir;
      const tempFilePath = tempDir + `/temp_${Math.random()}.pdf`;

      // 文档不可同时读写，如需覆盖回原文档必须先复制到临时路径再保存
      fs.copyFileSync(filePath, tempFilePath);

      // loadDocument不支持重复调用，二次调用前必须先调用releaseDocument
      this.controller.releaseDocument();
      const loadTempResult = await this.controller.loadDocument(tempFilePath, '');

      if (loadTempResult === pdfService.ParseResult.PARSE_SUCCESS) {
        // saveDocument保存带有批注的文档到指定路径
        const result = await this.controller.saveDocument(filePath);
        // saveDocument返回1表示保存成功，0表示保存失败
        if (result === 1) {
          hilog.info(0x0000, 'PdfViewExample', 'PDF保存成功');
        } else {
          hilog.error(0x0000, 'PdfViewExample', 'PDF保存失败');
        }
      }
    } catch (error) {
      hilog.error(0x0000, 'PdfViewExample', `保存异常: ${error.message}`);
    }
  }

  handleLoadError(result: pdfService.ParseResult): string {
    switch (result) {
      case pdfService.ParseResult.PARSE_ERROR_FORMAT:
        return '文件格式错误或文件不存在';
      case pdfService.ParseResult.PARSE_ERROR_PASSWORD:
        return '密码错误，请检查文档密码';
      case pdfService.ParseResult.PARSE_ERROR_PERMISSION:
        return '权限不足，无法访问文件';
      default:
        return `未知错误: ${result}`;
    }
  }

  build() {
    Column() {
      if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        Row() {
          Text(`总页数: ${this.pageCount}`)
            .fontSize(14)
            .margin({ right: 10 });

          Button('保存PDF')
            .onClick(() => {
              this.savePdfDocument();
            })
            .margin({ right: 10 });

          Button('释放文档')
            .onClick(() => {
              this.controller.releaseDocument();
              this.loadResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
              hilog.info(0x0000, 'PdfViewExample', '文档已释放');
            });
        }
        .width('100%')
        .padding(10);

        PdfView({
          controller: this.controller,
          pageFit: pdfService.PageFit.FIT_WIDTH,
          showScroll: true
        })
          .id('pdfview_example')
          .layoutWeight(1);
      } else {
        Column() {
          Text('PDF文档加载失败')
            .fontSize(20)
            .fontColor(Color.Red);

          Text(this.handleLoadError(this.loadResult))
            .fontSize(14)
            .margin({ top: 10 });

          Button('重新加载')
            .onClick(() => {
              this.loadPdfDocument();
            })
            .margin({ top: 20 });
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center);
      }
    }
    .width('100%')
    .height('100%');
  }
}
