/**
 * 配件接入完整示例代码
 * 演示配件设备发现、接入、管理流程
 */
import { accessoryAccessManager } from '@kit.AccessoryKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 配件管理器类
 * 封装配件接入、管理、连接等核心功能
 */
export class AccessoryManager {
  private accessoryManager: accessoryAccessManager.AccessManager;
  private connectManager: accessoryAccessManager.ConnectManager;
  private connectionCallbacks: Map<number, (event: accessoryAccessManager.ChannelEventInfo) => void>;

  constructor() {
    this.accessoryManager = new accessoryAccessManager.AccessManager();
    this.connectManager = new accessoryAccessManager.ConnectManager();
    this.connectionCallbacks = new Map();
  }

  /**
   * 创建配件设备展示图片
   * @returns PixelMap对象
   */
  async createPixelMap(): Promise<image.PixelMap> {
    const color: ArrayBuffer = new ArrayBuffer(96);
    let bufferArr: Uint8Array = new Uint8Array(color);
    for (let i = 0; i < bufferArr.length; i++) {
      bufferArr[i] = 0x80;
    }

    let opts: image.InitializationOptions = {
      editable: true,
      pixelFormat: image.PixelMapFormat.BGRA_8888,
      size: { height: 4, width: 6 },
      alphaType: image.AlphaType.UNPREMUL
    };

    try {
      const pixelMap = await image.createPixelMap(color, opts);
      console.info('[AccessoryManager] PixelMap created successfully');
      return pixelMap;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] Failed to create PixelMap:', err.message);
      throw err;
    }
  }

  /**
   * 接入配件设备
   * @param bleAddress BLE地址
   * @param displayName 设备展示名称
   * @param productId 产品编号
   * @param callback 接入状态回调
   * @returns 接入结果
   */
  async showAccessoryPicker(
    bleAddress: string,
    displayName: string,
    productId: string,
    callback: (event: accessoryAccessManager.AccessEventInfo) => void
  ): Promise<number> {
    try {
      // 参数校验
      if (!bleAddress || !displayName || !productId) {
        throw new Error('Invalid parameters: bleAddress, displayName and productId are required');
      }

      if (displayName.length > 64) {
        throw new Error('DisplayName length must not exceed 64 characters');
      }

      // 创建展示图片
      const pixelMap = await this.createPixelMap();

      // 配置被唤醒应用信息
      let briefDesc: accessoryAccessManager.StringResourceInfo = {
        'bundleName': 'com.huawei.accessoryDemo',
        'moduleName': 'EntryAbility',
        'stringResourceId': $r('app.string.EntryAbility_desc').id
      };

      let wakeupInfo: accessoryAccessManager.WakeupInfo = {
        'wakeupType': accessoryAccessManager.WakeupType.START_ABILITY_BY_CALL,
        'bundleName': 'com.huawei.accessoryDemo',
        'abilityName': 'EntryAbility',
        'briefDesc': briefDesc
      };

      let serviceInfo: Array<accessoryAccessManager.ServiceInfo> = [
        {
          serviceName: accessoryAccessManager.ServiceName.PARTNER_APP_ACCESSORY_COLLABORATION,
          parameters: {
            serviceName: wakeupInfo
          }
        }
      ];

      // 定义配件信息
      let items: Array<accessoryAccessManager.PickerItemInfo> = [
        {
          discoveryType: accessoryAccessManager.DiscoveryType.PARTNER_BLE_CONNECT,
          hasScreen: true,
          bleAddress: bleAddress,
          bleMtuSize: 512,
          productId: productId,
          subProductId: 'subProductId',
          displayName: displayName,
          displayImage: pixelMap,
          requestAttachServiceInfo: serviceInfo
        }
      ];

      // 执行接入
      let result: number = this.accessoryManager.showAccessPicker(items, 
        (event: accessoryAccessManager.AccessEventInfo) => {
          if (!event) {
            console.error('[AccessoryManager] Access event is null');
            return;
          }
          console.info('[AccessoryManager] Access event received:', JSON.stringify(event));
          callback(event);
        }
      );

      console.info('[AccessoryManager] showAccessPicker succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] showAccessoryPicker failed:', err.message);
      throw err;
    }
  }

  /**
   * 重命名配件设备
   * @param accessoryId 配件ID
   * @param displayName 新的展示名称
   * @returns 操作结果
   */
  renameAccessory(accessoryId: string, displayName: string): number {
    try {
      if (!accessoryId || !displayName) {
        throw new Error('Invalid parameters: accessoryId and displayName are required');
      }

      if (displayName.length > 64) {
        throw new Error('DisplayName length must not exceed 64 characters');
      }

      let result: number = this.accessoryManager.modifyDisplayName(accessoryId, displayName);
      console.info('[AccessoryManager] renameAccessory succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] renameAccessory failed:', err.message);
      throw err;
    }
  }

  /**
   * 查询已关联的配件和服务信息
   * @returns 已关联配件列表
   */
  queryAttachedServices(): Array<accessoryAccessManager.AttachServiceInfo> {
    try {
      let resultArr: Array<accessoryAccessManager.AttachServiceInfo> = 
        this.accessoryManager.queryAttachedService();
      console.info('[AccessoryManager] queryAttachedServices succeeded, count:', resultArr.length);
      return resultArr;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] queryAttachedServices failed:', err.message);
      throw err;
    }
  }

  /**
   * 移除配件关联
   * @param attachId 关联ID
   * @param callback 移除状态回调
   * @returns 操作结果
   */
  detachAccessory(
    attachId: number, 
    callback: (event: accessoryAccessManager.DetachServiceEvent) => void
  ): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let result: number = this.accessoryManager.detachService(attachId, 
        (event: accessoryAccessManager.DetachServiceEvent) => {
          if (!event) {
            console.error('[AccessoryManager] Detach service event is null');
            return;
          }
          console.info('[AccessoryManager] Detach service event received:', JSON.stringify(event));
          callback(event);
        }
      );

      console.info('[AccessoryManager] detachAccessory succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] detachAccessory failed:', err.message);
      throw err;
    }
  }

  /**
   * 注册连接监听器
   * @param attachId 关联ID
   * @param callback 连接状态回调
   * @returns 操作结果
   */
  registerConnection(
    attachId: number, 
    callback: (event: accessoryAccessManager.ChannelEventInfo) => void
  ): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let result: number = this.connectManager.registerConnectListener(attachId, callback);
      this.connectionCallbacks.set(attachId, callback);
      console.info('[AccessoryManager] registerConnection succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] registerConnection failed:', err.message);
      throw err;
    }
  }

  /**
   * 取消连接监听器
   * @param attachId 关联ID
   * @returns 操作结果
   */
  unregisterConnection(attachId: number): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let result: number = this.connectManager.unregisterConnectListener(attachId);
      this.connectionCallbacks.delete(attachId);
      console.info('[AccessoryManager] unregisterConnection succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] unregisterConnection failed:', err.message);
      throw err;
    }
  }

  /**
   * 连接配件
   * @param attachId 关联ID
   * @param channelType 连接通道类型
   * @returns 操作结果
   */
  connectToAccessory(
    attachId: number, 
    channelType: accessoryAccessManager.ChannelType = accessoryAccessManager.ChannelType.PARTNER_WIFI_CHANNEL
  ): number {
    try {
      if (attachId < 0) {
        throw new Error('Invalid parameter: attachId must be non-negative');
      }

      let shareDesc: accessoryAccessManager.StringResourceInfo = {
        bundleName: "com.huawei.accessoryDemo",
        moduleName: "EntryAbility",
        stringResourceId: $r('app.string.EntryAbility_desc').id
      };

      let info: accessoryAccessManager.ConnectRequestInfo = {
        attachId: attachId,
        channelType: channelType,
        serviceDesc: shareDesc
      };

      let result: number = this.connectManager.connect(info);
      console.info('[AccessoryManager] connectToAccessory succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] connectToAccessory failed:', err.message);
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
      this.connectionCallbacks.delete(attachId);
      console.info('[AccessoryManager] disconnectAccessory succeeded, result:', result);
      return result;
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error('[AccessoryManager] disconnectAccessory failed:', err.message);
      throw err;
    }
  }

  /**
   * 带重试机制的连接
   * @param attachId 关联ID
   * @param maxRetries 最大重试次数
   * @param retryDelay 重试间隔（毫秒）
   * @returns 操作结果
   */
  async connectWithRetry(
    attachId: number, 
    maxRetries: number = 3, 
    retryDelay: number = 5000
  ): Promise<number> {
    let lastError: BusinessError | null = null;

    for (let i = 0; i < maxRetries; i++) {
      try {
        let result = this.connectToAccessory(attachId);
        console.info(`[AccessoryManager] Connection succeeded on attempt ${i + 1}`);
        return result;
      } catch (error) {
        lastError = error as BusinessError;
        console.warn(`[AccessoryManager] Connection attempt ${i + 1} failed:`, lastError.message);

        if (i < maxRetries - 1) {
          await new Promise(resolve => setTimeout(resolve, retryDelay));
        }
      }
    }

    console.error('[AccessoryManager] All connection attempts failed');
    throw lastError;
  }
}

