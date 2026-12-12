/**
 * DisplaySync UI帧率控制完整示例
 * 功能: 使用两个DisplaySync实例分别以30帧和60帧的帧率控制文本组件字体大小变化
 * API版本: API version 11+
 */

import { displaySync } from '@kit.ArkGraphics2D';

@Entry
@Component
struct Index {
  // DisplaySync实例定义
  private backDisplaySyncSlow: displaySync.DisplaySync | undefined = undefined;
  private backDisplaySyncFast: displaySync.DisplaySync | undefined = undefined;
  
  // UI状态变量 - 慢速帧率(30帧)文本大小
  @State drawFirstSize: number = 25;
  @State isBigger_30: boolean = true;
  
  // UI状态变量 - 快速帧率(60帧)文本大小
  @State drawSecondSize: number = 25;
  @State isBigger_60: boolean = true;
  
  // 文本组件 - 慢速帧率(30帧)
  @Builder
  doSomeRenderFirst() {
    Text('30')
      .fontSize(this.drawFirstSize)
      .fontColor(Color.Blue)
  }
  
  // 文本组件 - 快速帧率(60帧)
  @Builder
  doSomeRenderSecond() {
    Text('60')
      .fontSize(this.drawSecondSize)
      .fontColor(Color.Green)
  }
  
  // 创建慢速帧率(30帧)的DisplaySync实例
  CreateDisplaySyncSlow() {
    // 设置期望帧率范围: 期望30帧, 最小0帧, 最大120帧
    let range: ExpectedFrameRateRange = {
      expected: 30,
      min: 0,
      max: 120
    };
    
    // 定义帧回调函数 - 改变文本大小
    let draw30 = (intervalInfo: displaySync.IntervalInfo) => {
      // 获取帧时间戳信息
      let currentTimestamp = intervalInfo.timestamp;
      let nextTimestamp = intervalInfo.targetTimestamp;
      
      // 执行UI内容更新逻辑
      if (this.isBigger_30) {
        this.drawFirstSize += 1;
        if (this.drawFirstSize > 150) {
          this.isBigger_30 = false;
        }
      } else {
        this.drawFirstSize -= 1;
        if (this.drawFirstSize < 25) {
          this.isBigger_30 = true;
        }
      }
      
      // 日志输出(可选)
      console.info('DisplaySyncSlow', `TimeStamp: ${currentTimestamp}, TargetTimeStamp: ${nextTimestamp}, Size: ${this.drawFirstSize}`);
    };
    
    // 创建DisplaySync实例
    this.backDisplaySyncSlow = displaySync.create();
    
    // 设置期望帧率范围
    this.backDisplaySyncSlow.setExpectedFrameRateRange(range);
    
    // 注册帧回调函数
    this.backDisplaySyncSlow.on("frame", draw30);
  }
  
  // 创建快速帧率(60帧)的DisplaySync实例
  CreateDisplaySyncFast() {
    // 设置期望帧率范围: 期望60帧, 最小0帧, 最大120帧
    let range: ExpectedFrameRateRange = {
      expected: 60,
      min: 0,
      max: 120
    };
    
    // 定义帧回调函数 - 改变文本大小
    let draw60 = (intervalInfo: displaySync.IntervalInfo) => {
      // 获取帧时间戳信息
      let currentTimestamp = intervalInfo.timestamp;
      let nextTimestamp = intervalInfo.targetTimestamp;
      
      // 执行UI内容更新逻辑
      if (this.isBigger_60) {
        this.drawSecondSize += 1;
        if (this.drawSecondSize > 150) {
          this.isBigger_60 = false;
        }
      } else {
        this.drawSecondSize -= 1;
        if (this.drawSecondSize < 25) {
          this.isBigger_60 = true;
        }
      }
      
      // 日志输出(可选)
      console.info('DisplaySyncFast', `TimeStamp: ${currentTimestamp}, TargetTimeStamp: ${nextTimestamp}, Size: ${this.drawSecondSize}`);
    };
    
    // 创建DisplaySync实例
    this.backDisplaySyncFast = displaySync.create();
    
    // 设置期望帧率范围
    this.backDisplaySyncFast.setExpectedFrameRateRange(range);
    
    // 注册帧回调函数
    this.backDisplaySyncFast.on("frame", draw60);
  }
  
