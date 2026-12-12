/**
 * LocalSocket 服务端示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块创建本地套接字服务端，用于设备内进程间通信（IPC）。
 * 核心API调用顺序：constructLocalSocketServerInstance → listen → on('connect') → connection.on/send → close
 *
 * LocalSocket 的套接字文件路径需使用应用沙箱目录（context.filesDir）。
 * LocalSocketServer 从 API version 11 开始支持。
 */
import { socket } from '@kit.NetworkKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'LocalSocketServer';

export class LocalSocketServerHelper {
  // 创建一个LocalSocketServer连接，返回一个LocalSocketServer对象
  private server: socket.LocalSocketServer = socket.constructLocalSocketServerInstance();

  /**
   * 启动本地套接字服务端监听
   * 套接字路径使用应用沙箱目录：context.filesDir + '/testSocket'
   * 监听成功后，当客户端连接时触发 connect 事件
   */
  async start(context: common.UIAbilityContext): Promise<void> {
    const sandboxPath: string = context.filesDir + '/testSocket';
    const listenAddr: socket.LocalAddress = { address: sandboxPath };

    // 服务端使用该方法完成bind，listen，accept操作，传入套接字文件路径，调用此接口后会自动生成本地套接字文件。该接口使用多线程并发处理客户端的数据
    await this.server.listen(listenAddr);
    hilog.info(DOMAIN, TAG, `Server listening on ${sandboxPath}`);

    // 订阅LocalSocketServer的connect事件。listen方法调用成功后，才可调用此方法。客户端与服务端成功建立连接后，才能通过返回的LocalSocketConnection对象调用相应的接口
    this.server.on('connect', (connection: socket.LocalSocketConnection) => {
      // 订阅LocalSocketConnection相关的事件
      connection.on('error', (err: Object) => {
        hilog.error(DOMAIN, TAG, `on error: ${JSON.stringify(err)}`);
      });

      // 订阅LocalSocketConnection连接的接收消息事件，以callback的形式异步返回接收到的来自客户端的消息
      connection.on('message', (value: socket.LocalSocketMessageInfo) => {
        const str = this.arrayBufferToString(value.message);
        hilog.info(DOMAIN, TAG, `Server received: ${str}`);
      });

      const sendOpt: socket.LocalSendOptions = { data: 'Hello world!' };
      // 通过LocalSocketConnection连接对象发送数据。服务端通过connect事件回调得到LocalSocketConnection连接对象后，才可使用连接对象调用此方法
      connection.send(sendOpt).then(() => {
        hilog.info(DOMAIN, TAG, 'Server send success');
      }).catch((err: Object) => {
        hilog.error(DOMAIN, TAG, `Server send failed: ${JSON.stringify(err)}`);
      });

      setTimeout(() => {
        // 关闭一个LocalSocket客户端与服务端建立的连接
        connection.close().then(() => {
          hilog.info(DOMAIN, TAG, 'close success');
        }).catch((err: Object) => {
          hilog.error(DOMAIN, TAG, `close failed: ${JSON.stringify(err)}`);
        });
        // 取消LocalSocketConnection相关的事件订阅
        connection.off('message');
        connection.off('error');
      }, 10 * 1000);
    });
  }

  /** 停止服务端，取消 connect 和 error 事件订阅 */
  stop(): void {
    // 取消LocalSocketServer相关的事件订阅
    this.server.off('connect');
    this.server.off('error');
    hilog.info(DOMAIN, TAG, 'LocalSocketServer stopped');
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
