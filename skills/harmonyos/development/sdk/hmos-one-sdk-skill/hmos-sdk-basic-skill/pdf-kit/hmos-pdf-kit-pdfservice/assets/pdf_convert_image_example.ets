import { pdfService } from '@kit.PDFKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PdfConvertImage';
const DOMAIN = 0x0000;

@Entry
@Component
struct PdfConvertImagePage {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  private isConverting: boolean = false;
  private conversionProgress: number = 0;
  private totalPages: number = 0;
  
  aboutToAppear(): void {
    this.initPdfDocument();
  }
  
  aboutToDisappear(): void {
    this.releasePdfDocument();
  }
  
  initPdfDocument(): void {
    try {
      let pdfFilePath = this.context.resourceDir + '/input.pdf';
      
      if (!fileIo.access(pdfFilePath)) {
        hilog.error(DOMAIN, TAG, 'PDF file not found: %{public}s', pdfFilePath);
        return;
      }
      
      this.loadResult = this.pdfDocument.loadDocument(pdfFilePath);
      
      if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        this.totalPages = this.pdfDocument.getPageCount();
        hilog.info(DOMAIN, TAG, 'PDF loaded successfully, total pages: %{public}d', this.totalPages);
      } else {
        hilog.error(DOMAIN, TAG, 'PDF load failed with error: %{public}d', this.loadResult);
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Init exception: %{public}s', error.message);
    }
  }
  
  releasePdfDocument(): void {
    if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
      this.pdfDocument.releaseDocument();
      hilog.info(DOMAIN, TAG, 'PDF document resources released');
    }
  }
  
  async convertToImages(imageFormat: pdfService.ImageFormat): Promise<boolean> {
    if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
      hilog.error(DOMAIN, TAG, 'PDF document not loaded successfully');
      return false;
    }
    
    if (this.isConverting) {
      hilog.warn(DOMAIN, TAG, 'Conversion already in progress');
      return false;
    }
    
    this.isConverting = true;
    this.conversionProgress = 0;
    
    try {
      let outputDir = this.context.filesDir + '/output/';
      
      if (!fileIo.access(outputDir)) {
        fileIo.mkdir(outputDir);
        hilog.info(DOMAIN, TAG, 'Output directory created: %{public}s', outputDir);
      }
      
      let formatName = this.getFormatName(imageFormat);
      let specificOutputDir = outputDir + formatName + '/';
      
      if (!fileIo.access(specificOutputDir)) {
        fileIo.mkdir(specificOutputDir);
      }
      
      hilog.info(DOMAIN, TAG, 'Starting conversion to %{public}s format', formatName);
      
      // 批量转换所有页面为图片文件，imageFormat支持PNG、BMP、JPEG，可选进度回调参数
      let result = this.pdfDocument.convertToImage(
        specificOutputDir,
        imageFormat,
        (progress: number) => {
          this.conversionProgress = progress;
          hilog.info(DOMAIN, TAG, 'Progress: %{public}d%%', progress);
          return true;
        }
      );
      
      if (result) {
        hilog.info(DOMAIN, TAG, 'Conversion completed successfully');
        hilog.info(DOMAIN, TAG, 'Output directory: %{public}s', specificOutputDir);
        hilog.info(DOMAIN, TAG, 'Total pages converted: %{public}d', this.totalPages);
      } else {
        hilog.error(DOMAIN, TAG, 'Conversion failed');
      }
      
      this.isConverting = false;
      return result;
      
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Conversion exception: %{public}s', error.message);
      this.isConverting = false;
      return false;
    }
  }
  
  getFormatName(format: pdfService.ImageFormat): string {
    switch (format) {
      case pdfService.ImageFormat.PNG:
        return 'png';
      case pdfService.ImageFormat.BMP:
        return 'bmp';
      case pdfService.ImageFormat.JPEG:
        return 'jpeg';
      default:
        return 'unknown';
    }
  }
  
  getFormatDisplayName(format: pdfService.ImageFormat): string {
    switch (format) {
      case pdfService.ImageFormat.PNG:
        return 'PNG格式（无损）';
      case pdfService.ImageFormat.BMP:
        return 'BMP格式（无压缩）';
      case pdfService.ImageFormat.JPEG:
        return 'JPEG格式（有损压缩）';
      default:
        return '未知格式';
    }
  }
  
  build() {
    Column({ space: 20 }) {
      Text('PDF文档转图片示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })
      
      if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        Text('PDF文档状态: 已加载')
          .fontSize(16)
          .fontColor(Color.Green)
        
        Text('总页数: ' + this.totalPages + ' 页')
          .fontSize(16)
          .margin({ top: 10 })
        
        if (this.isConverting) {
          Column({ space: 10 }) {
            Text('正在转换...')
              .fontSize(16)
              .fontColor(Color.Orange)
            
            Progress({ value: this.conversionProgress, total: 100, type: ProgressType.Linear })
              .width('80%')
            
            Text('进度: ' + this.conversionProgress + '%')
              .fontSize(14)
          }
          .margin({ top: 20 })
        } else if (this.conversionProgress > 0) {
          Text('转换完成！')
            .fontSize(16)
            .fontColor(Color.Blue)
            .margin({ top: 20 })
        }
        
        Row({ space: 10 }) {
          Button('转换为PNG')
            .onClick(async () => {
              await this.convertToImages(pdfService.ImageFormat.PNG);
            })
            .enabled(!this.isConverting)
            .width('30%')
          
          Button('转换为JPEG')
            .onClick(async () => {
              await this.convertToImages(pdfService.ImageFormat.JPEG);
            })
            .enabled(!this.isConverting)
            .width('30%')
          
          Button('转换为BMP')
            .onClick(async () => {
              await this.convertToImages(pdfService.ImageFormat.BMP);
            })
            .enabled(!this.isConverting)
            .width('30%')
        }
        .margin({ top: 20 })
        
        Column({ space: 8 }) {
          Text('格式说明:')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
          
          Text('PNG: 无损压缩，质量最高，文件较大')
            .fontSize(12)
          
          Text('JPEG: 有损压缩，文件较小，适合照片')
            .fontSize(12)
          
          Text('BMP: 无压缩，文件最大，质量最好')
            .fontSize(12)
        }
        .margin({ top: 20, left: 20, right: 20 })
        
      } else {
        Column({ space: 10 }) {
          Text('PDF文档状态: 未加载')
            .fontSize(16)
            .fontColor(Color.Red)
          
          Text('错误信息:')
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
          
          Text(this.getErrorMessage(this.loadResult))
            .fontSize(14)
            .fontColor(Color.Red)
        }
        .margin({ top: 20 })
      }
      
      Button('重新加载PDF')
        .onClick(() => {
          this.releasePdfDocument();
          this.initPdfDocument();
        })
        .width('60%')
        .margin({ top: 20 })
      
      Text('说明: 将input.pdf文件放在src/main/resources/resfile目录下')
        .fontSize(12)
        .fontColor(Color.Gray)
        .margin({ top: 20, bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
  
  getErrorMessage(errorCode: pdfService.ParseResult): string {
    switch (errorCode) {
      case pdfService.ParseResult.PARSE_ERROR_FORMAT:
        return 'PDF格式错误，请检查文件格式';
      case pdfService.ParseResult.PARSE_ERROR_PASSWORD:
        return 'PDF已加密，需要提供密码';
      case pdfService.ParseResult.PARSE_ERROR_OTHER:
        return '其他错误，请检查文件路径和权限';
      default:
        return '未知错误';
    }
  }
}