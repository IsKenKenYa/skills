import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { dataSharePredicates } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

/**
 * 媒体资源数据回调类型
 */
type MediaDataHandlerCallback = (data: ArrayBuffer) => void;

/**
 * 媒体资源处理器实现
 * 实现MediaAssetDataHandler接口,用于处理图片数据回调
 */
export class MediaAssetDataHandler implements photoAccessHelper.MediaAssetDataHandler<ArrayBuffer> {
  private callback?: MediaDataHandlerCallback;

  constructor(callback?: MediaDataHandlerCallback) {
    this.callback = callback;
  }

  /**
   * 数据准备完成回调
   * 使用箭头函数确保this引用不会丢失
   */
  onDataPrepared = (data: ArrayBuffer) => {
    if (data === undefined) {
      console.error('Error occurred when preparing data');
      return;
    }
    console.info('on image data prepared');
    if (this.callback) {
      this.callback(data);
    }
  };
}

/**
 * 媒体资源获取工具类
 * 提供通过URI获取图片或视频资源数据的能力
 */
export class MediaResourceUtils {
  /**
   * 通过URI获取图片或视频资源
   * @param uri 媒体文件URI
   * @param context 应用上下文
   * @param callback 数据回调函数
   */
  static async getMediaResourceByUri(
    uri: string,
    context: common.Context,
    callback?: MediaDataHandlerCallback
  ): Promise<void> {
    try {
      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
      predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri);

      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [
          photoAccessHelper.PhotoKeys.TITLE,
          photoAccessHelper.PhotoKeys.SIZE,
          photoAccessHelper.PhotoKeys.DATE_TAKEN,
          photoAccessHelper.PhotoKeys.WIDTH,
          photoAccessHelper.PhotoKeys.HEIGHT
        ],
        predicates: predicates
      };

      const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
        await phAccessHelper.getAssets(fetchOptions);

      const photoAsset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject();

      if (photoAsset) {
        console.info('getAssets photoAsset.uri : ' + photoAsset.uri);
        console.info('title : ' + photoAsset.get(photoAccessHelper.PhotoKeys.TITLE));
        console.info('size : ' + photoAsset.get(photoAccessHelper.PhotoKeys.SIZE));
        console.info('width : ' + photoAsset.get(photoAccessHelper.PhotoKeys.WIDTH));
        console.info('height : ' + photoAsset.get(photoAccessHelper.PhotoKeys.HEIGHT));

        const requestOptions: photoAccessHelper.RequestOptions = {
          deliveryMode: photoAccessHelper.DeliveryMode.HIGH_QUALITY_MODE,
        };

        await photoAccessHelper.MediaAssetManager.requestImageData(
          context, photoAsset, requestOptions, new MediaAssetDataHandler(callback));
        console.info('requestImageData successfully');
      } else {
        console.error('No asset found for URI: ' + uri);
      }

