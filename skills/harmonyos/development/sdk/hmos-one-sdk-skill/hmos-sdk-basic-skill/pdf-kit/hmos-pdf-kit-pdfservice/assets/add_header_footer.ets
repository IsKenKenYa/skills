import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Font } from '@kit.ArkUI';

@Entry
@Component
struct AddHeaderFooterPage {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;

  build() {
    Column() {
      Button('添加页眉页脚').onClick(async () => {
        await this.addHeaderFooterExample();
      });
      
      Button('删除页眉页脚').onClick(async () => {
        await this.removeHeaderFooterExample();
      });
      
      Button('检查页眉页脚').onClick(() => {
        this.checkHeaderFooter();
      });
    }
  }

  async addHeaderFooterExample(): Promise<void> {
    try {
      let filePath = this.context.resourceDir + '/input.pdf';
      let loadResult = this.pdfDocument.loadDocument(filePath);
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        // 创建HeaderFooterInfo对象，设置fontInfo、textSize、textColor、charset、margins
        let hfInfo: pdfService.HeaderFooterInfo = new pdfService.HeaderFooterInfo();
        hfInfo.fontInfo = new pdfService.FontInfo();
        
        let font: Font = new Font();
        // 使用Font.getFontByName('HarmonyOS Sans')?.path获取字体路径
        hfInfo.fontInfo.fontPath = font.getFontByName('HarmonyOS Sans')?.path;
        hfInfo.fontInfo.fontName = '';
        
        hfInfo.textSize = 10;
        hfInfo.charset = pdfService.CharsetType.PDF_FONT_DEFAULT_CHARSET;
        hfInfo.underline = false;
        hfInfo.textColor = 0x00000000;
        
        hfInfo.leftMargin = 1.0;
        hfInfo.topMargin = 40.0;
        hfInfo.rightMargin = 1.0;
        hfInfo.bottomMargin = 40.0;
        
        // 设置6个位置文本，支持占位符：<<dd.mm.yyyy>>日期、<<m/d/yyyy>>日期、<<1/n>>页码、<<1>>页码
        hfInfo.headerLeftText = 'left H <<dd.mm.yyyy>> <<1/n>>';
        hfInfo.headerCenterText = 'center H <<m/d/yyyy>> <<1>>';
        hfInfo.headerRightText = 'right H <<m/d>><<1/n>>';
        
        hfInfo.footerLeftText = 'left F <<m/d>><<1>>';
        hfInfo.footerCenterText = 'center F <<m/d>><<1>>';
        hfInfo.footerRightText = 'right F <<dd.mm.yyyy>><<1>>';
        
        // 添加页眉页脚（1-5页，奇偶页都加），页面数>50时必须使用后台线程
        this.pdfDocument.addHeaderFooter(hfInfo, 1, 5, true, true);
        
        let outPdfPath = this.context.filesDir + '/testAddHeaderFooter.pdf';
        let result = this.pdfDocument.saveDocument(outPdfPath);
        
        if (result) {
          hilog.info(0x0000, 'AddHeaderFooter', 'addHeaderFooter success!');
          AlertDialog.show({
            title: '操作成功',
            message: '页眉页脚已成功添加',
          });
        } else {
          hilog.error(0x0000, 'AddHeaderFooter', 'saveDocument failed');
          AlertDialog.show({
            title: '保存失败',
            message: '文档保存失败，请检查存储空间',
          });
        }
      } else {
        hilog.error(0x0000, 'AddHeaderFooter', 'loadDocument failed: %{public}d', loadResult);
        AlertDialog.show({
          title: '加载失败',
          message: 'PDF文档加载失败，请检查文件完整性',
        });
      }
    } catch (error) {
      hilog.error(0x0000, 'AddHeaderFooter', 'Exception: %{public}s', error.message);
      AlertDialog.show({
        title: '异常',
        message: '操作发生异常：' + error.message,
      });
    } finally {
      this.pdfDocument.releaseDocument();
    }
  }

  async removeHeaderFooterExample(): Promise<void> {
    try {
      let filePath = this.context.filesDir + '/testAddHeaderFooter.pdf';
      let loadResult = this.pdfDocument.loadDocument(filePath);
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        if (this.pdfDocument.hasHeaderFooter()) {
          let removeResult = this.pdfDocument.removeHeaderFooter();
          
          if (removeResult) {
            let outPdfPath = this.context.filesDir + '/removeHeaderFooter.pdf';
            let result = this.pdfDocument.saveDocument(outPdfPath);
            
            if (result) {
              hilog.info(0x0000, 'RemoveHeaderFooter', 'removeHeaderFooter success!');
              AlertDialog.show({
                title: '操作成功',
                message: '页眉页脚已成功删除',
              });
            } else {
              hilog.error(0x0000, 'RemoveHeaderFooter', 'saveDocument failed');
              AlertDialog.show({
                title: '保存失败',
                message: '文档保存失败',
              });
            }
          } else {
            hilog.error(0x0000, 'RemoveHeaderFooter', 'removeHeaderFooter failed');
            AlertDialog.show({
              title: '删除失败',
              message: '页眉页脚删除失败',
            });
          }
        } else {
          hilog.warn(0x0000, 'RemoveHeaderFooter', 'Document has no header footer');
          AlertDialog.show({
            title: '无页眉页脚',
            message: '文档中没有页眉页脚',
          });
        }
      } else {
        hilog.error(0x0000, 'RemoveHeaderFooter', 'loadDocument failed: %{public}d', loadResult);
        AlertDialog.show({
          title: '加载失败',
          message: 'PDF文档加载失败',
        });
      }
    } catch (error) {
      hilog.error(0x0000, 'RemoveHeaderFooter', 'Exception: %{public}s', error.message);
      AlertDialog.show({
        title: '异常',
        message: '操作发生异常：' + error.message,
      });
    } finally {
      this.pdfDocument.releaseDocument();
    }
  }

  checkHeaderFooter(): void {
    try {
      let filePath = this.context.filesDir + '/testAddHeaderFooter.pdf';
      let loadResult = this.pdfDocument.loadDocument(filePath);
      
      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        let hasHF = this.pdfDocument.hasHeaderFooter();
        
        if (hasHF) {
          let hfInfo = this.pdfDocument.getHeaderFooter();
          hilog.info(0x0000, 'CheckHeaderFooter', 'Header footer exists');
          hilog.info(0x0000, 'CheckHeaderFooter', 'Text size: %{public}d', hfInfo.textSize);
          hilog.info(0x0000, 'CheckHeaderFooter', 'Header left text: %{public}s', hfInfo.headerLeftText);
          
          AlertDialog.show({
            title: '页眉页脚信息',
            message: `文档包含页眉页脚\n文本大小：${hfInfo.textSize}\n页眉左侧：${hfInfo.headerLeftText}`,
          });
        } else {
          hilog.info(0x0000, 'CheckHeaderFooter', 'No header footer');
          AlertDialog.show({
            title: '无页眉页脚',
            message: '文档中没有页眉页脚',
          });
        }
      } else {
        hilog.error(0x0000, 'CheckHeaderFooter', 'loadDocument failed');
      }
    } catch (error) {
      hilog.error(0x0000, 'CheckHeaderFooter', 'Exception: %{public}s', error.message);
    } finally {
      this.pdfDocument.releaseDocument();
    }
  }
}