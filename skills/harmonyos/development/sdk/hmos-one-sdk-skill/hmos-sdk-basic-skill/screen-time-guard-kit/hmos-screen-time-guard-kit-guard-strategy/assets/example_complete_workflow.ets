/**
 * 完整的启动策略工作流示例
 * 
 * 功能说明：
 * 1. 完整的用户授权流程
 * 2. 策略创建流程
 * 3. 策略启动流程（立即启动和定时启动）
 * 4. 策略启动回调处理
 * 5. 错误处理和降级方案
 * 
 * 前置条件：
 * - 已申请ohos.permission.MANAGE_SCREEN_TIME_GUARD权限
 * - module.json5中配置了TimeGuardExtensionAbility
 */

import { guardService, TimeGuardExtensionAbility } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'CompleteWorkflow';
const DOMAIN = 0x0000;

/**
 * 步骤1：请求用户授权
 */
async function requestUserAuthorization(
  context: common.UIAbilityContext
): Promise<boolean> {
  try {
    // 检查当前授权状态
    const authStatus = await guardService.getUserAuthStatus();
    
    if (authStatus === guardService.AuthStatus.AUTH_GRANTED) {
      hilog.info(DOMAIN, TAG, 'User already authorized');
      return true;
    }
    
    if (authStatus === guardService.AuthStatus.AUTH_DENIED) {
      hilog.warn(DOMAIN, TAG, 
        'User denied authorization, guiding to settings...');
      // TODO: 引导用户到设置页面
      return false;
    }
    
    // 请求用户授权
    await guardService.requestUserAuth(context);
    hilog.info(DOMAIN, TAG, 'User authorization granted');
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      `Failed to request authorization: code=${err.code}, message=${err.message}`);
    return false;
  }
}

/**
 * 步骤2：创建管控策略
 */
async function createGuardStrategy(
  strategyName: string,
  startTime: string,
  endTime: string,
  repeatDays: number[]
): Promise<boolean> {
  try {
    // 构建时间策略
    const timeStrategy: guardService.TimeStrategy = {
      type: guardService.TimeStrategyType.START_END_TIME_TYPE,
      startTime: startTime, // 格式: "HH:mm"
      endTime: endTime,      // 格式: "HH:mm"
      repeat: repeatDays     // 1-7代表周一到周日
    };
    
    // 构建应用信息（这里为空数组，实际使用时需要填写应用token）
    const appInfo: guardService.AppInfo = {
      appTokens: [] // 可以通过调用startAppPicker接口获取应用token
    };
    
    // 构建管控策略
    const strategy: guardService.GuardStrategy = {
      name: strategyName,
      timeStrategy: timeStrategy,
      appInfo: appInfo,
      appRestrictionType: guardService.RestrictionType.BLOCKLIST_TYPE
    };
    
    // 添加策略
    await guardService.addGuardStrategy(strategy);
    hilog.info(DOMAIN, TAG, `Strategy ${strategyName} created successfully`);
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    handleStrategyError(err, 'create');
    return false;
  }
}

/**
 * 步骤3：启动管控策略（支持立即启动和定时启动）
 */
async function startGuardStrategy(
  strategyName: string,
  startDate?: Date
): Promise<boolean> {
  try {
    // 参数校验
    if (!strategyName || strategyName.length === 0) {
      hilog.error(DOMAIN, TAG, 'Strategy name is required');
      return false;
    }
    
    // 策略名称格式校验
    const nameRegex = /^[a-zA-Z0-9_]{1,64}$/;
    if (!nameRegex.test(strategyName)) {
      hilog.error(DOMAIN, TAG, 
        'Strategy name must be 1-64 characters, only letters, numbers and underscores allowed');
      return false;
    }
    
    // 检查策略是否存在
    const strategies = await guardService.queryGuardStrategies();
    const strategyExists = strategies.some(s => s.name === strategyName);
    if (!strategyExists) {
      hilog.error(DOMAIN, TAG, 
        `Strategy ${strategyName} not found, please create it first`);
      return false;
    }
    
    // 启动策略
    if (startDate) {
      // 定时启动（API 26.0.0+）
      await guardService.startGuardStrategy(strategyName, startDate);
      hilog.info(DOMAIN, TAG, 
        `Strategy ${strategyName} scheduled to start at ${startDate.toLocaleString()}`);
    } else {
      // 立即启动（API 6.0.0+）
      await guardService.startGuardStrategy(strategyName);
      hilog.info(DOMAIN, TAG, 
        `Strategy ${strategyName} started immediately`);
    }
    
    // 策略启动后系统时间被设置为不可修改
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    handleStartError(err);
    return false;
  }
}

/**
 * 步骤4：停止管控策略
 */
async function stopGuardStrategy(strategyName: string): Promise<boolean> {
  try {
    await guardService.stopGuardStrategy(strategyName);
    hilog.info(DOMAIN, TAG, `Strategy ${strategyName} stopped`);
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    handleStrategyError(err, 'stop');
    return false;
  }
}

/**
 * 步骤5：删除管控策略
 */
async function removeGuardStrategy(strategyName: string): Promise<boolean> {
  try {
    await guardService.removeGuardStrategy(strategyName);
    hilog.info(DOMAIN, TAG, `Strategy ${strategyName} removed`);
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    handleStrategyError(err, 'remove');
    return false;
  }
}

