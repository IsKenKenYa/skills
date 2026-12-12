/**
 * 同步获取系统信息示例
 * 使用getSystemInfoSync API获取设备系统信息属性
 * 
 * 适用场景: 设备信息展示、屏幕适配、系统状态检查
 * API版本: 5.0.0(12)及以上
 * 设备支持: Phone、Tablet、2in1、Wearable(5.1.0+)、TV(5.1.0+)、Car(26.0.0+)
 */

import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { ColorMode } from '@kit.ArkUI';

const TAG = 'SystemInfoExample';
const DOMAIN = 0x0000;

/**
 * 获取基本系统信息(同步方式)
 * 包括设备品牌、型号、屏幕尺寸、语言、系统版本等
 */
function getBasicSystemInfo(): void {
  hilog.info(DOMAIN, TAG, '=== Getting Basic System Info ===');
  
  // 定义要获取的系统信息属性列表
  const properties: Array<atomicService.SystemInfoType> = [
    'brand',              // 设备品牌名称
    'deviceModel',        // 设备型号
    'screenWidth',        // 屏幕宽度(px)
    'screenHeight',       // 屏幕高度(px)
    'language',           // 系统语言
    'osFullName',         // 系统版本全名
    'fontSizeSetting',    // 字体大小设置(缩放系数)
    'sdkApiVersion',      // SDK API版本号
    'deviceOrientation'   // 设备方向(portrait/landscape)
  ];
  
  try {
    // 同步获取系统信息
    const systemInfo = atomicService.getSystemInfoSync(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got basic system info');
    
    // 处理设备基本信息
    if (systemInfo.brand !== undefined) {
      hilog.info(DOMAIN, TAG, `Device Brand: ${systemInfo.brand}`);
    }
    
    if (systemInfo.deviceModel !== undefined) {
      hilog.info(DOMAIN, TAG, `Device Model: ${systemInfo.deviceModel}`);
      // 注意: deviceModel可能包含特殊字符,需要进行转义处理
      const safeModel = systemInfo.deviceModel.replace(/[<>"'&]/g, '');
      hilog.info(DOMAIN, TAG, `Safe Model Name: ${safeModel}`);
    }
    
    // 处理屏幕信息
    if (systemInfo.screenWidth !== undefined && systemInfo.screenHeight !== undefined) {
      const width = systemInfo.screenWidth;
      const height = systemInfo.screenHeight;
      hilog.info(DOMAIN, TAG, `Screen Size: ${width}x${height}px`);
      
      // 计算屏幕比例
      const ratio = width / height;
      hilog.info(DOMAIN, TAG, `Screen Ratio: ${ratio.toFixed(2)}`);
      
      // 判断屏幕方向
      if (width > height) {
        hilog.info(DOMAIN, TAG, 'Screen is in landscape mode (widescreen)');
      } else {
        hilog.info(DOMAIN, TAG, 'Screen is in portrait mode (normal)');
      }
      
      // 根据屏幕尺寸进行适配
      if (width >= 1920) {
        hilog.info(DOMAIN, TAG, 'Large screen device, use multi-column layout');
      } else if (width >= 1080) {
        hilog.info(DOMAIN, TAG, 'Medium screen device, use single column layout');
      } else {
        hilog.info(DOMAIN, TAG, 'Small screen device, use compact layout');
      }
    }
    
    // 处理语言和系统版本
    if (systemInfo.language !== undefined) {
      hilog.info(DOMAIN, TAG, `System Language: ${systemInfo.language}`);
      // 根据语言进行本地化处理
      if (systemInfo.language.startsWith('zh')) {
        hilog.info(DOMAIN, TAG, 'Chinese language detected');
      } else if (systemInfo.language.startsWith('en')) {
        hilog.info(DOMAIN, TAG, 'English language detected');
      }
    }
    
    if (systemInfo.osFullName !== undefined) {
      hilog.info(DOMAIN, TAG, `OS Version: ${systemInfo.osFullName}`);
    }
    
    if (systemInfo.sdkApiVersion !== undefined) {
      hilog.info(DOMAIN, TAG, `SDK API Version: ${systemInfo.sdkApiVersion}`);
      // 根据API版本判断功能支持情况
      if (systemInfo.sdkApiVersion >= 12) {
        hilog.info(DOMAIN, TAG, 'API 12+ supported, can use latest features');
      }
    }
    
    // 处理字体大小设置
    if (systemInfo.fontSizeSetting !== undefined) {
      const fontSize = systemInfo.fontSizeSetting;
      hilog.info(DOMAIN, TAG, `Font Size Setting: ${fontSize}`);
      
      // fontSizeSetting取值范围: 0.5 ~ 4.0
      if (fontSize >= 2.0) {
        hilog.info(DOMAIN, TAG, 'Large font size detected');
      } else if (fontSize >= 1.5) {
        hilog.info(DOMAIN, TAG, 'Medium font size detected');
      } else {
        hilog.info(DOMAIN, TAG, 'Normal font size detected');
      }
    }
    
    // 处理设备方向
    if (systemInfo.deviceOrientation !== undefined) {
      const orientation = systemInfo.deviceOrientation;
      hilog.info(DOMAIN, TAG, `Device Orientation: ${orientation}`);
      
      if (orientation === 'portrait') {
        hilog.info(DOMAIN, TAG, 'Device is in portrait mode');
      } else if (orientation === 'landscape') {
        hilog.info(DOMAIN, TAG, 'Device is in landscape mode');
      }
    }
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Failed to get system info: ${error.code}, ${error.message}`);
    
    // 错误处理
    if (error.code === 801) {
      hilog.error(DOMAIN, TAG, 'Capability not supported on this device');
    } else {
      hilog.error(DOMAIN, TAG, 'Unknown error occurred');
    }
  }
}

/**
 * 获取网络状态信息(同步方式)
 * 包括Wi-Fi、蓝牙、定位的开关状态
 */
function getNetworkStatus(): void {
  hilog.info(DOMAIN, TAG, '=== Getting Network Status ===');
  
  const properties: Array<atomicService.SystemInfoType> = [
    'bluetoothEnabled',   // 蓝牙开关状态
    'wifiEnabled',        // Wi-Fi开关状态
    'locationEnabled'     // 定位开关状态
  ];
  
  try {
    const systemInfo = atomicService.getSystemInfoSync(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got network status');
    
    // 处理蓝牙状态
    if (systemInfo.bluetoothEnabled !== undefined) {
      const bluetoothEnabled = systemInfo.bluetoothEnabled;
      hilog.info(DOMAIN, TAG, `Bluetooth Enabled: ${bluetoothEnabled}`);
      
      if (bluetoothEnabled) {
        hilog.info(DOMAIN, TAG, 'Bluetooth is ON, can use bluetooth features');
      } else {
        hilog.info(DOMAIN, TAG, 'Bluetooth is OFF, remind user to enable it');
      }
    }
    
    // 处理Wi-Fi状态
    if (systemInfo.wifiEnabled !== undefined) {
      const wifiEnabled = systemInfo.wifiEnabled;
      hilog.info(DOMAIN, TAG, `Wi-Fi Enabled: ${wifiEnabled}`);
      
      if (wifiEnabled) {
        hilog.info(DOMAIN, TAG, 'Wi-Fi is ON, can use network features');
      } else {
        hilog.info(DOMAIN, TAG, 'Wi-Fi is OFF, check network connectivity');
      }
    }
    
    // 处理定位状态
    if (systemInfo.locationEnabled !== undefined) {
      const locationEnabled = systemInfo.locationEnabled;
      hilog.info(DOMAIN, TAG, `Location Enabled: ${locationEnabled}`);
      
      if (locationEnabled) {
        hilog.info(DOMAIN, TAG, 'Location service is ON, can use location features');
      } else {
        hilog.info(DOMAIN, TAG, 'Location service is OFF, remind user to enable it');
      }
    }
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Failed to get network status: ${error.code}, ${error.message}`);
    
    // 权限错误处理
    if (error.code === 201) {
      hilog.warn(DOMAIN, TAG, 'Permission denied for Wi-Fi or Bluetooth info');
      hilog.info(DOMAIN, TAG, 'Please grant necessary permissions in module.json5');
    } else if (error.code === 801) {
      hilog.error(DOMAIN, TAG, 'Capability not supported on this device');
    }
  }
}

/**
 * 获取系统主题信息(同步方式)
 * 包括主题模式(深色/浅色)
 */
function getSystemTheme(): void {
  hilog.info(DOMAIN, TAG, '=== Getting System Theme ===');
  
  const properties: Array<atomicService.SystemInfoType> = [
    'theme'  // 主题模式(ColorMode.LIGHT/ColorMode.DARK)
  ];
  
  try {
    const systemInfo = atomicService.getSystemInfoSync(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got system theme');
    
    // 处理主题模式
    if (systemInfo.theme !== undefined) {
      const theme = systemInfo.theme;
      hilog.info(DOMAIN, TAG, `System Theme: ${theme}`);
      
      // 根据主题调整UI显示
      if (theme === ColorMode.DARK) {
        hilog.info(DOMAIN, TAG, 'System is in dark mode');
        // 应用深色主题配色方案
        // backgroundColor = '#1F1F1F'
        // textColor = '#FFFFFF'
      } else if (theme === ColorMode.LIGHT) {
        hilog.info(DOMAIN, TAG, 'System is in light mode');
        // 应用浅色主题配色方案
        // backgroundColor = '#FFFFFF'
        // textColor = '#000000'
      }
    }
    
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Failed to get system theme: ${error.code}, ${error.message}`);
  }
}

/**
 * 按需获取特定属性(性能优化)
 * 只获取业务需要的属性,避免全量获取
 */
function getSpecificProperties(): void {
  hilog.info(DOMAIN, TAG, '=== Getting Specific Properties ===');
  
  // 场景1: 只需要屏幕尺寸信息
  hilog.info(DOMAIN, TAG, 'Scenario 1: Get screen size only');
  try {
    const screenInfo = atomicService.getSystemInfoSync(['screenWidth', 'screenHeight']);
    if (screenInfo.screenWidth !== undefined && screenInfo.screenHeight !== undefined) {
      hilog.info(DOMAIN, TAG, `Screen: ${screenInfo.screenWidth}x${screenInfo.screenHeight}`);
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get screen size');
  }
  
  // 场景2: 只需要设备基本信息
  hilog.info(DOMAIN, TAG, 'Scenario 2: Get device info only');
  try {
    const deviceInfo = atomicService.getSystemInfoSync(['brand', 'deviceModel']);
    if (deviceInfo.brand !== undefined) {
      hilog.info(DOMAIN, TAG, `Brand: ${deviceInfo.brand}`);
    }
    if (deviceInfo.deviceModel !== undefined) {
      hilog.info(DOMAIN, TAG, `Model: ${deviceInfo.deviceModel}`);
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get device info');
  }
  
  // 场景3: 只需要网络状态信息
  hilog.info(DOMAIN, TAG, 'Scenario 3: Get network status only');
  try {
    const networkInfo = atomicService.getSystemInfoSync(['wifiEnabled', 'bluetoothEnabled']);
    if (networkInfo.wifiEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `WiFi: ${networkInfo.wifiEnabled ? 'ON' : 'OFF'}`);
    }
    if (networkInfo.bluetoothEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Bluetooth: ${networkInfo.bluetoothEnabled ? 'ON' : 'OFF'}`);
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, 'Failed to get network status');
  }
}

/**
 * 完整示例:综合使用各种系统信息
 */
@Entry
@Component
struct SystemInfoSyncExample {
  private systemInfoData: atomicService.SystemInfo | null = null;
  
  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'Component about to appear');
    
    // 获取所有需要的信息
    this.getAllSystemInfo();
  }
  
  private getAllSystemInfo(): void {
    hilog.info(DOMAIN, TAG, '=== Getting All System Info ===');
    
    // 定义完整的属性列表
    const properties: Array<atomicService.SystemInfoType> = [
      'brand',
      'deviceModel',
      'screenWidth',
      'screenHeight',
      'language',
      'osFullName',
      'fontSizeSetting',
      'sdkApiVersion',
      'bluetoothEnabled',
      'wifiEnabled',
      'locationEnabled',
      'deviceOrientation',
      'theme'
    ];
    
    try {
      this.systemInfoData = atomicService.getSystemInfoSync(properties);
      hilog.info(DOMAIN, TAG, 'Successfully got all system info');
      
      // 打印所有信息
      this.logAllInfo();
      
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed: ${error.code}, ${error.message}`);
      
      // 错误处理
      if (error.code === 801) {
        hilog.error(DOMAIN, TAG, 'Device not supported');
      }
    }
  }
  
  private logAllInfo(): void {
    if (this.systemInfoData === null) {
      return;
    }
    
    const info = this.systemInfoData;
    
    hilog.info(DOMAIN, TAG, '=== System Information Summary ===');
    
    if (info.brand !== undefined) {
      hilog.info(DOMAIN, TAG, `Brand: ${info.brand}`);
    }
    if (info.deviceModel !== undefined) {
      hilog.info(DOMAIN, TAG, `Model: ${info.deviceModel}`);
    }
    if (info.screenWidth !== undefined && info.screenHeight !== undefined) {
      hilog.info(DOMAIN, TAG, `Screen: ${info.screenWidth}x${info.screenHeight}px`);
    }
    if (info.language !== undefined) {
      hilog.info(DOMAIN, TAG, `Language: ${info.language}`);
    }
    if (info.osFullName !== undefined) {
      hilog.info(DOMAIN, TAG, `OS: ${info.osFullName}`);
    }
    if (info.fontSizeSetting !== undefined) {
      hilog.info(DOMAIN, TAG, `Font Scale: ${info.fontSizeSetting}`);
    }
    if (info.sdkApiVersion !== undefined) {
      hilog.info(DOMAIN, TAG, `API Version: ${info.sdkApiVersion}`);
    }
    if (info.bluetoothEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Bluetooth: ${info.bluetoothEnabled ? 'ON' : 'OFF'}`);
    }
    if (info.wifiEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Wi-Fi: ${info.wifiEnabled ? 'ON' : 'OFF'}`);
    }
    if (info.locationEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Location: ${info.locationEnabled ? 'ON' : 'OFF'}`);
    }
    if (info.deviceOrientation !== undefined) {
      hilog.info(DOMAIN, TAG, `Orientation: ${info.deviceOrientation}`);
    }
    if (info.theme !== undefined) {
      hilog.info(DOMAIN, TAG, `Theme: ${info.theme}`);
    }
    
    hilog.info(DOMAIN, TAG, '=== End of Summary ===');
  }
  
  build() {
    Column() {
      Text('System Info Sync Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      if (this.systemInfoData !== null) {
        this.buildInfoUI()
      } else {
        Text('Failed to load system info')
          .fontSize(16)
          .fontColor('#FF0000')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.systemInfoData?.theme === ColorMode.DARK ? '#1F1F1F' : '#FFFFFF')
  }
  
  @Builder
  buildInfoUI() {
    if (this.systemInfoData === null) {
      return;
    }
    
    Column() {
      // 设备信息
      this.InfoRow('Brand', this.systemInfoData.brand ?? 'Unknown')
      this.InfoRow('Model', this.systemInfoData.deviceModel ?? 'Unknown')
      
      // 屏幕信息
      if (this.systemInfoData.screenWidth !== undefined && this.systemInfoData.screenHeight !== undefined) {
        this.InfoRow('Screen', `${this.systemInfoData.screenWidth}x${this.systemInfoData.screenHeight}px`)
      }
      
      // 系统信息
      this.InfoRow('Language', this.systemInfoData.language ?? 'Unknown')
      this.InfoRow('OS', this.systemInfoData.osFullName ?? 'Unknown')
      
      // 网络状态
      if (this.systemInfoData.wifiEnabled !== undefined) {
        this.InfoRow('Wi-Fi', this.systemInfoData.wifiEnabled ? 'ON' : 'OFF')
      }
      if (this.systemInfoData.bluetoothEnabled !== undefined) {
        this.InfoRow('Bluetooth', this.systemInfoData.bluetoothEnabled ? 'ON' : 'OFF')
      }
      if (this.systemInfoData.locationEnabled !== undefined) {
        this.InfoRow('Location', this.systemInfoData.locationEnabled ? 'ON' : 'OFF')
      }
      
      // 其他信息
      if (this.systemInfoData.deviceOrientation !== undefined) {
        this.InfoRow('Orientation', this.systemInfoData.deviceOrientation)
      }
      if (this.systemInfoData.theme !== undefined) {
        this.InfoRow('Theme', this.systemInfoData.theme.toString())
      }
    }
    .width('100%')
    .padding(20)
  }
  
  @Builder
  InfoRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .width(120)
      
      Text(value)
        .fontSize(14)
        .layoutWeight(1)
    }
    .width('100%')
    .height(40)
    .justifyContent(FlexAlign.Start)
    .alignItems(VerticalAlign.Center)
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }
}

// 导出函数供其他模块使用
export {
  getBasicSystemInfo,
  getNetworkStatus,
  getSystemTheme,
  getSpecificProperties
};