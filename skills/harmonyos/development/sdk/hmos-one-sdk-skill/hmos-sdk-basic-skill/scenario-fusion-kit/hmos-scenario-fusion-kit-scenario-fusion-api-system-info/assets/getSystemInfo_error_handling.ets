/**
 * 系统信息获取错误处理和降级方案示例
 * 展示如何正确处理各种错误情况并提供降级方案
 * 
 * 适用场景: 生产环境中的健壮实现
 * API版本: 5.0.0(12)及以上
 */

import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { ColorMode } from '@kit.ArkUI';

const TAG = 'SystemInfoErrorHandler';
const DOMAIN = 0x0000;

/**
 * 系统信息默认值配置
 * 用于设备不支持或获取失败时的降级方案
 */
interface SystemInfoDefaults {
  brand: string;
  deviceModel: string;
  screenWidth: number;
  screenHeight: number;
  windowWidth: number;
  windowHeight: number;
  statusBarHeight: number;
  language: string;
  osFullName: string;
  fontSizeSetting: number;
  sdkApiVersion: number;
  bluetoothEnabled: boolean;
  wifiEnabled: boolean;
  locationEnabled: boolean;
  deviceOrientation: string;
  theme: ColorMode;
}

/**
 * 获取默认系统信息配置
 */
function getSystemInfoDefaults(): SystemInfoDefaults {
  return {
    brand: 'Unknown',
    deviceModel: 'Unknown',
    screenWidth: 1080,
    screenHeight: 1920,
    windowWidth: 1080,
    windowHeight: 1920,
    statusBarHeight: 48,
    language: 'zh-CN',
    osFullName: 'HarmonyOS',
    fontSizeSetting: 1.0,
    sdkApiVersion: 12,
    bluetoothEnabled: false,
    wifiEnabled: false,
    locationEnabled: false,
    deviceOrientation: 'portrait',
    theme: ColorMode.LIGHT
  };
}

/**
 * 错误码801处理: 设备不支持
 * 提供降级方案,使用默认值
 */
async function handleDeviceNotSupported(
  properties: Array<atomicService.SystemInfoType>
): Promise<atomicService.SystemInfo> {
  hilog.warn(DOMAIN, TAG, 'Handling 801 error: Device not supported');
  
  // 记录日志
  hilog.warn(DOMAIN, TAG, `Requested properties: ${properties.join(', ')}`);
  hilog.warn(DOMAIN, TAG, 'Using fallback default values');
  
  // 返回默认值对象
  const defaults = getSystemInfoDefaults();
  
  // 只返回请求的属性
  const result: atomicService.SystemInfo = {};
  
  for (const prop of properties) {
    switch (prop) {
      case 'brand':
        result.brand = defaults.brand;
        break;
      case 'deviceModel':
        result.deviceModel = defaults.deviceModel;
        break;
      case 'screenWidth':
        result.screenWidth = defaults.screenWidth;
        break;
      case 'screenHeight':
        result.screenHeight = defaults.screenHeight;
        break;
      case 'windowWidth':
        result.windowWidth = defaults.windowWidth;
        break;
      case 'windowHeight':
        result.windowHeight = defaults.windowHeight;
        break;
      case 'statusBarHeight':
        result.statusBarHeight = defaults.statusBarHeight;
        break;
      case 'language':
        result.language = defaults.language;
        break;
      case 'osFullName':
        result.osFullName = defaults.osFullName;
        break;
      case 'fontSizeSetting':
        result.fontSizeSetting = defaults.fontSizeSetting;
        break;
      case 'sdkApiVersion':
        result.sdkApiVersion = defaults.sdkApiVersion;
        break;
      case 'bluetoothEnabled':
        result.bluetoothEnabled = defaults.bluetoothEnabled;
        break;
      case 'wifiEnabled':
        result.wifiEnabled = defaults.wifiEnabled;
        break;
      case 'locationEnabled':
        result.locationEnabled = defaults.locationEnabled;
        break;
      case 'deviceOrientation':
        result.deviceOrientation = defaults.deviceOrientation;
        break;
      case 'theme':
        result.theme = defaults.theme;
        break;
      case 'screenSafeArea':
        // screenSafeArea需要AvoidArea类型,提供空对象
        result.screenSafeArea = {
          leftRect: { left: 0, top: 0, width: 0, height: 0 },
          topRect: { left: 0, top: 0, width: 0, height: 0 },
          rightRect: { left: 0, top: 0, width: 0, height: 0 },
          bottomRect: { left: 0, top: 0, width: 0, height: 0 }
        };
        break;
    }
  }
  
  hilog.info(DOMAIN, TAG, 'Fallback values applied successfully');
  return result;
}

