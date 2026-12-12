import { dataTransfer, remoteDevice, constant } from '@kit.NearLinkKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 星闪数传示例（ArkTS 编译约束适配版，实测 HarmonyOS 6.1.1 / API 24 可编译）。
 *
 * 关键适配点：
 * 1. ConnectionState / AcbState 枚举成员通过 `constant.` 命名空间访问，
 *    成员名分别为 STATE_CONNECTED / STATE_DISCONNECTED 与 ENCRYPTED；
 *    `dataTransfer.ConnectionState`、`remoteDevice.AcbState` 是类型别名，不能用于访问枚举成员。
 * 2. 不在 catch 中 `throw err as BusinessError`（arkts-limited-throw）；
 *    方法返回 Promise<boolean>，并通过 getLastError() 暴露最近一次错误。
 */

class NearLinkDataTransferExample {
  private serviceUuid: string = 'FFFFFFFF-FC70-11EA-B720-000078951234';
  private deviceAddress: string = '00:11:22:33:AA:FF';
  private remoteDev: remoteDevice.RemoteDevice | null = null;
  private isConnected: boolean = false;
  private negotiatedMtu: number = 512;
  private lastError: BusinessError | null = null;

  async init(): Promise<boolean> {
    console.info('========== NearLink Data Transfer Example Start ==========');
    try {
      // 创建远端设备实例
      this.remoteDev = remoteDevice.createRemoteDevice(this.deviceAddress);
      console.info('Remote device created: ' + this.deviceAddress);
      return true;
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('createRemoteDevice failed, code=' + this.lastError.code);
      return false;
    }
  }

  async startPairingAndEncrypt(): Promise<boolean> {
    if (!this.remoteDev) {
      console.error('Remote device not initialized');
      return false;
    }
    try {
      console.info('========== Start Pairing Process ==========');
      // 发起配对
      await this.remoteDev.startPairing();
      console.info('Pairing started successfully');
      // 查询配对状态
      const pairingState = this.remoteDev.getPairingState();
      console.info('Pairing state: ' + pairingState);
      const acbState = this.remoteDev.getAcbState();
      console.info('ACB state: ' + acbState);
      // ENCRYPTED状态表示链路已加密（AcbState 枚举成员：DISCONNECTED=0、CONNECTED=1、ENCRYPTED=2）
      if (acbState === constant.AcbState.ENCRYPTED) {
        console.info('Link is encrypted, ready for secure data transfer');
        return true;
      }
      console.warn('Link is not encrypted, data transfer will be unencrypted');
      return false;
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('startPairing failed, code=' + this.lastError.code);
      return false;
    }
  }

  registerPort(): boolean {
    try {
      console.info('========== Register Port ==========');
      // 注册端口通道
      dataTransfer.createPort(this.serviceUuid);
      console.info('Port registered successfully, UUID: ' + this.serviceUuid);
      return true;
    } catch (err) {
      const error = err as BusinessError;
      if (error.code === 1009700020) {
        console.warn('UUID already registered, destroying and re-registering');
        try {
          // 销毁已注册的端口
          dataTransfer.destroyPort(this.serviceUuid);
          // 重新注册
          dataTransfer.createPort(this.serviceUuid);
          console.info('Port re-registered successfully');
          return true;
        } catch (err2) {
          this.lastError = err2 as BusinessError;
          return false;
        }
      }
      this.lastError = error;
      console.error('createPort failed, code=' + error.code);
      return false;
    }
  }

  subscribeEvents(): boolean {
    try {
      console.info('========== Subscribe Events ==========');
      const onConnectionStateChanged = (data: dataTransfer.ConnectionResult) => {
        console.info('Connection state changed: ' + JSON.stringify(data));
        if (data.state === constant.ConnectionState.STATE_CONNECTED) {
          console.info('Connected to device: ' + data.address);
          this.isConnected = true;
          this.negotiatedMtu = data.mtu;
          console.info('Negotiated MTU: ' + data.mtu + ' bytes');
        } else if (data.state === constant.ConnectionState.STATE_DISCONNECTED) {
          console.info('Disconnected from device: ' + data.address);
          this.isConnected = false;
        }
      };
      dataTransfer.on('connectionStateChanged', onConnectionStateChanged);
      console.info('Subscribed connectionStateChanged event');

      const onReadData = (data: dataTransfer.DataParams) => {
        console.info('Received data from: ' + data.address);
        const receivedData = new Uint8Array(data.data);
        console.info('Data length: ' + receivedData.length + ' bytes');
      };
      dataTransfer.on('readData', onReadData);
      console.info('Subscribed readData event');
      return true;
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('subscribeEvents failed, code=' + this.lastError.code);
      return false;
    }
  }

