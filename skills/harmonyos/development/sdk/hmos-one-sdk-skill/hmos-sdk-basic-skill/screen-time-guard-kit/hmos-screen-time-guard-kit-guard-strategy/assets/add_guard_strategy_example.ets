// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'GuardService';
const DOMAIN = 0x0000;

@Entry
@Component
struct AddGuardStrategyPage {
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;

  build() {
    Column({ space: 20 }) {
      Text('添加屏幕时间守护策略示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 });

      Button('添加起止时间策略')
        .width('80%')
        .onClick(() => {
          this.addStartEndTimeStrategy();
        });

      Button('添加总时长策略')
        .width('80%')
        .onClick(() => {
          this.addTotalDurationStrategy();
        });

      Button('添加共享时长策略')
        .width('80%')
        .onClick(() => {
          this.addInclusiveDurationStrategy();
        });

      Button('查询所有策略')
        .width('80%')
        .onClick(() => {
          this.queryAllStrategies();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  async addStartEndTimeStrategy(): Promise<void> {
    try {
      // START_END_TIME_TYPE（起止时间）：必填startTime和endTime，可选repeat
      const timeStrategy: guardService.TimeStrategy = {
        type: guardService.TimeStrategyType.START_END_TIME_TYPE,
        startTime: '19:00',
        endTime: '21:00',
        repeat: [1, 2, 3, 4, 5] // 周一到周五
      };

      const appInfo: guardService.AppInfo = {
        appTokens: [] // 实际使用时通过startAppPicker获取
      };

      const guardStrategy: guardService.GuardStrategy = {
        name: 'StartEndTimeStrategy',
        timeStrategy: timeStrategy,
        appInfo: appInfo,
        appRestrictionType: guardService.RestrictionType.BLOCKLIST_TYPE
      };

      // 调用addGuardStrategy创建管控策略
      await guardService.addGuardStrategy(guardStrategy);
      hilog.info(DOMAIN, TAG, '起止时间策略添加成功');
      await this.verifyStrategyAdded('StartEndTimeStrategy');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleAddStrategyError(err);
    }
  }

  async addTotalDurationStrategy(): Promise<void> {
    try {
      // TOTAL_DURATION_TYPE（总时长）：必填totalDuration，startTime/endTime非必填
      const timeStrategy: guardService.TimeStrategy = {
        type: guardService.TimeStrategyType.TOTAL_DURATION_TYPE,
        totalDuration: 120 // 120分钟
      };

      const appInfo: guardService.AppInfo = {
        appTokens: []
      };

      const guardStrategy: guardService.GuardStrategy = {
        name: 'TotalDurationStrategy',
        timeStrategy: timeStrategy,
        appInfo: appInfo,
        appRestrictionType: guardService.RestrictionType.TRUSTLIST_TYPE
      };

      // 调用addGuardStrategy创建管控策略
      await guardService.addGuardStrategy(guardStrategy);
      hilog.info(DOMAIN, TAG, '总时长策略添加成功');
      await this.verifyStrategyAdded('TotalDurationStrategy');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleAddStrategyError(err);
    }
  }

  async addInclusiveDurationStrategy(): Promise<void> {
    try {
      // INCLUSIVE_DURATION_TYPE（共享时长）：必填totalDuration，RestrictionType仅支持TRUSTLIST_TYPE
      const timeStrategy: guardService.TimeStrategy = {
        type: guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE,
        totalDuration: 180 // 180分钟
      };

      const appInfo: guardService.AppInfo = {
        appTokens: []
      };

      const guardStrategy: guardService.GuardStrategy = {
        name: 'InclusiveDurationStrategy',
        timeStrategy: timeStrategy,
        appInfo: appInfo,
        appRestrictionType: guardService.RestrictionType.TRUSTLIST_TYPE
      };

      // 调用addGuardStrategy创建管控策略
      await guardService.addGuardStrategy(guardStrategy);
      hilog.info(DOMAIN, TAG, '共享时长策略添加成功');
      await this.verifyStrategyAdded('InclusiveDurationStrategy');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleAddStrategyError(err);
    }
  }

  async queryAllStrategies(): Promise<void> {
    try {
      const strategies = await guardService.queryGuardStrategies();
      hilog.info(DOMAIN, TAG, `查询到${strategies.length}条策略`);
      strategies.forEach((strategy, index) => {
        hilog.info(DOMAIN, TAG, 
          `策略${index + 1}: ${strategy.name}, 类型: ${strategy.timeStrategy.type}`);
      });
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `查询策略失败, code: ${err.code}, message: ${err.message}`);
    }
  }

  async verifyStrategyAdded(strategyName: string): Promise<boolean> {
    try {
      const strategies = await guardService.queryGuardStrategies();
      const found = strategies.some(s => s.name === strategyName);
      if (found) {
        hilog.info(DOMAIN, TAG, `验证成功：策略${strategyName}已添加`);
      } else {
        hilog.warn(DOMAIN, TAG, `验证失败：策略${strategyName}未找到`);
      }
      return found;
    } catch (error) {
      hilog.error(DOMAIN, TAG, '验证策略时查询失败');
      return false;
    }
  }

  handleAddStrategyError(err: BusinessError): void {
    switch (err.code) {
      case 201:
        hilog.error(DOMAIN, TAG, '权限验证失败，请检查权限配置');
        break;
      case 401:
        hilog.error(DOMAIN, TAG, '参数错误，请检查参数格式和范围');
        break;
      case 801:
        hilog.error(DOMAIN, TAG, '设备不支持此功能，仅支持Phone和Tablet');
        break;
      case 1019000001:
        hilog.error(DOMAIN, TAG, '内部错误，请稍后重试');
        break;
      case 1019000002:
        hilog.error(DOMAIN, TAG, '用户未授权，请先调用requestUserAuth');
        break;
      case 1019000004:
        hilog.error(DOMAIN, TAG, '策略数量超过50条上限');
        break;
      case 1019000005:
        hilog.error(DOMAIN, TAG, '策略名称已存在，请使用不同的名称');
        break;
      default:
        hilog.error(DOMAIN, TAG, 
          `添加策略失败, code: ${err.code}, message: ${err.message}`);
    }
  }
}