/**
 * 错误码201处理: 权限被拒绝
 * 针对Wi-Fi和蓝牙信息的权限处理
 */
async function handlePermissionDenied(
  properties: Array<atomicService.SystemInfoType>
): Promise<atomicService.SystemInfo> {
  hilog.warn(DOMAIN, TAG, 'Handling 201 error: Permission denied');
  
  // 检查哪些属性需要权限
  const wifiProperties = ['wifiEnabled'];
  const bluetoothProperties = ['bluetoothEnabled'];
  
  const needsWifi = properties.some(p => wifiProperties.includes(p));
  const needsBluetooth = properties.some(p => bluetoothProperties.includes(p));
  
  if (needsWifi) {
    hilog.warn(DOMAIN, TAG, 'Wi-Fi info requires ohos.permission.GET_WIFI_INFO');
  }
  
  if (needsBluetooth) {
    hilog.warn(DOMAIN, TAG, 'Bluetooth info requires ohos.permission.ACCESS_BLUETOOTH');
  }
  
  // 移除需要权限的属性,重新获取其他属性
  const safeProperties = properties.filter(p => 
    !wifiProperties.includes(p) && !bluetoothProperties.includes(p)
  );
  
  if (safeProperties.length > 0) {
    hilog.info(DOMAIN, TAG, `Retrying with safe properties: ${safeProperties.join(', ')}`);
    
    try {
      const result = await atomicService.getSystemInfo(safeProperties);
      
      // 为需要权限的属性设置默认值
      if (needsWifi) {
        result.wifiEnabled = false;
        hilog.warn(DOMAIN, TAG, 'Wi-Fi info unavailable, using default: false');
      }
      
      if (needsBluetooth) {
        result.bluetoothEnabled = false;
        hilog.warn(DOMAIN, TAG, 'Bluetooth info unavailable, using default: false');
      }
      
      return result;
      
    } catch (error) {
      const businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Retry failed: ${businessError.code}, ${businessError.message}`);
      
      // 完全降级:使用所有默认值
      return handleDeviceNotSupported(properties);
    }
  } else {
    // 所有请求的属性都需要权限,直接返回默认值
    hilog.warn(DOMAIN, TAG, 'All requested properties require permissions, using defaults');
    
    const result: atomicService.SystemInfo = {};
    for (const prop of properties) {
      if (wifiProperties.includes(prop)) {
        result.wifiEnabled = false;
      }
      if (bluetoothProperties.includes(prop)) {
        result.bluetoothEnabled = false;
      }
    }
    
    return result;
  }
}

/**
 * 错误码401处理: 参数错误
 * 检查参数并提供修正建议
 */
function handleParameterError(
  properties: Array<atomicService.SystemInfoType>
): void {
  hilog.error(DOMAIN, TAG, 'Handling 401 error: Invalid parameter');
  
  // 定义支持的属性列表
  const supportedProperties: Array<atomicService.SystemInfoType> = [
    'brand', 'deviceModel', 'screenWidth', 'screenHeight',
    'statusBarHeight', 'screenSafeArea', 'language', 'osFullName',
    'fontSizeSetting', 'sdkApiVersion', 'bluetoothEnabled',
    'wifiEnabled', 'locationEnabled', 'deviceOrientation',
    'theme', 'windowWidth', 'windowHeight'
  ];
  
  // 检查每个属性是否有效
  const invalidProperties: string[] = [];
  
  for (const prop of properties) {
    if (!supportedProperties.includes(prop)) {
      invalidProperties.push(prop);
    }
  }
  
  if (invalidProperties.length > 0) {
    hilog.error(DOMAIN, TAG, `Invalid properties: ${invalidProperties.join(', ')}`);
    hilog.info(DOMAIN, TAG, 'Please use only supported properties:');
    hilog.info(DOMAIN, TAG, supportedProperties.join(', '));
  } else {
    hilog.error(DOMAIN, TAG, 'Unknown parameter error');
  }
}

/**
 * 综合错误处理器
 * 根据错误码自动选择合适的处理方案
 */
async function getSystemInfoWithErrorHandling(
  properties: Array<atomicService.SystemInfoType>,
  useSync: boolean = false
): Promise<atomicService.SystemInfo> {
  hilog.info(DOMAIN, TAG, `Getting system info with error handling (${useSync ? 'sync' : 'async'})`);
  
  // 参数校验
  if (!Array.isArray(properties)) {
    hilog.error(DOMAIN, TAG, 'Invalid parameter: properties must be an array');
    handleParameterError([]);
    return handleDeviceNotSupported([]);
  }
  
  if (properties.length === 0) {
    hilog.warn(DOMAIN, TAG, 'No properties specified, returning empty object');
    return {};
  }
  
  try {
    let systemInfo: atomicService.SystemInfo;
    
    if (useSync) {
      // 同步方式
      systemInfo = atomicService.getSystemInfoSync(properties);
    } else {
      // 异步方式
      systemInfo = await atomicService.getSystemInfo(properties);
    }
    
    hilog.info(DOMAIN, TAG, 'Successfully got system info');
    return systemInfo;
    
  } catch (error) {
    const businessError = error as BusinessError;
    const errorCode = businessError.code;
    
    hilog.error(DOMAIN, TAG, `Error occurred: ${errorCode}, ${businessError.message}`);
    
    // 根据错误码选择处理方案
    switch (errorCode) {
      case 801:
        // 设备不支持
        return await handleDeviceNotSupported(properties);
        
      case 201:
        // 权限被拒绝
        return await handlePermissionDenied(properties);
        
      case 401:
        // 参数错误
        handleParameterError(properties);
        return handleDeviceNotSupported(properties);
        
      case 16000050:
        // 内部错误
        hilog.error(DOMAIN, TAG, 'Internal error, retrying...');
        
        // 重试一次
        try {
          if (useSync) {
            return atomicService.getSystemInfoSync(properties);
          } else {
            return await atomicService.getSystemInfo(properties);
          }
        } catch (retryError) {
          hilog.error(DOMAIN, TAG, 'Retry failed, using fallback');
          return handleDeviceNotSupported(properties);
        }
        
      case 16200001:
        // 对象已释放
        hilog.error(DOMAIN, TAG, 'Object released error');
        return handleDeviceNotSupported(properties);
        
      default:
        // 未知错误
        hilog.error(DOMAIN, TAG, `Unknown error code: ${errorCode}`);
        return handleDeviceNotSupported(properties);
    }
  }
}

/**
 * 安全属性获取器
 * 为单个属性提供安全的获取方法
 */
function getSafeProperty<T>(
  getter: () => T | undefined,
  defaultValue: T
): T {
  try {
    const value = getter();
    
    if (value === undefined || value === null) {
      hilog.warn(DOMAIN, TAG, 'Property value is undefined, using default');
      return defaultValue;
    }
    
    return value;
    
  } catch (error) {
    hilog.warn(DOMAIN, TAG, `Failed to get property, using default: ${error}`);
    return defaultValue;
  }
}

/**
 * 多线程环境安全获取器
 * 避免在Worker线程获取受限属性
 */
function getSystemInfoThreadSafe(
  properties: Array<atomicService.SystemInfoType>,
  isMainThread: boolean = true
): atomicService.SystemInfo {
  hilog.info(DOMAIN, TAG, `Getting system info thread-safe (main thread: ${isMainThread})`);
  
  // 多线程受限属性列表
  const threadUnsafeProperties: Array<atomicService.SystemInfoType> = [
    'theme', 'windowWidth', 'windowHeight',
    'statusBarHeight', 'screenSafeArea'
  ];
  
  if (!isMainThread) {
    // 在Worker线程中,移除受限属性
    const safeProperties = properties.filter(p => 
      !threadUnsafeProperties.includes(p)
    );
    
    if (safeProperties.length < properties.length) {
      hilog.warn(DOMAIN, TAG, 
        `Removed thread-unsafe properties: ${properties.filter(p => threadUnsafeProperties.includes(p)).join(', ')}`);
      hilog.warn(DOMAIN, TAG, 
        `Using safe properties: ${safeProperties.join(', ')}`);
    }
    
    return atomicService.getSystemInfoSync(safeProperties);
    
  } else {
    // 主线程可以获取所有属性
    return atomicService.getSystemInfoSync(properties);
  }
}

/**
 * 完整示例:健壮的系统信息获取组件
 */
@Entry
@Component
struct SystemInfoWithErrorHandling {
  @State systemInfoData: atomicService.SystemInfo | null = null;
  @State isLoading: boolean = true;
  @State errorMessage: string = '';
  @State retryCount: number = 0;
  
  async aboutToAppear(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Component initializing with error handling');
    await this.loadSystemInfoWithRetry();
  }
  
  /**
   * 加载系统信息,支持重试和降级
   */
  private async loadSystemInfoWithRetry(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Loading system info with retry mechanism');
    this.isLoading = true;
    this.errorMessage = '';
    
    const properties: Array<atomicService.SystemInfoType> = [
      'brand', 'deviceModel', 'screenWidth', 'screenHeight',
      'windowWidth', 'windowHeight', 'statusBarHeight',
      'language', 'osFullName', 'theme',
      'wifiEnabled', 'bluetoothEnabled'
    ];
    
    try {
      // 使用综合错误处理器
      this.systemInfoData = await getSystemInfoWithErrorHandling(properties, false);
      
      hilog.info(DOMAIN, TAG, 'Successfully loaded system info (with fallback if needed)');
      this.isLoading = false;
      
      // 检查是否使用了降级值
      if (this.systemInfoData.brand === 'Unknown') {
        hilog.warn(DOMAIN, TAG, 'Fallback values were used');
        this.errorMessage = 'Fallback values applied';
      }
      
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Unexpected error in error handler');
      this.isLoading = false;
      this.errorMessage = 'Critical error occurred';
      
      // 最后的降级:显示默认值
      this.systemInfoData = await handleDeviceNotSupported(properties);
    }
  }
  
  /**
   * 手动重试
   */
  private async retryLoad(): Promise<void> {
    this.retryCount++;
    hilog.info(DOMAIN, TAG, `Manual retry attempt ${this.retryCount}`);
    
    if (this.retryCount > 3) {
      hilog.warn(DOMAIN, TAG, 'Max retry attempts reached');
      this.errorMessage = 'Max retries reached, using fallback values';
      return;
    }
    
    await this.loadSystemInfoWithRetry();
  }
  
  build() {
    Column() {
      Text('System Info Error Handling Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })
      
      // 状态指示
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
        
        Text('Loading...')
          .fontSize(16)
          .margin({ top: 10 })
          
      } else if (this.errorMessage !== '') {
        // 显示警告信息
        Row() {
          Text('⚠️ ')
            .fontSize(20)
          
          Text(this.errorMessage)
            .fontSize(16)
            .fontColor('#FF9500')
        }
        .margin({ top: 10 })
        
        Button('Retry')
          .onClick(() => this.retryLoad())
          .margin({ top: 10 })
          .enabled(this.retryCount < 3)
      }
      
      // 系统信息显示
      if (this.systemInfoData !== null) {
        this.buildInfoUI()
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
  
  @Builder
  buildInfoUI() {
    if (this.systemInfoData === null) {
      return;
    }
    
    Scroll() {
      Column() {
        // 使用安全属性获取器显示信息
        this.InfoRow('Brand', 
          getSafeProperty(() => this.systemInfoData!.brand, 'Unknown'))
        
        this.InfoRow('Model', 
          getSafeProperty(() => this.systemInfoData!.deviceModel, 'Unknown'))
        
        if (this.systemInfoData.screenWidth !== undefined) {
          this.InfoRow('Screen Width', 
            getSafeProperty(() => this.systemInfoData!.screenWidth?.toString(), '1080'))
        }
        
        if (this.systemInfoData.windowWidth !== undefined) {
          this.InfoRow('Window Width', 
            getSafeProperty(() => this.systemInfoData!.windowWidth?.toString(), '1080'))
        }
        
        this.InfoRow('Language', 
          getSafeProperty(() => this.systemInfoData!.language, 'zh-CN'))
        
        if (this.systemInfoData.theme !== undefined) {
          this.InfoRow('Theme', 
            getSafeProperty(() => this.systemInfoData!.theme?.toString(), 'LIGHT'))
        }
        
        // 网络状态(可能因权限问题使用默认值)
        if (this.systemInfoData.wifiEnabled !== undefined) {
          this.InfoRow('Wi-Fi', 
            getSafeProperty(() => this.systemInfoData!.wifiEnabled ? 'ON' : 'OFF', 'Unknown'))
        }
        
        if (this.systemInfoData.bluetoothEnabled !== undefined) {
          this.InfoRow('Bluetooth', 
            getSafeProperty(() => this.systemInfoData!.bluetoothEnabled ? 'ON' : 'OFF', 'Unknown'))
        }
        
        // 显示重试次数
        if (this.retryCount > 0) {
          Text(`Retry attempts: ${this.retryCount}`)
            .fontSize(12)
            .fontColor('#999999')
            .margin({ top: 20 })
        }
      }
      .width('100%')
    }
    .width('100%')
    .height('80%')
  }
  
  @Builder
  InfoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .width(150)
      
      Text(value)
        .fontSize(14)
        .layoutWeight(1)
    }
    .width('100%')
    .height(40)
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }
}

// 导出错误处理函数供其他模块使用
export {
  getSystemInfoWithErrorHandling,
  handleDeviceNotSupported,
  handlePermissionDenied,
  handleParameterError,
  getSafeProperty,
  getSystemInfoThreadSafe,
  getSystemInfoDefaults,
  SystemInfoDefaults
};