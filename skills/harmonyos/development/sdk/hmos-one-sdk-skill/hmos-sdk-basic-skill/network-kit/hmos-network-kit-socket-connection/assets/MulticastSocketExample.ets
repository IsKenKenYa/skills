/**
 * Multicast 多播通信示例
 *
 * 基于 HarmonyOS Network Kit 的 @ohos.net.socket 模块进行基于 UDP 的多播通信，实现组内设备广播式通信。
 * 核心API调用顺序：constructMulticastSocketInstance → on('message') → addMembership → send → dropMembership
 *
 * 多播地址必须在 224.0.0.0 ~ 239.255.255.255 范围内。
 * MulticastSocket 从 API version 11 开始支持。
 * 需声明 ohos.permission.INTERNET 权限。
 */
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'MulticastSocketExample';

/** Socket 消息信息，包含接收到的数据和远端信息 */
class SocketInfo {
  public message: ArrayBuffer = new ArrayBuffer(1);
  public remoteInfo: socket.SocketRemoteInfo = {} as socket.SocketRemoteInfo;
}

export class MulticastSocketHelper {
  // 创建Multicast对象
  private multicast: socket.MulticastSocket = socket.constructMulticastSocketInstance();
  private groupAddr: socket.NetAddress;

  /**
   * 构造函数，指定多播组地址和端口
   * 多播地址必须在 224.0.0.0 ~ 239.255.255.255 范围内
   */
  constructor(groupIp: string = '239.255.0.1', groupPort: number = 32123) {
    // family：网络协议类型，1为IPv4（默认），2为IPv6，3为Domain
    this.groupAddr = { address: groupIp, port: groupPort, family: 1 };
  }

  /**
   * 加入多播组并注册消息监听
   * 加入后可接收组内其他成员发送的多播消息
   */
  async joinGroup(): Promise<void> {
    // 开启监听消息数据，将接收到的ArrayBuffer类型数据转换为String
    this.multicast.on('message', (data: SocketInfo) => {
      hilog.info(DOMAIN, TAG, `received data: ${JSON.stringify(data)}`);
      const str = this.arrayBufferToString(data.message);
      hilog.info(DOMAIN, TAG, `received message: ${str}`);
    });

    // 加入多播组。多播使用的IP地址属于特定的范围（例如224.0.0.0到239.255.255.255）。加入多播组后，既可以是发送端，也可以是接收端，相互之间以广播的形式传递数据，不区分客户端或服务端
    await this.multicast.addMembership(this.groupAddr);
    hilog.info(DOMAIN, TAG, 'addMembership success');
  }

  /** 向多播组发送消息 */
  async sendMessage(text: string): Promise<void> {
    // 发送一条多播消息。数据以广播的形式传输，同一多播组中已经开启消息message监听的多播对象都会接收到数据
    await this.multicast.send({ data: text, address: this.groupAddr });
    hilog.info(DOMAIN, TAG, 'Multicast: Message sent successfully');
  }

  /** 离开多播组并取消消息监听，避免内存泄漏 */
  async leaveGroup(): Promise<void> {
    // 关闭消息的监听
    this.multicast.off('message');
    // 退出多播组。从已加入的多播组中退出，必须在加入多播组addMembership之后退出才有效
    await this.multicast.dropMembership(this.groupAddr);
    hilog.info(DOMAIN, TAG, 'Multicast: Dropped membership successfully');
  }

  /** ArrayBuffer 转 string，用于将接收到的二进制数据转为可读字符串 */
  private arrayBufferToString(buffer: ArrayBuffer): string {
    const uintArray = new Uint8Array(buffer);
    let str = '';
    for (let i = 0; i < uintArray.length; i++) {
      str += String.fromCharCode(uintArray[i]);
    }
    return str;
  }
}
