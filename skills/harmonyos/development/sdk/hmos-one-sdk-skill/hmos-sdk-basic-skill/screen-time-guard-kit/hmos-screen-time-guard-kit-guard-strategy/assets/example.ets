/**
 * 查询策略运行数据完整示例
 * 本示例演示如何查询Screen Time Guard Kit管控策略的运行数据
 * 包括查询用户授权状态、验证策略类型、查询策略运行数据等完整流程
 */

import { guardService } from '@kit.ScreenTimeGuardKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

const TAG = 'GuardService';
const DOMAIN = 0x0000;

/**
 * 检查用户授权状态
 * @returns 返回用户是否已授权
 */
async function checkUserAuthStatus(): Promise<boolean> {
  try {
    const status = await guardService.getUserAuthStatus();
    if (status === guardService.AuthStatus.AUTH_GRANTED) {
      hilog.info(DOMAIN, TAG, 'User authorization granted');
      return true;
    } else {
      hilog.warn(DOMAIN, TAG, `User authorization not granted, status: ${status}`);
      return false;
    }
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Failed to check user auth status, errCode: ${err.code}, errMessage: ${err.message}`);
    return false;
  }
}

/**
 * 请求用户授权
 * @param context UIAbility上下文
 * @returns 返回授权是否成功
 */
async function requestUserAuth(context: common.UIAbilityContext): Promise<boolean> {
  try {
    await guardService.requestUserAuth(context);
    hilog.info(DOMAIN, TAG, 'Request user auth success');
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Request user auth failed, errCode: ${err.code}, errMessage: ${err.message}`);
    return false;
  }
}

/**
 * 验证策略是否存在且为INCLUSIVE_DURATION_TYPE类型
 * @param strategyName 策略名称
 * @returns 返回策略是否存在且类型正确
 */
async function validateStrategyType(strategyName: string): Promise<boolean> {
  try {
    const strategies = await guardService.queryGuardStrategies();
    const strategy = strategies.find(s => s.name === strategyName);
    
    if (!strategy) {
      hilog.error(DOMAIN, TAG, `Strategy ${strategyName} not found`);
      return false;
    }
    
    if (strategy.timeStrategy.type !== guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE) {
      hilog.error(DOMAIN, TAG, 
        `Strategy ${strategyName} is not INCLUSIVE_DURATION_TYPE, current type: ${strategy.timeStrategy.type}`);
      return false;
    }
    
    hilog.info(DOMAIN, TAG, 
      `Strategy ${strategyName} validated, type is INCLUSIVE_DURATION_TYPE`);
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Failed to validate strategy, errCode: ${err.code}, errMessage: ${err.message}`);
    return false;
  }
}

/**
 * 查询策略运行数据
 * @param strategyName 策略名称
 * @returns 返回策略运行数据
 */
async function getStrategyData(strategyName: string): Promise<guardService.GuardStrategyData | null> {
  try {
    // 查询策略运行数据需API 26.0.0及以上，仅支持INCLUSIVE_DURATION_TYPE类型的策略
    const usageData = await guardService.queryGuardStrategyData(strategyName);
    hilog.info(DOMAIN, TAG, 
      `Query strategy data success, usage duration: ${usageData.usageDuration} minutes`);
    return usageData;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Query strategy data failed, errCode: ${err.code}, errMessage: ${err.message}`);
    return null;
  }
}

/**
 * 错误处理函数
 * @param error 捕获的错误
 */
function handleQueryError(error: BusinessError): string {
  switch (error.code) {
    case 201:
      return 'Permission denied, need ohos.permission.MANAGE_SCREEN_TIME_GUARD';
    case 401:
      return 'Invalid parameter, strategy name format error';
    case 801:
      return 'Capability not supported on this device';
    case 1019000001:
      return 'Internal error';
    case 1019000002:
      return 'User not authorized, please call requestUserAuth first';
    case 1019000006:
      return 'Strategy does not exist, please add strategy first';
    case 1019000008:
      return 'Strategy not started, please call startGuardStrategy first';
    default:
      return `Unknown error: ${error.code}, ${error.message}`;
  }
}

/**
 * 查询策略运行数据的完整流程
 * @param strategyName 策略名称
 * @param context UIAbility上下文
 * @returns 返回策略已使用时长(分钟),失败返回-1
 */