/**
 * 使用示例
 */
export async function accessoryAccessExample() {
  const accessoryManager = new AccessoryManager();

  try {
    // 1. 接入配件设备
    const result = await accessoryManager.showAccessoryPicker(
      'XX:XX:XX:XX:XX:XX',
      '智能配件设备',
      'productId1',
      (event) => {
        console.info('Accessory access event:', JSON.stringify(event));
      }
    );
    console.info('Accessory picker result:', result);

    // 2. 查询已关联配件
    const attachedServices = accessoryManager.queryAttachedServices();
    console.info('Attached services:', attachedServices.length);

    if (attachedServices.length > 0) {
      const attachId = attachedServices[0].attachId;

      // 3. 注册连接监听器
      accessoryManager.registerConnection(attachId, (event) => {
        console.info('Connection event:', JSON.stringify(event));
      });

      // 4. 连接配件
      const connectResult = await accessoryManager.connectWithRetry(attachId, 3, 5000);
      console.info('Connect result:', connectResult);

      // 5. 重命名配件
      const renameResult = accessoryManager.renameAccessory(
        attachedServices[0].accessoryId,
        '我的智能配件'
      );
      console.info('Rename result:', renameResult);

      // 6. 断开连接
      setTimeout(() => {
        accessoryManager.disconnectAccessory(attachId);
        accessoryManager.unregisterConnection(attachId);
      }, 10000);
    }
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('Accessory operation failed:', err.message);
  }
}