  async connectRemoteDevice(): Promise<boolean> {
    try {
      console.info('========== Connect to Remote Device ==========');
      // 构造端口通道建立参数
      const connectionParams: dataTransfer.ConnectionParams = {
        address: this.deviceAddress, // 扫描获取到的远端设备地址
        uuid: this.serviceUuid, // 星闪服务UUID，需与注册端口时UUID相同
        mtu: 1024 // 期望发送数据包的字节大小（可选），范围[0, 65535]，默认512
      };
      await dataTransfer.connect(connectionParams);
      console.info('Connect initiated, waiting for connection state callback');
      return true;
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('connect failed, code=' + this.lastError.code);
      return false;
    }
  }

  async sendData(dataToSend: Uint8Array): Promise<boolean> {
    if (!this.isConnected) {
      console.error('Not connected, cannot send data');
      return false;
    }
    if (dataToSend.length > this.negotiatedMtu) {
      console.error('Data size exceeds negotiated MTU: ' + dataToSend.length + ' > ' + this.negotiatedMtu);
      return false;
    }
    try {
      console.info('========== Send Data ==========');
      // 构造发送数据参数
      const dataParams: dataTransfer.DataParams = {
        address: this.deviceAddress, // 星闪远端设备地址
        uuid: this.serviceUuid, // 星闪服务UUID，需与注册端口时UUID相同
        data: dataToSend.buffer // 星闪设备间传输的数据
      };
      await dataTransfer.writeData(dataParams);
      console.info('Data sent successfully, size: ' + dataToSend.length + ' bytes');
      return true;
    } catch (err) {
      const error = err as BusinessError;
      if (error.code === 1009700023) {
        // 降低发送频率，等待拥塞解除
        console.warn('Data write congested, need to slow down');
      } else {
        this.lastError = error;
        console.error('writeData failed, code=' + error.code);
      }
      return false;
    }
  }

  checkConnectionState(): constant.ConnectionState {
    try {
      console.info('========== Check Connection State ==========');
      // 查询连接状态
      const stateParams: dataTransfer.ConnectionStateParams = {
        address: this.deviceAddress,
        uuid: this.serviceUuid
      };
      return dataTransfer.getConnectionState(stateParams);
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('getConnectionState failed, code=' + this.lastError.code);
      return constant.ConnectionState.STATE_DISCONNECTED;
    }
  }

  async disconnectAndCleanup(): Promise<boolean> {
    let ok = true;
    try {
      console.info('========== Disconnect and Cleanup ==========');
      if (this.isConnected) {
        // 断开连接
        const disconnectParams: dataTransfer.ConnectionParams = {
          address: this.deviceAddress,
          uuid: this.serviceUuid
        };
        await dataTransfer.disconnect(disconnectParams);
        console.info('Disconnected successfully');
        this.isConnected = false;
      }
      // 取消订阅事件
      dataTransfer.off('connectionStateChanged');
      console.info('Unsubscribed connectionStateChanged event');
      dataTransfer.off('readData');
      console.info('Unsubscribed readData event');
      // 销毁端口通道
      dataTransfer.destroyPort(this.serviceUuid);
      console.info('Port destroyed successfully');
    } catch (err) {
      this.lastError = err as BusinessError;
      console.error('disconnectAndCleanup failed, code=' + this.lastError.code);
      ok = false;
    }
    console.info('========== NearLink Data Transfer Example End ==========');
    return ok;
  }

  getLastError(): BusinessError | null {
    return this.lastError;
  }

  isConnectedNow(): boolean {
    return this.isConnected;
  }

  getNegotiatedMtu(): number {
    return this.negotiatedMtu;
  }
}

export { NearLinkDataTransferExample };
