// 导入模块：pointer 提供鼠标光标控制能力，image 用于加载自定义光标图片
import { pointer } from '@kit.InputKit';
import { window } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceLogKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0xFF00;
const TAG = 'CustomCursor';

@Entry
@Component
struct CustomCursor {
  build() {
    RelativeContainer() {
      Button('设置自定义光标')
        .onClick(() => {
          this.setCustomCursor();
        })
        .margin({ bottom: 20 });

      Button('恢复默认光标')
        .onClick(() => {
          this.restoreDefaultCursor();
        });
    }
    .width('100%')
    .height('100%')
  }

  private setCustomCursor(): void {
    // 加载自定义光标图片资源
    this.getUIContext()?.getHostContext()?.resourceManager.getMediaContent(
      $r("app.media.custom_cursor").id,
      (error: BusinessError, svgFileData: Uint8Array) => {
        if (error) {
          hilog.error(DOMAIN, TAG, 'Failed to load cursor image: %{public}s',
            JSON.stringify(error));
          return;
        }

        // 创建图片源
        const svgBuffer: ArrayBuffer = svgFileData.buffer.slice(0);
        let svgImageSource: image.ImageSource = image.createImageSource(svgBuffer);
        
        // 解码图片（设置为48x48像素）
        let svgDecodingOptions: image.DecodingOptions = {
          desiredSize: { width: 48, height: 48 }
        };

        svgImageSource.createPixelMap(svgDecodingOptions).then((pixelMap) => {
          // 获取窗口ID
          window.getLastWindow(this.getUIContext().getHostContext(),
            (error: BusinessError, win: window.Window) => {
              if (error.code) {
                hilog.error(DOMAIN, TAG, 'Failed to obtain window: %{public}s',
                  JSON.stringify(error));
                return;
              }

              let windowId = win.getWindowProperties().id;
              if (windowId < 0) {
                hilog.error(DOMAIN, TAG, 'Invalid windowId: %{public}d', windowId);
                return;
              }

              // 设置自定义光标（焦点在图片中心 24, 24；自定义光标图片最大支持256x256像素）
              pointer.setCustomCursor(windowId, pixelMap, 24, 24).then(() => {
                hilog.info(DOMAIN, TAG, 'Custom cursor set successfully');
              }).catch((error: BusinessError) => {
                hilog.error(DOMAIN, TAG, 'Failed to set custom cursor: %{public}s',
                  JSON.stringify(error));
              });
            });
        }).catch((error: BusinessError) => {
          hilog.error(DOMAIN, TAG, 'Failed to create PixelMap: %{public}s',
            JSON.stringify(error));
        });
      });
  }

  private restoreDefaultCursor(): void {
    window.getLastWindow(this.getUIContext().getHostContext(),
      (error: BusinessError, windowClass: window.Window) => {
        if (error.code) {
          hilog.error(DOMAIN, TAG, 'Failed to obtain the top window: %{public}s',
            JSON.stringify(error));
          return;
        }

        let windowId = windowClass.getWindowProperties().id;
        if (windowId < 0) {
          hilog.error(DOMAIN, TAG, 'Invalid windowId: %{public}d', windowId);
          return;
        }

        try {
          // 设置鼠标光标样式为默认样式
          pointer.setPointerStyle(windowId, pointer.PointerStyle.DEFAULT).then(() => {
            hilog.info(DOMAIN, TAG, 'Restored to default cursor successfully');
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Failed to restore default cursor: %{public}s',
              JSON.stringify(error));
          });
        } catch (error) {
          hilog.error(DOMAIN, TAG, 'Exception when restoring default cursor: %{public}s',
            JSON.stringify(error, ["code", "message"]));
        }
      });
  }
}