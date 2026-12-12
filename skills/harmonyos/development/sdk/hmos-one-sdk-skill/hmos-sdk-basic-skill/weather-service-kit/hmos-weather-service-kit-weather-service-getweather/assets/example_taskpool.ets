import { weatherService } from '@kit.WeatherServiceKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { taskpool } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { UIAbility } from '@kit.AbilityKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherTaskpoolExample';

// 子线程（worker/taskpool）场景需使用getWeatherWithContext并提供Context
@Concurrent
async function getWeatherDataInTaskPool(context: common.Context, latitude: number, longitude: number): Promise<weatherService.Weather> {
  let request: weatherService.WeatherRequest = {
    location: {
      latitude: latitude,
      longitude: longitude
    },
    limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]
  };

  try {
    // 使用getWeatherWithContext接口，通过参数将Context传递到子线程
    let weather = await weatherService.getWeatherWithContext(context, request);
    
    if (weather.current) {
      hilog.info(DOMAIN, TAG, `getWeatherWithContext current temperature: ${weather.current.temperature}`);
    }

    if (weather.alerts && weather.alerts.length > 0) {
      hilog.info(DOMAIN, TAG, `getWeatherWithContext alert: ${weather.alerts[0].title}`);
    }

    return weather;
  } catch (err) {
    const error = err as BusinessError;
    hilog.error(DOMAIN, TAG, `getWeatherWithContext failed. Code: ${error.code}, message: ${error.message}`);
    throw error;
  }
}

function executeGetWeather(context: common.Context, latitude: number, longitude: number): Promise<weatherService.Weather> {
  return taskpool.execute(getWeatherDataInTaskPool, context, latitude, longitude);
}

export default class WeatherTaskpoolAbility extends UIAbility {
  onCreate(): void {
    hilog.info(DOMAIN, TAG, 'WeatherTaskpoolAbility onCreate');
    this.getWeatherInBackground();
  }

  async getWeatherInBackground() {
    try {
      let weather = await executeGetWeather(this.context, 22.62, 114.07);
      hilog.info(DOMAIN, TAG, `Background weather retrieval successful: temperature ${weather.current?.temperature}`);
    } catch (err) {
      const error = err as BusinessError;
      hilog.error(DOMAIN, TAG, `Background weather retrieval failed: ${error.message}`);
    }
  }
}

@Entry
@Component
struct WeatherTaskpoolExample {
  @State weather: weatherService.Weather | null = null;
  @State errorMessage: string = '';
  private context: common.Context = getContext(this) as common.Context;

  async getWeatherInBackground() {
    try {
      let weather = await executeGetWeather(this.context, 22.62, 114.07);
      this.weather = weather;
      this.errorMessage = '';
    } catch (err) {
      const error = err as BusinessError;
      this.errorMessage = `后台获取天气失败: ${error.message}`;
    }
  }

  build() {
    Column() {
      Text('Taskpool天气服务示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Button('后台获取天气')
        .fontSize(18)
        .onClick(() => {
          this.getWeatherInBackground();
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
        }
        .alignItems(HorizontalAlign.Start)
        .padding(20)
        .backgroundColor('#F0F0F0')
        .borderRadius(10)
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}