/**
 * 完整工作流示例
 */
async function completeWorkflow(
  context: common.UIAbilityContext
): Promise<void> {
  const strategyName = 'TestStrategy';
  
  // 1. 请求用户授权
  hilog.info(DOMAIN, TAG, 'Step 1: Request user authorization');
  const authSuccess = await requestUserAuthorization(context);
  if (!authSuccess) {
    hilog.error(DOMAIN, TAG, 'Failed to get user authorization, workflow stopped');
    return;
  }
  
  // 2. 创建管控策略
  hilog.info(DOMAIN, TAG, 'Step 2: Create guard strategy');
  const createSuccess = await createGuardStrategy(
    strategyName,
    '08:00',  // 开始时间
    '19:00',  // 结束时间
    [1, 2, 3, 4, 5]  // 周一到周五
  );
  if (!createSuccess) {
    hilog.error(DOMAIN, TAG, 'Failed to create strategy, workflow stopped');
    return;
  }
  
  // 3. 立即启动策略
  hilog.info(DOMAIN, TAG, 'Step 3: Start strategy immediately');
  const startSuccess = await startGuardStrategy(strategyName);
  if (!startSuccess) {
    hilog.error(DOMAIN, TAG, 'Failed to start strategy');
    return;
  }
  
  hilog.info(DOMAIN, TAG, 'Complete workflow executed successfully');
  
  // 策略将在TimeGuardExtensionAbility的onStart回调中生效
  
  // 4. 使用一段时间后停止策略（可选）
  // await new Promise(resolve => setTimeout(resolve, 60000)); // 等待1分钟
  // await stopGuardStrategy(strategyName);
  
  // 5. 删除策略（可选）
  // await removeGuardStrategy(strategyName);
}

/**
 * TimeGuardExtensionAbility实现 - 接收策略启动回调
 */
export default class TimeGuardExtAbility extends TimeGuardExtensionAbility {
  async onStart(strategyName: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 
      `Strategy ${strategyName} started - custom logic executed`);
    
    // 在此处执行自定义逻辑，例如：
    // - 发送通知提醒用户策略已启动
    // - 记录日志
    // - 启动其他相关服务
  }
  
  async onStop(strategyName: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 
      `Strategy ${strategyName} stopped - custom logic executed`);
    
    // 在此处执行自定义逻辑，例如：
    // - 发送通知提醒用户策略已停止
    // - 清理资源
  }
}

/**
 * 错误处理
 */
function handleStartError(err: BusinessError): void {
  switch (err.code) {
    case 201:
      hilog.error(DOMAIN, TAG, 
        'Permission denied: ohos.permission.MANAGE_SCREEN_TIME_GUARD not granted');
      break;
    case 401:
      hilog.error(DOMAIN, TAG, 
        'Invalid parameter: strategy name format incorrect');
      break;
    case 801:
      hilog.error(DOMAIN, TAG, 
        'Capability not supported on this device');
      break;
    case 1019000001:
      hilog.error(DOMAIN, TAG, 'Internal error occurred');
      break;
    case 1019000002:
      hilog.error(DOMAIN, TAG, 
        'User authorization required, please call requestUserAuth first');
      break;
    case 1019000006:
      hilog.error(DOMAIN, TAG, 
        'Strategy not found, please create strategy first');
      break;
    case 1019000007:
      hilog.error(DOMAIN, TAG, 
        'Strategy is already being executed');
      break;
    default:
      hilog.error(DOMAIN, TAG, 
        `Unknown error: code=${err.code}, message=${err.message}`);
  }
}

function handleStrategyError(err: BusinessError, operation: string): void {
  switch (err.code) {
    case 201:
      hilog.error(DOMAIN, TAG, 
        `Permission denied: cannot ${operation} strategy`);
      break;
    case 401:
      hilog.error(DOMAIN, TAG, 
        `Invalid parameter: cannot ${operation} strategy`);
      break;
    case 801:
      hilog.error(DOMAIN, TAG, 
        `Capability not supported: cannot ${operation} strategy on this device`);
      break;
    case 1019000001:
      hilog.error(DOMAIN, TAG, `Internal error occurred while ${operation}ing strategy`);
      break;
    case 1019000002:
      hilog.error(DOMAIN, TAG, 
        `User authorization required: cannot ${operation} strategy`);
      break;
    case 1019000004:
      hilog.error(DOMAIN, TAG, 
        'Strategy count exceeds limit (max 50 strategies)');
      break;
    case 1019000005:
      hilog.error(DOMAIN, TAG, 
        'Strategy name already exists');
      break;
    case 1019000006:
      hilog.error(DOMAIN, TAG, 
        'Strategy not found');
      break;
    case 1019000008:
      hilog.error(DOMAIN, TAG, 
        'Strategy has not been started yet');
      break;
    default:
      hilog.error(DOMAIN, TAG, 
        `Unknown error while ${operation}ing strategy: code=${err.code}, message=${err.message}`);
  }
}

export { 
  requestUserAuthorization,
  createGuardStrategy,
  startGuardStrategy,
  stopGuardStrategy,
  removeGuardStrategy,
  completeWorkflow
};