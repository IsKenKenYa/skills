import { pdfService } from '@kit.PDFKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

@Entry
@Component
struct PdfConvertPageFull {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  
  aboutToAppear(): void {
    this.loadPdfDocument();
  }
  
  aboutToDisappear(): void {
    if (this.pdfDocument) {
      this.pdfDocument.releaseDocument();
    }
  }
  
  private loadPdfDocument(): void {
    const filePath = this.context.resourceDir + '/input.pdf';
    this.loadResult = this.pdfDocument.loadDocument(filePath);
    
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.error(0x0000, 'PdfConvert', `PDF加载失败: ${this.loadResult}`);
    } else {
      hilog.info(0x0000, 'PdfConvert', `PDF加载成功，总页数: ${this.pdfDocument.getPageCount()}`);
    }
  }
  
  private async pixelMap2Buffer(pixelMap: image.PixelMap): Promise<ArrayBuffer> {
    return new Promise((resolve, reject) => {
      const packOpts: image.PackingOption = { 
        format: 'image/jpeg', 
        quality: 98 
      };
      
      const imagePackerApi = image.createImagePacker();
      imagePackerApi.packToData(pixelMap, packOpts).then((buffer: ArrayBuffer) => {
        resolve(buffer);
      }).catch((err: BusinessError) => {
        hilog.error(0x0000, 'PdfConvert', `图片打包失败: ${err.message}`);
        reject(err);
      });
    });
  }
  
  private async saveImageBuffer(buffer: ArrayBuffer, fileName: string): Promise<string> {
    const outputPath = `${this.context.filesDir}/${fileName}`;
    
    try {
      const file = fileIo.openSync(outputPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      await fileIo.write(file.fd, buffer);
      await fileIo.close(file.fd);
      
      hilog.info(0x0000, 'PdfConvert', `图片已保存: ${outputPath}`);
      return outputPath;
    } catch (e) {
      const error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfConvert', `图片保存失败: ${error.message}`);
      throw error;
    }
  }
  
  private async convertSinglePage(pageIndex: number): Promise<string | null> {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.error(0x0000, 'PdfConvert', 'PDF未成功加载');
      return null;
    }
    
    const pageCount = this.pdfDocument.getPageCount();
    if (pageIndex < 0 || pageIndex >= pageCount) {
      hilog.error(0x0000, 'PdfConvert', `页面索引超出范围: ${pageIndex}`);
      return null;
    }
    
    try {
      const page = this.pdfDocument.getPage(pageIndex);
      // 整页转换：page.getPagePixelMap()返回image.PixelMap
      const pixelMap: image.PixelMap = page.getPagePixelMap();
      
      if (!pixelMap) {
        hilog.error(0x0000, 'PdfConvert', '获取页面图片失败');
        return null;
      }
      
      // 使用image.createImagePacker().packToData将PixelMap转为图片文件保存
      const buffer = await this.pixelMap2Buffer(pixelMap);
      const fileName = `page_${pageIndex}_${Date.now()}.jpeg`;
      return await this.saveImageBuffer(buffer, fileName);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(0x0000, 'PdfConvert', `转换失败: ${err.message}`);
      return null;
    }
  }
  
  build() {
    Column() {
      Text('PDF单页转换为图片')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });
      
      Button('转换第1页为图片')
        .width('80%')
        .onClick(async () => {
          const result = await this.convertSinglePage(0);
          if (result) {
            AlertDialog.show({
              message: `图片已保存: ${result}`,
            });
          } else {
            AlertDialog.show({
              message: '转换失败，请检查PDF文档',
            });
          }
        });
      
      Button('转换第2页为图片')
        .width('80%')
        .margin({ top: 10 })
        .onClick(async () => {
          const result = await this.convertSinglePage(1);
          if (result) {
            AlertDialog.show({
              message: `图片已保存: ${result}`,
            });
          } else {
            AlertDialog.show({
              message: '转换失败，请检查PDF文档',
            });
          }
        });
    }
    .width('100%')
    .height('100%');
  }
}