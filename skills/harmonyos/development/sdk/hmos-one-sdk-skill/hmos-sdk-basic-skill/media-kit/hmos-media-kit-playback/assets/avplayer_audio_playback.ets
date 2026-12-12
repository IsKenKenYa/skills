import { media } from '@kit.MediaKit';
import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fs } from '@kit.CoreFileKit';

@Entry
@Component
struct AVPlayerAudioPlayback {
  @State playerState: string = 'idle';
  @State currentTime: number = 0;
  @State duration: number = 0;
  @State isPlaying: boolean = false;
  @State errorMessage: string = '';
  
  private avPlayer: media.AVPlayer | null = null;
  private context: common.UIAbilityContext | null = null;
  
  aboutToAppear() {
    this.context = getContext(this) as common.UIAbilityContext;
    this.initAVPlayer();
  }
  
  aboutToDisappear() {
    this.releasePlayer();
  }
  
  async initAVPlayer() {
    try {
      this.avPlayer = await media.createAVPlayer();
      this.setupEventListeners();
      console.info('AVPlayer created successfully');
    } catch (error) {
      console.error('Failed to create AVPlayer:', error);
      this.errorMessage = 'Failed to create player';
    }
  }
  
  setupEventListeners() {
    if (!this.avPlayer) return;
    
    // 必要事件：stateChange - 监听状态机切换
    this.avPlayer.on('stateChange', async (state: string, reason: media.StateChangeReason) => {
      this.playerState = state;
      console.info(`State changed to: ${state}, reason: ${reason}`);
      
      if (state === 'error') {
        this.errorMessage = 'Player entered error state';
      }
    });
    
    // 必要事件：error - 监听错误信息
    this.avPlayer.on('error', (error: BusinessError) => {
      this.errorMessage = `Error: ${error.code} - ${error.message}`;
      console.error('Player error:', error);
      
      if (this.avPlayer?.state === 'error') {
        this.handleErrorState();
      }
    });
    
    this.avPlayer.on('durationUpdate', (duration: number) => {
      this.duration = duration;
      console.info(`Duration: ${duration}ms`);
    });
    
    this.avPlayer.on('timeUpdate', (time: number) => {
      this.currentTime = time;
    });
    
    this.avPlayer.on('seekDone', (seekDoneTime: number) => {
      console.info(`Seek completed at: ${seekDoneTime}ms`);
    });
    
    this.avPlayer.on('audioInterrupt', (info: audio.InterruptEvent) => {
      console.info('Audio interrupt:', info);
      if (info.forceType === audio.InterruptForceType.INTERRUPT_FORCE) {
        if (info.hintType === audio.InterruptHint.INTERRUPT_HINT_PAUSE) {
          this.isPlaying = false;
        }
      }
    });
  }
  
  async playLocalFile(fileName: string) {
    try {
      if (!this.avPlayer || !this.context) {
        this.errorMessage = 'Player or context not initialized';
        return;
      }
      
      if (this.avPlayer.state !== 'idle') {
        await this.avPlayer.reset();
      }
      
      const path = `${this.context.filesDir}/${fileName}`;
      const file = await fs.open(path);
      const fdPath = `fd://${file.fd}`;
      
      // fd路径设置，播放期间保持fd打开
      this.avPlayer.url = fdPath;
      
      await this.avPlayer.prepare();
      await this.avPlayer.play();
      
      this.isPlaying = true;
      this.errorMessage = '';
      console.info('Local file playback started');
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Play failed: ${err.message}`;
      console.error('Failed to play local file:', error);
    }
  }
  
  async playNetworkAudio(url: string) {
    try {
      if (!this.avPlayer) {
        this.errorMessage = 'Player not initialized';
        return;
      }
      
      if (this.avPlayer.state !== 'idle') {
        await this.avPlayer.reset();
      }
      
      if (!url.startsWith('http://') && !url.startsWith('https://')) {
        this.errorMessage = 'Invalid URL format';
        return;
      }
      
      // 简单URL设置，AVPlayer进入initialized状态
      this.avPlayer.url = url;
      
      await this.avPlayer.prepare();
      await this.avPlayer.play();
      
      this.isPlaying = true;
      this.errorMessage = '';
      console.info('Network audio playback started');
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Play failed: ${err.message}`;
      console.error('Failed to play network audio:', error);
    }
  }
  
  async pauseAudio() {
    try {
      if (!this.avPlayer || this.avPlayer.state !== 'playing') {
        this.errorMessage = 'Cannot pause in current state';
        return;
      }
      
      await this.avPlayer.pause();
      this.isPlaying = false;
      this.errorMessage = '';
      console.info('Audio paused');
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Pause failed: ${err.message}`;
      console.error('Failed to pause:', error);
    }
  }
  
  async resumeAudio() {
    try {
      if (!this.avPlayer || this.avPlayer.state !== 'paused') {
        this.errorMessage = 'Cannot resume in current state';
        return;
      }
      
      await this.avPlayer.play();
      this.isPlaying = true;
      this.errorMessage = '';
      console.info('Audio resumed');
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Resume failed: ${err.message}`;
      console.error('Failed to resume:', error);
    }
  }
  
