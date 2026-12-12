/**
 * 客户端绑定驱动示例代码
 * 功能：演示如何通过deviceManager绑定驱动并进行IPC通信
 */

import { deviceManager } from '@kit.DriverDevelopmentKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 常量定义
const REQUEST_CODE = 99; // 与驱动端约定的请求码
const LOG_TAG = 'ClientBindDemo';
const LOG_DOMAIN = 0xFF01;

/**
 * 驱动客户端类
 * 提供设备查询、驱动绑定、IPC通信等功能
 */
class DriverClient {
  private deviceId: number = 0;
  private remoteDriver: deviceManager.RemoteDeviceDriver | null = null;
  private isConnected: boolean = false;

  /**
   * 查询可用设备
   * @param busType 设备总线类型（可选）
   * @returns 设备列表
   */
  async queryDevices(busType?: number): Promise<Array<deviceManager.Device>> {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Querying available devices...');

      let devices: Array<deviceManager.Device>;
      if (busType !== undefined) {
        devices = deviceManager.queryDevices(busType);
        hilog.info(LOG_DOMAIN, LOG_TAG, `Found ${devices.length} devices for bus type ${busType}`);
      } else {
        devices = deviceManager.queryDevices();
        hilog.info(LOG_DOMAIN, LOG_TAG, `Found ${devices.length} devices for all bus types`);
      }

      // 打印设备信息
      for (let i = 0; i < devices.length; i++) {
        let device = devices[i];
        hilog.info(LOG_DOMAIN, LOG_TAG, `Device ${i}: ID=${device.deviceId}, BusType=${device.busType}, Desc=${device.description}`);
        
        // 如果是USB设备，打印详细信息
        if (device.busType === deviceManager.BusType.USB) {
          let usbDevice = device as deviceManager.USBDevice;
          hilog.info(LOG_DOMAIN, LOG_TAG, `  USB Device: VendorID=${usbDevice.vendorId}, ProductID=${usbDevice.productId}`);
        }
      }

      return devices;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to query devices: ${e.code}, ${e.message}`);
      throw error;
    }
  }

  /**
   * 绑定驱动
   * @param deviceId 设备ID（可通过queryDevices获取）
   * @returns 绑定是否成功
   */
  async bindDriver(deviceId: number): Promise<boolean> {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `Binding driver for device ${deviceId}...`);
      this.deviceId = deviceId;

      // 使用Promise方式绑定驱动
      let remoteDriverPromise = deviceManager.bindDriverWithDeviceId(
        deviceId,
        (error: BusinessError, data: number) => {
          // 设备断开连接时的回调
          if (error) {
            hilog.error(LOG_DOMAIN, LOG_TAG, `Device disconnected unexpectedly: ${error.code}, ${error.message}`);
            this.isConnected = false;
            this.remoteDriver = null;
          } else {
            hilog.info(LOG_DOMAIN, LOG_TAG, `Device ${data} disconnected normally`);
            this.isConnected = false;
            this.remoteDriver = null;
          }
        }
      );

      // 等待绑定完成
      this.remoteDriver = await remoteDriverPromise;
      this.isConnected = true;

      hilog.info(LOG_DOMAIN, LOG_TAG, `Driver bound successfully, deviceId: ${this.remoteDriver.deviceId}`);
      hilog.info(LOG_DOMAIN, LOG_TAG, `Remote object descriptor: ${this.remoteDriver.remote ? this.remoteDriver.remote.getDescriptor() : 'null'}`);

      return true;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to bind driver: ${e.code}, ${e.message}`);
      
      // 根据错误码提供解决建议
      if (e.code === 201) {
        hilog.error(LOG_DOMAIN, LOG_TAG, 'Permission denied. Check ohos.permission.ACCESS_DDK_DRIVERS permission.');
      } else if (e.code === 26300002) {
        hilog.error(LOG_DOMAIN, LOG_TAG, 'Driver service does not allow client binding. Check ACCESS_DDK_ALLOWED metadata.');
      }
      
