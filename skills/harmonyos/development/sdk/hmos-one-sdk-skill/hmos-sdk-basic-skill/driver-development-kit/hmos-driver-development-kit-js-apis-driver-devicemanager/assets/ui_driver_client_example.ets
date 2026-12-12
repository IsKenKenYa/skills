import { hilog } from '@kit.PerformanceAnalysisKit';
import { deviceManager } from '@kit.DriverDevelopmentKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';

const REQUEST_CODE: number = 99;
const productId: number = 4258;
const vendorId: number = 4817;
const DOMAIN = 0x0000;

@Entry
@Component
struct Index {
  @State message: string = 'Hello';
  private remote: rpc.IRemoteObject | null = null;

  private async queryTargetDeviceId(): Promise<number> {
    try {
      // 查询扩展外设列表，传入总线类型USB
      const devices: deviceManager.Device[] = deviceManager.queryDevices(deviceManager.BusType.USB);
      
      if (devices.length === 0) {
        hilog.warn(DOMAIN, 'testTag', 'No USB devices found');
        return -1;
      }

      const index = devices.findIndex((item: deviceManager.Device) => {
        let usbDevice = item as deviceManager.USBDevice;
        hilog.info(DOMAIN, 'testTag', `Device found: productId=${usbDevice.productId}, vendorId=${usbDevice.vendorId}`);
        return usbDevice.productId === productId && usbDevice.vendorId === vendorId;
      });

      if (index < 0) {
        hilog.error(DOMAIN, 'testTag', 'Target device not found');
        return -1;
      }

      const deviceId = devices[index].deviceId;
      hilog.info(DOMAIN, 'testTag', `Target device found: deviceId=${deviceId}`);
      return deviceId;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, 'testTag', `queryDevices failed: code=${err.code}, message=${err.message}`);
      return -1;
    }
  }

  private async getDriverRemote(deviceId: number): Promise<rpc.IRemoteObject | null> {
    try {
      hilog.info(DOMAIN, 'testTag', `Binding device with deviceId=${deviceId}`);
      
      // 根据queryDevices返回的设备信息绑定设备，使用Promise异步回调，返回RemoteDeviceDriver对象（API 19+）
      const remoteDeviceDriver: deviceManager.RemoteDeviceDriver = await deviceManager.bindDriverWithDeviceId(
        deviceId,
        (err: BusinessError, id: number) => {
          if (err) {
            hilog.error(DOMAIN, 'testTag', `Device ${id} disconnected with error: ${err.message}`);
          } else {
            hilog.info(DOMAIN, 'testTag', `Device ${id} disconnected normally`);
          }
        }
      );

      hilog.info(DOMAIN, 'testTag', `Device bound successfully: deviceId=${remoteDeviceDriver.deviceId}`);
      return remoteDeviceDriver.remote;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, 'testTag', `bindDriverWithDeviceId failed: code=${err.code}, message=${err.message}`);
      return null;
    }
  }

  private async communicateWithRemote(): Promise<void> {
    try {
      hilog.info(DOMAIN, 'testTag', 'Starting communication with remote driver');

      const deviceId: number = await this.queryTargetDeviceId();
      if (deviceId < 0) {
        this.message = 'Device not found';
        hilog.error(DOMAIN, 'testTag', 'Cannot find target device');
        return;
      }

      this.remote = await this.getDriverRemote(deviceId);
      if (this.remote === null) {
        this.message = 'Bind failed';
        hilog.error(DOMAIN, 'testTag', 'Failed to get driver remote object');
        return;
      }

      const option = new rpc.MessageOption();
      const data = new rpc.MessageSequence();
      const reply = new rpc.MessageSequence();

      hilog.info(DOMAIN, 'testTag', `Sending message: ${this.message}`);
      data.writeString(this.message);

      // 通过IPC与驱动服务端通信，REQUEST_CODE为自定义通信Code
      await this.remote.sendMessageRequest(REQUEST_CODE, data, reply, option);
      
      const response = reply.readString();
      this.message = response;
      hilog.info(DOMAIN, 'testTag', `Received response: ${response}`);
    } catch (error) {
      const err = error as BusinessError;
      this.message = `Error: ${err.message}`;
      hilog.error(DOMAIN, 'testTag', `Communication failed: code=${err.code}, message=${err.message}`);
    }
  }

  private async cleanup(): Promise<void> {
    try {
      if (this.remote !== null) {
        const deviceId = await this.queryTargetDeviceId();
        if (deviceId > 0) {
          // 解绑设备（API 19+），API 18需使用unbindDevice
          await deviceManager.unbindDriverWithDeviceId(deviceId);
          hilog.info(DOMAIN, 'testTag', `Device unbound: deviceId=${deviceId}`);
        }
        this.remote = null;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, 'testTag', `Cleanup failed: code=${err.code}, message=${err.message}`);
    }
  }

  build() {
    Column() {
      Text('Driver Client UI')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(this.message)
        .fontSize(20)
        .margin({ bottom: 20 })
        .onClick(() => {
          this.communicateWithRemote();
        });

      Row() {
        Button('Connect & Communicate')
          .fontSize(16)
          .onClick(() => {
            this.communicateWithRemote();
          })
          .margin({ right: 10 });

        Button('Disconnect')
          .fontSize(16)
          .onClick(() => {
            this.cleanup();
          });
      }
      .margin({ top: 20 });

      Text('Device Info:')
        .fontSize(16)
        .margin({ top: 30 });

      Text(`Product ID: ${productId}`)
        .fontSize(14)
        .margin({ top: 10 });

      Text(`Vendor ID: ${vendorId}`)
        .fontSize(14)
        .margin({ top: 10 });

      Text(`Request Code: ${REQUEST_CODE}`)
        .fontSize(14)
        .margin({ top: 10 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}