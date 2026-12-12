/**
 * IPC客户端完整示例 - 同设备进程间通信
 * 本示例演示如何通过IPC连接ServiceExtensionAbility，发送消息并处理响应
 */

import { BusinessError } from '@kit.BasicServicesKit';
import { Want, common } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { JSON } from '@kit.ArkTS';

const TAG = 'IPC_Client';
const DOMAIN = 0x0000;

export class IPCClient {
  private proxy: rpc.IRemoteObject | undefined;
  private connectId: number | undefined;
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /**
   * 死亡监听类 - 感知服务端对象析构
   */
  private deathRecipient: rpc.DeathRecipient = {
    onRemoteDied: () => {
      hilog.info(DOMAIN, TAG, 'server is dead, need to reconnect');
      this.proxy = undefined;
      // 降级处理：提示用户服务不可用或自动重连
    }
  };

  /**
   * 连接服务
   * @param bundleName 服务端包名
   * @param abilityName 服务端Ability名
   */
  connectService(bundleName: string, abilityName: string): void {
    hilog.info(DOMAIN, TAG, `begin to connect Service: ${bundleName}/${abilityName}`);

    let want: Want = {
      bundleName: bundleName,
      abilityName: abilityName,
    };

    let connect: common.ConnectOptions = {
      onConnect: (elementName, remoteProxy) => {
        hilog.info(DOMAIN, TAG, `onConnect success. elementName: ${JSON.stringify(elementName)}`);
        this.proxy = remoteProxy;

        // 注册死亡监听
        this.registerDeathListener();
      },
      onDisconnect: (elementName) => {
        hilog.info(DOMAIN, TAG, `onDisconnect. elementName: ${JSON.stringify(elementName)}`);
        this.cleanup();
      },
      onFailed: (code: number) => {
        hilog.error(DOMAIN, TAG, `onFailed. code: ${code}`);
        // 降级处理：提示连接失败
        this.handleConnectFailed(code);
      },
    };

    try {
      this.connectId = this.context.connectServiceExtensionAbility(want, connect);
      hilog.info(DOMAIN, TAG, `connectService end, connectId: ${this.connectId}`);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `connectService failed, code: ${e.code}, message: ${e.message}`);
      this.handleConnectError(e.code);
    }
  }

  /**
   * 注册死亡监听
   */
  private registerDeathListener(): void {
    if (this.proxy === undefined) {
      hilog.error(DOMAIN, TAG, 'proxy is undefined, cannot register death listener');
      return;
    }

    try {
      this.proxy.registerDeathRecipient(this.deathRecipient, 0);
      hilog.info(DOMAIN, TAG, 'registerDeathRecipient success');
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `register death listener failed, code: ${e.code}, message: ${e.message}`);
    }
  }

  /**
   * 发送字符串消息
   * @param message 待发送的消息
   * @returns Promise<string> 服务端响应消息
   */
  async sendMessage(message: string): Promise<string | undefined> {
    hilog.info(DOMAIN, TAG, `begin to send message: ${message}`);

    if (this.proxy === undefined) {
      hilog.error(DOMAIN, TAG, 'proxy is invalid, cannot send message');
      return undefined;
    }

    let option = new rpc.MessageOption();
    let data = rpc.MessageSequence.create();
    let reply = rpc.MessageSequence.create();

    try {
      // 写入数据
      data.writeString(message);

      // 发送请求
      let result = await this.proxy.sendMessageRequest(1, data, reply, option);

      if (result.errCode !== 0) {
        hilog.error(DOMAIN, TAG, `sendMessageRequest failed, errCode: ${result.errCode}`);
        this.handleSendError(result.errCode);
        return undefined;
      }

      // 读取响应
      let response = result.reply.readString();
      hilog.info(DOMAIN, TAG, `receive response: ${response}`);
      return response;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `sendMessage failed, code: ${e.code}, message: ${e.message}`);
      this.handleSendError(e.code);
      return undefined;
    } finally {
      // 必须释放资源
      data.reclaim();
      reply.reclaim();
      hilog.info(DOMAIN, TAG, 'MessageSequence resources reclaimed');
    }
  }

  /**
   * 断开连接并清理资源
   */
  disconnectService(): void {
    hilog.info(DOMAIN, TAG, `begin to disconnect. connectId: ${this.connectId}`);

    if (this.connectId === undefined) {
      hilog.warn(DOMAIN, TAG, 'connectId is undefined, skip disconnect');
      return;
    }

    try {
      // 移除死亡监听
      if (this.proxy !== undefined) {
        this.proxy.unregisterDeathRecipient(this.deathRecipient, 0);
        hilog.info(DOMAIN, TAG, 'unregisterDeathRecipient success');
      }

      // 断开连接
      this.context.disconnectServiceExtensionAbility(this.connectId);
      hilog.info(DOMAIN, TAG, 'disconnect succeed');

      // 清理资源
      this.cleanup();
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `disconnect failed, code: ${e.code}, message: ${e.message}`);
    }
  }

  /**
   * 清理资源
   */
  private cleanup(): void {
    this.proxy = undefined;
    this.connectId = undefined;
    hilog.info(DOMAIN, TAG, 'resources cleaned up');
  }

  /**
   * 连接失败降级处理
   */
  private handleConnectFailed(code: number): void {
    switch (code) {
      case 16000001:
        hilog.error(DOMAIN, TAG, 'Ability不存在，请检查bundleName和abilityName');
        break;
      case 16000011:
        hilog.error(DOMAIN, TAG, 'Context不存在，请检查UIAbilityContext有效性');
        break;
      default:
        hilog.error(DOMAIN, TAG, `连接失败，错误码：${code}`);
    }
  }

  /**
   * 连接错误处理
   */
  private handleConnectError(code: number): void {
    switch (code) {
      case 401:
        hilog.error(DOMAIN, TAG, '参数错误，请检查Want和ConnectOptions参数');
        break;
      case 201:
        hilog.error(DOMAIN, TAG, '权限不足，应用无调用权限');
        break;
      default:
        this.handleConnectFailed(code);
    }
  }

  /**
   * 发送错误处理
   */
  private handleSendError(code: number): void {
    switch (code) {
      case 1900008:
        hilog.error(DOMAIN, TAG, '代理对象无效，建议重新连接');
        this.proxy = undefined;
        break;
      case 1900009:
        hilog.error(DOMAIN, TAG, '写入MessageSequence失败，检查数据大小');
        break;
      case 1900010:
        hilog.error(DOMAIN, TAG, '读取MessageSequence失败，检查读写顺序');
        break;
      default:
        hilog.error(DOMAIN, TAG, `发送失败，错误码：${code}`);
    }
  }
}

/**
 * 使用示例
 */
export function exampleUsage(context: common.UIAbilityContext) {
  let ipcClient = new IPCClient(context);

  // 连接服务
  ipcClient.connectService('com.example.ipc_stub', 'ServiceAbility');

  // 发送消息（建议延迟发送，确保连接成功）
  setTimeout(async () => {
    let response = await ipcClient.sendMessage('hello world');
    if (response !== undefined) {
      hilog.info(DOMAIN, TAG, `received response: ${response}`);
    }
  }, 1000);

  // 断开连接（建议延迟断开）
  setTimeout(() => {
    ipcClient.disconnectService();
  }, 5000);
}