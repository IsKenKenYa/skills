// 导入模块：inputDevice 提供输入设备管理能力
import { inputDevice } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = 'KeyboardDetection';

@Entry
@Component
struct KeyboardDetectionDemo {
  @State isPhysicalKeyboardExist: boolean = false;
  @State showVirtualKeyboard: boolean = true;
  @State message: string = '';
  keyboards: Map<number, inputDevice.KeyboardType> = new Map();
  callback?: (data: inputDevice.DeviceListener) => void;

  aboutToAppear() {
    this.checkInitialKeyboardStatus();
  }

  aboutToDisappear() {
    if (this.callback) {
      try {
        inputDevice.off("change", this.callback);
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'Disable monitoring failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
      }
    }
  }

  build() {
    RelativeContainer() {
      Column({ space: 15 }) {
        Text('Virtual Keyboard Detection Demo')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 30 })

        Divider().width('80%')

        Row({ space: 10 }) {
          Text('Physical Keyboard:')
            .fontSize(16)
          Text(this.isPhysicalKeyboardExist ? '✓ Connected' : '✗ Disconnected')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.isPhysicalKeyboardExist ? Color.Green : Color.Red)
        }
        .width('80%')
        .justifyContent(FlexAlign.SpaceBetween)

        Row({ space: 10 }) {
          Text('Virtual Keyboard:')
            .fontSize(16)
          Text(this.showVirtualKeyboard ? 'Will Show' : 'Will Not Show')
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.showVirtualKeyboard ? Color.Blue : Color.Gray)
        }
        .width('80%')
        .justifyContent(FlexAlign.SpaceBetween)

        Divider().width('80%')

        Text(this.message)
          .fontSize(14)
          .fontColor(Color.Gray)
          .maxLines(3)
          .width('80%')

        TextInput({ placeholder: 'Type here to test keyboard...' })
          .width('80%')
          .height(50)
          .margin({ top: 20 })
          .onClick(() => {
            if (this.isPhysicalKeyboardExist) {
              this.message = 'Physical keyboard detected, virtual keyboard will not auto-show';
            } else {
              this.message = 'No physical keyboard, virtual keyboard may show';
            }
          })

        Row({ space: 10 }) {
          Button('Start Auto-Detection')
            .onClick(() => {
              this.startAutoDetection();
            })

          Button('Stop Auto-Detection')
            .onClick(() => {
              this.stopAutoDetection();
            })
        }
        .width('80%')
        .justifyContent(FlexAlign.SpaceEvenly)
        .margin({ top: 20 })

        Button('Manual Check')
          .width('80%')
          .onClick(() => {
            this.checkKeyboardManually();
          })
          .margin({ top: 10 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
  }

  checkInitialKeyboardStatus() {
    try {
      // 获取输入设备列表，遍历判断是否有物理键盘连接
      inputDevice.getDeviceList().then((ids: Array<number>) => {
        for (let i = 0; i < ids.length; ++i) {
          inputDevice.getKeyboardType(ids[i]).then((type: number) => {
            if (type === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
              this.isPhysicalKeyboardExist = true;
              this.showVirtualKeyboard = false;
              this.keyboards.set(ids[i], type);
              hilog.info(DOMAIN, TAG, 'Initial check: Physical keyboard connected');
            }
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Get keyboard type failed: %{public}s', 
              JSON.stringify(error, ["code", "message"]));
          });
        }
        this.updateVirtualKeyboardState();
      }).catch((error: BusinessError) => {
        hilog.error(DOMAIN, TAG, 'Get device list failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Check initial status failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
    }
  }

  startAutoDetection() {
    try {
      this.callback = (data: inputDevice.DeviceListener) => {
        hilog.info(DOMAIN, TAG, 'Device event: %{public}s', JSON.stringify(data));
        
        if (data.type === 'add') {
          inputDevice.getKeyboardType(data.deviceId).then((type: number) => {
            if (type === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
              this.isPhysicalKeyboardExist = true;
              this.keyboards.set(data.deviceId, type);
              this.updateVirtualKeyboardState();
              this.message = `Physical keyboard inserted - Virtual keyboard disabled`;
              hilog.info(DOMAIN, TAG, 'Physical keyboard inserted');
            }
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Get keyboard type failed: %{public}s', 
              JSON.stringify(error, ["code", "message"]));
          });
        }
        
        if (data.type === 'remove') {
          if (this.keyboards.get(data.deviceId) === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
            this.isPhysicalKeyboardExist = false;
            this.keyboards.delete(data.deviceId);
            this.updateVirtualKeyboardState();
            this.message = `Physical keyboard removed - Virtual keyboard enabled`;
            hilog.info(DOMAIN, TAG, 'Physical keyboard removed');
          }
        }
      };

      // 监听输入设备的热插拔事件
      inputDevice.on("change", this.callback);
      this.message = 'Auto-detection started';
      hilog.info(DOMAIN, TAG, 'Auto-detection enabled');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Start auto-detection failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.message = `Failed: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  stopAutoDetection() {
    try {
      // 取消监听输入设备的热插拔事件
      if (this.callback) {
        inputDevice.off("change", this.callback);
        this.callback = undefined;
      } else {
        inputDevice.off("change");
      }
      this.message = 'Auto-detection stopped';
      hilog.info(DOMAIN, TAG, 'Auto-detection disabled');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Stop auto-detection failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.message = `Failed: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  checkKeyboardManually() {
    this.keyboards.clear();
    this.isPhysicalKeyboardExist = false;
    
    try {
      inputDevice.getDeviceList().then((ids: Array<number>) => {
        this.message = `Checking ${ids.length} devices...`;
        
        for (let i = 0; i < ids.length; ++i) {
          inputDevice.getKeyboardType(ids[i]).then((type: number) => {
            if (type === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
              this.isPhysicalKeyboardExist = true;
              this.keyboards.set(ids[i], type);
            }
            this.updateVirtualKeyboardState();
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Get keyboard type failed: %{public}s', 
              JSON.stringify(error, ["code", "message"]));
          });
        }
        
        setTimeout(() => {
          if (this.isPhysicalKeyboardExist) {
            this.message = `Physical keyboard detected (${this.keyboards.size} device(s))`;
          } else {
            this.message = 'No physical keyboard detected';
          }
          this.updateVirtualKeyboardState();
        }, 1000);
      }).catch((error: BusinessError) => {
        hilog.error(DOMAIN, TAG, 'Get device list failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
        this.message = `Failed: ${error.message}`;
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Manual check failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.message = `Failed: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  updateVirtualKeyboardState() {
    this.showVirtualKeyboard = !this.isPhysicalKeyboardExist;
    hilog.info(DOMAIN, TAG, 'Virtual keyboard state: %{public}s', 
      this.showVirtualKeyboard ? 'enabled' : 'disabled');
  }
}