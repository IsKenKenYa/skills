import { pdfService, PdfView, pdfViewManager } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PdfPreviewExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct PdfPreviewExample {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  private pageCount: number = 0;
  private currentPage: number = 0;
  private currentZoom: number = 1.0;

  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'aboutToAppear called');

    let filePath = this.context.resourceDir + '/input.pdf';

    (async () => {
      try {
        hilog.info(DOMAIN, TAG, `Loading PDF: ${filePath}`);

        this.loadResult = await this.controller.loadDocument(filePath);

        if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
          this.pageCount = this.controller.getPageCount();
          hilog.info(DOMAIN, TAG, `PDF loaded successfully, pageCount: ${this.pageCount}`);

          // registerPageChangedListener建议在loadDocument成功之后注册
          this.controller.registerPageChangedListener((pageIndex: number) => {
            this.currentPage = pageIndex;
            hilog.info(DOMAIN, TAG, `Page changed to: ${pageIndex + 1}`);
          });

          // registerScaleChangedListener建议在loadDocument成功之后注册
          this.controller.registerScaleChangedListener((scale: number) => {
            this.currentZoom = scale;
            hilog.info(DOMAIN, TAG, `Scale changed to: ${scale}`);
          });
        } else {
          hilog.error(DOMAIN, TAG, `PDF load failed: ${this.loadResult}`);
        }
      } catch (error) {
        hilog.error(DOMAIN, TAG, `Exception: ${error.message}`);
      }
    })();
  }

  aboutToDisappear(): void {
    hilog.info(DOMAIN, TAG, 'aboutToDisappear called');

    if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
      this.controller.releaseDocument();
      hilog.info(DOMAIN, TAG, 'Document released');
    }
  }

  private handleSetPreviewMode(): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.warn(DOMAIN, TAG, 'Document not loaded, cannot set preview mode');
      return;
    }

    try {
      // 设置预览模式（在按钮点击中调用，不要在loadDocument回调中立即设置）
      this.controller.setPageLayout(pdfService.PageLayout.LAYOUT_SINGLE); // 单页布局
      hilog.info(DOMAIN, TAG, 'Set page layout to SINGLE');

      this.controller.setPageContinuous(true);  // 连续滚动
      hilog.info(DOMAIN, TAG, 'Set page continuous to true');

      this.controller.setPageFit(pdfService.PageFit.FIT_PAGE); // 页面适配
      hilog.info(DOMAIN, TAG, 'Set page fit to FIT_PAGE');
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Set preview mode error: ${error.message}`);
    }
  }

  private handleGoToPage(targetPage: number): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.warn(DOMAIN, TAG, 'Document not loaded, cannot go to page');
      return;
    }

    if (targetPage < 0 || targetPage >= this.pageCount) {
      hilog.error(DOMAIN, TAG, `Invalid page index: ${targetPage}, pageCount: ${this.pageCount}`);
      return;
    }

    try {
      // goToPage跳转到指定页面（索引从0开始）
      this.controller.goToPage(targetPage);
      hilog.info(DOMAIN, TAG, `Go to page: ${targetPage + 1}`);
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Go to page error: ${error.message}`);
    }
  }

  private handleSetZoom(zoom: number): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.warn(DOMAIN, TAG, 'Document not loaded, cannot set zoom');
      return;
    }

    const safeZoom = Math.max(0.1, Math.min(10, zoom));

    if (zoom !== safeZoom) {
      // 缩放比例超出范围时系统自动调整为边界值（大于10取10，小于0.1取0.1）
      hilog.warn(DOMAIN, TAG, `Zoom adjusted from ${zoom} to ${safeZoom}`);
    }

    try {
      // setPageZoom缩放比例范围为0.1~10
      this.controller.setPageZoom(safeZoom);
      hilog.info(DOMAIN, TAG, `Set zoom to: ${safeZoom}`);
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Set zoom error: ${error.message}`);
    }
  }

  private handleGetStatus(): void {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.warn(DOMAIN, TAG, 'Document not loaded');
      return;
    }

    try {
      // 获取当前状态：getPageLayout、isPageContinuous、getPageFit、getPageZoom、getPageIndex
      const pageLayout = this.controller.getPageLayout();
      const isContinuous = this.controller.isPageContinuous();
      const pageFit = this.controller.getPageFit();
      const pageZoom = this.controller.getPageZoom();
      const pageIndex = this.controller.getPageIndex();

      hilog.info(DOMAIN, TAG, `Current status:`);
      hilog.info(DOMAIN, TAG, `  PageLayout: ${pageLayout}`);
      hilog.info(DOMAIN, TAG, `  Continuous: ${isContinuous}`);
      hilog.info(DOMAIN, TAG, `  PageFit: ${pageFit}`);
      hilog.info(DOMAIN, TAG, `  PageZoom: ${pageZoom}`);
      hilog.info(DOMAIN, TAG, `  PageIndex: ${pageIndex}`);
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Get status error: ${error.message}`);
    }
  }

  build() {
    Column() {
      Row() {
        Button('设置预览模式')
          .onClick(() => {
            this.handleSetPreviewMode();
          })
          .width('45%')
          .margin(5)

        Button('获取状态')
          .onClick(() => {
            this.handleGetStatus();
          })
          .width('45%')
          .margin(5)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Button('单页布局')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageLayout(pdfService.PageLayout.LAYOUT_SINGLE);
            }
          })
          .width('30%')
          .margin(5)

        Button('双页布局')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageLayout(pdfService.PageLayout.LAYOUT_DOUBLE);
            }
          })
          .width('30%')
          .margin(5)

        Button('连续滚动')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageContinuous(true);
            }
          })
          .width('30%')
          .margin(5)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Button('适配宽度')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageFit(pdfService.PageFit.FIT_WIDTH);
            }
          })
          .width('22%')
          .margin(5)

        Button('适配高度')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageFit(pdfService.PageFit.FIT_HEIGHT);
            }
          })
          .width('22%')
          .margin(5)

        Button('适配页面')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageFit(pdfService.PageFit.FIT_PAGE);
            }
          })
          .width('22%')
          .margin(5)

        Button('无适配')
          .onClick(() => {
            if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
              this.controller.setPageFit(pdfService.PageFit.FIT_NONE);
            }
          })
          .width('22%')
          .margin(5)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Button('第一页')
          .onClick(() => {
            this.handleGoToPage(0);
          })
          .width('30%')
          .margin(5)

        Button('第11页')
          .onClick(() => {
            // 跳转到第11页（索引从0开始，即pageIndex=10）
            this.handleGoToPage(10);
          })
          .width('30%')
          .margin(5)

        Button('最后一页')
          .onClick(() => {
            this.handleGoToPage(this.pageCount - 1);
          })
          .width('30%')
          .margin(5)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Button('放大2倍')
          .onClick(() => {
            // 页面放大2倍（范围0.1~10，超出自动调整）
            this.handleSetZoom(2);
          })
          .width('30%')
          .margin(5)

        Button('缩小0.5倍')
          .onClick(() => {
            this.handleSetZoom(0.5);
          })
          .width('30%')
          .margin(5)

        Button('原始大小')
          .onClick(() => {
            this.handleSetZoom(1);
          })
          .width('30%')
          .margin(5)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Text(`当前页: ${this.currentPage + 1} / ${this.pageCount}, 缩放: ${this.currentZoom}`)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin(10)

      PdfView({
        controller: this.controller,
        pageFit: pdfService.PageFit.FIT_WIDTH,
        showScroll: true
      })
        .id('pdfview_example_view')
        .layoutWeight(1)
        .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
