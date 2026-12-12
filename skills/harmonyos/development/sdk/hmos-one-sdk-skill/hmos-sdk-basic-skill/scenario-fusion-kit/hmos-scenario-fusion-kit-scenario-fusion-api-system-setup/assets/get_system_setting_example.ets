// 导入Scenario Fusion Kit模块以及相关公共模块
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

interface SystemSettingResult {
  bluetoothEnabled: boolean;
  locationEnabled: boolean;
  wifiEnabled: boolean;
  deviceOrientation: string;
}

@Entry
@Component
struct SystemSettingExample {
  @State bluetoothStatus: string = '未知';
  @State locationStatus: string = '未知';
  @State wifiStatus: string = '未知';
  @State deviceOrientation: string = '未知';
  @State errorMessage: string = '';

  aboutToAppear(): void {
    this.getAllSystemSettings();
  }

  async getAllSystemSettings(): Promise<void> {
    try {
      // 定义要获取的系统设置属性数组
      const properties: Array<atomicService.SystemSettingType> = [
        'bluetoothEnabled',   // 蓝牙系统开关
        'locationEnabled',    // 地理位置的系统开关
        'wifiEnabled',        // Wi-Fi的系统开关
        'deviceOrientation'   // 设备当前显示的方向
      ];

      // 调用该方法获取系统设置属性，包括蓝牙、位置、Wi-Fi状态和设备方向信息
      const data: atomicService.SystemSettingInfo = atomicService.getSystemSetting(properties);

      hilog.info(0x0000, 'SystemSettingExample', '成功获取系统设置信息');

      this.bluetoothStatus = data.bluetoothEnabled ? '已开启' : '已关闭';
      this.locationStatus = data.locationEnabled ? '已开启' : '已关闭';
      this.wifiStatus = data.wifiEnabled ? '已开启' : '已关闭';
      this.deviceOrientation = data.deviceOrientation === 'portrait' ? '竖屏' : '横屏';

    } catch (error) {
      const err = error as BusinessError;
      this.handleSystemSettingError(err);
    }
  }

  getSingleSetting(property: atomicService.SystemSettingType): void {
    try {
      const data: atomicService.SystemSettingInfo = atomicService.getSystemSetting([property]);

      switch (property) {
        case 'bluetoothEnabled':
          this.bluetoothStatus = data.bluetoothEnabled ? '已开启' : '已关闭';
          hilog.info(0x0000, 'SystemSettingExample', 
            '蓝牙状态: %{public}s', this.bluetoothStatus);
          break;
        case 'locationEnabled':
          this.locationStatus = data.locationEnabled ? '已开启' : '已关闭';
          hilog.info(0x0000, 'SystemSettingExample', 
            '定位状态: %{public}s', this.locationStatus);
          break;
        case 'wifiEnabled':
          this.wifiStatus = data.wifiEnabled ? '已开启' : '已关闭';
          hilog.info(0x0000, 'SystemSettingExample', 
            'WiFi状态: %{public}s', this.wifiStatus);
          break;
        case 'deviceOrientation':
      // "portrait"表示竖屏，"landscape"表示横屏
      this.deviceOrientation = data.deviceOrientation === 'portrait' ? '竖屏' : '横屏';
          hilog.info(0x0000, 'SystemSettingExample', 
            '设备方向: %{public}s', this.deviceOrientation);
          break;
      }
    } catch (error) {
      const err = error as BusinessError;
      this.handleSystemSettingError(err);
    }
  }

  getSystemSettingWithFallback(): SystemSettingResult {
    const defaultValues: SystemSettingResult = {
      bluetoothEnabled: false,
      locationEnabled: false,
      wifiEnabled: false,
      deviceOrientation: 'portrait'
    };

    try {
      const properties: Array<atomicService.SystemSettingType> = [
        'bluetoothEnabled',   // 蓝牙系统开关
        'locationEnabled',    // 地理位置的系统开关
        'wifiEnabled',        // Wi-Fi的系统开关
        'deviceOrientation'   // 设备当前显示的方向
      ];

      const result = atomicService.getSystemSetting(properties);

      return {
        bluetoothEnabled: result.bluetoothEnabled ?? defaultValues.bluetoothEnabled,
        locationEnabled: result.locationEnabled ?? defaultValues.locationEnabled,
        wifiEnabled: result.wifiEnabled ?? defaultValues.wifiEnabled,
        deviceOrientation: result.deviceOrientation ?? defaultValues.deviceOrientation
      };
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(0x0000, 'SystemSettingExample', 
        '获取系统设置失败，使用默认值。错误码: %{public}d', err.code);
      return defaultValues;
    }
  }

  handleSystemSettingError(error: BusinessError): void {
    switch (error.code) {
      case 801:
        // 设备不支持此功能
        this.errorMessage = '设备不支持此功能';
        hilog.error(0x0001, 'SystemSettingExample', '设备不支持Capability not supported');
        break;
      default:
        this.errorMessage = `获取失败: ${error.message}`;
        hilog.error(0x0001, 'SystemSettingExample', 
          '未知错误: %{public}d, %{public}s', error.code, error.message);
    }
  }

  build() {
    Column() {
      Text('系统设置属性示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Divider().height(1).margin({ bottom: 20 });

      Text(`蓝牙状态: ${this.bluetoothStatus}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      Text(`定位状态: ${this.locationStatus}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      Text(`WiFi状态: ${this.wifiStatus}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      Text(`设备方向: ${this.deviceOrientation}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(16)
          .fontColor(Color.Red)
          .margin({ top: 20 });
      }

      Divider().height(1).margin({ top: 20, bottom: 20 });

      Button('获取所有设置')
        .onClick(() => {
          this.getAllSystemSettings();
        })
        .width('80%')
        .margin({ bottom: 10 });

      Button('获取蓝牙状态')
        .onClick(() => {
          this.getSingleSetting('bluetoothEnabled');
        })
        .width('80%')
        .margin({ bottom: 10 });

      Button('获取WiFi状态')
        .onClick(() => {
          this.getSingleSetting('wifiEnabled');
        })
        .width('80%')
        .margin({ bottom: 10 });

      Button('获取定位状态')
        .onClick(() => {
          this.getSingleSetting('locationEnabled');
        })
        .width('80%')
        .margin({ bottom: 10 });

      Button('获取设备方向')
        .onClick(() => {
          this.getSingleSetting('deviceOrientation');
        })
        .width('80%');
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}