      this.isConnected = false;
      this.remoteDriver = null;
      return false;
    }
  }

  /**
   * 发送IPC消息并接收响应
   * @param message 发送的消息内容
   * @returns 接收到的响应内容
   */
  async sendIPCMessage(message: string): Promise<string> {
    try {
      if (!this.isConnected || !this.remoteDriver || !this.remoteDriver.remote) {
        hilog.error(LOG_DOMAIN, LOG_TAG, 'Driver not connected. Please bind driver first.');
        throw new Error('Driver not connected');
      }

      hilog.info(LOG_DOMAIN, LOG_TAG, `Sending IPC message: ${message}`);

      // 创建MessageSequence用于发送和接收数据
      let data = rpc.MessageSequence.create();
      let reply = rpc.MessageSequence.create();
      let option = new rpc.MessageOption();

      // 写入要发送的数据
      data.writeString(message);
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Data written to MessageSequence');

      // 发送请求
      let result = await this.remoteDriver.remote.sendMessageRequest(REQUEST_CODE, data, reply, option);
      
      if (result) {
        // 读取响应数据
        let responseData = reply.readString();
        hilog.info(LOG_DOMAIN, LOG_TAG, `Received response: ${responseData}`);
        
        // 释放MessageSequence资源
        data.reclaim();
        reply.reclaim();
        
        return responseData;
      } else {
        hilog.error(LOG_DOMAIN, LOG_TAG, 'IPC request failed, driver returned false');
        data.reclaim();
        reply.reclaim();
        throw new Error('IPC request failed');
      }
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `IPC communication error: ${e.code}, ${e.message}`);
      throw error;
    }
  }

  /**
   * 解绑驱动
   * @returns 解绑是否成功
   */
  async unbindDriver(): Promise<boolean> {
    try {
      if (!this.isConnected || this.deviceId === 0) {
        hilog.warn(LOG_DOMAIN, LOG_TAG, 'Driver not connected, no need to unbind');
        return true;
      }

      hilog.info(LOG_DOMAIN, LOG_TAG, `Unbinding driver for device ${this.deviceId}...`);

      // 使用Promise方式解绑驱动
      let unboundDeviceId = await deviceManager.unbindDriverWithDeviceId(this.deviceId);
      
      hilog.info(LOG_DOMAIN, LOG_TAG, `Driver unbound successfully, deviceId: ${unboundDeviceId}`);

      // 清理状态
      this.isConnected = false;
      this.remoteDriver = null;
      this.deviceId = 0;

      return true;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(LOG_DOMAIN, LOG_TAG, `Failed to unbind driver: ${e.code}, ${e.message}`);
      
      if (e.code === 26300003) {
        hilog.warn(LOG_DOMAIN, LOG_TAG, 'No binding relationship found, driver may have been unbound already');
        // 清理状态
        this.isConnected = false;
        this.remoteDriver = null;
        this.deviceId = 0;
        return true;
      }
      
      return false;
    }
  }

  /**
   * 检查驱动连接状态
   * @returns 是否已连接
   */
  isConnectedToDriver(): boolean {
    return this.isConnected;
  }

  /**
   * 获取设备ID
   * @returns 设备ID
   */
  getDeviceId(): number {
    return this.deviceId;
  }
}

/**
 * 使用示例：完整的驱动绑定和IPC通信流程
 */
async function driverClientDemo(): Promise<void> {
  let client = new DriverClient();

  try {
    hilog.info(LOG_DOMAIN, LOG_TAG, '=== Starting Driver Client Demo ===');

    // 步骤1：查询可用设备
    hilog.info(LOG_DOMAIN, LOG_TAG, 'Step 1: Querying devices...');
    let devices = await client.queryDevices(deviceManager.BusType.USB);
    
    if (devices.length === 0) {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'No devices found, demo cannot proceed');
      return;
    }

    // 步骤2：绑定驱动
    hilog.info(LOG_DOMAIN, LOG_TAG, 'Step 2: Binding driver...');
    let bindSuccess = await client.bindDriver(devices[0].deviceId);
    
    if (!bindSuccess) {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'Failed to bind driver, demo cannot proceed');
      return;
    }

    // 步骤3：发送IPC消息
    hilog.info(LOG_DOMAIN, LOG_TAG, 'Step 3: Sending IPC message...');
    let testMessage = 'Hello';
    let response = await client.sendIPCMessage(testMessage);
    hilog.info(LOG_DOMAIN, LOG_TAG, `IPC test result: Sent "${testMessage}", Received "${response}"`);

    // 验证结果（期望收到 "Hello World"）
    if (response === 'Hello World') {
      hilog.info(LOG_DOMAIN, LOG_TAG, 'IPC communication test passed!');
    } else {
      hilog.warn(LOG_DOMAIN, LOG_TAG, `Unexpected response: ${response}`);
    }

    // 步骤4：解绑驱动
    hilog.info(LOG_DOMAIN, LOG_TAG, 'Step 4: Unbinding driver...');
    let unbindSuccess = await client.unbindDriver();
    
    if (unbindSuccess) {
      hilog.info(LOG_DOMAIN, LOG_TAG, 'Driver client demo completed successfully!');
    } else {
      hilog.error(LOG_DOMAIN, LOG_TAG, 'Failed to unbind driver, demo incomplete');
    }

  } catch (error) {
    let e: BusinessError = error as BusinessError;
    hilog.error(LOG_DOMAIN, LOG_TAG, `Demo failed with error: ${e.code}, ${e.message}`);
    
    // 尝试清理资源
    if (client.isConnectedToDriver()) {
      await client.unbindDriver();
    }
  }
}

// 导出示例类和函数
export { DriverClient, driverClientDemo };