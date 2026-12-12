import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 音频会话事件处理示例：监听音频会话停用事件和状态变更事件，根据原因/提示处理焦点抢占、超时、暂停、恢复、停止、躲避、静音建议等场景
class AudioSessionEventHandlerExample {
  private audioManager: audio.AudioManager;
  private audioSessionManager: audio.AudioSessionManager;
  private sessionDeactivatedCallback: (event: audio.AudioSessionDeactivatedEvent) => void;
  private sessionStateChangedCallback: (event: audio.AudioSessionStateChangedEvent) => void;

  constructor() {
    // 获取音频管理器
    this.audioManager = audio.getAudioManager();
    // 获取音频会话管理器实例
    this.audioSessionManager = this.audioManager.getSessionManager();
    this.setupCallbacks();
  }

  private setupCallbacks(): void {
    // 监听音频会话停用事件，根据原因（LOWER_PRIORITY/TIMEOUT）处理
    this.sessionDeactivatedCallback = 
      (audioSessionDeactivatedEvent: audio.AudioSessionDeactivatedEvent) => {
      console.info('=== AudioSession Deactivated Event ===');
      console.info(`Reason: ${audioSessionDeactivatedEvent.reason}`);

      // 应用焦点被抢占，可等待焦点恢复或提示用户
      if (audioSessionDeactivatedEvent.reason === audio.AudioSessionDeactivatedReason.DEACTIVATED_LOWER_PRIORITY) {
        console.warn('Focus was preempted by higher priority application');
        this.handleFocusPreemption();
      } else if (audioSessionDeactivatedEvent.reason === audio.AudioSessionDeactivatedReason.DEACTIVATED_TIMEOUT) {
        // 应用停流后超时，重新激活音频会话即可
        console.warn('AudioSession timeout due to no audio stream running');
        this.handleTimeoutDeactivation();
      }
    };

    // 监听音频会话状态变更事件，处理PAUSE/RESUME/STOP/DUCK等提示
    this.sessionStateChangedCallback = 
      (audioSessionStateChangedEvent: audio.AudioSessionStateChangedEvent) => {
      console.info('=== AudioSession State Changed Event ===');
      console.info(`State Change Hint: ${audioSessionStateChangedEvent.stateChangeHint}`);

      switch (audioSessionStateChangedEvent.stateChangeHint) {
        // 音频会话暂停，应用需暂停播放，等待RESUME
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
          this.handlePauseHint();
          break;
        // 音频会话恢复，应用可恢复播放
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
          this.handleResumeHint();
          break;
        // 音频会话停止，应用需停止播放，永久失去焦点
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
          this.handleStopHint();
          break;
        // 超时停止，需用户主动触发恢复
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_TIME_OUT_STOP:
          this.handleTimeoutStopHint();
          break;
        // 躲避开始，降低音量播放（默认20%）
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_DUCK:
          this.handleDuckHint();
          break;
        // 躲避结束，恢复音量播放
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_UNDUCK:
          this.handleUnduckHint();
          break;
        // 静音建议，可选择静音或继续混音（API 23+）
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_MUTE_SUGGESTION:
          this.handleMuteSuggestionHint();
          break;
        // 取消静音建议，可选择取消静音（API 23+）
        case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_UNMUTE_SUGGESTION:
          this.handleUnmuteSuggestionHint();
          break;
        default:
          console.warn('Unknown state change hint');
          break;
      }
    };
  }

  private handleFocusPreemption(): void {
    console.info('Handling focus preemption: releasing audio resources');
    console.info('Strategy: wait for user action or RESUME event to reactivate');
  }

  private handleTimeoutDeactivation(): void {
    console.info('Handling timeout deactivation: AudioSession auto-stopped');
    console.info('Strategy: can reactivate AudioSession if needed');
  }

  private handlePauseHint(): void {
    console.info('Handling PAUSE hint: temporarily lost focus');
    console.warn('Action: switch to pause state, wait for RESUME event');
  }

  private handleResumeHint(): void {
    console.info('Handling RESUME hint: focus available again');
    console.info('Action: reactivate AudioSession and resume audio playback');
  }

