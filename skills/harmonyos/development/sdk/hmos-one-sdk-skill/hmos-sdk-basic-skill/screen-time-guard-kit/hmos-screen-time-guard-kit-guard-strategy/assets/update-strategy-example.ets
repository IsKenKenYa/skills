// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService } from '@kit.ScreenTimeGuardKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

const TAG = 'UpdateStrategyExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct UpdateStrategyExample {
  private context: common.UIAbilityContext = 
    this.getUIContext().getHostContext() as common.UIAbilityContext;

  async checkUserAuthorization(): Promise<boolean> {
    try {
      const status = await guardService.getUserAuthStatus();
      
      if (status === guardService.AuthStatus.AUTH_GRANTED) {
        hilog.info(DOMAIN, TAG, 'User is authorized');
        return true;
      } else if (status === guardService.AuthStatus.AUTH_DENIED) {
        hilog.error(DOMAIN, TAG, 'User has denied authorization');
        return false;
      } else {
        hilog.info(DOMAIN, TAG, 'User authorization status is initial, need to request');
        return false;
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG,
        `getUserAuthStatus failed, errCode: ${err.code}, errMessage: ${err.message}`);
      return false;
    }
  }

  async requestUserAuthorization(): Promise<boolean> {
    try {
      await guardService.requestUserAuth(this.context);
      hilog.info(DOMAIN, TAG, 'User authorization request succeeded');
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG,
        `requestUserAuth failed, errCode: ${err.code}, errMessage: ${err.message}`);
      
      if (err.code === 1019000003) {
        hilog.error(DOMAIN, TAG, 'User canceled authorization');
      }
      return false;
    }
  }

  async checkAndRequestAuth(): Promise<boolean> {
    const isAuthorized = await this.checkUserAuthorization();
    if (isAuthorized) {
      return true;
    }

    return await this.requestUserAuthorization();
  }

  async queryExistingStrategies(): Promise<guardService.GuardStrategy[]> {
    try {
      const strategies = await guardService.queryGuardStrategies();
      hilog.info(DOMAIN, TAG, `Found ${strategies.length} existing strategies`);
      return strategies;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG,
        `queryGuardStrategies failed, errCode: ${err.code}, errMessage: ${err.message}`);
      return [];
    }
  }

  validateStrategyName(name: string): boolean {
    const nameRegex = /^[a-zA-Z0-9_]{1,64}$/;
    return nameRegex.test(name);
  }

  // startTime/endTime使用HH:mm格式，范围00:00-23:59，startTime与endTime不能相同
  validateTimeFormat(time: string): boolean {
    const timeRegex = /^([01]?[0-9]|2[0-3]):[0-5][0-9]$/;
    return timeRegex.test(time);
  }

  // totalDuration为0-1440分钟
  validateTotalDuration(duration: number): boolean {
    return duration >= 0 && duration <= 1440;
  }

  validateRepeatDays(repeat: number[]): boolean {
    return repeat.every(day => day >= 1 && day <= 7);
  }

  async updateGuardStrategy(
    oldStrategyName: string,
    newStrategy: guardService.GuardStrategy
  ): Promise<boolean> {
    if (!this.validateStrategyName(oldStrategyName)) {
      hilog.error(DOMAIN, TAG, 
        'Invalid old strategy name: must be 1-64 characters, only letters, numbers and underscores');
      return false;
    }

    if (!this.validateStrategyName(newStrategy.name)) {
      hilog.error(DOMAIN, TAG, 
        'Invalid new strategy name: must be 1-64 characters, only letters, numbers and underscores');
      return false;
    }

    if (newStrategy.timeStrategy.type === guardService.TimeStrategyType.START_END_TIME_TYPE) {
      if (!this.validateTimeFormat(newStrategy.timeStrategy.startTime) ||
          !this.validateTimeFormat(newStrategy.timeStrategy.endTime)) {
        hilog.error(DOMAIN, TAG, 'Invalid time format: must be HH:mm format (00:00-23:59)');
        return false;
      }

      if (newStrategy.timeStrategy.startTime === newStrategy.timeStrategy.endTime) {
        hilog.error(DOMAIN, TAG, 'startTime and endTime cannot be the same');
        return false;
      }

      if (newStrategy.timeStrategy.repeat && !this.validateRepeatDays(newStrategy.timeStrategy.repeat)) {
        hilog.error(DOMAIN, TAG, 'Invalid repeat days: must be 1-7');
        return false;
      }
    } else if (newStrategy.timeStrategy.type === guardService.TimeStrategyType.TOTAL_DURATION_TYPE) {
      if (!this.validateTotalDuration(newStrategy.timeStrategy.totalDuration)) {
        hilog.error(DOMAIN, TAG, 'Invalid totalDuration: must be 0-1440 minutes');
        return false;
      }
    }

    try {
      // 调用updateGuardStrategy更新已存在策略的时间规则、应用限制或名称
      await guardService.updateGuardStrategy(oldStrategyName, newStrategy);
      hilog.info(DOMAIN, TAG, 
        `Strategy '${oldStrategyName}' updated to '${newStrategy.name}' successfully`);
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleUpdateError(err);
      return false;
    }
  }

  handleUpdateError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        hilog.error(DOMAIN, TAG, 
          'Permission denied. Please declare ohos.permission.MANAGE_SCREEN_TIME_GUARD permission');
        break;
      case 401:
        hilog.error(DOMAIN, TAG, 
          'Invalid parameters. Please check strategy name format and strategy object');
        break;
      case 801:
        hilog.error(DOMAIN, TAG, 
          'Device not supported. This feature only works on Phone and Tablet');
        break;
      case 1019000001:
        hilog.error(DOMAIN, TAG, 'Internal error occurred. Please try again');
        break;
      case 1019000002:
        hilog.error(DOMAIN, TAG, 
          'User not authorized. Please call requestUserAuth first');
        break;
      case 1019000006:
        hilog.error(DOMAIN, TAG, 
          'Strategy does not exist. Please create it first using addGuardStrategy');
        break;
      default:
        hilog.error(DOMAIN, TAG, 
          `Unknown error: ${error.code} - ${error.message}`);
    }
  }

  async updateExample1(): Promise<void> {
    const isAuthorized = await this.checkAndRequestAuth();
    if (!isAuthorized) {
      hilog.error(DOMAIN, TAG, 'Failed to get user authorization');
      return;
    }

    const existingStrategies = await this.queryExistingStrategies();
    if (existingStrategies.length === 0) {
      hilog.error(DOMAIN, TAG, 'No existing strategies found. Please create one first');
      return;
    }

    const oldStrategyName = existingStrategies[0].name;

    const newStrategy: guardService.GuardStrategy = {
      name: "UpdatedStrategy1",
      timeStrategy: {
        type: guardService.TimeStrategyType.START_END_TIME_TYPE,
        startTime: "09:00",
        endTime: "18:00",
        repeat: [1, 2, 3, 4, 5]
      },
      appInfo: {
        appTokens: []
      },
      appRestrictionType: guardService.RestrictionType.BLOCKLIST_TYPE
    };

    const success = await this.updateGuardStrategy(oldStrategyName, newStrategy);
    if (success) {
      hilog.info(DOMAIN, TAG, 'Example 1: Strategy updated successfully');
    } else {
      hilog.error(DOMAIN, TAG, 'Example 1: Strategy update failed');
    }
  }

  async updateExample2(): Promise<void> {
    const isAuthorized = await this.checkAndRequestAuth();
    if (!isAuthorized) {
      hilog.error(DOMAIN, TAG, 'Failed to get user authorization');
      return;
    }

    const newStrategy: guardService.GuardStrategy = {
      name: "TotalDurationStrategy",
      timeStrategy: {
        type: guardService.TimeStrategyType.TOTAL_DURATION_TYPE,
        totalDuration: 120
      },
      appInfo: {
        appTokens: []
      },
      appRestrictionType: guardService.RestrictionType.TRUSTLIST_TYPE
    };

    const success = await this.updateGuardStrategy("OldDurationStrategy", newStrategy);
    if (success) {
      hilog.info(DOMAIN, TAG, 'Example 2: Duration strategy updated successfully');
    } else {
      hilog.error(DOMAIN, TAG, 'Example 2: Duration strategy update failed');
    }
  }

  build() {
    Column() {
      Button("Update Strategy Example 1")
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.updateExample1();
        });

      Button("Update Strategy Example 2")
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.updateExample2();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
}