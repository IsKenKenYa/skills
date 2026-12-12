import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct HlsPlaybackExample {
  private avPlayer: media.AVPlayer | null = null;
  
  async setupHlsPlaybackWithHeaders() {
    try {
      this.avPlayer = await media.createAVPlayer();
      if (!this.avPlayer) {
        console.error('Failed to create AVPlayer');
        return;
      }
      
      let url = 'https://example.com/stream.m3u8';
      // MediaSource设置自定义HTTP请求头（User-Agent、Cookie、Referer）
      let headers: Record<string, string> = {
        "User-Agent": "MyApp/1.0",
        "Cookie": "session_id=abc123",
        "Referer": "https://example.com"
      };

      let mediaSource: media.MediaSource = media.createMediaSourceWithUrl(url, headers);

      // PlaybackStrategy：preferredWidth/Height为正整数像素，preferredBufferDuration为1-30秒
      let playbackStrategy: media.PlaybackStrategy = {
        preferredWidth: 1920,
        preferredHeight: 1080,
        preferredBufferDuration: 10,
        preferredHdr: false
      };
      
      this.avPlayer.setMediaSource(mediaSource, playbackStrategy);
      console.info('HLS MediaSource set with headers');
      
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error(`Setup failed: ${err.code}, ${err.message}`);
    }
  }
  
  build() {
    Column() {
      Button('Setup HLS Playback')
        .onClick(() => this.setupHlsPlaybackWithHeaders())
    }
  }
}