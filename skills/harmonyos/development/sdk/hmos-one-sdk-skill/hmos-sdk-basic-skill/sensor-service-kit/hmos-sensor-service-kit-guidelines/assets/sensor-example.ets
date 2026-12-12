// 导入传感器模块以及相关公共模块
import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'SensorExample';
const DOMAIN = 0xFF00;

@Entry
@Component
struct SensorExample {
  @State accelerometerData: string = '等待数据...';
  @State sensorList: string = '';
  @State isMonitoring: boolean = false;

  aboutToAppear() {
    this.querySensorList();
  }

  aboutToDisappear() {
    if (this.isMonitoring) {
      this.stopMonitoring();
    }
  }

  // 获取设备上的所有传感器信息，查询不到某个传感器则代表该传感器在此设备上不存在或不可用
  querySensorList() {
    try {
      sensor.getSensorList((error: BusinessError, data: Array<sensor.Sensor>) => {
        if (error) {
          hilog.error(DOMAIN, TAG, 'getSensorList failed: %{public}s', error.message);
          this.sensorList = '查询失败';
        } else {
          hilog.info(DOMAIN, TAG, 'getSensorList success, count: %{public}d', data.length);
          let listInfo = '';
          for (let i = 0; i < data.length; i++) {
            listInfo += `传感器${i + 1}: ${data[i].sensorName}\n`;
          }
          this.sensorList = listInfo;
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'getSensorList exception: %{public}s', e.message);
      this.sensorList = '查询异常';
    }
  }

  // 获取指定传感器类型的属性信息，确认设备是否支持该传感器
  checkSensorAvailability(): boolean {
    try {
      const sensorInfo = sensor.getSingleSensorSync(sensor.SensorId.ACCELEROMETER);
      hilog.info(DOMAIN, TAG, '传感器可用: %{public}s', sensorInfo.sensorName);
      return true;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, '传感器不可用: %{public}s', e.message);
      return false;
    }
  }

  startMonitoring() {
    if (!this.checkSensorAvailability()) {
      this.accelerometerData = '设备不支持加速度传感器';
      return;
    }

    try {
      // 持续监听传感器数据变化，interval为采样周期（纳秒），数值越小数据上报越频繁，功耗越大
      sensor.on(sensor.SensorId.ACCELEROMETER, (data: sensor.AccelerometerResponse) => {
        hilog.info(DOMAIN, TAG, '加速度数据: x=%{public}f, y=%{public}f, z=%{public}f', data.x, data.y, data.z);
        this.accelerometerData = `x: ${data.x.toFixed(2)}\ny: ${data.y.toFixed(2)}\nz: ${data.z.toFixed(2)}`;
      }, { interval: 100000000 });
      
      this.isMonitoring = true;
      hilog.info(DOMAIN, TAG, '开始监听加速度传感器');
      this.accelerometerData = '正在监听...';
      
      this.startSensorStatusMonitoring();
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, '订阅失败: %{public}s', e.message);
      this.accelerometerData = '订阅失败';
    }
  }

  // 监听传感器动态上下线的状态变化，传感器下线时应主动调用off关闭该设备上的传感器
  startSensorStatusMonitoring() {
    try {
      sensor.on('sensorStatusChange', (data: sensor.SensorStatusEvent) => {
        hilog.info(DOMAIN, TAG, '传感器状态变化: sensorId=%{public}d, isOnline=%{public}d', 
          data.sensorId, data.isSensorOnline);
        
        if (!data.isSensorOnline && data.sensorId === sensor.SensorId.ACCELEROMETER) {
          hilog.warn(DOMAIN, TAG, '加速度传感器已下线');
          this.accelerometerData = '传感器已下线';
          this.isMonitoring = false;
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, '状态监听失败: %{public}s', e.message);
    }
  }

  // 注销传感器数据的监听，业务结束后必须调用off()取消监听
  stopMonitoring() {
    try {
      sensor.off(sensor.SensorId.ACCELEROMETER);
      sensor.off('sensorStatusChange');
      this.isMonitoring = false;
      hilog.info(DOMAIN, TAG, '停止监听加速度传感器');
      this.accelerometerData = '已停止监听';
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, '取消监听失败: %{public}s', e.message);
    }
  }

  // 获取一次传感器数据变化
  getSingleData() {
    try {
      sensor.once(sensor.SensorId.ACCELEROMETER, (data: sensor.AccelerometerResponse) => {
        hilog.info(DOMAIN, TAG, '单次数据: x=%{public}f, y=%{public}f, z=%{public}f', data.x, data.y, data.z);
        this.accelerometerData = `单次获取:\nx: ${data.x.toFixed(2)}\ny: ${data.y.toFixed(2)}\nz: ${data.z.toFixed(2)}`;
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, '单次获取失败: %{public}s', e.message);
      this.accelerometerData = '获取失败';
    }
  }

  build() {
    Column() {
      Text('传感器开发示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text('设备传感器列表:')
        .fontSize(18)
        .margin({ top: 10, bottom: 5 });
      
      Text(this.sensorList)
        .fontSize(14)
        .height(100)
        .width('90%')
        .border({ width: 1, color: '#CCCCCC' })
        .padding(10);

      Text('加速度数据:')
        .fontSize(18)
        .margin({ top: 20, bottom: 5 });
      
      Text(this.accelerometerData)
        .fontSize(16)
        .height(80)
        .width('90%')
        .border({ width: 1, color: '#CCCCCC' })
        .padding(10);

      Row() {
        Button('开始监听')
          .onClick(() => this.startMonitoring())
          .enabled(!this.isMonitoring)
          .margin({ right: 10 });
        
        Button('停止监听')
          .onClick(() => this.stopMonitoring())
          .enabled(this.isMonitoring)
          .margin({ right: 10 });
        
        Button('单次获取')
          .onClick(() => this.getSingleData())
      }
      .margin({ top: 20 });

      Button('查询传感器列表')
        .onClick(() => this.querySensorList())
        .margin({ top: 10 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}