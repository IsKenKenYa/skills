import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct ImageTransformationDemo {
  @State pixelMap: image.PixelMap | undefined = undefined;
  @State transformedPixelMap: image.PixelMap | undefined = undefined;
  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;

  async aboutToAppear() {
    await this.loadImage();
  }

  async loadImage() {
    try {
      const resourceMgr = this.context.resourceManager;
      const rawFileDescriptor = await resourceMgr.getRawFd('example.jpg');
      const imageSource = image.createImageSource(rawFileDescriptor);
      this.pixelMap = await imageSource.createPixelMap();
      imageSource.release();
      console.info('图片加载成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`图片加载失败: code=${err.code}, message=${err.message}`);
    }
  }

  async cropImage() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const imageInfo = this.pixelMap.getImageInfoSync();
    // 裁剪：裁剪region不得超出原图范围
    const region: image.Region = {
      x: 0,
      y: 0,
      size: {
        height: Math.min(400, imageInfo.size.height),
        width: Math.min(400, imageInfo.size.width)
      }
    };

    try {
      await this.pixelMap.crop(region);
      console.info('裁剪成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`裁剪失败: code=${err.code}, message=${err.message}`);
    }
  }

  async scaleImage() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const scaleX = 0.5;
    const scaleY = 0.5;

    try {
      // 缩放：宽高为原来的0.5，可指定抗锯齿级别；缩放倍数建议非负数，负数会产生翻转
      await this.pixelMap.scale(scaleX, scaleY, image.AntiAliasingLevel.HIGH);
      console.info('缩放成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`缩放失败: code=${err.code}, message=${err.message}`);
    }
  }

  async translateImage() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const translateX = 100;
    const translateY = 100;

    try {
      // 偏移：向右偏移100、向下偏移100；偏移后尺寸变为 width+X / height+Y
      await this.pixelMap.translate(translateX, translateY);
      console.info('偏移成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`偏移失败: code=${err.code}, message=${err.message}`);
    }
  }

  async rotateImage() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const angle = 90;

    try {
      // 旋转：顺时针旋转90°；旋转非90整数倍会改变图片尺寸
      await this.pixelMap.rotate(angle);
      console.info('旋转成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`旋转失败: code=${err.code}, message=${err.message}`);
    }
  }

  async flipImage() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const horizontal = false;
    const vertical = true;

    try {
      // 翻转：垂直翻转（flip(false, true)）
      await this.pixelMap.flip(horizontal, vertical);
      console.info('翻转成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`翻转失败: code=${err.code}, message=${err.message}`);
    }
  }

  async setOpacity() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    const imageInfo = this.pixelMap.getImageInfoSync();
    if (!imageInfo.isEditable) {
      console.error('图片不可编辑,YUV格式不支持透明度');
      return;
    }

    const rate = 0.5;

    try {
      // 透明度0.5；YUV格式不支持透明度，rate取值范围为(0,1]
      await this.pixelMap.opacity(rate);
      console.info('透明度设置成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`透明度设置失败: code=${err.code}, message=${err.message}`);
    }
  }

  async createScaledCopy() {
    if (!this.pixelMap) {
      console.error('PixelMap未初始化');
      return;
    }

    try {
      // 创建变换副本（不修改原图）
      this.transformedPixelMap = await this.pixelMap.createScaledPixelMap(
        2.0,
        2.0,
        image.AntiAliasingLevel.HIGH
      );
      console.info('创建缩放副本成功');
    } catch (error) {
      const err = error as BusinessError;
      console.error(`创建缩放副本失败: code=${err.code}, message=${err.message}`);
    }
  }

  releasePixelMap() {
    if (this.pixelMap) {
      this.pixelMap.release();
      this.pixelMap = undefined;
      console.info('PixelMap已释放');
    }

    if (this.transformedPixelMap) {
      this.transformedPixelMap.release();
      this.transformedPixelMap = undefined;
      console.info('TransformedPixelMap已释放');
    }
  }

  build() {
    Column() {
      Text('PixelMap图像变换演示')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      if (this.pixelMap) {
        Image(this.pixelMap)
          .width(300)
          .height(300)
          .objectFit(ImageFit.Contain)
          .margin({ bottom: 20 });
      }

      if (this.transformedPixelMap) {
        Text('变换后的图片')
          .fontSize(16)
          .margin({ top: 10 });
        Image(this.transformedPixelMap)
          .width(300)
          .height(300)
          .objectFit(ImageFit.Contain)
          .margin({ bottom: 20 });
      }

      Row() {
        Button('裁剪')
          .onClick(() => this.cropImage())
          .width(80);

        Button('缩放')
          .onClick(() => this.scaleImage())
          .width(80);

        Button('偏移')
          .onClick(() => this.translateImage())
          .width(80);

        Button('旋转')
          .onClick(() => this.rotateImage())
          .width(80);
      }
      .margin({ top: 10 });

      Row() {
        Button('翻转')
          .onClick(() => this.flipImage())
          .width(80);

        Button('透明度')
          .onClick(() => this.setOpacity())
          .width(80);

        Button('创建副本')
          .onClick(() => this.createScaledCopy())
          .width(80);

        Button('释放')
          .onClick(() => this.releasePixelMap())
          .width(80);
      }
      .margin({ top: 10 });

      Button('重新加载')
        .onClick(() => this.loadImage())
        .width(200)
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}
