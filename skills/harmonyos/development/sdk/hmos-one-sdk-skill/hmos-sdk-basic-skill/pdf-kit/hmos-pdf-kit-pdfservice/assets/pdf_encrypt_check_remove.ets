import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct PdfEncryptCheckRemove {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;
  
  build() {
    Column() {
      Text('PDF加密检测与删除示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      Button('检测PDF加密状态')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.checkEncryptionStatus();
        })
      
      Button('删除PDF加密')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.removeEncryption();
        })
      
      Button('完整流程演示')
        .width('80%')
        .onClick(async () => {
          await this.fullProcessDemo();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  private async checkEncryptionStatus(): Promise<void> {
    let filePath = this.context.resourceDir + '/input.pdf';
    
    try {
      if (!this.checkFileExists(filePath)) {
        hilog.error(0x0000, 'PdfEncrypt', '文件不存在: %{public}s', filePath);
        return;
      }
      
      let loadResult = this.pdfDocument.loadDocument(filePath, '');
      
      if (pdfService.ParseResult.PARSE_SUCCESS === loadResult) {
        // 调用isEncrypted判断文档是否已加密
        let isEncrypted = this.pdfDocument.isEncrypted(filePath);
        
        hilog.info(0x0000, 'PdfEncrypt', 'PDF加密状态: %{public}s', 
          isEncrypted ? '已加密' : '未加密');
        
        this.pdfDocument.releaseDocument();
      } else {
        hilog.error(0x0000, 'PdfEncrypt', '加载文档失败,错误码: %{public}d', loadResult);
      }
    } catch (error) {
      hilog.error(0x0000, 'PdfEncrypt', '检测加密状态异常: %{public}s', error.message);
    }
  }
  
  private async removeEncryption(): Promise<void> {
    let filePath = this.context.resourceDir + '/input.pdf';
    let outputPath = this.context.filesDir + '/output.pdf';
    
    try {
      if (!this.checkFileExists(filePath)) {
        hilog.error(0x0000, 'PdfEncrypt', '文件不存在: %{public}s', filePath);
        return;
      }
      
      let loadResult = this.pdfDocument.loadDocument(filePath, '');
      
      if (pdfService.ParseResult.PARSE_SUCCESS === loadResult) {
        let isEncrypted = this.pdfDocument.isEncrypted(filePath);
        
        if (isEncrypted) {
          // 调用removeSecurity删除加密锁（仅支持AES-256）
          let removeResult = this.pdfDocument.removeSecurity();
          
          if (removeResult) {
            hilog.info(0x0000, 'PdfEncrypt', '删除加密成功');
            
            // 删除加密后必须调用saveDocument保存到新路径
            let saveResult = this.pdfDocument.saveDocument(outputPath);
            
            if (saveResult) {
              hilog.info(0x0000, 'PdfEncrypt', '保存文档成功: %{public}s', outputPath);
            } else {
              hilog.error(0x0000, 'PdfEncrypt', '保存文档失败');
            }
          } else {
            hilog.error(0x0000, 'PdfEncrypt', '删除加密失败');
          }
        } else {
          hilog.warn(0x0000, 'PdfEncrypt', '文档未加密,无需删除');
        }
        
        this.pdfDocument.releaseDocument();
      } else {
        hilog.error(0x0000, 'PdfEncrypt', '加载文档失败,错误码: %{public}d', loadResult);
      }
    } catch (error) {
      hilog.error(0x0000, 'PdfEncrypt', '删除加密异常: %{public}s', error.message);
    }
  }
  
  private async fullProcessDemo(): Promise<void> {
    let filePath = this.context.resourceDir + '/input.pdf';
    let outputPath = this.context.filesDir + '/output_decrypted.pdf';
    
    try {
      hilog.info(0x0000, 'PdfEncrypt', '=== 开始完整流程演示 ===');
      
      if (!this.checkFileExists(filePath)) {
        hilog.error(0x0000, 'PdfEncrypt', '步骤1失败: 文件不存在');
        return;
      }
      hilog.info(0x0000, 'PdfEncrypt', '步骤1成功: 文件存在检查通过');
      
      let loadResult = this.pdfDocument.loadDocument(filePath, '');
      if (pdfService.ParseResult.PARSE_SUCCESS !== loadResult) {
        hilog.error(0x0000, 'PdfEncrypt', '步骤2失败: 文档加载失败,错误码: %{public}d', loadResult);
        return;
      }
      hilog.info(0x0000, 'PdfEncrypt', '步骤2成功: 文档加载成功');
      
      let isEncrypted = this.pdfDocument.isEncrypted(filePath);
      hilog.info(0x0000, 'PdfEncrypt', '步骤3成功: 加密状态检测完成 - %{public}s',
        isEncrypted ? '已加密' : '未加密');
      
      if (isEncrypted) {
        let removeResult = this.pdfDocument.removeSecurity();
        if (!removeResult) {
          hilog.error(0x0000, 'PdfEncrypt', '步骤4失败: 删除加密失败');
          this.pdfDocument.releaseDocument();
          return;
        }
        hilog.info(0x0000, 'PdfEncrypt', '步骤4成功: 删除加密成功');
        
        let saveResult = this.pdfDocument.saveDocument(outputPath);
        if (!saveResult) {
          hilog.error(0x0000, 'PdfEncrypt', '步骤5失败: 保存文档失败');
          this.pdfDocument.releaseDocument();
          return;
        }
        hilog.info(0x0000, 'PdfEncrypt', '步骤5成功: 保存文档成功 - %{public}s', outputPath);
      } else {
        hilog.info(0x0000, 'PdfEncrypt', '文档未加密,跳过删除加密步骤');
      }
      
      this.pdfDocument.releaseDocument();
      hilog.info(0x0000, 'PdfEncrypt', '步骤6成功: 释放资源');
      hilog.info(0x0000, 'PdfEncrypt', '=== 完整流程演示结束 ===');
      
    } catch (error) {
      hilog.error(0x0000, 'PdfEncrypt', '完整流程演示异常: %{public}s', error.message);
      this.pdfDocument.releaseDocument();
    }
  }
  
  private checkFileExists(filePath: string): boolean {
    try {
      let stat = fs.statSync(filePath);
      return stat.isFile();
    } catch (error) {
      return false;
    }
  }
}