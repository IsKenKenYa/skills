import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry({ routeName: 'SaveMovingPhotoExample' })
@Component
export struct SaveMovingPhotoExample {
  @State statusMessage: string = '';
  @State imageFileUri: string = '';
  @State videoFileUri: string = '';

  saveButtonOptions: SaveButtonOptions = {
    icon: SaveIconStyle.FULL_FILLED,
    text: SaveDescription.SAVE_IMAGE,
    buttonType: ButtonType.Capsule
  };

  async saveMovingPhoto(context: Context): Promise<void> {
    try {
      let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      let imageFileUri = 'file://' + context.filesDir + '/create_moving_photo.jpg';
      let videoFileUri = 'file://' + context.filesDir + '/create_moving_photo.mp4';

      let assetChangeRequest: photoAccessHelper.MediaAssetChangeRequest =
        photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(context,
          photoAccessHelper.PhotoType.IMAGE, 'jpg', {
            title: 'moving_photo',
            subtype: photoAccessHelper.PhotoSubtype.MOVING_PHOTO
          });

      // 分别添加图片资源（IMAGE_RESOURCE）和视频资源（VIDEO_RESOURCE）
      assetChangeRequest.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, imageFileUri);
      assetChangeRequest.addResource(photoAccessHelper.ResourceType.VIDEO_RESOURCE, videoFileUri);

      // 提交变更请求
      await phAccessHelper.applyChanges(assetChangeRequest);

      this.statusMessage = '创建动态照片成功，URI: ' + assetChangeRequest.getAsset().uri;
      console.info('创建动态照片成功，URI: ' + assetChangeRequest.getAsset().uri);
    } catch (err) {
      let error: BusinessError = err as BusinessError;
      this.statusMessage = `创建动态照片失败: ${error.code}, ${error.message}`;
      console.error(`创建动态照片失败: ${error.code}, ${error.message}`);
      
      switch (error.code) {
        case 401:
          console.error('参数错误: 请检查参数类型和必填参数');
          break;
        case 13900002:
          console.error('文件不在应用沙箱中: 请使用正确的应用沙箱路径');
          break;
        case 14000011:
          console.error('系统内部错误: 请稍后重试');
          break;
        case 14000016:
          console.error('操作不支持: 请检查资源类型和操作方式');
          break;
        default:
          console.error(`未知错误: ${error.code}, ${error.message}`);
      }
    }
  }

  build() {
    NavDestination() {
      Column({ space: 20 }) {
        Text('使用安全控件保存动态照片')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Text('说明：使用安全控件SaveButton，用户点击按钮后可临时获取存储权限，无需申请ohos.permission.WRITE_IMAGEVIDEO权限')
          .fontSize(14)
          .margin({ bottom: 20 })

        SaveButton(this.saveButtonOptions)
          .width('80%')
          .height(50)
          .onClick(async (event, result: SaveButtonOnClickResult) => {
            if (result == SaveButtonOnClickResult.SUCCESS) {
              let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
              await this.saveMovingPhoto(context);
            } else {
              this.statusMessage = '用户取消授权，无法保存动态照片';
              console.error('用户取消授权');
            }
          })

        if (this.statusMessage) {
          Text(this.statusMessage)
            .fontSize(16)
            .margin({ top: 20 })
            .padding(10)
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
        }

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('前置条件：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 应用沙箱中需存在有效的图片文件（create_moving_photo.jpg）')
          .fontSize(14)

        Text('2. 应用沙箱中需存在有效的视频文件（create_moving_photo.mp4）')
          .fontSize(14)

        Text('3. 视频时长不能超过10秒')
          .fontSize(14)

        Text('4. 文件格式必须正确（图片jpg，视频mp4）')
          .fontSize(14)
      }
      .width('100%')
      .height('100%')
      .padding(20)
    }
    .title('保存动态照片示例')
    .mode(NavDestinationMode.STANDARD)
  }
}