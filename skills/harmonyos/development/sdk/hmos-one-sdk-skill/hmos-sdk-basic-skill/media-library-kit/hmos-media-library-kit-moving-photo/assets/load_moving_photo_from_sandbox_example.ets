import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry({ routeName: 'LoadMovingPhotoFromSandboxExample' })
@Component
export struct LoadMovingPhotoFromSandboxExample {
  @State statusMessage: string = '';
  @State movingPhoto: photoAccessHelper.MovingPhoto | null = null;
  @State imageUri: string = '';
  @State videoUri: string = '';

  async loadMovingPhotoFromSandbox(context: Context): Promise<string> {
    try {
      let imageFileUri = 'file://' + context.filesDir + '/local_moving_photo.jpg';
      let videoFileUri = 'file://' + context.filesDir + '/local_moving_photo.mp4';

      this.imageUri = imageFileUri;
      this.videoUri = videoFileUri;

      // 调用loadMovingPhoto加载应用沙箱中的动态照片
      let movingPhoto = await photoAccessHelper.MediaAssetManager.loadMovingPhoto(
        context,
        imageFileUri,
        videoFileUri
      );

      this.movingPhoto = movingPhoto;
      console.info('加载动态照片成功，URI: ' + movingPhoto.getUri());

      return '加载动态照片成功\nURI: ' + movingPhoto.getUri() + '\n\n' +
        '图片路径: ' + imageFileUri + '\n' +
        '视频路径: ' + videoFileUri;
    } catch (err) {
      let error: BusinessError = err as BusinessError;
      console.error(`加载动态照片失败: ${error.code}, ${error.message}`);

      this.movingPhoto = null;

      switch (error.code) {
        case 401:
          return '参数错误: 请检查参数类型和必填参数\n' +
            '要求：imageFileUri和videoFileUri必须为有效路径';
        case 14000011:
          return '系统内部错误: 请稍后重试或检查文件是否存在';
        default:
          return `加载动态照片失败: ${error.code}, ${error.message}\n` +
            '可能原因：\n1. 文件不存在\n2. 文件格式不正确\n3. 视频时长超过10秒';
      }
    }
  }

  build() {
    NavDestination() {
      Column({ space: 20 }) {
        Text('从应用沙箱加载动态照片')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Text('说明：从应用沙箱的本地文件加载动态照片，适用于应用本地已有的动态照片资源')
          .fontSize(14)
          .margin({ bottom: 20 })

        Button('加载本地动态照片')
          .width('80%')
          .height(50)
          .fontSize(16)
          .onClick(async () => {
            let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
            this.statusMessage = await this.loadMovingPhotoFromSandbox(context);
          })

        if (this.statusMessage) {
          Text(this.statusMessage)
            .fontSize(16)
            .margin({ top: 20 })
            .padding(10)
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .maxLines(15)
            .textOverflow({ overflow: TextOverflow.CLIP })
        }

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('功能说明：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 指定应用沙箱中的图片和视频文件路径')
          .fontSize(14)

        Text('2. 使用MediaAssetManager.loadMovingPhoto加载')
          .fontSize(14)

        Text('3. 返回MovingPhoto对象可用于播放或读取')
          .fontSize(14)

        Text('4. 不涉及媒体库权限，仅需文件访问权限')
          .fontSize(14)

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('前置条件：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 应用沙箱中存在有效的图片文件（local_moving_photo.jpg）')
          .fontSize(14)

        Text('2. 应用沙箱中存在有效的视频文件（local_moving_photo.mp4）')
          .fontSize(14)

        Text('3. 视频时长不超过10秒')
          .fontSize(14)

        Text('4. 文件格式正确（图片JPEG，视频MP4）')
          .fontSize(14)

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('使用场景：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 应用本地生成或下载的动态照片')
          .fontSize(14)

        Text('2. 应用需要播放本地的动态照片')
          .fontSize(14)

        Text('3. 应用需要读取本地的动态照片内容')
          .fontSize(14)

        Text('4. 无需保存到媒体库的临时动态照片')
          .fontSize(14)
      }
      .width('100%')
      .height('100%')
      .padding(20)
    }
    .title('加载沙箱动态照片示例')
    .mode(NavDestinationMode.STANDARD)
  }
}