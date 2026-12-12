/**
 * 固定时长振动示例
 * 功能：演示如何使用固定时长触发马达振动
 * 适用场景：按键反馈、简单提醒
 */

import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct VibratorTimeExample {
  build() {
    Column({ space: 20 }) {
      Text('固定时长振动示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Button('启动1秒振动')
        .width('80%')
        .onClick(() => {
          this.startTimeVibration(1000);
        })
      
      Button('启动3秒振动')
        .width('80%')
        .onClick(() => {
          this.startTimeVibration(3000);
        })
      
      Button('停止振动')
        .width('80%')
        .onClick(() => {
          this.stopTimeVibration();
        })
    }
    .width('100%')
    .padding(20)
  }
  
  /**
   * 启动固定时长振动
   * @param duration 振动时长（毫秒）
   */
  startTimeVibration(duration: number): void {
    try {
      vibrator.startVibration({
        type: 'time',
        duration: duration,
      }, {
        id: 0,
        usage: 'alarm'
      }, (error: BusinessError) => {
        if (error) {
          console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          return;
        }
        console.info(`${duration}毫秒振动启动成功`);
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 停止固定时长振动
   */
  stopTimeVibration(): void {
    try {
      vibrator.stopVibration(vibrator.VibratorStopMode.VIBRATOR_STOP_MODE_TIME, (error: BusinessError) => {
        if (error) {
          console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          return;
        }
        console.info('固定时长振动已停止');
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
}