  private handleStopHint(): void {
    console.error('Handling STOP hint: permanently lost focus');
    console.warn('Action: switch to stop state, need user action to resume');
  }

  private handleTimeoutStopHint(): void {
    console.error('Handling TIME_OUT_STOP hint: no audio stream for long time');
    console.warn('Action: AudioSession permanently stopped, need user action');
  }

  private handleDuckHint(): void {
    console.info('Handling DUCK hint: volume reduced to 20%');
    console.info('Action: continue playback with reduced volume');
  }

  private handleUnduckHint(): void {
    console.info('Handling UNDUCK hint: volume restored to normal');
    console.info('Action: continue playback with normal volume');
  }

  private handleMuteSuggestionHint(): void {
    console.info('Handling MUTE_SUGGESTION hint: other app playing non-mix audio');
    console.info('Action: app can choose to mute or continue playing with other app');
  }

  private handleUnmuteSuggestionHint(): void {
    console.info('Handling UNMUTE_SUGGESTION hint: other app non-mix audio ended');
    console.info('Action: app can choose to unmute or keep current state');
  }

  // 注册音频会话停用事件监听
  registerDeactivatedEventListener(): void {
    console.info('Registering audioSessionDeactivated event listener');
    this.audioSessionManager.on('audioSessionDeactivated', this.sessionDeactivatedCallback);
  }

  // 注册音频会话状态变更事件监听
  registerStateChangedEventListener(): void {
    console.info('Registering audioSessionStateChanged event listener');
    this.audioSessionManager.on('audioSessionStateChanged', this.sessionStateChangedCallback);
  }

  // 注销音频会话停用事件监听（off不传回调，注销该类型全部监听）
  unregisterDeactivatedEventListener(): void {
    console.info('Unregistering audioSessionDeactivated event listener');
    this.audioSessionManager.off('audioSessionDeactivated');
  }

  // 注销音频会话状态变更事件监听
  unregisterStateChangedEventListener(): void {
    console.info('Unregistering audioSessionStateChanged event listener');
    this.audioSessionManager.off('audioSessionStateChanged');
  }

  // 激活音频会话，指定音频并发模式（必须在音频流启动前激活，否则自定义焦点策略不生效）
  async activateSession(): Promise<void> {
    try {
      // 设置音频会话场景（MEDIA/GAME/VOICE_COMMUNICATION），需在激活前设置
      this.audioSessionManager.setAudioSessionScene(audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA);

      // 音频会话策略：并发模式为与其他音频混音，适用于游戏、背景音乐
      let strategy: audio.AudioSessionStrategy = {
        concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS
      };

      // 激活音频会话
      await this.audioSessionManager.activateAudioSession(strategy);
      console.info('AudioSession activated successfully');

      // 查询音频会话激活状态
      let isActivated = this.audioSessionManager.isAudioSessionActivated();
      console.info(`Activation status: ${isActivated}`);
    } catch (err) {
      // catch块中用BusinessError转换后取code/message
      let error = err as BusinessError;
      console.error(`Activation failed: Code ${error.code}, ${error.message}`);
    }
  }

  // 停用音频会话释放焦点（业务结束后主动停用，避免超时）
  async deactivateSession(): Promise<void> {
    try {
      await this.audioSessionManager.deactivateAudioSession();
      console.info('AudioSession deactivated successfully');
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Deactivation failed: Code ${error.code}, ${error.message}`);
    }
  }

  // 运行示例：获取管理器 -> 注册回调 -> 激活会话 -> 模拟音频操作 -> 注销回调 -> 停用会话
  async runExample(): Promise<void> {
    console.info('=== AudioSession Event Handler Example ===');

    this.registerDeactivatedEventListener();
    this.registerStateChangedEventListener();

    await this.activateSession();

    console.info('AudioSession active, simulating audio operations...');

    await new Promise(resolve => setTimeout(resolve, 4000));

    this.unregisterDeactivatedEventListener();
    this.unregisterStateChangedEventListener();

    await this.deactivateSession();

    console.info('=== Example Completed ===');
  }
}

async function main(): Promise<void> {
  let example = new AudioSessionEventHandlerExample();
  await example.runExample();
}

main();
