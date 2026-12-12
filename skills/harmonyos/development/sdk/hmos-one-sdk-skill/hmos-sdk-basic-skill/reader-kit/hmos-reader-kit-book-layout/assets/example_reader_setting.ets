import { readerCore, ReadPageComponent } from '@kit.ReaderKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { display } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct ExampleReaderSetting {
  private readerComponentController: readerCore.ReaderComponentController = new readerCore.ReaderComponentController();
  
  @State readerSetting: readerCore.ReaderSetting = {
    fontName: '系统字体',
    fontPath: '',
    fontSize: 18,
    fontColor: '#000000',
    fontWeight: 400,
    lineHeight: 1.9,
    nightMode: false,
    themeColor: 'rgba(248, 249, 250, 1)',
    themeBgImg: '',
    flipMode: '0',
    scaledDensity: display.getDefaultDisplaySync().scaledDensity > 0 ? display.getDefaultDisplaySync().scaledDensity : 1,
    viewPortWidth: 1260,
    viewPortHeight: 2720,
  };

  aboutToAppear(): void {
    this.initReader();
  }

  // init必须优先于其他接口调用（初始化阅读器控制器）
  private async initReader(): void {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.readerComponentController.init(context);
      hilog.info(0x0000, 'testTag', 'Reader initialized successfully');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'testTag', `Failed to initialize reader: code ${err.code}, message ${err.message}`);
    }
  }

  build() {
    Column() {
      Row() {
        Button('仿真翻页')
          .onClick(() => {
            this.updateFlipMode('0');
          })
          .margin({ right: 10 })
        
        Button('横滑翻页')
          .onClick(() => {
            this.updateFlipMode('1');
          })
      }
      .margin({ bottom: 10 })
      
      Row() {
        Button('增大字体')
          .onClick(() => {
            this.updateFontSize(this.readerSetting.fontSize + 2);
          })
          .margin({ right: 10 })
        
        Button('减小字体')
          .onClick(() => {
            this.updateFontSize(this.readerSetting.fontSize - 2);
          })
      }
      .margin({ bottom: 10 })
      
      Row() {
        Button('增加行间距')
          .onClick(() => {
            this.updateLineHeight(this.readerSetting.lineHeight + 0.1);
          })
          .margin({ right: 10 })
        
        Button('减小行间距')
          .onClick(() => {
            this.updateLineHeight(this.readerSetting.lineHeight - 0.1);
          })
      }
      .margin({ bottom: 10 })
      
      Text(`当前设置：翻页方式=${this.readerSetting.flipMode}, 字体=${this.readerSetting.fontSize}px, 行间距=${this.readerSetting.lineHeight}`)
        .margin({ bottom: 10 })
      
      Stack() {
        ReadPageComponent({
          controller: this.readerComponentController,
          readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
            if (err) {
              hilog.error(0x0000, 'testTag', `ReadPageComponent error: code ${err.code}, message ${err.message}`);
            } else {
              this.readerComponentController = data;
            }
          }
        })
      }
      .width('100%')
      .height('60%')
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }

  // 修改翻页方式：flipMode只支持'0'（仿真）和'1'（横滑）
  private updateFlipMode(mode: string): void {
    if (mode === '0' || mode === '1') {
      this.readerSetting.flipMode = mode;
      hilog.info(0x0000, 'testTag', `flipMode updated to ${mode}`);
      this.applySettings();
    } else {
      hilog.error(0x0000, 'testTag', `Invalid flipMode: ${mode}`);
    }
  }

  // 修改字体大小：fontSize值有效正整数，单位px，建议范围12-36
  private updateFontSize(size: number): void {
    if (size >= 12 && size <= 36) {
      this.readerSetting.fontSize = size;
      hilog.info(0x0000, 'testTag', `fontSize updated to ${size}px`);
      this.applySettings();
    } else {
      hilog.error(0x0000, 'testTag', `Invalid fontSize: ${size}, must be between 12 and 36`);
    }
  }

  // 修改行间距：lineHeight值有效正数，建议范围1.0-3.0，行高系数（实际行高=fontSize*lineHeight）
  private updateLineHeight(height: number): void {
    if (height >= 1.0 && height <= 3.0) {
      this.readerSetting.lineHeight = height;
      hilog.info(0x0000, 'testTag', `lineHeight updated to ${height}`);
      this.applySettings();
    } else {
      hilog.error(0x0000, 'testTag', `Invalid lineHeight: ${height}, must be between 1.0 and 3.0`);
    }
  }

  // setPageConfig建议用户交互触发，避免连续高频调用（间隔500ms以上）
  private applySettings(): void {
    try {
      // 修改排版属性后调用setPageConfig重新渲染界面
      this.readerComponentController.setPageConfig(this.readerSetting);
      hilog.info(0x0000, 'testTag', 'Settings applied successfully');
    } catch (error) {
      let err = error as BusinessError;
      this.handleSetPageConfigError(err);
    }
  }

  private handleSetPageConfigError(error: BusinessError): void {
    switch (error.code) {
      case 401:
        hilog.error(0x0000, 'testTag', 'Parameter error: ReaderSetting object is invalid or missing required properties');
        break;
      case 1016900002:
        hilog.error(0x0000, 'testTag', 'Read Page Component is not initialized: please call init() first');
        break;
      case 1016900003:
        hilog.error(0x0000, 'testTag', 'Invalid request: please check ReaderSetting parameter values');
        break;
      case 1016900999:
        hilog.error(0x0000, 'testTag', 'Other error: internal error, please check log details');
        break;
      default:
        hilog.error(0x0000, 'testTag', `Unknown error: code ${error.code}, message ${error.message}`);
    }
  }

  aboutToDisappear(): void {
    this.readerComponentController.releaseBook();
  }
}
