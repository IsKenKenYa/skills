import { wearEngine } from '@kit.WearEngine';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { fileIo } from '@kit.CoreFileKit';

@Entry
@Component
struct P2PCommunicationPage {
  @State deviceList: wearEngine.Device[] = [];
  @State targetDevice: wearEngine.Device | null = null;
  @State messageContent: string = '';
  @State filePath: string = '';
  @State remoteBundleName: string = 'com.example.remoteapp';
  @State remoteFingerprint: string = '';
  
  // DeviceClient用于查询已连接设备，P2pClient用于P2P消息与文件传输
  private deviceClient: wearEngine.DeviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext());
  private p2pClient: wearEngine.P2pClient = wearEngine.getP2pClient(this.getUIContext().getHostContext());
  
  aboutToAppear() {
    this.queryConnectedDevices();
  }
  
  // 查询已连接设备，需通过isWearEngineCapabilitySupported检查设备是否支持P2P_COMMUNICATION能力
  async queryConnectedDevices() {
    try {
      let devices: wearEngine.Device[] = await this.deviceClient.getConnectedDevices();
      this.deviceList = devices;
      
      for (let device of devices) {
        let isSupportP2P = await device.isWearEngineCapabilitySupported(
          wearEngine.WearEngineCapability.P2P_COMMUNICATION
        );
        if (isSupportP2P) {
          this.targetDevice = device;
          console.info(`Found P2P capable device: ${device.name}`);
          break;
        }
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to get devices. Code: ${err.code}, Message: ${err.message}`);
    }
  }
  
  // 检测对端应用是否安装，使用前需确保对端设备侧已有对应应用
  async checkRemoteAppInstalled() {
    if (!this.targetDevice) {
      console.error('No target device selected');
      return false;
    }
    
    try {
      let isInstalled: boolean = await this.p2pClient.isRemoteAppInstalled(
        this.targetDevice.randomId,
        this.remoteBundleName
      );
      console.info(`Remote app installed: ${isInstalled}`);
      return isInstalled;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to check app installation. Code: ${err.code}, Message: ${err.message}`);
      return false;
    }
  }
  
  // 发送点对点消息，消息内容长度限制为[1, 4096)字节，超过需使用文件传输或分包
  async sendMessage() {
    if (!this.targetDevice) {
      console.error('No target device selected');
      return;
    }
    
    if (this.messageContent.length === 0) {
      console.error('Message content is empty');
      return;
    }
    
    // 消息长度超过4096字节时建议使用文件传输方式或进行消息分包控制
    if (this.messageContent.length >= 4096) {
      console.error('Message content exceeds 4096 bytes');
      return;
    }
    
    let isInstalled = await this.checkRemoteAppInstalled();
    if (!isInstalled) {
      console.error('Remote app is not installed');
      return;
    }
    
    try {
      let appInfo: wearEngine.AppInfo = {
        bundleName: this.remoteBundleName,
        fingerprint: this.remoteFingerprint
      };
      
      let appParam: wearEngine.P2pAppParam = {
        remoteApp: appInfo
      };
      
      let textEncoder: util.TextEncoder = new util.TextEncoder();
      let message: wearEngine.P2pMessage = {
        content: textEncoder.encodeInto(this.messageContent)
      };
      
      let result: wearEngine.P2pResult = await this.p2pClient.sendMessage(
        this.targetDevice.randomId,
        appParam,
        message
      );
      
      // P2pResult.code 为可选字段(number | undefined)，传入 handleP2pError 前需先用真值判断收窄类型
      if (result.code) {
        if (result.code === wearEngine.P2pResultCode.COMMUNICATION_SUCCESS) {
          console.info('Message sent successfully');
          AlertDialog.show({
            title: 'Success',
            message: 'Message sent successfully'
          });
        } else {
          console.error(`Message send failed with code: ${result.code}`);
          AlertDialog.show({
            title: 'Error',
            message: `Message send failed: ${this.handleP2pError(result.code)}`
          });
        }
      } else {
        console.error('Message send returned no result code');
        AlertDialog.show({
          title: 'Error',
          message: 'Message send returned no result code'
        });
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to send message. Code: ${err.code}, Message: ${err.message}`);
      AlertDialog.show({
        title: 'Error',
        message: `Failed to send message: ${err.message}`
      });
    }
  }
  
  // 发送文件，文件大小最大100MB，文件路径不能包含'..'，transferFile使用callback回调方式可监听progress
  async sendFile() {
    if (!this.targetDevice) {
      console.error('No target device selected');
      return;
    }
    
    if (this.filePath.length === 0) {
      console.error('File path is empty');
      return;
    }
    
    // 禁止文件路径遍历攻击，检查'..'等危险字符
    if (this.filePath.includes('..')) {
      console.error('File path contains illegal characters');
      return;
    }
    
    let p2pFile: wearEngine.P2pFile | undefined;
    
    try {
      p2pFile = {
        file: fileIo.openSync(this.filePath)
      };
      
      let appInfo: wearEngine.AppInfo = {
        bundleName: this.remoteBundleName,
        fingerprint: this.remoteFingerprint
      };
      
      let appParam: wearEngine.P2pAppParam = {
        remoteApp: appInfo
      };
      
      // 文件传输使用callback回调方式，progress字段返回0-100的进度值
      this.p2pClient.transferFile(
        this.targetDevice.randomId,
        appParam,
        p2pFile,
        (error: BusinessError, p2pResult: wearEngine.P2pResult) => {
          if (error) {
            console.error(`Transfer failed. Code: ${error.code}, Message: ${error.message}`);
            AlertDialog.show({
              title: 'Error',
              message: `Transfer failed: ${error.message}`
            });
            return;
          }
          
          if (p2pResult.code) {
            if (p2pResult.code === wearEngine.P2pResultCode.COMMUNICATION_SUCCESS) {
              console.info('File transferred successfully');
              AlertDialog.show({
                title: 'Success',
                message: 'File transferred successfully'
              });
            } else {
              console.error(`Transfer failed with code: ${p2pResult.code}`);
              AlertDialog.show({
                title: 'Error',
                message: `Transfer failed: ${this.handleP2pError(p2pResult.code)}`
              });
            }
          }
          
          if (p2pResult.progress) {
            console.info(`Transfer progress: ${p2pResult.progress}%`);
          }
        }
      );
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to send file. Code: ${err.code}, Message: ${err.message}`);
      AlertDialog.show({
        title: 'Error',
        message: `Failed to send file: ${err.message}`
      });
    } finally {
      // 文件传输完成后需关闭文件句柄
      if (p2pFile && p2pFile.file) {
        try {
          await fileIo.close(p2pFile.file);
          console.info('File closed successfully');
        } catch (closeError) {
          const err: BusinessError = closeError as BusinessError;
          console.error(`Failed to close file. Code: ${err.code}, Message: ${err.message}`);
        }
      }
    }
  }
  
  // 注册监听接收对端应用消息，同一类型回调函数最多注册1个，不再使用时需调用unregisterMessageReceiver取消监听
  async registerMessageReceiver() {
    if (!this.targetDevice) {
      console.error('No target device selected');
      return;
    }
    
    try {
      let appInfo: wearEngine.AppInfo = {
        bundleName: this.remoteBundleName,
        fingerprint: this.remoteFingerprint
      };
      
      let appParam: wearEngine.P2pAppParam = {
        remoteApp: appInfo
      };
      
      let callback = (p2pMessage: wearEngine.P2pMessage) => {
        console.info(`Received message: ${p2pMessage.content}`);
        AlertDialog.show({
          title: 'Message Received',
          message: `Content: ${p2pMessage.content}`
        });
      };
      
      await this.p2pClient.registerMessageReceiver(
        this.targetDevice.randomId,
        appParam,
        callback
      );
      
      console.info('Message receiver registered successfully');
      AlertDialog.show({
        title: 'Success',
        message: 'Message receiver registered'
      });
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to register receiver. Code: ${err.code}, Message: ${err.message}`);
      AlertDialog.show({
        title: 'Error',
        message: `Failed to register: ${err.message}`
      });
    }
  }
  
  // 错误码处理：200对端应用未安装, 201对端应用未运行, 206通信失败, 1008500001网络错误, 1008500003设备未连接
  handleP2pError(errorCode: number): string {
    switch (errorCode) {
      case 200:
        return 'Remote app not installed';
      case 201:
        return 'Remote app not running';
      case 203:
        return 'Unknown error';
      case 206:
        return 'Communication failure';
      case 1008500001:
        return 'Network error';
      case 1008500003:
        return 'Device disconnected';
      default:
        return `Error code: ${errorCode}`;
    }
  }
  
  build() {
    Column() {
      Text('P2P Communication Demo')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });
      
      if (this.targetDevice) {
        Text(`Connected Device: ${this.targetDevice.name}`)
          .fontSize(16)
          .margin({ bottom: 10 });
        
        TextInput({ placeholder: 'Enter message content (max 4096 bytes)' })
          .width('90%')
          .height(50)
          .onChange((value: string) => {
            this.messageContent = value;
          })
          .margin({ bottom: 10 });
        
        Button('Send Message')
          .width('90%')
          .height(40)
          .onClick(() => {
            this.sendMessage();
          })
          .margin({ bottom: 10 });
        
        TextInput({ placeholder: 'Enter file path' })
          .width('90%')
          .height(50)
          .onChange((value: string) => {
            this.filePath = value;
          })
          .margin({ bottom: 10 });
        
        Button('Send File')
          .width('90%')
          .height(40)
          .onClick(() => {
            this.sendFile();
          })
          .margin({ bottom: 10 });
        
        Button('Register Message Receiver')
          .width('90%')
          .height(40)
          .onClick(() => {
            this.registerMessageReceiver();
          })
          .margin({ bottom: 10 });
      } else {
        Text('No P2P capable device connected')
          .fontSize(16)
          .margin({ top: 20 });
      }
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}