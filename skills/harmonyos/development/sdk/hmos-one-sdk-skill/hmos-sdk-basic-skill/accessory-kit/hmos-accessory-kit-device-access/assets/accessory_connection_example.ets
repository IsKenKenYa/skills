/**
 * 配件连接完整示例代码
 * 演示配件设备连接、监听、断开流程
 */
import { accessoryAccessManager } from '@kit.AccessoryKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 配件连接管理器类
 * 专注于配件连接状态管理和事件处理
 */
export class AccessoryConnectionManager {
  private connectManager: accessoryAccessManager.ConnectManager;
  private connectionStates: Map<number, string>;

  constructor() {
    this.connectManager = new accessoryAccessManager.ConnectManager();
    this.connectionStates = new Map();
  }

  /**
   * 注册连接状态监听器并处理状态变化
   * @param attachId 关联ID
   * @returns 操作结果
   */
  registerConnectionListener(attachId: number): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      const callback = (event: accessoryAccessManager.ChannelEventInfo) => {
        if (!event) {
          console.error('[ConnectionManager] Connection event is null');
          return;
        }

        console.info('[ConnectionManager] Connection event received:', JSON.stringify(event));
        this.handleConnectionEvent(attachId, event);
      };

      let result: number = this.connectManager.registerConnectListener(attachId, callback);
      this.connectionStates.set(attachId, 'listening');
      console.info('[ConnectionManager] Connection listener registered for attachId:', attachId);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[ConnectionManager] Failed to register connection listener:', err.message);
      throw err;
    }
  }

  /**
   * 处理连接状态事件
   * @param attachId 关联ID
   * @param event 连接事件信息
   */
  private handleConnectionEvent(
    attachId: number, 
    event: accessoryAccessManager.ChannelEventInfo
  ): void {
    try {
      // 根据event中的状态码处理不同状态
      // 注意：具体的status字段需要参考API文档定义
      console.info('[ConnectionManager] Handling connection event for attachId:', attachId);

      // 更新连接状态
      this.connectionStates.set(attachId, 'event_received');

      // 这里可以根据event的具体内容执行不同的业务逻辑
      // 例如：连接成功、连接失败、连接断开等
      this.onConnectionStateChanged(attachId, event);
    } catch (error) {
      console.error('[ConnectionManager] Error handling connection event:', error);
    }
  }

  /**
   * 连接状态变化回调（可由子类或外部实现）
   * @param attachId 关联ID
   * @param event 连接事件信息
   */
  protected onConnectionStateChanged(
    attachId: number, 
    event: accessoryAccessManager.ChannelEventInfo
  ): void {
    console.info('[ConnectionManager] Connection state changed for attachId:', attachId);
    // 子类或外部可重写此方法实现自定义逻辑
  }

  /**
   * 主动连接配件
   * @param attachId 关联ID
   * @param channelType 连接通道类型（默认Wi-Fi）
   * @param serviceDesc 服务描述信息（可选）
   * @returns 操作结果
   */
  connectToAccessory(
    attachId: number,
    channelType: accessoryAccessManager.ChannelType = accessoryAccessManager.ChannelType.PARTNER_WIFI_CHANNEL,
    serviceDesc?: accessoryAccessManager.StringResourceInfo
  ): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      // 如果未提供服务描述，使用默认配置
      const desc: accessoryAccessManager.StringResourceInfo = serviceDesc || {
        bundleName: "com.huawei.accessoryDemo",
        moduleName: "EntryAbility",
        stringResourceId: $r('app.string.EntryAbility_desc').id
      };

      const connectRequest: accessoryAccessManager.ConnectRequestInfo = {
        attachId: attachId,
        channelType: channelType,
        serviceDesc: desc
      };

      let result: number = this.connectManager.connect(connectRequest);
      this.connectionStates.set(attachId, 'connecting');
      console.info('[ConnectionManager] Connect request sent for attachId:', attachId);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[ConnectionManager] Failed to connect to accessory:', err.message);
      this.connectionStates.set(attachId, 'connect_failed');
      throw err;
    }
  }

  /**
   * 断开配件连接
   * @param attachId 关联ID
   * @returns 操作结果
   */
  disconnectAccessory(attachId: number): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let result: number = this.connectManager.disconnect(attachId);
      this.connectionStates.set(attachId, 'disconnected');
      console.info('[ConnectionManager] Disconnect request sent for attachId:', attachId);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[ConnectionManager] Failed to disconnect accessory:', err.message);
      throw err;
    }
  }

  /**
   * 取消连接监听器
   * @param attachId 关联ID
   * @returns 操作结果
   */
  unregisterConnectionListener(attachId: number): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let result: number = this.connectManager.unregisterConnectListener(attachId);
      this.connectionStates.delete(attachId);
      console.info('[ConnectionManager] Connection listener unregistered for attachId:', attachId);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[ConnectionManager] Failed to unregister connection listener:', err.message);
      throw err;
    }
  }

  /**
   * 获取当前连接状态
   * @param attachId 关联ID
   * @returns 连接状态字符串
   */
  getConnectionState(attachId: number): string | undefined {
    return this.connectionStates.get(attachId);
  }

  /**
   * 执行完整的连接流程（带超时控制）
   * @param attachId 关联ID
   * @param timeout 超时时间（毫秒）
   * @returns Promise，连接成功或超时失败
   */
  async performConnectionWithTimeout(attachId: number, timeout: number = 30000): Promise<number> {
    return new Promise((resolve, reject) => {
      try {
        // 注册监听器
        this.registerConnectionListener(attachId);

        // 发送连接请求
        const result = this.connectToAccessory(attachId);

        // 设置超时定时器
        const timeoutTimer = setTimeout(() => {
          this.unregisterConnectionListener(attachId);
          reject(new Error('Connection timeout after ' + timeout + 'ms'));
        }, timeout);

        // 监听连接成功事件（伪代码，需要根据实际API定义实现）
        // 假设监听器会在连接成功时调用某个回调
        // 实际实现需要根据ChannelEventInfo的具体字段判断
        const checkConnectionTimer = setInterval(() => {
          const state = this.getConnectionState(attachId);
          if (state === 'connected') { // 假设的状态值
            clearTimeout(timeoutTimer);
            clearInterval(checkConnectionTimer);
            resolve(result);
          }
        }, 1000);

      } catch (error) {
        reject(error);
      }
    });
  }

  /**
   * 执行完整的断开流程
   * @param attachId 关联ID
   * @returns 操作结果
   */
  performDisconnect(attachId: number): number {
    try {
      // 先断开连接
      const disconnectResult = this.disconnectAccessory(attachId);

      // 然后取消监听器
      this.unregisterConnectionListener(attachId);

      console.info('[ConnectionManager] Disconnect completed for attachId:', attachId);
      return disconnectResult;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[ConnectionManager] Failed to perform disconnect:', err.message);
      throw err;
    }
  }
}

