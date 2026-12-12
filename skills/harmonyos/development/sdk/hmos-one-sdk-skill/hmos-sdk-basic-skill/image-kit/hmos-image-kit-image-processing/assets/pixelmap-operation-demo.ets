import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct PixelMapOperationDemo {
  @State pixelMap: image.PixelMap | null = null;
  @State message: string = '';

  async aboutToAppear() {
    await this.loadImage();
  }

  async loadImage() {
    try {
      const context = getContext(this);
      const resourceMgr = context.resourceManager;
      const fileData = await resourceMgr.getRawFileContent('test.jpg');
      const buffer = fileData.buffer;
      
      const imageSource = image.createImageSource(buffer);
      const decodingOptions: image.DecodingOptions = {
        editable: true,
        desiredPixelFormat: image.PixelMapFormat.RGBA_8888
      };
      
      this.pixelMap = await imageSource.createPixelMap(decodingOptions);
      this.message = 'Image loaded successfully';
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Failed to load image: ${err.message}`;
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(20)
        .margin(10);
      
      if (this.pixelMap) {
        Image(this.pixelMap)
          .width(300)
          .height(200)
          .margin(10);
      }
      
      Button('获取位图信息')
        .onClick(() => this.getPixelMapInfo());
      
      Button('读取整张图片')
        .onClick(() => this.readWholeImage());
      
      Button('深拷贝位图')
        .onClick(() => this.clonePixelMap());
      
      Button('纵向拼接位图')
        .onClick(() => this.concatPixelMap());
    }
    .width('100%')
    .height('100%');
  }

  async getPixelMapInfo() {
    if (!this.pixelMap) {
      this.message = 'PixelMap is null';
      return;
    }

    try {
      // 获取图像像素的总字节数
      const pixelBytesNumber = this.pixelMap.getPixelBytesNumber();
      // 获取图像像素每行字节数
      const rowBytes = this.pixelMap.getBytesNumberPerRow();
      // 获取当前图像像素密度（每英寸图片拥有的像素数量，密度越大图片越精细）
      const density = this.pixelMap.getDensity();
      const imageInfo = this.pixelMap.getImageInfoSync();
      
      this.message = `Size: ${imageInfo.size.width}x${imageInfo.size.height}\n` +
        `Format: ${imageInfo.pixelFormat}\n` +
        `Pixel bytes: ${pixelBytesNumber}\n` +
        `Row bytes: ${rowBytes}\n` +
        `Density: ${density}`;
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Failed to get info: ${err.message}`;
    }
  }

  async readWholeImage() {
    if (!this.pixelMap) {
      this.message = 'PixelMap is null';
      return;
    }

    try {
      const bufferSize = this.pixelMap.getPixelBytesNumber();
      const buffer = new ArrayBuffer(bufferSize);

      // 按照PixelMap的像素格式，读取图像像素数据并写入缓冲区；建议readPixelsToBuffer与writeBufferToPixels成对使用，避免像素格式不一致造成异常
      await this.pixelMap.readPixelsToBuffer(buffer);
      this.message = 'Read pixel data successfully';

      const view = new Uint8Array(buffer);
      for (let i = 0; i < view.length; i += 4) {
        view[i] = 255 - view[i];
        view[i + 1] = 255 - view[i + 1];
        view[i + 2] = 255 - view[i + 2];
      }

      // 按照PixelMap的像素格式，读取缓冲区中的图像像素数据并写入PixelMap
      await this.pixelMap.writeBufferToPixels(buffer);
      this.message = 'Applied invert color effect';
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Failed to process: ${err.message}`;
    }
  }

  async clonePixelMap() {
    if (!this.pixelMap) {
      this.message = 'PixelMap is null';
      return;
    }

    try {
      // 深拷贝位图并改变像素格式：仅复制PixelMap基本内容，不支持复制色域和HDR元数据；不支持转换为RGBA_1010102/YCBCR_P010/YCRCB_P010/ASTC_4x4
      const imageInfo = this.pixelMap.getImageInfoSync();
      const buffer = new ArrayBuffer(this.pixelMap.getPixelBytesNumber());
      await this.pixelMap.readPixelsToBuffer(buffer);

      const options: image.InitializationOptions = {
        // srcPixelFormat必须匹配原PixelMap的像素格式，否则新PixelMap的图像会出现异常
        srcPixelFormat: imageInfo.pixelFormat,
        pixelFormat: image.PixelMapFormat.BGRA_8888,
        alphaType: imageInfo.alphaType,
        size: imageInfo.size
      };
      
      const clonedPixelMap = await image.createPixelMap(buffer, options);
      this.pixelMap = clonedPixelMap;
      this.message = 'PixelMap cloned successfully with BGRA_8888 format';
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Failed to clone: ${err.message}`;
    }
  }

  async concatPixelMap() {
    if (!this.pixelMap) {
      this.message = 'PixelMap is null';
      return;
    }

    try {
      // 纵向拼接：将两张宽度相同且像素格式相同的位图拼接成一张长图；仅支持RGBA_8888/BGRA_8888/RGBA_F16格式
      const imageInfo1 = this.pixelMap.getImageInfoSync();
      
      const context = getContext(this);
      const resourceMgr = context.resourceManager;
      const fileData = await resourceMgr.getRawFileContent('test2.jpg');
      const buffer = fileData.buffer;
      
      const imageSource = image.createImageSource(buffer);
      const decodingOptions: image.DecodingOptions = {
        editable: true,
        desiredPixelFormat: imageInfo1.pixelFormat,
        desiredSize: { width: imageInfo1.size.width, height: 100 }
      };
      
      const pixelMap2 = await imageSource.createPixelMap(decodingOptions);
      const imageInfo2 = pixelMap2.getImageInfoSync();
      
      if (imageInfo1.size.width !== imageInfo2.size.width) {
        this.message = 'Widths must match';
        return;
      }
      
      if (imageInfo1.pixelFormat !== imageInfo2.pixelFormat) {
        this.message = 'Pixel formats must match';
        return;
      }
      
      const area1: image.PositionArea = {
        pixels: new ArrayBuffer(this.pixelMap.getPixelBytesNumber()),
        offset: 0,
        stride: this.pixelMap.getBytesNumberPerRow(),
        region: {
          size: imageInfo1.size,
          x: 0,
          y: 0
        }
      };
      // 固定按照BGRA_8888格式，读取PixelMap指定区域内的像素数据并写入PositionArea.pixels缓冲区
      await this.pixelMap.readPixels(area1);

      const area2: image.PositionArea = {
        pixels: new ArrayBuffer(pixelMap2.getPixelBytesNumber()),
        offset: 0,
        stride: pixelMap2.getBytesNumberPerRow(),
        region: {
          size: imageInfo2.size,
          x: 0,
          y: 0
        }
      };
      await pixelMap2.readPixels(area2);

      // 创建新的空白PixelMap，宽度与原图相等，高度为两张图高度之和
      const newOptions: image.InitializationOptions = {
        srcPixelFormat: imageInfo1.pixelFormat,
        pixelFormat: imageInfo1.pixelFormat,
        size: {
          width: imageInfo1.size.width,
          height: imageInfo1.size.height + imageInfo2.size.height
        }
      };
      
      const newPixelMap = image.createPixelMapSync(newOptions);
      await newPixelMap.writePixels(area1);

      // pixelMap2像素的写入位置应从pixelMap1末行像素的下一行开始
      area2.region.y = imageInfo1.size.height;
      await newPixelMap.writePixels(area2);
      
      this.pixelMap = newPixelMap;
      this.message = 'PixelMaps concatenated successfully';
      
      pixelMap2.release();
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Failed to concat: ${err.message}`;
    }
  }
}