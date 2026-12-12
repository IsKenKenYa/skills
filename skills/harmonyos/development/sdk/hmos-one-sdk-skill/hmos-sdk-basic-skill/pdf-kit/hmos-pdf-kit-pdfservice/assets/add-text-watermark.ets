import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Font } from '@kit.ArkUI';

@Entry
@Component
struct AddTextWatermarkPage {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;

  build() {
    Column() {
      Button('添加文本水印').onClick(async () => {
        await this.addTextWatermark();
      })
        .width('80%')
        .height(50)
        .margin({ top: 20 });

      Button('释放资源').onClick(() => {
        this.pdfDocument.releaseDocument();
        hilog.info(0x0000, 'AddTextWatermark', 'Document released');
      })
        .width('80%')
        .height(50)
        .margin({ top: 10 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  async addTextWatermark(): Promise<void> {
    try {
      let filePath = this.context.resourceDir + '/input.pdf';
      
      let loadResult = this.pdfDocument.loadDocument(filePath);
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.info(0x0000, 'AddTextWatermark', 'Document loaded successfully');
        
        // 创建文本水印对象，设置watermarkType为WATERMARK_TEXT
        let wminfo: pdfService.TextWatermarkInfo = new pdfService.TextWatermarkInfo();
        wminfo.watermarkType = pdfService.WatermarkType.WATERMARK_TEXT;
        wminfo.content = 'Confidential Document';
        wminfo.textSize = 30;
        wminfo.textColor = 200;
        
        wminfo.fontInfo = new pdfService.FontInfo();
        // 字体路径获取应使用可选链font.getFontByName('HarmonyOS Sans')?.path并添加fallback
        let font: Font = new Font();
        let fontPath = font.getFontByName('HarmonyOS Sans').path;
        
        if (fontPath && fontPath.length > 0) {
          wminfo.fontInfo.fontPath = fontPath;
        } else {
          wminfo.fontInfo.fontPath = '/system/fonts/HarmonyOS_Sans.ttf';
          hilog.warn(0x0000, 'AddTextWatermark', 'Using fallback font path');
        }
        
        wminfo.opacity = 0.5;
        wminfo.isOnTop = true;
        wminfo.rotation = 45;
        wminfo.scale = 1.5;
        wminfo.verticalAlignment = pdfService.WatermarkAlignment.WATERMARK_ALIGNMENT_TOP;
        wminfo.horizontalAlignment = pdfService.WatermarkAlignment.WATERMARK_ALIGNMENT_LEFT;
        wminfo.horizontalSpace = 1.0;
        wminfo.verticalSpace = 1.0;
        
        // 添加水印（0-5页，奇偶页都加），addWatermark为耗时操作，建议异步
        this.pdfDocument.addWatermark(wminfo, 0, 5, true, true);
        
        let outPdfPath = this.context.filesDir + '/output_text_watermark.pdf';
        let result = this.pdfDocument.saveDocument(outPdfPath);
        
        if (result) {
          hilog.info(0x0000, 'AddTextWatermark', 'Text watermark added and saved successfully to %{public}s', outPdfPath);
        } else {
          hilog.error(0x0000, 'AddTextWatermark', 'Failed to save document');
        }
      } else {
        this.handleLoadError(loadResult);
      }
    } catch (error) {
      hilog.error(0x0000, 'AddTextWatermark', 'Exception: %{public}s', error.message);
    }
  }

  handleLoadError(errorCode: pdfService.ParseResult): void {
    switch (errorCode) {
      case pdfService.ParseResult.PARSE_ERROR_FILE:
        hilog.error(0x0000, 'AddTextWatermark', 'File error: file not found or cannot be accessed');
        break;
      case pdfService.ParseResult.PARSE_ERROR_FORMAT:
        hilog.error(0x0000, 'AddTextWatermark', 'Format error: invalid PDF format');
        break;
      case pdfService.ParseResult.PARSE_ERROR_PASSWORD:
        hilog.error(0x0000, 'AddTextWatermark', 'Password error: PDF is password protected');
        break;
      case pdfService.ParseResult.PARSE_ERROR_HANDLER:
        hilog.error(0x0000, 'AddTextWatermark', 'Handler error');
        break;
      case pdfService.ParseResult.PARSE_ERROR_CERT:
        hilog.error(0x0000, 'AddTextWatermark', 'Certificate error');
        break;
      default:
        hilog.error(0x0000, 'AddTextWatermark', 'Unknown error: %{public}d', errorCode);
    }
    this.pdfDocument.releaseDocument();
  }
}