/**
 * 扩展的配件连接管理器（支持自定义事件处理）
 */
export class CustomAccessoryConnectionManager extends AccessoryConnectionManager {
  private connectionSuccessCallback?: (attachId: number) => void;
  private connectionFailedCallback?: (attachId: number, error: BusinessError) => void;
  private connectionDisconnectedCallback?: (attachId: number) => void;

  /**
   * 设置连接成功回调
   */
  setConnectionSuccessCallback(callback: (attachId: number) => void): void {
    this.connectionSuccessCallback = callback;
  }

  /**
   * 设置连接失败回调
   */
  setConnectionFailedCallback(callback: (attachId: number, error: BusinessError) => void): void {
    this.connectionFailedCallback = callback;
  }

  /**
   * 设置断开连接回调
   */
  setConnectionDisconnectedCallback(callback: (attachId: number) => void): void {
    this.connectionDisconnectedCallback = callback;
  }

  /**
   * 重写父类的状态变化处理方法
   */
  protected onConnectionStateChanged(
    attachId: number, 
    event: accessoryAccessManager.ChannelEventInfo
  ): void {
    console.info('[CustomManager] Custom connection state handler for attachId:', attachId);

    // 根据event的具体内容判断状态并调用相应回调
    // 注意：具体的判断逻辑需要根据API文档中ChannelEventInfo的字段定义实现
    // 这里使用伪代码演示

    // 假设event有status字段
    // if (event.status === 'connected') {
    //   this.connectionSuccessCallback?.(attachId);
    // } else if (event.status === 'failed') {
    //   this.connectionFailedCallback?.(attachId, new BusinessError());
    // } else if (event.status === 'disconnected') {
    //   this.connectionDisconnectedCallback?.(attachId);
    // }
  }
}

/**
 * 使用示例
 */
