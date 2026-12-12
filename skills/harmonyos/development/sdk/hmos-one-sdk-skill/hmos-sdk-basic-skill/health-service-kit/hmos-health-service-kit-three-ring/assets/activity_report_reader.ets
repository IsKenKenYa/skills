// 导入运动健康服务功能模块及相关公共模块
import { healthService, healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

// ActivityReport数据结构包含8个字段（4个必填值+4个可选目标）：步数/活动热量/锻炼时长/活动小时数及其目标
export interface ActivityDataDisplay {
  steps: number;
  stepsGoal: number | undefined;
  activeCalories: number;
  activeCaloriesGoal: number | undefined;
  exercise: number;
  exerciseGoal: number | undefined;
  activeHours: number;
  activeHoursGoal: number | undefined;
}

export class ActivityReportReader {
  private readonly TAG = 'ActivityReportReader';
  private readonly DOMAIN = 0x0000;
  
  // 接口首次调用前，需先使用 init 方法进行初始化
  async initialize(): Promise<boolean> {
    try {
      await healthStore.init();
      hilog.info(this.DOMAIN, this.TAG, 'Health service initialized');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(this.DOMAIN, this.TAG, `Init failed: ${err.code}, ${err.message}`);
      return false;
    }
  }
  
  // 引导用户授权日常活动数据读权限，使用 healthStore.requestPermission() 拉起授权流程；权限类型为 DAILY_ACTIVITY（日常活动）
  async requestPermission(): Promise<boolean> {
    try {
      const permissionType = healthStore.HealthDataTypes.DAILY_ACTIVITY;
      await healthStore.requestPermission([permissionType], 'read');
      hilog.info(this.DOMAIN, this.TAG, 'Permission granted');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(this.DOMAIN, this.TAG, `Permission denied: ${err.code}, ${err.message}`);
      return false;
    }
  }
  
  async getActivityData(): Promise<ActivityDataDisplay | null> {
    try {
      // 调用 readActivityReport 方法读取实时三环数据，返回 ActivityReport 对象（仅支持当日实时数据）
      const result = await healthService.workout.readActivityReport();
      
      const data: ActivityDataDisplay = {
        steps: result.steps,
        stepsGoal: result.stepsGoal,
        activeCalories: result.activeCalories,
        activeCaloriesGoal: result.activeCaloriesGoal,
        exercise: result.exercise,
        exerciseGoal: result.exerciseGoal,
        activeHours: result.activeHours,
        activeHoursGoal: result.activeHoursGoal
      };
      
      this.displayActivityData(data);
      return data;
      
    } catch (error) {
      const err = error as BusinessError;
      this.handleError(err);
      return null;
    }
  }
  
  private displayActivityData(data: ActivityDataDisplay): void {
    hilog.info(this.DOMAIN, this.TAG, '=== 实时三环数据 ===');
    hilog.info(this.DOMAIN, this.TAG, `步数: ${data.steps}/${data.stepsGoal ?? '未设置'}`);
    hilog.info(this.DOMAIN, this.TAG, `活动热量: ${data.activeCalories}卡/${data.activeCaloriesGoal ?? '未设置'}卡`);
    hilog.info(this.DOMAIN, this.TAG, `锻炼时长: ${data.exercise}分钟/${data.exerciseGoal ?? '未设置'}分钟`);
    hilog.info(this.DOMAIN, this.TAG, `活动小时数: ${data.activeHours}/${data.activeHoursGoal ?? '未设置'}`);
  }
  
  // 根据错误码进行针对性处理，提供降级策略
  private handleError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        hilog.error(this.DOMAIN, this.TAG, '权限被拒绝，请授予日常活动数据读权限');
        break;
      case 14500101:
        hilog.error(this.DOMAIN, this.TAG, '服务异常，请稍后重试');
        break;
      default:
        hilog.error(this.DOMAIN, this.TAG, `未知错误: ${error.code}, ${error.message}`);
        break;
    }
  }
}

export async function main(): Promise<ActivityDataDisplay | null> {
  const reader = new ActivityReportReader();
  
  const initSuccess = await reader.initialize();
  if (!initSuccess) {
    return null;
  }
  
  const permissionGranted = await reader.requestPermission();
  if (!permissionGranted) {
    return null;
  }
  
  return await reader.getActivityData();
}
