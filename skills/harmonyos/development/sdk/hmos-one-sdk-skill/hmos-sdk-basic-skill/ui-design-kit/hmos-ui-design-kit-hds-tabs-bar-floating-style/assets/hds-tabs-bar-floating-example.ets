import { HdsTabs, HdsTabsController, hdsMaterial } from '@kit.UIDesignKit';

@Entry
@Component
struct HdsTabsFloatingExample {
  // 初始化HdsTabs控制器。
  private controller: HdsTabsController = new HdsTabsController();

  @Builder
  miniBarBuilder() {
    Row() {
      Column() {
        Image($r('sys.media.ohos_ic_public_pause'))
          .width(40)
          .height(40)
          .borderRadius(40)
      }
      .width(48)
      .height(48)
      .justifyContent(FlexAlign.Center)
      .margin({ left: 4, right: 4 })

      Text('Hello')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)

      Column() {
        Image($r('sys.media.ohos_ic_public_play'))
          .width(40)
          .height(40)
          .borderRadius(40)
      }
      .width(48)
      .height(48)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height(56)
    .justifyContent(FlexAlign.Start)
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  tabBarBuilder(index: number) {
    Column() {
      Image($r('sys.media.ohos_ic_public_clock'))
        .width(24)
        .height(24)
        .margin({ bottom: 4 })
      
      Text(`Tab ${index + 1}`)
        .fontSize(10)
        .fontWeight(FontWeight.Medium)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      HdsTabs({ controller: this.controller }) {
        TabContent() {
          Scroll() {
            Column({ space: 16 }) {
              ForEach([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], (item: number) => {
                Image($r('app.media.ocean'))
                  .width('100%')
                  .height(200)
                  .objectFit(ImageFit.Cover)
                  .borderRadius(8)
              })
            }
            .width('100%')
            .padding(16)
          }
          .width('100%')
          .height('100%')
          .scrollBar(BarState.Auto)
        }
        .tabBar(new BottomTabBarStyle($r('sys.media.ohos_ic_public_clock'), 'Green'))

        TabContent() {
          Column() {
            Text('Blue Tab Content')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 20 })
            
            Image($r('app.media.desert'))
              .width('100%')
              .height(300)
              .objectFit(ImageFit.Cover)
              .margin({ top: 20 })
          }
          .width('100%')
          .height('100%')
          .padding(16)
        }
        .tabBar(new BottomTabBarStyle($r('sys.media.wifi_router_fill'), 'Blue'))

        TabContent() {
          Column() {
            Text('Yellow Tab Content')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 20 })
            
            Image($r('app.media.mountain'))
              .width('100%')
              .height(300)
              .objectFit(ImageFit.Cover)
              .margin({ top: 20 })
          }
          .width('100%')
          .height('100%')
          .padding(16)
        }
        .tabBar(new BottomTabBarStyle($r('sys.media.ohos_ic_public_clock'), 'Yellow'))
      }
      // 设置barOverlap为true，vertical为false，barPosition为BarPosition.End
      .barOverlap(true) // 设置TabBar悬浮于TabContent之上
      .barPosition(BarPosition.End) // 设置页签栏位于容器底部
      .vertical(false) // 设置为横向布局
      // 设置页签栏悬浮样式。
      .barFloatingStyle({
        barWidth: {
          smallWidth: 200, // 小尺寸宽度（单位：vp）
          mediumWidth: 300, // 中尺寸宽度（单位：vp）
          largeWidth: 400 // 大尺寸宽度（单位：vp）
        },
        barBottomMargin: 28, // 页签栏底部边距（单位：vp）
        gradientMask: {
          maskColor: '#66F1F3F5', // 渐变蒙层颜色
          maskHeight: 92 // 渐变蒙层高度（单位：vp）
        },
        systemMaterialEffect: {
          materialType: hdsMaterial.MaterialType.IMMERSIVE, // 材质类型：沉浸式
          materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE // 材质级别：自适应
        },
        // 设置迷你栏，若不设置，则仅有页签栏。
        miniBar: {
          miniBarBuilder: () => this.miniBarBuilder()
        }
      })
      .onChange((index: number) => {
        console.info(`Tab changed to index: ${index}`);
      })
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F3F5')
  }
}