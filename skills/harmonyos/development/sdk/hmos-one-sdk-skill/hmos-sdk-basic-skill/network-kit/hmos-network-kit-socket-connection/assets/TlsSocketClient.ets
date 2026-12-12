/**
 * TLS Socket 客户端示例（双向认证 / 单向认证）
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块进行 TLS 加密数据传输。
 * 核心API调用顺序：constructTLSSocketInstance → bind → on → connect(TLSConnectOptions) → send → close
 *
 * 认证模式说明：
 * - 双向认证：同时设置 key + cert + ca
 * - 单向认证：仅设置 ca（不设置 key/cert）
 *
 * 需声明 ohos.permission.INTERNET 权限。
 * TLSSocket 需确保 bind 成功后再订阅事件并调用 connect。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TlsSocketClient';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class TlsSocketClientHelper {
  // 创建并返回一个TLSSocket对象
  private tlsSocket: socket.TLSSocket = socket.constructTLSSocketInstance();

  /**
   * 双向认证连接：同时提供 key、cert、ca 进行 TLS 双向认证
   * 流程：bind → 注册事件 → connect（携带 TLSSecureOptions）
   */
  async connectTwoWay(localIp: string, localPort: number, serverIp: string, serverPort: number,
    key: string, cert: string, ca: string[]): Promise<void> {
    const bindAddr: socket.NetAddress = { address: localIp, port: localPort };
    // 绑定本地IP地址和端口
    await this.tlsSocket.bind(bindAddr);
    hilog.info(DOMAIN, TAG, 'bind success');

    this.registerListeners();

    const serverAddress: socket.NetAddress = { address: serverIp, port: serverPort };
    // TLSSecureOptions：当本地证书cert和私钥key不为空时，开启双向验证模式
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
    const connectOptions: socket.TLSConnectOptions = {
      address: serverAddress,
      secureOptions: secureOptions,
      ALPNProtocols: ['spdy/1', 'http/1.1']
    };

    // 在TLSSocket上bind成功之后，进行通信连接，并创建和初始化TLS会话，实现建立连接过程，启动与服务器的TLS/SSL握手，实现数据传输功能
    await this.tlsSocket.connect(connectOptions);
    hilog.info(DOMAIN, TAG, 'Connected successfully');
  }

  /**
   * 单向认证连接：仅提供 ca 证书，不设置 key/cert
   * 流程：bind → 注册事件 → connect（仅携带 ca）
   */
  async connectOneWay(localIp: string, localPort: number, serverIp: string, serverPort: number,
    ca: string[]): Promise<void> {
    const bindAddr: socket.NetAddress = { address: localIp, port: localPort };
    // 绑定本地IP地址和端口
    await this.tlsSocket.bind(bindAddr);
    hilog.info(DOMAIN, TAG, 'bind success');

    this.registerListeners();

    const serverAddress: socket.NetAddress = { address: serverIp, port: serverPort };
    // TLSSecureOptions：cert和key其中一项为空时，开启单向验证模式
    const secureOptions: socket.TLSSecureOptions = {
      ca: ca, // 服务端的ca证书，用于认证校验服务端的数字证书
      cipherSuite: 'AES256-SHA256' // 通信过程中的加密套件
    };
    const connectOptions: socket.TLSConnectOptions = {
      address: serverAddress,
      secureOptions: secureOptions
    };

    // 在TLSSocket上bind成功之后，进行通信连接，并创建和初始化TLS会话，实现建立连接过程，启动与服务器的TLS/SSL握手，实现数据传输功能
    await this.tlsSocket.connect(connectOptions);
    hilog.info(DOMAIN, TAG, 'connect successfully');
  }

  /**
   * 从已有 TCP 连接升级为 TLS 连接
   * 须在 TCP connect 成功后再调用 constructTLSSocketInstance(tcpSocket)
   */
  async upgradeFromTcp(tcpSocket: socket.TCPSocket, serverIp: string, serverPort: number,
    key: string, cert: string, ca: string[]): Promise<void> {
    // 将TCPSocket升级为TLSSocket。需要确保TCPSocket已连接，并且当前已经没有传输数据，再调用此接口升级TLSSocket。当升级成功后，无需对TCPSocket对象调用close方法
    this.tlsSocket = socket.constructTLSSocketInstance(tcpSocket);
    this.registerListeners();

    const serverAddress: socket.NetAddress = { address: serverIp, port: serverPort };
    // TLSSecureOptions：当本地证书cert和私钥key不为空时，开启双向验证模式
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
    const connectOptions: socket.TLSConnectOptions = {
      address: serverAddress,
      secureOptions: secureOptions,
      ALPNProtocols: ['spdy/1', 'http/1.1']
    };

    // 在TLSSocket上bind成功之后，进行通信连接，并创建和初始化TLS会话，实现建立连接过程，启动与服务器的TLS/SSL握手，实现数据传输功能
    await this.tlsSocket.connect(connectOptions);
    hilog.info(DOMAIN, TAG, 'tls connect success');
  }

  /** 发送加密数据 */
  async send(message: string): Promise<void> {
    // 在TLSSocket通信连接成功之后，向服务端发送消息
    await this.tlsSocket.send(message);
    hilog.info(DOMAIN, TAG, 'send successfully');
  }

  /** 关闭 TLS 连接并取消所有事件订阅，避免内存泄漏 */
  async close(): Promise<void> {
    return new Promise((resolve) => {
      // 在TLSSocket通信连接成功之后，断开连接
      this.tlsSocket.close((err: BusinessError) => {
        if (err) {
          hilog.error(DOMAIN, TAG, `close callback error = ${JSON.stringify(err)}`);
        } else {
          hilog.info(DOMAIN, TAG, 'close success');
        }
        this.tlsSocket.off('message');
        this.tlsSocket.off('connect');
        this.tlsSocket.off('close');
        resolve();
      });
    });
  }

  /** 注册 message、connect、close 事件监听 */
  private registerListeners(): void {
    // 订阅TLSSocket连接的接收消息事件
    this.tlsSocket.on('message', (value: SocketInfo) => {
      hilog.info(DOMAIN, TAG, 'on message');
      const str = this.arrayBufferToString(value.message);
      hilog.info(DOMAIN, TAG, `on connect received: ${str}`);
    });
    // 订阅TLSSocket的连接事件
    this.tlsSocket.on('connect', () => {
      hilog.info(DOMAIN, TAG, 'on connect');
    });
    // 订阅TLSSocket的关闭事件
    this.tlsSocket.on('close', () => {
      hilog.info(DOMAIN, TAG, 'on close');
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
