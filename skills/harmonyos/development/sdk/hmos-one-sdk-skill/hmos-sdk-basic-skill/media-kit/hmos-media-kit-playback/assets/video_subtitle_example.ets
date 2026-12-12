import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct VideoSubtitleExample {
  private avPlayer: media.AVPlayer | null = null;
  private context: common.UIAbilityContext | undefined = undefined;
  private surfaceId: string = '';
  
  @State subtitleText: string = '等待字幕显示...';
  @State isPlaying: boolean = false;
  @State playerState: string = 'idle';
  
  aboutToAppear() {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.initAVPlayer();
  }
  
  aboutToDisappear() {
    this.releasePlayer();
  }
  
  async initAVPlayer(): Promise<void> {
    try {
      this.avPlayer = await media.createAVPlayer();
      this.registerPlayerListeners();
      console.info('[SubtitleExample] AVPlayer created successfully');
    } catch (error) {
      console.error('[SubtitleExample] Failed to create AVPlayer:', error);
    }
  }
  
  registerPlayerListeners(): void {
    if (!this.avPlayer) return;
    
    this.avPlayer.on('stateChange', async (state: string, reason: media.StateChangeReason) => {
      console.info(`[SubtitleExample] State changed to: ${state}, reason: ${reason}`);
      this.playerState = state;
      
      switch (state) {
        case 'initialized':
          console.info('[SubtitleExample] Player initialized, preparing...');
          await this.avPlayer?.prepare();
          break;
        case 'prepared':
          console.info('[SubtitleExample] Player prepared, can start playback');
          break;
        case 'playing':
          this.isPlaying = true;
          break;
        case 'paused':
        case 'completed':
          this.isPlaying = false;
          break;
        case 'error':
          console.error('[SubtitleExample] Player error state');
          break;
      }
    });
    
    this.avPlayer.on('error', (error: BusinessError) => {
      console.error('[SubtitleExample] Player error:', error.code, error.message);
      this.playerState = 'error';
    });
    
    // 注册字幕更新监听
    this.avPlayer.on('subtitleUpdate', (info: media.SubtitleInfo) => {
      if (info) {
        let text = info.text || '';
        let startTime = info.startTime || 0;
        let duration = info.duration || 0;
        
        console.info(`[SubtitleExample] Subtitle: "${text}" at ${startTime}ms for ${duration}ms`);
        this.subtitleText = text || '字幕空白期';
      } else {
        console.info('[SubtitleExample] Subtitle info is null');
        this.subtitleText = '无字幕';
      }
    });
  }
  
  async loadVideoAndSubtitle(): Promise<void> {
    try {
      if (!this.avPlayer || !this.context) {
        console.error('[SubtitleExample] Player or context not initialized');
        return;
      }
      
      console.info('[SubtitleExample] Loading video source...');
      let videoFd = await this.context.resourceManager.getRawFd('test1.mp4');
      this.avPlayer.fdSrc = {
        fd: videoFd.fd,
        offset: videoFd.offset,
        length: videoFd.length
      };
      
      // 设置视频源后加载字幕（先设置视频源再设置字幕，仅SRT格式，API 12+）
      console.info('[SubtitleExample] Loading subtitle source...');
      let subtitleFd = await this.context.resourceManager.getRawFd('test1.srt');
      await this.avPlayer.addSubtitleFromFd(
        subtitleFd.fd,
        subtitleFd.offset,
        subtitleFd.length
      );
      
      console.info('[SubtitleExample] Video and subtitle loaded successfully');
    } catch (error) {
      console.error('[SubtitleExample] Failed to load video or subtitle:', error);
      this.subtitleText = '加载失败，请检查资源文件';
    }
  }
  
  async startPlayback(): Promise<void> {
    try {
      if (!this.avPlayer) {
        console.error('[SubtitleExample] Player not initialized');
        return;
      }
      
      if (this.playerState === 'idle') {
        await this.loadVideoAndSubtitle();
      } else if (this.playerState === 'prepared' || this.playerState === 'paused' || this.playerState === 'completed') {
        await this.avPlayer.play();
        console.info('[SubtitleExample] Playback started');
      }
    } catch (error) {
      console.error('[SubtitleExample] Failed to start playback:', error);
    }
  }
  
  async pausePlayback(): Promise<void> {
    try {
      if (this.avPlayer && this.isPlaying) {
        await this.avPlayer.pause();
        console.info('[SubtitleExample] Playback paused');
      }
    } catch (error) {
      console.error('[SubtitleExample] Failed to pause playback:', error);
    }
  }
  
  async stopPlayback(): Promise<void> {
    try {
      if (this.avPlayer && (this.playerState === 'prepared' || this.playerState === 'playing' || this.playerState === 'paused' || this.playerState === 'completed')) {
        await this.avPlayer.stop();
        console.info('[SubtitleExample] Playback stopped');
        this.subtitleText = '播放已停止';
      }
    } catch (error) {
      console.error('[SubtitleExample] Failed to stop playback:', error);
    }
  }
  
  async resetPlayer(): Promise<void> {
    try {
      if (this.avPlayer) {
        await this.avPlayer.reset();
        console.info('[SubtitleExample] Player reset');
        this.subtitleText = '等待字幕显示...';
        this.playerState = 'idle';
      }
    } catch (error) {
      console.error('[SubtitleExample] Failed to reset player:', error);
    }
  }
  
  async releasePlayer(): Promise<void> {
    try {
      if (this.avPlayer) {
        this.avPlayer.off('subtitleUpdate');
        this.avPlayer.off('stateChange');
        this.avPlayer.off('error');
        await this.avPlayer.release();
        console.info('[SubtitleExample] Player released');
        this.avPlayer = null;
      }
    } catch (error) {
      console.error('[SubtitleExample] Failed to release player:', error);
    }
  }
  
  build() {
    Column() {
      Text('视频外挂字幕示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      Text(`播放器状态: ${this.playerState}`)
        .fontSize(16)
        .margin({ bottom: 10 })
      
      Column() {
        Text(this.subtitleText)
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .padding(10)
          .backgroundColor('#333333')
          .borderRadius(8)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .height(100)
      .justifyContent(FlexAlign.Center)
      .margin({ bottom: 20 })
      
      Row() {
        Button(this.isPlaying ? '暂停' : '播放')
          .width(100)
          .onClick(() => {
            if (this.isPlaying) {
              this.pausePlayback();
            } else {
              this.startPlayback();
            }
          })
        
        Button('停止')
          .width(100)
          .onClick(() => {
            this.stopPlayback();
          })
        
        Button('重置')
          .width(100)
          .onClick(() => {
            this.resetPlayer();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .margin({ bottom: 20 })
      
      Text('使用说明:')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 10 })
      
      Column() {
        Text('1. 点击播放按钮开始播放视频并显示字幕')
          .fontSize(14)
          .margin({ bottom: 5 })
        Text('2. 字幕会根据时间轴自动更新显示')
          .fontSize(14)
          .margin({ bottom: 5 })
        Text('3. 字幕文件需预置在resources/rawfile目录')
          .fontSize(14)
          .margin({ bottom: 5 })
        Text('4. 支持SRT格式字幕文件（API 12+）')
          .fontSize(14)
          .margin({ bottom: 5 })
      }
      .width('100%')
      .padding(15)
      .backgroundColor('#F5F5F5')
      .borderRadius(8)
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}