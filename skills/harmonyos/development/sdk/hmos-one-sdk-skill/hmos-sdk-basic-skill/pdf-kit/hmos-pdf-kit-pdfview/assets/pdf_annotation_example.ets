import { pdfService, pdfViewManager, PdfView } from '@kit.PDFKit';
import { common } from '@kit.AbilityKit';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct PdfAnnotationExample {
  private pdfController: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;

  @State isDocumentLoaded: boolean = false;
  @State currentAnnotationType: string = 'None';
  // 批注默认颜色为白色（0xFFFFFFFF），批注颜色使用ARGB格式
  @State annotationColor: number = 0xFFFFFFFF;
  @State pageCount: number = 0;
  @State currentPage: number = 0;

  aboutToAppear(): void {
    this.initPdfDocument();
  }

  async initPdfDocument(): Promise<void> {
    try {
      const filePath = this.context.filesDir + '/input.pdf';
      const loadResult: pdfService.ParseResult = await this.pdfController.loadDocument(filePath);

      if (pdfService.ParseResult.PARSE_SUCCESS === loadResult) {
        this.isDocumentLoaded = true;
        this.pageCount = this.pdfController.getPageCount();
        console.info('PDF document loaded successfully, total pages:', this.pageCount);
      } else {
        console.error('Failed to load PDF document');
        this.isDocumentLoaded = false;
      }
    } catch (error) {
      console.error('Exception while loading PDF:', error);
      this.isDocumentLoaded = false;
    }
  }

  enableHighlightAnnotation(): void {
    if (!this.isDocumentLoaded) {
      console.error('Document not loaded');
      return;
    }

    // 进入高亮批注模式（同一时间只能启用一种批注类型）
    this.pdfController.enableAnnotation(
      pdfViewManager.SupportedAnnotationType.HIGHLIGHT,
      0xAAEEEEEE
    );
    this.currentAnnotationType = 'HIGHLIGHT';
    this.annotationColor = 0xAAEEEEEE;
    console.info('Highlight annotation enabled');
  }

  enableUnderlineAnnotation(): void {
    if (!this.isDocumentLoaded) {
      console.error('Document not loaded');
      return;
    }

    // 进入下划线批注模式（同一时间只能启用一种批注类型）
    this.pdfController.enableAnnotation(
      pdfViewManager.SupportedAnnotationType.UNDERLINE,
      0xAA666666
    );
    this.currentAnnotationType = 'UNDERLINE';
    this.annotationColor = 0xAA666666;
    console.info('Underline annotation enabled');
  }

  enableStrikethroughAnnotation(): void {
    if (!this.isDocumentLoaded) {
      console.error('Document not loaded');
      return;
    }

    // 进入删除线批注模式（同一时间只能启用一种批注类型）
    this.pdfController.enableAnnotation(
      pdfViewManager.SupportedAnnotationType.STRIKETHROUGH,
      0xAAFF0000
    );
    this.currentAnnotationType = 'STRIKETHROUGH';
    this.annotationColor = 0xAAFF0000;
    console.info('Strikethrough annotation enabled');
  }

  disableAnnotation(): void {
    // disableAnnotation退出批注模式
    this.pdfController.disableAnnotation();
    this.currentAnnotationType = 'None';
    console.info('Annotation mode disabled');
  }

  async saveDocumentWithAnnotations(): Promise<void> {
    try {
      const outputPath = this.context.filesDir + '/annotated_output.pdf';
      // saveDocument保存带有批注的文档（批注可通过saveDocument保存到文件）
      const result = await this.pdfController.saveDocument(outputPath);

      if (result === 1) {
        console.info('Document saved successfully with annotations');
      } else {
        console.error('Failed to save document');
      }
    } catch (error) {
      console.error('Exception while saving document:', error);
    }
  }

  build() {
    Column() {
      Text('PDF Annotation Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 });

      Row() {
        Text('Status: ')
          .fontSize(16);
        Text(this.isDocumentLoaded ? 'Loaded' : 'Not Loaded')
          .fontSize(16)
          .fontColor(this.isDocumentLoaded ? Color.Green : Color.Red);
      }
      .margin({ bottom: 10 });

      Row() {
        Text('Pages: ')
          .fontSize(16);
        Text(`${this.pageCount}`)
          .fontSize(16);
      }
      .margin({ bottom: 10 });

      Row() {
        Text('Annotation Mode: ')
          .fontSize(16);
        Text(this.currentAnnotationType)
          .fontSize(16)
          .fontColor(Color.Blue);
      }
      .margin({ bottom: 20 });

      Row() {
        Button('Highlight')
          .enabled(this.isDocumentLoaded)
          .onClick(() => this.enableHighlightAnnotation())
          .width(100)
          .margin({ right: 10 });

        Button('Underline')
          .enabled(this.isDocumentLoaded)
          .onClick(() => this.enableUnderlineAnnotation())
          .width(100)
          .margin({ right: 10 });

        Button('Strikethrough')
          .enabled(this.isDocumentLoaded)
          .onClick(() => this.enableStrikethroughAnnotation())
          .width(100);
      }
      .margin({ bottom: 10 });

      Row() {
        Button('Disable Annotation')
          .enabled(this.isDocumentLoaded && this.currentAnnotationType !== 'None')
          .onClick(() => this.disableAnnotation())
          .width(150)
          .margin({ right: 10 });

        Button('Save Document')
          .enabled(this.isDocumentLoaded)
          .onClick(() => this.saveDocumentWithAnnotations())
          .width(150);
      }
      .margin({ bottom: 20 });

      PdfView({
        controller: this.pdfController,
        pageFit: pdfService.PageFit.FIT_WIDTH,
        showScroll: true
      })
        .id('pdfview_annotation_example')
        .layoutWeight(1)
        .backgroundColor(Color.White);
    }
    .width('100%')
    .height('100%');
  }
}
