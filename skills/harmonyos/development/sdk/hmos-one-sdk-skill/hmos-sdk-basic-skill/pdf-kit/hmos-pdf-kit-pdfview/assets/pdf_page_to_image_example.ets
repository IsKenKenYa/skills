import { pdfService, pdfViewManager } from '@kit.PDFKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PdfPageToImage';
const DOMAIN = 0xFF00;

@Entry
@Component
struct PdfPageToImage {
  private controller: pdfViewManager.PdfController = new pdfViewManager.PdfController();
  private context: Context = this.getUIContext().getHostContext() as Context;
  private loadResult: pdfService.ParseResult = pdfService.ParseResult.PARSE_ERROR_FORMAT;
  @State message: string = '点击按钮转换PDF页面为图片';

  async aboutToAppear(): Promise<void> {
    hilog.info(DOMAIN, TAG, '组件初始化');
  }

  async loadPdfDocument(filePath: string): Promise<pdfService.ParseResult> {
    try {
      hilog.info(DOMAIN, TAG, `开始加载PDF文档：${filePath}`);

      const loadResult = await this.controller.loadDocument(filePath);

      if (loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.info(DOMAIN, TAG, 'PDF文档加载成功');
        const pageCount = this.controller.getPageCount();
        hilog.info(DOMAIN, TAG, `PDF总页数：${pageCount}`);
        this.message = `PDF加载成功，共${pageCount}页`;
      } else {
        hilog.error(DOMAIN, TAG, `PDF文档加载失败，错误码：${loadResult}`);
        this.message = 'PDF文档加载失败';
      }

      return loadResult;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `加载PDF异常，Code: ${err.code}, message: ${err.message}`);
      this.message = `加载异常：${err.message}`;
      throw error;
    }
  }

  async getPageThumbnail(pageIndex: number, isSync: boolean): Promise<image.PixelMap | null> {
    try {
      if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        hilog.error(DOMAIN, TAG, 'PDF文档未加载');
        this.message = '请先加载PDF文档';
        return null;
      }

      const pageCount = this.controller.getPageCount();
      if (pageIndex < 0 || pageIndex >= pageCount) {
        hilog.error(DOMAIN, TAG, `页面索引越界，有效范围：0-${pageCount - 1}`);
        this.message = `页面索引错误，有效范围：0-${pageCount - 1}`;
        return null;
      }

      hilog.info(DOMAIN, TAG, `获取第${pageIndex}页缩略图，模式：${isSync ? '同步' : '异步'}`);

      // getPagePixelMap获取PDF页面缩略图（isSync: true同步, false异步）
      // 注意：不支持批量转换整个PDF文档的所有页面，需逐页调用
      const pixelMap: image.PixelMap = await this.controller.getPagePixelMap(pageIndex, isSync);

      if (!pixelMap) {
        hilog.error(DOMAIN, TAG, '获取页面缩略图失败');
        this.message = '获取缩略图失败';
        return null;
      }

      hilog.info(DOMAIN, TAG, '成功获取页面缩略图');
      return pixelMap;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `获取缩略图异常，Code: ${err.code}, message: ${err.message}`);
      this.message = `获取缩略图异常：${err.message}`;
      return null;
    }
  }

  async pixelMapToImageFile(pixelMap: image.PixelMap, outputPath: string, quality: number): Promise<boolean> {
    try {
      hilog.info(DOMAIN, TAG, `开始转换PixelMap为图片，质量：${quality}`);

      // 将PixelMap打包为图片，质量范围0-100，建议98
      const packOpts: image.PackingOption = {
        format: 'image/jpeg',
        quality: quality
      };

      // image.createImagePacker创建图片打包器
      const imagePackerApi = image.createImagePacker();
      hilog.info(DOMAIN, TAG, '创建ImagePacker成功');

      const buffer: ArrayBuffer = await imagePackerApi.packToData(pixelMap, packOpts);
      hilog.info(DOMAIN, TAG, `PixelMap打包成功，大小：${buffer.byteLength}字节`);

      const file = fileIo.openSync(outputPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      hilog.info(DOMAIN, TAG, `文件打开成功：${outputPath}`);

      await fileIo.write(file.fd, buffer);
      hilog.info(DOMAIN, TAG, '数据写入成功');

      await fileIo.close(file.fd);
      hilog.info(DOMAIN, TAG, '文件关闭成功');

      this.message = `图片保存成功：${outputPath}`;
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `图片保存失败，Code: ${err.code}, message: ${err.message}`);
      this.message = `保存失败：${err.message}`;
      return false;
    }
  }

  async convertPdfPageToImage(filePath: string, pageIndex: number, isSync: boolean, quality: number): Promise<void> {
    try {
      hilog.info(DOMAIN, TAG, '========== 开始PDF页面转换 ==========');

      this.loadResult = await this.loadPdfDocument(filePath);

      if (this.loadResult !== pdfService.ParseResult.PARSE_SUCCESS) {
        return;
      }

      const pixelMap = await this.getPageThumbnail(pageIndex, isSync);

      if (!pixelMap) {
        return;
      }

      const timestamp = Date.now();
      const outputPath = `${this.context.filesDir}/pdf_page_${pageIndex}_${timestamp}.jpg`;

      const success = await this.pixelMapToImageFile(pixelMap, outputPath, quality);

      if (success) {
        hilog.info(DOMAIN, TAG, '========== 转换成功 ==========');
      } else {
        hilog.error(DOMAIN, TAG, '========== 转换失败 ==========');
      }

      // 转换完成后释放文档资源
      this.controller.releaseDocument();
      hilog.info(DOMAIN, TAG, 'PDF文档资源已释放');

    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `转换失败，Code: ${err.code}, message: ${err.message}`);
      this.message = `转换失败：${err.message}`;
    }
  }

  build() {
    Column({ space: 20 }) {
      Text('PDF缩略图转换为图片示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 30 })

      Text(this.message)
        .fontSize(16)
        .margin({ top: 20, bottom: 20 })
        .width('90%')
        .textAlign(TextAlign.Center)

      Button('转换第一页（同步模式）')
        .width('80%')
        .onClick(async () => {
          const filePath = `${this.context.resourceDir}/input.pdf`;
          await this.convertPdfPageToImage(filePath, 0, true, 98);
        })

      Button('转换第一页（异步模式）')
        .width('80%')
        .onClick(async () => {
          const filePath = `${this.context.resourceDir}/input.pdf`;
          await this.convertPdfPageToImage(filePath, 0, false, 98);
        })

      Button('转换第二页（质量90）')
        .width('80%')
        .onClick(async () => {
          const filePath = `${this.context.resourceDir}/input.pdf`;
          await this.convertPdfPageToImage(filePath, 1, false, 90);
        })

      Button('转换最后一页')
        .width('80%')
        .onClick(async () => {
          const filePath = `${this.context.resourceDir}/input.pdf`;
          this.loadResult = await this.loadPdfDocument(filePath);
          if (this.loadResult === pdfService.ParseResult.PARSE_SUCCESS) {
            const pageCount = this.controller.getPageCount();
            const lastPageIndex = pageCount - 1;
            await this.convertPdfPageToImage(filePath, lastPageIndex, false, 98);
          }
        })

      Text('使用说明：')
        .fontSize(14)
        .margin({ top: 30 })
        .width('90%')

      Text('1. 确保在 src/main/resources/resfile 目录下存在 input.pdf 文件')
        .fontSize(12)
        .width('90%')
        .fontColor('#666666')

      Text('2. 点击按钮进行转换，生成的图片保存在应用沙箱目录')
        .fontSize(12)
        .width('90%')
        .fontColor('#666666')

      Text('3. 可以在日志中查看详细的转换过程和结果')
        .fontSize(12)
        .width('90%')
        .fontColor('#666666')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
