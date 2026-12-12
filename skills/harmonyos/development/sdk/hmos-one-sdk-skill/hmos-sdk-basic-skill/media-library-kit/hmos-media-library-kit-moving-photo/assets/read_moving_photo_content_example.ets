import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry({ routeName: 'ReadMovingPhotoContentExample' })
@Component
export struct ReadMovingPhotoContentExample {
  @State movingPhotoObj: photoAccessHelper.MovingPhoto | null = null;
  @State statusMessage: string = '';
  @State imageDataSize: number = 0;
  @State videoDataSize: number = 0;
  @State exportedImageUri: string = '';
  @State exportedVideoUri: string = '';

  async readMovingPhotoContent(movingPhoto: photoAccessHelper.MovingPhoto, context: Context): Promise<string> {
    try {
      let imageFileUri = context.filesDir + '/request_moving_photo.jpg';
      let videoFileUri = context.filesDir + '/request_moving_photo.mp4';

      // 导出到沙箱路径
      await movingPhoto.requestContent(imageFileUri, videoFileUri);

      this.exportedImageUri = imageFileUri;
      this.exportedVideoUri = videoFileUri;

      // 获取 ArrayBuffer 数据
      let imageData = await movingPhoto.requestContent(photoAccessHelper.ResourceType.IMAGE_RESOURCE);
      let videoData = await movingPhoto.requestContent(photoAccessHelper.ResourceType.VIDEO_RESOURCE);

      this.imageDataSize = imageData.byteLength;
      this.videoDataSize = videoData.byteLength;

      let result = '导出动态照片成功\n\n' +
        '导出路径:\n' +
        '图片: ' + imageFileUri + '\n' +
        '视频: ' + videoFileUri + '\n\n' +
        'ArrayBuffer数据大小:\n' +
        '图片数据: ' + imageData.byteLength + ' bytes\n' +
        '视频数据: ' + videoData.byteLength + ' bytes';

      console.info(result);
      return result;
    } catch (err) {
      let error: BusinessError = err as BusinessError;
      console.error(`读取动态照片资源失败: ${error.code}, ${error.message}`);

      switch (error.code) {
        case 401:
          return '参数错误: 请检查参数类型和必填参数';
        case 14000011:
          return '系统内部错误: 请稍后重试';
        default:
          return `读取动态照片资源失败: ${error.code}, ${error.message}`;
      }
    }
  }

  build() {
    NavDestination() {
      Column({ space: 20 }) {
        Text('读取动态照片资源')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Text('说明：读取动态照片的图片和视频资源，可导出到沙箱或获取ArrayBuffer数据')
          .fontSize(14)
          .margin({ bottom: 20 })

        if (this.movingPhotoObj === null) {
          Text('请先通过其他方式获取MovingPhoto对象')
            .fontSize(16)
            .fontColor('#FF0000')
            .margin({ top: 20 })

          Text('可通过以下方式获取：')
            .fontSize(14)
            .margin({ top: 10 })

          Text('1. 使用Picker从媒体库选择动态照片')
            .fontSize(14)

          Text('2. 使用loadMovingPhoto从沙箱加载')
            .fontSize(14)
        } else {
          Button('读取动态照片资源')
            .width('80%')
            .height(50)
            .fontSize(16)
            .onClick(async () => {
              if (this.movingPhotoObj) {
                let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
                this.statusMessage = await this.readMovingPhotoContent(this.movingPhotoObj, context);
              }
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

          if (this.imageDataSize > 0 || this.videoDataSize > 0) {
            Divider()
              .margin({ top: 20, bottom: 20 })

            Text('资源信息：')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)

            if (this.imageDataSize > 0) {
              Text('图片数据大小: ' + this.imageDataSize + ' bytes')
                .fontSize(14)
            }

            if (this.videoDataSize > 0) {
              Text('视频数据大小: ' + this.videoDataSize + ' bytes')
                .fontSize(14)
            }
          }
        }

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('功能说明：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 导出图片和视频到应用沙箱指定路径')
          .fontSize(14)

        Text('2. 获取图片和视频的ArrayBuffer数据')
          .fontSize(14)

        Text('3. 支持同时导出和获取数据')
          .fontSize(14)

        Text('4. ArrayBuffer数据可用于上传或处理')
          .fontSize(14)

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('使用场景：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 上传动态照片到服务器')
          .fontSize(14)

        Text('2. 分享动态照片给其他应用')
          .fontSize(14)

        Text('3. 处理动态照片的图片和视频内容')
          .fontSize(14)

        Text('4. 备份动态照片到本地')
          .fontSize(14)

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('API接口：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('requestContent(imageUri: string, videoUri: string): Promise<void>')
          .fontSize(14)
          .fontColor('#0066CC')

        Text('导出图片和视频到指定沙箱路径')
          .fontSize(14)

        Text('requestContent(type: ResourceType): Promise<ArrayBuffer>')
          .fontSize(14)
          .fontColor('#0066CC')
          .margin({ top: 10 })

        Text('获取指定资源类型的ArrayBuffer数据')
          .fontSize(14)
      }
      .width('100%')
      .height('100%')
      .padding(20)
    }
    .title('读取动态照片资源示例')
    .mode(NavDestinationMode.STANDARD)
  }
}