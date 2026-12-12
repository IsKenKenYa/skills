/**
 * EntryAbility配置示例
 * 
 * 功能说明：
 * 演示如何在EntryAbility中初始化GlobalContext，为应用提供全局上下文访问能力
 */

import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { GlobalContext } from '../common/GlobalContext';

const DOMAIN = 0x0000;
const TAG: string = '[EntryAbility]';

export default class EntryAbility extends UIAbility {
  /**
   * Ability创建时调用
   * 在此初始化GlobalContext
   */
  onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');

    // 初始化全局应用上下文
    GlobalContext.initContext(this.context);
    hilog.info(DOMAIN, TAG, '%{public}s', 'GlobalContext initialized');
  }

  /**
   * Ability销毁时调用
   * 在此清理GlobalContext（可选）
   */
  onDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');

    // 清理全局应用上下文（可选）
    GlobalContext.clearContext();
    hilog.info(DOMAIN, TAG, '%{public}s', 'GlobalContext cleared');
  }

  /**
   * WindowStage创建时调用
   */
  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageCreate');

    // 设置主窗口
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '%{public}s', 'Succeeded in loading the content.');
    });
  }

  /**
   * WindowStage销毁时调用
   */
  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onWindowStageDestroy');
  }

  /**
   * Ability进入前台时调用
   */
  onForeground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
  }

  /**
   * Ability进入后台时调用
   */
  onBackground(): void {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
  }
}
