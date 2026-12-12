import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';

class AudioSessionManagerHelper {
  private audioSessionManager: audio.AudioSessionManager | null = null;
  private audioSessionStateChangedCallback: (event: audio.AudioSessionStateChangedEvent) => void | null = null;
  private audioSessionDeactivatedCallback: (event: audio.AudioSessionDeactivatedEvent) => void | null = null;

  init(): void {
    let audioManager = audio.getAudioManager();
    this.audioSessionManager = audioManager.getSessionManager();
    console.info('AudioSessionManager initialized.');
  }

  activateWithScene(
    scene: audio.AudioSessionScene,
    concurrencyMode: audio.AudioConcurrencyMode
  ): Promise<void> {
    if (!this.audioSessionManager) {
      this.init();
    }

    // 在激活AudioSession前调用setAudioSessionScene设置场景，激活后修改需重新激活才生效
    this.audioSessionManager!.setAudioSessionScene(scene);

    let strategy: audio.AudioSessionStrategy = {
      concurrencyMode: concurrencyMode
    };

    return this.audioSessionManager!.activateAudioSession(strategy);
  }

  activate(concurrencyMode: audio.AudioConcurrencyMode): Promise<void> {
    if (!this.audioSessionManager) {
      this.init();
    }

    let strategy: audio.AudioSessionStrategy = {
      concurrencyMode: concurrencyMode
    };

    return this.audioSessionManager!.activateAudioSession(strategy);
  }

  deactivate(): Promise<void> {
    if (!this.audioSessionManager) {
      return Promise.reject(new Error('AudioSessionManager not initialized'));
    }
    return this.audioSessionManager!.deactivateAudioSession();
  }

  isActivated(): boolean {
    if (!this.audioSessionManager) {
      return false;
    }
    return this.audioSessionManager!.isAudioSessionActivated();
  }

  registerStateChangedCallback(callback: (event: audio.AudioSessionStateChangedEvent) => void): void {
    if (!this.audioSessionManager) {
      this.init();
    }
    this.audioSessionStateChangedCallback = callback;
    this.audioSessionManager!.on('audioSessionStateChanged', callback);
  }

  registerDeactivatedCallback(callback: (event: audio.AudioSessionDeactivatedEvent) => void): void {
    if (!this.audioSessionManager) {
      this.init();
    }
    this.audioSessionDeactivatedCallback = callback;
    this.audioSessionManager!.on('audioSessionDeactivated', callback);
  }

  unregisterStateChangedCallback(): void {
    if (this.audioSessionManager && this.audioSessionStateChangedCallback) {
      this.audioSessionManager.off('audioSessionStateChanged', this.audioSessionStateChangedCallback);
    }
  }

  unregisterDeactivatedCallback(): void {
    if (this.audioSessionManager && this.audioSessionDeactivatedCallback) {
      this.audioSessionManager.off('audioSessionDeactivated', this.audioSessionDeactivatedCallback);
    }
  }

  enableMuteSuggestion(enable: boolean): void {
    if (!this.audioSessionManager) {
      this.init();
    }
    this.audioSessionManager!.enableMuteSuggestionWhenMixWithOthers(enable);
  }

  setBehavior(behavior: audio.AudioSessionBehaviorFlags): void {
    if (!this.audioSessionManager) {
      this.init();
    }
    // 设置音频会话行为参数后需重新激活AudioSession才能生效
    this.audioSessionManager!.setAudioSessionBehavior(behavior);
  }
}

async function demoUsage(): Promise<void> {
  let helper = new AudioSessionManagerHelper();
  helper.init();

  helper.registerStateChangedCallback((event: audio.AudioSessionStateChangedEvent) => {
    console.info(`State changed: ${event.stateChangeHint}`);
  });

  helper.registerDeactivatedCallback((event: audio.AudioSessionDeactivatedEvent) => {
    console.info(`Deactivated: ${event.reason}`);
    if (event.reason === audio.AudioSessionDeactivatedReason.DEACTIVATED_TIMEOUT) {
      console.info('Session timed out, can reactivate if needed.');
    }
  });

  try {
    await helper.activateWithScene(
      audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA,
      audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS
    );
    console.info('Audio session activated with scene.');

    let activated = helper.isActivated();
    console.info(`Is activated: ${activated}`);

    await helper.deactivate();
    console.info('Audio session deactivated.');
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Error: ${error.code}, ${error.message}`);
  }

  helper.unregisterStateChangedCallback();
  helper.unregisterDeactivatedCallback();
}

export { AudioSessionManagerHelper, demoUsage };
