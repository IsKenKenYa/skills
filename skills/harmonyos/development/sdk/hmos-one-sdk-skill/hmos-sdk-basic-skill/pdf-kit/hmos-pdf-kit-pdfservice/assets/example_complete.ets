import { pdfService } from '@kit.PDFKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Font } from '@kit.ArkUI';
import { fileIo as fs } from '@kit.CoreFileKit';

@Entry
@Component
struct CompletePdfExample {
  private pdfDocument: pdfService.PdfDocument = new pdfService.PdfDocument();
  private context = this.getUIContext().getHostContext() as Context;

  aboutToAppear(): void {
    hilog.info(0x0000, 'CompletePdfExample', '初始化PDF编辑示例');
  }

  async completeOperation(): Promise<void> {
    try {
      let filePath = this.context.filesDir + '/input.pdf';

      if (!fs.access(filePath)) {
        hilog.error(0x0000, 'CompletePdfExample', '文件不存在：%{public}s', filePath);
        return;
      }

      let loadResult = this.pdfDocument.loadDocument(filePath);

      if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.error(0x0000, 'CompletePdfExample', '加载文档失败，错误码：%{public}d', loadResult);
        return;
      }

      hilog.info(0x0000, 'CompletePdfExample', '文档加载成功');

      let pageCount = this.pdfDocument.getPageCount();
      hilog.info(0x0000, 'CompletePdfExample', '文档页数：%{public}d', pageCount);

      if (pageCount === 0) {
        hilog.error(0x0000, 'CompletePdfExample', '文档页数为0');
        this.pdfDocument.releaseDocument();
        return;
      }

      let page: pdfService.PdfPage = this.pdfDocument.getPage(0);
      let pageWidth = page.getWidth();
      let pageHeight = page.getHeight();

      hilog.info(0x0000, 'CompletePdfExample', '页面尺寸：宽=%{public}d，高=%{public}d', pageWidth, pageHeight);

      // 添加文本、图片和批注
      await this.addTextToPage(page);
      await this.addImageToPage(page);
      await this.addAnnotationToPage(page);

      let outPdfPath = this.context.filesDir + '/output_complete.pdf';
      let result = this.pdfDocument.saveDocument(outPdfPath);

      if (result) {
        hilog.info(0x0000, 'CompletePdfExample', '文档保存成功：%{public}s', outPdfPath);

        let report = {
          status: 'success',
          pdfPath: outPdfPath,
          pageCount: pageCount,
          operations: {
            textAdded: true,
            imageAdded: true,
            annotationAdded: true
          }
        };
        hilog.info(0x0000, 'CompletePdfExample', '操作报告：%{public}s', JSON.stringify(report));
      } else {
        hilog.error(0x0000, 'CompletePdfExample', '文档保存失败');
      }

      this.pdfDocument.releaseDocument();
    } catch (error) {
      hilog.error(0x0000, 'CompletePdfExample', '操作失败：%{public}s', error.message);
    }
  }

  private async addTextToPage(page: pdfService.PdfPage): Promise<void> {
    try {
      let str = 'PDF编辑示例 - 添加文本';
      let fontInfo = new pdfService.FontInfo();
      let font: Font = new Font();
      let fontPath = font.getFontByName('HarmonyOS Sans')?.path;

      if (!fontPath) {
        hilog.warn(0x0000, 'CompletePdfExample', '字体路径获取失败，使用默认字体');
        fontInfo.fontPath = '/system/fonts/HarmonyOS_Sans_SC_Black.ttf';
      } else {
        fontInfo.fontPath = fontPath;
      }
      fontInfo.fontName = '';

      let style: pdfService.TextStyle = {
        textColor: 0x000000,
        textSize: 30,
        fontInfo: fontInfo
      };

      // 添加文本：page.addTextObject(str, x, y, style)
      page.addTextObject(str, 50, 50, style);
      hilog.info(0x0000, 'CompletePdfExample', '添加文本成功');
    } catch (error) {
      hilog.error(0x0000, 'CompletePdfExample', '添加文本失败：%{public}s', error.message);
    }
  }

  private async addImageToPage(page: pdfService.PdfPage): Promise<void> {
    try {
      let imagePath = this.context.resourceDir + '/img.jpg';

      if (!fs.access(imagePath)) {
        hilog.warn(0x0000, 'CompletePdfExample', '图片文件不存在，跳过添加图片');
        return;
      }

      // 添加图片：page.addImageObject(imagePath, x, y, width, height)
      page.addImageObject(imagePath, 150, 150, 200, 200);
      hilog.info(0x0000, 'CompletePdfExample', '添加图片成功');
    } catch (error) {
      hilog.error(0x0000, 'CompletePdfExample', '添加图片失败：%{public}s', error.message);
    }
  }

  private async addAnnotationToPage(page: pdfService.PdfPage): Promise<void> {
    try {
      let aInfo = new pdfService.TextAnnotationInfo();
      aInfo.iconName = 'Document';
      aInfo.content = '这是批注内容';
      aInfo.subject = '批注主题';
      aInfo.title = '批注标题';
      aInfo.state = pdfService.TextAnnotationState.MARKED;
      aInfo.x = 300;
      aInfo.y = 300;
      aInfo.color = 0xff0000;
      aInfo.flag = pdfService.AnnotationFlag.PRINTED;

      // 添加批注：page.addAnnotation(info)
      let annotation: pdfService.PdfAnnotation = page.addAnnotation(aInfo);
      hilog.info(0x0000, 'CompletePdfExample', '添加批注成功，批注ID：%{public}s', annotation.uniqueId);
    } catch (error) {
      hilog.error(0x0000, 'CompletePdfExample', '添加批注失败：%{public}s', error.message);
    }
  }

  async deleteAllObjects(): Promise<void> {
    try {
      let filePath = this.context.filesDir + '/output_complete.pdf';
      let loadResult = this.pdfDocument.loadDocument(filePath);

      if (loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.error(0x0000, 'CompletePdfExample', '加载文档失败');
        return;
      }

      let page: pdfService.PdfPage = this.pdfDocument.getPage(0);

      // 删除图形对象：page.getGraphicsObjects()获取后page.deleteGraphicsObject(obj)
      let graphicsObjects = page.getGraphicsObjects();
      hilog.info(0x0000, 'CompletePdfExample', '图形对象数量：%{public}d', graphicsObjects.length);

      for (let obj of graphicsObjects) {
        try {
          page.deleteGraphicsObject(obj);
          hilog.info(0x0000, 'CompletePdfExample', '删除图形对象：类型=%{public}d', obj.type);
        } catch (error) {
          hilog.warn(0x0000, 'CompletePdfExample', '删除图形对象失败');
        }
      }

      // 删除批注：page.getAnnotations()获取后page.removeAnnotation(annot)
      let annotations = page.getAnnotations();
      hilog.info(0x0000, 'CompletePdfExample', '批注数量：%{public}d', annotations.length);

      for (let anno of annotations) {
        try {
          page.removeAnnotation(anno);
          hilog.info(0x0000, 'CompletePdfExample', '删除批注：ID=%{public}s', anno.uniqueId);
        } catch (error) {
          hilog.warn(0x0000, 'CompletePdfExample', '删除批注失败');
        }
      }

      let outPdfPath = this.context.filesDir + '/output_deleted_all.pdf';
      let result = this.pdfDocument.saveDocument(outPdfPath);

      if (result) {
        hilog.info(0x0000, 'CompletePdfExample', '删除所有对象后保存成功');
      } else {
        hilog.error(0x0000, 'CompletePdfExample', '保存文档失败');
      }

      this.pdfDocument.releaseDocument();
    } catch (error) {
      hilog.error(0x0000, 'CompletePdfExample', '删除所有对象失败：%{public}s', error.message);
    }
  }

  build() {
    Column() {
      Text('PDF编辑完整示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });

      Button('执行完整操作')
        .onClick(() => this.completeOperation())
        .width('80%')
        .margin({ bottom: 10 });

      Button('删除所有对象')
        .onClick(() => this.deleteAllObjects())
        .width('80%')
        .margin({ bottom: 10 });
    }
    .padding(20)
    .width('100%')
    .height('100%');
  }
}