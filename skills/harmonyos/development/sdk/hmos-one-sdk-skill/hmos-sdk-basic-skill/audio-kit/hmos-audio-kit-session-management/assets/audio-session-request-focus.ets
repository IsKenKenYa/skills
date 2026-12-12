import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 申请焦点策略模式示例：AudioSession持有焦点，用于多音频流播放的连续性管理
class AudioSessionRequestFocusExample {
  private audioManager: audio.AudioManager;
  private audioSessionManager: audio.AudioSessionManager;

  constructor() {
    this.audioManager = audio.getAudioManager();
    this.audioSessionManager = this.audioManager.getSessionManager();
  }

  async activateSessionWithPauseMode(): Promise<void> {
    try {
      // 在激活AudioSession前调用setAudioSessionScene设置场景
      this.audioSessionManager.setAudioSessionScene(audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA);
      console.info('Audio session scene set to AUDIO_SESSION_SCENE_MEDIA');

      // CONCURRENCY_PAUSE_OTHERS：暂停其他音频，适用于重要提示、电话通话
      let strategy: audio.AudioSessionStrategy = {
        concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_PAUSE_OTHERS
      };

      await this.audioSessionManager.activateAudioSession(strategy);
      console.info('Succeeded in activating audio session with CONCURRENCY_PAUSE_OTHERS mode');

      let isActivated = this.audioSessionManager.isAudioSessionActivated();
      console.info(`Audio session activated status: ${isActivated}`);

      if (isActivated) {
        this.setupStateChangedEventListener();
        console.info('AudioSession holds focus, ready to start multiple audio streams');
      }
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to activate audio session. Code: ${error.code}, message: ${error.message}`);
      this.handleError(error.code);
    }
  }

  private setupStateChangedEventListener(): void {
    let audioSessionStateChangedCallback = 
      (audioSessionStateChangedEvent: audio.AudioSessionStateChangedEvent) => {
      console.info(`AudioSessionStateChangedEvent hint: ${audioSessionStateChangedEvent.stateChangeHint}`);

      switch (audioSessionStateChangedEvent.stateChangeHint) {
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
          console.warn('System paused audio stream, need to switch to pause state');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
          console.info('System resumed AudioSession pause operation');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
          console.error('System stopped audio stream (permanently lost focus)');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_TIME_OUT_STOP:
          console.error('AudioSession stopped due to long time no audio stream playing');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_DUCK:
          // DUCK：系统压低音量播放（默认20%）
          console.info('System ducked all playing audio streams volume to 20%');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_UNDUCK:
          console.info('System unducked all playing audio streams volume to normal');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_MUTE_SUGGESTION:
          console.info('Other app playing non-mix audio, system suggests mute');
          break;
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_UNMUTE_SUGGESTION:
          console.info('Other app non-mix audio ended, system suggests unmute');
          break;
        default:
          console.warn('Unknown state change hint');
          break;
      }
    };

    this.audioSessionManager.on('audioSessionStateChanged', audioSessionStateChangedCallback);
  }

  async deactivateSession(): Promise<void> {
    try {
      this.audioSessionManager.off('audioSessionStateChanged');
      await this.audioSessionManager.deactivateAudioSession();
      console.info('Succeeded in deactivating audio session and releasing focus');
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
        console.error('Parameter verification failed: invalid session scene or concurrency mode');
        break;
      case 6800102:
        console.error('Memory allocation failed: system memory pressure or unreleased instances');
        break;
      case 6800103:
        console.error('Operation not permitted at current state');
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
    console.info('=== AudioSession Request Focus Example ===');

    await this.activateSessionWithPauseMode();

    console.info('AudioSession active and holding focus, performing multiple audio stream operations...');

    await new Promise(resolve => setTimeout(resolve, 5000));

    await this.deactivateSession();

    console.info('=== Example Completed ===');
  }
}

async function main(): Promise<void> {
  let example = new AudioSessionRequestFocusExample();
  await example.runExample();
}

main();
