// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService } from '@kit.ScreenTimeGuardKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

const TAG = 'GuardService';
const DOMAIN = 0x0000;

@Entry
@Component
struct QueryStrategiesPage {
  @State strategies: guardService.GuardStrategy[] = [];
  @State message: string = '';
  @State isAuthorized: boolean = false;

  async aboutToAppear(): void {
    await this.checkAuthorizationStatus();
  }

  async checkAuthorizationStatus(): Promise<void> {
    try {
      const status = await guardService.getUserAuthStatus();
      this.isAuthorized = (status === guardService.AuthStatus.AUTH_GRANTED);
      
      const statusToMsg = ['AUTH_INIT', 'AUTH_GRANTED', 'AUTH_DENIED'];
      hilog.info(DOMAIN, TAG, `Authorization status: ${statusToMsg[status + 1]}`);
      
      if (!this.isAuthorized) {
        this.message = 'User not authorized. Please authorize first.';
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to check authorization status. Error: ${err.code}, ${err.message}`);
      this.message = 'Failed to check authorization status.';
    }
  }

  async requestAuthorization(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await guardService.requestUserAuth(context);
      hilog.info(DOMAIN, TAG, 'User authorization granted');
      this.message = 'Authorization granted successfully!';
      this.isAuthorized = true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Authorization request failed. Error: ${err.code}, ${err.message}`);
      
      switch (err.code) {
        case 201:
          this.message = 'Permission denied. Need MANAGE_SCREEN_TIME_GUARD permission.';
          break;
        case 1019000003:
          this.message = 'User canceled authorization.';
          break;
        default:
          this.message = `Authorization failed. Error: ${err.message}`;
      }
    }
  }

  async queryStrategies(): Promise<void> {
    if (!this.isAuthorized) {
      this.message = 'Please authorize first before querying strategies.';
      return;
    }

    try {
      // 调用queryGuardStrategies获取当前应用下所有已添加的策略配置
      const strategies = await guardService.queryGuardStrategies();
      this.strategies = strategies;
      
      hilog.info(DOMAIN, TAG, `Successfully queried ${strategies.length} strategies`);
      this.message = `Found ${strategies.length} strategies.`;
      
      if (strategies.length === 0) {
        this.message = 'No strategies configured yet.';
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Query failed. Error: ${err.code}, ${err.message}`);
      
      switch (err.code) {
        case 201:
          this.message = 'Permission denied. Check system permission.';
          break;
        case 801:
          this.message = 'Device not supported. Only Phone/Tablet supported.';
          break;
        case 1019000001:
          this.message = 'Internal error. Please try again later.';
          break;
        case 1019000002:
          this.message = 'User not authorized. Please authorize first.';
          this.isAuthorized = false;
          break;
        default:
          this.message = `Query failed. Error: ${err.message}`;
      }
    }
  }

  async checkStrategyExists(strategyName: string): Promise<boolean> {
    try {
      const strategies = await guardService.queryGuardStrategies();
      for (const strategy of strategies) {
        if (strategy.name === strategyName) {
          hilog.info(DOMAIN, TAG, `Strategy '${strategyName}' exists`);
          return true;
        }
      }
      hilog.info(DOMAIN, TAG, `Strategy '${strategyName}' not found`);
      return false;
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Failed to check strategy existence');
      return false;
    }
  }

  getStrategyTypeName(type: guardService.TimeStrategyType): string {
    switch (type) {
      case guardService.TimeStrategyType.START_END_TIME_TYPE:
        return 'Start-End Time';
      case guardService.TimeStrategyType.TOTAL_DURATION_TYPE:
        return 'Total Duration';
      case guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE:
        return 'Shared Duration';
      default:
        return 'Unknown';
    }
  }

  getRestrictionTypeName(type: guardService.RestrictionType): string {
    switch (type) {
      case guardService.RestrictionType.TRUSTLIST_TYPE:
        return 'Whitelist';
      case guardService.RestrictionType.BLOCKLIST_TYPE:
        return 'Blacklist';
      default:
        return 'Unknown';
    }
  }

  build() {
    Column() {
      Text('Query Guard Strategies Example')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(this.message)
        .fontSize(16)
        .margin({ bottom: 20 })
        .foregroundColor(this.isAuthorized ? Color.Green : Color.Red);

      if (!this.isAuthorized) {
        Button('Request Authorization')
          .width('80%')
          .onClick(() => this.requestAuthorization())
          .margin({ bottom: 10 });
      }

      Button('Query All Strategies')
        .width('80%')
        .enabled(this.isAuthorized)
        .onClick(() => this.queryStrategies())
        .margin({ bottom: 20 });

      if (this.strategies.length > 0) {
        Text(`Total Strategies: ${this.strategies.length}`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 });

        List() {
          ForEach(this.strategies, (strategy: guardService.GuardStrategy) => {
            ListItem() {
              Column() {
                Text(`Strategy Name: ${strategy.name}`)
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold);
                
                Text(`Time Type: ${this.getStrategyTypeName(strategy.timeStrategy.type)}`)
                  .fontSize(14)
                  .margin({ top: 5 });
                
                if (strategy.timeStrategy.startTime && strategy.timeStrategy.endTime) {
                  Text(`Time Range: ${strategy.timeStrategy.startTime} - ${strategy.timeStrategy.endTime}`)
                    .fontSize(14);
                }
                
                if (strategy.timeStrategy.totalDuration !== undefined) {
                  Text(`Total Duration: ${strategy.timeStrategy.totalDuration} minutes`)
                    .fontSize(14);
                }
                
                Text(`Restriction: ${this.getRestrictionTypeName(strategy.appRestrictionType)}`)
                  .fontSize(14)
                  .margin({ top: 5 });
                
                Text(`App Count: ${strategy.appInfo.appTokens.length}`)
                  .fontSize(14);
                
                Divider()
                  .margin({ top: 10, bottom: 10 });
              }
              .width('100%')
              .padding(10);
            }
          });
        }
        .width('90%')
        .height('50%')
      }
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}