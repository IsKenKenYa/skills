import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { XComponentController, XComponentType } from '@kit.ArkUI';

@Entry
@Component
struct VideoPlayerExample {
  private avPlayer: media.AVPlayer | null = null;
  private xcomponentController: XComponentController = new XComponentController();
  private surfaceId: string = '';
  private context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
  
  @State currentTime: number = 0;
  @State duration: number = 0;
  @State isPlaying: boolean = false;
  @State videoWidth: number = 0;
  @State videoHeight: number = 0;
  @State playerState: string = 'idle';

  async aboutToAppear() {
    await this.initializePlayer();
  }

  aboutToDisappear() {
    this.releasePlayer();
  }

  async initializePlayer() {
    try {
      this.avPlayer = await media.createAVPlayer();
      this.setupListeners();
      console.info('AVPlayer created successfully');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Failed to create AVPlayer: ${e.message}`);
    }
  }

  setupListeners() {
    if (!this.avPlayer) return;

    // 必要事件：stateChange - 监听状态机切换
    this.avPlayer.on('stateChange', async (state: string, reason: media.StateChangeReason) => {
      this.playerState = state;
      console.info(`State: ${state}, Reason: ${reason}`);
      
      switch (state) {
        case 'initialized':
          this.setSurfaceId();
          break;
        case 'prepared':
          this.duration = this.avPlayer?.duration || 0;
          this.videoWidth = this.avPlayer?.width || 0;
          this.videoHeight = this.avPlayer?.height || 0;
          break;
        case 'playing':
          this.isPlaying = true;
          break;
        case 'paused':
        case 'completed':
          this.isPlaying = false;
          break;
        case 'error':
          await this.handlePlayerError();
          break;
      }
    });

    // 必要事件：error - 监听错误信息
    this.avPlayer.on('error', (error: BusinessError) => {
      console.error(`Error: ${error.code} - ${error.message}`);
    });

    this.avPlayer.on('timeUpdate', (time: number) => {
      this.currentTime = time;
    });

    this.avPlayer.on('durationUpdate', (duration: number) => {
      this.duration = duration;
    });

    this.avPlayer.on('videoSizeChange', (width: number, height: number) => {
      this.videoWidth = width;
      this.videoHeight = height;
    });

    this.avPlayer.on('startRenderFrame', () => {
      console.info('First frame rendered');
    });

    this.avPlayer.on('audioInterrupt', (info: audio.InterruptEvent) => {
      console.info(`Audio interrupt: ${info.eventType}`);
      if (info.eventType === audio.InterruptEventType.INTERRUPT_TYPE_BEGIN) {
        this.pauseVideo();
      }
    });
  }

  setSurfaceId() {
    if (!this.avPlayer || this.surfaceId === '') return;
    this.avPlayer.surfaceId = this.surfaceId;
    console.info(`SurfaceId set: ${this.surfaceId}`);
  }

  async loadVideo(url: string) {
    if (!this.avPlayer || this.avPlayer.state !== 'idle') {
      console.error('Player not in idle state');
      return;
    }

    // 简单URL设置，AVPlayer进入initialized状态
    this.avPlayer.url = url;
    console.info(`Resource set: ${url}`);

    try {
      await this.avPlayer.prepare();
      console.info('Player prepared');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Prepare failed: ${e.message}`);
    }
  }

  async loadLocalVideo(fileName: string) {
    if (!this.avPlayer || this.avPlayer.state !== 'idle') {
      console.error('Player not in idle state');
      return;
    }

    try {
      // Raw资源（文件描述符）
      let fileDescriptor = await this.context.resourceManager.getRawFd(fileName);
      this.avPlayer.fdSrc = fileDescriptor;
      console.info(`Local resource set: ${fileName}`);

      await this.avPlayer.prepare();
      console.info('Player prepared');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Load local video failed: ${e.message}`);
    }
  }

  async playVideo() {
    if (!this.avPlayer) return;
    
    if (this.avPlayer.state !== 'prepared' && 
        this.avPlayer.state !== 'paused' && 
        this.avPlayer.state !== 'completed') {
      console.error(`Cannot play in state: ${this.avPlayer.state}`);
      return;
    }

    try {
      await this.avPlayer.play();
      console.info('Playing');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Play failed: ${e.message}`);
    }
  }

  async pauseVideo() {
    if (!this.avPlayer || this.avPlayer.state !== 'playing') {
      console.error('Player not in playing state');
      return;
    }

    try {
      await this.avPlayer.pause();
      console.info('Paused');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Pause failed: ${e.message}`);
    }
  }

  async seekVideo(timeMs: number) {
    if (!this.avPlayer) return;

    if (timeMs < 0 || timeMs > this.duration) {
      console.error('Invalid seek time');
      return;
    }

    this.avPlayer.seek(timeMs, media.SeekMode.SEEK_PREV_SYNC);
    console.info(`Seeking to: ${timeMs}ms`);
  }

  async stopVideo() {
    if (!this.avPlayer) return;
    
    if (this.avPlayer.state !== 'prepared' && 
        this.avPlayer.state !== 'playing' && 
        this.avPlayer.state !== 'paused' && 
        this.avPlayer.state !== 'completed') {
      console.error(`Cannot stop in state: ${this.avPlayer.state}`);
      return;
    }

    try {
      await this.avPlayer.stop();
      console.info('Stopped');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Stop failed: ${e.message}`);
    }
  }

  async resetPlayer() {
    if (!this.avPlayer) return;

    try {
      // 重置：更换播放资源，回到idle状态
      await this.avPlayer.reset();
      console.info('Reset to idle');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Reset failed: ${e.message}`);
    }
  }

  async releasePlayer() {
    if (!this.avPlayer) return;

    try {
      // 释放：销毁实例，退出时必须调用
      await this.avPlayer.release();
      this.avPlayer = null;
      console.info('Released');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`Release failed: ${e.message}`);
    }
  }

  async handlePlayerError() {
    if (!this.avPlayer || this.avPlayer.state !== 'error') return;

    console.error('Player in error state');
    try {
      await this.avPlayer.reset();
      console.info('Recovered from error');
    } catch (error) {
      console.error('Failed to recover, releasing player');
      await this.releasePlayer();
    }
  }

  setVolume(volume: number) {
    if (!this.avPlayer) return;
    this.avPlayer.volume = volume;
  }

  setSpeed(speed: number) {
    if (!this.avPlayer) return;
    this.avPlayer.speed = speed;
  }

  setLoop(loop: boolean) {
    if (!this.avPlayer) return;
    if (this.avPlayer.state === 'prepared' || 
        this.avPlayer.state === 'playing' || 
        this.avPlayer.state === 'paused' || 
        this.avPlayer.state === 'completed') {
      this.avPlayer.loop = loop;
    }
  }

  build() {
    Column() {
      XComponent({
        type: XComponentType.SURFACE,
        controller: this.xcomponentController
      })
        .width('100%')
        .height('60%')
        .onLoad(() => {
          this.surfaceId = this.xcomponentController.getXComponentSurfaceId();
          console.info(`XComponent loaded, surfaceId: ${this.surfaceId}`);
        });

      Row() {
        Text(`State: ${this.playerState}`)
          .fontSize(14)
          .margin({ right: 10 });

        Text(`Time: ${this.currentTime}ms / ${this.duration}ms`)
          .fontSize(14);
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 10 });

      Row() {
        Button('Load Network')
          .onClick(() => {
            this.loadVideo('https://example.com/video.mp4');
          })
          .margin({ right: 10 });

        Button('Load Local')
          .onClick(() => {
            this.loadLocalVideo('test.mp4');
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 10 });

      Row() {
        Button(this.isPlaying ? 'Pause' : 'Play')
          .onClick(() => {
            if (this.isPlaying) {
              this.pauseVideo();
            } else {
              this.playVideo();
            }
          })
          .margin({ right: 10 });

        Button('Stop')
          .onClick(() => {
            this.stopVideo();
          })
          .margin({ right: 10 });

        Button('Reset')
          .onClick(() => {
            this.resetPlayer();
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .margin({ top: 10 });

      Slider({
        value: this.currentTime,
        min: 0,
        max: this.duration,
        step: 1000
      })
        .width('80%')
        .blockColor('#007DFF')
        .onChange((value: number) => {
          this.seekVideo(value);
        })
        .margin({ top: 10 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F1F3F5');
  }
}