      fetchResult.close();
    } catch (err) {
      console.error('getMediaResourceByUri failed with err: ' + err);
    }
  }

  /**
   * 通过URI获取媒体资产信息(不获取数据)
   * @param uri 媒体文件URI
   * @param context 应用上下文
   * @returns 媒体资产信息或null
   */
  static async getMediaAssetInfo(
    uri: string,
    context: common.Context
  ): Promise<{
    uri: string;
    title: string;
    size: number;
    dateTaken: number;
    width: number;
    height: number;
    duration: number;
    mediaType: photoAccessHelper.PhotoType;
  } | null> {
    try {
      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
      predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri);

      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [
          photoAccessHelper.PhotoKeys.URI,
          photoAccessHelper.PhotoKeys.TITLE,
          photoAccessHelper.PhotoKeys.SIZE,
          photoAccessHelper.PhotoKeys.DATE_TAKEN,
          photoAccessHelper.PhotoKeys.WIDTH,
          photoAccessHelper.PhotoKeys.HEIGHT,
          photoAccessHelper.PhotoKeys.DURATION,
          photoAccessHelper.PhotoKeys.PHOTO_TYPE
        ],
        predicates: predicates
      };

      const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
        await phAccessHelper.getAssets(fetchOptions);

      const photoAsset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject();

      if (photoAsset) {
        const info = {
          uri: photoAsset.get(photoAccessHelper.PhotoKeys.URI) as string,
          title: photoAsset.get(photoAccessHelper.PhotoKeys.TITLE) as string,
          size: photoAsset.get(photoAccessHelper.PhotoKeys.SIZE) as number,
          dateTaken: photoAsset.get(photoAccessHelper.PhotoKeys.DATE_TAKEN) as number,
          width: photoAsset.get(photoAccessHelper.PhotoKeys.WIDTH) as number,
          height: photoAsset.get(photoAccessHelper.PhotoKeys.HEIGHT) as number,
          duration: photoAsset.get(photoAccessHelper.PhotoKeys.DURATION) as number,
          mediaType: photoAsset.get(photoAccessHelper.PhotoKeys.PHOTO_TYPE) as photoAccessHelper.PhotoType
        };

        fetchResult.close();
        return info;
      } else {
        console.error('No asset found for URI: ' + uri);
        fetchResult.close();
        return null;
      }
    } catch (err) {
      console.error('getMediaAssetInfo failed with err: ' + err);
      return null;
    }
  }

  /**
   * 使用快速模式获取图片数据
   * @param uri 媒体文件URI
   * @param context 应用上下文
   * @param callback 数据回调函数
   */
  static async getMediaResourceFastMode(
    uri: string,
    context: common.Context,
    callback?: MediaDataHandlerCallback
  ): Promise<void> {
    try {
      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
      predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri);

      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [photoAccessHelper.PhotoKeys.TITLE],
        predicates: predicates
      };

      const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
        await phAccessHelper.getAssets(fetchOptions);

      const photoAsset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject();

      if (photoAsset) {
        const requestOptions: photoAccessHelper.RequestOptions = {
          deliveryMode: photoAccessHelper.DeliveryMode.FAST_MODE,
        };

        await photoAccessHelper.MediaAssetManager.requestImageData(
          context, photoAsset, requestOptions, new MediaAssetDataHandler(callback));
        console.info('requestImageData with FAST_MODE successfully');
      }

      fetchResult.close();
    } catch (err) {
      console.error('getMediaResourceFastMode failed with err: ' + err);
    }
  }

  /**
   * 使用均衡模式获取图片数据
   * @param uri 媒体文件URI
   * @param context 应用上下文
   * @param callback 数据回调函数
   */
  static async getMediaResourceBalanceMode(
    uri: string,
    context: common.Context,
    callback?: MediaDataHandlerCallback
  ): Promise<void> {
    try {
      const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);

      const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
      predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri);

      const fetchOptions: photoAccessHelper.FetchOptions = {
        fetchColumns: [photoAccessHelper.PhotoKeys.TITLE],
        predicates: predicates
      };

      const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
        await phAccessHelper.getAssets(fetchOptions);

      const photoAsset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject();

      if (photoAsset) {
        const requestOptions: photoAccessHelper.RequestOptions = {
          deliveryMode: photoAccessHelper.DeliveryMode.BALANCE_MODE,
        };

        await photoAccessHelper.MediaAssetManager.requestImageData(
          context, photoAsset, requestOptions, new MediaAssetDataHandler(callback));
        console.info('requestImageData with BALANCE_MODE successfully');
      }

      fetchResult.close();
    } catch (err) {
      console.error('getMediaResourceBalanceMode failed with err: ' + err);
    }
  }
}

/**
 * 示例组件: 获取图片资源数据
 */
@Entry
@Component
struct MediaResourceExample {
  @State selectedUris: Array<string> = [];
  @State mediaInfo: string = '暂无媒体信息';
  @State imageData: ArrayBuffer | null = null;

  private context: common.Context = getContext(this);

  async getFirstMediaResource() {
    if (this.selectedUris.length === 0) {
      this.mediaInfo = '请先选择文件';
      return;
    }

    const uri = this.selectedUris[0];
    
    MediaResourceUtils.getMediaResourceByUri(uri, this.context, (data: ArrayBuffer) => {
      this.imageData = data;
      this.mediaInfo = `图片数据获取成功,大小: ${data.byteLength} 字节`;
    });
  }

  async getMediaInfo() {
    if (this.selectedUris.length === 0) {
      this.mediaInfo = '请先选择文件';
      return;
    }

    const uri = this.selectedUris[0];
    const info = await MediaResourceUtils.getMediaAssetInfo(uri, this.context);
    
    if (info) {
      this.mediaInfo = `标题: ${info.title}\n大小: ${info.size} 字节\n宽度: ${info.width}\n高度: ${info.height}`;
    } else {
      this.mediaInfo = '获取媒体信息失败';
    }
  }

  build() {
    Column() {
      Text(this.mediaInfo)
        .fontSize(16)
        .maxLines(10)
        .margin({ top: 20, bottom: 20 })

      Button('获取媒体信息')
        .onClick(() => {
          this.getMediaInfo();
        })
        .width('80%')
        .margin({ bottom: 20 })

      Button('获取图片数据')
        .onClick(() => {
          this.getFirstMediaResource();
        })
        .width('80%')
        .margin({ bottom: 20 })

      if (this.imageData) {
        Text(`已获取图片数据: ${this.imageData.byteLength} 字节`)
          .fontSize(14)
          .margin({ top: 20 })
      }
    }
    .width('100%')
    .height('100%')
  }
}