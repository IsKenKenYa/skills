// 导入模块：pointer 提供鼠标光标控制能力
import { pointer } from '@kit.InputKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceLogKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0xFF00;
const TAG = 'QueryPointerStatus';

@Entry
@Component
struct QueryPointerStatus {
  @State visibleStatus: string = 'Unknown';
  @State currentStyle: string = 'Unknown';

  build() {
    RelativeContainer() {
      Column() {
        Text(`光标可见性: ${this.visibleStatus}`)
          .fontSize(16)
          .margin({ bottom: 10 });

        Text(`光标样式: ${this.currentStyle}`)
          .fontSize(16)
          .margin({ bottom: 20 });

        Button('查询光标可见性（同步）')
          .onClick(() => {
            this.queryVisibleSync();
          })
          .margin({ bottom: 10 });

        Button('查询光标可见性（异步）')
          .onClick(() => {
            this.queryVisibleAsync();
          })
          .margin({ bottom: 10 });

        Button('查询光标样式（同步）')
          .onClick(() => {
            this.queryStyleSync();
          })
          .margin({ bottom: 10 });

        Button('查询光标样式（异步）')
          .onClick(() => {
            this.queryStyleAsync();
          });
      }
    }
    .width('100%')
    .height('100%')
  }

  private queryVisibleSync(): void {
    try {
      // 使用同步接口获取鼠标光标显示或隐藏状态
      let visible: boolean = pointer.isPointerVisibleSync();
      this.visibleStatus = visible ? '显示' : '隐藏';
      hilog.info(DOMAIN, TAG, `Pointer visible (sync): ${visible}`);
    } catch (error) {
      this.visibleStatus = '查询失败';
      hilog.error(DOMAIN, TAG, 'Failed to query pointer visible (sync): %{public}s',
        JSON.stringify(error, ["code", "message"]));
    }
  }

  private queryVisibleAsync(): void {
    // 使用异步接口获取鼠标光标显示或隐藏状态
    pointer.isPointerVisible().then((visible: boolean) => {
      this.visibleStatus = visible ? '显示' : '隐藏';
      hilog.info(DOMAIN, TAG, `Pointer visible (async): ${visible}`);
    }).catch((error: BusinessError) => {
      this.visibleStatus = '查询失败';
      hilog.error(DOMAIN, TAG, 'Failed to query pointer visible (async): %{public}s',
        JSON.stringify(error));
    });
  }

  private queryStyleSync(): void {
    window.getLastWindow(this.getUIContext().getHostContext(),
      (error: BusinessError, win: window.Window) => {
        if (error.code) {
          this.currentStyle = '查询失败';
          hilog.error(DOMAIN, TAG, 'Failed to obtain window: %{public}s',
            JSON.stringify(error));
          return;
        }

        let windowId = win.getWindowProperties().id;

        try {
          // 使用同步接口查询鼠标光标样式
          let style: pointer.PointerStyle = pointer.getPointerStyleSync(windowId);
          this.currentStyle = this.getStyleName(style);
          hilog.info(DOMAIN, TAG, `Pointer style (sync): ${style} (${this.currentStyle})`);
        } catch (error) {
          this.currentStyle = '查询失败';
          hilog.error(DOMAIN, TAG, 'Failed to query pointer style (sync): %{public}s',
            JSON.stringify(error, ["code", "message"]));
        }
      });
  }

  private queryStyleAsync(): void {
    window.getLastWindow(this.getUIContext().getHostContext(),
      (error: BusinessError, win: window.Window) => {
        if (error.code) {
          this.currentStyle = '查询失败';
          hilog.error(DOMAIN, TAG, 'Failed to obtain window: %{public}s',
            JSON.stringify(error));
          return;
        }

        let windowId = win.getWindowProperties().id;

        // 使用异步接口查询鼠标光标样式
        pointer.getPointerStyle(windowId).then((style: pointer.PointerStyle) => {
          this.currentStyle = this.getStyleName(style);
          hilog.info(DOMAIN, TAG, `Pointer style (async): ${style} (${this.currentStyle})`);
        }).catch((error: BusinessError) => {
          this.currentStyle = '查询失败';
          hilog.error(DOMAIN, TAG, 'Failed to query pointer style (async): %{public}s',
            JSON.stringify(error));
        });
      });
  }

  private getStyleName(style: pointer.PointerStyle): string {
    const styleNames: Record<number, string> = {
      0: 'DEFAULT',
      1: 'EAST',
      2: 'WEST',
      3: 'SOUTH',
      4: 'NORTH',
      13: 'CROSS',
      16: 'COLOR_SUCKER',
      19: 'HAND_POINTING',
      21: 'MOVE',
      26: 'TEXT_CURSOR'
    };
    return styleNames[style] || `Unknown(${style})`;
  }
}