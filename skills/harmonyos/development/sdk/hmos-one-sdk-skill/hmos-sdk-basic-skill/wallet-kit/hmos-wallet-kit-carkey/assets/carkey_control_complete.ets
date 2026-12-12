import { common } from '@kit.AbilityKit';
import { walletPass } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';

// ICCE车控消息回调，继承rpc.RemoteObject，通过registerICCEListener注册后接收华为钱包发送的车控消息
class ICCECallBack extends rpc.RemoteObject {
  constructor() {
    super('ICCECallBack');
  }
  
  // IPC回调方法，接收车控消息并处理；方法体内IPC读写操作可能抛出异常，建议整体包裹try-catch
  async onRemoteMessageRequest(code: number, data: rpc.MessageSequence, reply: rpc.MessageSequence, option: rpc.MessageOption): Promise<boolean> {
    let codeInt = data.readInt();
    console.info(`Received message with code: ${codeInt}`);
    
    let dataStr = data.readString();
    console.info(`Received data: ${dataStr}`);
    
    reply.writeInt(0);
    return true;
  }
}

@Entry
@Component
struct CarKeyControlPage {
  // WalletPassClient实例，需在UIAbilityContext可用时创建
  private walletPassClient: walletPass.WalletPassClient = new walletPass.WalletPassClient(this.getUIContext().getHostContext() as common.UIAbilityContext);
  private callback: rpc.RemoteObject | null = null;
  
  // 服务号：hwpass.stdcarkey.xxx.xxx，总长度不超过32个英文小写字符
  private passType: string = 'hwpass.stdcarkey.xxx.xxx';
  // 卡券唯一标识：长度16字节，只能是字母和数字（全大写）
  private serialNumber: string = 'CARKEY1234567890';
  // 注册监听的应用名称，一般为包名，同一passType下必须唯一
  private registerName: string = 'com.example.carapp';
  private rkeCommand: string = '';
  
  @State connectionStateText: string = '未查询';
  @State authStateText: string = '未认证';
  @State resultText: string = '';
  
  // 查询ICCE蓝牙连接状态：connectionState为0或10表示未配对，需主动连接；为2表示已连接
  async queryICCEConnectionState() {
    let passStr = JSON.stringify({
      passType: this.passType,
      serialNumber: this.serialNumber
    });
    
    try {
      let result = await this.walletPassClient.queryICCEConnectionState(passStr);
      console.info(`Succeeded in querying ICCEConnectionState, result: ${result}`);
      
      let resultObj = JSON.parse(result);
      let connectionState = resultObj.connectionState;
      let authState = resultObj.authState;
      
      this.updateConnectionStateText(connectionState);
      this.updateAuthStateText(authState);
      
      if (connectionState === 0 || connectionState === 10) {
        // 未配对，主动创建蓝牙连接，需在距离车辆10米范围内
        await this.startICCEConnection();
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to query ICCEConnectionState, code:${error.code}, message:${error.message}`);
      this.resultText = `查询失败: ${error.message}`;
    }
  }
  
  // 主动创建ICCE蓝牙连接，最大耗时30秒
  async startICCEConnection() {
    let passStr = JSON.stringify({
      passType: this.passType,
      serialNumber: this.serialNumber
    });
    
    try {
      let result = await this.walletPassClient.startICCEConnection(passStr);
      console.info(`Succeeded in starting ICCEConnection, result: ${result}`);
      
      let resultObj = JSON.parse(result);
      let resultCode = resultObj.result;
      let connectionState = resultObj.connectionState;
      
      this.updateConnectionStateText(connectionState);
      
      if (resultCode === 0) {
        this.resultText = '连接成功';
        await this.registerICCEListener();
      } else if (resultCode === 2) {
        let reasonCode = resultObj.reasonCode;
        if (reasonCode === 1) {
          this.resultText = '表侧星闪开关未开启';
        }
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to start ICCEConnection, code:${error.code}, message:${error.message}`);
      this.resultText = `连接失败: ${error.message}`;
    }
  }
  
