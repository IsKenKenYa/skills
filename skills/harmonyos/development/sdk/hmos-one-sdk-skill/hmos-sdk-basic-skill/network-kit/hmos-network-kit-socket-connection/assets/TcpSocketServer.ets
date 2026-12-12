/**
 * TCP Socket 服务端示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块创建 TCP 服务端，监听并接收客户端连接。
 * 核心API调用顺序：constructTCPSocketServerInstance → listen → on('connect') → client.on/send → close
 *
 * 需声明 ohos.permission.INTERNET 权限。
 * TCPSocketServer.close() 从 API version 20 开始支持。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TcpSocketServer';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class TcpSocketServerHelper {
  // 创建一个TCPSocketServer连接，返回一个TCPSocketServer对象
  private tcpServer: socket.TCPSocketServer = socket.constructTCPSocketServerInstance();

  /**
   * 启动服务端监听指定地址和端口
   * 监听成功后，当客户端连接时触发 connect 事件
   * 在 connect 回调中订阅客户端的 message 和 close 事件，并回显消息
   */
  async start(listenIp: string, listenPort: number): Promise<void> {
    const listenAddr: socket.NetAddress = { address: listenIp, port: listenPort };
    // 服务端使用该方法完成bind，listen，accept操作，bind方法失败会由系统随机分配端口号。该接口使用多线程并发处理客户端的数据
    await this.tcpServer.listen(listenAddr);
    hilog.info(DOMAIN, TAG, 'listen success');

    // 订阅TCPSocketServer的connect事件。listen方法调用成功后，才可调用此方法。客户端与服务端成功建立连接后，才能通过返回的TCPSocketConnection对象调用相应的接口
    this.tcpServer.on('connect', (client: socket.TCPSocketConnection) => {
      // clientId：客户端与TCPSocketServer建立连接的id
      hilog.info(DOMAIN, TAG, `client connected, clientId: ${client.clientId}`);

      // 订阅TCPSocketConnection的关闭事件
      client.on('close', () => {
        hilog.info(DOMAIN, TAG, 'client on close success');
      });

      // 订阅TCPSocketConnection连接的接收消息事件
      client.on('message', (value: SocketInfo) => {
        const str = this.arrayBufferToString(value.message);
        hilog.info(DOMAIN, TAG, `received message: ${str}`);
        hilog.info(DOMAIN, TAG, `received from address: ${value.remoteInfo.address}`);
        hilog.info(DOMAIN, TAG, `received from port: ${value.remoteInfo.port}`);
        hilog.info(DOMAIN, TAG, `received size: ${value.remoteInfo.size}`);

        // data 支持 string 或 ArrayBuffer
        const sendOptions: socket.TCPSendOptions = { data: `echo: ${str}` };
        // 通过TCPSocketConnection连接发送数据。与客户端建立连接后，才可调用此方法
        client.send(sendOptions).then(() => {
          hilog.info(DOMAIN, TAG, 'send success');
        }).catch((err: Object) => {
          hilog.error(DOMAIN, TAG, `send fail: ${JSON.stringify(err)}`);
        });
      });

      setTimeout(() => {
        // 可以指定传入on中的callback取消对应的订阅，也可以不指定callback清空所有订阅
        client?.off('message');
        client?.off('close');
      }, 10 * 1000);
    });
  }

  /** 停止服务端，取消 connect 事件订阅 */
  stop(): void {
    setTimeout(() => {
      // 取消订阅TCPSocketServer的连接事件
      this.tcpServer.off('connect');
      hilog.info(DOMAIN, TAG, 'server stopped');
    }, 30 * 1000);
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
