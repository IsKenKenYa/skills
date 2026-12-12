// 导入相关模块
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { resourceManager } from '@kit.LocalizationKit';

class PictureDecodingManager {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async decodeFromFilePath(fileName: string): Promise<void> {
    const filePath = this.context.cacheDir + '/' + fileName;
    const imageSource = image.createImageSource(filePath);
    await this.processPicture(imageSource);
    imageSource.release();
  }

  async decodeFromFileDescriptor(fileName: string): Promise<void> {
    try {
      const filePath = this.context.cacheDir + '/' + fileName;
      const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
      const fd = file?.fd;
      
      if (fd !== undefined) {
        const imageSource = image.createImageSource(fd);
        await this.processPicture(imageSource);
        imageSource.release();
        fileIo.closeSync(file);
      }
    } catch (err) {
      console.error(`文件描述符获取失败: ${err}`);
    }
  }

  async decodeFromArrayBuffer(fileName: string): Promise<void> {
    try {
      const resourceMgr = this.context.resourceManager;
      const fileData = await resourceMgr.getRawFileContent(fileName);
      const buffer = fileData.buffer.slice(0);
      
      const imageSource = image.createImageSource(buffer);
      await this.processPicture(imageSource);
      imageSource.release();
    } catch (error) {
      console.error(`ArrayBuffer获取失败: ${error}`);
    }
  }

  async decodeFromRawFd(fileName: string): Promise<void> {
    try {
      const resourceMgr = this.context.resourceManager;
      const rawFileDescriptor = await resourceMgr.getRawFd(fileName);
      
      const imageSource = image.createImageSource(rawFileDescriptor);
      await this.processPicture(imageSource);
      imageSource.release();
    } catch (error) {
      console.error(`RawFileDescriptor获取失败: ${error}`);
    }
  }

  private async processPicture(imageSource: image.ImageSource): Promise<void> {
    // 解码时可指定需要解码的辅助图类型；GAINMAP为HDR增益图，DEPTH_MAP为深度图
    const auxiliaryTypes: image.AuxiliaryPictureType[] = [
      image.AuxiliaryPictureType.GAINMAP,
      image.AuxiliaryPictureType.DEPTH_MAP
    ];

    const options: image.DecodingOptionsForPicture = {
      desiredAuxiliaryPictures: auxiliaryTypes
    };

    try {
      const picture = await this.createPictureWithErrorHandling(imageSource, auxiliaryTypes);

      if (picture !== undefined) {
        await this.handlePictureData(picture);
        picture.release();
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`图片处理失败: code ${err.code}, message ${err.message}`);
    }
  }

  private async createPictureWithErrorHandling(
    imageSource: image.ImageSource,
    auxiliaryTypes: image.AuxiliaryPictureType[]
  ): Promise<image.Picture | undefined> {
    try {
      const options: image.DecodingOptionsForPicture = {
        desiredAuxiliaryPictures: auxiliaryTypes
      };

      const picture = await imageSource.createPicture(options);
      return picture;
    } catch (error) {
      const err: BusinessError = error as BusinessError;

      switch (err.code) {
        case 401: // 参数错误：必填参数未指定、类型错误或验证失败
          console.error('参数错误: 检查必填参数、参数类型、参数验证');
          break;
        case 7700301: // 解码失败：解码过程异常或内存不足
          console.error('解码失败: 检查图片数据完整性、确认图片格式');
          break;
        case 7700102: // 不支持的MIME类型（Picture仅支持JPEG/HEIF）
          console.error('不支持的MIME类型: 查询设备是否支持HEIF格式');
          break;
        case 62980096: // 操作失败：图片上传异常、解码异常或内存不足
          console.error('操作失败: 图片上传异常、解码异常或内存不足');
          break;
        default:
          console.error(`未知错误: code ${err.code}, message ${err.message}`);
      }

      return undefined;
    }
  }

  private async handlePictureData(picture: image.Picture): Promise<void> {
    // Picture是包含主图、辅助图和元数据的多图对象，主图包含主要图像信息
    const mainPixelMap = picture.getMainPixelmap();
    console.info(`主图尺寸: ${mainPixelMap.getImageInfoSync().size.width}x${mainPixelMap.getImageInfoSync().size.height}`);

    // 并非所有图片都包含辅助图，getAuxiliaryPicture返回null需做空值判断
    const gainMap = picture.getAuxiliaryPicture(image.AuxiliaryPictureType.GAINMAP);
    if (gainMap !== null) {
      const gainInfo = gainMap.getAuxiliaryPictureInfo();
      console.info(`增益图尺寸: ${gainInfo.size.width}x${gainInfo.size.height}, 
        像素格式: ${gainInfo.pixelFormat}, 色彩空间: ${gainInfo.colorSpace}`);
      gainMap.release();
    } else {
      console.warn('图片不包含增益图');
    }

    try {
      // 合成HDR图
      const hdrPixelMap = await picture.getHdrComposedPixelmap();
      console.info(`HDR合成图尺寸: ${hdrPixelMap.getImageInfoSync().size.width}x${hdrPixelMap.getImageInfoSync().size.height}`);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      if (err.code === 7600201) {
        // 7600201：图片不包含gainmap或主图内存类型不是DMA
        console.warn('无法合成HDR: 图片不包含gainmap或主图内存类型不是DMA');
      }
    }
  }

  checkFormatSupport(): void {
    const filePath = this.context.cacheDir + '/test.jpg';
    const imageSource = image.createImageSource(filePath);
    const supportedFormats = imageSource.supportedFormats;

    console.info(`支持的格式: ${supportedFormats.join(', ')}`);

    if (supportedFormats.includes('heic')) {
      console.info('设备支持HEIF格式');
    } else {
      console.warn('设备不支持HEIF格式,建议使用JPEG');
    }

    imageSource.release();
  }
}

@Entry
@Component
struct PictureDecodingCompletePage {
  @State message: string = '完整解码流程示例';
  private manager: PictureDecodingManager | undefined = undefined;
  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;

  aboutToAppear() {
    this.manager = new PictureDecodingManager(this.context);
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })

      Button('从文件路径解码')
        .width('80%')
        .margin({ top: 10 })
        .onClick(() => {
          this.manager?.decodeFromFilePath('example.jpg');
        })

      Button('从文件描述符解码')
        .width('80%')
        .margin({ top: 10 })
        .onClick(() => {
          this.manager?.decodeFromFileDescriptor('example.jpg');
        })

      Button('从ArrayBuffer解码')
        .width('80%')
        .margin({ top: 10 })
        .onClick(() => {
          this.manager?.decodeFromArrayBuffer('example.jpg');
        })

      Button('从RawFileDescriptor解码')
        .width('80%')
        .margin({ top: 10 })
        .onClick(() => {
          this.manager?.decodeFromRawFd('example.jpg');
        })

      Button('检查格式支持')
        .width('80%')
        .margin({ top: 10 })
        .onClick(() => {
          this.manager?.checkFormatSupport();
        })
    }
    .width('100%')
    .height('100%')
  }
}