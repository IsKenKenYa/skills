/**
 * 拦截页跳转至管控应用完整示例
 * 
 * 本示例展示如何在UIAbility的onCreate和onNewWant回调中
 * 接收并解析健康使用设备传递的Want参数，获取管控规则信息
 * 
 * API版本：26.0.0及以上
 */

import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import Utils from '../utils/Utils';

const TAG = 'GuardService';
const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  
  /**
   * UIAbility冷启动回调
   * 在此回调中接收和解析Want参数，获取管控规则信息
   */
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onCreate triggered');
    hilog.info(DOMAIN, TAG, `Launch reason: ${launchParam.launchReason}`);
    
    // 解析Want参数
    this.parseControlParameters(want);
    
    // 执行其他初始化逻辑
    this.initializeApp();
  }

  /**
   * UIAbility热启动回调
   * 在此回调中接收和解析Want参数，更新管控规则信息
   */
  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onNewWant triggered');
    hilog.info(DOMAIN, TAG, `Launch reason: ${launchParam.launchReason}`);
    
    // 解析Want参数
    this.parseControlParameters(want);
    
    // 执行更新逻辑
    this.updateAppState();
  }

  /**
   * 解析Want参数中的管控规则信息
   * 包含token、strategyNames、isSetAppsRestriction参数
   */
  private parseControlParameters(want: Want): void {
    try {
      // 检查Want参数是否存在
      if (!want.parameters) {
        hilog.warn(DOMAIN, TAG, 'No parameters in Want, using default values');
        Utils.setControlDetails('', [], false);
        return;
      }

      // 获取调用方Bundle名称（可选）
      if (want.parameters['ohos.aafwk.param.callerBundleName']) {
        const callerBundleName = this.safeGetString(
          want.parameters['ohos.aafwk.param.callerBundleName']
        );
        Utils.setCallerBundleName(callerBundleName);
        hilog.info(DOMAIN, TAG, `Caller bundle name: ${callerBundleName}`);
      }

      // 解析token参数（被管控应用的token）
      const token = this.safeGetString(want.parameters['token'], '');
      
      // 解析strategyNames参数（策略名称列表）
      const strategyNames = this.safeGetStringArray(want.parameters['strategyNames'], []);
      
      // 解析isSetAppsRestriction参数（是否包含应用访问限制）
      const isSetAppsRestriction = this.safeGetBoolean(want.parameters['isSetAppsRestriction'], false);
      
      // 存储管控规则信息
      Utils.setControlDetails(token, strategyNames, isSetAppsRestriction);
      
      hilog.info(DOMAIN, TAG, 'Control parameters parsed successfully');
      hilog.info(DOMAIN, TAG, `Token: ${token}`);
      hilog.info(DOMAIN, TAG, `Strategy names: ${JSON.stringify(strategyNames)}`);
      hilog.info(DOMAIN, TAG, `Is set apps restriction: ${isSetAppsRestriction}`);
      
      // 根据管控规则信息执行业务逻辑
      this.handleControlRules(token, strategyNames, isSetAppsRestriction);
      
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to parse Want parameters: ${JSON.stringify(error)}`);
      // 降级方案：使用默认值
      Utils.setControlDetails('', [], false);
    }
  }

  /**
   * 安全获取字符串参数
   */
  private safeGetString(value: Object | undefined, defaultValue: string = ''): string {
    if (value !== undefined && value !== null) {
      return String(value);
    }
    return defaultValue;
  }

  /**
   * 安全获取字符串数组参数
   */
  private safeGetStringArray(value: Object | undefined, defaultValue: string[] = []): string[] {
    if (value !== undefined && value !== null) {
      if (Array.isArray(value)) {
        return value.map(item => String(item));
      }
    }
    return defaultValue;
  }

  /**
   * 安全获取布尔值参数
   */
  private safeGetBoolean(value: Object | undefined, defaultValue: boolean = false): boolean {
    if (value !== undefined && value !== null) {
      return Boolean(value);
    }
    return defaultValue;
  }

  /**
   * 根据管控规则信息执行业务逻辑
   */
  private handleControlRules(
    token: string,
    strategyNames: string[],
    isSetAppsRestriction: boolean
  ): void {
    // 判断是否是从拦截页跳转
    if (token) {
      hilog.info(DOMAIN, TAG, 'Received control request from interception page');
      
      // 执行管控规则相关的业务逻辑
      if (strategyNames.length > 0) {
        hilog.info(DOMAIN, TAG, `Active strategies: ${strategyNames.join(', ')}`);
        // 可以根据策略名称执行不同的逻辑
        this.handleStrategies(strategyNames);
      }
      
      if (isSetAppsRestriction) {
        hilog.info(DOMAIN, TAG, 'App restriction is set');
        // 处理应用访问限制相关的逻辑
        this.handleAppRestriction();
      }
    } else {
      hilog.info(DOMAIN, TAG, 'Normal app launch without control parameters');
    }
  }

  /**
   * 处理策略列表
   */
  private handleStrategies(strategyNames: string[]): void {
    for (const strategyName of strategyNames) {
      hilog.info(DOMAIN, TAG, `Processing strategy: ${strategyName}`);
      // 根据具体的策略名称执行相应的逻辑
      // 例如：显示策略详情、提供修改策略选项等
    }
  }

  /**
   * 处理应用访问限制
   */
  private handleAppRestriction(): void {
    hilog.info(DOMAIN, TAG, 'Handling app restriction');
    // 执行应用访问限制相关的业务逻辑
    // 例如：显示受限应用列表、提供解除限制的选项等
  }

  /**
   * 应用初始化逻辑
   */
  private initializeApp(): void {
    hilog.info(DOMAIN, TAG, 'Initializing app');
    // 执行其他初始化逻辑
    // 例如：加载配置、初始化数据库等
  }

  /**
   * 更新应用状态
   */
  private updateAppState(): void {
    hilog.info(DOMAIN, TAG, 'Updating app state');
    // 执行状态更新逻辑
    // 例如：刷新UI、更新数据等
  }

  /**
   * WindowStage创建回调
   */
  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'onWindowStageCreate');
    
    // 设置主窗口
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, `Failed to load content: ${JSON.stringify(err)}`);
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading content');
    });
  }

  /**
   * 前台回调
   */
  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'onForeground');
    // 申请资源
  }

  /**
   * 后台回调
   */
  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'onBackground');
    // 释放资源
  }

  /**
   * 销毁回调
   */
  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'onDestroy');
    // 执行清理逻辑
    // 例如：保存数据、释放资源等
  }
}