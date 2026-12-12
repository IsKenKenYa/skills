import { weatherService } from '@kit.WeatherServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherServiceExample';

@Entry
@Component
struct WeatherExample {
  @State weather: weatherService.Weather | null = null;
  @State errorMessage: string = '';
  @State latitude: number = 22.62;
  @State longitude: number = 114.07;

  // 获取天气数据，纬度范围[-90,90]，经度范围[-180,180]，超出范围返回错误码401
  async getWeatherData() {
    // 创建请求对象，location为经纬度，limitedDatasets可选不传默认返回全量数据
    let request: weatherService.WeatherRequest = {
      location: {
        latitude: this.latitude,
        longitude: this.longitude
      },
      // 请求有限数据集以降低接口时延：CURRENT实况天气, ALERTS天气预警
      limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]
    };

    try {
      // 调用getWeather接口（主线程场景）
      let weather = await weatherService.getWeather(request);
      
      // 处理实况天气数据
      if (weather.current) {
        hilog.info(DOMAIN, TAG, `getWeather current temperature: ${weather.current.temperature}`);
        hilog.info(DOMAIN, TAG, `getWeather current humidity: ${weather.current.humidity}`);
        hilog.info(DOMAIN, TAG, `getWeather current condition: ${weather.current.condition.description}`);
      }

      // 处理预警数据，预警数据可能不存在（该区域无预警）
      if (weather.alerts && weather.alerts.length > 0) {
        hilog.info(DOMAIN, TAG, `getWeather alert: ${weather.alerts[0].title}`);
      }

      this.weather = weather;
      this.errorMessage = '';
    } catch (err) {
      let error = err as BusinessError;
      this.errorMessage = `获取天气失败: ${error.message}`;
      hilog.error(DOMAIN, TAG, `getWeather failed. Code: ${error.code}, message: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('天气服务示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Row() {
        Text(`纬度: ${this.latitude}`)
          .fontSize(16)
          .margin({ right: 20 })
        Text(`经度: ${this.longitude}`)
          .fontSize(16)
      }
      .margin({ bottom: 20 })

      Button('获取天气')
        .fontSize(18)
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

      if (this.weather && this.weather.current) {
        Column() {
          Text(`当前温度: ${this.weather.current.temperature}℃`)
            .fontSize(18)
            .margin({ bottom: 10 })
          
          Text(`湿度: ${this.weather.current.humidity}%`)
            .fontSize(18)
            .margin({ bottom: 10 })
          
          Text(`天气: ${this.weather.current.condition.description}`)
            .fontSize(18)
            .margin({ bottom: 10 })
          
          Text(`风速: ${this.weather.current.wind.speed} km/h`)
            .fontSize(18)
            .margin({ bottom: 10 })
        }
        .alignItems(HorizontalAlign.Start)
        .padding(20)
        .backgroundColor('#F0F0F0')
        .borderRadius(10)

        if (this.weather.alerts && this.weather.alerts.length > 0) {
          Column() {
            Text('天气预警')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 20, bottom: 10 })
            
            ForEach(this.weather.alerts, (alert: weatherService.WeatherAlert) => {
              Column() {
                Text(`${alert.title}`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .margin({ bottom: 5 })
                
                Text(`${alert.levelDescription} - ${alert.typeDescription}`)
                  .fontSize(14)
                  .margin({ bottom: 5 })
                
                Text(alert.content)
                  .fontSize(14)
              }
              .padding(10)
              .backgroundColor('#FFE0E0')
              .borderRadius(5)
              .margin({ bottom: 10 })
            })
          }
          .alignItems(HorizontalAlign.Start)
          .padding(20)
        }
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}