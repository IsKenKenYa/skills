/**
 * PDF文档预览完整示例
 * 功能：使用PdfView组件预览PDF文档
 * API版本：5.0.0(12)
 */

import { pdfService, pdfViewManager, PdfView } from '@kit.PDFKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'PdfPreviewExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct PdfPreviewExample {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  @State pageCount: number = 0;
  @State currentPageIndex: number = 0;
  @State loadStatus: string = '未加载';

  aboutToAppear(): void {
    this.loadPdfDocument();
  }

  aboutToDisappear(): void {
    this.controller.releaseDocument();
  }

  async loadPdfDocument(): Promise<void> {
    try {
      let context = this.getUIContext().getHostContext() as Context;
      let dir: string = context.filesDir;
      let filePath: string = dir + '/sample.pdf';

      // 文件路径必须使用沙箱路径（context.filesDir），示例PDF应从rawfile拷贝到filesDir后加载，保证可读可写
      try {
        let res = fileIo.accessSync(filePath);
        if (!res) {
          // 推荐模式：将rawfile中的示例PDF拷贝到filesDir后加载
          this.loadStatus = '正在拷贝文件...';
          let content: Uint8Array = context.resourceManager.getRawFileContentSync('rawfile/sample.pdf');
          let fdSand = fileIo.openSync(filePath, 
            fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
          fileIo.writeSync(fdSand.fd, content.buffer);
          fileIo.closeSync(fdSand.fd);
          hilog.info(DOMAIN, TAG, 'File copied to sandbox directory');
        }
      } catch (e) {
        let error: BusinessError = e as BusinessError;
        hilog.error(DOMAIN, TAG, `File check failed: ${error.code}, ${error.message}`);
        this.loadStatus = '文件准备失败';
        return;
      }

      // registerPageCountChangedListener必须在loadDocument之前调用一次
      this.controller.registerPageCountChangedListener((pageCount: number) => {
        this.pageCount = pageCount;
        hilog.info(DOMAIN, TAG, `Document has ${pageCount} pages`);
      });

      // 加载文档
      this.loadStatus = '正在加载文档...';
      let loadResult: pdfService.ParseResult = await this.controller.loadDocument(filePath);
      // 注意：文档加载完成后不要立即设置PDF预览方式（建议在按钮点击事件中设置）
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        this.loadStatus = '加载成功';
        hilog.info(DOMAIN, TAG, 'Document loaded successfully');
      } else {
        this.loadStatus = `加载失败: ${loadResult}`;
        hilog.error(DOMAIN, TAG, `Document load failed: ${loadResult}`);
      }

    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.loadStatus = `加载错误: ${err.code}`;
      hilog.error(DOMAIN, TAG, `Load error: ${err.code}, ${err.message}`);
    }
  }

  build() {
    Column() {
      // 状态栏
      Row() {
        Text(`状态: ${this.loadStatus}`)
          .fontSize(14)
          .margin({ left: 10 });
        Text(`页数: ${this.pageCount}`)
          .fontSize(14)
          .margin({ left: 10 });
        Text(`当前页: ${this.currentPageIndex + 1}`)
          .fontSize(14)
          .margin({ left: 10 });
      }
      .width('100%')
      .height(40)
      .backgroundColor('#F0F0F0');

      // PdfView组件
      PdfView({
        controller: this.controller,
        pageFit: pdfService.PageFit.FIT_WIDTH,
        showScroll: true
      })
        .id('pdfview_example')
        .layoutWeight(1)
        .width('100%');

      // 控制按钮栏
      Row() {
        Button('上一页')
          .onClick(() => {
            if (this.currentPageIndex > 0) {
              this.currentPageIndex--;
              // goToPage跳转到指定页面（索引从0开始）
              this.controller.goToPage(this.currentPageIndex);
            }
          })
          .margin({ right: 5 });

        Button('下一页')
          .onClick(() => {
            if (this.currentPageIndex < this.pageCount - 1) {
              this.currentPageIndex++;
              // goToPage跳转到指定页面（索引从0开始）
              this.controller.goToPage(this.currentPageIndex);
            }
          })
          .margin({ right: 5 });

        Button('缩放+')
          .onClick(() => {
            let currentZoom = this.controller.getPageZoom();
            // setPageZoom缩放比例范围为0.1~10，超出自动调整
            this.controller.setPageZoom(currentZoom + 0.5);
          })
          .margin({ right: 5 });

        Button('缩放-')
          .onClick(() => {
            let currentZoom = this.controller.getPageZoom();
            if (currentZoom > 0.5) {
              // setPageZoom缩放比例范围为0.1~10，超出自动调整
              this.controller.setPageZoom(currentZoom - 0.5);
            }
          });
      }
      .width('100%')
      .height(50)
      .justifyContent(FlexAlign.Center);
    }
    .width('100%')
    .height('100%');
  }
}
