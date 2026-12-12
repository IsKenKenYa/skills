import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

/**
 * 媒体文件选择工具类
 * 提供通过PhotoViewPicker选择媒体文件并读取文件数据的能力
 */
export class MediaLibraryPickerUtils {
  /**
   * 创建默认的PhotoSelectOptions配置
   * @param maxNumber 最大选择数量
   * @param mimeType 媒体文件类型
   * @returns PhotoSelectOptions配置对象
   */
  static createDefaultOptions(
    maxNumber: number = 50,
    mimeType: photoAccessHelper.PhotoViewMIMETypes = photoAccessHelper.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE
  ): photoAccessHelper.PhotoSelectOptions {
    const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
    photoSelectOptions.MIMEType = mimeType;
    photoSelectOptions.maxSelectNumber = maxNumber;
    photoSelectOptions.isPhotoTakingSupported = true;
    photoSelectOptions.isSearchSupported = true;
    photoSelectOptions.isEditSupported = true;
    return photoSelectOptions;
  }

  /**
   * 选择媒体文件(使用Promise异步回调)
   * @param photoSelectOptions 选择选项配置
   * @returns Promise<PhotoSelectResult | null> 选择结果
   */
  static async selectMediaFiles(
    photoSelectOptions: photoAccessHelper.PhotoSelectOptions
  ): Promise<photoAccessHelper.PhotoSelectResult | null> {
    try {
      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      const result = await photoViewPicker.select(photoSelectOptions);
      console.info('选择成功,返回结果: ' + JSON.stringify(result));
      console.info('选择的文件数量: ' + result.photoUris.length);
      return result;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`PhotoViewPicker.select failed with err: ${err.code}, ${err.message}`);
      return null;
    }
  }

  /**
   * 选择媒体文件(使用Callback异步回调)
   * @param photoSelectOptions 选择选项配置
   * @param callback 回调函数
   */
  static selectMediaFilesCallback(
    photoSelectOptions: photoAccessHelper.PhotoSelectOptions,
    callback: (result: photoAccessHelper.PhotoSelectResult | null, error?: BusinessError) => void
  ): void {
    try {
      const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
      photoViewPicker.select(photoSelectOptions, (err: BusinessError, photoSelectResult: photoAccessHelper.PhotoSelectResult) => {
        if (err) {
          console.error(`PhotoViewPicker.select failed with err: ${err.code}, ${err.message}`);
          callback(null, err);
          return;
        }
        console.info('选择成功,返回结果: ' + JSON.stringify(photoSelectResult));
        callback(photoSelectResult);
      });
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`PhotoViewPicker failed with err: ${err.code}, ${err.message}`);
      callback(null, err);
    }
  }

  /**
   * 处理选择结果并返回处理后的数据
   * @param photoUris 选择的文件URI数组
   * @returns 处理后的结果数组
   */
  static handleSelectResult(photoUris: Array<string>): Array<{ uri: string, type: string }> {
    const processedItems: Array<{ uri: string, type: string }> = [];
    for (const uri of photoUris) {
      const type = this.getMediaTypeFromUri(uri);
      processedItems.push({ uri, type });
    }
    return processedItems;
  }

  /**
   * 根据URI判断媒体类型
   * @param uri 文件URI
   * @returns 媒体类型字符串
   */
  static getMediaTypeFromUri(uri: string): string {
    if (uri.includes('/Photo/')) {
      const extension = uri.split('.').pop()?.toLowerCase();
      if (extension === 'jpg' || extension === 'jpeg' || extension === 'png' || extension === 'gif' || extension === 'heif') {
        return 'IMAGE';
      } else if (extension === 'mp4' || extension === 'mov' || extension === 'avi') {
        return 'VIDEO';
      }
    }
    return 'UNKNOWN';
  }

  /**
   * 打开文件并获取文件描述符
   * @param uri 文件URI
   * @returns 文件对象或null
   */
  static openFileByUri(uri: string): { fd: number, file: fileIo.File } | null {
    try {
      const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      console.info('file fd: ' + file.fd);
      return { fd: file.fd, file: file };
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('openSync failed with err: ' + err.message);
      return null;
    }
  }

  /**
   * 读取文件数据
   * @param fileObj 文件对象
   * @param bufferSize 缓冲区大小(字节)
   * @returns 数据对象或null
   */
  static readFileData(fileObj: fileIo.File, bufferSize: number = 4096): { data: ArrayBuffer, length: number } | null {
    try {
      const buffer = new ArrayBuffer(bufferSize);
      const readLen = fileIo.readSync(fileObj.fd, buffer);
      console.info('readSync data to file succeed and buffer size is:' + readLen);
      return { data: buffer, length: readLen };
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('readSync failed with err: ' + err.message);
      return null;
    }
  }

  /**
   * 关闭文件
   * @param fileObj 文件对象
   */
  static closeFile(fileObj: fileIo.File): void {
    try {
      fileIo.closeSync(fileObj);
      console.info('close file succeed');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error('closeSync failed with err: ' + err.message);
    }
  }

  /**
   * 完整的读取流程
   * @param uri 文件URI
   * @param bufferSize 缓冲区大小
   * @returns 数据对象或null
   */
  static async readSelectedFile(uri: string, bufferSize: number = 8192): Promise<{ data: ArrayBuffer, length: number } | null> {
    if (uri === '') {
      console.error('No file selected');
      return null;
    }

    const fileResult = this.openFileByUri(uri);
    if (!fileResult) {
      return null;
    }

    const dataResult = this.readFileData(fileResult.file, bufferSize);
    this.closeFile(fileResult.file);

    return dataResult;
  }
}