  async seekTo(timeMs: number) {
    try {
      if (!this.avPlayer) {
        this.errorMessage = 'Player not initialized';
        return;
      }
      
      const validStates = ['prepared', 'playing', 'paused', 'completed'];
      if (!validStates.includes(this.avPlayer.state)) {
        this.errorMessage = 'Cannot seek in current state';
        return;
      }
      
      if (timeMs < 0 || timeMs > this.duration) {
        this.errorMessage = 'Seek time out of range';
        return;
      }
      
      // 跳转（prepared/playing/paused/completed状态，单位毫秒）
      this.avPlayer.seek(timeMs, media.SeekMode.SEEK_PREV_SYNC);
      this.errorMessage = '';
      console.info(`Seek to ${timeMs}ms`);
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Seek failed: ${err.message}`;
      console.error('Failed to seek:', error);
    }
  }
  
  async stopAudio() {
    try {
      if (!this.avPlayer) {
        this.errorMessage = 'Player not initialized';
        return;
      }
      
      const validStates = ['prepared', 'playing', 'paused', 'completed'];
      if (!validStates.includes(this.avPlayer.state)) {
        this.errorMessage = 'Cannot stop in current state';
        return;
      }
      
      await this.avPlayer.stop();
      this.isPlaying = false;
      this.currentTime = 0;
      this.errorMessage = '';
      console.info('Audio stopped');
      
    } catch (error) {
      const err = error as BusinessError;
      this.errorMessage = `Stop failed: ${err.message}`;
      console.error('Failed to stop:', error);
    }
  }
  
  async handleErrorState() {
    try {
      if (!this.avPlayer) return;

      // error状态下调用reset()处理，回到idle状态
      await this.avPlayer.reset();
      this.isPlaying = false;
      this.currentTime = 0;
      this.errorMessage = 'Player reset after error';
      console.info('Player reset successfully');
      
    } catch (error) {
      console.error('Reset failed, releasing player:', error);
      await this.releasePlayer();
    }
  }
  
  async releasePlayer() {
    try {
      if (this.avPlayer && this.avPlayer.state !== 'released') {
        // 释放：销毁实例，退出时必须调用
        await this.avPlayer.release();
        this.avPlayer = null;
        this.playerState = 'released';
        this.isPlaying = false;
        this.currentTime = 0;
        this.duration = 0;
        console.info('Player released');
      }
    } catch (error) {
      console.error('Failed to release player:', error);
    }
  }
  
  build() {
    Column() {
      Text('AVPlayer Audio Playback Demo')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });
      
      Text(`State: ${this.playerState}`)
        .fontSize(16)
        .margin({ bottom: 10 });
      
      Text(`Current Time: ${this.currentTime}ms`)
        .fontSize(16)
        .margin({ bottom: 10 });
      
      Text(`Duration: ${this.duration}ms`)
        .fontSize(16)
        .margin({ bottom: 10 });
      
      if (this.errorMessage) {
        Text(`Error: ${this.errorMessage}`)
          .fontSize(16)
          .fontColor(Color.Red)
          .margin({ bottom: 10 });
      }
      
      Row() {
        Button('Play Local File')
          .onClick(() => this.playLocalFile('test_audio.mp3'))
          .margin({ right: 10 });
        
        Button('Play Network Audio')
          .onClick(() => this.playNetworkAudio('https://example.com/audio.mp3'))
          .margin({ right: 10 });
      }
      .margin({ bottom: 10 });
      
      Row() {
        Button('Pause')
          .onClick(() => this.pauseAudio())
          .enabled(this.isPlaying)
          .margin({ right: 10 });
        
        Button('Resume')
          .onClick(() => this.resumeAudio())
          .enabled(!this.isPlaying && this.playerState === 'paused')
          .margin({ right: 10 });
        
        Button('Stop')
          .onClick(() => this.stopAudio())
          .margin({ right: 10 });
      }
      .margin({ bottom: 10 });
      
      Row() {
        Button('Seek to 30s')
          .onClick(() => this.seekTo(30000))
          .margin({ right: 10 });
        
        Button('Seek to 60s')
          .onClick(() => this.seekTo(60000))
          .margin({ right: 10 });
      }
      .margin({ bottom: 10 });
      
      Button('Release Player')
        .onClick(() => this.releasePlayer())
        .backgroundColor(Color.Red)
        .margin({ bottom: 20 });
      
      Progress({ value: this.currentTime, total: this.duration, type: ProgressType.Linear })
        .width('80%')
        .margin({ bottom: 20 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}