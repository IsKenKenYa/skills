// 超级隐私模式状态查询与订阅管理器（API 6.0.2(22)+）。
// 提供单例模式管理超级隐私模式状态查询（getSuperPrivacyMode）和状态改变事件订阅（on/off superPrivacyModeChange）。
// 需设备支持超级隐私模式选项（设置 > 隐私和安全 > 超级隐私模式），系统能力 SystemCapability.Security.SecurityPrivacyServer。
import { superPrivacyMode } from '@kit.DeviceSecurityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'SuperPrivacyModeManager';

// 超级隐私模式状态枚举：OFF(0)关闭，ON_WHEN_FOLDED(1)仅折叠保护（展开时不生效，折叠时生效），ALWAYS_ON(2)始终保护
export enum SuperPrivacyModeStatus {
  OFF = 0,
  ON_WHEN_FOLDED = 1,
  ALWAYS_ON = 2,
  UNKNOWN = -1
}

export class SuperPrivacyModeManager {
  private static instance: SuperPrivacyModeManager;
  private currentMode: SuperPrivacyModeStatus = SuperPrivacyModeStatus.UNKNOWN;
  private isListening: boolean = false;
  private modeChangeCallbacks: Array<(mode: SuperPrivacyModeStatus) => void> = [];

  private constructor() {
    hilog.info(DOMAIN, TAG, 'SuperPrivacyModeManager initialized');
  }

  public static getInstance(): SuperPrivacyModeManager {
    if (!SuperPrivacyModeManager.instance) {
      SuperPrivacyModeManager.instance = new SuperPrivacyModeManager();
    }
    return SuperPrivacyModeManager.instance;
  }

  public async initialize(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Initializing SuperPrivacyModeManager...');
    
    try {
      this.currentMode = await this.queryMode();
      hilog.info(DOMAIN, TAG, `Initial mode: ${this.currentMode}`);
      
      this.startListening();
      
      hilog.info(DOMAIN, TAG, 'SuperPrivacyModeManager initialized successfully');
    } catch (error: any) {
      hilog.error(DOMAIN, TAG, `Failed to initialize: ${error?.message}`);
      throw error;
    }
  }

  // 查询当前超级隐私模式状态，调用 superPrivacyMode.getSuperPrivacyMode()，异步返回 Promise<SuperPrivacyMode>
  public async queryMode(): Promise<SuperPrivacyModeStatus> {
    try {
      const mode = await superPrivacyMode.getSuperPrivacyMode();
      this.currentMode = this.convertMode(mode);
      hilog.info(DOMAIN, TAG, `Queried mode: ${this.currentMode}`);
      return this.currentMode;
    } catch (error: any) {
      this.handleQueryError(error);
      throw error;
    }
  }

  public getCurrentMode(): SuperPrivacyModeStatus {
    return this.currentMode;
  }

  public isModeOff(): boolean {
    return this.currentMode === SuperPrivacyModeStatus.OFF;
  }

  public isModeOn(): boolean {
    return this.currentMode === SuperPrivacyModeStatus.ON_WHEN_FOLDED || 
           this.currentMode === SuperPrivacyModeStatus.ALWAYS_ON;
  }

  public isAlwaysOn(): boolean {
    return this.currentMode === SuperPrivacyModeStatus.ALWAYS_ON;
  }

  public registerModeChangeCallback(callback: (mode: SuperPrivacyModeStatus) => void): void {
    this.modeChangeCallbacks.push(callback);
    hilog.info(DOMAIN, TAG, 'Registered mode change callback');
  }

  public unregisterModeChangeCallback(callback: (mode: SuperPrivacyModeStatus) => void): void {
    const index = this.modeChangeCallbacks.indexOf(callback);
    if (index !== -1) {
      this.modeChangeCallbacks.splice(index, 1);
      hilog.info(DOMAIN, TAG, 'Unregistered mode change callback');
    }
  }

  public cleanup(): void {
    if (this.isListening) {
      this.stopListening();
    }
    this.modeChangeCallbacks = [];
    hilog.info(DOMAIN, TAG, 'SuperPrivacyModeManager cleaned up');
  }

