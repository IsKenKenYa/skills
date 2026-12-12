import { abilityConnectionManager, distributedDeviceManager } from '@kit.DistributedServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'AbilityConnectionDeviceA';
const DOMAIN = 0x0000;

@Entry
@Component
struct Index {
  @State sessionId: number = -1;
  @State connectionState: string = 'disconnected';
  @State receivedMessage: string = '';
  private dmClass: distributedDeviceManager.DeviceManager | null = null;
  
  aboutToAppear() {
    this.initDeviceManager();
  }
  
  aboutToDisappear() {
    if (this.sessionId !== -1) {
      this.endCollaboration();
    }
  }
  
  initDeviceManager(): void {
    try {
      // 创建一个设备管理实例，作为分布式设备管理方法的调用入口，用于获取可信设备和本地设备的相关信息（createDeviceManager为系统API）
      this.dmClass = distributedDeviceManager.createDeviceManager('com.example.devicea');
      hilog.info(DOMAIN, TAG, 'DeviceManager initialized successfully');
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `createDeviceManager failed: code=${error.code}, message=${error.message}`);
    }
  }
  
  getRemoteDeviceId(): string | undefined {
    if (!this.dmClass) {
      hilog.error(DOMAIN, TAG, 'DeviceManager not initialized');
      return undefined;
    }
    
    try {
      // 同步获取所有可信设备列表，需要ohos.permission.DISTRIBUTED_DATASYNC权限
      const deviceList = this.dmClass.getAvailableDeviceListSync();
      if (!deviceList || deviceList.length === 0) {
        hilog.error(DOMAIN, TAG, 'No available devices found');
        return undefined;
      }
      
      hilog.info(DOMAIN, TAG, `Found ${deviceList.length} devices`);
      // 返回设备B的networkId作为协同接口的入参
      return deviceList[0].networkId;
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `getAvailableDeviceListSync failed: code=${error.code}, message=${error.message}`);
      return undefined;
    }
  }
  
  createAndConnectSession(): void {
    const deviceId = this.getRemoteDeviceId();
    if (!deviceId) {
      hilog.error(DOMAIN, TAG, 'Failed to get remote device ID');
      return;
    }
    
    // 定义peer信息：peerInfo必须包含deviceId、bundleName、moduleName、abilityName，serviceName可选（双端必须一致，最大长度256字符）
    const peerInfo: abilityConnectionManager.PeerInfo = {
      deviceId: deviceId,
      bundleName: 'com.example.deviceb',
      moduleName: 'entry',
      abilityName: 'EntryAbility',
      serviceName: 'collabTestService'
    };
    
    // 定义连接选项：needSendData为true表示需要传输数据；startOptions配置应用启动选项，START_IN_FOREGROUND表示将对端应用启动至前台
    const connectOptions: abilityConnectionManager.ConnectOptions = {
      needSendData: true,
      startOptions: abilityConnectionManager.StartOptionParams.START_IN_FOREGROUND,
      parameters: {
        'sourceDevice': 'deviceA',
        'collaborationType': 'cameraControl'
      }
    };
    
    const context = this.getUIContext().getHostContext();
    
    try {
      // 设备A作为连接发起方，主动调用createAbilityConnectionSession创建会话并获得sessionId（创建应用间的会话）
      this.sessionId = abilityConnectionManager.createAbilityConnectionSession(
        'collabTestService',
        context,
        peerInfo,
        connectOptions
      );
      
      hilog.info(DOMAIN, TAG, `Session created successfully, sessionId=${this.sessionId}`);
      this.registerEventListeners();
      
      // 调用connect启动ability会话连接，此时设备B上应用会被拉起；source侧进行ability的连接
      abilityConnectionManager.connect(this.sessionId).then((result) => {
        if (result.isConnected) {
          this.connectionState = 'connected';
          hilog.info(DOMAIN, TAG, 'Connection established successfully');
        } else {
          this.connectionState = 'failed';
          hilog.error(DOMAIN, TAG, 'Connection failed');
          if (result.errorCode) {
            hilog.error(DOMAIN, TAG, `Error code: ${result.errorCode}`);
          }
          if (result.reason) {
            hilog.error(DOMAIN, TAG, `Reason: ${result.reason}`);
          }
        }
      }).catch((err) => {
        this.connectionState = 'failed';
        const error = err as BusinessError;
        hilog.error(DOMAIN, TAG, `connect failed: code=${error.code}, message=${error.message}`);
      });
      
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `createAbilityConnectionSession failed: code=${error.code}, message=${error.message}`);
    }
  }
  
  // 在应用创建会话成功并获得sessionId后，调用on()方法进行对应事件的监听，通过回调通知监听者执行对应业务
  registerEventListeners(): void {
    if (this.sessionId === -1) {
      hilog.error(DOMAIN, TAG, 'Invalid sessionId for registering listeners');
      return;
    }
    
    abilityConnectionManager.on('connect', this.sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Connect event received, sessionId=${callbackInfo.sessionId}`);
      this.connectionState = 'connected';
    });
    
    abilityConnectionManager.on('disconnect', this.sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Disconnect event received, sessionId=${callbackInfo.sessionId}`);
      this.connectionState = 'disconnected';
      if (callbackInfo.reason) {
        hilog.info(DOMAIN, TAG, `Disconnect reason: ${callbackInfo.reason}`);
      }
    });
    
    abilityConnectionManager.on('receiveMessage', this.sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Message received, sessionId=${callbackInfo.sessionId}`);
      if (callbackInfo.msg) {
        this.receivedMessage = callbackInfo.msg;
        hilog.info(DOMAIN, TAG, `Received message: ${callbackInfo.msg}`);
      }
    });
    
    abilityConnectionManager.on('receiveData', this.sessionId, (callbackInfo) => {
      hilog.info(DOMAIN, TAG, `Data received, sessionId=${callbackInfo.sessionId}`);
      if (callbackInfo.data) {
        hilog.info(DOMAIN, TAG, `Received data size: ${callbackInfo.data.byteLength} bytes`);
      }
    });
    
    hilog.info(DOMAIN, TAG, 'Event listeners registered successfully');
  }
  
  sendMessage(message: string): void {
    if (this.sessionId === -1) {
      hilog.error(DOMAIN, TAG, 'Invalid sessionId');
      return;
    }
    
    if (this.connectionState !== 'connected') {
      hilog.error(DOMAIN, TAG, 'Not connected to remote device');
      return;
    }
    
    // sendMessage的msg内容最大限制1KB
    if (message.length > 1024) {
      hilog.error(DOMAIN, TAG, 'Message exceeds 1KB limit');
      return;
    }
    
    // 发送文本信息到对端设备
    abilityConnectionManager.sendMessage(this.sessionId, message).then(() => {
      hilog.info(DOMAIN, TAG, `Message sent successfully: ${message}`);
    }).catch((err) => {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `sendMessage failed: code=${error.code}, message=${error.message}`);
    });
  }
  
  sendData(dataString: string): void {
    if (this.sessionId === -1) {
      hilog.error(DOMAIN, TAG, 'Invalid sessionId');
      return;
    }
    
    if (this.connectionState !== 'connected') {
      hilog.error(DOMAIN, TAG, 'Not connected to remote device');
      return;
    }
    
    try {
      const encoder = new TextEncoder();
      const encodedData = encoder.encode(dataString);
      
      // 发送ArrayBuffer字节流数据到对端设备
      abilityConnectionManager.sendData(this.sessionId, encodedData.buffer as ArrayBuffer).then(() => {
        hilog.info(DOMAIN, TAG, `Data sent successfully, size=${encodedData.length} bytes`);
      }).catch((err) => {
        const error = err as BusinessError;
        hilog.error(DOMAIN, TAG, `sendData failed: code=${error.code}, message=${error.message}`);
      });
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Data encoding failed: ${error.message}`);
    }
  }
  
  endCollaboration(): void {
    if (this.sessionId === -1) {
      hilog.info(DOMAIN, TAG, 'No active session to end');
      return;
    }
    
    try {
      // 断开ability的连接
      abilityConnectionManager.disconnect(this.sessionId);
      hilog.info(DOMAIN, TAG, 'Disconnected from remote device');
      
      // 销毁应用间的会话
      abilityConnectionManager.destroyAbilityConnectionSession(this.sessionId);
      hilog.info(DOMAIN, TAG, 'Session destroyed');
      
      this.sessionId = -1;
      this.connectionState = 'disconnected';
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `endCollaboration failed: code=${error.code}, message=${error.message}`);
    }
  }
  
  build() {
    Column() {
      Text('设备A - 跨设备连接UIAbility示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      Text(`连接状态: ${this.connectionState}`)
        .fontSize(16)
        .margin({ bottom: 10 })
      
      Text(`会话ID: ${this.sessionId}`)
        .fontSize(16)
        .margin({ bottom: 10 })
      
      if (this.receivedMessage) {
        Text(`收到消息: ${this.receivedMessage}`)
          .fontSize(16)
          .margin({ bottom: 10 })
      }
      
      Button('创建连接')
        .width('80%')
        .margin({ top: 10, bottom: 10 })
        .onClick(() => {
          this.createAndConnectSession();
        })
      
      if (this.connectionState === 'connected') {
        Button('发送文本消息')
          .width('80%')
          .margin({ top: 10, bottom: 10 })
          .onClick(() => {
            this.sendMessage('Hello from Device A!');
          })
        
        Button('发送字节流数据')
          .width('80%')
          .margin({ top: 10, bottom: 10 })
          .onClick(() => {
            this.sendData('Binary data from Device A');
          })
        
        Button('结束协同')
          .width('80%')
          .margin({ top: 10, bottom: 10 })
          .backgroundColor(Color.Red)
          .onClick(() => {
            this.endCollaboration();
          })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}