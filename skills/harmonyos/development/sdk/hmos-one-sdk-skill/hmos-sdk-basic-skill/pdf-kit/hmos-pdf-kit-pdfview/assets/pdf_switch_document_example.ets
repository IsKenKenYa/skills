import { pdfService, pdfViewManager, PdfView } from '@kit.PDFKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@ohos.base';

const DOMAIN: number = 0x0000;
const TAG: string = 'SwitchDocumentDemo';

@Entry
@Component
struct Index {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private filePath1: string = '';
  private filePath2: string = '';
  private switchFlag: boolean = true;
  @State isLoading: boolean = false;

  private makeSureFileExist(filePath: string): void {
    let fileName: string = filePath.split('/').pop() || '';
    try {
      let context = this.getUIContext().getHostContext() as Context;
      let res = fileIo.accessSync(filePath);
      if (!res) {
        let content: Uint8Array = context.resourceManager.getRawFileContentSync(`rawfile/${fileName}`);
        let fdSand = fileIo.openSync(filePath, fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
        fileIo.writeSync(fdSand.fd, content.buffer);
        fileIo.closeSync(fdSand.fd);
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DOMAIN, TAG, `Code: ${error.code}, message: ${error.message}`);
    }
  }

  aboutToAppear(): void {
    let context = this.getUIContext().getHostContext() as Context;
    let dir: string = context.filesDir;
    this.filePath1 = dir + '/pdf1.pdf';
    this.filePath2 = dir + '/pdf2.pdf';
    this.makeSureFileExist(this.filePath1);
    this.makeSureFileExist(this.filePath2);

    (async () => {
      let filePath: string = this.switchFlag ? this.filePath1 : this.filePath2;
      // @State isLoading控制PdfView渲染时机，加载前设为true显示加载界面
      this.isLoading = true;
      let loadResult: pdfService.ParseResult = await this.controller.loadDocument(filePath);
      // 加载完成后设为false显示PdfView
      this.isLoading = false;

      if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.error(DOMAIN, TAG, 'Controller load PDF failed');
        return;
      }
    })();
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (!this.isLoading) {
        PdfView({
          controller: this.controller,
          pageFit: pdfService.PageFit.FIT_WIDTH,
          showScroll: false
        })
          .width('100%')
          .height('100%')
      } else {
        Column() {
          Text('加载中...')
            .fontSize(20)
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }

      Row() {
        Button('SwitchDocument')
          .onClick(async () => {
            this.switchFlag = !this.switchFlag;
            let filePath: string = this.switchFlag ? this.filePath1 : this.filePath2;

            // 文档切换时序：releaseDocument → loadDocument → setPageFit
            // 必须先释放当前文档
            this.controller.releaseDocument();
            this.isLoading = true; // 显示加载界面，隐藏PdfView

            let loadResult: pdfService.ParseResult = await this.controller.loadDocument(filePath);
            this.isLoading = false; // 加载完成，显示PdfView

            if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
              hilog.error(DOMAIN, TAG, 'Controller load PDF failed');
              return;
            }

            // 切换文档后设置页面适配
            this.controller.setPageFit(pdfService.PageFit.FIT_WIDTH);
          })
      }
    }
    .height('100%')
    .width('100%')
  }
}
