/**
 * TCP 升级 TLS 示例
 *
 * 将已建立的 TCP 连接升级为 TLS 加密连接。
 * 核心API调用顺序：constructTCPSocketInstance → bind → connect → constructTLSSocketInstance(tcpSocket) → connect → close
 *
 * 须在 TCP connect 成功后再调用 constructTLSSocketInstance(tcpSocket)。
 * 需声明 ohos.permission.INTERNET 权限。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TcpUpgradeTls';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class TcpUpgradeTlsHelper {
  // 创建一个TCPSocket连接，返回一个TCPSocket对象
  private tcpSocket: socket.TCPSocket = socket.constructTCPSocketInstance();
  private tlsSocket: socket.TLSSocket | null = null;

  /**
   * 建立 TCP 连接后升级为 TLS 加密连接
   * 流程：TCP bind → TCP connect → constructTLSSocketInstance(tcpSocket) → TLS connect
   */
  async connectAndUpgrade(localIp: string, localPort: number, serverIp: string, serverPort: number,
    key: string, cert: string, ca: string[], timeoutMs: number = 6000): Promise<void> {
    const bindAddr: socket.NetAddress = { address: localIp, port: localPort };
    // 绑定本地IP地址和端口
    await this.tcpSocket.bind(bindAddr);
    hilog.info(DOMAIN, TAG, 'tcp bind success');

    // timeout：超时时间，单位毫秒（ms）。默认值为5000
    const tcpConnect: socket.TCPConnectOptions = {
      address: { address: serverIp, port: serverPort },
      timeout: timeoutMs
    };
    // 连接到指定的IP地址和端口
    await this.tcpSocket.connect(tcpConnect);
    hilog.info(DOMAIN, TAG, 'tcp connect success');

    // 在 TCP connect 成功后，将 TCP 连接升级为 TLS 连接。需要确保TCPSocket已连接，并且当前已经没有传输数据，再调用此接口升级TLSSocket。当升级成功后，无需对TCPSocket对象调用close方法
    this.tlsSocket = socket.constructTLSSocketInstance(this.tcpSocket);

    // 订阅TLSSocket连接的接收消息事件
    this.tlsSocket.on('message', (value: SocketInfo) => {
      const str = this.arrayBufferToString(value.message);
      hilog.info(DOMAIN, TAG, `tls on connect received: ${str}`);
    });
    // 订阅TLSSocket的连接事件
    this.tlsSocket.on('connect', () => {
      hilog.info(DOMAIN, TAG, 'tls on connect');
    });
    // 订阅TLSSocket的关闭事件
    this.tlsSocket.on('close', () => {
      hilog.info(DOMAIN, TAG, 'tls on close');
    });

    // TLSSecureOptions：TLS安全相关操作。当本地证书cert和私钥key不为空时，开启双向验证模式
    const secureOptions: socket.TLSSecureOptions = {
      key: key, // 本地数字证书的私钥
      cert: cert, // 本地客户端的数字证书
      ca: ca, // 服务端的ca证书，用于认证校验服务端的数字证书
      password: 'xxxx', // 读取私钥的密码
      protocols: [socket.Protocol.TLSv12], // TLS的协议版本，默认为"TLSv1.2"
      useRemoteCipherPrefer: true, // 优先使用对等方的密码套件
      signatureAlgorithms: 'rsa_pss_rsae_sha256:ECDSA+SHA256', // 通信过程中的签名算法
      cipherSuite: 'AES256-SHA256' // 通信过程中的加密套件
    };
    // TLSConnectOptions：address为网关地址，secureOptions为TLS安全相关操作，ALPNProtocols支持["spdy/1", "http/1.1"]
    const tlsConnect: socket.TLSConnectOptions = {
      address: { address: serverIp, port: serverPort },
      secureOptions: secureOptions,
      ALPNProtocols: ['spdy/1', 'http/1.1']
    };

    // 在TLSSocket上bind成功之后，进行通信连接，并创建和初始化TLS会话，实现建立连接过程，启动与服务器的TLS/SSL握手，实现数据传输功能
    await this.tlsSocket.connect(tlsConnect);
    hilog.info(DOMAIN, TAG, 'tls connect success');
  }

  /** 关闭 TLS 连接并取消所有事件订阅，避免内存泄漏 */
  async close(): Promise<void> {
    if (this.tlsSocket === null) {
      return;
    }
    return new Promise((resolve) => {
      // 在TLSSocket通信连接成功之后，断开连接
      this.tlsSocket!.close((err: BusinessError) => {
        if (err) {
          hilog.error(DOMAIN, TAG, `tls close callback error = ${JSON.stringify(err)}`);
        } else {
          hilog.info(DOMAIN, TAG, 'tls close success');
        }
        this.tlsSocket!.off('message');
        this.tlsSocket!.off('connect');
        this.tlsSocket!.off('close');
        resolve();
      });
    });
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