/**
 * 示例组件: 使用PhotoViewPicker选择媒体文件
 * 注意: 此代码需要在UIAbility界面中使用
 */
@Entry
@Component
struct MediaPickerExample {
  @State selectedUris: Array<string> = [];
  @State selectedUriForRead: string = '';
  @State processedItems: Array<{ uri: string, type: string }> = [];
  @State message: string = '请选择媒体文件';

  async selectMedia() {
    const photoSelectOptions = MediaLibraryPickerUtils.createDefaultOptions(5);
    const result = await MediaLibraryPickerUtils.selectMediaFiles(photoSelectOptions);
    
    if (result && result.photoUris.length > 0) {
      this.selectedUris = result.photoUris;
      this.selectedUriForRead = result.photoUris[0];
      this.processedItems = MediaLibraryPickerUtils.handleSelectResult(result.photoUris);
      this.message = `已选择 ${result.photoUris.length} 个文件`;
    }
  }

  async readFirstFile() {
    if (this.selectedUriForRead === '') {
      this.message = '请先选择文件';
      return;
    }

    const dataResult = await MediaLibraryPickerUtils.readSelectedFile(this.selectedUriForRead, 8192);
    if (dataResult) {
      this.message = `文件读取成功,大小: ${dataResult.length} 字节`;
    } else {
      this.message = '文件读取失败';
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(20)
        .margin({ top: 20, bottom: 20 })

      Button('选择媒体文件')
        .onClick(() => {
          this.selectMedia();
        })
        .width('80%')
        .margin({ bottom: 20 })

      if (this.selectedUris.length > 0) {
        Button('读取第一个文件')
          .onClick(() => {
            this.readFirstFile();
          })
          .width('80%')
          .margin({ bottom: 20 })

        List() {
          ForEach(this.processedItems, (item: { uri: string, type: string }) => {
            ListItem() {
              Row() {
                Text(`类型: ${item.type}`)
                  .fontSize(16)
                Text(`URI: ${item.uri}`)
                  .fontSize(14)
                  .maxLines(2)
              }
              .padding(10)
            }
          })
        }
        .width('90%')
        .height('40%')
      }
    }
    .width('100%')
    .height('100%')
  }
}