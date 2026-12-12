import { DocDemoPage } from './DocDemoPage';

// 文档扫描示例入口页面：通过Navigation路由到DocDemoPage扫描页面
@Entry
@Component
struct MainPage {
  @Provide('pathStack') pathStack: NavPathStack = new NavPathStack();
  @State scanCount: number = 0;

  // NavDestination页面映射：documentScanner路由对应DocDemoPage
  @Builder
  PageMap(name: string) {
    if (name === 'documentScanner') {
      DocDemoPage()
    }
  }

  build() {
    Navigation(this.pathStack) {
      Column() {
        Text('文档扫描示例')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 40, bottom: 16 })

        Text('拍摄文档自动裁剪优化，支持JPEG/PDF保存')
          .fontSize(14)
          .fontColor(Color.Gray)
          .margin({ bottom: 8 })
          .textAlign(TextAlign.Center)
          .width('90%')

        Text(`已完成扫描次数: ${this.scanCount}`)
          .fontSize(14)
          .fontColor(Color.Blue)
          .margin({ bottom: 32 })

        Button('开始文档扫描', { stateEffect: true, type: ButtonType.Capsule })
          .width('60%')
          .height(48)
          .onClick(() => {
            // 跳转到文档扫描页面
            this.pathStack.pushPath({ name: 'documentScanner' });
          })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)
    }
    .title('文档扫描控件demo')
    .navDestination(this.PageMap)
    .mode(NavigationMode.Stack)
  }
}