export async function connectionExample() {
  const connectionManager = new CustomAccessoryConnectionManager();
  const attachId = 1; // 示例attachId

  try {
    // 设置自定义回调
    connectionManager.setConnectionSuccessCallback((id) => {
      console.info('Accessory connected successfully, attachId:', id);
    });

    connectionManager.setConnectionFailedCallback((id, error) => {
      console.error('Accessory connection failed, attachId:', id, 'error:', error.message);
    });

    connectionManager.setConnectionDisconnectedCallback((id) => {
      console.info('Accessory disconnected, attachId:', id);
    });

    // 执行带超时的连接
    console.info('Starting connection for attachId:', attachId);
    const connectResult = await connectionManager.performConnectionWithTimeout(attachId, 30000);
    console.info('Connection initiated, result:', connectResult);

    // 等待一段时间后断开连接
    await new Promise(resolve => setTimeout(resolve, 10000));

    console.info('Disconnecting accessory...');
    const disconnectResult = connectionManager.performDisconnect(attachId);
    console.info('Disconnected, result:', disconnectResult);

  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('Connection operation failed:', err.message);
    
    // 清理资源
    try {
      connectionManager.performDisconnect(attachId);
    } catch (cleanupError) {
      console.error('Cleanup failed:', cleanupError);
    }
  }
}

/**
 * 批量连接管理示例
 */
export class BatchConnectionManager {
  private connectionManager: AccessoryConnectionManager;
  private activeConnections: Set<number>;

  constructor() {
    this.connectionManager = new AccessoryConnectionManager();
    this.activeConnections = new Set();
  }

  /**
   * 批量连接多个配件
   * @param attachIds 关联ID列表
   * @returns 成功连接的数量
   */
  async batchConnect(attachIds: number[]): Promise<number> {
    let successCount = 0;
    const maxConcurrent = 5; // 最大并发连接数

    try {
      // 分批连接，避免并发过多
      for (let i = 0; i < attachIds.length; i += maxConcurrent) {
        const batch = attachIds.slice(i, i + maxConcurrent);
        
        const promises = batch.map(async (attachId) => {
          try {
            await this.connectionManager.performConnectionWithTimeout(attachId, 30000);
            this.activeConnections.add(attachId);
            return true;
          } catch (error) {
            console.warn(`Failed to connect attachId ${attachId}:`, error);
            return false;
          }
        });

        const results = await Promise.all(promises);
        successCount += results.filter(r => r).length;
      }

      console.info('[BatchManager] Batch connect completed, success count:', successCount);
      return successCount;
    } catch (error) {
      console.error('[BatchManager] Batch connect failed:', error);
      throw error;
    }
  }

  /**
   * 批量断开所有连接
   */
  async batchDisconnect(): Promise<number> {
    let successCount = 0;

    try {
      const promises = Array.from(this.activeConnections).map(async (attachId) => {
        try {
          this.connectionManager.performDisconnect(attachId);
          return true;
        } catch (error) {
          console.warn(`Failed to disconnect attachId ${attachId}:`, error);
          return false;
        }
      });

      const results = await Promise.all(promises);
      successCount = results.filter(r => r).length;
      this.activeConnections.clear();

      console.info('[BatchManager] Batch disconnect completed, success count:', successCount);
      return successCount;
    } catch (error) {
      console.error('[BatchManager] Batch disconnect failed:', error);
      throw error;
    }
  }

  /**
   * 获取当前活跃连接数
   */
  getActiveConnectionCount(): number {
    return this.activeConnections.size;
  }
}

/**
 * 批量连接使用示例
 */
export async function batchConnectionExample() {
  const batchManager = new BatchConnectionManager();
  const attachIds = [1, 2, 3, 4, 5, 6, 7, 8]; // 示例attachIds

  try {
    console.info('Starting batch connection...');
    const connectedCount = await batchManager.batchConnect(attachIds);
    console.info(`Successfully connected ${connectedCount} accessories`);

    // 查看活跃连接数
    console.info('Active connections:', batchManager.getActiveConnectionCount());

    // 等待一段时间
    await new Promise(resolve => setTimeout(resolve, 15000));

    // 批量断开
    console.info('Starting batch disconnect...');
    const disconnectedCount = await batchManager.batchDisconnect();
    console.info(`Successfully disconnected ${disconnectedCount} accessories`);

  } catch (error) {
    console.error('Batch operation failed:', error);
    
    // 确保清理所有连接
    await batchManager.batchDisconnect();
  }
}