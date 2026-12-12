import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GamePerformanceQuery {
  // 查询所有设备状态信息（GPU负载和温度变化趋势），使用Promise异步回调
  async queryAllDeviceInfo(): Promise<gamePerformance.DeviceInfo> {
    try {
      // GPU负载信息查询参数
      let gpuParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.GPU
      };
      // 温度变化趋势数据查询参数
      let thermalParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.THERMAL
      };
      let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [gpuParam, thermalParam];
      
      // 查询设备状态信息
      let deviceInfo = await gamePerformance.getDeviceInfoByScope(gameInfos);
      
      hilog.info(0x0001, 'GamePerformanceQuery', `Query succeeded. tempLevel: ${deviceInfo.tempLevel}`);
      
      if (deviceInfo.gpuInfo) {
        hilog.info(0x0001, 'GamePerformanceQuery', 
          `GPU Info - Load: ${deviceInfo.gpuInfo.gpuLoadLevel}, Vertex: ${deviceInfo.gpuInfo.vertexLoadLevel}, Fragment: ${deviceInfo.gpuInfo.fragmentLoadLevel}`);
      }
      
      if (deviceInfo.thermalInfo) {
        hilog.info(0x0001, 'GamePerformanceQuery', 
          `Thermal Info - Margin: ${deviceInfo.thermalInfo.thermalMargin}s, Trend: ${deviceInfo.thermalInfo.thermalTrend}`);
      }
      
      return deviceInfo;
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceQuery', `Failed to query. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 查询GPU性能信息，Mali系列GPU不支持采集GPU性能信息
  async queryGPUInfo(): Promise<gamePerformance.DeviceInfo> {
    try {
      let gpuParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.GPU
      };
      let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [gpuParam];
      
      let deviceInfo = await gamePerformance.getDeviceInfoByScope(gameInfos);
      
      if (deviceInfo.gpuInfo) {
        hilog.info(0x0001, 'GamePerformanceQuery', 
          `GPU Info - Load: ${deviceInfo.gpuInfo.gpuLoadLevel}, Current Frequency: ${deviceInfo.gpuInfo.currentFrequency}kHz`);
      } else {
        hilog.warn(0x0001, 'GamePerformanceQuery', 'GPU Info is not available (possibly Mali GPU)');
      }
      
      return deviceInfo;
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceQuery', `Failed to query GPU info. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 查询温度变化趋势数据，需设备启动至少一分钟，否则返回1010300003
  async queryThermalInfo(): Promise<gamePerformance.DeviceInfo> {
    try {
      let thermalParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.THERMAL
      };
      let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [thermalParam];
      
      let deviceInfo = await gamePerformance.getDeviceInfoByScope(gameInfos);
      
      hilog.info(0x0001, 'GamePerformanceQuery', `Temp Level: ${deviceInfo.tempLevel}`);
      
      if (deviceInfo.thermalInfo) {
        hilog.info(0x0001, 'GamePerformanceQuery', 
          `Thermal Info - Margin: ${deviceInfo.thermalInfo.thermalMargin}s, Trend: ${deviceInfo.thermalInfo.thermalTrend}`);
      }
      
      return deviceInfo;
    } catch (error) {
      let err = error as BusinessError;
      if (err.code === 1010300003) {
        hilog.error(0x0001, 'GamePerformanceQuery', 'Device needs to run at least 1 minute before querying thermal trend');
      } else {
        hilog.error(0x0001, 'GamePerformanceQuery', `Failed to query thermal info. Code: ${err.code}, message: ${err.message}`);
      }
      throw error;
    }
  }

  // 查询指定温控档位的温度信息，通过THERMAL_TEMP_LEVEL参数指定目标档位
  async queryThermalInfoByLevel(tempLevel: number): Promise<gamePerformance.DeviceInfo> {
    try {
      let thermalParam: gamePerformance.DeviceInfoParameter = {
        deviceInfoType: gamePerformance.DeviceInfoType.THERMAL,
        parameters: {
          [gamePerformance.DeviceInfoParameterKey.THERMAL_TEMP_LEVEL]: tempLevel.toString()
        }
      };
      let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [thermalParam];
      
      let deviceInfo = await gamePerformance.getDeviceInfoByScope(gameInfos);
      
      hilog.info(0x0001, 'GamePerformanceQuery', `Temp Level: ${deviceInfo.tempLevel}`);
      
      if (deviceInfo.thermalInfo) {
        hilog.info(0x0001, 'GamePerformanceQuery', 
          `Time to reach level ${tempLevel}: ${deviceInfo.thermalInfo.thermalMargin}s`);
      }
      
      return deviceInfo;
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceQuery', `Failed to query thermal info for level ${tempLevel}. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }
}