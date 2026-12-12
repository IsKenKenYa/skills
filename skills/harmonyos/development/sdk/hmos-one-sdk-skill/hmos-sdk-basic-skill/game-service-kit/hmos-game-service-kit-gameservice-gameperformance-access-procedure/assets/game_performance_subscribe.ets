import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GamePerformanceSubscribe {
  // 设备状态变化回调，data包含温控档位tempLevel、GPU性能信息gpuInfo、温度变化趋势thermalInfo
  private callback: (data: gamePerformance.DeviceInfo) => void = (data) => {
    // 温控档位，档位越高表示温度越高
    hilog.info(0x0001, 'GamePerformanceSubscribe', `Device state changed. tempLevel: ${data.tempLevel}`);
    
    // GPU性能信息，Mali系列GPU不支持采集
    if (data.gpuInfo) {
      hilog.info(0x0001, 'GamePerformanceSubscribe', 
        `GPU Load: ${data.gpuInfo.gpuLoadLevel}, Vertex: ${data.gpuInfo.vertexLoadLevel}, Fragment: ${data.gpuInfo.fragmentLoadLevel}`);
    }
    
    // 温度变化趋势数据
    if (data.thermalInfo) {
      hilog.info(0x0001, 'GamePerformanceSubscribe', 
        `Thermal Margin: ${data.thermalInfo.thermalMargin}s, Trend: ${data.thermalInfo.thermalTrend}`);
    }
  };

  // 订阅所有设备状态变化
  subscribeAllDeviceStates(): void {
    try {
      gamePerformance.on('deviceStateChanged', this.callback);
      hilog.info(0x0001, 'GamePerformanceSubscribe', 'Subscribed to all device state changes.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceSubscribe', `Failed to subscribe. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 按需订阅特定设备状态变化，传入需要订阅的设备状态信息类型
  subscribeSpecificDeviceStates(types: Array<gamePerformance.DeviceInfoType>): void {
    try {
      gamePerformance.on('deviceStateChanged', this.callback, types);
      hilog.info(0x0001, 'GamePerformanceSubscribe', `Subscribed to specific device state changes.`);
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceSubscribe', `Failed to subscribe. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 取消所有订阅（不传callback则取消deviceStateChanged事件的所有callback订阅）
  unsubscribeAll(): void {
    try {
      gamePerformance.off('deviceStateChanged');
      hilog.info(0x0001, 'GamePerformanceSubscribe', 'Unsubscribed all device state changes.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceSubscribe', `Failed to unsubscribe. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  // 取消指定callback的订阅（传入callback取消对应订阅）
  unsubscribeSpecific(): void {
    try {
      gamePerformance.off('deviceStateChanged', this.callback);
      hilog.info(0x0001, 'GamePerformanceSubscribe', 'Unsubscribed specific callback.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceSubscribe', `Failed to unsubscribe. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }
}