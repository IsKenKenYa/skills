/**
 * Pattern振动示例
 * 功能：演示如何使用VibratorPatternBuilder构建自定义振动序列
 * 适用场景：复杂振动波形、游戏场景
 * API版本：API 18+
 */

import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct VibratorPatternExample {
  build() {
    Column({ space: 20 }) {
      Text('Pattern振动示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Button('短振Pattern')
        .width('80%')
        .onClick(() => {
          this.startTransientPattern();
        })
      
      Button('长振Pattern')
        .width('80%')
        .onClick(() => {
          this.startContinuousPattern();
        })
      
      Button('停止振动')
        .width('80%')
        .onClick(() => {
          this.stopAllVibration();
        })
    }
    .width('100%')
    .padding(20)
  }
  
  /**
   * 使用瞬态振动事件构建Pattern
   * 适用场景：按键反馈、短暂振动
   */
  startTransientPattern(): void {
    let builder: vibrator.VibratorPatternBuilder = new vibrator.VibratorPatternBuilder();
    
    try {
      // 添加瞬态振动事件
      let param: vibrator.TransientParam = {
        intensity: 80,    // 强度80%
        frequency: 70,    // 频率70
        index: 0          // 全通道
      }
      
      builder.addTransientEvent(0, param);  // 在0ms时刻添加瞬态振动
      console.info('瞬态Pattern已构建');
      
      // 启动Pattern振动
      this.executePattern(builder, 1, -1, 'alarm');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`构建瞬态Pattern失败。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 使用稳态振动事件构建Pattern
   * 适用场景：长时间振动、渐变效果
   */
  startContinuousPattern(): void {
    let builder: vibrator.VibratorPatternBuilder = new vibrator.VibratorPatternBuilder();
    
    try {
      // 定义振动曲线调节点（最少4个，最多16个）
      let points: vibrator.VibratorCurvePoint[] = [
        { time: 0, intensity: 0, frequency: -7 },          // 起点
        { time: 42, intensity: 1, frequency: -6 },         // 快速增强
        { time: 128, intensity: 0.94, frequency: -4 },     // 高峰
        { time: 217, intensity: 0.63, frequency: -14 },    // 开始衰减
        { time: 763, intensity: 0.48, frequency: -14 },    // 中段
        { time: 1125, intensity: 0.53, frequency: -10 },   // 小幅回升
        { time: 1503, intensity: 0.42, frequency: -14 },   // 继续衰减
        { time: 1858, intensity: 0.39, frequency: -14 },   // 低段
        { time: 2295, intensity: 0.34, frequency: -17 },   // 接近结束
        { time: 2448, intensity: 0.21, frequency: -14 },   // 快速结束
        { time: 2468, intensity: 0, frequency: -21 }       // 结束点
      ];
      
      let param: vibrator.ContinuousParam = {
        intensity: 97,      // 整体强度97%
        frequency: 34,      // 整体频率34
        points: points,     // 振动曲线调节点
        index: 0            // 全通道
      };
      
      builder.addContinuousEvent(0, 2468, param);  // 0ms开始，持续2468ms
      console.info('稳态Pattern已构建');
      
      // 启动Pattern振动
      this.executePattern(builder, 1, -1, 'alarm');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`构建稳态Pattern失败。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 执行Pattern振动
   * @param builder Pattern构建器
   * @param vibratorId 马达ID
   * @param deviceId 设备ID（-1表示本地设备）
   * @param usage 使用场景类型
   */
  executePattern(
    builder: vibrator.VibratorPatternBuilder,
    vibratorId: number,
    deviceId: number,
    usage: string
  ): void {
    try {
      vibrator.startVibration({
        type: 'pattern',
        pattern: builder.build()
      }, {
        id: vibratorId,
        deviceId: deviceId,
        usage: usage
      }, (error: BusinessError) => {
        if (error) {
          console.error(`启动Pattern振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
        } else {
          console.info('Pattern振动启动成功');
        }
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
  
  /**
   * 停止所有振动
   */
  stopAllVibration(): void {
    try {
      vibrator.stopVibration((error: BusinessError) => {
        if (error) {
          console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          return;
        }
        console.info('所有振动已停止');
      });
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
    }
  }
}