  // 注册ICCE监听接收华为钱包发送的车控消息，registerName同一passType下必须唯一
  async registerICCEListener() {
    let passStr = JSON.stringify({
      passType: this.passType,
      registerName: this.registerName
    });
    
    this.callback = new ICCECallBack();
    
    try {
      let result = await this.walletPassClient.registerICCEListener(passStr, this.callback);
      console.info(`Succeeded in registering ICCEListener, result: ${result}`);
      
      let resultObj = JSON.parse(result);
      if (resultObj.result === 0) {
        this.resultText = '监听注册成功';
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to register ICCEListener, code:${error.code}, message:${error.message}`);
      this.resultText = `监听注册失败: ${error.message}`;
    }
  }
  
  // 发送车控指令（如UNLOCK_DOOR开门、LOCK_DOOR锁门），指令发送间隔不低于500ms
  async sendICCERKEMessage(command: string) {
    let passStr = JSON.stringify({
      passType: this.passType,
      serialNumber: this.serialNumber,
      rkeCommand: command,
      encryptFlag: '0',
      directionFlag: '1'
    });
    
    try {
      let result = await this.walletPassClient.sendICCERKEMessage(passStr);
      console.info(`Succeeded in sending ICCERKEMessage, result: ${result}`);
      
      let resultObj = JSON.parse(result);
      if (resultObj.result === 0) {
        this.resultText = `指令发送成功: ${command}`;
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to send ICCERKEMessage, code:${error.code}, message:${error.message}`);
      this.resultText = `指令发送失败: ${error.message}`;
    }
  }
  
  // 取消ICCE监听
  async unregisterICCEListener() {
    let passStr = JSON.stringify({
      passType: this.passType,
      registerName: this.registerName
    });
    
    try {
      let result = await this.walletPassClient.unregisterICCEListener(passStr);
      console.info(`Succeeded in unregistering ICCEListener, result: ${result}`);
      
      this.callback = null;
      this.resultText = '监听已取消';
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to unregister ICCEListener, code:${error.code}, message:${error.message}`);
      this.resultText = `取消监听失败: ${error.message}`;
    }
  }
  
  // 连接状态枚举值映射
  updateConnectionStateText(state: number) {
    switch (state) {
      case 0:
        this.connectionStateText = '异常状态';
        break;
      case 1:
        this.connectionStateText = '正在连接';
        break;
      case 2:
        this.connectionStateText = '连接成功';
        break;
      case 3:
        this.connectionStateText = '未连接';
        break;
      case 4:
        this.connectionStateText = '连接超时';
        break;
      case 10:
        this.connectionStateText = '未配对';
        break;
      case 11:
        this.connectionStateText = '配对中';
        break;
      case 12:
        this.connectionStateText = '已配对';
        break;
      default:
        this.connectionStateText = '未知状态';
    }
  }
  
  // 认证状态枚举值映射
  updateAuthStateText(state: number) {
    switch (state) {
      case 0:
        this.authStateText = '未认证/认证失败';
        break;
      case 1:
        this.authStateText = '认证成功';
        break;
      default:
        this.authStateText = '未知状态';
    }
  }
  
  build() {
    Column({ space: 20 }) {
      Text('数字车钥匙车控')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })
      
      Row({ space: 10 }) {
        Text('连接状态:')
          .fontSize(16)
        Text(this.connectionStateText)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
      }
      
      Row({ space: 10 }) {
        Text('认证状态:')
          .fontSize(16)
        Text(this.authStateText)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
      }
      
      Text(this.resultText)
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 10, bottom: 10 })
      
      Button('查询连接状态')
        .width('80%')
        .onClick(() => {
          this.queryICCEConnectionState();
        })
      
      Button('开门')
        .width('80%')
        .onClick(() => {
          this.sendICCERKEMessage('UNLOCK_DOOR');
        })
      
      Button('锁门')
        .width('80%')
        .onClick(() => {
          this.sendICCERKEMessage('LOCK_DOOR');
        })
      
      Button('取消监听')
        .width('80%')
        .onClick(() => {
          this.unregisterICCEListener();
        })
        .margin({ bottom: 20 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }
}