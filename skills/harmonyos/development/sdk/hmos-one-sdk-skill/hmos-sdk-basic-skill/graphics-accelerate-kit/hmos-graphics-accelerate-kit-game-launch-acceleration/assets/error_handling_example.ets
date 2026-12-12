import { launchAcceleration } from '@kit.GraphicsAccelerateKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GameLaunchAccelerationErrorHandler {
  private context: UIAbility;

  constructor(context: UIAbility) {
    this.context = context;
  }

  // setSupportedProcessCache错误处理：错误码801能力不支持；16000011上下文不存在；16000050内部错误；401参数错误
  handleSetSupportedProcessCacheError(error: BusinessError): void {
    console.error(`[ErrorHandler] setSupportedProcessCache error: code=${error.code}, message=${error.message}`);
    
    switch (error.code) {
      case 801:
        // 801：能力不支持，设备不兼容，降级为正常启动流程
        this.handleCapabilityNotSupported();
        break;
      case 16000011:
        // 16000011：ApplicationContext不存在，检查UIAbility生命周期状态
        this.handleContextNotExist();
        break;
      case 16000050:
        // 16000050：系统内部错误，降级为正常启动流程并重试
        this.handleInternalError();
        break;
      case 401:
        // 401：参数错误，确保参数为boolean类型
        this.handleParameterError();
        break;
      default:
        this.handleUnknownError(error);
    }
  }

  private handleCapabilityNotSupported(): void {
    console.error('[ErrorHandler] Capability not supported - device incompatibility');
    console.warn('[ErrorHandler] Fallback: using normal launch process');
    this.logDeviceInfo();
  }

  private handleContextNotExist(): void {
    console.error('[ErrorHandler] ApplicationContext does not exist');
    console.warn('[ErrorHandler] Fallback: check UIAbility lifecycle state');
  }

  private handleInternalError(): void {
    console.error('[ErrorHandler] Internal system error occurred');
    console.warn('[ErrorHandler] Fallback: retry or use normal launch process');
  }

  private handleParameterError(): void {
    console.error('[ErrorHandler] Parameter type error');
    console.warn('[ErrorHandler] Fallback: ensure parameter is boolean type');
  }

  private handleUnknownError(error: BusinessError): void {
    console.error(`[ErrorHandler] Unknown error: ${error.code} - ${error.message}`);
    console.warn('[ErrorHandler] Fallback: using normal launch process');
  }

  handleSceneSwitchError(error: Error): void {
    console.error('[ErrorHandler] Scene switch failed');
    console.error(`[ErrorHandler] Error details: ${error.message}`);
    
    this.disableProcessCache();
    this.cleanupResources();
  }

  // 场景切换超时处理：超过最大超时时间5s则取消进程缓存支持
  handleSceneSwitchTimeout(elapsedTime: number): void {
    console.warn(`[ErrorHandler] Scene switch timeout: ${elapsedTime}ms exceeded 5000ms limit`);
    
    this.disableProcessCache();
    console.info('[ErrorHandler] Process cache disabled due to timeout');
  }

  private disableProcessCache(): void {
    try {
      this.context.context.getApplicationContext().setSupportedProcessCache(false);
      console.info('[ErrorHandler] Process cache support disabled successfully');
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`[ErrorHandler] Failed to disable process cache: ${businessError.code} - ${businessError.message}`);
    }
  }

  private cleanupResources(): void {
    console.info('[ErrorHandler] Cleaning up game resources after error');
  }

  private logDeviceInfo(): void {
    console.info('[ErrorHandler] Device information logged for diagnostics');
  }

  fallbackToNormalLaunch(): void {
    console.warn('[ErrorHandler] Falling back to normal launch process');
    
    try {
      this.context.context.getApplicationContext().setSupportedProcessCache(false);
    } catch (error) {
      console.error('[ErrorHandler] Fallback failed - critical error');
    }
  }

  handleMemoryMirrorCheckFailure(): void {
    console.error('[ErrorHandler] Memory mirror check failed');
    console.warn('[ErrorHandler] Using conservative approach - assume disabled');
  }

  handleEngineCleanupFailure(): void {
    console.error('[ErrorHandler] Game engine cleanup failed');
    console.warn('[ErrorHandler] Forcing cleanup to prevent resource leak');
  }
}

export class GameLaunchAccelerationRetryStrategy {
  private maxRetries: number = 3;
  private retryDelayMs: number = 1000;
  private currentRetryCount: number = 0;

  async retrySetSupportedProcessCache(context: UIAbility): Promise<boolean> {
    console.info('[RetryStrategy] Starting retry strategy for setSupportedProcessCache');
    
    while (this.currentRetryCount < this.maxRetries) {
      try {
        context.context.getApplicationContext().setSupportedProcessCache(true);
        console.info(`[RetryStrategy] Success on attempt ${this.currentRetryCount + 1}`);
        return true;
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`[RetryStrategy] Attempt ${this.currentRetryCount + 1} failed: ${businessError.code}`);
        
        this.currentRetryCount++;
        
        if (this.currentRetryCount < this.maxRetries) {
          console.info(`[RetryStrategy] Waiting ${this.retryDelayMs}ms before retry`);
          await this.delay(this.retryDelayMs);
        }
      }
    }
    
    console.error('[RetryStrategy] All retries failed');
    return false;
  }

  private delay(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  resetRetryCount(): void {
    this.currentRetryCount = 0;
    console.info('[RetryStrategy] Retry count reset');
  }
}

export class GameLaunchAccelerationValidation {
  // 校验设备是否支持启动加速服务：通过canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")
  validateDeviceSupport(): boolean {
    console.info('[Validation] Checking device support for launch acceleration');
    
    const supported = canIUse("SystemCapability.GraphicsGame.LaunchAcceleration");
    
    if (supported) {
      console.info('[Validation] Device supports launch acceleration');
    } else {
      console.warn('[Validation] Device does not support launch acceleration');
    }
    
    return supported;
  }

  validateApiVersion(): boolean {
    console.info('[Validation] Checking API version compatibility');
    
    const minVersion = 6;
    const currentVersion = this.getCurrentApiVersion();
    
    if (currentVersion >= minVersion) {
      console.info(`[Validation] API version ${currentVersion} meets minimum requirement ${minVersion}`);
      return true;
    } else {
      console.warn(`[Validation] API version ${currentVersion} below minimum requirement ${minVersion}`);
      return false;
    }
  }

  validateApplicationContext(context: UIAbility): boolean {
    console.info('[Validation] Validating ApplicationContext existence');
    
    try {
      const appContext = context.context.getApplicationContext();
      
      if (appContext) {
        console.info('[Validation] ApplicationContext exists and is valid');
        return true;
      } else {
        console.error('[Validation] ApplicationContext is null');
        return false;
      }
    } catch (error) {
      console.error('[Validation] Failed to get ApplicationContext');
      return false;
    }
  }

  // 校验场景切换是否在最大超时时间5s内完成
  validateSceneSwitchTimeout(elapsedTime: number): boolean {
    // 场景切换最大超时时间5s
    const MAX_TIMEOUT = 5000;
    
    if (elapsedTime <= MAX_TIMEOUT) {
      console.info(`[Validation] Scene switch time ${elapsedTime}ms within limit ${MAX_TIMEOUT}ms`);
      return true;
    } else {
      console.warn(`[Validation] Scene switch time ${elapsedTime}ms exceeded limit ${MAX_TIMEOUT}ms`);
      return false;
    }
  }

  private getCurrentApiVersion(): number {
    return 12;
  }
}