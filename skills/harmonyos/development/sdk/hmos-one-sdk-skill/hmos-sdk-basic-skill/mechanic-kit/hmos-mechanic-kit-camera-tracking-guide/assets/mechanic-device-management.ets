import { mechanicManager } from '@kit.MechanicKit';

let savedMechanicIds: number[] = [];
let attachStateChangeCallback: ((info: mechanicManager.AttachStateChangeInfo) => void) | undefined;

export class MechanicDeviceManager {
  private isInitialized: boolean = false;

  async initialize(): Promise<void> {
    try {
      console.info('Initializing Mechanic Device Manager...');

      const devices = mechanicManager.getAttachedMechDevices();
      console.info('Connected devices:', devices);

      devices.forEach(device => {
        console.info(`Device ID: ${device.mechId}`);
        console.info(`Device Name: ${device.mechName}`);
        console.info(`Device Type: ${device.mechDeviceType}`);

        // 筛选并保存GIMBAL_DEVICE类型设备ID
        if (device.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE) {
          savedMechanicIds.push(device.mechId);
          console.info(`GIMBAL_TYPE device saved ID: ${device.mechId}`);
        } else {
          console.info(`Skip non-gimbal devices: ${device.mechId}`);
        }
      });

      console.info('List of saved gimbal device IDs:', savedMechanicIds);

      this.setupDeviceStateListener();
      this.isInitialized = true;

      console.info('Mechanic Device Manager initialized successfully');
    } catch (err) {
      const message = err instanceof Error ? err.message : JSON.stringify(err);
      // 错误码33300001: 服务异常,建议重启设备或重新连接
      console.error(`Error initializing device manager: ${message}`);
      throw new Error(`Failed to initialize MechanicDeviceManager: ${message}`);
    }
  }

  private setupDeviceStateListener(): void {
    attachStateChangeCallback = (info: mechanicManager.AttachStateChangeInfo) => {
      if (info.state === mechanicManager.AttachState.ATTACHED) {
        console.info('Device attached:', info.mechInfo);
        this.handleDeviceAttached(info.mechInfo);
      } else if (info.state === mechanicManager.AttachState.DETACHED) {
        console.info('Device detached:', info.mechInfo);
        this.handleDeviceDetached(info.mechInfo);
      }
    };

    // 注册监听
    mechanicManager.on('attachStateChange', attachStateChangeCallback);
    console.info('Device state listener registered');
  }

  private handleDeviceAttached(mechInfo: mechanicManager.MechInfo): void {
    console.info(`New device is connected: ${mechInfo.mechName} (ID: ${mechInfo.mechId})`);

    // 仅保存GIMBAL_DEVICE类型设备
    if (mechInfo.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE) {
      savedMechanicIds.push(mechInfo.mechId);
      console.info('Gimbal device added to saved list');
    } else {
      console.info('Non-gimbal device ignored');
    }
  }

  private handleDeviceDetached(mechInfo: mechanicManager.MechInfo): void {
    console.info(`Device disconnected: ${mechInfo.mechName} (ID: ${mechInfo.mechId})`);

    savedMechanicIds = savedMechanicIds.filter(id => id !== mechInfo.mechId);
    console.info('Device removed from saved list');
  }

  getAvailableGimbalDevices(): number[] {
    return savedMechanicIds;
  }

  hasAvailableDevices(): boolean {
    return savedMechanicIds.length > 0;
  }

  cleanup(): void {
    if (attachStateChangeCallback) {
      // 取消连接状态的监听
      mechanicManager.off('attachStateChange', attachStateChangeCallback);
      console.info('Device state listener unregistered');
    }

    savedMechanicIds = [];
    this.isInitialized = false;
    console.info('Mechanic Device Manager cleaned up');
  }

  isManagerInitialized(): boolean {
    return this.isInitialized;
  }
}

export function createDeviceManager(): MechanicDeviceManager {
  return new MechanicDeviceManager();
}
