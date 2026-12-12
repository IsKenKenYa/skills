/**
 * 死亡监听示例
 * 本示例演示如何注册和移除死亡监听，感知服务端对象析构
 */

import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'DeathRecipient';
const DOMAIN = 0x0000;

/**
 * 自定义死亡监听类
 */
export class CustomDeathRecipient implements rpc.DeathRecipient {
  private name: string;

  constructor(name: string) {
    this.name = name;
  }

  /**
   * 远端对象析构时的回调
   */
  onRemoteDied(): void {
    hilog.info(DOMAIN, TAG, `[${this.name}] remote object died`);
    // 可以在这里执行清理、重连、提示用户等操作
  }
}

/**
 * 死亡监听管理类
 */
export class DeathRecipientManager {
  private proxy: rpc.IRemoteObject | undefined;
  private deathRecipients: Map<string, rpc.DeathRecipient> = new Map();

  constructor(proxy: rpc.IRemoteObject) {
    this.proxy = proxy;
  }

  /**
   * 注册死亡监听
   * @param name 监听器名称（用于标识）
   * @param flags 标志位，默认为0
   * @returns boolean 是否成功
   */
  register(name: string, flags: number = 0): boolean {
    if (this.proxy === undefined) {
      hilog.error(DOMAIN, TAG, 'proxy is undefined, cannot register death recipient');
      return false;
    }

    if (this.deathRecipients.has(name)) {
      hilog.warn(DOMAIN, TAG, `death recipient [${name}] already registered`);
      return true;
    }

    try {
      let recipient = new CustomDeathRecipient(name);
      this.proxy.registerDeathRecipient(recipient, flags);
      this.deathRecipients.set(name, recipient);
      hilog.info(DOMAIN, TAG, `register death recipient [${name}] success`);
      return true;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `register death recipient failed, code: ${e.code}, message: ${e.message}`);
      return false;
    }
  }

  /**
   * 移除死亡监听
   * @param name 监听器名称
   * @param flags 标志位，默认为0
   * @returns boolean 是否成功
   */
  unregister(name: string, flags: number = 0): boolean {
    if (this.proxy === undefined) {
      hilog.error(DOMAIN, TAG, 'proxy is undefined, cannot unregister death recipient');
      return false;
    }

    let recipient = this.deathRecipients.get(name);
    if (recipient === undefined) {
      hilog.warn(DOMAIN, TAG, `death recipient [${name}] not found`);
      return false;
    }

    try {
      this.proxy.unregisterDeathRecipient(recipient, flags);
      this.deathRecipients.delete(name);
      hilog.info(DOMAIN, TAG, `unregister death recipient [${name}] success`);
      return true;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `unregister death recipient failed, code: ${e.code}, message: ${e.message}`);
      return false;
    }
  }

  /**
   * 移除所有死亡监听
   */
  unregisterAll(): void {
    hilog.info(DOMAIN, TAG, 'begin to unregister all death recipients');

    for (let name of this.deathRecipients.keys()) {
      this.unregister(name);
    }

    hilog.info(DOMAIN, TAG, 'all death recipients unregistered');
  }

  /**
   * 清理资源（断开连接前调用）
   */
  cleanup(): void {
    this.unregisterAll();
    this.proxy = undefined;
    hilog.info(DOMAIN, TAG, 'cleanup completed');
  }
}

/**
 * 使用示例1：单个死亡监听
 */
export function exampleSingleDeathRecipient(proxy: rpc.IRemoteObject) {
  let recipient = new CustomDeathRecipient('main_monitor');

  try {
    // 注册死亡监听
    proxy.registerDeathRecipient(recipient, 0);
    hilog.info(DOMAIN, TAG, 'register success');

    // 使用代理进行通信...
    // ...

    // 断开连接前移除监听
    proxy.unregisterDeathRecipient(recipient, 0);
    hilog.info(DOMAIN, TAG, 'unregister success');
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `operation failed, code: ${e.code}`);
  }
}

