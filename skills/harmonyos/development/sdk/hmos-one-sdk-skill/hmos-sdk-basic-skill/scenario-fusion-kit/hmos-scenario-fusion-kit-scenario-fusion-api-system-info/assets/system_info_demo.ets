// 导入Scenario Fusion Kit模块以及相关公共模块
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

const TAG = 'SystemInfoDemo';
const DOMAIN = 0x0000;

interface SystemInfoData {
  brand: string;
  deviceModel: string;
  screenWidth: number;
  screenHeight: number;
  windowWidth: number;
  windowHeight: number;
  language: string;
  osFullName: string;
  sdkApiVersion: number;
  bluetoothEnabled: boolean;
  wifiEnabled: boolean;
  locationEnabled: boolean;
  deviceOrientation: string;
  theme: string;
}

@Entry
@Component
struct SystemInfoDemo {
  @State systemInfo: SystemInfoData = {
    brand: 'Loading...',
    deviceModel: 'Loading...',
    screenWidth: 0,
    screenHeight: 0,
    windowWidth: 0,
    windowHeight: 0,
    language: 'Loading...',
    osFullName: 'Loading...',
    sdkApiVersion: 0,
    bluetoothEnabled: false,
    wifiEnabled: false,
    locationEnabled: false,
    deviceOrientation: 'Loading...',
    theme: 'Loading...'
  };
  
  @State isLoading: boolean = true;
  @State errorMessage: string = '';

  aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'SystemInfoDemo starting');
    this.loadSystemInfo();
  }

  async loadSystemInfo(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Loading system info...');
    this.isLoading = true;
    this.errorMessage = '';

    try {
      const info = await this.getAllSystemInfo();
      
      if (info) {
        this.systemInfo = {
          brand: info.brand ?? 'Unknown',
          deviceModel: info.deviceModel ?? 'Unknown',
          screenWidth: info.screenWidth ?? 0,
          screenHeight: info.screenHeight ?? 0,
          windowWidth: info.windowWidth ?? 0,
          windowHeight: info.windowHeight ?? 0,
          language: info.language ?? 'Unknown',
          osFullName: info.osFullName ?? 'Unknown',
          sdkApiVersion: info.sdkApiVersion ?? 0,
          bluetoothEnabled: info.bluetoothEnabled ?? false,
          wifiEnabled: info.wifiEnabled ?? false,
          locationEnabled: info.locationEnabled ?? false,
          deviceOrientation: info.deviceOrientation ?? 'Unknown',
          theme: String(info.theme ?? 'Unknown')
        };
        
        hilog.info(DOMAIN, TAG, 'System info loaded successfully');
      } else {
        this.errorMessage = 'Failed to load system info';
      }
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Error: ${err.code} - ${err.message}`;
      hilog.error(DOMAIN, TAG, 'Error loading system info: %{public}s', err.message);
    } finally {
      this.isLoading = false;
    }
  }

  async getAllSystemInfo(): Promise<atomicService.SystemInfo | null> {
    try {
      // 定义要获取的系统信息属性数组
      const properties: atomicService.SystemInfoType[] = [
        'brand',              // 设备品牌
        'deviceModel',        // 设备型号
        'screenWidth',        // 屏幕宽度
        'screenHeight',       // 屏幕高度
        'windowWidth',        // 可使用窗口宽度
        'windowHeight',       // 可使用窗口高度
        'language',           // 系统语言
        'osFullName',         // 系统版本
        'sdkApiVersion',      // SDK API版本
        'bluetoothEnabled',   // 蓝牙开关状态
        'wifiEnabled',        // WiFi开关状态
        'locationEnabled',    // 定位开关状态
        'deviceOrientation',  // 设备方向
        'theme'               // 主题模式
      ];

      // 调用异步API获取系统信息，使用Promise异步回调
      const info = await atomicService.getSystemInfo(properties);
      hilog.info(DOMAIN, TAG, 'Got system info successfully');
      return info;
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'Failed to get system info: %{public}d - %{public}s', err.code, err.message);
      return null;
    }
  }

  build() {
    Column() {
      // Title
      Text('System Information Demo')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      if (this.isLoading) {
        // Loading indicator
        LoadingProgress()
          .size(50)
          .color('#007DFF')
          .margin({ top: 100 });
          
        Text('Loading...')
          .fontSize(16)
          .fontColor('#999999')
          .margin({ top: 10 });
          
      } else if (this.errorMessage) {
        // Error message
        Text(this.errorMessage)
          .fontSize(16)
          .fontColor('#FF0000')
          .margin({ top: 100 });
          
        Button('Retry')
          .margin({ top: 20 })
          .onClick(() => {
            this.loadSystemInfo();
          });
          
      } else {
        // System Information Display
        Scroll() {
          Column() {
            // Device Information Section
            this.SectionHeader('Device Information');
            
            this.InfoItem('Brand', this.systemInfo.brand);
            this.InfoItem('Model', this.systemInfo.deviceModel);
            
            // Screen Information Section
            this.SectionHeader('Screen Information');
            
            this.InfoItem('Screen Size', `${this.systemInfo.screenWidth} x ${this.systemInfo.screenHeight}`);
            this.InfoItem('Window Size', `${this.systemInfo.windowWidth} x ${this.systemInfo.windowHeight}`);
            
            // System Information Section
            this.SectionHeader('System Information');
            
            this.InfoItem('Language', this.systemInfo.language);
            this.InfoItem('OS Version', this.systemInfo.osFullName);
            this.InfoItem('API Version', String(this.systemInfo.sdkApiVersion));
            this.InfoItem('Theme', this.systemInfo.theme);
            
            // System Status Section
            this.SectionHeader('System Status');
            
            this.StatusItem('Bluetooth', this.systemInfo.bluetoothEnabled);
            this.StatusItem('WiFi', this.systemInfo.wifiEnabled);
            this.StatusItem('Location', this.systemInfo.locationEnabled);
            this.InfoItem('Orientation', this.systemInfo.deviceOrientation);
            
            // Refresh Button
            Button('Refresh')
              .width('100%')
              .margin({ top: 20, bottom: 20 })
              .onClick(() => {
                this.loadSystemInfo();
              });
          }
          .padding(15);
        }
        .scrollBarWidth(4)
        .scrollBarColor('#007DFF')
        .edgeEffect(EdgeEffect.Spring);
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5');
  }

  @Builder
  SectionHeader(title: string) {
    Text(title)
      .fontSize(18)
      .fontWeight(FontWeight.Medium)
      .fontColor('#333333')
      .margin({ top: 15, bottom: 10 })
      .width('100%');
  }

  @Builder
  InfoItem(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor('#666666')
        .width('40%');
        
      Text(value)
        .fontSize(14)
        .fontColor('#333333')
        .width('60%');
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .margin({ top: 5 })
    .padding(10);
  }

  @Builder
  StatusItem(label: string, enabled: boolean) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor('#666666')
        .width('40%');
        
      Row() {
        Text(enabled ? 'ON' : 'OFF')
          .fontSize(14)
          .fontColor(enabled ? '#00AA00' : '#FF0000')
          .fontWeight(FontWeight.Medium);
          
        Circle()
          .width(8)
          .height(8)
          .fill(enabled ? '#00AA00' : '#FF0000')
          .margin({ left: 5 });
      }
      .width('60%');
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
    .backgroundColor('#FFFFFF')
    .borderRadius(8)
    .margin({ top: 5 })
    .padding(10);
  }
}

// Entry function
@Entry
@Component
struct EntryComponent {
  build() {
    SystemInfoDemo();
  }
}