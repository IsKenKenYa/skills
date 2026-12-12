// 导入相关模块
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct CombinedDecodeExample {
  @State pixelMap: image.PixelMap | undefined = undefined;
  @State message: string = '准备解码';
  private context: common.Context = getContext(this) as common.Context;

  build() {
    Column() {
      Text(this.message)
        .fontSize(16)
        .margin(10);

      if (this.pixelMap) {
        Image(this.pixelMap)
          .width(300)
          .height(300)
          .objectFit(ImageFit.Contain)
          .margin(10);
      }

      Button('组合解码')
        .width('80%')
        .margin(10)
        .onClick(() => {
          this.combinedDecode();
        });

      Button('清理')
        .width('80%')
        .margin(10)
        .onClick(() => {
          this.cleanup();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  async combinedDecode() {
    this.message = '开始组合解码...';

    const filePath = this.context.filesDir + '/panorama.jpg';

    try {
      const imageSource = image.createImageSource(filePath);

      // 前置校验：用getImageInfo()获取原图尺寸，验证区域参数在原图范围内
      const imageInfo = await imageSource.getImageInfo();
      console.info(`原图尺寸: ${imageInfo.size.width} x ${imageInfo.size.height}`);

      const desiredRegionX = 1000;
      const desiredRegionY = 500;
      const desiredRegionWidth = 2000;
      const desiredRegionHeight = 2000;

      // 区域参数需满足 x+width<=原图宽度, y+height<=原图高度，区域大小必须为正整数
      if (desiredRegionX + desiredRegionWidth > imageInfo.size.width ||
          desiredRegionY + desiredRegionHeight > imageInfo.size.height) {
        this.message = '区域参数超出原图范围';
        console.error('区域参数超出原图范围');
        imageSource.release();
        return;
      }

      // 组合使用：区域解码+下采样，指定裁剪缩放顺序；同时设置desiredRegion和desiredSize时建议设置cropAndScaleStrategy为CROP_FIRST（先裁剪再缩放）以保证解码效果一致
      const decodingOptions: image.DecodingOptions = {
        desiredRegion: {
          size: { width: desiredRegionWidth, height: desiredRegionHeight },
          x: desiredRegionX,
          y: desiredRegionY
        },
        desiredSize: { width: 512, height: 512 },
        cropAndScaleStrategy: image.CropAndScaleStrategy.CROP_FIRST,
        editable: false
      };

      this.pixelMap = await imageSource.createPixelMap(decodingOptions);
      
      if (this.pixelMap) {
        this.message = '组合解码成功';
        console.info(`组合解码成功，区域: (${desiredRegionX}, ${desiredRegionY}) ${desiredRegionWidth}x${desiredRegionHeight}，输出尺寸: 512x512`);
      }

      imageSource.release();
    } catch (error) {
      const err = error as BusinessError;
      this.message = `解码失败: ${err.message}`;
      console.error(`组合解码失败: ${err.code}, ${err.message}`);
    }
  }

  cleanup() {
    if (this.pixelMap) {
      this.pixelMap.release();
      this.pixelMap = undefined;
    }
    this.message = '准备解码';
  }

  aboutToDisappear() {
    this.cleanup();
  }
}