async function queryStrategyRunData(
  strategyName: string,
  context: common.UIAbilityContext
): Promise<number> {
  // 步骤1: 参数校验
  if (!strategyName || strategyName.length > 64 || !/^[a-zA-Z0-9_]+$/.test(strategyName)) {
    hilog.error(DOMAIN, TAG, 'Invalid strategy name');
    return -1;
  }
  
  try {
    // 步骤2: 检查用户授权状态
    const authStatus = await guardService.getUserAuthStatus();
    if (authStatus !== guardService.AuthStatus.AUTH_GRANTED) {
      hilog.error(DOMAIN, TAG, 'User not authorized, please call requestUserAuth first');
      // 可以选择自动请求授权
      const authResult = await requestUserAuth(context);
      if (!authResult) {
        return -1;
      }
    }
    
    // 步骤3: 验证策略是否存在且类型正确
    const strategies = await guardService.queryGuardStrategies();
    const strategy = strategies.find(s => s.name === strategyName);
    
    if (!strategy) {
      hilog.error(DOMAIN, TAG, `Strategy ${strategyName} not found`);
      return -1;
    }
    
    if (strategy.timeStrategy.type !== guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE) {
      hilog.error(DOMAIN, TAG, 
        `Strategy type is ${strategy.timeStrategy.type}, only INCLUSIVE_DURATION_TYPE supported`);
      return -1;
    }
    
    // 步骤4: 查询策略运行数据
    const usageData = await guardService.queryGuardStrategyData(strategyName);
    hilog.info(DOMAIN, TAG, 
      `Query success, strategy: ${strategyName}, usage duration: ${usageData.usageDuration} minutes`);
    
    return usageData.usageDuration;
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    const errorMsg = handleQueryError(err);
    hilog.error(DOMAIN, TAG, errorMsg);
    return -1;
  }
}

/**
 * 示例页面组件
 */
@Entry
@Component
struct QueryStrategyExamplePage {
  @State strategyName: string = 'TestStrategy';
  @State usageDuration: number = 0;
  @State queryStatus: string = 'Ready';
  
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  
  build() {
    Column({ space: 20 }) {
      Text('查询策略运行数据示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })
      
      TextInput({ placeholder: '输入策略名称', text: this.strategyName })
        .width('80%')
        .onChange((value: string) => {
          this.strategyName = value;
        })
      
      Button('请求用户授权')
        .width('80%')
        .onClick(async () => {
          this.queryStatus = '正在请求授权...';
          const success = await requestUserAuth(this.context);
          if (success) {
            this.queryStatus = '授权成功';
          } else {
            this.queryStatus = '授权失败';
          }
        })
      
      Button('检查授权状态')
        .width('80%')
        .onClick(async () => {
          this.queryStatus = '正在检查授权状态...';
          const granted = await checkUserAuthStatus();
          if (granted) {
            this.queryStatus = '已授权';
          } else {
            this.queryStatus = '未授权';
          }
        })
      
      Button('验证策略类型')
        .width('80%')
        .onClick(async () => {
          this.queryStatus = '正在验证策略类型...';
          const valid = await validateStrategyType(this.strategyName);
          if (valid) {
            this.queryStatus = '策略类型正确(INCLUSIVE_DURATION_TYPE)';
          } else {
            this.queryStatus = '策略验证失败';
          }
        })
      
      Button('查询策略运行数据')
        .width('80%')
        .onClick(async () => {
          this.queryStatus = '正在查询策略运行数据...';
          const duration = await queryStrategyRunData(this.strategyName, this.context);
          if (duration >= 0) {
            this.usageDuration = duration;
            this.queryStatus = `查询成功，已使用时长: ${duration} 分钟`;
          } else {
            this.queryStatus = '查询失败';
          }
        })
      
      Text(`状态: ${this.queryStatus}`)
        .fontSize(18)
        .margin({ top: 20 })
      
      if (this.usageDuration > 0) {
        Text(`策略已使用时长: ${this.usageDuration} 分钟`)
          .fontSize(18)
          .fontColor(Color.Green)
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}

/**
 * 完整使用示例
 * 注意: 实际使用时需要先:
 * 1. 在module.json5中声明ohos.permission.MANAGE_SCREEN_TIME_GUARD权限
 * 2. 通过addGuardStrategy添加INCLUSIVE_DURATION_TYPE类型的策略
 * 3. 通过startGuardStrategy启动策略
 */
async function fullExample(context: common.UIAbilityContext): Promise<void> {
  try {
    // 1. 检查授权状态
    const authGranted = await checkUserAuthStatus();
    if (!authGranted) {
      // 请求授权
      const authSuccess = await requestUserAuth(context);
      if (!authSuccess) {
        hilog.error(DOMAIN, TAG, 'Failed to get user authorization');
        return;
      }
    }
    
    // 2. 查询所有策略
    const strategies = await guardService.queryGuardStrategies();
    hilog.info(DOMAIN, TAG, `Total strategies: ${strategies.length}`);
    
    // 3. 找到INCLUSIVE_DURATION_TYPE类型的策略
    const inclusiveStrategy = strategies.find(
      s => s.timeStrategy.type === guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE
    );
    
    if (inclusiveStrategy) {
      // 4. 查询该策略的运行数据
      const usageData = await guardService.queryGuardStrategyData(inclusiveStrategy.name);
      hilog.info(DOMAIN, TAG, 
        `Strategy ${inclusiveStrategy.name} usage duration: ${usageData.usageDuration} minutes`);
    } else {
      hilog.warn(DOMAIN, TAG, 'No INCLUSIVE_DURATION_TYPE strategy found');
    }
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, `Error: ${err.code}, ${err.message}`);
  }
}