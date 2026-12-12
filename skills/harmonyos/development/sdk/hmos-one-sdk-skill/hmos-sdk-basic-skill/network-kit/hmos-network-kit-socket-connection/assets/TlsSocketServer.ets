/**
 * TLS Socket 服务端示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块创建 TLS 加密服务端，监听并接收客户端连接。
 * 核心API调用顺序：constructTLSSocketServerInstance → listen(TLSConnectOptions) → on('connect') → client.on/send → close
 *
 * 需声明 ohos.permission.INTERNET 权限。
 * 需提供服务端私钥 key、证书 cert 和 CA 证书 ca。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TlsSocketServer';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class TlsSocketServerHelper {
  // 创建并返回一个TLSSocketServer对象
  private tlsServer: socket.TLSSocketServer = socket.constructTLSSocketServerInstance();

  /**
   * 启动 TLS 服务端监听指定地址和端口
   * 需提供服务端私钥 key、证书 cert 和 CA 证书 ca
   * 监听成功后，当客户端连接时触发 connect 事件
   */
  async start(listenIp: string, listenPort: number, key: string, cert: string, ca: string[]): Promise<void> {
    const netAddress: socket.NetAddress = { address: listenIp, port: listenPort };
    // TLSSecureOptions：服务端需提供服务端私钥key、证书cert和CA证书ca
    const secureOptions: socket.TLSSecureOptions = {
      key: key, // 本地数字证书的私钥
      cert: cert, // 本地客户端的数字证书
      ca: ca, // 服务端的ca证书，用于认证校验服务端的数字证书
      password: 'xxxx', // 读取私钥的密码
      protocols: socket.Protocol.TLSv12, // TLS的协议版本，默认为"TLSv1.2"
      useRemoteCipherPrefer: true, // 优先使用对等方的密码套件
      signatureAlgorithms: 'rsa_pss_rsae_sha256:ECDSA+SHA256', // 通信过程中的签名算法
      cipherSuite: 'AES256-SHA256' // 通信过程中的加密套件
    };
    // TLSConnectOptions：address为网关地址，secureOptions为TLS安全相关操作，ALPNProtocols支持["spdy/1", "http/1.1"]
    const connectOptions: socket.TLSConnectOptions = {
      address: netAddress,
      secureOptions: secureOptions,
      ALPNProtocols: ['spdy/1', 'http/1.1']
    };

    // 绑定IP地址和端口，在TLSSocketServer上bind成功之后，监听客户端的连接，创建和初始化TLS会话，实现建立连接过程，加载证书密钥并验证。IP地址设置为0.0.0.0时，可以监听本机所有地址
    await this.tlsServer.listen(connectOptions);
    hilog.info(DOMAIN, TAG, 'listen callback success');

    const callback = (value: SocketInfo) => {
      const messageView = this.arrayBufferToString(value.message);
      hilog.info(DOMAIN, TAG, `on message message: ${messageView}`);
      hilog.info(DOMAIN, TAG, `remoteInfo: ${JSON.stringify(value.remoteInfo)}`);
    };

    // 订阅TLSSocketServer的连接事件，收到客户端连接，通过回调得到TLSSocketConnection对象
    this.tlsServer.on('connect', (client: socket.TLSSocketConnection) => {
      // 订阅TLSSocketConnection连接的接收消息事件
      client.on('message', callback);

      // 在TLSSocketServer通信连接成功之后，向客户端发送消息
      client.send('Hello, client!').then(() => {
        hilog.info(DOMAIN, TAG, 'send success');
      }).catch((err: BusinessError) => {
        hilog.error(DOMAIN, TAG, `send fail: ${JSON.stringify(err)}`);
      });

      // 在与TLSSocketServer通信连接成功之后，断开连接
      client.close().then(() => {
        hilog.info(DOMAIN, TAG, 'close success');
      }).catch((err: BusinessError) => {
        hilog.error(DOMAIN, TAG, `close fail: ${JSON.stringify(err)}`);
      });

      // 可以指定传入on中的callback取消一个订阅，也可以不指定callback清空所有订阅
      client.off('message', callback);
      client.off('message');
    });
  }

  /** 停止 TLS 服务端，关闭监听并取消 connect 事件订阅 */
  stop(): void {
    // TLSSocketServer停止监听并释放通过 listen 方法绑定的端口。该方法不会关闭已有连接
    this.tlsServer.close();
    // 取消订阅TLSSocketServer的相关事件
    this.tlsServer.off('connect');
    hilog.info(DOMAIN, TAG, 'TLSSocketServer stopped');
  }

  /** ArrayBuffer 转 string，用于将接收到的二进制数据转为可读字符串 */
  private arrayBufferToString(buffer: ArrayBuffer): string {
    const uint8Array = new Uint8Array(buffer);
    let messageView = '';
    for (let i = 0; i < uint8Array.length; i++) {
      messageView += String.fromCharCode(uint8Array[i]);
    }
    return messageView;
  }
}
