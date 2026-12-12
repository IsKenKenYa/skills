// 导入模块：inputDevice 提供输入设备管理能力
import { inputDevice } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = 'InputDevice';

@Entry
@Component
struct InputDeviceExample {
  @State isPhysicalKeyboardExist: boolean = false;
  @State message: string = "Click to start monitoring device hot-plug events";
  @State deviceList: string = "";
  keyboards: Map<number, inputDevice.KeyboardType> = new Map();
  callback?: (data: inputDevice.DeviceListener) => void;

  aboutToDisappear() {
    if (this.callback) {
      try {
        inputDevice.off("change", this.callback);
        hilog.info(DOMAIN, TAG, 'Device monitoring disabled');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'Disable monitoring failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
      }
    }
  }

  build() {
    RelativeContainer() {
      Column({ space: 10 }) {
        Text('Input Device Monitoring Demo')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20 })

        Text(`Physical Keyboard Status: ${this.isPhysicalKeyboardExist ? 'Connected' : 'Disconnected'}`)
          .fontSize(18)
          .margin({ top: 10 })

        Text(this.message)
          .fontSize(16)
          .margin({ top: 10 })

        Text(this.deviceList)
          .fontSize(14)
          .margin({ top: 10 })
          .maxLines(5)

        Button('Start Monitoring')
          .width('80%')
          .onClick(() => {
            this.startMonitoring();
          })
          .margin({ top: 20 })

        Button('Stop Monitoring')
          .width('80%')
          .onClick(() => {
            this.stopMonitoring();
          })
          .margin({ top: 10 })

        Button('Get Device List')
          .width('80%')
          .onClick(() => {
            this.getDeviceListInfo();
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

  startMonitoring() {
    try {
      this.callback = (data: inputDevice.DeviceListener) => {
        hilog.info(DOMAIN, TAG, 'Device event: %{public}s', JSON.stringify(data));
        
        if (data.type === 'add') {
          inputDevice.getKeyboardType(data.deviceId).then((type: number) => {
            hilog.info(DOMAIN, TAG, 'Keyboard type: %{public}d', type);
            if (type === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
              this.isPhysicalKeyboardExist = true;
              this.keyboards.set(data.deviceId, type);
              this.message = `Physical keyboard inserted (ID: ${data.deviceId})`;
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
            this.message = `Physical keyboard removed (ID: ${data.deviceId})`;
          }
        }
      };

      // 监听输入设备的热插拔事件
      inputDevice.on("change", this.callback);

      // 监听热插拔前建议先查询当前设备列表以获取初始状态
      inputDevice.getDeviceList().then((ids: Array<number>) => {
        hilog.info(DOMAIN, TAG, 'Initial device list: %{public}s', JSON.stringify(ids));
        for (let i = 0; i < ids.length; ++i) {
          inputDevice.getKeyboardType(ids[i]).then((type: number) => {
            if (type === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
              this.isPhysicalKeyboardExist = true;
              this.keyboards.set(ids[i], type);
              hilog.info(DOMAIN, TAG, 'Physical keyboard already connected (ID: %{public}d)', ids[i]);
            }
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Get keyboard type failed: %{public}s', 
              JSON.stringify(error, ["code", "message"]));
          });
        }
        this.message = "Monitoring started successfully";
      }).catch((error: BusinessError) => {
        hilog.error(DOMAIN, TAG, 'Get device list failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
        this.message = `Failed to start monitoring: ${error.message}`;
      });

    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Start monitoring failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.message = `Failed to start monitoring: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  stopMonitoring() {
    try {
      // 取消监听输入设备的热插拔事件
      if (this.callback) {
        inputDevice.off("change", this.callback);
        this.callback = undefined;
      } else {
        inputDevice.off("change");
      }
      this.message = "Monitoring stopped";
      hilog.info(DOMAIN, TAG, 'Device monitoring disabled');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Stop monitoring failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.message = `Failed to stop monitoring: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  getDeviceListInfo() {
    try {
      // 获取输入设备列表
      inputDevice.getDeviceList().then((ids: Array<number>) => {
        this.deviceList = `Device IDs: ${JSON.stringify(ids)}`;
        hilog.info(DOMAIN, TAG, 'Device list: %{public}s', JSON.stringify(ids));
        
        for (let i = 0; i < ids.length; ++i) {
          inputDevice.getKeyboardType(ids[i]).then((type: number) => {
            const typeName = this.getKeyboardTypeName(type);
            hilog.info(DOMAIN, TAG, 'Device %{public}d type: %{public}s', ids[i], typeName);
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Get keyboard type failed: %{public}s', 
              JSON.stringify(error, ["code", "message"]));
          });
        }
      }).catch((error: BusinessError) => {
        hilog.error(DOMAIN, TAG, 'Get device list failed: %{public}s', 
          JSON.stringify(error, ["code", "message"]));
        this.deviceList = `Failed: ${error.message}`;
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Get device list failed: %{public}s', 
        JSON.stringify(error, ["code", "message"]));
      this.deviceList = `Failed: ${JSON.stringify(error, ["code", "message"])}`;
    }
  }

  getKeyboardTypeName(type: number): string {
    switch (type) {
      case inputDevice.KeyboardType.NONE:
        return 'NONE';
      case inputDevice.KeyboardType.UNKNOWN:
        return 'UNKNOWN';
      case inputDevice.KeyboardType.ALPHABETIC_KEYBOARD:
        return 'ALPHABETIC_KEYBOARD (Physical Keyboard)';
      case inputDevice.KeyboardType.DIGITAL_KEYBOARD:
        return 'DIGITAL_KEYBOARD';
      case inputDevice.KeyboardType.HANDWRITING_PEN:
        return 'HANDWRITING_PEN';
      case inputDevice.KeyboardType.REMOTE_CONTROL:
        return 'REMOTE_CONTROL';
      default:
        return 'UNKNOWN_TYPE';
    }
  }
}