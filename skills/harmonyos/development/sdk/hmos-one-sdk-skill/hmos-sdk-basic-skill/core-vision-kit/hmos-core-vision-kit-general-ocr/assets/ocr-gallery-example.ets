import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

const TAG = 'OCRDemo';
const DOMAIN = 0x0000;

@Entry
@Component
struct OCRDemo {
  private imageSource: image.ImageSource | undefined = undefined;
  @State chooseImage: PixelMap | undefined = undefined;
  @State dataValues: string = '请选择图片并开始识别';
  @State isInitialized: boolean = false;
  @State isRecognizing: boolean = false;

  async aboutToAppear(): Promise<void> {
    await this.initializeOCR();
  }

  async aboutToDisappear(): Promise<void> {
    await this.releaseOCR();
  }

  build() {
    Column() {
      Image(this.chooseImage)
        .objectFit(ImageFit.Fill)
        .height('50%')
        .width('100%')
        .border({ width: 1, color: Color.Gray })
      
      Text(this.dataValues)
        .copyOption(CopyOptions.LocalDevice)
        .fontSize(16)
        .padding(10)
        .height('20%')
        .width('90%')
        .border({ width: 1, color: Color.Gray, radius: 10 })
        .maxLines(10)
      
      Row() {
        Button('选择图片')
          .type(ButtonType.Capsule)
          .fontColor(Color.White)
          .backgroundColor('#007DFF')
          .width('45%')
          .margin(10)
          .enabled(!this.isRecognizing)
          .onClick(() => {
            // 拉起图库，获取图片资源
            void this.selectImage();
          })
        
        Button('开始识别')
          .type(ButtonType.Capsule)
          .fontColor(Color.White)
          .backgroundColor(this.chooseImage ? '#007DFF' : '#CCCCCC')
          .width('45%')
          .margin(10)
          .enabled(this.chooseImage && !this.isRecognizing)
          .onClick(() => {
            void this.recognizeText();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      
      Button('获取支持语言')
        .type(ButtonType.Capsule)
        .fontColor(Color.White)
        .backgroundColor('#10AEFF')
        .width('80%')
        .margin(10)
        .onClick(() => {
          void this.getSupportedLanguages();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  private async initializeOCR(): Promise<void> {
    if (this.isInitialized) {
      hilog.warn(DOMAIN, TAG, 'OCR service already initialized');
      return;
    }
    
    try {
      const initResult = await textRecognition.init();
      if (initResult) {
        this.isInitialized = true;
        hilog.info(DOMAIN, TAG, 'OCR service initialized successfully');
      } else {
        hilog.error(DOMAIN, TAG, 'OCR service initialization failed');
        this.dataValues = '错误：OCR服务初始化失败';
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to initialize OCR: code=${err.code}, message=${err.message}`);
      this.dataValues = `初始化失败: ${err.message}`;
    }
  }

  private async releaseOCR(): Promise<void> {
    if (!this.isInitialized) {
      return;
    }
    
    try {
      await textRecognition.release();
      this.isInitialized = false;
      hilog.info(DOMAIN, TAG, 'OCR service released successfully');
      
      // 释放图片资源
      if (this.chooseImage) {
        await this.chooseImage.release();
        this.chooseImage = undefined;
      }
      
      if (this.imageSource) {
        await this.imageSource.release();
        this.imageSource = undefined;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to release OCR: code=${err.code}, message=${err.message}`);
    }
  }

  private async selectImage(): Promise<void> {
    try {
      const photoPicker = new photoAccessHelper.PhotoViewPicker();
      const selectResult = await photoPicker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });
      
      const uri = selectResult.photoUris[0];
      if (uri) {
        await this.loadImage(uri);
        this.dataValues = '图片已加载，点击开始识别';
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to select image: code=${err.code}, message=${err.message}`);
      this.dataValues = `选择图片失败: ${err.message}`;
    }
  }

  private async loadImage(uri: string): Promise<void> {
    try {
      const fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
      this.imageSource = image.createImageSource(fileSource.fd);
      this.chooseImage = await this.imageSource.createPixelMap();
      await fileIo.close(fileSource);
      hilog.info(DOMAIN, TAG, 'Image loaded successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to load image: code=${err.code}, message=${err.message}`);
      this.dataValues = `加载图片失败: ${err.message}`;
    }
  }

  private async recognizeText(): Promise<void> {
    // 前置校验
    if (!this.isInitialized) {
      hilog.error(DOMAIN, TAG, 'OCR service not initialized');
      this.dataValues = '错误：OCR服务未初始化';
      return;
    }
    
    if (!this.chooseImage) {
      hilog.error(DOMAIN, TAG, 'No image selected');
      this.dataValues = '错误：未选择图片';
      return;
    }
    
    this.isRecognizing = true;
    this.dataValues = '正在识别...';
    
    try {
      // 调用文本识别接口
      const visionInfo: textRecognition.VisionInfo = {
        pixelMap: this.chooseImage
      };
      
      // 配置项（可选）
      const textConfiguration: textRecognition.TextRecognitionConfiguration = {
        isDirectionDetectionSupported: false  // 关闭朝向检测以提升性能
      };
      
      // 调用识别接口
      const result = await textRecognition.recognizeText(visionInfo, textConfiguration);
      
      // 处理识别结果
      this.dataValues = result.value;
      hilog.info(DOMAIN, TAG, `Recognition succeeded: ${result.value}`);
      
      // 输出详细信息
      if (result.blocks && result.blocks.length > 0) {
        hilog.info(DOMAIN, TAG, `Text blocks count: ${result.blocks.length}`);
        result.blocks.forEach((block, index) => {
          hilog.info(DOMAIN, TAG, `Block ${index}: ${block.value}, lines: ${block.lines?.length}`);
        });
      }
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Recognition failed: code=${err.code}, message=${err.message}`);
      // 错误处理
      this.handleRecognitionError(err);
    } finally {
      this.isRecognizing = false;
    }
  }

  private handleRecognitionError(error: BusinessError): void {
    let errorMessage = '';
    switch (error.code) {
      case 200:
        errorMessage = '识别超时，请稍后重试';
        break;
      case 401:
        errorMessage = '参数校验失败，请检查图片格式';
        break;
      case 1001400001:
        errorMessage = '识别失败，请重试';
        break;
      case 1001400002:
        errorMessage = '服务异常，请重启应用';
        break;
      default:
        errorMessage = `未知错误: ${error.message}`;
    }
    this.dataValues = `识别失败: ${errorMessage}`;
  }

  private async getSupportedLanguages(): Promise<void> {
    try {
      const languages = await textRecognition.getSupportedLanguages();
      const languageMap: Record<string, string> = {
        'zh-CN': '简体中文',
        'en': '英文',
        'ja': '日文',
        'ko': '韩文',
        'zh-TW': '繁体中文'
      };
      
      const displayLanguages = languages.map(lang => languageMap[lang] || lang).join(', ');
      this.dataValues = `支持的语言: ${displayLanguages}`;
      hilog.info(DOMAIN, TAG, `Supported languages: ${languages.join(', ')}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to get supported languages: code=${err.code}, message=${err.message}`);
      this.dataValues = `获取语言列表失败: ${err.message}`;
    }
  }
}