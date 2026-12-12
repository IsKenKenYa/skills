import { productViewManager } from '@kit.AppGalleryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import type { common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG: string = 'LoadProduct';
const DOMAIN: number = 0x0001;

@Entry
@Component
struct LoadProductExample {
  @State message: string = '拉起应用市场详情页';

  build() {
    Row() {
      Column() {
        Button(this.message)
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .onClick(() => {
            this.loadProductPage();
          })
          .width('100%')
      }
      .height('100%')
    }
  }

  // 加载应用详情页面
  private loadProductPage(): void {
    try {
      const uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;

      const wantParam: Want = {
        parameters: {
          // 必填，此处填入要加载的应用包名
          bundleName: 'com.huawei.hmsapp.books'
        }
      };

      const callback: productViewManager.ProductViewCallback = {
        onError: (error: BusinessError) => {
          hilog.error(DOMAIN, TAG, 
            `loadProduct onError.code is ${error.code}, message is ${error.message}`);
          this.handleError(error.code);
        },
        // 当应用详情页成功打开时回调
        onAppear: () => {
          hilog.info(DOMAIN, TAG, `loadProduct onAppear.`);
        },
        // 当应用详情页关闭时回调
        onDisappear: () => {
          hilog.info(DOMAIN, TAG, `loadProduct onDisappear.`);
        }
      };

      // 加载应用详情页面接口
      productViewManager.loadProduct(uiContext, wantParam, callback);
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `loadProduct failed.code is ${error.code}, message is ${error.message}`);
    }
  }

  private handleError(errorCode: number): void {
    switch (errorCode) {
      // 参数错误
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter error. Please check bundleName parameter.');
        break;
      // 拉起/切前台失败
      case 1011:
        hilog.error(DOMAIN, TAG, 'Failed to launch or switch to foreground.');
        break;
      // 切后台失败
      case 1012:
        hilog.error(DOMAIN, TAG, 'Failed to switch to background.');
        break;
      // 销毁失败
      case 1013:
        hilog.error(DOMAIN, TAG, 'Failed to destroy.');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: code ${errorCode}`);
    }
  }
}