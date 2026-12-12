import { faceDetector } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

const TAG = 'faceDetectorSample';
const DOMAIN = 0x0000;

@Entry
@Component
struct FaceDetectorExample {
  @State chooseImage: PixelMap | undefined = undefined;
  @State dataValues: string = '';
  @State isDetecting: boolean = false;
  private imageSource: image.ImageSource | undefined = undefined;

  async aboutToAppear(): Promise<void> {
    try {
      const initResult = await faceDetector.init();
      hilog.info(DOMAIN, TAG, `Face detector initialization result: ${initResult}`);
      if (!initResult) {
        hilog.error(DOMAIN, TAG, 'Failed to initialize face detector');
        this.dataValues = 'Failed to initialize face detector service.';
      }
    } catch (error) {
      let businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Init error. Code: ${businessError.code}, message: ${businessError.message}`);
    }
  }

  async aboutToDisappear(): Promise<void> {
    try {
      await this.releaseImageResources();
      await faceDetector.release();
      hilog.info(DOMAIN, TAG, 'Face detector released successfully');
    } catch (error) {
      let businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Release error. Code: ${businessError.code}, message: ${businessError.message}`);
    }
  }

  build() {
    Column() {
      Image(this.chooseImage)
        .objectFit(ImageFit.Fill)
        .height('60%')

      Text(this.dataValues)
        .copyOption(CopyOptions.LocalDevice)
        .height('15%')
        .margin(10)
        .width('60%')
        .fontSize(14)

      Button('选择图片')
        .type(ButtonType.Capsule)
        .fontColor(Color.White)
        .alignSelf(ItemAlign.Center)
        .width('80%')
        .margin(10)
        .onClick(() => {
          // 拉起图库
          void this.selectImage();
        })

      Button('人脸检测')
        .type(ButtonType.Capsule)
        .fontColor(Color.White)
        .alignSelf(ItemAlign.Center)
        .width('80%')
        .margin(10)
        .enabled(this.chooseImage !== undefined && !this.isDetecting)
        .onClick(() => {
          void this.startFaceDetection();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  private async selectImage(): Promise<void> {
    let uri = await this.openPhoto();
    if (!uri) {
      hilog.error(DOMAIN, TAG, 'Failed to get uri.');
      return;
    }
    await this.loadImage(uri);
  }

  private async openPhoto(): Promise<string> {
    return new Promise<string>((resolve) => {
      let photoPicker: photoAccessHelper.PhotoViewPicker = new photoAccessHelper.PhotoViewPicker();
      photoPicker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      }).then(res => {
        resolve(res.photoUris[0]);
      }).catch((err: BusinessError) => {
        hilog.error(DOMAIN, TAG, `Failed to get photo uri. code: ${err.code}, message: ${err.message}`);
        resolve('');
      });
    });
  }

  private async loadImage(uri: string): Promise<void> {
    try {
      await this.releaseImageResources();
      let fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
      this.imageSource = image.createImageSource(fileSource.fd);
      this.chooseImage = await this.imageSource.createPixelMap();
      this.dataValues = '';
      await fileIo.close(fileSource);
      hilog.info(DOMAIN, TAG, 'Image loaded successfully');
    } catch (error) {
      let businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to load image. Code: ${businessError.code}, message: ${businessError.message}`);
      this.dataValues = `Failed to load image: ${businessError.message}`;
    }
  }

  private async startFaceDetection(): Promise<void> {
    if (!this.chooseImage) {
      hilog.error(DOMAIN, TAG, 'No image selected for face detection.');
      this.dataValues = 'Please select an image first.';
      return;
    }

    this.isDetecting = true;
    // 调用人脸检测接口
    let visionInfo: faceDetector.VisionInfo = {
      pixelMap: this.chooseImage
    };

    try {
      let data: faceDetector.Face[] = await faceDetector.detect(visionInfo);
      if (data && Array.isArray(data)) {
        if (data.length === 0) {
          this.dataValues = 'No face is detected in the image. Select an image that contains a face.';
          hilog.info(DOMAIN, TAG, 'No face detected');
        } else {
          this.dataValues = this.formatDetectionResult(data);
          hilog.info(DOMAIN, TAG, `Detected ${data.length} faces`);
        }
      } else {
        hilog.error(DOMAIN, TAG, 'Unexpected data format received from faceDetector.detect');
        this.dataValues = 'Unexpected data format';
      }
    } catch (error) {
      let businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Face detection failed. Code: ${businessError.code}, message: ${businessError.message}`);
      this.dataValues = this.getErrorMessage(businessError.code);
    } finally {
      this.isDetecting = false;
    }
  }

  private formatDetectionResult(faces: faceDetector.Face[]): string {
    let results: string[] = [];
    for (let i = 0; i < faces.length; i++) {
      let face = faces[i];
      let info = `Face ${i + 1}: rect(${face.rect.left}, ${face.rect.top}, ${face.rect.width}x${face.rect.height}), ` +
        `probability=${face.probability.toFixed(2)}, ` +
        `pose(yaw=${face.pose.yaw}, pitch=${face.pose.pitch}, roll=${face.pose.roll})`;
      if (face.block !== undefined && face.block !== faceDetector.FaceBlock.UNINITIALIZED) {
        info += `, block=${face.block === faceDetector.FaceBlock.BLOCKED ? 'blocked' : 'unblocked'}`;
      }
      results.push(info);
    }
    return results.join('\n');
  }

  private getErrorMessage(code: number): string {
    switch (code) {
      case 200:
        return 'Detection timed out. Please try again later.';
      case 401:
        return 'Parameter error. Ensure the image is valid and meets size requirements.';
      case 1008800001:
        return 'Failed to run face detector. Please try again.';
      case 1008800002:
        return 'Face detector service is abnormal. Please restart the device.';
      default:
        return `Unknown error: ${code}`;
    }
  }

  private async releaseImageResources(): Promise<void> {
    if (this.chooseImage) {
      try {
        await this.chooseImage.release();
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'Failed to release PixelMap');
      }
      this.chooseImage = undefined;
    }
    if (this.imageSource) {
      try {
        await this.imageSource.release();
      } catch (error) {
        hilog.warn(DOMAIN, TAG, 'Failed to release ImageSource');
      }
      this.imageSource = undefined;
    }
  }
}
