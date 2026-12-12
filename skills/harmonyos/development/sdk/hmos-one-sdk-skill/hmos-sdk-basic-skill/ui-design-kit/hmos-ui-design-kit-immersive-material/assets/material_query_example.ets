// 材质查询示例：调用getSystemMaterialTypes()查询设备支持的材质能力，再根据查询结果选用相应的材质效果枚举
import { hdsMaterial } from '@kit.UIDesignKit';

@Entry
@Component
export struct MaterialQueryExample {
  @State supportedMaterialTypes: string[] = [];
  @State selectedLevel: string = 'ADAPTIVE';
  @State queryStatus: string = '等待查询';

  aboutToAppear(): void {
    this.queryMaterialTypes();
  }

  queryMaterialTypes(): void {
    try {
      this.queryStatus = '正在查询...';
      // 获取系统支持的材质类型，用于根据设备能力选择合适的材质等级
      let materialTypes: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
      
      if (materialTypes === undefined || materialTypes.length === 0) {
        this.queryStatus = '查询结果为空';
        console.warn('无法获取材质类型，使用默认ADAPTIVE模式');
        this.selectedLevel = 'ADAPTIVE';
        return;
      }

      this.supportedMaterialTypes = materialTypes.map(type => {
        switch (type) {
          case hdsMaterial.MaterialType.ADAPTIVE:
            return 'ADAPTIVE';
          case hdsMaterial.MaterialType.IMMERSIVE:
            return 'IMMERSIVE';
          default:
            return 'UNKNOWN';
        }
      });

      this.queryStatus = '查询成功';

      // 设备支持IMMERSIVE材质类型时，可选用EXQUISITE或GENTLE效果；否则建议使用SMOOTH效果，以降低卡顿和发热风险
      if (materialTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
        this.selectedLevel = 'EXQUISITE (支持IMMERSIVE)';
        console.info('设备支持IMMERSIVE材质，推荐使用EXQUISITE或GENTLE等级');
      } else {
        this.selectedLevel = 'SMOOTH (不支持IMMERSIVE)';
        console.warn('设备不支持IMMERSIVE材质，推荐使用SMOOTH等级');
      }
    } catch (error) {
      this.queryStatus = `查询失败: ${error.message}`;
      console.error('材质类型查询失败:', error);
      this.selectedLevel = 'ADAPTIVE (降级)';
    }
  }

  build() {
    Column({ space: 20 }) {
      Text('材质类型查询示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })

      Text(`查询状态: ${this.queryStatus}`)
        .fontSize(16)
        .margin({ top: 10 })

      Divider()

      Column({ space: 10 }) {
        Text('支持的材质类型:')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)

        ForEach(this.supportedMaterialTypes, (type: string) => {
          Text(type)
            .fontSize(16)
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .backgroundColor('#E0E0E0')
            .borderRadius(5)
        })
      }
      .width('90%')
      .alignItems(HorizontalAlign.Start)

      Divider()

      Text(`推荐材质等级: ${this.selectedLevel}`)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 10 })

      Button('重新查询')
        .onClick(() => {
          this.queryMaterialTypes();
        })
        .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}