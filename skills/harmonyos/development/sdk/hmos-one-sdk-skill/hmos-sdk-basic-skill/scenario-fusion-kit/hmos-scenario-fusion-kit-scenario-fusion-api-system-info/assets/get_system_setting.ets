// 导入Scenario Fusion Kit模块以及相关公共模块
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'SystemSetting';
const DOMAIN = 0x0000;

export function getSystemSettingExample(): void {
  hilog.info(DOMAIN, TAG, '=== getSystemSetting Example ===');
  
  try {
    // 定义要获取的系统设置属性数组
    const settingArray: atomicService.SystemSettingType[] = [
      'bluetoothEnabled',   // 蓝牙系统开关
      'locationEnabled',    // 地理位置的系统开关
      'wifiEnabled',        // Wi-Fi的系统开关
      'deviceOrientation'   // 设备当前显示的方向
    ];
    
    // 调用该方法获取系统设置属性，包括蓝牙、位置、Wi-Fi状态和设备方向信息
    const settingInfo = atomicService.getSystemSetting(settingArray);
    
    hilog.info(DOMAIN, TAG, 'Succeeded in getting system setting info');
    
    hilog.info(DOMAIN, TAG, '--- System Settings ---');
    hilog.info(DOMAIN, TAG, 'Bluetooth Enabled: %{public}s', String(settingInfo.bluetoothEnabled ?? false));
    hilog.info(DOMAIN, TAG, 'Location Enabled: %{public}s', String(settingInfo.locationEnabled ?? false));
    hilog.info(DOMAIN, TAG, 'WiFi Enabled: %{public}s', String(settingInfo.wifiEnabled ?? false));
    hilog.info(DOMAIN, TAG, 'Device Orientation: %{public}s', settingInfo.deviceOrientation ?? 'Unknown');
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get system setting');
    hilog.error(DOMAIN, TAG, 'Error code: %{public}d', error.code);
    hilog.error(DOMAIN, TAG, 'Error message: %{public}s', error.message);
  }
}

export function getBluetoothStatus(): boolean {
  hilog.info(DOMAIN, TAG, '=== Get Bluetooth Status ===');
  
  try {
    const settingInfo = atomicService.getSystemSetting(['bluetoothEnabled']);
    const isEnabled = settingInfo.bluetoothEnabled ?? false;
    
    hilog.info(DOMAIN, TAG, 'Bluetooth is %{public}s', isEnabled ? 'enabled' : 'disabled');
    return isEnabled;
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get bluetooth status: %{public}s', error.message);
    return false;
  }
}

export function getWifiStatus(): boolean {
  hilog.info(DOMAIN, TAG, '=== Get WiFi Status ===');
  
  try {
    const settingInfo = atomicService.getSystemSetting(['wifiEnabled']);
    const isEnabled = settingInfo.wifiEnabled ?? false;
    
    hilog.info(DOMAIN, TAG, 'WiFi is %{public}s', isEnabled ? 'enabled' : 'disabled');
    return isEnabled;
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get WiFi status: %{public}s', error.message);
    return false;
  }
}

export function getLocationStatus(): boolean {
  hilog.info(DOMAIN, TAG, '=== Get Location Status ===');
  
  try {
    const settingInfo = atomicService.getSystemSetting(['locationEnabled']);
    const isEnabled = settingInfo.locationEnabled ?? false;
    
    hilog.info(DOMAIN, TAG, 'Location is %{public}s', isEnabled ? 'enabled' : 'disabled');
    return isEnabled;
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get location status: %{public}s', error.message);
    return false;
  }
}

export function getDeviceOrientation(): string {
  hilog.info(DOMAIN, TAG, '=== Get Device Orientation ===');
  
  try {
    const settingInfo = atomicService.getSystemSetting(['deviceOrientation']);
    const orientation = settingInfo.deviceOrientation ?? 'unknown';
    
    hilog.info(DOMAIN, TAG, 'Device orientation: %{public}s', orientation);
    return orientation;
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get device orientation: %{public}s', error.message);
    return 'unknown';
  }
}

export function checkAllSystemSettings(): void {
  hilog.info(DOMAIN, TAG, '=== Check All System Settings ===');
  
  const settings = atomicService.getSystemSetting();
  
  if (settings) {
    const bluetoothStatus = settings.bluetoothEnabled ? 'ON' : 'OFF';
    const wifiStatus = settings.wifiEnabled ? 'ON' : 'OFF';
    const locationStatus = settings.locationEnabled ? 'ON' : 'OFF';
    const orientation = settings.deviceOrientation ?? 'Unknown';
    
    hilog.info(DOMAIN, TAG, 'System Status Summary:');
    hilog.info(DOMAIN, TAG, '  Bluetooth: %{public}s', bluetoothStatus);
    hilog.info(DOMAIN, TAG, '  WiFi: %{public}s', wifiStatus);
    hilog.info(DOMAIN, TAG, '  Location: %{public}s', locationStatus);
    hilog.info(DOMAIN, TAG, '  Orientation: %{public}s', orientation);
  }
}

export function monitorSystemSettings(): void {
  hilog.info(DOMAIN, TAG, '=== Monitoring System Settings ===');
  
  setInterval(() => {
    try {
      const settings = atomicService.getSystemSetting();
      
      hilog.info(DOMAIN, TAG, 'Bluetooth: %{public}s, WiFi: %{public}s, Location: %{public}s',
        String(settings.bluetoothEnabled ?? false),
        String(settings.wifiEnabled ?? false),
        String(settings.locationEnabled ?? false));
        
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Error monitoring settings: %{public}s', error.message);
    }
  }, 5000);
}