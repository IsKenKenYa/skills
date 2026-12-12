import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GamePerformanceManager {
  private isInitialized: boolean = false;
  private deviceStateCallback: (data: gamePerformance.DeviceInfo) => void;

  constructor() {
    this.deviceStateCallback = (data: gamePerformance.DeviceInfo) => {
      this.handleDeviceStateChange(data);
    };
  }

  // 初始化游戏场景感知模块，init接口是调用其他接口的前提
  async initialize(bundleName: string, appVersion: string): Promise<void> {
    hilog.info(0x0001, 'GamePerformanceManager', 'Starting initialization...');

    // 游戏包信息，messageType为0标识游戏包体消息
    let gamePackageInfo: gamePerformance.GamePackageInfo = {
      messageType: 0,
      bundleName: bundleName,
      appVersion: appVersion,
      engineType: 1,
      engineVersion: '2023.1',
      gameType: 3,
      vulkanSupported: true
    };

    try {
      await gamePerformance.init(gamePackageInfo);
      this.isInitialized = true;
      hilog.info(0x0001, 'GamePerformanceManager', 'Initialization succeeded.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceManager', `Initialization failed. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 订阅设备状态变化，需先完成初始化
  subscribeDeviceState(): void {
    if (!this.isInitialized) {
      hilog.error(0x0001, 'GamePerformanceManager', 'Must initialize first before subscribing.');
      return;
    }

    try {
      gamePerformance.on('deviceStateChanged', this.deviceStateCallback);
      hilog.info(0x0001, 'GamePerformanceManager', 'Successfully subscribed to device state changes.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceManager', `Subscription failed. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 处理设备状态变化，根据温控档位、GPU负载和温度趋势调整游戏设置
  private handleDeviceStateChange(data: gamePerformance.DeviceInfo): void {
    hilog.info(0x0001, 'GamePerformanceManager', `Device state changed. tempLevel: ${data.tempLevel}`);

    if (data.gpuInfo) {
      hilog.info(0x0001, 'GamePerformanceManager', 
        `GPU Load: ${data.gpuInfo.gpuLoadLevel}, Vertex: ${data.gpuInfo.vertexLoadLevel}, Fragment: ${data.gpuInfo.fragmentLoadLevel}`);
      
      if (data.gpuInfo.gpuLoadLevel > 8) {
        hilog.warn(0x0001, 'GamePerformanceManager', 'GPU load is high, consider reducing game quality');
      }
    }

    if (data.thermalInfo) {
      hilog.info(0x0001, 'GamePerformanceManager', 
        `Thermal Margin: ${data.thermalInfo.thermalMargin}s, Trend: ${data.thermalInfo.thermalTrend}`);
      
      if (data.thermalInfo.thermalMargin < 30) {
        hilog.warn(0x0001, 'GamePerformanceManager', 'Temperature is rising fast, consider reducing game effects');
      }
    }

    this.adjustGameSettings(data.tempLevel);
  }

  // 根据温控档位调整游戏设置，档位越高温度越高，建议降级越多
  private adjustGameSettings(tempLevel: number): void {
    hilog.info(0x0001, 'GamePerformanceManager', `Adjusting game settings based on tempLevel: ${tempLevel}`);

    switch (tempLevel) {
      case 1:
        hilog.info(0x0001, 'GamePerformanceManager', 'No need to adjust settings.');
        break;
      case 2:
        hilog.info(0x0001, 'GamePerformanceManager', 'Recommend reducing background update speed.');
        break;
      case 3:
        hilog.info(0x0001, 'GamePerformanceManager', 'Recommend pausing background tasks and reducing non-core game quality.');
        break;
      case 4:
        hilog.info(0x0001, 'GamePerformanceManager', 'Recommend reducing game effects and resolution.');
        break;
      case 5:
        hilog.info(0x0001, 'GamePerformanceManager', 'Recommend further reducing resolution and quality.');
        break;
      case 6:
        hilog.info(0x0001, 'GamePerformanceManager', 'Recommend using minimum game quality settings.');
        break;
      default:
        hilog.warn(0x0001, 'GamePerformanceManager', `Unknown tempLevel: ${tempLevel}`);
    }
  }

  // 上报游戏场景信息（messageType:2），需先完成初始化
  async reportGameScene(sceneID: number, importanceLevel: number): Promise<void> {
    if (!this.isInitialized) {
      hilog.error(0x0001, 'GamePerformanceManager', 'Must initialize first before reporting.');
      return;
    }

    let gameSceneInfo: gamePerformance.GameSceneInfo = {
      messageType: 2,
      sceneID: sceneID,
      importanceLevel: importanceLevel,
      sceneTime: 300000,
      recommendedFps: 60,
      currentFps: 55
    };

    try {
      await gamePerformance.updateGameInfo(gameSceneInfo);
      hilog.info(0x0001, 'GamePerformanceManager', `Successfully reported scene ${sceneID} with importance ${importanceLevel}`);
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceManager', `Report failed. Code: ${err.code}, message: ${err.message}`);
    }
  }

  // 查询当前设备状态信息（GPU和温度），需先完成初始化
  async queryCurrentDeviceState(): Promise<gamePerformance.DeviceInfo | null> {
    if (!this.isInitialized) {
      hilog.error(0x0001, 'GamePerformanceManager', 'Must initialize first before querying.');
      return null;
    }

    try {
      let gpuParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.GPU
      };
      let thermalParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.THERMAL
      };
      let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [gpuParam, thermalParam];
      
      let deviceInfo = await gamePerformance.getDeviceInfoByScope(gameInfos);
      hilog.info(0x0001, 'GamePerformanceManager', 'Successfully queried current device state.');
      return deviceInfo;
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceManager', `Query failed. Code: ${err.code}, message: ${err.message}`);
      return null;
    }
  }

  // 取消订阅设备状态变化，传入callback取消指定订阅
  unsubscribeDeviceState(): void {
    try {
      gamePerformance.off('deviceStateChanged', this.deviceStateCallback);
      hilog.info(0x0001, 'GamePerformanceManager', 'Successfully unsubscribed from device state changes.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceManager', `Unsubscribe failed. Code: ${err.code}, message: ${err.message}`);
    }
  }

  async shutdown(): Promise<void> {
    this.unsubscribeDeviceState();
    this.isInitialized = false;
    hilog.info(0x0001, 'GamePerformanceManager', 'Game performance manager shutdown completed.');
  }
}

async function main(): Promise<void> {
  let manager = new GamePerformanceManager();

  try {
    await manager.initialize('com.example.game', '1.0.0');
    
    manager.subscribeDeviceState();
    
    await manager.reportGameScene(7, 4);
    
    let deviceState = await manager.queryCurrentDeviceState();
    if (deviceState) {
      hilog.info(0x0001, 'Main', `Current tempLevel: ${deviceState.tempLevel}`);
    }
    
    await manager.shutdown();
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(0x0001, 'Main', `Error occurred. Code: ${err.code}, message: ${err.message}`);
  }
}