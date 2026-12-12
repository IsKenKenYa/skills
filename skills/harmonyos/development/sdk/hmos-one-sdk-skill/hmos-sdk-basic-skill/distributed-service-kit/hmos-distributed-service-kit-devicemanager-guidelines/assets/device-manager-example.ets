import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = '[DeviceManagerExample]';
const DOMAIN = 0xFF00;

class DeviceManagerExample {
  private deviceManager: distributedDeviceManager.DeviceManager | undefined = undefined;
  private discoveredDevices: distributedDeviceManager.DeviceBasicInfo[] = [];
  private availableDevices: distributedDeviceManager.DeviceBasicInfo[] = [];
  private context: common.UIAbilityContext;
  
  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }
  
  async initialize(): Promise<boolean> {
    hilog.info(DOMAIN, TAG, 'Initialize device manager');
    
    const hasPermission = await this.requestPermission();
    if (!hasPermission) {
      hilog.error(DOMAIN, TAG, 'Permission denied');
      return false;
    }
    
    try {
      // 创建设备管理实例，传入应用Bundle名称（长度1~255字符），作为分布式设备管理方法的调用入口
      this.deviceManager = distributedDeviceManager.createDeviceManager(
        this.context.abilityInfo.bundleName
      );
      hilog.info(DOMAIN, TAG, 'Create device manager success');
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Create failed: ${error.message}`);
      return false;
    }
  }
  
  // 动态申请ohos.permission.DISTRIBUTED_DATASYNC权限，需用户授权
  private async requestPermission(): Promise<boolean> {
    const permission: Permissions = 'ohos.permission.DISTRIBUTED_DATASYNC';
    const atManager = abilityAccessCtrl.createAtManager();
    
    try {
      const grantStatus = await atManager.checkAccessToken(
        this.context.applicationInfo.accessTokenId,
        permission
      );
      
      if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
        hilog.info(DOMAIN, TAG, 'Permission already granted');
        return true;
      }
      
      const result = await atManager.requestPermissionsFromUser(
        this.context,
        [permission]
      );
      
      if (result.authResults[0] === 0) {
        hilog.info(DOMAIN, TAG, 'Permission granted by user');
        return true;
      } else {
        hilog.error(DOMAIN, TAG, 'Permission denied by user');
        return false;
      }
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Request permission failed: ${error.message}`);
      return false;
    }
  }
  
  startDeviceDiscovery(): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    hilog.info(DOMAIN, TAG, 'Start device discovery');
    
    // 发现周边同局域网或者开启蓝牙的设备
    this.deviceManager.on('discoverSuccess', (data) => {
      if (data && data.device) {
        hilog.info(DOMAIN, TAG, `Device discovered: ${data.device.deviceName}`);
        this.discoveredDevices.push(data.device);
      }
    });
    
    // 注册发现失败回调
    this.deviceManager.on('discoverFailure', (data) => {
      hilog.error(DOMAIN, TAG, `Discovery failed: reason=${data.reason}`);
    });
    
    // discoverTargetType值为1，表示发现目标默认为设备
    const discoverParam: Record<string, number> = {
      'discoverTargetType': 1
    };
    
    try {
      // 开始发现设备，发现状态持续2分钟，超时自动停止，最多发现99个设备
      this.deviceManager.startDiscovering(discoverParam);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Start discovery failed: ${error.message}`);
    }
  }
  
  stopDeviceDiscovery(): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    hilog.info(DOMAIN, TAG, 'Stop device discovery');
    
    try {
      this.deviceManager.stopDiscovering();
      this.deviceManager.off('discoverSuccess');
      this.deviceManager.off('discoverFailure');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Stop discovery failed: ${error.message}`);
    }
  }
  
  async bindDevice(deviceId: string): Promise<boolean> {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return false;
    }
    
    hilog.info(DOMAIN, TAG, `Bind device: ${deviceId}`);
    
    // bindType为1表示PIN码认证；targetPkgName为绑定目标包名，appName为应用名称
    const bindParam: Record<string, string | number> = {
      'bindType': 1,
      'targetPkgName': this.context.abilityInfo.bundleName,
      'appName': 'DeviceManagerExample',
      'appOperation': 'Device Binding',
      'customDescription': 'Please confirm device binding'
    };
    
    return new Promise((resolve) => {
      try {
        // 对不可信设备进行认证绑定，建立可信关系
        this.deviceManager!.bindTarget(deviceId, bindParam, (err, data) => {
          if (err) {
            hilog.error(DOMAIN, TAG, `Bind failed: ${err.message}`);
            resolve(false);
          } else {
            hilog.info(DOMAIN, TAG, `Bind success: ${data.deviceId}`);
            resolve(true);
          }
        });
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        hilog.error(DOMAIN, TAG, `Bind exception: ${error.message}`);
        resolve(false);
      }
    });
  }
  
  unbindDevice(deviceId: string): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    hilog.info(DOMAIN, TAG, `Unbind device: ${deviceId}`);
    
    try {
      // 解除设备绑定关系
      this.deviceManager.unbindTarget(deviceId);
      hilog.info(DOMAIN, TAG, 'Unbind success');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Unbind failed: ${error.message}`);
    }
  }
  
  getAvailableDevices(): distributedDeviceManager.DeviceBasicInfo[] {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return [];
    }
    
    try {
      // 同步获取所有可信设备列表，需要ohos.permission.DISTRIBUTED_DATASYNC权限
      this.availableDevices = this.deviceManager.getAvailableDeviceListSync();
      hilog.info(DOMAIN, TAG, `Get ${this.availableDevices.length} available devices`);
      return this.availableDevices;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Get available devices failed: ${error.message}`);
      return [];
    }
  }
  
  getLocalDeviceInfo(): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    try {
      // 获取本地设备网络标识
      const networkId = this.deviceManager.getLocalDeviceNetworkId();
      // 获取本地设备名称
      const deviceName = this.deviceManager.getLocalDeviceName();
      // 获取本地设备类型
      const deviceType = this.deviceManager.getLocalDeviceType();
      // 获取本地设备id，实际值为udid-hash与appid和盐值基于sha256方式进行混淆后的值
      const deviceId = this.deviceManager.getLocalDeviceId();
      
      hilog.info(DOMAIN, TAG, `Local device info:`);
      hilog.info(DOMAIN, TAG, `  networkId: ${networkId}`);
      hilog.info(DOMAIN, TAG, `  deviceName: ${deviceName}`);
      hilog.info(DOMAIN, TAG, `  deviceType: ${deviceType}`);
      hilog.info(DOMAIN, TAG, `  deviceId: ${deviceId}`);
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Get local device info failed: ${error.message}`);
    }
  }
  
  registerDeviceStateListener(): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    hilog.info(DOMAIN, TAG, 'Register device state listener');
    
    try {
      // 监听设备上下线状态变化
      this.deviceManager.on('deviceStateChange', (data) => {
        if (!data) {
          return;
        }
        
        hilog.info(DOMAIN, TAG, `Device state changed: action=${data.action}`);
        
        // AVAILABLE表示设备可用状态，设备间信息已在分布式数据中同步完成，可以运行分布式业务
        if (data.action === distributedDeviceManager.DeviceStateChange.AVAILABLE) {
          hilog.info(DOMAIN, TAG, `Device online: ${data.device.deviceName}`);
        } else if (data.action === distributedDeviceManager.DeviceStateChange.UNAVAILABLE) {
          // UNAVAILABLE表示设备物理下线
          hilog.info(DOMAIN, TAG, `Device offline: ${data.device.deviceName}`);
        }
      });
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Register state listener failed: ${error.message}`);
    }
  }
  
  unregisterDeviceStateListener(): void {
    if (!this.deviceManager) {
      hilog.error(DOMAIN, TAG, 'Device manager not initialized');
      return;
    }
    
    hilog.info(DOMAIN, TAG, 'Unregister device state listener');
    
    try {
      this.deviceManager.off('deviceStateChange');
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Unregister state listener failed: ${error.message}`);
    }
  }
  
  getDiscoveredDevices(): distributedDeviceManager.DeviceBasicInfo[] {
    return this.discoveredDevices;
  }
  
  release(): void {
    hilog.info(DOMAIN, TAG, 'Release device manager');
    
    this.stopDeviceDiscovery();
    this.unregisterDeviceStateListener();
    
    if (this.deviceManager) {
      try {
        // 设备管理实例不再使用后释放DeviceManager实例
        distributedDeviceManager.releaseDeviceManager(this.deviceManager);
        this.deviceManager = undefined;
        hilog.info(DOMAIN, TAG, 'Release success');
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        hilog.error(DOMAIN, TAG, `Release failed: ${error.message}`);
      }
    }
  }
}

export { DeviceManagerExample };