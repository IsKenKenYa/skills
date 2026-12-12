// 导入Scenario Fusion Kit模块以及相关公共模块
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

const TAG = 'SystemInfoAsync';
const DOMAIN = 0x0000;

export async function getSystemInfoAsyncExample(): Promise<void> {
  hilog.info(DOMAIN, TAG, '=== getSystemInfo Async Example ===');
  
  try {
    // 定义要获取的系统信息属性数组，异步API支持获取所有属性（包含窗口相关属性）
    const systemInfoArray: atomicService.SystemInfoType[] = [
      'brand',              // 设备品牌
      'deviceModel',        // 设备型号
      'screenWidth',        // 屏幕宽度
      'screenHeight',       // 屏幕高度
      'statusBarHeight',    // 状态栏高度（仅异步API支持）
      'screenSafeArea',     // 安全区域（仅异步API支持）
      'language',           // 系统语言
      'osFullName',         // 系统版本
      'fontSizeSetting',    // 字体大小设置
      'sdkApiVersion',      // SDK API版本
      'bluetoothEnabled',   // 蓝牙开关状态
      'wifiEnabled',        // WiFi开关状态
      'locationEnabled',    // 定位开关状态
      'deviceOrientation',  // 设备方向
      'theme',              // 主题模式
      'windowWidth',        // 可使用窗口宽度（仅异步API支持）
      'windowHeight'        // 可使用窗口高度（仅异步API支持）
    ];
    
    // 调用异步API获取系统信息，使用Promise异步回调，支持获取窗口相关属性
    const systemInfo = await atomicService.getSystemInfo(systemInfoArray);
    
    hilog.info(DOMAIN, TAG, 'Succeeded in getting system info asynchronously');
    
    hilog.info(DOMAIN, TAG, '--- Device Information ---');
    hilog.info(DOMAIN, TAG, 'Brand: %{public}s', systemInfo.brand ?? 'Unknown');
    hilog.info(DOMAIN, TAG, 'Model: %{public}s', systemInfo.deviceModel ?? 'Unknown');
    
    hilog.info(DOMAIN, TAG, '--- Screen Information ---');
    hilog.info(DOMAIN, TAG, 'Screen: %{public}d x %{public}d',
      systemInfo.screenWidth ?? 0,
      systemInfo.screenHeight ?? 0);
    
    hilog.info(DOMAIN, TAG, '--- Window Information (Async Only) ---');
    hilog.info(DOMAIN, TAG, 'Window: %{public}d x %{public}d',
      systemInfo.windowWidth ?? 0,
      systemInfo.windowHeight ?? 0);
    hilog.info(DOMAIN, TAG, 'Status Bar Height: %{public}d', systemInfo.statusBarHeight ?? 0);
    
    if (systemInfo.screenSafeArea) {
      hilog.info(DOMAIN, TAG, 'Safe Area: left=%{public}d, top=%{public}d, right=%{public}d, bottom=%{public}d',
        systemInfo.screenSafeArea.leftRect.left,
        systemInfo.screenSafeArea.topRect.top,
        systemInfo.screenSafeArea.rightRect.right,
        systemInfo.screenSafeArea.bottomRect.bottom);
    }
    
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
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 'Failed to get system info');
    hilog.error(DOMAIN, TAG, 'Error code: %{public}d', err.code);
    hilog.error(DOMAIN, TAG, 'Error message: %{public}s', err.message);
  }
}

export async function getWindowInfoAsync(): Promise<void> {
  hilog.info(DOMAIN, TAG, '=== Get Window Info (Async Only) ===');
  
  try {
    // 窗口相关属性只能通过异步API getSystemInfo获取
    const windowArray: atomicService.SystemInfoType[] = [
      'windowWidth',        // 可使用窗口宽度
      'windowHeight',       // 可使用窗口高度
      'statusBarHeight',    // 状态栏高度
      'screenSafeArea'      // 竖屏正方向下的安全区域
    ];
    
    const systemInfo = await atomicService.getSystemInfo(windowArray);
    
    hilog.info(DOMAIN, TAG, 'Window Size: %{public}d x %{public}d',
      systemInfo.windowWidth ?? 0,
      systemInfo.windowHeight ?? 0);
    hilog.info(DOMAIN, TAG, 'Status Bar Height: %{public}d', systemInfo.statusBarHeight ?? 0);
    
    if (systemInfo.screenSafeArea) {
      hilog.info(DOMAIN, TAG, 'Safe Area Available');
    }
    
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 'Error: %{public}d - %{public}s', err.code, err.message);
  }
}

export async function getSystemInfoWithPromise(): Promise<atomicService.SystemInfo | null> {
  try {
    const systemInfo = await atomicService.getSystemInfo();
    hilog.info(DOMAIN, TAG, 'Got system info via Promise');
    return systemInfo;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 'Promise error: %{public}d %{public}s', err.code, err.message);
    return null;
  }
}

export async function getSystemInfoWithRetry(maxRetries: number = 3): Promise<atomicService.SystemInfo | null> {
  let retryCount = 0;
  
  while (retryCount < maxRetries) {
    try {
      const systemInfo = await atomicService.getSystemInfo();
      hilog.info(DOMAIN, TAG, 'Succeeded on attempt %{public}d', retryCount + 1);
      return systemInfo;
    } catch (error) {
      retryCount++;
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Attempt %{public}d failed: %{public}s', retryCount, err.message);
      
      if (retryCount >= maxRetries) {
        hilog.error(DOMAIN, TAG, 'All retries failed');
        return null;
      }
      
      await new Promise<void>(resolve => setTimeout(resolve, 100));
    }
  }
  
  return null;
}

export async function compareSyncVsAsync(): Promise<void> {
  hilog.info(DOMAIN, TAG, '=== Compare Sync vs Async ===');
  
  const startTime1 = Date.now();
  const syncInfo = atomicService.getSystemInfoSync();
  const syncTime = Date.now() - startTime1;
  
  const startTime2 = Date.now();
  const asyncInfo = await atomicService.getSystemInfo();
  const asyncTime = Date.now() - startTime2;
  
  hilog.info(DOMAIN, TAG, 'Sync API time: %{public}d ms', syncTime);
  hilog.info(DOMAIN, TAG, 'Async API time: %{public}d ms', asyncTime);
  
  // getSystemInfoSync不支持获取windowWidth等窗口属性，syncInfo.windowWidth将为undefined
  hilog.info(DOMAIN, TAG, 'Sync - has windowWidth: %{public}s', String(syncInfo.windowWidth !== undefined));
  hilog.info(DOMAIN, TAG, 'Async - has windowWidth: %{public}s', String(asyncInfo.windowWidth !== undefined));
}