/**
 * 使用示例2：多个死亡监听
 */
export function exampleMultipleDeathRecipients(proxy: rpc.IRemoteObject) {
  let manager = new DeathRecipientManager(proxy);

  // 注册多个监听器
  manager.register('service_monitor');
  manager.register('heartbeat_monitor');
  manager.register('error_monitor');

  hilog.info(DOMAIN, TAG, 'multiple death recipients registered');

  // 使用代理进行通信...
  // ...

  // 断开连接前移除所有监听
  manager.cleanup();
}

/**
 * 错误处理示例：重复注册
 */
export function demonstrateDuplicateRegistration(proxy: rpc.IRemoteObject) {
  let recipient1 = new CustomDeathRecipient('test1');
  let recipient2 = new CustomDeathRecipient('test2');

  try {
    proxy.registerDeathRecipient(recipient1, 0);
    hilog.info(DOMAIN, TAG, 'first registration success');

    // 重复注册相同监听器（不会报错，但建议避免）
    proxy.registerDeathRecipient(recipient1, 0);
    hilog.warn(DOMAIN, TAG, 'duplicate registration detected');

    // 注册不同监听器
    proxy.registerDeathRecipient(recipient2, 0);
    hilog.info(DOMAIN, TAG, 'second registration success');

    // 清理
    proxy.unregisterDeathRecipient(recipient1, 0);
    proxy.unregisterDeathRecipient(recipient2, 0);
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `operation failed, code: ${e.code}`);
  }
}

/**
 * 错误处理示例：移除未注册的监听器
 */
export function demonstrateUnregisterNotExist(proxy: rpc.IRemoteObject) {
  let recipient = new CustomDeathRecipient('not_registered');

  try {
    // 移除未注册的监听器（会抛出异常）
    proxy.unregisterDeathRecipient(recipient, 0);
    hilog.warn(DOMAIN, TAG, 'unregistered not exist recipient');
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    if (e.code === 1900008) {
      hilog.error(DOMAIN, TAG, 'proxy is invalid or recipient not registered');
    } else {
      hilog.error(DOMAIN, TAG, `unregister failed, code: ${e.code}`);
    }
  }
}

/**
 * 死亡监听触发场景说明
 */
export const DeathRecipientScenarios = {
  /**
   * 场景1：服务端主动销毁
   * - 服务端调用terminateSelf()销毁UIAbility
   * - 触发客户端的死亡监听回调
   */
  scenario1: '服务端主动销毁 -> 触发onRemoteDied',

  /**
   * 场景2：服务端进程崩溃
   * - 服务端进程异常退出
   * - 触发客户端的死亡监听回调
   */
  scenario2: '服务端进程崩溃 -> 触发onRemoteDied',

  /**
   * 场景3：RPC设备离线
   * - RPC场景下，远端设备断网或离线
   * - 触发客户端的死亡监听回调
   */
  scenario3: 'RPC设备离线 -> 触发onRemoteDied',

  /**
   * 场景4：正常断开连接
   * - 客户端主动调用disconnectServiceExtensionAbility
   * - 不会触发死亡监听（需手动移除）
   */
  scenario4: '正常断开连接 -> 不触发onRemoteDied，需手动移除监听',
};

/**
 * 最佳实践：死亡监听使用建议
 */
export const DeathRecipientBestPractices = [
  '1. 连接成功后立即注册死亡监听，感知服务端异常',
  '2. 断开连接前必须移除死亡监听，避免资源泄漏',
  '3. 死亡监听回调中执行清理操作：proxy = undefined',
  '4. 死亡监听回调中可提供降级方案：提示用户或自动重连',
  '5. 避免重复注册相同监听器',
  '6. 使用管理类统一管理多个监听器',
  '7. onRemoteDied回调中避免执行耗时操作',
];