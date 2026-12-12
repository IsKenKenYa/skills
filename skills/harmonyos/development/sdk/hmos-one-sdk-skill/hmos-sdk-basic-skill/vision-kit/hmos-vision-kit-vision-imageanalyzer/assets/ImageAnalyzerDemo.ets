import { visionImageAnalyzer } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ImageAnalyzerDemo {
  // 初始化VisionImageAnalyzerController对象，用于控制AI识图相关交互
  private visionImageAnalyzerController: visionImageAnalyzer.VisionImageAnalyzerController = 
    new visionImageAnalyzer.VisionImageAnalyzerController();
  private isSupportImageAnalyzer: boolean = false;
  @State analysisResult: string = '';
  @State aiButtonStatus: string = 'HIDDEN';

  // 判断设备是否支持AI识图相关功能，若支持，添加订阅事件和取消事件监听方法
  aboutToAppear(): void {
    this.checkDeviceSupport();
    if (this.isSupportImageAnalyzer) {
      this.configureAIButton();
      this.configureCustomMenus();
      this.registerAllListeners();
    }
  }

  // 判断设备是否支持AI识图能力：返回"SupportTypes: []"表示不支持，返回枚举值数组表示支持对应能力
  checkDeviceSupport(): void {
    let supportTypes = this.visionImageAnalyzerController.getImageAnalyzerSupportTypes();
    console.info(`Device support types: ${JSON.stringify(supportTypes)}`);
    
    if (supportTypes.length > 0) {
      this.isSupportImageAnalyzer = true;
      this.analysisResult = '设备支持AI识图能力';
    } else {
      this.isSupportImageAnalyzer = false;
      this.analysisResult = '当前设备不支持AI识图能力';
      console.warn(this.analysisResult);
    }
  }

  // 设置AIButton的可见性：配置可见后会触发图片预分析，当文本区域大于图片面积的5%时AIButton才显示
  // 设置AIButton的位置：默认展示在右下角，当传入部分参数时优先按传入参数匹配
  configureAIButton(): void {
    this.visionImageAnalyzerController.setAIButtonVisibility(true);
    this.visionImageAnalyzerController.setAIButtonPosition({ 
      bottom: 100,
      right: 50
    });
  }

  // 设置自定义的文字分析菜单项：选中文字时支持在文字菜单上增加自定义菜单项，最多展示三个，超过取前三个
  configureCustomMenus(): void {
    this.visionImageAnalyzerController.setCustomTextMenuItems([
      {
        value: "复制全文",
        action: (param: string | visionImageAnalyzer.Subject[]) => {
          if (typeof param === 'string') {
            console.info("复制文本: " + param);
            this.analysisResult = '已复制文本: ' + param.substring(0, 50);
          }
        }
      },
      {
        value: "导出文本",
        action: (param: string | visionImageAnalyzer.Subject[]) => {
          if (typeof param === 'string') {
            console.info("导出文本: " + param);
          }
        }
      }
    ]);

    // 设置自定义的主体分析菜单项：选中主体时支持在主体菜单上增加自定义菜单项，最多展示三个，超过取前三个
    this.visionImageAnalyzerController.setCustomSubjectMenuItems([
      {
        value: "保存主体",
        action: (param: string | visionImageAnalyzer.Subject[]) => {
          if (Array.isArray(param)) {
            console.info("保存主体数量: " + param.length);
          }
        }
      }
    ]);
  }

  // 注册事件监听
  registerAllListeners(): void {
    // 监听AIButton展示状态
    this.visionImageAnalyzerController.on('aiButtonStatusChange', (status: visionImageAnalyzer.AIButtonStatus) => {
      console.info(`AIButton status: ${status}`);
      this.aiButtonStatus = status === 0 ? 'SELECTED' : status === 1 ? 'UNSELECTED' : 'HIDDEN';
    });

    // 监听AI识图控件可见状态
    this.visionImageAnalyzerController.on('imageAnalyzerVisibilityChange', (visibility: visionImageAnalyzer.ImageAnalyzerVisibility) => {
      console.info(`ImageAnalyzer visibility: ${visibility}`);
    });

    // 监听文字分析结果：默认在首次长按图片文本时触发，PC/2in1是在图片首次加载时触发文本分析
    this.visionImageAnalyzerController.on('textAnalysis', (text: string) => {
      console.info(`Text analysis result: ${text}`);
      this.analysisResult = `识别到文本: ${text.substring(0, 100)}`;
    });

    // 监听文字选中结果
    this.visionImageAnalyzerController.on('selectedTextChange', (selectedText: string) => {
      console.info(`Selected text: ${selectedText}`);
      this.analysisResult = `选中文本: ${selectedText}`;
    });

    // 监听主体分析结果，返回所有主体信息
    this.visionImageAnalyzerController.on('subjectAnalysis', (subjects: visionImageAnalyzer.Subject[]) => {
      console.info(`Subject analysis result: ${JSON.stringify(subjects)}`);
      this.analysisResult = `识别到${subjects.length}个主体`;
      
      if (subjects.length > 0) {
        setTimeout(() => {
          // 根据主体id列表设置选中的主体，只有图片识别结果中包含的主体id才有效
          this.visionImageAnalyzerController.setSelectedSubjects([subjects[0].id]);
        }, 1000);
      }
    });

    // 监听选中的主体
    this.visionImageAnalyzerController.on('selectedSubjectsChange', (subjects: visionImageAnalyzer.Subject[]) => {
      console.info(`Selected subjects: ${JSON.stringify(subjects)}`);
      this.analysisResult = `选中${subjects.length}个主体`;
    });

    // 监听AI识图的异常场景
    this.visionImageAnalyzerController.on('analyzerFailed', (error: BusinessError) => {
      console.error(`Analyzer failed: ${JSON.stringify(error)}`);
      this.analysisResult = `分析失败: ${error.message}`;
    });
  }

  // 取消事件监听
  aboutToDisappear(): void {
    this.visionImageAnalyzerController.off('aiButtonStatusChange');
    this.visionImageAnalyzerController.off('imageAnalyzerVisibilityChange');
    this.visionImageAnalyzerController.off('textAnalysis');
    this.visionImageAnalyzerController.off('selectedTextChange');
    this.visionImageAnalyzerController.off('subjectAnalysis');
    this.visionImageAnalyzerController.off('selectedSubjectsChange');
    this.visionImageAnalyzerController.off('analyzerFailed');
  }

  // 获取当前选中的主体，使用Promise异步回调
  getSelectedSubjects(): void {
    this.visionImageAnalyzerController.getSelectedSubjects()
      .then((subjects: visionImageAnalyzer.Subject[] | null) => {
        if (subjects) {
          console.info(`Get selected subjects: ${JSON.stringify(subjects)}`);
          this.analysisResult = `当前选中${subjects.length}个主体`;
        } else {
          this.analysisResult = '未选中任何主体';
        }
      })
      .catch((error: Error) => {
        console.error('Failed to get selected subjects: ', error);
      });
  }

  // 绑定VisionImageAnalyzerController对象，设置分析类型并启用AI识图功能
  // types必须在supportTypes范围内：TEXT文字识别、SUBJECT主体识别、OBJECT_LOOKUP对象查找（视觉搜索）
  build() {
    Column() {
      Stack() {
        // 需替换为真实图片，存放在resources/base/media目录下；最小分辨率100*100，静态非矢量图（不支持svg/gif）
        Image($r('app.media.sample_image'), {
          types: [ImageAnalyzerType.TEXT, ImageAnalyzerType.SUBJECT, ImageAnalyzerType.OBJECT_LOOKUP],
          aiController: this.visionImageAnalyzerController
        })
          .width('100%')
          .height('70%')
          .enableAnalyzer(this.isSupportImageAnalyzer)
          .objectFit(ImageFit.Contain)
      }
      .width('100%')
      .height('70%')

      Column() {
        Text('AI识图状态')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 10 })

        Text(this.analysisResult)
          .fontSize(14)
          .margin({ top: 5 })
          .maxLines(3)

        Text(`AIButton: ${this.aiButtonStatus}`)
          .fontSize(12)
          .margin({ top: 5 })

        Button('获取选中主体')
          .width('80%')
          .height(40)
          .margin({ top: 10 })
          .onClick(() => {
            this.getSelectedSubjects();
          })
          .enabled(this.isSupportImageAnalyzer)
      }
      .width('100%')
      .height('30%')
      .padding(10)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}