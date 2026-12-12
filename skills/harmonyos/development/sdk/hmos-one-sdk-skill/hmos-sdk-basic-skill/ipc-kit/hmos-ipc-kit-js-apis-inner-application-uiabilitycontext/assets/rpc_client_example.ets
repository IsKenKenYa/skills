/**
 * RPC客户端完整示例 - 跨设备进程间通信
 * 本示例演示如何通过RPC跨设备连接AppServiceExtensionAbility，发送消息并处理响应
 * 要求：API version 20+，2in1设备
 */

import { BusinessError } from '@kit.BasicServicesKit';
import { Want, common, abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { JSON } from '@kit.ArkTS';

const TAG = 'RPC_Client';
const DOMAIN = 0x0000;

export class RPCClient {
  private proxy: rpc.IRemoteObject | undefined;
  private connectId: number | undefined;
  private context: common.UIAbilityContext;
  private dmInstance: distributedDeviceManager.DeviceManager | undefined;
  private deviceId: string | undefined;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /**
   * 死亡监听类 - 感知远端对象析构
   */
  private deathRecipient: rpc.DeathRecipient = {
    onRemoteDied: () => {
      hilog.info(DOMAIN, TAG, 'remote server is dead');
      this.proxy = undefined;
      // 降级处理：提示用户设备离线或自动重连
    }
  };

  /**
   * 申请分布式数据同步权限
   */
  async requestDistributedPermission(): Promise<boolean> {
    hilog.info(DOMAIN, TAG, 'begin to request distributed permission');

    try {
      let atManager = abilityAccessCtrl.createAtManager();
      let result = await new Promise<PermissionRequestResult>((resolve, reject) => {
        atManager.requestPermissionsFromUser(
          this.context,
          ['ohos.permission.DISTRIBUTED_DATASYNC'],
          (err: BusinessError, data: PermissionRequestResult) => {
            if (err) {
              reject(err);
            } else {
              resolve(data);
            }
          }
        );
      });

      if (result.authResults && result.authResults[0] === 0) {
        hilog.info(DOMAIN, TAG, 'permission granted successfully');
        return true;
      } else {
        hilog.error(DOMAIN, TAG, 'permission denied');
        return false;
      }
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `request permission failed, code: ${e.code}, message: ${e.message}`);
      return false;
    }
  }

  /**
   * 获取组网设备列表和NetworkId
   * @returns Promise<boolean> 是否成功获取设备ID
   */
  async getAvailableDevices(): Promise<boolean> {
    hilog.info(DOMAIN, TAG, 'begin to get available devices');

    try {
      // 创建DeviceManager
      this.dmInstance = distributedDeviceManager.createDeviceManager('com.example.rpc_client');
      hilog.info(DOMAIN, TAG, 'DeviceManager created successfully');

      // 获取设备列表
      let deviceList = this.dmInstance.getAvailableDeviceListSync();
      hilog.info(DOMAIN, TAG, `device list: ${JSON.stringify(deviceList)}`);

      if (deviceList.length === 0) {
        hilog.error(DOMAIN, TAG, 'no available devices found');
        return false;
      }

      // 获取第一个设备的NetworkId
      this.deviceId = deviceList[0].networkId;
      hilog.info(DOMAIN, TAG, `selected device networkId: ${this.deviceId}`);
      return true;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `get devices failed, code: ${e.code}, message: ${e.message}`);
      return false;
    }
  }

  /**
   * 连接跨设备服务
   * @param bundleName 服务端包名
   * @param abilityName 服务端Ability名
   */
  async connectRemoteService(bundleName: string, abilityName: string): Promise<void> {
    hilog.info(DOMAIN, TAG, `begin to connect remote service: ${bundleName}/${abilityName}`);

    // Step 1: 申请权限
    let hasPermission = await this.requestDistributedPermission();
    if (!hasPermission) {
      hilog.error(DOMAIN, TAG, 'permission denied, cannot connect');
      return;
    }

    // Step 2: 获取设备ID
    let hasDevice = await this.getAvailableDevices();
    if (!hasDevice) {
      hilog.error(DOMAIN, TAG, 'no available devices, cannot connect');
      return;
    }

    // Step 3: 构造Want（包含deviceId）
    let want: Want = {
      bundleName: bundleName,
      abilityName: abilityName,
      deviceId: this.deviceId, // 跨设备必须包含deviceId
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
        this.handleConnectFailed(code);
      },
    };

    try {
      this.connectId = this.context.connectServiceExtensionAbility(want, connect);
      hilog.info(DOMAIN, TAG, `connect remote service end, connectId: ${this.connectId}`);
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `connect remote service failed, code: ${e.code}, message: ${e.message}`);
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
   * 发送跨设备消息
   * @param message 待发送的消息
   * @returns Promise<string> 服务端响应消息
   */
  async sendRemoteMessage(message: string): Promise<string | undefined> {
    hilog.info(DOMAIN, TAG, `begin to send remote message: ${message}`);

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

      // 发送请求（跨设备可能耗时较长）
      let result = await this.proxy.sendMessageRequest(1, data, reply, option);

      if (result.errCode !== 0) {
        hilog.error(DOMAIN, TAG, `sendRemoteMessage failed, errCode: ${result.errCode}`);
        this.handleSendError(result.errCode);
        return undefined;
      }

      // 读取响应
      let response = result.reply.readString();
      hilog.info(DOMAIN, TAG, `receive remote response: ${response}`);
      return response;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `send remote message failed, code: ${e.code}, message: ${e.message}`);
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
   * 断开跨设备连接
   */
  disconnectRemoteService(): void {
    hilog.info(DOMAIN, TAG, `begin to disconnect remote service. connectId: ${this.connectId}`);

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
      hilog.info(DOMAIN, TAG, 'disconnect remote service succeed');

      // 清理资源
      this.cleanup();
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `disconnect remote service failed, code: ${e.code}, message: ${e.message}`);
    }
  }

  /**
   * 清理资源
   */
  private cleanup(): void {
    this.proxy = undefined;
    this.connectId = undefined;
    this.deviceId = undefined;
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
        hilog.error(DOMAIN, TAG, `远程连接失败，错误码：${code}`);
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
        hilog.error(DOMAIN, TAG, '权限不足，请申请ohos.permission.DISTRIBUTED_DATASYNC权限');
        break;
      case 16000006:
        hilog.error(DOMAIN, TAG, '跨用户操作不允许');
        break;
      default:
        this.handleConnectFailed(code);
    }
  }

  /**
   * 发送错误处理（RPC场景）
   */
  private handleSendError(code: number): void {
    switch (code) {
      case 1900007:
        hilog.error(DOMAIN, TAG, '远端对象通信失败，设备可能离线');
        this.proxy = undefined;
        break;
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
        hilog.error(DOMAIN, TAG, `远程发送失败，错误码：${code}`);
    }
  }
}

/**
 * 使用示例
 */
export async function exampleRPCUsage(context: common.UIAbilityContext) {
  let rpcClient = new RPCClient(context);

  // 连接跨设备服务
  await rpcClient.connectRemoteService('com.example.rpc_stub', 'ServiceAbility');

  // 发送消息（建议延迟发送，确保连接成功）
  setTimeout(async () => {
    let response = await rpcClient.sendRemoteMessage('hello from remote');
    if (response !== undefined) {
      hilog.info(DOMAIN, TAG, `received remote response: ${response}`);
    }
  }, 2000);

  // 断开连接（建议延迟断开）
  setTimeout(() => {
    rpcClient.disconnectRemoteService();
  }, 10000);
}