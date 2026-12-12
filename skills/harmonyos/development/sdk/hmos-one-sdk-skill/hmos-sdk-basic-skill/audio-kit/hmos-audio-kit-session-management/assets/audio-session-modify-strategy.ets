import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 修改焦点策略模式示例：AudioSession不持有焦点，仅修改应用内音频流的焦点策略
class AudioSessionModifyStrategyExample {
  private audioManager: audio.AudioManager;
  private audioSessionManager: audio.AudioSessionManager;

  constructor() {
    this.audioManager = audio.getAudioManager();
    this.audioSessionManager = this.audioManager.getSessionManager();
  }

  async activateSessionWithMixMode(): Promise<void> {
    try {
      // CONCURRENCY_MIX_WITH_OTHERS：与其他音频混音，适用于游戏、背景音乐
      let strategy: audio.AudioSessionStrategy = {
        concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS
      };

      // 必须在音频流启动前激活AudioSession，否则自定义焦点策略不生效
      await this.audioSessionManager.activateAudioSession(strategy);
      console.info('Succeeded in activating audio session with CONCURRENCY_MIX_WITH_OTHERS mode');

      let isActivated = this.audioSessionManager.isAudioSessionActivated();
      console.info(`Audio session activated status: ${isActivated}`);

      if (isActivated) {
        this.setupDeactivatedEventListener();
        console.info('Audio session activated, ready to start audio playback/recording');
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to activate audio session. Code: ${error.code}, message: ${error.message}`);
      this.handleError(error.code);
    }
  }

  private setupDeactivatedEventListener(): void {
    this.audioSessionManager.on('audioSessionDeactivated', 
      (audioSessionDeactivatedEvent: audio.AudioSessionDeactivatedEvent) => {
      console.info(`AudioSessionDeactivatedEvent: ${JSON.stringify(audioSessionDeactivatedEvent)}`);

      switch (audioSessionDeactivatedEvent.reason) {
        case audio.AudioSessionDeactivatedReason.DEACTIVATED_LOWER_PRIORITY:
          console.warn('Focus was taken by higher priority app, consider releasing resources');
          break;
        case audio.AudioSessionDeactivatedReason.DEACTIVATED_TIMEOUT:
          console.warn('AudioSession timeout deactivated due to no audio stream running');
          break;
        default:
          console.warn('AudioSession deactivated for unknown reason');
          break;
      }
    });
  }

  async deactivateSession(): Promise<void> {
    try {
      this.audioSessionManager.off('audioSessionDeactivated');
      await this.audioSessionManager.deactivateAudioSession();
      console.info('Succeeded in deactivating audio session');
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to deactivate audio session. Code: ${error.code}, message: ${error.message}`);
    }
  }

  private handleError(errorCode: number): void {
    switch (errorCode) {
      case 401:
        console.error('Parameter error: mandatory parameters unspecified or incorrect parameter types');
        break;
      case 6800101:
        console.error('Parameter verification failed: invalid concurrency mode value');
        break;
      case 6800102:
        console.error('Memory allocation failed: system memory pressure or unreleased instances');
        break;
      case 6800301:
        console.error('System error: audio service error or cross-process call exception');
        break;
      default:
        console.error(`Unknown error code: ${errorCode}`);
        break;
    }
  }

  async runExample(): Promise<void> {
    console.info('=== AudioSession Modify Strategy Example ===');

    await this.activateSessionWithMixMode();

    console.info('Audio session active, performing audio operations...');

    await new Promise(resolve => setTimeout(resolve, 3000));

    await this.deactivateSession();

    console.info('=== Example Completed ===');
  }
}

async function main(): Promise<void> {
  let example = new AudioSessionModifyStrategyExample();
  await example.runExample();
}

main();