  // 页面构建
  build() {
    Column({ space: 20 }) {
      // 标题文本
      Text('DisplaySync UI帧率控制示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })
      
      // 文本组件展示区域
      Column({ space: 30 }) {
        // 慢速帧率(30帧)文本
        this.doSomeRenderFirst()
        
        // 快速帧率(60帧)文本
        this.doSomeRenderSecond()
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      
      // 控制按钮区域
      Row({ space: 10 }) {
        // 开始按钮
        Button('Start')
          .id('CustomDrawStart')
          .fontSize(14)
          .fontWeight(500)
          .margin({ bottom: 10, left: 5 })
          .fontColor(Color.White)
          .onClick((): void => {
            // 创建DisplaySync实例
            if (this.backDisplaySyncSlow == undefined) {
              this.CreateDisplaySyncSlow();
            }
            if (this.backDisplaySyncFast == undefined) {
              this.CreateDisplaySyncFast();
            }
            
            // 启动帧回调
            if (this.backDisplaySyncSlow) {
              this.backDisplaySyncSlow.start();
            }
            if (this.backDisplaySyncFast) {
              this.backDisplaySyncFast.start();
            }
            
            console.info('DisplaySync', 'Frame callbacks started');
          })
          .width('30%')
          .height(40)
          .shadow(ShadowStyle.OUTER_DEFAULT_LG)
        
        // 停止按钮
        Button('Stop')
          .id('CustomDrawStop')
          .fontSize(14)
          .fontWeight(500)
          .margin({ bottom: 10, left: 5 })
          .fontColor(Color.White)
          .onClick((): void => {
            // 停止帧回调
            if (this.backDisplaySyncSlow) {
              this.backDisplaySyncSlow.stop();
            }
            if (this.backDisplaySyncFast) {
              this.backDisplaySyncFast.stop();
            }
            
            console.info('DisplaySync', 'Frame callbacks stopped');
          })
          .width('30%')
          .height(40)
          .shadow(ShadowStyle.OUTER_DEFAULT_LG)
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      
      // 说明文本
      Column({ space: 10 }) {
        Text('说明:')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
        
        Text('蓝色数字"30": 以30帧/秒的速度改变字体大小')
          .fontSize(14)
          .fontColor(Color.Blue)
        
        Text('绿色数字"60": 以60帧/秒的速度改变字体大小')
          .fontSize(14)
          .fontColor(Color.Green)
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.White)
  }
  
  // 页面销毁时清理资源,避免内存泄漏
  aboutToDisappear() {
    // 停止帧回调并置空实例
    if (this.backDisplaySyncSlow) {
      this.backDisplaySyncSlow.stop();
      this.backDisplaySyncSlow = undefined;
    }
    if (this.backDisplaySyncFast) {
      this.backDisplaySyncFast.stop();
      this.backDisplaySyncFast = undefined;
    }
    
    console.info('DisplaySync', 'Resources cleaned up');
  }
}

/**
 * 使用说明:
 * 
 * 1. 运行示例:
 *    - 点击"Start"按钮启动两个DisplaySync实例
 *    - 观察两个文本组件的字体大小变化速度差异
 *    - 点击"Stop"按钮停止帧回调
 * 
 * 2. 自定义修改:
 *    - 调整ExpectedFrameRateRange中的expected、min、max值来改变帧率
 *    - 修改帧回调函数中的逻辑来实现不同的UI更新效果
 *    - 增加更多DisplaySync实例来实现多层帧率控制
 * 
 * 3. 性能优化建议:
 *    - 避免在帧回调函数中执行耗时操作(网络请求、文件IO等)
 *    - 减少DisplaySync实例数量,建议不超过5个
 *    - 简化UI绘制逻辑,降低单帧处理时间
 * 
 * 4. 内存管理:
 *    - 在aboutToDisappear中调用stop并置空实例
 *    - 使用off取消订阅函数(可选)
 *    - 避免在全局变量中保存实例引用
 * 
 * 5. API版本要求:
 *    - HarmonyOS API version >= 11
 *    - 系统能力: SystemCapability.ArkUI.ArkUI.Full
 */