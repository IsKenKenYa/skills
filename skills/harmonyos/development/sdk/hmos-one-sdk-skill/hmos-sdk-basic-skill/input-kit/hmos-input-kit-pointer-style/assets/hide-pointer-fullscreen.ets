// 导入模块：pointer 提供鼠标光标控制能力
import { pointer } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceLogKit';

const DOMAIN = 0xFF00;
const TAG = 'HidePointerFullscreen';

@Entry
@Component
struct HidePointerFullscreen {
  private isFullscreen: boolean = false;

  build() {
    RelativeContainer() {
      Button('进入全屏播放')
        .onClick(() => {
          this.enterFullscreen();
        })
        .margin({ bottom: 20 });

      Button('退出全屏播放')
        .onClick(() => {
          this.exitFullscreen();
        });
    }
    .width('100%')
    .height('100%')
  }

  private enterFullscreen(): void {
    try {
      this.isFullscreen = true;
      
      // 设置全屏播放（此处省略全屏设置代码）
      
      // 隐藏鼠标光标（全屏观看视频时设置光标不可见以提升用户体验；该接口影响全局鼠标光标显示状态）
      pointer.setPointerVisible(false, (error: Error) => {
        if (error) {
          hilog.error(DOMAIN, TAG, `Failed to hide pointer: %{public}s`,
            JSON.stringify(error, ["code", "message"]));
          return;
        }
        hilog.info(DOMAIN, TAG, 'Pointer hidden successfully in fullscreen mode');
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Exception when hiding pointer: %{public}s`,
        JSON.stringify(error, ["code", "message"]));
    }
  }

  private exitFullscreen(): void {
    try {
      this.isFullscreen = false;
      
      // 退出全屏播放（此处省略退出全屏代码）
      
      // 显示鼠标光标（退出全屏后恢复；该接口影响全局鼠标光标显示状态）
      pointer.setPointerVisible(true, (error: Error) => {
        if (error) {
          hilog.error(DOMAIN, TAG, `Failed to show pointer: %{public}s`,
            JSON.stringify(error, ["code", "message"]));
          return;
        }
        hilog.info(DOMAIN, TAG, 'Pointer shown successfully after exiting fullscreen');
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Exception when showing pointer: %{public}s`,
        JSON.stringify(error, ["code", "message"]));
    }
  }
}