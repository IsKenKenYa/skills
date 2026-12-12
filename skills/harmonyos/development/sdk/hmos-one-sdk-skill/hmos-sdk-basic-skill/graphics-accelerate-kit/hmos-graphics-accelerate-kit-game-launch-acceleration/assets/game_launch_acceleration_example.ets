import { launchAcceleration } from '@kit.GraphicsAccelerateKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

// 游戏启动加速示例：通过setSupportedProcessCache设置进程缓存、isLaunchMirrorEnabled查询内存镜像实现秒级启动
export default class GameAbility extends UIAbility {
  private gameEngine: GameEngine | null = null;

  // 游戏启动时在onCreate生命周期中调用setSupportedProcessCache，设置游戏支持缓存后快速启动
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('[GameLaunchAcceleration] onCreate called');
    
    // 兼容性：通过canIUse()校验设备是否支持启动加速服务
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        // 设置当前应用进程支持进程资源的缓存，便于再次启动时复用；仅Phone和2in1设备可正常调用，部分机型不支持需try-catch
        this.context.getApplicationContext().setSupportedProcessCache(true);
        console.info('[GameLaunchAcceleration] Process cache support enabled successfully');
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`[GameLaunchAcceleration] setSupportedProcessCache failed, code: ${businessError.code}, message: ${businessError.message}`);
        
        // 错误码：801能力不支持；16000011上下文不存在；16000050内部错误；401参数错误
        switch (businessError.code) {
          case 801:
            console.error('[GameLaunchAcceleration] Capability not supported on this device');
            break;
          case 16000011:
            console.error('[GameLaunchAcceleration] ApplicationContext does not exist');
            break;
          case 16000050:
            console.error('[GameLaunchAcceleration] Internal system error');
            break;
          default:
            console.error('[GameLaunchAcceleration] Unknown error occurred');
        }
      }
    } else {
      console.warn('[GameLaunchAcceleration] Device does not support launch acceleration service');
    }
    
    this.initGameEngine();
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('[GameLaunchAcceleration] onWindowStageCreate called');
    
    windowStage.loadContent('pages/GamePage', (err, data) => {
      if (err.code) {
        console.error(`[GameLaunchAcceleration] Failed to load content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info('[GameLaunchAcceleration] Succeeded in loading game page');
    });
  }

  // 游戏退出时在onWindowStageWillDestroy中查询内存镜像功能是否开启，若已开启则切换场景至登录界面
  onWindowStageWillDestroy(): void {
    console.info('[GameLaunchAcceleration] onWindowStageWillDestroy called');
    
    // 兼容性：通过canIUse()校验设备是否支持启动加速服务
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      // 查询游戏的内存镜像功能是否使能；系统结合游戏热度、内存镜像数、当日磁盘换出量综合判定
      const enable = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`[GameLaunchAcceleration] Memory mirror enabled status: ${enable}`);
      
      if (enable) {
        console.info('[GameLaunchAcceleration] Memory mirror enabled, switching scene to login page');
        this.switchToLoginPage();
      } else {
        console.info('[GameLaunchAcceleration] Memory mirror not enabled, preparing for normal destroy');
      }
    }
  }

  // onDestroy中再次确认内存镜像状态：若未开启执行引擎销毁，若已开启取消销毁由系统制作内存镜像（约4s）
  onDestroy(): void {
    console.info('[GameLaunchAcceleration] onDestroy called');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      const enable = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`[GameLaunchAcceleration] Final memory mirror check: ${enable}`);
      
      // 若未使能内存镜像，才进行游戏引擎的销毁
      if (!enable) {
        console.info('[GameLaunchAcceleration] Executing game engine destruction');
        this.destroyGameEngine();
      } else {
        console.info('[GameLaunchAcceleration] Memory mirror enabled, skipping engine destruction');
      }
    } else {
      this.destroyGameEngine();
    }
  }

  private initGameEngine(): void {
    console.info('[GameLaunchAcceleration] Initializing game engine');
    this.gameEngine = new GameEngine();
    this.gameEngine.initialize();
  }

  // 切换场景至游戏登录界面，建议设置最大超时时间5s，失败或超时则取消进程缓存支持
  private switchToLoginPage(): void {
    // 场景切换最大超时时间5s
    const MAX_TIMEOUT = 5000;
    const startTime = Date.now();
    
    console.info('[GameLaunchAcceleration] Starting scene switch to login page');
    
    try {
      if (this.gameEngine) {
        this.gameEngine.switchScene('login');
        const elapsed = Date.now() - startTime;
        console.info(`[GameLaunchAcceleration] Scene switch completed in ${elapsed}ms`);
        
        if (elapsed > MAX_TIMEOUT) {
          console.warn('[GameLaunchAcceleration] Scene switch timeout, canceling process cache support');
          this.cancelProcessCacheSupport();
        }
      }
    } catch (error) {
      console.error('[GameLaunchAcceleration] Scene switch failed, canceling process cache support');
      this.cancelProcessCacheSupport();
    }
  }

  // 场景切换失败或超时时调用setSupportedProcessCache(false)，取消游戏对缓存后快速启动的支持
  private cancelProcessCacheSupport(): void {
    try {
      this.context.getApplicationContext().setSupportedProcessCache(false);
      console.info('[GameLaunchAcceleration] Process cache support canceled');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`[GameLaunchAcceleration] Failed to cancel process cache, code: ${businessError.code}, message: ${businessError.message}`);
    }
  }

  private destroyGameEngine(): void {
    console.info('[GameLaunchAcceleration] Destroying game engine');
    
    if (this.gameEngine) {
      try {
        this.gameEngine.destroy();
        this.gameEngine = null;
        console.info('[GameLaunchAcceleration] Game engine destroyed successfully');
      } catch (error) {
        console.error('[GameLaunchAcceleration] Failed to destroy game engine');
      }
    }
  }
}

class GameEngine {
  initialize(): void {
    console.info('[GameEngine] Engine initialized');
  }

  switchScene(sceneName: string): void {
    console.info(`[GameEngine] Switching to scene: ${sceneName}`);
  }

  destroy(): void {
    console.info('[GameEngine] Engine destroyed');
  }
}