import { subjectSegmentation } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

const TAG: string = 'SubjectSegmentationExample';
const DOMAIN: number = 0x0000;

@Entry
@Component
struct SubjectSegmentationExample {
  @State chooseImage: image.PixelMap | undefined = undefined;
  @State segmentedImage: image.PixelMap | undefined = undefined;
  @State dataValues: string = '';
  // 设置识别主体数量的上限
  @State maxNum: string = '6';
  @State isLoading: boolean = false;
  @State isInitialized: boolean = false;

  async aboutToAppear(): Promise<void> {
    try {
      const initResult = await subjectSegmentation.init();
      if (initResult) {
        this.isInitialized = true;
        hilog.info(DOMAIN, TAG, '主体分割服务初始化成功');
      } else {
        hilog.error(DOMAIN, TAG, '主体分割服务初始化失败');
        this.dataValues = '初始化失败，请重试';
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, '初始化异常');
      this.dataValues = '初始化异常，请检查设备支持情况';
    }
  }

  async aboutToDisappear(): Promise<void> {
    try {
      await subjectSegmentation.release();
      hilog.info(DOMAIN, TAG, '资源释放成功');
    } catch (error) {
      hilog.error(DOMAIN, TAG, '资源释放失败');
    }
  }

  private async selectImage(): Promise<void> {
    try {
      let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      let photoPicker = new photoAccessHelper.PhotoViewPicker();
      let photoSelectResult = await photoPicker.select(photoSelectOptions);

      if (photoSelectResult.photoUris.length > 0) {
        hilog.info(DOMAIN, TAG, `选择图片URI: ${photoSelectResult.photoUris[0]}`);
        await this.loadImage(photoSelectResult.photoUris[0]);
      } else {
        hilog.warn(DOMAIN, TAG, '未选择图片');
      }
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `选择图片失败: ${err.code}, ${err.message}`);
      this.dataValues = `选择图片失败: ${err.message}`;
    }
  }

  private async loadImage(uri: string): Promise<void> {
    try {
      let fileSource = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
      let imageSource = image.createImageSource(fileSource.fd);
      let pixelMap = await imageSource.createPixelMap();

      // 校验PixelMap是否有效
      if (pixelMap) {
        this.chooseImage = pixelMap;
        hilog.info(DOMAIN, TAG, '图片加载成功');
        this.dataValues = '图片已加载，点击分割按钮进行处理';
      } else {
        hilog.error(DOMAIN, TAG, '图片加载失败');
        this.dataValues = '图片加载失败，请重试';
      }

      await fileIo.close(fileSource);
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `图片加载异常: ${err.code}, ${err.message}`);
      this.dataValues = `图片加载异常: ${err.message}`;
    }
  }

  private async performSegmentation(): Promise<void> {
    // 前置校验1：服务是否初始化完成
    if (!this.isInitialized) {
      this.dataValues = '服务未初始化，请等待初始化完成';
      return;
    }

    // 前置校验2：图片是否有效
    if (!this.chooseImage) {
      this.dataValues = '请先选择图片';
      return;
    }

    this.isLoading = true;
    this.dataValues = '正在处理...';

    try {
      // 准备视觉信息
      let visionInfo: subjectSegmentation.VisionInfo = {
        pixelMap: this.chooseImage
      };

      // 配置分割参数
      let config: subjectSegmentation.SegmentationConfig = {
        maxCount: parseInt(this.maxNum, 10),  // 最多输出主体个数（[1,20]，默认6）
        enableSubjectDetails: true,            // 是否输出每个主体的详细信息（默认false）
        enableSubjectForegroundImage: true     // 是否输出前景图（默认false）
      };

      hilog.info(DOMAIN, TAG, `开始分割，最大主体数: ${config.maxCount}`);

      let result = await subjectSegmentation.doSegmentation(visionInfo, config);

      // 处理分割结果
      this.handleSegmentationResult(result, config);
      hilog.info(DOMAIN, TAG, '分割成功');

    } catch (error) {
      let err = error as BusinessError;
      this.handleSegmentationError(err);
    } finally {
      this.isLoading = false;
    }
  }

  private handleSegmentationResult(
    data: subjectSegmentation.SegmentationResult,
    config: subjectSegmentation.SegmentationConfig
  ): void {
    // 拼装分割结果信息
    let outputString = `分割结果:\n`;
    outputString += `检测到的主体个数: ${data.subjectCount}\n`;
    outputString += `配置的最大主体数: ${config.maxCount}\n`;
    outputString += `输出详细信息: ${config.enableSubjectDetails ? '是' : '否'}\n`;
    outputString += `输出前景图: ${config.enableSubjectForegroundImage ? '是' : '否'}\n\n`;

    // 处理整体主体信息
    if (data.fullSubject) {
      let segBox = data.fullSubject.subjectRectangle;
      outputString += `整体主体边界框:\n`;
      outputString += `  左: ${segBox.left}, 上: ${segBox.top}\n`;
      outputString += `  宽: ${segBox.width}, 高: ${segBox.height}\n\n`;

      // 获取前景图（如果配置了enableSubjectForegroundImage）
      if (data.fullSubject.foregroundImage) {
        this.segmentedImage = data.fullSubject.foregroundImage;
        outputString += `整体前景图已生成\n\n`;
      }
    }

    // 拼装每个主体的详细分割信息
    // 处理每个主体的详细信息（如果配置了enableSubjectDetails）
    if (config.enableSubjectDetails && data.subjectDetails && data.subjectDetails.length > 0) {
      outputString += `各主体详细信息:\n`;
      for (let i = 0; i < data.subjectDetails.length; i++) {
        let detailSubject = data.subjectDetails[i];
        let detailBox = detailSubject.subjectRectangle;

        outputString += `主体 ${i + 1}:\n`;
        outputString += `  边界框: 左=${detailBox.left}, 上=${detailBox.top}, 宽=${detailBox.width}, 高=${detailBox.height}\n`;
        outputString += `  前景图: ${detailSubject.foregroundImage ? '已生成' : '未生成'}\n`;
      }
    }

    this.dataValues = outputString;
  }

  private handleSegmentationError(error: BusinessError): void {
    let errorMsg = '';

    switch (error.code) {
      case 200:
        errorMsg = '运行超时，请稍后重试';
        // 降级：提示用户等待后重试
        break;
      case 401:
        errorMsg = '参数错误，请检查输入图片格式和配置参数';
        // 降级：提示用户检查图片格式和参数值
        break;
      case 1011000001:
        errorMsg = '运行失败，图片中可能不存在显著性主体（面积占比需>千分之五）';
        // 降级：提示用户选择包含明显主体的图片
        break;
      case 1011000002:
        errorMsg = '服务异常，建议重启应用或设备';
        // 降级：建议重启应用或设备
        break;
      case 1011000003:
        errorMsg = '模型运行失败，请稍后重试';
        break;
      case 1011000004:
        errorMsg = '模型运行超时，请稍后重试';
        break;
      default:
        errorMsg = `未知错误: ${error.code}, ${error.message}`;
    }

    this.dataValues = `分割失败: ${errorMsg}`;
    hilog.error(DOMAIN, TAG, `分割失败: ${error.code}, ${error.message}`);
    this.segmentedImage = undefined;
  }

  build() {
    Column() {
      Text('主体分割示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })

      if (this.chooseImage) {
        Image(this.chooseImage)
          .objectFit(ImageFit.Contain)
          .height('25%')
          .width('90%')
          .margin(10)
      } else {
        Text('请选择图片')
          .fontSize(16)
          .fontColor(Color.Gray)
          .height('25%')
          .width('90%')
          .margin(10)
      }

      Scroll() {
        Text(this.dataValues)
          .fontSize(14)
          .width('90%')
          .margin(10)
      }
      .height('15%')
      .width('90%')

      if (this.segmentedImage) {
        Text('前景图:')
          .fontSize(16)
          .margin({ top: 10 })

        Image(this.segmentedImage)
          .objectFit(ImageFit.Contain)
          .height('25%')
          .width('90%')
          .margin(10)
      }

      Row() {
        Text('最大主体数(1-20):')
          .fontSize(16)

        TextInput({ placeholder: '输入最大主体数', text: this.maxNum })
          .type(InputType.Number)
          .width('60%')
          .onChange((value: string) => {
            let num = parseInt(value);
            if (num >= 1 && num <= 20) {
              this.maxNum = value;
            } else {
              hilog.warn(DOMAIN, TAG, '主体数超出范围[1,20]');
            }
          })
      }
      .width('90%')
      .margin(10)

      Button('选择图片')
        .width('90%')
        .margin(10)
        .enabled(!this.isLoading)
        .onClick(() => {
          void this.selectImage();
        })

      Button('执行分割')
        .width('90%')
        .margin(10)
        .enabled(!this.isLoading && this.chooseImage !== undefined)
        .onClick(() => {
          void this.performSegmentation();
        })

      if (this.isLoading) {
        LoadingProgress()
          .color(Color.Blue)
          .margin(10)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}