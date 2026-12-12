import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { XComponent, XComponentController } from '@kit.ArkUI';

const TIME_ONE_MINUTE = 60000;
const TIME_ONE_SECOND = 1000;
const UPDATE_INTERVAL = 1000;

@Entry
@Component
struct StreamingMediaPlayer {
  private avPlayer: media.AVPlayer | null = null;
  private xComponentController: XComponentController = new XComponentController();
  private surfaceId: string = '';
  private context: common.UIAbilityContext | undefined = undefined;
  
  private availableBitrates: Array<number> = [];
  private currentBitrate: number = 0;
  
  @State durationTime: number = 0;
  @State currentTime: number = 0;
  @State isPlaying: boolean = false;
  @State isLoading: boolean = false;
  @State bufferingPercent: number = 0;
  @State cachedDuration: number = 0;
  @State errorMessage: string = '';
  
  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.initPlayer();
  }
  
  aboutToDisappear(): void {
    this.releasePlayer();
  }
  
  async initPlayer(): Promise<void> {
    try {
      this.avPlayer = await media.createAVPlayer();
      
      if (this.avPlayer === null) {
        console.error('[StreamingPlayer] Failed to create AVPlayer');
        this.errorMessage = '播放器创建失败';
        return;
      }
      
      this.setupEventListeners();
      console.info('[StreamingPlayer] Player initialized successfully');
    } catch (error) {
      console.error('[StreamingPlayer] Init error:', error);
      this.errorMessage = '播放器初始化失败';
    }
  }
  
  setupEventListeners(): void {
    if (this.avPlayer === null) return;
    
    this.avPlayer.on('stateChange', async (state: string, reason: media.StateChangeReason) => {
      console.info(`[StreamingPlayer] State: ${state}, Reason: ${reason}`);
      
      switch (state) {
        case 'idle':
          this.isPlaying = false;
          this.isLoading = false;
          break;
          
        case 'initialized':
          if (this.surfaceId) {
            this.avPlayer!.surfaceId = this.surfaceId;
            await this.avPlayer!.prepare();
          }
          break;
          
        case 'prepared':
          this.durationTime = this.avPlayer!.duration;
          this.currentTime = this.avPlayer!.currentTime;
          console.info(`[StreamingPlayer] Duration: ${this.durationTime}ms`);
          await this.avPlayer!.play();
          break;
          
        case 'playing':
          this.isPlaying = true;
          this.isLoading = false;
          this.errorMessage = '';
          this.startProgressUpdate();
          break;
          
        case 'paused':
          this.isPlaying = false;
          break;
          
        case 'completed':
          this.isPlaying = false;
          this.stopProgressUpdate();
          break;
          
        case 'stopped':
          this.isPlaying = false;
          this.stopProgressUpdate();
          break;
          
        case 'error':
          this.isPlaying = false;
          this.isLoading = false;
          console.error('[StreamingPlayer] Error state');
          await this.avPlayer!.reset();
          break;
          
        default:
          console.info(`[StreamingPlayer] Unknown state: ${state}`);
          break;
      }
    });
    
    this.avPlayer.on('error', (error: BusinessError) => {
      console.error(`[StreamingPlayer] Error: ${error.code}, ${error.message}`);
      this.handlePlaybackError(error);
    });
    
    this.avPlayer.on('bufferingUpdate', (infoType: media.BufferingInfoType, value: number) => {
      switch (infoType) {
        case media.BufferingInfoType.BUFFERING_START:
          this.isLoading = true;
          console.info('[StreamingPlayer] Buffering started');
          break;
          
        case media.BufferingInfoType.BUFFERING_END:
          this.isLoading = false;
          console.info('[StreamingPlayer] Buffering ended');
          break;
          
        case media.BufferingInfoType.BUFFERING_PERCENT:
          this.bufferingPercent = value;
          break;
          
        case media.BufferingInfoType.CACHED_DURATION:
          this.cachedDuration = value;
          break;
      }
    });
    
    this.avPlayer.on('timeUpdate', (time: number) => {
      this.currentTime = time;
    });
    
    this.avPlayer.on('durationUpdate', (duration: number) => {
      this.durationTime = duration;
    });
    
    // 监听可用码率列表
    this.avPlayer.on('availableBitrates', (bitrates: Array<number>) => {
      this.availableBitrates = bitrates;
      console.info(`[StreamingPlayer] Available bitrates: ${bitrates.length}`);
    });
    
    this.avPlayer.on('bitrateDone', (bitrate: number) => {
      this.currentBitrate = bitrate;
      console.info(`[StreamingPlayer] Bitrate switched to: ${bitrate}`);
    });
  }
  
  async playHTTPVideo(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      // 简单URL设置，AVPlayer进入initialized状态
      this.avPlayer.url = "http://media.example.com/video/720p_1m.mp4";
      this.errorMessage = '';
      console.info('[StreamingPlayer] HTTP video URL set');
    } catch (error) {
      console.error('[StreamingPlayer] Set HTTP URL error:', error);
    }
  }
  
  async playHLSVideo(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      // HLS直播/点播
      this.avPlayer.url = "https://media.example.com/hls/stream.m3u8";
      this.errorMessage = '';
      console.info('[StreamingPlayer] HLS video URL set');
    } catch (error) {
      console.error('[StreamingPlayer] Set HLS URL error:', error);
    }
  }
  
  async playDASHVideo(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      this.avPlayer.url = "https://media.example.com/dash/stream.mpd";
      this.errorMessage = '';
      console.info('[StreamingPlayer] DASH video URL set');
    } catch (error) {
      console.error('[StreamingPlayer] Set DASH URL error:', error);
    }
  }
  
  async playWithCustomHeaders(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      const headers: Record<string, string> = {
        "User-Agent": "HarmonyOS-StreamingPlayer/1.0",
        "Authorization": "Bearer your-token-here"
      };
      
      const mediaSource: media.MediaSource = media.createMediaSourceWithUrl(
        "https://media.example.com/dash/stream.mpd",
        headers
      );
      
      const playbackStrategy: media.PlaybackStrategy = {
        preferredWidth: 1920,
        preferredHeight: 1080,
        preferredBufferDuration: 20,
        preferredHdr: false
      };
      
      await this.avPlayer.setMediaSource(mediaSource, playbackStrategy);
      this.errorMessage = '';
      console.info('[StreamingPlayer] MediaSource with headers set');
    } catch (error) {
      console.error('[StreamingPlayer] Set MediaSource error:', error);
    }
  }
  
  async togglePlayPause(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      if (this.isPlaying) {
        await this.avPlayer.pause();
        console.info('[StreamingPlayer] Paused');
      } else {
        if (this.avPlayer.state === 'prepared' || 
            this.avPlayer.state === 'paused' || 
            this.avPlayer.state === 'completed') {
          await this.avPlayer.play();
          console.info('[StreamingPlayer] Playing');
        }
      }
    } catch (error) {
      console.error('[StreamingPlayer] Toggle play/pause error:', error);
    }
  }
  
  async seekTo(positionMs: number): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      await this.avPlayer.seek(positionMs, media.SeekMode.SEEK_PREV_SYNC);
      console.info(`[StreamingPlayer] Seeked to: ${positionMs}ms`);
    } catch (error) {
      console.error('[StreamingPlayer] Seek error:', error);
    }
  }
  
  async switchBitrate(bitrate: number): Promise<void> {
    if (this.avPlayer === null) return;
    
    if (this.availableBitrates.length === 0) {
      console.error('[StreamingPlayer] No available bitrates');
      return;
    }
    
    try {
      // 切换码率（prepared/playing/paused/completed状态）
      await this.avPlayer.setBitrate(bitrate);
      console.info(`[StreamingPlayer] Switching to bitrate: ${bitrate}`);
    } catch (error) {
      console.error('[StreamingPlayer] Switch bitrate error:', error);
    }
  }
  
  async getAndSelectDASHTrack(): Promise<void> {
    if (this.avPlayer === null) return;
    
    try {
      // 获取轨道信息
      const trackDescriptions = await this.avPlayer.getTrackDescription();
      
      for (let i = 0; i < trackDescriptions.length; i++) {
        const track = trackDescriptions[i];
        const trackType = track[media.MediaDescriptionKey.MD_KEY_TRACK_TYPE];
        const trackWidth = track[media.MediaDescriptionKey.MD_KEY_WIDTH];
        const trackHeight = track[media.MediaDescriptionKey.MD_KEY_HEIGHT];
        const trackIndex = track[media.MediaDescriptionKey.MD_KEY_TRACK_INDEX];
        
        if (trackType === media.MediaType.MEDIA_TYPE_VID && 
            trackWidth === 1920 && trackHeight === 1080) {
          const index = parseInt(trackIndex?.toString() || '0');
          await this.avPlayer.selectTrack(index);
          console.info(`[StreamingPlayer] Selected 1080p track at index: ${index}`);
          break;
        }
      }
    } catch (error) {
      console.error('[StreamingPlayer] Get/select track error:', error);
    }
  }
  
  handlePlaybackError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        this.errorMessage = '权限不足,请授予网络权限';
        break;
        
      case 5400106:
        this.errorMessage = '不支持此媒体格式';
        break;
        
      case 5411001:
        this.errorMessage = '无法连接服务器';
        break;
        
      case 5411002:
        this.errorMessage = '连接超时';
        break;
        
      case 5411003:
        this.errorMessage = '网络异常';
        break;
        
      case 5411004:
        this.errorMessage = '网络不可用';
        break;
        
      case 5411007:
        this.errorMessage = '播放源不存在';
        break;
        
      default:
        this.errorMessage = `播放出错: ${error.message}`;
        break;
    }
  }
  
  private progressUpdateInterval: number = -1;
  
  startProgressUpdate(): void {
    if (this.progressUpdateInterval === -1) {
      this.progressUpdateInterval = setInterval(() => {
        if (this.avPlayer && this.avPlayer.state === 'playing') {
          this.currentTime = this.avPlayer.currentTime;
        }
      }, UPDATE_INTERVAL);
    }
  }
  
  stopProgressUpdate(): void {
    if (this.progressUpdateInterval !== -1) {
      clearInterval(this.progressUpdateInterval);
      this.progressUpdateInterval = -1;
    }
  }
  
  async releasePlayer(): Promise<void> {
    this.stopProgressUpdate();
    
    if (this.avPlayer === null) return;
    
    try {
      this.avPlayer.off('stateChange');
      this.avPlayer.off('error');
      this.avPlayer.off('bufferingUpdate');
      this.avPlayer.off('timeUpdate');
      this.avPlayer.off('durationUpdate');
      this.avPlayer.off('availableBitrates');
      this.avPlayer.off('bitrateDone');
      
      // 释放：销毁实例，退出时必须调用
      await this.avPlayer.release();
      this.avPlayer = null;
      console.info('[StreamingPlayer] Player released');
    } catch (error) {
      console.error('[StreamingPlayer] Release error:', error);
    }
  }
  
  formatTime(ms: number): string {
    if (ms < 0) return '--:--';
    const minutes = Math.floor(ms / TIME_ONE_MINUTE);
    const seconds = Math.floor((ms % TIME_ONE_MINUTE) / TIME_ONE_SECOND);
    return `${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
  }
  
  build() {
    Column() {
      Text('流媒体播放器示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });
      
      XComponent({
        id: 'videoPlayer',
        type: 'surface',
        controller: this.xComponentController
      })
        .onLoad(() => {
          this.surfaceId = this.xComponentController.getXComponentSurfaceId();
          console.info(`[StreamingPlayer] SurfaceId: ${this.surfaceId}`);
        })
        .width('100%')
        .height('300vp')
        .backgroundColor(Color.Black);
      
      if (this.isLoading) {
        Row() {
          Progress({ value: this.bufferingPercent, total: 100, type: ProgressType.Linear })
            .width('200vp');
          Text(`加载中 ${this.bufferingPercent}%`)
            .fontSize(14)
            .margin({ left: 10 });
        }
        .margin({ top: 10 });
      }
      
      Row() {
        Text(this.formatTime(this.currentTime))
          .fontSize(16);
        
        Slider({
          value: this.currentTime,
          min: 0,
          max: this.durationTime,
          step: 1000
        })
          .width('60%')
          .onChange((value: number) => {
            this.seekTo(value);
          });
        
        Text(this.formatTime(this.durationTime))
          .fontSize(16);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .margin({ top: 20 });
      
      Row() {
        Button('HTTP视频')
          .onClick(() => this.playHTTPVideo());
        
        Button('HLS视频')
          .onClick(() => this.playHLSVideo());
        
        Button('DASH视频')
          .onClick(() => this.playDASHVideo());
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .margin({ top: 20 });
      
      Row() {
        Button('自定义头域')
          .onClick(() => this.playWithCustomHeaders());
        
        Button(this.isPlaying ? '暂停' : '播放')
          .onClick(() => this.togglePlayPause());
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .margin({ top: 10 });
      
      if (this.availableBitrates.length > 0) {
        Row() {
          Text('HLS码率切换:')
            .fontSize(14);
          
          ForEach(this.availableBitrates.slice(0, 3), (bitrate: number) => {
            Button(`${bitrate / 1000}kbps`)
              .fontSize(12)
              .onClick(() => this.switchBitrate(bitrate));
          });
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .margin({ top: 10 });
      }
      
      Button('DASH轨道切换')
        .onClick(() => this.getAndSelectDASHTrack())
        .margin({ top: 10 });
      
      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor(Color.Red)
          .margin({ top: 10 });
      }
      
      Column() {
        Text(`状态: ${this.avPlayer?.state || '未初始化'}`)
          .fontSize(12);
        Text(`当前码率: ${this.currentBitrate}`)
          .fontSize(12);
        Text(`缓存时长: ${this.cachedDuration}ms`)
          .fontSize(12);
      }
      .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}