import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { dataSharePredicates } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry({ routeName: 'GetMovingPhotoFromLibraryExample' })
@Component
export struct GetMovingPhotoFromLibraryExample {
  @State statusMessage: string = '';
  @State movingPhotoList: Array<string> = [];
  @State selectedCount: number = 0;

  async getMovingPhotosFromLibrary(context: Context): Promise<string> {
    try {
      let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      // 配置PhotoSelectOptions，MIMEType设为MOVING_PHOTO_IMAGE_TYPE，maxSelectNumber最多9
      let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.MOVING_PHOTO_IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 9;

      let photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      let photoSelectResult = await photoViewPicker.select(photoSelectOptions);
      let uris = photoSelectResult.photoUris;

      this.selectedCount = uris.length;
      let resultMessage = '已选择 ' + uris.length + ' 个动态照片\n\n';

      for (let i = 0; i < uris.length; i++) {
        let predicates = new dataSharePredicates.DataSharePredicates();
        predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uris[i]);

        let fetchOption: photoAccessHelper.FetchOptions = {
          fetchColumns: [],
          predicates: predicates
        };

        let fetchResult = await phAccessHelper.getAssets(fetchOption);
        let photoAsset = await fetchResult.getFirstObject();

        // 请求MovingPhoto对象，在onDataPrepared回调中获取结果
        let movingPhotoUri = await new Promise<string>((resolve, reject) => {
          photoAccessHelper.MediaAssetManager.requestMovingPhoto(context, photoAsset, {
            deliveryMode: photoAccessHelper.DeliveryMode.FAST_MODE
          }, {
            async onDataPrepared(movingPhoto: photoAccessHelper.MovingPhoto) {
              if (movingPhoto !== undefined) {
                console.info('获取动态照片成功，URI: ' + movingPhoto.getUri());
                resolve(movingPhoto.getUri());
              } else {
                reject(new Error('MovingPhoto对象为空'));
              }
            }
          });
        });

        this.movingPhotoList.push(movingPhotoUri);
        resultMessage += (i + 1) + '. URI: ' + movingPhotoUri + '\n';
      }

      return resultMessage;
    } catch (err) {
      let error: BusinessError = err as BusinessError;
      console.error(`获取动态照片失败: ${error.code}, ${error.message}`);
      
      switch (error.code) {
        case 401:
          return '参数错误: 请检查参数类型和必填参数';
        case 201:
          return '权限不足: 通过Picker方式无需申请READ_IMAGEVIDEO权限';
        case 14000011:
          return '系统内部错误: 请稍后重试';
        case 801:
          return '能力不支持: 设备不支持动态照片功能';
        default:
          return `未知错误: ${error.code}, ${error.message}`;
      }
    }
  }

  build() {
    NavDestination() {
      Column({ space: 20 }) {
        Text('从媒体库获取动态照片对象')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Text('说明：通过Picker选择媒体库中的动态照片，获取MovingPhoto对象用于后续播放或读取')
          .fontSize(14)
          .margin({ bottom: 20 })

        Button('选择动态照片')
          .width('80%')
          .height(50)
          .fontSize(16)
          .onClick(async () => {
            let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
            this.statusMessage = await this.getMovingPhotosFromLibrary(context);
          })

        if (this.statusMessage) {
          Text(this.statusMessage)
            .fontSize(16)
            .margin({ top: 20 })
            .padding(10)
            .backgroundColor('#F0F0F0')
            .borderRadius(8)
            .maxLines(20)
            .textOverflow({ overflow: TextOverflow.CLIP })
        }

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('功能说明：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 使用PhotoViewPicker选择动态照片')
          .fontSize(14)

        Text('2. 通过URI查询对应的PhotoAsset资产')
          .fontSize(14)

        Text('3. 使用MediaAssetManager.requestMovingPhoto获取MovingPhoto对象')
          .fontSize(14)

        Text('4. 支持快速模式、高质量模式、均衡模式三种请求策略')
          .fontSize(14)

        Divider()
          .margin({ top: 20, bottom: 20 })

        Text('注意事项：')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Text('1. 使用Picker方式无需申请READ_IMAGEVIDEO权限')
          .fontSize(14)

        Text('2. 单次最多可选择9个动态照片')
          .fontSize(14)

        Text('3. 使用FAST_MODE可快速获取动态照片对象')
          .fontSize(14)

        Text('4. 获取的MovingPhoto对象可用于播放或读取资源')
          .fontSize(14)
      }
      .width('100%')
      .height('100%')
      .padding(20)
    }
    .title('获取媒体库动态照片示例')
    .mode(NavDestinationMode.STANDARD)
  }
}