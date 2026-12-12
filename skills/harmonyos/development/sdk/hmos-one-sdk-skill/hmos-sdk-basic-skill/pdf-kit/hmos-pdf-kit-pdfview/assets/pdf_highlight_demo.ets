import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';

@Entry
@Component
struct PdfHighlightDemo {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  private currentPage: number = 0;
  // 高亮颜色使用ARGB格式（0xAARRGGBB）
  private highlightColor: number = 0xAAF9CC00;
  @State highlightTexts: string[] = ['白皮书', '关键技术', '核心能力'];

  aboutToAppear(): void {
    this.loadPdfDocument();
  }

  async loadPdfDocument(): Promise<void> {
    try {
      let filePath = this.context.resourceDir + '/input.pdf';
      this.loadResult = await this.controller.loadDocument(filePath);

      if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        const pageCount = this.controller.getPageCount();
        console.log(`PDF文档加载成功，总页数: ${pageCount}`);
      } else {
        this.handleLoadError(this.loadResult);
      }
    } catch (error) {
      console.error('加载文档异常:', error);
    }
  }

  handleLoadError(result: pdfService.ParseResult): void {
    const errorMessages = {
      [pdfService.ParseResult.PARSE_ERROR_FORMAT]: '文件格式错误或不支持',
      [pdfService.ParseResult.PARSE_ERROR_PASSWORD]: '文件需要密码',
      [pdfService.ParseResult.PARSE_ERROR_FILE]: '文件读取失败',
      [pdfService.ParseResult.PARSE_ERROR_UNKNOWN]: '未知错误'
    };
    console.error(`加载失败: ${errorMessages[result] || '未知错误'}`);
  }

  setHighlight(): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      console.error('文档未加载，无法设置高亮');
      return;
    }

    try {
      const pageCount = this.controller.getPageCount();
      if (this.currentPage < 0 || this.currentPage >= pageCount) {
        console.error(`页码超出范围: ${this.currentPage}, 总页数: ${pageCount}`);
        return;
      }

      if (this.highlightTexts.length === 0) {
        console.warn('文本数组为空，未设置高亮');
        return;
      }

      // setHighlightText对指定页面文本设置高亮（pageIndex从0开始，color为ARGB格式）
      // 注意：setHighlightText与searchKey互斥，执行高亮会中断搜索
      this.controller.setHighlightText(this.currentPage, this.highlightTexts, this.highlightColor);
      console.log(`高亮设置成功: 页码=${this.currentPage}, 文本数=${this.highlightTexts.length}, 颜色=0x${this.highlightColor.toString(16)}`);
    } catch (error) {
      console.error('设置高亮失败:', error);
    }
  }

  changePage(delta: number): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) return;
    const pageCount = this.controller.getPageCount();
    this.currentPage = Math.max(0, Math.min(pageCount - 1, this.currentPage + delta));
    this.setHighlight();
  }

  build() {
    Column() {
      Row() {
        Button('上一页')
          .onClick(() => this.changePage(-1))
          .enabled(this.loadResult === pdfService.ParseResult.PARSE_SUCCESS && this.currentPage > 0)
          .width(80)

        Text(`页码: ${this.currentPage + 1}`)
          .width(100)
          .textAlign(TextAlign.Center)

        Button('下一页')
          .onClick(() => this.changePage(1))
          .enabled(this.loadResult === pdfService.ParseResult.PARSE_SUCCESS)
          .width(80)
      }
      .padding(10)

      Row() {
        Button('高亮当前页')
          .onClick(() => this.setHighlight())
          .enabled(this.loadResult === pdfService.ParseResult.PARSE_SUCCESS)
          .width(150)
      }
      .padding(10)

      if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        PdfView({
          controller: this.controller,
          pageFit: pdfService.PageFit.FIT_WIDTH,
          showScroll: true
        })
          .id('pdfview_highlight_demo')
          .layoutWeight(1)
      } else {
        Text('文档加载失败，请检查文件路径和格式')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
