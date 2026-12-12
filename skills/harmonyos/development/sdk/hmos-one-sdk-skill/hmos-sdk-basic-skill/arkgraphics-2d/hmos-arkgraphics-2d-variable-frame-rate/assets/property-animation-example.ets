/**
 * 属性动画帧率设置示例
 * 演示如何在属性动画中设置期望帧率
 */

@Entry
@Component
struct PropertyAnimationExample {
  @State widthSize: number = 250;
  @State heightSize: number = 100;
  @State rotateAngle: number = 0;
  @State opacityValue: number = 1;
  @State flag: boolean = true;

  build() {
    Column() {
      Text('属性动画帧率设置示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      // 示例1：按钮大小变化动画 - 60fps
      Button('改变大小 (60fps)')
        .onClick(() => {
          if (this.flag) {
            this.widthSize = 150;
            this.heightSize = 60;
          } else {
            this.widthSize = 250;
            this.heightSize = 100;
          }
          this.flag = !this.flag;
        })
        .width(this.widthSize)
        .height(this.heightSize)
        .margin(30)
        .animation({
          duration: 2000,
          curve: Curve.EaseOut,
          iterations: 3,
          playMode: PlayMode.Normal,
          expectedFrameRateRange: {
            expected: 60,  // 期望60fps
            min: 0,        // 最小0fps
            max: 120       // 最大120fps
          }
        })

      // 示例2：旋转动画 - 90fps
      Button('旋转动画 (90fps)')
        .onClick(() => {
          this.rotateAngle = this.rotateAngle === 0 ? 90 : 0;
        })
        .margin(20)
        .rotate({ angle: this.rotateAngle })
        .animation({
          duration: 1200,
          curve: Curve.Friction,
          delay: 500,
          iterations: -1,
          playMode: PlayMode.Alternate,
          expectedFrameRateRange: {
            min: 20,       // 最小20fps
            max: 120,      // 最大120fps
            expected: 90   // 期望90fps
          }
        })

      // 示例3：透明度动画 - 30fps (低帧率场景)
      Button('透明度动画 (30fps)')
        .onClick(() => {
          this.opacityValue = this.opacityValue === 1 ? 0.3 : 1;
        })
        .opacity(this.opacityValue)
        .margin(20)
        .animation({
          duration: 1500,
          curve: Curve.Linear,
          expectedFrameRateRange: {
            expected: 30,  // 期望30fps (低帧率，适合慢速动画)
            min: 0,
            max: 60
          }
        })

      // 示例4：跟随应用帧率
      Button('跟随应用帧率')
        .onClick(() => {
          this.rotateAngle = this.rotateAngle + 45;
        })
        .rotate({ angle: this.rotateAngle })
        .margin(20)
        .animation({
          duration: 1000,
          curve: Curve.EaseInOut,
          expectedFrameRateRange: {
            expected: 0,   // 0表示跟随应用帧率
            min: 0,
            max: 120
          }
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}