/*
 * assets/EntryAbility.ets —— 控制器初始化 + 深色模式示例（步骤 4c 必读模板）
 *
 * 使用方式：这是【增量合并】模板，不是整文件替换。
 *   在开发者现有 EntryAbility.ets 中找到对应生命周期方法，把标注 [WAVEWHEEL] 的代码块合并进去；
 *   开发者已有的逻辑（loadContent、存储初始化、日志等）一律保留。
 *
 * 依据：官方最佳实践《实现修图软件的波轮菜单功能》+ 上游仓库 entry 演示。
 */

import { AbilityConstant, Configuration, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
// [WAVEWHEEL] 新增导入：控制器来自 HAR 包名 'wavewheel'（依赖配置见 assets/oh-package.md）
import { WaveWheelController } from 'wavewheel';

const DOMAIN = 0x0000;
const TAG = 'EntryAbility';
// [WAVEWHEEL] 若工程已有存放 colorMode 的 AppStorage key 常量，复用工程常量即可，不必新增
const CURRENT_COLOR_MODE_KEY = 'currentColorMode';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // ……开发者原有 onCreate 逻辑保持不变……
    // [WAVEWHEEL]【可选段】跟随系统深浅色。工程已自行管理 colorMode 时保留其策略、跳过本段；
    //   checklist E 节不检查本段（必选段只有 onWindowStageCreate 的 init/setDarkMode 与 onConfigurationUpdate 的 setDarkMode 同步）
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // [WAVEWHEEL]【必选段】1) 获取单例并绑定 WindowStage —— 必须早于任何页面的 start()/testShow()
    const controller = WaveWheelController.getInstance();
    controller.init(windowStage);

    // [WAVEWHEEL]【必选段】2) 初始化后立即按当前系统颜色模式设置一次深色模式
    WaveWheelController.getInstance()
      .setDarkMode(this.context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);

    // ……开发者原有 loadContent 等逻辑保持不变，示例：……
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading the content.');
    });
  }

  // [WAVEWHEEL] 3) 系统深浅色变化时同步给控制器（setDarkMode 值变化时会重建悬浮窗）
  //     若开发者已有 onConfigurationUpdate，把下面内容合并进现有方法体，不要覆盖原逻辑
  onConfigurationUpdate(newConfig: Configuration): void {
    // [WAVEWHEEL]【可选段】AppStorage 缓存 colorMode：工程有跨组件消费 colorMode 的需求时才需要；
    //   仅做波轮深色同步可省略这两行（checklist E 节不检查本段）
    if (newConfig.colorMode !== AppStorage.get(CURRENT_COLOR_MODE_KEY)) {
      AppStorage.setOrCreate(CURRENT_COLOR_MODE_KEY, newConfig.colorMode);
    }
    // [WAVEWHEEL]【必选段】深色模式同步，缺失则系统切换深浅色后菜单样式错误（陷阱 12）
    WaveWheelController.getInstance()
      .setDarkMode(newConfig.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
  }

  onWindowStageDestroy(): void {
    // ……开发者原有逻辑保持不变……
  }

  onDestroy(): void {
    // ……开发者原有逻辑保持不变……
  }
}
