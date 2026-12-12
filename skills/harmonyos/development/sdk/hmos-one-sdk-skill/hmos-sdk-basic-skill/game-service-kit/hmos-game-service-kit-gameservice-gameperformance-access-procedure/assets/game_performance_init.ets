import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class GamePerformanceInit {
  private isInitialized: boolean = false;

  // 初始化游戏场景感知模块，init接口是调用其他接口的前提，使用Promise异步回调
  async init(): Promise<void> {
    // 游戏包信息，messageType为0标识游戏包体消息
    let gamePackageInfo: gamePerformance.GamePackageInfo = {
      messageType: 0,
      bundleName: 'com.example.demo',
      appVersion: '1.0.0'
    };

    try {
      await gamePerformance.init(gamePackageInfo);
      this.isInitialized = true;
      hilog.info(0x0001, 'GamePerformanceInit', 'Succeeded in initializing.');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0001, 'GamePerformanceInit', `Failed to initialize. Code: ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  getInitializationStatus(): boolean {
    return this.isInitialized;
  }
}