// Index.ets：调用封装的 ArkTS 模块（libentry.so），实现图像输入、预处理、推理调用与结果处理。
// 获取相册图片（推荐 Promise 风格），按模型输入尺寸裁剪/标准化后调用 C++ 推理，最后解析结果。
import msliteNapi from 'libentry.so';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { abilityAccessCtrl, Permissions, common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { resourceManager } from '@kit.LocalizationKit';

const TAG: string = 'MindSporeLite';
const PERMISSIONS: Permissions[] = ['ohos.permission.READ_IMAGEVIDEO'];

interface ScoreItem {
  index: number;
  score: number;
}

@Entry
@Component
struct Index {
  @State message: string = 'MindSporeLite C Demo';
  // 模型文件名（mobilenetv2.ms），需放置在 entry/src/main/resources/rawfile 目录
  @State modelName: string = 'mobilenetv2.ms';
  // 图片预处理需匹配模型输入尺寸（本示例 224x224）
  @State modelInputHeight: number = 224;
  @State modelInputWidth: number = 224;
  @State uris: Array<string> = [];
  @State maxArray: Array<number> = [];
  @State maxIndexArray: Array<number> = [];
  @State inferenceResult: string = '';

  // READ_IMAGEVIDEO 属于 user_grant 级别权限，需在运行时通过 requestPermissionsFromUser() 动态申请
  async requestPermissions(ctx: common.UIAbilityContext): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const grantStatus = await atManager.requestPermissionsFromUser(ctx, PERMISSIONS);
      for (let i = 0; i < grantStatus.authResults.length; i++) {
        if (grantStatus.authResults[i] !== 0) {
          hilog.error(0xFF00, TAG, '%{public}s', 'Permission request failed.');
          return false;
        }
      }
      hilog.info(0xFF00, TAG, '%{public}s', 'Permission request success.');
      return true;
    } catch (err) {
      hilog.error(0xFF00, TAG, '%{public}s', `Permission request error: ${err}`);
      return false;
    }
  }

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 20 })

        Text(`Model: ${this.modelName}`)
          .fontSize(20)
          .margin({ bottom: 10 })

        Button() {
          Text('Select Photo')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
        }
          .onClick(async () => {
            // 在组件中获取 ability context 与 resourceManager
            const ctx = this.getUIContext()?.getHostContext() as common.UIAbilityContext;
            if (ctx === undefined || ctx === null) {
              hilog.error(0xFF00, TAG, '%{public}s', 'MS_LITE_ERR: get ability context failed.');
              this.inferenceResult = 'Context unavailable';
              return;
            }
            const hasPermission = await this.requestPermissions(ctx);
            if (!hasPermission) {
              this.inferenceResult = 'Permission denied';
              return;
            }

            const resMgr = ctx.getApplicationContext().resourceManager;
            if (resMgr === undefined || resMgr === null) {
              hilog.error(0xFF00, TAG, '%{public}s', 'MS_LITE_ERR: get resMgr failed.');
              this.inferenceResult = 'Resource manager failed';
              return;
            }

            await this.selectAndProcessPhoto(resMgr);
          })
          .margin({ bottom: 20 })

        if (this.inferenceResult !== '') {
          Text(this.inferenceResult)
            .fontSize(20)
            .margin({ bottom: 10 })
        }

        if (this.maxArray.length > 0) {
          Text('Classification Results (Top 5):')
            .fontSize(20)
            .margin({ bottom: 10 })
          ForEach(this.maxArray, (score: number, index: number) => {
            Text(`Class ${this.maxIndexArray[index]}: ${(score / 10000).toFixed(4)}`)
              .fontSize(18)
              .margin({ bottom: 5 })
          }, (score: number) => score.toString())
        }
      }
      .width('100%')
    }
    .height('100%')
  }

  // 获取相册图片（推荐 Promise 风格）
  async selectAndProcessPhoto(resMgr: resourceManager.ResourceManager): Promise<void> {
    try {
      // 1.创建图片文件选择实例
      const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      // 2.设置选择媒体文件类型为 IMAGE，设置选择媒体文件的最大数目
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      // 3.创建图库选择器实例，调用 select() 接口拉起图库界面进行文件选择。文件选择成功后，返回 photoSelectResult 结果集。
      const photoPicker = new photoAccessHelper.PhotoViewPicker();
      const photoSelectResult = await photoPicker.select(photoSelectOptions);
      hilog.info(0xFF00, TAG, '%{public}s',
        `MS_LITE_LOG: PhotoViewPicker.select successfully, uri: ${JSON.stringify(photoSelectResult)}`);
      this.uris = photoSelectResult.photoUris;
      hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: uri: ${this.uris}`);

      await this.processImage(resMgr);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(0xFF00, TAG, '%{public}s',
        `MS_LITE_ERR: Photo picker error: code=${err.code}, msg=${err.message}`);
      this.inferenceResult = 'Photo picker error';
    }
  }

  // 预处理图片数据：通过 PixelMap 进行裁剪、获取 buffer 数据并标准化
  async processImage(resMgr: resourceManager.ResourceManager): Promise<void> {
    let file: fileIo.File | undefined;
    try {
      // 1.使用 fileIo.openSync 接口，通过 uri 打开这个文件得到 fd
      file = fileIo.openSync(this.uris[0], fileIo.OpenMode.READ_ONLY);
      hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: file fd: ${file.fd}`);

      // 3.通过 PixelMap 预处理（创建图片源）
      const imageSource = image.createImageSource(file.fd);
      // 图片处理失败降级：imageSource 创建失败时提示并关闭文件
      if (imageSource === undefined) {
        hilog.error(0xFF00, TAG, '%{public}s', 'MS_LITE_ERR: createImageSource failed.');
        this.inferenceResult = 'Image source creation failed';
        fileIo.closeSync(file);
        return;
      }

      const pixelMap = await imageSource.createPixelMap({ editable: true });
      const info = await pixelMap.getImageInfo();
      hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: info.width=${info.size.width} height=${info.size.height}`);

      // 4.根据模型输入的尺寸，将图片裁剪为对应的 size，获取图片 buffer 数据 readBuffer
      await pixelMap.scale(256.0 / info.size.width, 256.0 / info.size.height);
      await pixelMap.crop({
        x: 16,
        y: 16,
        size: { height: this.modelInputHeight, width: this.modelInputWidth }
      });

      const cropInfo = await pixelMap.getImageInfo();
      hilog.info(0xFF00, TAG, '%{public}s',
        `MS_LITE_LOG: crop info.width=${cropInfo.size.width} height=${cropInfo.size.height}`);

      // 需要创建的像素 buffer 大小
      const readBuffer = new ArrayBuffer(this.modelInputHeight * this.modelInputWidth * 4);
      await pixelMap.readPixelsToBuffer(readBuffer);
      hilog.info(0xFF00, TAG, '%{public}s',
        `MS_LITE_LOG: Succeeded in reading image pixel data, buffer: ${readBuffer.byteLength}`);

      const imageArr = new Uint8Array(readBuffer.slice(0, this.modelInputHeight * this.modelInputWidth * 4));
      hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: imageArr length: ${imageArr.length}`);

      // 处理 readBuffer，转换成 float32 格式，并进行标准化处理
      // 标准化参数需匹配模型训练参数：means=[0.485, 0.456, 0.406], stds=[0.229, 0.224, 0.225]
      const means: number[] = [0.485, 0.456, 0.406];
      const stds: number[] = [0.229, 0.224, 0.225];
      const float32View = new Float32Array(this.modelInputHeight * this.modelInputWidth * 3);
      let index = 0;
      for (let i = 0; i < imageArr.length; i++) {
        if ((i + 1) % 4 === 0) {
          float32View[index] = (imageArr[i - 3] / 255.0 - means[0]) / stds[0]; // B
          float32View[index + 1] = (imageArr[i - 2] / 255.0 - means[1]) / stds[1]; // G
          float32View[index + 2] = (imageArr[i - 1] / 255.0 - means[2]) / stds[2]; // R
          index += 3;
        }
      }
      hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: float32View length: ${float32View.length}`);

      const inputArray: number[] = Array.from(float32View);
      hilog.info(0xFF00, TAG, '%{public}s', 'MS_LITE_LOG: *** Start MSLite Demo ***');

      // 调用 C++ 推理模块（N-API 封装的 runDemo）
      const output: Array<number> = msliteNapi.runDemo(inputArray, resMgr);
      hilog.info(0xFF00, TAG, '%{public}s',
        `MS_LITE_LOG: output length=${output.length}, first 20=${output.slice(0, 20)}`);

      this.parseClassificationResults(output);
      fileIo.closeSync(file);
      hilog.info(0xFF00, TAG, '%{public}s', 'MS_LITE_LOG: *** Finished MSLite Demo ***');
    } catch (err) {
      // 文件操作需在 finally 中关闭 fd（此处于 catch 中补充关闭，避免 fd 泄漏）
      hilog.error(0xFF00, TAG, '%{public}s', `MS_LITE_ERR: processImage error: ${err}`);
      this.inferenceResult = 'Image processing failed';
      if (file !== undefined) {
        try {
          fileIo.closeSync(file);
        } catch (e) {
          hilog.error(0xFF00, TAG, '%{public}s', `MS_LITE_ERR: closeSync failed: ${e}`);
        }
      }
    }
  }

  // 解析推理结果：基于排序的 Top-5，避免原 filter 去重导致的下标错位问题
  parseClassificationResults(output: Array<number>): void {
    this.maxArray = [];
    this.maxIndexArray = [];
    if (output.length === 0) {
      this.inferenceResult = 'No inference output';
      return;
    }

    // 组装 (index, score) 对并按分数降序排序，取前 5
    const items: ScoreItem[] = [];
    for (let i = 0; i < output.length; i++) {
      items.push({ index: i, score: output[i] });
    }
    items.sort((a: ScoreItem, b: ScoreItem) => b.score - a.score);

    const topN = Math.min(5, items.length);
    for (let n = 0; n < topN; n++) {
      this.maxArray.push(Math.round(items[n].score * 10000));
      this.maxIndexArray.push(items[n].index);
    }

    hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: max=${this.maxArray}`);
    hilog.info(0xFF00, TAG, '%{public}s', `MS_LITE_LOG: maxIndex=${this.maxIndexArray}`);
    this.inferenceResult = 'Classification completed successfully';
  }
}
