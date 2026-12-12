/**
 * 异步获取系统信息示例
 * 使用getSystemInfo API异步获取系统信息属性(包含窗口属性)
 * 
 * 适用场景: 获取窗口尺寸、状态栏高度、安全区域等属性
 * API版本: 5.0.0(12)及以上
 * 设备支持: Phone、Tablet、2in1、Wearable(5.1.0+)、TV(5.1.0+)、Car(26.0.0+)
 * 
 * 注意: windowWidth、windowHeight、statusBarHeight、screenSafeArea属性
 *       只能通过异步接口getSystemInfo获取,不能使用getSystemInfoSync
 */

import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { ColorMode } from '@kit.ArkUI';

const TAG = 'SystemInfoAsyncExample';
const DOMAIN = 0x0000;

/**
 * 异步获取窗口相关属性
 * windowWidth、windowHeight、statusBarHeight、screenSafeArea只能通过异步接口获取
 */
async function getWindowInfo(): Promise<void> {
  hilog.info(DOMAIN, TAG, '=== Getting Window Info (Async) ===');
  
  // 定义要获取的窗口相关属性
  const properties: Array<atomicService.SystemInfoType> = [
    'windowWidth',        // 可使用窗口宽度(px)
    'windowHeight',       // 可使用窗口高度(px)
    'statusBarHeight',    // 状态栏高度(px)
    'screenSafeArea',     // 安全区域(AvoidArea对象)
    'screenWidth',        // 屏幕宽度(完整宽度)
    'screenHeight',       // 屏幕高度(完整高度)
    'theme'               // 主题模式
  ];
  
  try {
    // 使用异步接口获取窗口信息
    const systemInfo = await atomicService.getSystemInfo(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got window info asynchronously');
    
    // 处理窗口尺寸
    if (systemInfo.windowWidth !== undefined && systemInfo.windowHeight !== undefined) {
      const windowWidth = systemInfo.windowWidth;
      const windowHeight = systemInfo.windowHeight;
      hilog.info(DOMAIN, TAG, `Window Size: ${windowWidth}x${windowHeight}px`);
      
      // 计算窗口与屏幕的比例
      if (systemInfo.screenWidth !== undefined && systemInfo.screenHeight !== undefined) {
        const widthRatio = windowWidth / systemInfo.screenWidth;
        const heightRatio = windowHeight / systemInfo.screenHeight;
        hilog.info(DOMAIN, TAG, `Window ratio: ${widthRatio.toFixed(2)}x${heightRatio.toFixed(2)}`);
        
        // 判断是否全屏显示
        if (widthRatio === 1 && heightRatio === 1) {
          hilog.info(DOMAIN, TAG, 'Window is fullscreen');
        } else {
          hilog.info(DOMAIN, TAG, 'Window is not fullscreen, has system bars');
        }
      }
      
      // 根据窗口尺寸调整布局
      if (windowWidth >= 1920) {
        hilog.info(DOMAIN, TAG, 'Large window, use multi-column layout');
      } else if (windowWidth >= 1080) {
        hilog.info(DOMAIN, TAG, 'Medium window, use single column layout');
      } else {
        hilog.info(DOMAIN, TAG, 'Small window, use compact layout');
      }
    }
    
    // 处理状态栏高度
    if (systemInfo.statusBarHeight !== undefined) {
      const statusBarHeight = systemInfo.statusBarHeight;
      hilog.info(DOMAIN, TAG, `Status Bar Height: ${statusBarHeight}px`);
      
      // 在布局时预留状态栏空间
      hilog.info(DOMAIN, TAG, `Layout should start from top: ${statusBarHeight}px`);
      
      // 计算可用高度
      if (systemInfo.windowHeight !== undefined) {
        const availableHeight = systemInfo.windowHeight - statusBarHeight;
        hilog.info(DOMAIN, TAG, `Available height (excluding status bar): ${availableHeight}px`);
      }
    }
    
    // 处理安全区域
    if (systemInfo.screenSafeArea !== undefined) {
      const safeArea = systemInfo.screenSafeArea;
      hilog.info(DOMAIN, TAG, 'Screen Safe Area received');
      
      // AvoidArea包含四个区域: leftRect, topRect, rightRect, bottomRect
      // 每个区域都有left, top, width, height属性
      
      // 左侧安全区域
      if (safeArea.leftRect !== undefined) {
        hilog.info(DOMAIN, TAG, 
          `Left Safe Area: left=${safeArea.leftRect.left}, width=${safeArea.leftRect.width}`);
      }
      
      // 顶部安全区域
      if (safeArea.topRect !== undefined) {
        hilog.info(DOMAIN, TAG, 
          `Top Safe Area: top=${safeArea.topRect.top}, height=${safeArea.topRect.height}`);
      }
      
      // 右侧安全区域
      if (safeArea.rightRect !== undefined) {
        hilog.info(DOMAIN, TAG, 
          `Right Safe Area: left=${safeArea.rightRect.left}, width=${safeArea.rightRect.width}`);
      }
      
      // 底部安全区域
      if (safeArea.bottomRect !== undefined) {
        hilog.info(DOMAIN, TAG, 
          `Bottom Safe Area: top=${safeArea.bottomRect.top}, height=${safeArea.bottomRect.height}`);
      }
      
      // 根据安全区域调整UI布局
      hilog.info(DOMAIN, TAG, 'Important: UI elements should be placed within safe area');
      hilog.info(DOMAIN, TAG, 'Avoid placing interactive elements in unsafe areas');
    }
    
    // 处理主题
    if (systemInfo.theme !== undefined) {
      const theme = systemInfo.theme;
      hilog.info(DOMAIN, TAG, `Theme: ${theme}`);
      
      if (theme === ColorMode.DARK) {
        hilog.info(DOMAIN, TAG, 'Dark mode: use dark color scheme');
      } else {
        hilog.info(DOMAIN, TAG, 'Light mode: use light color scheme');
      }
    }
    
  } catch (error) {
    const businessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Failed to get window info: ${businessError.code}, ${businessError.message}`);
    
    // 错误处理
    if (businessError.code === 801) {
      hilog.error(DOMAIN, TAG, 'Capability not supported on this device');
    } else {
      hilog.error(DOMAIN, TAG, 'Unknown error occurred');
    }
  }
}

/**
 * 获取完整的系统信息(异步方式)
 * 包含所有支持的属性
 */
async function getFullSystemInfoAsync(): Promise<void> {
  hilog.info(DOMAIN, TAG, '=== Getting Full System Info (Async) ===');
  
  // 定义完整的属性列表
  const properties: Array<atomicService.SystemInfoType> = [
    'brand',
    'deviceModel',
    'screenWidth',
    'screenHeight',
    'statusBarHeight',
    'screenSafeArea',
    'language',
    'osFullName',
    'fontSizeSetting',
    'sdkApiVersion',
    'bluetoothEnabled',
    'wifiEnabled',
    'locationEnabled',
    'deviceOrientation',
    'theme',
    'windowWidth',
    'windowHeight'
  ];
  
  try {
    const systemInfo = await atomicService.getSystemInfo(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got full system info');
    
    // 处理所有信息
    hilog.info(DOMAIN, TAG, '=== Full System Information ===');
    
    // 设备基本信息
    if (systemInfo.brand !== undefined) {
      hilog.info(DOMAIN, TAG, `Brand: ${systemInfo.brand}`);
    }
    if (systemInfo.deviceModel !== undefined) {
      hilog.info(DOMAIN, TAG, `Model: ${systemInfo.deviceModel}`);
    }
    
    // 屏幕信息
    if (systemInfo.screenWidth !== undefined && systemInfo.screenHeight !== undefined) {
      hilog.info(DOMAIN, TAG, `Screen: ${systemInfo.screenWidth}x${systemInfo.screenHeight}px`);
    }
    
    // 窗口信息(仅异步接口可获取)
    if (systemInfo.windowWidth !== undefined && systemInfo.windowHeight !== undefined) {
      hilog.info(DOMAIN, TAG, `Window: ${systemInfo.windowWidth}x${systemInfo.windowHeight}px`);
    }
    if (systemInfo.statusBarHeight !== undefined) {
      hilog.info(DOMAIN, TAG, `Status Bar: ${systemInfo.statusBarHeight}px`);
    }
    if (systemInfo.screenSafeArea !== undefined) {
      hilog.info(DOMAIN, TAG, 'Safe Area: received');
    }
    
    // 系统信息
    if (systemInfo.language !== undefined) {
      hilog.info(DOMAIN, TAG, `Language: ${systemInfo.language}`);
    }
    if (systemInfo.osFullName !== undefined) {
      hilog.info(DOMAIN, TAG, `OS: ${systemInfo.osFullName}`);
    }
    if (systemInfo.fontSizeSetting !== undefined) {
      hilog.info(DOMAIN, TAG, `Font Scale: ${systemInfo.fontSizeSetting}`);
    }
    if (systemInfo.sdkApiVersion !== undefined) {
      hilog.info(DOMAIN, TAG, `API Version: ${systemInfo.sdkApiVersion}`);
    }
    
    // 网络状态
    if (systemInfo.bluetoothEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Bluetooth: ${systemInfo.bluetoothEnabled}`);
    }
    if (systemInfo.wifiEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Wi-Fi: ${systemInfo.wifiEnabled}`);
    }
    if (systemInfo.locationEnabled !== undefined) {
      hilog.info(DOMAIN, TAG, `Location: ${systemInfo.locationEnabled}`);
    }
    
    // 设备方向和主题
    if (systemInfo.deviceOrientation !== undefined) {
      hilog.info(DOMAIN, TAG, `Orientation: ${systemInfo.deviceOrientation}`);
    }
    if (systemInfo.theme !== undefined) {
      hilog.info(DOMAIN, TAG, `Theme: ${systemInfo.theme}`);
    }
    
    hilog.info(DOMAIN, TAG, '=== End of Information ===');
    
  } catch (error) {
    const businessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, `Failed: ${businessError.code}, ${businessError.message}`);
  }
}

/**
 * 使用Promise.then方式获取系统信息
 */
function getSystemInfoWithThen(): void {
  hilog.info(DOMAIN, TAG, '=== Getting System Info with .then() ===');
  
  const properties: Array<atomicService.SystemInfoType> = [
    'windowWidth',
    'windowHeight',
    'statusBarHeight'
  ];
  
  atomicService.getSystemInfo(properties)
    .then((data: atomicService.SystemInfo) => {
      hilog.info(DOMAIN, TAG, 'Successfully got system info');
      
      if (data.windowWidth !== undefined && data.windowHeight !== undefined) {
        hilog.info(DOMAIN, TAG, `Window: ${data.windowWidth}x${data.windowHeight}px`);
      }
      
      if (data.statusBarHeight !== undefined) {
        hilog.info(DOMAIN, TAG, `Status Bar: ${data.statusBarHeight}px`);
      }
    })
    .catch((error: BusinessError) => {
      hilog.error(DOMAIN, TAG, `Promise error: ${error.code}, ${error.message}`);
      
      if (error.code === 801) {
        hilog.error(DOMAIN, TAG, 'Capability not supported');
      }
    });
}

/**
 * 错误处理和降级方案示例
 */
async function getSystemInfoWithFallback(): Promise<atomicService.SystemInfo | null> {
  hilog.info(DOMAIN, TAG, '=== Getting System Info with Fallback ===');
  
  const properties: Array<atomicService.SystemInfoType> = [
    'windowWidth',
    'windowHeight',
    'screenWidth',
    'screenHeight'
  ];
  
  try {
    const systemInfo = await atomicService.getSystemInfo(properties);
    hilog.info(DOMAIN, TAG, 'Successfully got system info');
    return systemInfo;
    
  } catch (error) {
    const businessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, `Failed: ${businessError.code}, ${businessError.message}`);
    
    if (businessError.code === 801) {
      // 设备不支持,返回默认值
      hilog.warn(DOMAIN, TAG, 'Device not supported, using fallback values');
      
      // 返回默认的系统信息对象
      return {
        windowWidth: 1080,
        windowHeight: 1920,
        screenWidth: 1080,
        screenHeight: 1920,
        brand: 'Unknown',
        deviceModel: 'Unknown',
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
    
    // 其他错误返回null
    return null;
  }
}

/**
 * UI组件示例:显示异步获取的系统信息
 */
@Entry
@Component
struct SystemInfoAsyncExample {
  @State systemInfoData: atomicService.SystemInfo | null = null;
  @State isLoading: boolean = true;
  @State errorMsg: string = '';
  
  async aboutToAppear(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Component about to appear');
    
    // 异步获取系统信息
    await this.loadSystemInfo();
  }
  
  private async loadSystemInfo(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Loading system info...');
    this.isLoading = true;
    this.errorMsg = '';
    
    const properties: Array<atomicService.SystemInfoType> = [
      'brand',
      'deviceModel',
      'screenWidth',
      'screenHeight',
      'windowWidth',
      'windowHeight',
      'statusBarHeight',
      'screenSafeArea',
      'language',
      'osFullName',
      'theme'
    ];
    
    try {
      this.systemInfoData = await atomicService.getSystemInfo(properties);
      hilog.info(DOMAIN, TAG, 'Successfully loaded system info');
      this.isLoading = false;
      
    } catch (error) {
      const businessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed: ${businessError.code}, ${businessError.message}`);
      this.isLoading = false;
      this.errorMsg = `Error: ${businessError.code}`;
      
      // 使用降级方案
      if (businessError.code === 801) {
        this.errorMsg = 'Device not supported';
      }
    }
  }
  
  build() {
    Column() {
      Text('System Info Async Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      if (this.isLoading) {
        // 加载中状态
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#007DFF')
        
        Text('Loading system info...')
          .fontSize(16)
          .margin({ top: 10 })
          
      } else if (this.errorMsg !== '') {
        // 错误状态
        Text(this.errorMsg)
          .fontSize(16)
          .fontColor('#FF0000')
          .margin({ top: 20 })
        
        Button('Retry')
          .onClick(() => {
            this.loadSystemInfo();
          })
          .margin({ top: 10 })
          
      } else if (this.systemInfoData !== null) {
        // 成功状态
        this.buildInfoUI()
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
    
    Scroll() {
      Column() {
        // 设备信息
        this.InfoSection('Device Info')
        this.InfoRow('Brand', this.systemInfoData.brand ?? 'Unknown')
        this.InfoRow('Model', this.systemInfoData.deviceModel ?? 'Unknown')
        
        // 屏幕信息
        this.InfoSection('Screen Info')
        if (this.systemInfoData.screenWidth !== undefined && this.systemInfoData.screenHeight !== undefined) {
          this.InfoRow('Screen Size', `${this.systemInfoData.screenWidth}x${this.systemInfoData.screenHeight}px`)
        }
        
        // 窗口信息(异步接口获取)
        this.InfoSection('Window Info (Async Only)')
        if (this.systemInfoData.windowWidth !== undefined && this.systemInfoData.windowHeight !== undefined) {
          this.InfoRow('Window Size', `${this.systemInfoData.windowWidth}x${this.systemInfoData.windowHeight}px`)
        }
        if (this.systemInfoData.statusBarHeight !== undefined) {
          this.InfoRow('Status Bar', `${this.systemInfoData.statusBarHeight}px`)
        }
        if (this.systemInfoData.screenSafeArea !== undefined) {
          this.InfoRow('Safe Area', 'Received (see details below)')
          this.buildSafeAreaDetails()
        }
        
        // 系统信息
        this.InfoSection('System Info')
        this.InfoRow('Language', this.systemInfoData.language ?? 'Unknown')
        this.InfoRow('OS', this.systemInfoData.osFullName ?? 'Unknown')
        
        // 主题
        if (this.systemInfoData.theme !== undefined) {
          this.InfoSection('Theme')
          this.InfoRow('Theme', this.systemInfoData.theme.toString())
        }
      }
      .width('100%')
      .padding(20)
    }
    .width('100%')
    .height('100%')
  }
  
  @Builder
  InfoSection(title: string) {
    Text(title)
      .fontSize(18)
      .fontWeight(FontWeight.Bold)
      .margin({ top: 20, bottom: 10 })
      .width('100%')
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
    .justifyContent(FlexAlign.Start)
    .alignItems(VerticalAlign.Center)
    .border({ width: { bottom: 1 }, color: '#E0E0E0' })
  }
  
  @Builder
  buildSafeAreaDetails() {
    if (this.systemInfoData?.screenSafeArea === undefined) {
      return;
    }
    
    const safeArea = this.systemInfoData.screenSafeArea;
    
    Column() {
      Text('Safe Area Details')
        .fontSize(14)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 10, bottom: 5 })
      
      if (safeArea.leftRect !== undefined) {
        Text(`Left: ${safeArea.leftRect.left}px, width: ${safeArea.leftRect.width}px`)
          .fontSize(12)
          .margin({ top: 5 })
      }
      
      if (safeArea.topRect !== undefined) {
        Text(`Top: ${safeArea.topRect.top}px, height: ${safeArea.topRect.height}px`)
          .fontSize(12)
          .margin({ top: 5 })
      }
      
      if (safeArea.rightRect !== undefined) {
        Text(`Right: ${safeArea.rightRect.left}px, width: ${safeArea.rightRect.width}px`)
          .fontSize(12)
          .margin({ top: 5 })
      }
      
      if (safeArea.bottomRect !== undefined) {
        Text(`Bottom: ${safeArea.bottomRect.top}px, height: ${safeArea.bottomRect.height}px`)
          .fontSize(12)
          .margin({ top: 5 })
      }
    }
    .width('100%')
    .padding(10)
    .backgroundColor('#F0F0F0')
    .borderRadius(5)
  }
}

// 导出函数供其他模块使用
export {
  getWindowInfo,
  getFullSystemInfoAsync,
  getSystemInfoWithThen,
  getSystemInfoWithFallback
};