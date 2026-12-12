import { display } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { readerCore, ReadPageComponent } from '@kit.ReaderKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN: number = 0x0000;
const TAG: string = 'ReaderDensity';

/**
 * 监听文本缩放因子变化示例
 * 注意：Callback 是 ArkUI 全局类型，无需从 @kit.ArkUI 导入。
 * 当系统文本缩放因子变化时，退出阅读页并通过 AppStorage 通知上级页面重新进入。
 */
@Entry
@Component
struct Reader {
  private screenDensityCallBack: Callback<number> | null = null;
  private readerComponentController: readerCore.ReaderComponentController = new readerCore.ReaderComponentController();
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
    scaledDensity: 1.0,
    viewPortWidth: 1260,
    viewPortHeight: 2720,
  };

  aboutToAppear(): void {
    this.initReader();
    this.registerScreenDensityChange();
  }

  private async initReader(): Promise<void> {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await this.readerComponentController.init(context);

      let displaySync = display.getDefaultDisplaySync();
      this.readerSetting.scaledDensity = displaySync.scaledDensity > 0
        ? displaySync.scaledDensity : 1.0;

      hilog.info(DOMAIN, TAG,
        'Reader initialized. scaledDensity = ' + this.readerSetting.scaledDensity);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG,
        `Failed to init reader. Code: ${e.code}, message: ${e.message}`);
    }
  }

  // 监听文本缩放因子变化：display.on('change')注册监听
  registerScreenDensityChange(): void {
    try {
      this.screenDensityCallBack = (data: number) => {
        try {
          let displaySync = display.getDefaultDisplaySync();
          let scaledDensity: number = displaySync.scaledDensity;

          hilog.info(DOMAIN, TAG,
            'Display changed. Current scaledDensity = ' + this.readerSetting.scaledDensity +
            ', New scaledDensity = ' + scaledDensity);

          // 文本缩放因子比对必须使用!==严格不等比较
          if (scaledDensity !== this.readerSetting.scaledDensity) {
            hilog.info(DOMAIN, TAG, 'ScaledDensity changed, exiting reader page');
            // 通过AppStorage通知上级页面，退出阅读页后重新进入
            AppStorage.setOrCreate('isDensityChange', true);
            // 退出阅读页（需退出后重新进入，在重新构建时使用最新的scaledDensity值）
            this.getUIContext().getRouter().back();
          }
        } catch (err) {
          let e: BusinessError = err as BusinessError;
          hilog.error(DOMAIN, TAG,
            `Failed to get scaledDensity in callback. Code: ${e.code}, message: ${e.message}`);
        }
      };

      // display.on('change')注册监听
      display.on('change', this.screenDensityCallBack);
      hilog.info(DOMAIN, TAG, 'Display change listener registered successfully');
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG,
        `Failed to register display change listener. Code: ${e.code}, message: ${e.message}`);
    }
  }

  // 监听注册必须在aboutToAppear中完成，注销必须在aboutToDisappear中完成
  aboutToDisappear(): void {
    try {
      if (this.screenDensityCallBack) {
        // display.off注销监听
        display.off('change', this.screenDensityCallBack);
        hilog.info(DOMAIN, TAG, 'Display change listener unregistered');
      }
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG,
        `Failed to unregister listener. Code: ${e.code}, message: ${e.message}`);
    }
  }

  build() {
    Stack() {
      ReadPageComponent({
        controller: this.readerComponentController,
        readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
          if (err) {
            hilog.error(DOMAIN, TAG,
              `ReadPageComponent error. Code: ${err.code}, message: ${err.message}`);
            return;
          }
          this.readerComponentController = data;
          hilog.info(DOMAIN, TAG, 'ReadPageComponent loaded successfully');
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}

@Entry
@Component
struct Index {
  @StorageLink('isDensityChange') isDensityChange: boolean = false;
  @State savedProgress: string = '';

  aboutToAppear(): void {
    AppStorage.setOrCreate('isDensityChange', false);
  }

  // 重新进入阅读页必须在上级页面的onPageShow生命周期中触发
  onPageShow(): void {
    hilog.info(DOMAIN, TAG, 'Index page showed. isDensityChange = ' + this.isDensityChange);

    if (this.isDensityChange) {
      hilog.info(DOMAIN, TAG, 'Density changed, re-entering reader page');
      this.jumper();
      // 跳转完成后重置状态
      AppStorage.setOrCreate('isDensityChange', false);
    }
  }

  private jumper(): void {
    this.getUIContext().getRouter().pushUrl({
      url: "pages/Reader",
      params: {
        savedProgress: this.savedProgress
      }
    })
      .then(() => {
        hilog.info(DOMAIN, TAG, 'Successfully pushed Reader page');
      })
      .catch((err: BusinessError) => {
        hilog.error(DOMAIN, TAG,
          `Failed to push Reader page. Code: ${err.code}, message: ${err.message}`);
      });
  }

  build() {
    Column() {
      Button('打开阅读器')
        .onClick(() => {
          this.jumper();
        })
        .width('80%')
        .height(50)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
