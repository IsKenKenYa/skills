import { readerCore, ReadPageComponent } from '@kit.ReaderKit';
import { ConfigurationConstant, common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'ReaderColorMode';

@Entry
@Component
struct ReaderColorModeExample {
  private readerComponentController: readerCore.ReaderComponentController = 
    new readerCore.ReaderComponentController();
  
  @StorageLink('colorMode') @Watch('colorModeChange') colorMode: ConfigurationConstant.ColorMode = 
    ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
  
  private readerSetting: readerCore.ReaderSetting = {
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
    scaledDensity: 1,
    viewPortWidth: 1260,
    viewPortHeight: 2720
  };
  
  @State isLoading: boolean = true;
  
  aboutToAppear(): void {
    this.initReader();
  }
  
  private async initReader(): void {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.readerComponentController.init(context);
      
      this.readerComponentController.on('pageShow', (data: readerCore.PageDataInfo): void => {
        hilog.info(DOMAIN, TAG, 'pageShow: data is: ' + JSON.stringify(data));
        if (data.state === readerCore.PageState.PAGE_ON_SHOW) {
          this.isLoading = false;
        }
      });
      
      hilog.info(DOMAIN, TAG, 'Reader initialized successfully');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to initialize reader, code: ${err.code}, message: ${err.message}`);
    }
  }
  
  // colorMode变化后需立即调用setPageConfig更新主题
  colorModeChange() {
    try {
      if (this.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET) {
        hilog.warn(DOMAIN, TAG, 'Color mode not set, skip update');
        return;
      }
      
      if (!this.readerComponentController) {
        hilog.error(DOMAIN, TAG, 'ReaderComponentController not initialized');
        return;
      }
      
      if (this.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK) {
        // 深色模式：白色字体，深色背景
        this.readerSetting.nightMode = true;
        this.readerSetting.fontColor = '#ffffff';
        this.readerSetting.themeColor = '#202224';
        hilog.info(DOMAIN, TAG, 'Switched to dark mode');
      } else {
        // 浅色模式：黑色字体，浅色背景
        this.readerSetting.nightMode = false;
        this.readerSetting.fontColor = '#000000';
        this.readerSetting.themeColor = '#FFFFFF';
        hilog.info(DOMAIN, TAG, 'Switched to light mode');
      }
      
      // 颜色值格式：使用6位16进制颜色值（不支持透明度）
      this.readerComponentController.setPageConfig(this.readerSetting);
      hilog.info(DOMAIN, TAG, `Color mode updated successfully: ${this.colorMode}`);
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Error code: ${err.code}, message: ${err.message}`);
      
      switch (err.code) {
        case 401:
          hilog.error(DOMAIN, TAG, 'Parameter error, check ReaderSetting format');
          break;
        case 1016900002:
          hilog.error(DOMAIN, TAG, 'Read Page Component not initialized');
          break;
        case 1016900003:
          hilog.error(DOMAIN, TAG, 'Invalid request');
          break;
        default:
          hilog.error(DOMAIN, TAG, 'Unknown error');
      }
      
      this.applyFallbackTheme();
    }
  }
  
  // 降级处理：使用默认浅色主题（浅色模式：白色背景，黑色字体）
  private applyFallbackTheme(): void {
    hilog.info(DOMAIN, TAG, 'Applying fallback theme (light mode)');
    this.readerSetting.nightMode = false;
    this.readerSetting.fontColor = '#000000';
    this.readerSetting.themeColor = '#FFFFFF';
    
    try {
      this.readerComponentController.setPageConfig(this.readerSetting);
    } catch (fallbackError) {
      let err = fallbackError as BusinessError;
      hilog.error(DOMAIN, TAG, `Fallback also failed: ${err.message}`);
    }
  }
  
  build() {
    Stack() {
      ReadPageComponent({
        controller: this.readerComponentController,
        readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
          if (err) {
            hilog.error(DOMAIN, TAG, `ReadPageComponent error: ${err.message}`);
          } else {
            this.readerComponentController = data;
          }
        }
      })
      
      if (this.isLoading) {
        Row() {
          Text('加载中...')
            .fontSize(20)
            .fontColor(Color.White)
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor(this.readerSetting.nightMode ? '#202224' : '#FFFFFF')
      }
    }
    .width('100%')
    .height('100%')
  }
  
  aboutToDisappear(): void {
    this.readerComponentController.off('pageShow');
    this.readerComponentController.releaseBook();
  }
}
