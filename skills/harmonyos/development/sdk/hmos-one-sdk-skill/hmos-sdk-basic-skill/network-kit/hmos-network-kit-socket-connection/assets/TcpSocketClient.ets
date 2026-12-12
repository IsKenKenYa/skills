/**
 * TCP Socket 客户端示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块进行 TCP 面向连接的数据传输。
 * 核心API调用顺序：constructTCPSocketInstance → on → bind → connect → send → close
 *
 * 需声明 ohos.permission.INTERNET 权限。
 * 耗时操作（bind/connect/send）须在 Worker 或 TaskPool 线程执行以避免 UI 线程卡顿。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TcpSocketClient';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class TcpSocketClient {
  // 创建一个TCPSocket连接，返回一个TCPSocket对象
  private tcpClient: socket.TCPSocket = socket.constructTCPSocketInstance();
  private onMessageCallback?: (data: string) => void;

  /** 注册消息、连接、关闭事件监听，订阅 message/connect/close 事件 */
  registerMessageListener(callback: (data: string) => void): void {
    this.onMessageCallback = callback;
    // 订阅TCPSocket连接的接收消息事件，'message'：接收消息事件
    this.tcpClient.on('message', (value: SocketInfo) => {
      hilog.info(DOMAIN, TAG, 'on message');
      const str = this.arrayBufferToString(value.message);
      hilog.info(DOMAIN, TAG, `on connect received: ${str}, from ${value.remoteInfo.address}:${value.remoteInfo.port}`);
      this.onMessageCallback?.(str);
    });
    // 订阅TCPSocket的连接事件
    this.tcpClient.on('connect', () => {
      hilog.info(DOMAIN, TAG, 'on connect');
    });
    // 订阅TCPSocket的关闭事件
    this.tcpClient.on('close', () => {
      hilog.info(DOMAIN, TAG, 'on close');
    });
  }

  /**
   * 绑定本地地址、连接服务端并发送数据
   * 流程：bind → connect → send
   */
  async connectAndSend(localIp: string, localPort: number, remoteIp: string, remotePort: number,
    message: string, timeoutMs: number = 6000): Promise<void> {
    const bindAddr: socket.NetAddress = { address: localIp, port: localPort };
    // 绑定本地IP地址和端口，端口可以指定为0由系统随机分配或由用户指定为其它非0端口。bind方法如果因为端口冲突而执行失败，则会由系统随机分配端口号
    await this.tcpClient.bind(bindAddr);
    hilog.info(DOMAIN, TAG, 'bind success');

    // timeout：超时时间，单位毫秒（ms）。默认值为5000
    const connectOptions: socket.TCPConnectOptions = {
      address: { address: remoteIp, port: remotePort },
      timeout: timeoutMs
    };
    // 连接到指定的IP地址和端口。在没有执行tcp.bind的情况下，也可以直接调用该接口完成与TCP服务端的连接
    await this.tcpClient.connect(connectOptions);
    hilog.info(DOMAIN, TAG, 'connect success');

    // data 支持 string 或 ArrayBuffer
    const sendOptions: socket.TCPSendOptions = { data: message };
    // 通过TCPSocket连接发送数据。connect方法调用成功后，才可调用此方法。该接口为耗时操作，请在Worker线程或taskpool线程调用该接口
    await this.tcpClient.send(sendOptions);
    hilog.info(DOMAIN, TAG, 'send success');
  }

  /** 关闭连接并取消所有事件订阅，避免内存泄漏 */
  async close(): Promise<void> {
    try {
      // 关闭TCPSocket连接
      await this.tcpClient.close();
      hilog.info(DOMAIN, TAG, 'close success');
    } catch (err) {
      const e = err as BusinessError;
      hilog.error(DOMAIN, TAG, `close fail, code: ${e.code}, message: ${e.message}`);
    } finally {
      // 可以指定传入on中的callback取消对应的订阅，也可以不指定callback清空所有订阅
      this.tcpClient.off('message');
      this.tcpClient.off('connect');
      this.tcpClient.off('close');
    }
  }

  /** ArrayBuffer 转 string，用于将接收到的二进制数据转为可读字符串 */
  private arrayBufferToString(buffer: ArrayBuffer): string {
    const dataView = new DataView(buffer);
    let str = '';
    for (let i = 0; i < dataView.byteLength; i++) {
      str += String.fromCharCode(dataView.getUint8(i));
    }
    return str;
  }
}
