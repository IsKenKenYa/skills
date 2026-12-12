import { weatherService } from '@kit.WeatherServiceKit';
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherApp';

interface WeatherUIState {
  temperature: string;
  humidity: string;
  condition: string;
  windSpeed: string;
  visibility: string;
  pressure: string;
  updateTime: string;
  alerts: Array<{
    title: string;
    level: string;
    type: string;
    content: string;
  }>;
  dailyForecast: Array<{
    date: string;
    highTemp: string;
    lowTemp: string;
    condition: string;
  }>;
}

@Entry
@Component
struct WeatherApp {
  @State uiState: WeatherUIState = {
    temperature: '--',
    humidity: '--',
    condition: '--',
    windSpeed: '--',
    visibility: '--',
    pressure: '--',
    updateTime: '--',
    alerts: [],
    dailyForecast: []
  };
  @State isLoading: boolean = false;
  @State errorMessage: string = '';
  @State latitude: number = 22.62;
  @State longitude: number = 114.07;
  @State useCurrentLocation: boolean = false;
  private context: common.Context = getContext(this) as common.Context;

  // 获取当前位置，需申请ohos.permission.APPROXIMATELY_LOCATION和ohos.permission.LOCATION权限
  async getCurrentLocation(): Promise<{latitude: number, longitude: number}> {
    try {
      const result = await geoLocationManager.getCurrentLocation();
      hilog.info(DOMAIN, TAG, `Current location: lat ${result.latitude}, lon ${result.longitude}`);
      return {
        latitude: result.latitude,
        longitude: result.longitude
      };
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `getCurrentLocation failed: ${error.message}`);
      throw new Error('获取位置失败，请检查位置权限');
    }
  }

  async getWeatherData() {
    this.isLoading = true;
    this.errorMessage = '';

    try {
      let location = { latitude: this.latitude, longitude: this.longitude };
      
      if (this.useCurrentLocation) {
        location = await this.getCurrentLocation();
        this.latitude = location.latitude;
        this.longitude = location.longitude;
      }

      // 创建天气请求对象，limitedDatasets可选不传默认返回全量数据
      let request: weatherService.WeatherRequest = {
        location: {
          latitude: location.latitude,
          longitude: location.longitude
        },
        // 请求有限数据集：CURRENT实况天气, ALERTS天气预警, DAILY多日预报
        limitedDatasets: [
          weatherService.Dataset.CURRENT,
          weatherService.Dataset.ALERTS,
          weatherService.Dataset.DAILY
        ]
      };

      let weather = await weatherService.getWeather(request);

      // 处理实况天气数据
      if (weather.current) {
        this.uiState.temperature = `${weather.current.temperature}℃`;
        this.uiState.humidity = `${weather.current.humidity}%`;
        this.uiState.condition = weather.current.condition.description;
        this.uiState.windSpeed = `${weather.current.wind.speed} km/h`;
        this.uiState.visibility = `${weather.current.visibility} km`;
        this.uiState.pressure = `${weather.current.pressure} hPa`;
        this.uiState.updateTime = new Date(weather.current.updateTime).toLocaleString();
      }

      // 处理预警数据，预警数据可能不存在（该区域无预警）
      if (weather.alerts && weather.alerts.length > 0) {
        this.uiState.alerts = weather.alerts.map(alert => ({
          title: alert.title,
          level: alert.levelDescription,
          type: alert.typeDescription,
          content: alert.content
        }));
      }

      // 处理多日预报数据
      if (weather.daily && weather.daily.forecast) {
        this.uiState.dailyForecast = weather.daily.forecast.slice(0, 7).map(day => ({
          date: new Date(day.date).toLocaleDateString(),
          highTemp: `${day.highTemperature}℃`,
          lowTemp: `${day.lowTemperature}℃`,
          condition: day.daytimeForecast?.condition?.description || '--'
        }));
      }

      hilog.info(DOMAIN, TAG, 'Weather data retrieved successfully');
    } catch (err) {
      const error = err as BusinessError;
      this.errorMessage = this.handleError(error.code);
      hilog.error(DOMAIN, TAG, `Weather request failed: ${error.message}`);
    } finally {
      this.isLoading = false;
    }
  }

  // 错误码处理：401参数错误(经纬度超范围), 1011900001能力未配置, 1011900002数据缺失, 1011900003网络错误, 1011900004系统错误
  handleError(code: number): string {
    switch (code) {
      case 401:
        return '参数错误，请检查经纬度范围';
      case 1011900001:
        return '设备不支持天气服务';
      case 1011900002:
        return '该位置暂无天气数据';
      case 1011900003:
        return '网络异常，请检查网络连接';
      case 1011900004:
        return '系统错误，请稍后重试';
      default:
        return `未知错误: ${code}`;
    }
  }

  build() {
    Column() {
      Text('天气应用')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Row() {
        Toggle({ type: ToggleType.Switch, isOn: this.useCurrentLocation })
          .onChange((isOn: boolean) => {
            this.useCurrentLocation = isOn;
          })
          .margin({ right: 10 })
        
        Text('使用当前位置')
          .fontSize(16)
      }
      .margin({ bottom: 20 })

      if (!this.useCurrentLocation) {
        Row() {
          TextInput({ placeholder: '纬度 (-90~90)', text: this.latitude.toString() })
            .type(InputType.Number)
            .onChange((value: string) => {
              this.latitude = parseFloat(value) || 0;
            })
            .width('40%')
            .margin({ right: 10 })
          
          TextInput({ placeholder: '经度 (-180~180)', text: this.longitude.toString() })
            .type(InputType.Number)
            .onChange((value: string) => {
              this.longitude = parseFloat(value) || 0;
            })
            .width('40%')
        }
        .margin({ bottom: 20 })
      }

      Button(this.isLoading ? '加载中...' : '获取天气')
        .fontSize(18)
        .enabled(!this.isLoading)
        .onClick(() => {
          this.getWeatherData();
        })
        .margin({ bottom: 20 })

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(16)
          .color('#FF0000')
          .margin({ bottom: 20 })
      }

      if (this.uiState.temperature !== '--') {
        Column() {
          Row() {
            Text(this.uiState.temperature)
              .fontSize(48)
              .fontWeight(FontWeight.Bold)
              .margin({ right: 20 })
            
            Column() {
              Text(this.uiState.condition)
                .fontSize(20)
              Text(this.uiState.updateTime)
                .fontSize(12)
                .fontColor('#888888')
            }
          }
          .margin({ bottom: 20 })

          Row() {
            Column() {
              Text('湿度')
                .fontSize(14)
              Text(this.uiState.humidity)
                .fontSize(18)
            }
            .margin({ right: 30 })
            
            Column() {
              Text('风速')
                .fontSize(14)
              Text(this.uiState.windSpeed)
                .fontSize(18)
            }
            .margin({ right: 30 })
            
            Column() {
              Text('能见度')
                .fontSize(14)
              Text(this.uiState.visibility)
                .fontSize(18)
            }
          }
          .margin({ bottom: 20 })

          if (this.uiState.alerts.length > 0) {
            Column() {
              Text('天气预警')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 20, bottom: 10 })
              
              ForEach(this.uiState.alerts, (alert) => {
                Column() {
                  Text(`${alert.title} - ${alert.level}`)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                  Text(alert.content)
                    .fontSize(14)
                }
                .padding(10)
                .backgroundColor('#FFE0E0')
                .borderRadius(5)
                .margin({ bottom: 10 })
              })
            }
          }

          if (this.uiState.dailyForecast.length > 0) {
            Column() {
              Text('7日预报')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .margin({ top: 20, bottom: 10 })
              
              ForEach(this.uiState.dailyForecast, (day) => {
                Row() {
                  Text(day.date)
                    .fontSize(14)
                    .width('30%')
                  Text(day.condition)
                    .fontSize(14)
                    .width('40%')
                  Text(`${day.lowTemp} ~ ${day.highTemp}`)
                    .fontSize(14)
                    .width('30%')
                }
                .padding(5)
                .borderRadius(5)
              })
            }
            .margin({ top: 20 })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .padding(20)
        .backgroundColor('#F5F5F5')
        .borderRadius(15)
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}