  // 订阅超级隐私模式状态改变事件，调用 superPrivacyMode.on('superPrivacyModeChange', callback)
  private startListening(): void {
    if (this.isListening) {
      hilog.warn(DOMAIN, TAG, 'Already listening to mode changes');
      return;
    }

    const callback = (mode: superPrivacyMode.SuperPrivacyMode): void => {
      const status = this.convertMode(mode);
      this.currentMode = status;
      hilog.info(DOMAIN, TAG, `Mode changed to: ${status}`);
      this.notifyModeChange(status);
    };

    try {
      superPrivacyMode.on('superPrivacyModeChange', callback);
      this.isListening = true;
      hilog.info(DOMAIN, TAG, 'Started listening to mode changes');
    } catch (error: any) {
      hilog.error(DOMAIN, TAG, `Failed to start listening: ${error?.message}`);
    }
  }

  // 取消订阅超级隐私模式状态改变事件，调用 superPrivacyMode.off('superPrivacyModeChange')
  private stopListening(): void {
    if (!this.isListening) {
      return;
    }

    try {
      superPrivacyMode.off('superPrivacyModeChange');
      this.isListening = false;
      hilog.info(DOMAIN, TAG, 'Stopped listening to mode changes');
    } catch (error: any) {
      hilog.error(DOMAIN, TAG, `Failed to stop listening: ${error?.message}`);
    }
  }

  private convertMode(mode: superPrivacyMode.SuperPrivacyMode): SuperPrivacyModeStatus {
    switch (mode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        return SuperPrivacyModeStatus.OFF;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        return SuperPrivacyModeStatus.ON_WHEN_FOLDED;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        return SuperPrivacyModeStatus.ALWAYS_ON;
      default:
        return SuperPrivacyModeStatus.UNKNOWN;
    }
  }

  private notifyModeChange(mode: SuperPrivacyModeStatus): void {
    this.modeChangeCallbacks.forEach(callback => {
      try {
        callback(mode);
      } catch (error: any) {
        hilog.error(DOMAIN, TAG, `Error in mode change callback: ${error?.message}`);
      }
    });
  }

  // 查询错误处理：1006200001 通用错误；1006200002 内部错误（建议重试）；1006200005 设备不支持超级隐私模式
  private handleQueryError(error: any): void {
    if (!error || !error.code) {
      hilog.error(DOMAIN, TAG, 'Unknown query error');
      return;
    }

    switch (error.code) {
      case 1006200001:
        hilog.error(DOMAIN, TAG, 'General error during query');
        break;
      case 1006200002:
        hilog.error(DOMAIN, TAG, 'Internal error during query');
        break;
      case 1006200005:
        hilog.warn(DOMAIN, TAG, 'Device does not support SuperPrivacy mode');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unexpected query error: ${error.code}`);
    }
  }
}

export async function demonstrateFullUsage(): Promise<void> {
  const manager = SuperPrivacyModeManager.getInstance();
  
  try {
    await manager.initialize();
    
    const currentMode = manager.getCurrentMode();
    hilog.info(DOMAIN, TAG, `Current mode: ${currentMode}`);
    
    manager.registerModeChangeCallback((mode: SuperPrivacyModeStatus) => {
      hilog.info(DOMAIN, TAG, `Mode changed callback triggered: ${mode}`);
      
      if (mode === SuperPrivacyModeStatus.ALWAYS_ON) {
        hilog.info(DOMAIN, TAG, 'Disabling sensitive features...');
      } else if (mode === SuperPrivacyModeStatus.OFF) {
        hilog.info(DOMAIN, TAG, 'Resuming normal operations...');
      }
    });
    
    hilog.info(DOMAIN, TAG, `Is mode off: ${manager.isModeOff()}`);
    hilog.info(DOMAIN, TAG, `Is mode on: ${manager.isModeOn()}`);
    hilog.info(DOMAIN, TAG, `Is always on: ${manager.isAlwaysOn()}`);
    
  } catch (error: any) {
    hilog.error(DOMAIN, TAG, `Demo failed: ${error?.message}`);
  }
}