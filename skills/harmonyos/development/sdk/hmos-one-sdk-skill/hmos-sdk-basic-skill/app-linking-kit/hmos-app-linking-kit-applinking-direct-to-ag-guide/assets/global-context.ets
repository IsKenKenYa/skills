/**
 * GlobalContext工具类
 * 
 * 功能说明：
 * 提供全局应用上下文的初始化和获取接口，用于在应用的各个组件中访问UIAbilityContext
 * 
 * 使用方法：
 * 1. 在EntryAbility的onCreate方法中调用GlobalContext.initContext(this.context)初始化
 * 2. 在其他组件中使用GlobalContext.getContext()获取应用上下文
 */

import { common } from '@kit.AbilityKit';

export class GlobalContext {
  private static context: common.UIAbilityContext | undefined;

  /**
   * 初始化全局应用上下文
   * 
   * @param context UIAbilityContext实例
   */
  public static initContext(context: common.UIAbilityContext): void {
    GlobalContext.context = context;
  }

  /**
   * 获取全局应用上下文
   * 
   * @returns UIAbilityContext实例
   * @throws Error 如果上下文未初始化
   */
  public static getContext(): common.UIAbilityContext {
    if (!GlobalContext.context) {
      throw new Error('GlobalContext not initialized. Please call initContext() first.');
    }
    return GlobalContext.context;
  }

  /**
   * 检查上下文是否已初始化
   * 
   * @returns boolean 上下文是否已初始化
   */
  public static isInitialized(): boolean {
    return GlobalContext.context !== undefined && GlobalContext.context !== null;
  }

  /**
   * 清理全局应用上下文（可选）
   * 用于应用退出或上下文释放时清理资源
   */
  public static clearContext(): void {
    GlobalContext.context = undefined;
  }
}