import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct PdfOpenSaveExample {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
  private filePath: string = '';
  
  @State message: string = 'PDF Document Open & Save Example';
  @State loadStatus: string = 'Not loaded';
  @State saveStatus: string = 'Not saved';
  @State saveEnable: boolean = false;
  
  aboutToAppear(): void {
    this.filePath = this.context.filesDir + '/input.pdf';
    this.preparePdfFile();
  }
  
  aboutToDisappear(): void {
    if (this.pdfDocument) {
      this.pdfDocument.releaseDocument();
    }
  }
  
  preparePdfFile(): void {
    try {
      let res = fileIo.accessSync(this.filePath);
      if (!res) {
        hilog.info(0x0000, 'PdfExample', 'PDF file not found, copying from resources');
        let content: Uint8Array = this.context.resourceManager.getRawFileContentSync('resfile/input.pdf');
        let fdSand = fileIo.openSync(
          this.filePath, 
          fileIo.OpenMode.WRITE_ONLY | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC
        );
        fileIo.writeSync(fdSand.fd, content.buffer);
        fileIo.closeSync(fdSand.fd);
        hilog.info(0x0000, 'PdfExample', 'PDF file copied successfully');
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfExample', `Failed to prepare PDF file. Code: ${error.code}, message: ${error.message}`);
      this.loadStatus = `Prepare failed: ${error.message}`;
    }
  }
  
  loadPdfDocument(): void {
    try {
      hilog.info(0x0000, 'PdfExample', 'Loading PDF document...');
      
      // 加载文档（带进度回调），loadDocument不支持重复调用，二次调用前必须先releaseDocument
      let onProgress = (progress: number): number => {
        hilog.info(0x0000, 'PdfExample', `Loading progress: ${progress}%`);
        this.loadStatus = `Loading: ${progress}%`;
        return progress;
      };
      
      // loadDocument的password参数为可选（默认空字符串），无密码文档可传''或省略
      let loadResult: pdfService.ParseResult = this.pdfDocument.loadDocument(this.filePath, '', onProgress);
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        this.loadStatus = 'Loaded successfully';
        this.saveEnable = true;
        hilog.info(0x0000, 'PdfExample', 'PDF document loaded successfully');
        
        let pageCount: number = this.pdfDocument.getPageCount();
        hilog.info(0x0000, 'PdfExample', `PDF has ${pageCount} pages`);
      } else {
        this.loadStatus = `Load failed: error code ${loadResult}`;
        hilog.error(0x0000, 'PdfExample', `Failed to load PDF document. Error code: ${loadResult}`);
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfExample', `Failed to loadDocument. Code: ${error.code}, message: ${error.message}`);
      this.loadStatus = `Load failed: ${error.message}`;
    }
  }
  
  saveAsPdfDocument(): void {
    try {
      hilog.info(0x0000, 'PdfExample', 'Saving PDF document as new file...');
      
      let outPdfPath: string = this.context.filesDir + '/testSaveAsPdf.pdf';
      
      let onProgress = (progress: number): number => {
        hilog.info(0x0000, 'PdfExample', `Saving progress: ${progress}%`);
        this.saveStatus = `Saving: ${progress}%`;
        return progress;
      };
      
      let result: boolean = this.pdfDocument.saveDocument(outPdfPath, onProgress);
      
      if (result) {
        this.saveStatus = 'Saved successfully (Save As)';
        hilog.info(0x0000, 'PdfExample', `PDF document saved successfully to: ${outPdfPath}`);
      } else {
        this.saveStatus = 'Save As failed';
        hilog.error(0x0000, 'PdfExample', 'Failed to save PDF document');
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfExample', `Failed to saveDocument. Code: ${error.code}, message: ${error.message}`);
      this.saveStatus = `Save failed: ${error.message}`;
    }
  }
  
  savePdfDocument(): void {
    try {
      hilog.info(0x0000, 'PdfExample', 'Saving PDF document (overwrite original)...');
      
      // 覆盖原文件时先复制到临时路径，文档不可同时读写
      let tempDir: string = this.context.tempDir;
      let tempFilePath: string = tempDir + `/temp_${Date.now()}.pdf`;
      
      fileIo.copyFileSync(this.filePath, tempFilePath);
      hilog.info(0x0000, 'PdfExample', `Copied to temporary file: ${tempFilePath}`);
      
      let tempPdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
      let loadResult: pdfService.ParseResult = tempPdfDocument.loadDocument(tempFilePath, '');
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        let result: boolean = tempPdfDocument.saveDocument(this.filePath);
        
        if (result) {
          this.saveStatus = 'Saved successfully (overwrite)';
          hilog.info(0x0000, 'PdfExample', 'PDF document saved successfully (overwrite original)');
        } else {
          this.saveStatus = 'Save failed (overwrite)';
          hilog.error(0x0000, 'PdfExample', 'Failed to save PDF document (overwrite)');
        }
        
        tempPdfDocument.releaseDocument();
        hilog.info(0x0000, 'PdfExample', 'Temporary PDF document released');
      } else {
        this.saveStatus = 'Load temp file failed';
        hilog.error(0x0000, 'PdfExample', 'Failed to load temporary PDF document');
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfExample', `Failed to save document. Code: ${error.code}, message: ${error.message}`);
      this.saveStatus = `Save failed: ${error.message}`;
    }
  }
  
  releasePdfDocument(): void {
    try {
      if (this.pdfDocument) {
        this.pdfDocument.releaseDocument();
        this.loadStatus = 'Released';
        this.saveEnable = false;
        hilog.info(0x0000, 'PdfExample', 'PDF document released successfully');
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(0x0000, 'PdfExample', `Failed to release document. Code: ${error.code}, message: ${error.message}`);
    }
  }
  
  build() {
    Column({ space: 10 }) {
      Text(this.message)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })
      
      Text(`Load Status: ${this.loadStatus}`)
        .fontSize(16)
        .margin({ top: 10 })
      
      Text(`Save Status: ${this.saveStatus}`)
        .fontSize(16)
        .margin({ top: 5 })
      
      Button('Load PDF')
        .width('80%')
        .onClick(() => {
          this.loadPdfDocument();
        })
        .margin({ top: 20 })
      
      Button('Save As PDF')
        .width('80%')
        .enabled(this.saveEnable)
        .onClick(() => {
          this.saveAsPdfDocument();
        })
        .margin({ top: 10 })
      
      Button('Save PDF (Overwrite)')
        .width('80%')
        .enabled(this.saveEnable)
        .onClick(() => {
          this.savePdfDocument();
        })
        .margin({ top: 10 })
      
      Button('Release PDF')
        .width('80%')
        .onClick(() => {
          this.releasePdfDocument();
        })
        .margin({ top: 10 })
      
      Text('Note: Ensure input.pdf is in src/main/resources/resfile/')
        .fontSize(14)
        .fontColor(Color.Gray)
        .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}