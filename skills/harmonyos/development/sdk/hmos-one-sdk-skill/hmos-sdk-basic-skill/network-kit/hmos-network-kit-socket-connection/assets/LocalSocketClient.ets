/**
 * LocalSocket 客户端示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块进行设备内进程间通信（IPC），无需网络。
 * 核心API调用顺序：constructLocalSocketInstance → on → connect → send → close
 *
 * LocalSocket 的套接字文件路径需使用应用沙箱目录（context.filesDir）。
 * LocalSocket 从 API version 11 开始支持。
 */
import { socket } from '@kit.NetworkKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'LocalSocketClient';

export class LocalSocketClientHelper {
  // 创建一个LocalSocket连接，返回一个LocalSocket对象
  private client: socket.LocalSocket = socket.constructLocalSocketInstance();

  /** 注册 message、connect、close 事件监听 */
  registerListeners(): void {
    // 订阅LocalSocket连接的接收消息事件，'message'：接收消息事件
    this.client.on('message', (value: socket.LocalSocketMessageInfo) => {
      const str = this.arrayBufferToString(value.message);
      hilog.info(DOMAIN, TAG, `total receive: ${JSON.stringify(value)}`);
      hilog.info(DOMAIN, TAG, `message information: ${str}`);
    });
    // 订阅LocalSocket的连接事件
    this.client.on('connect', () => {
      hilog.info(DOMAIN, TAG, 'Client connected');
    });
    // 订阅LocalSocket的关闭事件
    this.client.on('close', () => {
      hilog.info(DOMAIN, TAG, 'Client closed');
    });
  }

  /**
   * 连接 LocalSocket 服务端并发送数据
   * 套接字路径使用应用沙箱目录：context.filesDir + '/testSocket'
   */
  async connectAndSend(context: common.UIAbilityContext, message: string, timeoutMs: number = 6000): Promise<void> {
    // 传入指定的本地套接字路径，连接服务端。在传入套接字路径进行绑定时，会在此路径下创建套接字文件
    const sandboxPath: string = context.filesDir + '/testSocket';
    const localAddress: socket.LocalAddress = { address: sandboxPath };
    // timeout 默认值为0，需要应用手动设置一下，建议设置为5000
    const connectOpt: socket.LocalConnectOptions = { address: localAddress, timeout: timeoutMs };

    // 连接到指定的套接字文件。在没有执行localsocket.bind的情况下，也可以直接调用该接口完成与LocalSocket服务端的连接
    await this.client.connect(connectOpt);
    hilog.info(DOMAIN, TAG, 'connect success');

    // 需要发送的数据，data 支持 string 或 ArrayBuffer
    const sendOpt: socket.LocalSendOptions = { data: message };
    // 通过LocalSocket连接发送数据。connect方法调用成功后，才可调用此方法
    await this.client.send(sendOpt);
    hilog.info(DOMAIN, TAG, 'send success');
  }

  /** 关闭连接并取消所有事件订阅，避免内存泄漏 */
  async close(): Promise<void> {
    // 可以指定传入on中的callback取消对应的订阅，也可以不指定callback清空所有订阅
    this.client.off('message');
    this.client.off('connect');
    this.client.off('close');
    // 关闭LocalSocket连接
    await this.client.close();
    hilog.info(DOMAIN, TAG, 'close client success');
  }

  /** ArrayBuffer 转 string，用于将接收到的二进制数据转为可读字符串 */
  private arrayBufferToString(buffer: ArrayBuffer): string {
    const uintArray = new Uint8Array(buffer);
    let messageView = '';
    for (let i = 0; i < uintArray.length; i++) {
      messageView += String.fromCharCode(uintArray[i]);
    }
    return messageView;
  }
}
