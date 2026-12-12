import { launchAcceleration } from '@kit.GraphicsAccelerateKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

export default class GameAbilityWithLifecycle extends UIAbility {
  // 游戏启动时在onCreate中调用setSupportedProcessCache，设置游戏支持缓存后快速启动
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('[Lifecycle] Game onCreate - Stage: Start');
    console.info(`[Lifecycle] Launch type: ${launchParam.launchReason}`);
    
    this.enableFastLaunch();
    console.info('[Lifecycle] Game onCreate - Stage: End');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('[Lifecycle] onWindowStageCreate - Stage: Start');
    
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        console.error(`[Lifecycle] Load content failed: ${err.code} - ${err.message}`);
        return;
      }
      console.info('[Lifecycle] Content loaded successfully');
    });
    
    console.info('[Lifecycle] onWindowStageCreate - Stage: End');
  }

  // 游戏退出时在onWindowStageWillDestroy中查询内存镜像功能是否开启，若已开启则切换场景至登录界面
  onWindowStageWillDestroy(): void {
    console.info('[Lifecycle] onWindowStageWillDestroy - Stage: Start');
    this.checkMemoryMirrorAndSwitchScene();
    console.info('[Lifecycle] onWindowStageWillDestroy - Stage: End');
  }

  onWindowStageDestroy(): void {
    console.info('[Lifecycle] onWindowStageDestroy - Stage: Start');
    console.info('[Lifecycle] onWindowStageDestroy - Stage: End');
  }

  // onDestroy中再次确认内存镜像状态：若未使能才进行游戏引擎的销毁，若已使能取消销毁由系统制作内存镜像
  onDestroy(): void {
    console.info('[Lifecycle] onDestroy - Stage: Start');
    this.finalCheckAndCleanup();
    console.info('[Lifecycle] onDestroy - Stage: End');
  }

  onForeground(): void {
    console.info('[Lifecycle] Game onForeground');
  }

  onBackground(): void {
    console.info('[Lifecycle] Game onBackground');
  }

  // 设置当前应用进程支持进程资源的缓存，便于再次启动时复用；部分机型不支持需try-catch
  private enableFastLaunch(): void {
    console.info('[Lifecycle] Enabling fast launch capability');
    
    // 兼容性：通过canIUse()校验设备是否支持启动加速服务
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        this.context.getApplicationContext().setSupportedProcessCache(true);
        console.info('[Lifecycle] Fast launch enabled successfully');
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`[Lifecycle] Enable failed: ${businessError.code} - ${businessError.message}`);
      }
    } else {
      console.warn('[Lifecycle] Device does not support fast launch');
    }
  }

  // 查询内存镜像功能是否使能；系统结合游戏热度、内存镜像数、当日磁盘换出量综合判定
  private checkMemoryMirrorAndSwitchScene(): void {
    console.info('[Lifecycle] Checking memory mirror status before scene switch');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      const enabled = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`[Lifecycle] Memory mirror status: ${enabled}`);
      
      if (enabled) {
        console.info('[Lifecycle] Memory mirror enabled - switching to login scene');
        this.performSceneSwitch();
      } else {
        console.info('[Lifecycle] Memory mirror disabled - normal exit flow');
      }
    }
  }

  // 场景切换逻辑，建议切换至游戏登录界面并设置最大超时时间5s，失败或超时则取消进程缓存支持
  private performSceneSwitch(): void {
    const startTime = Date.now();
    // 场景切换最大超时时间5s
    const TIMEOUT_MS = 5000;
    
    try {
      console.info('[Lifecycle] Executing scene switch logic');
      const elapsed = Date.now() - startTime;
      
      if (elapsed > TIMEOUT_MS) {
        console.warn(`[Lifecycle] Scene switch timeout after ${elapsed}ms`);
        this.handleSceneSwitchTimeout();
      } else {
        console.info(`[Lifecycle] Scene switch completed in ${elapsed}ms`);
      }
    } catch (error) {
      console.error('[Lifecycle] Scene switch failed');
      this.handleSceneSwitchFailure();
    }
  }

  private handleSceneSwitchTimeout(): void {
    console.warn('[Lifecycle] Handling scene switch timeout');
    this.disableFastLaunch();
  }

  private handleSceneSwitchFailure(): void {
    console.error('[Lifecycle] Handling scene switch failure');
    this.disableFastLaunch();
  }

  // 场景切换超时或失败时调用setSupportedProcessCache(false)取消缓存后快速启动的支持
  private disableFastLaunch(): void {
    try {
      this.context.getApplicationContext().setSupportedProcessCache(false);
      console.info('[Lifecycle] Fast launch disabled');
    } catch (error) {
      console.error('[Lifecycle] Failed to disable fast launch');
    }
  }

  private finalCheckAndCleanup(): void {
    console.info('[Lifecycle] Final memory mirror check before cleanup');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      const enabled = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`[Lifecycle] Final status: ${enabled}`);
      
      if (!enabled) {
        console.info('[Lifecycle] Executing cleanup - memory mirror not active');
        this.cleanupGameResources();
      } else {
        console.info('[Lifecycle] Skipping cleanup - memory mirror active');
      }
    } else {
      this.cleanupGameResources();
    }
  }

  private cleanupGameResources(): void {
    console.info('[Lifecycle] Cleaning up game resources');
  }
}