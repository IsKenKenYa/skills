// 导入Scenario Fusion Kit模块以及相关公共模块
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'SystemInfoSync';
const DOMAIN = 0x0000;

export function getSystemInfoSyncExample(): void {
  hilog.info(DOMAIN, TAG, '=== getSystemInfoSync Example ===');
  
  try {
    // 定义需要获取的系统信息属性数组
    const systemInfoArray: atomicService.SystemInfoType[] = [
      'brand',              // 设备品牌
      'deviceModel',        // 设备型号
      'screenWidth',        // 屏幕宽度
      'screenHeight',       // 屏幕高度
      'language',           // 系统语言
      'osFullName',         // 系统版本
      'fontSizeSetting',    // 字体大小设置
      'sdkApiVersion',      // SDK API版本
      'bluetoothEnabled',   // 蓝牙开关状态
      'wifiEnabled',        // WiFi开关状态
      'locationEnabled',    // 定位开关状态
      'deviceOrientation',  // 设备方向
      'theme'               // 主题模式
    ];
    
    // 调用同步API获取设备、网络状态、屏幕、语言、主题等系统信息
    // getSystemInfoSync不支持获取windowWidth、windowHeight、statusBarHeight、screenSafeArea属性
    const systemInfo = atomicService.getSystemInfoSync(systemInfoArray);
    
    hilog.info(DOMAIN, TAG, 'Succeeded in getting system info');
    
    hilog.info(DOMAIN, TAG, '--- Device Information ---');
    hilog.info(DOMAIN, TAG, 'Brand: %{public}s', systemInfo.brand ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'Model: %{public}s', systemInfo.deviceModel ?? 'Unknown');
    
    hilog.info(DOMAIN, TAG, '--- Screen Information ---');
    hilog.info(DOMAIN, TAG, 'Screen: %{public}d x %{public}d',
      systemInfo.screenWidth ?? 0,
      systemInfo.screenHeight ?? 0);
    
    hilog.info(DOMAIN, TAG, '--- System Information ---');
    hilog.info(DOMAIN, TAG, 'Language: %{public}s', systemInfo.language ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'OS: %{public}s', systemInfo.osFullName ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'SDK API Version: %{public}d', systemInfo.sdkApiVersion ?? 0);
    hilog.info(DOMAIN, TAG, 'Font Size Setting: %{public}f', systemInfo.fontSizeSetting ?? 1.0);
    
    hilog.info(DOMAIN, TAG, '--- System Status ---');
    hilog.info(DOMAIN, TAG, 'Bluetooth: %{public}s', String(systemInfo.bluetoothEnabled ?? false));
    hilog.info(DOMAIN, TAG, 'WiFi: %{public}s', String(systemInfo.wifiEnabled ?? false));
    hilog.info(DOMAIN, TAG, 'Location: %{public}s', String(systemInfo.locationEnabled ?? false));
    
    hilog.info(DOMAIN, TAG, '--- Display Information ---');
    hilog.info(DOMAIN, TAG, 'Orientation: %{public}s', systemInfo.deviceOrientation ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'Theme: %{public}s', systemInfo.theme ?? 'Unknown');
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get system info');
    hilog.error(DOMAIN, TAG, 'Error code: %{public}d', error.code);
    hilog.error(DOMAIN, TAG, 'Error message: %{public}s', error.message);
  }
}

export function getPartialSystemInfoSync(): void {
  hilog.info(DOMAIN, TAG, '=== Get Partial System Info ===');
  
  try {
    // 按需获取特定属性，减少不必要的系统调用
    const partialArray: atomicService.SystemInfoType[] = ['brand', 'deviceModel', 'language'];
    const systemInfo = atomicService.getSystemInfoSync(partialArray);
    
    hilog.info(DOMAIN, TAG, 'Brand: %{public}s', systemInfo.brand ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'Model: %{public}s', systemInfo.deviceModel ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'Language: %{public}s', systemInfo.language ?? 'Unknown');
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Error: %{public}s', error.message);
  }
}

export function getAllSystemInfoSync(): void {
  hilog.info(DOMAIN, TAG, '=== Get All System Info ===');
  
  try {
    // 不传参数时返回所有可用属性
    const systemInfo = atomicService.getSystemInfoSync();
    
    if (systemInfo) {
      hilog.info(DOMAIN, TAG, 'Got all system info successfully');
      hilog.info(DOMAIN, TAG, 'Brand: %{public}s', systemInfo.brand ?? 'Unknown');
      hilog.info(DOMAIN, TAG, 'Model: %{public}s', systemInfo.deviceModel ?? 'Unknown');
    }
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Error: %{public}s', error.message);
  }
}

export function getSystemInfoWithValidation(): atomicService.SystemInfo | null {
  try {
    const systemInfo = atomicService.getSystemInfoSync();
    
    // 属性获取失败返回undefined，需进行空值检查，禁止假设返回值必然存在
    if (!systemInfo) {
      hilog.warn(DOMAIN, TAG, 'System info is null');
      return null;
    }
    
    if (systemInfo.brand === undefined) {
      hilog.warn(DOMAIN, TAG, 'Brand is undefined');
    }
    
    if (systemInfo.screenWidth === undefined || systemInfo.screenHeight === undefined) {
      hilog.warn(DOMAIN, TAG, 'Screen dimensions are undefined');
    }
    
    return systemInfo;
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed: %{public}d - %{public}s', error.code, error.message);
    return null;
  }
}