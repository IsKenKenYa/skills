/**
 * 预置振动效果示例
 * 功能：演示如何使用预置振动效果触发马达振动
 * 适用场景：按键反馈、通知提醒、时钟调整
 */

import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct VibratorPresetExample {
  build() {
    Column({ space: 20 }) {
      Text('预置振动效果示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Button('时钟调整振动')
        .width('80%')
        .onClick(() => {
          this.startPresetVibration('haptic.clock.timer', 'unknown');
        })
      
      Button('成功通知振动')
        .width('80%')
        .onClick(() => {
          this.startPresetVibration('haptic.notice.success', 'notification');
        })
      
      Button('消息提醒振动')
        .width('80%')
        .onClick(() => {
          this.startPresetVibration('haptic.message', 'notification');
        })
      
      Button('停止振动')
        .width('80%')
        .onClick(() => {
          this.stopPresetVibration();
        })
    }
    .width('100%')
    .padding(20)
  }
  
  /**
   * 启动预置振动效果
   * @param effectId 预置效果ID
   * @param usage 使用场景类型，必须为 vibrator.Usage 字面量联合类型
   */
  startPresetVibration(effectId: string, usage: vibrator.Usage): void {
    try {
      // 先查询效果是否支持
      vibrator.isSupportEffect(effectId, (err: BusinessError, state: boolean) => {
        if (err) {
          console.error(`查询效果支持失败。错误码: ${err.code}, 错误信息: ${err.message}`);
          return;
        }
        
        if (state) {
          console.info(`效果 ${effectId} 支持，启动振动`);
          try {
            vibrator.startVibration({
              type: 'preset',
              effectId: effectId,
              count: 1,
              intensity: 50,
            }, {
              usage: usage
            }, (error: BusinessError) => {
              if (error) {
                console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
              } else {
                console.info(`预置效果 ${effectId} 振动启动成功`);
              }
            });
          } catch (error) {
            let e: BusinessError = error as BusinessError;
            console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
          }
        } else {
          console.warn(`效果 ${effectId} 不支持，使用默认振动`);
          // 降级方案：使用固定时长振动
          this.startFallbackVibration();
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 降级方案：使用固定时长振动
   */
  startFallbackVibration(): void {
    try {
      vibrator.startVibration({
        type: 'time',
        duration: 500,
      }, {
        id: 0,
        usage: 'unknown'
      }, (error: BusinessError) => {
        if (error) {
          console.error(`降级振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
        } else {
          console.info('降级振动启动成功');
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 停止预置振动
   */
  stopPresetVibration(): void {
    try {
      vibrator.stopVibration(vibrator.VibratorStopMode.VIBRATOR_STOP_MODE_PRESET, (error: BusinessError) => {
        if (error) {
          console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          return;
        }
        console.info('预置振动已停止');
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
}