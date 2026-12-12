/**
 * 管控规则信息工具类
 * 
 * 用于存储和管理拦截页跳转传递的管控规则信息
 * 包括token、策略名称、应用访问限制标识等
 */

import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'Utils';
const DOMAIN = 0x0000;

export default class Utils {
  // 管控规则信息存储
  // 注意：私有字段不能与方法 isSetAppsRestriction() 同名，否则 ArkTS 报 Duplicate identifier
  private static callerBundleName: string = '';
  private static token: string = '';
  private static strategyNames: string[] = [];
  private static appsRestrictionFlag: boolean = false;

  /**
   * 设置调用方Bundle名称
   */
  static setCallerBundleName(bundleName: string): void {
    Utils.callerBundleName = bundleName;
    hilog.info(DOMAIN, TAG, `Caller bundle name set: ${bundleName}`);
  }

  /**
   * 获取调用方Bundle名称
   */
  static getCallerBundleName(): string {
    return Utils.callerBundleName;
  }

  /**
   * 设置管控规则详情
   * 包括token、策略名称列表、应用访问限制标识
   */
  static setControlDetails(
    token: string,
    strategyNames: string[],
    isSetAppsRestriction: boolean
  ): void {
    Utils.token = token;
    Utils.strategyNames = strategyNames;
    Utils.appsRestrictionFlag = isSetAppsRestriction;
    
    hilog.info(DOMAIN, TAG, 'Control details updated');
    hilog.info(DOMAIN, TAG, `Token: ${token}`);
    hilog.info(DOMAIN, TAG, `Strategy names count: ${strategyNames.length}`);
    hilog.info(DOMAIN, TAG, `Is set apps restriction: ${isSetAppsRestriction}`);
  }

  /**
   * 获取被管控应用Token
   */
  static getToken(): string {
    return Utils.token;
  }

  /**
   * 获取策略名称列表
   */
  static getStrategyNames(): string[] {
    return Utils.strategyNames;
  }

  /**
   * 获取是否包含应用访问限制标识
   */
  static isSetAppsRestriction(): boolean {
    return Utils.appsRestrictionFlag;
  }

  /**
   * 判断是否有管控规则信息
   */
  static hasControlDetails(): boolean {
    return Utils.token !== '' || 
           Utils.strategyNames.length > 0 || 
           Utils.appsRestrictionFlag;
  }

  /**
   * 判断是否是从拦截页跳转
   */
  static isFromInterceptionPage(): boolean {
    return Utils.token !== '';
  }

  /**
   * 获取策略名称数量
   */
  static getStrategyCount(): number {
    return Utils.strategyNames.length;
  }

  /**
   * 判断是否包含特定策略
   */
  static containsStrategy(strategyName: string): boolean {
    return Utils.strategyNames.includes(strategyName);
  }

  /**
   * 清空所有管控规则信息
   */
  static clearControlDetails(): void {
    Utils.callerBundleName = '';
    Utils.token = '';
    Utils.strategyNames = [];
    Utils.appsRestrictionFlag = false;
    
    hilog.info(DOMAIN, TAG, 'Control details cleared');
  }

  /**
   * 获取管控规则摘要信息（用于日志或调试）
   * 注意：ArkTS 严格模式禁止未类型化的对象字面量，需先定义 interface ControlSummary
   */
  static getControlSummary(): string {
    const summary: ControlSummary = {
      callerBundleName: Utils.callerBundleName,
      token: Utils.token,
      strategyCount: Utils.strategyNames.length,
      strategies: Utils.strategyNames,
      isSetAppsRestriction: Utils.appsRestrictionFlag
    };
    
    return JSON.stringify(summary);
  }

  /**
   * 打印管控规则详情（用于调试）
   */
  static logControlDetails(): void {
    hilog.info(DOMAIN, TAG, '=== Control Details ===');
    hilog.info(DOMAIN, TAG, `Caller Bundle Name: ${Utils.callerBundleName}`);
    hilog.info(DOMAIN, TAG, `Token: ${Utils.token}`);
    hilog.info(DOMAIN, TAG, `Strategy Names: ${Utils.strategyNames.join(', ')}`);
    hilog.info(DOMAIN, TAG, `Is Set Apps Restriction: ${Utils.appsRestrictionFlag}`);
    hilog.info(DOMAIN, TAG, '========================');
  }
}

interface ControlSummary {
  callerBundleName: string;
  token: string;
  strategyCount: number;
  strategies: string[];
  isSetAppsRestriction: boolean;
}