import { mechanicManager } from '@kit.MechanicKit';
import { BusinessError } from '@kit.BasicServicesKit';

export interface SetupResult {
  success: boolean;
  reason?: string;
  suggestion?: string;
  deviceCount?: number;
}

export class CameraTrackingController {
  private trackingEnabled: boolean = false;
  private currentLayout: mechanicManager.CameraTrackingLayout = mechanicManager.CameraTrackingLayout.DEFAULT;
  private trackingStateCallback: ((eventInfo: mechanicManager.TrackingEventInfo) => void) | undefined;

  async enableTracking(): Promise<boolean> {
    try {
      // 检查跟踪状态
      const isEnabled = mechanicManager.getCameraTrackingEnabled();
      console.info('Current tracking status:', isEnabled);

      if (!isEnabled) {
        // 开启摄像头跟踪
        mechanicManager.setCameraTrackingEnabled(true);
        console.info('Camera tracking enabled successfully');
        this.trackingEnabled = true;
      } else {
        console.info('Tracking already enabled');
      }

      this.setupTrackingStateListener();

      return true;
    } catch (err) {
      const message = err instanceof Error ? err.message : JSON.stringify(err);
      console.error(`Failed to enable camera tracking: ${message}`);

      const code = (err as BusinessError).code;
      if (code === 33300002) {
        console.error('Device not connected. Please check Bluetooth connection.');
      } else if (code === 33300003) {
        console.error('Feature not supported. Camera driver does not support target detection.');
      }

      return false;
    }
  }

  async disableTracking(): Promise<boolean> {
    try {
      const isEnabled = mechanicManager.getCameraTrackingEnabled();

      if (isEnabled) {
        mechanicManager.setCameraTrackingEnabled(false);
        console.info('Camera tracking disabled successfully');
        this.trackingEnabled = false;
      } else {
        console.info('Tracking already disabled');
      }

      return true;
    } catch (err) {
      const message = err instanceof Error ? err.message : JSON.stringify(err);
      console.error(`Failed to disable camera tracking: ${message}`);
      return false;
    }
  }

  private setupTrackingStateListener(): void {
    this.trackingStateCallback = (eventInfo: mechanicManager.TrackingEventInfo) => {
      switch (eventInfo.event) {
        case mechanicManager.TrackingEvent.CAMERA_TRACKING_USER_ENABLED:
          console.info('User enabled camera tracking');
          this.handleTrackingEnabled();
          break;

        case mechanicManager.TrackingEvent.CAMERA_TRACKING_USER_DISABLED:
          console.info('User disabled camera tracking');
          this.handleTrackingDisabled();
          break;

        case mechanicManager.TrackingEvent.CAMERA_TRACKING_LAYOUT_CHANGED:
          console.info('Tracking layout changed');
          this.handleLayoutChanged();
          break;
      }
    };

    // 注册跟踪状态监听
    mechanicManager.on('trackingStateChange', this.trackingStateCallback);
    console.info('Tracking state listener registered');
  }

  private handleTrackingEnabled(): void {
    this.trackingEnabled = true;
    console.info('Tracking enabled event handled');
  }

  private handleTrackingDisabled(): void {
    this.trackingEnabled = false;
    console.info('Tracking disabled event handled');
  }

  private handleLayoutChanged(): void {
    try {
      // 获取新的跟踪布局
      const newLayout = mechanicManager.getCameraTrackingLayout();
      console.info('New Tracking Layout:', newLayout);
      this.currentLayout = newLayout;
    } catch (err) {
      const message = err instanceof Error ? err.message : JSON.stringify(err);
      console.error(`Failed to get new layout: ${message}`);
    }
  }

  getCurrentLayout(): mechanicManager.CameraTrackingLayout {
    try {
      const layout = mechanicManager.getCameraTrackingLayout();
      console.info('Current tracking layout:', layout);
      this.currentLayout = layout;
      return layout;
    } catch (err) {
      const message = err instanceof Error ? err.message : JSON.stringify(err);
      console.error(`Failed to get tracking layout: ${message}`);
      return mechanicManager.CameraTrackingLayout.DEFAULT;
    }
  }

  isTrackingEnabled(): boolean {
    return this.trackingEnabled;
  }

  cleanup(): void {
    if (this.trackingStateCallback) {
      // 取消跟踪状态监听
      mechanicManager.off('trackingStateChange', this.trackingStateCallback);
      console.info('Tracking state listener unregistered');
    }

    this.trackingEnabled = false;
    console.info('Camera Tracking Controller cleaned up');
  }
}

export function createTrackingController(): CameraTrackingController {
  return new CameraTrackingController();
}

export async function setupCameraTracking(): Promise<SetupResult> {
  try {
    const devices = mechanicManager.getAttachedMechDevices();
    if (devices.length === 0) {
      console.warn('No devices connected');
      const noDevice: SetupResult = { success: false, reason: 'no_device' };
      return noDevice;
    }

    // 筛选GIMBAL设备
    const gimbalDevices = devices.filter(
      d => d.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE
    );
    if (gimbalDevices.length === 0) {
      console.warn('No gimbal devices available');
      const noGimbal: SetupResult = { success: false, reason: 'no_gimbal' };
      return noGimbal;
    }

    mechanicManager.setCameraTrackingEnabled(true);
    console.info('Tracking enabled');

    const ok: SetupResult = { success: true, deviceCount: gimbalDevices.length };
    return ok;
  } catch (err) {
    const message = err instanceof Error ? err.message : JSON.stringify(err);
    console.error(`Setup failed: ${message}`);

    const code = (err as BusinessError).code;
    let result: SetupResult;
    if (code === 33300001) {
      console.error('Service exception. Try restarting the device.');
      result = { success: false, reason: 'service_error', suggestion: 'restart' };
    } else if (code === 33300002) {
      console.error('Device not connected. Check Bluetooth connection.');
      result = { success: false, reason: 'not_connected', suggestion: 'check_bluetooth' };
    } else if (code === 33300003) {
      console.error('Feature not supported. Upgrade camera driver or change device.');
      result = { success: false, reason: 'not_supported', suggestion: 'upgrade_driver' };
    } else {
      result = { success: false, reason: 'unknown_error' };
    }
    return result;
  }
}
