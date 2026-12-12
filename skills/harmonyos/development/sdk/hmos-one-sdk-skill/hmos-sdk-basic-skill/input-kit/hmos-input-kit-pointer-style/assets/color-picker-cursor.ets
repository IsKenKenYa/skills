// 导入模块：pointer 提供鼠标光标控制能力
import { pointer } from '@kit.InputKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceLogKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0xFF00;
const TAG = 'ColorPickerCursor';

@Entry
@Component
struct ColorPickerCursor {
  private isColorPickerActive: boolean = false;

  build() {
    RelativeContainer() {
      Button('启用取色器')
        .onClick(() => {
          this.enableColorPicker();
        })
        .margin({ bottom: 20 });

      Button('禁用取色器')
        .onClick(() => {
          this.disableColorPicker();
        });
    }
    .width('100%')
    .height('100%')
  }

  private enableColorPicker(): void {
    if (this.isColorPickerActive) {
      hilog.warn(DOMAIN, TAG, 'Color picker is already active');
      return;
    }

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
          // 设置鼠标光标样式为取色器样式（该接口影响指定窗口光标样式；共49种预定义样式）
          pointer.setPointerStyle(windowId, pointer.PointerStyle.COLOR_SUCKER).then(() => {
            this.isColorPickerActive = true;
            hilog.info(DOMAIN, TAG, 'Color picker cursor enabled successfully');
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Failed to set color picker cursor: %{public}s',
              JSON.stringify(error));
          });
        } catch (error) {
          hilog.error(DOMAIN, TAG, 'Exception when setting color picker cursor: %{public}s',
            JSON.stringify(error, ["code", "message"]));
        }
      });
  }

  private disableColorPicker(): void {
    if (!this.isColorPickerActive) {
      hilog.warn(DOMAIN, TAG, 'Color picker is not active');
      return;
    }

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
          // 取色结束后，设置鼠标光标样式为默认样式
          pointer.setPointerStyle(windowId, pointer.PointerStyle.DEFAULT).then(() => {
            this.isColorPickerActive = false;
            hilog.info(DOMAIN, TAG, 'Color picker cursor disabled, restored to default');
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