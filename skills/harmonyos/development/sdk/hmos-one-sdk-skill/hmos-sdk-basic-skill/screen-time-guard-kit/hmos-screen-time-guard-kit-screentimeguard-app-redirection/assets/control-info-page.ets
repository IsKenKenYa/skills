/**
 * 管控规则信息展示页面
 * 
 * 本页面展示从拦截页跳转传递的管控规则信息
 * 包括被管控应用Token、策略名称、应用访问限制标识
 */

import Utils from '../utils/Utils';

@Entry
@Component
struct ControlInfoPage {
  
  build() {
    Column() {
      // 页面标题
      Text('管控规则信息')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      // 判断是否从拦截页跳转
      if (Utils.isFromInterceptionPage()) {
        this.ControlDetailsCard()
      } else {
        this.NormalLaunchCard()
      }
      
      // 操作按钮区域
      this.ActionButtons()
      
      // 调试信息区域（可选）
      if (this.isDebugEnabled()) {
        this.DebugInfoCard()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
    .padding(20)
  }

  /**
   * 管控规则详情卡片
   */
  @Builder
  ControlDetailsCard() {
    Column() {
      // 卡片标题
      Text('拦截页跳转信息')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 15 })
      
      // 被管控应用Token
      Row() {
        Text('被管控应用Token:')
          .fontSize(16)
          .width(140)
        Text(Utils.getToken() || '无')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 10 })
      
      // 调用方Bundle名称（如果有）
      if (Utils.getCallerBundleName()) {
        Row() {
          Text('调用方Bundle:')
            .fontSize(16)
            .width(140)
          Text(Utils.getCallerBundleName())
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .layoutWeight(1)
        }
        .width('100%')
        .margin({ bottom: 10 })
      }
      
      // 策略名称列表
      Row() {
        Text('生效策略:')
          .fontSize(16)
          .width(140)
        Column() {
          if (Utils.getStrategyNames().length > 0) {
            ForEach(Utils.getStrategyNames(), (strategyName: string) => {
              Text(strategyName)
                .fontSize(16)
                .margin({ bottom: 5 })
            })
          } else {
            Text('无生效策略')
              .fontSize(16)
              .fontColor('#999999')
          }
        }
        .layoutWeight(1)
      }
      .width('100%')
      .margin({ bottom: 10 })
      
      // 应用访问限制标识
      Row() {
        Text('包含应用访问限制:')
          .fontSize(16)
          .width(140)
        Text(Utils.isSetAppsRestriction() ? '是' : '否')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Utils.isSetAppsRestriction() ? '#E64340' : '#07C160')
      }
      .width('100%')
      .margin({ bottom: 10 })
      
      // 特殊提示
      if (Utils.isSetAppsRestriction()) {
        Row() {
          Text('提示:')
            .fontSize(14)
            .fontColor('#FF9800')
            .width(80)
          Text('当前规则包含应用访问限制，应用访问限制规则名称不显示在策略列表中')
            .fontSize(14)
            .fontColor('#FF9800')
            .layoutWeight(1)
        }
        .width('100%')
        .margin({ top: 10 })
        .padding(10)
        .backgroundColor('#FFF8E1')
        .borderRadius(8)
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .shadow({ radius: 4, color: '#00000020', offsetX: 0, offsetY: 2 })
  }

  /**
   * 普通启动卡片
   */
  @Builder
  NormalLaunchCard() {
    Column() {
      Text('普通启动')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 15 })
      
      Text('当前应用未从拦截页跳转启动，无管控规则信息')
        .fontSize(16)
        .fontColor('#999999')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding(20)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .shadow({ radius: 4, color: '#00000020', offsetX: 0, offsetY: 2 })
  }

  /**
   * 操作按钮区域
   */
  @Builder
  ActionButtons() {
    Column() {
      // 查看详情按钮
      Button('查看管控详情')
        .width('100%')
        .height(50)
        .fontSize(16)
        .backgroundColor('#007DFF')
        .margin({ bottom: 10 })
        .onClick(() => {
          this.viewControlDetails();
        })
      
      // 修改策略按钮（仅在有管控规则时显示）
      if (Utils.hasControlDetails()) {
        Button('修改管控策略')
          .width('100%')
          .height(50)
          .fontSize(16)
          .backgroundColor('#10AEFF')
          .margin({ bottom: 10 })
          .onClick(() => {
            this.modifyControlStrategy();
          })
      }
      
      // 清除信息按钮（用于调试）
      if (this.isDebugEnabled()) {
        Button('清除管控信息')
          .width('100%')
          .height(50)
          .fontSize(16)
          .backgroundColor('#FF6B6B')
          .onClick(() => {
            Utils.clearControlDetails();
            console.info('Control details cleared');
          })
      }
    }
    .width('100%')
    .margin({ top: 20 })
  }

  /**
   * 调试信息卡片
   */
  @Builder
  DebugInfoCard() {
    Column() {
      Text('调试信息')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .margin({ bottom: 10 })
      
      Text(Utils.getControlSummary())
        .fontSize(14)
        .fontColor('#666666')
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#E8E8E8')
    .borderRadius(8)
    .margin({ top: 20 })
  }

  /**
   * 查看管控详情
   */
  private viewControlDetails(): void {
    console.info('View control details clicked');
    Utils.logControlDetails();
    // 可以跳转到详情页面或显示弹窗
  }

  /**
   * 修改管控策略
   */
  private modifyControlStrategy(): void {
    console.info('Modify control strategy clicked');
    // 可以跳转到策略修改页面或打开设置界面
  }

  /**
   * 判断是否启用调试模式
   */
  private isDebugEnabled(): boolean {
    // 可以根据环境变量或配置判断
    // 这里默认返回false，实际使用时可根据需要调整
    return false;
  }
}