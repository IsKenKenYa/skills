import { 
  AICaptionComponent, 
  AICaptionController, 
  AICaptionOptions, 
  AICaptionFontSize,
  AudioData,
  AudioInfo 
} from '@kit.SpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'AI_CAPTION_EXAMPLE';

class Logger {
  static info(...msg: string[]) {
    hilog.info(0x0000, TAG, msg.join());
  }
  static error(...msg: string[]) {
    hilog.error(0x0000, TAG, msg.join());
  }
  static warn(...msg: string[]) {
    hilog.warn(0x0000, TAG, msg.join());
  }
}

@Entry
@Component
struct AICaptionExample {
  private captionOption?: AICaptionOptions;
  private controller: AICaptionController = new AICaptionController();
  @State isShown: boolean = false;
  @State isReading: boolean = false;
  @State errorMessage: string = '';

  aboutToAppear(): void {
    // AI字幕初始化参数,设置字幕的不透明度和回调函数
    this.captionOption = {
      initialOpacity: 1, // 字幕面板不透明度（Phone和Tablet：0-1，2in1：0/0.5/1）
      onPrepared: () => { // 组件初始化完成回调
        Logger.info('AI Caption component prepared successfully');
        this.errorMessage = '';
      },
      onError: (error: BusinessError) => { // 错误处理回调
        Logger.error(`AICaption error. Code: ${error.code}, Message: ${error.message}`);
        this.handleCaptionError(error);
      },
      sourceLanguage: 'zh', // 源语言（音频原始语言）
      targetLanguage: 'zh', // 目标语言（字幕显示语言）
      fontSize: AICaptionFontSize.NORMAL, // 字体大小
      fontColor: Color.Black // 字体颜色
    };
  }

  private handleCaptionError(error: BusinessError): void {
    switch (error.code) {
      case 1012900010: // AI字幕服务忙
        this.errorMessage = 'AI字幕服务繁忙,请稍后重试';
        Logger.warn('Service busy, will retry in 1 second');
        setTimeout(() => {
          Logger.info('Retrying...');
        }, 1000);
        break;
        
      case 1012900011: // 初始化失败
        this.errorMessage = 'AI字幕初始化失败,请检查是否有其他应用占用';
        Logger.warn('Initialization failed, checking for conflicts');
        break;
        
      case 1012900012: // 音频识别失败
        this.errorMessage = '音频识别失败,请检查音频格式';
        Logger.error('Audio recognition failed');
        break;
        
      case 401: // 参数错误
        this.errorMessage = '参数错误,请检查配置';
        Logger.error('Parameter error');
        break;
        
      default:
        this.errorMessage = `未知错误: ${error.code}`;
        Logger.error(`Unknown error: ${error.message}`);
    }
  }

  async readPcmAudio(): Promise<void> {
    this.isReading = true;
    this.errorMessage = '';
    
    try {
      const audioInfo: AudioInfo = this.controller.getAudioInfo();
      Logger.info(`Audio format: ${audioInfo.audioType}, Sample rate: ${audioInfo.sampleRate}, Channels: ${audioInfo.soundChannel}, Bits: ${audioInfo.sampleBit}`);
      
      const fileData: Uint8Array | undefined = await this.loadAudioFile();
      
      if (!fileData || fileData.byteLength === 0) {
        this.errorMessage = '音频文件加载失败';
        this.isReading = false;
        return;
      }

      await this.processAudioStream(fileData);
      
    } catch (e) {
      const error = e as BusinessError;
      Logger.error(`Audio processing error: ${error.code}, ${error.message}`);
      this.errorMessage = `处理失败: ${error.message}`;
      this.isReading = false;
    }
  }

  private async loadAudioFile(): Promise<Uint8Array | undefined> {
    // ChineseAudio.pcm文件放在entry\src\main\resources\base\media路径下
    try {
      const fileData = await this.getUIContext()?.getHostContext()?.resourceManager.getMediaContent(
        $r('app.media.ChineseAudio').id
      );
      Logger.info(`Audio file loaded: ${fileData?.byteLength} bytes`);
      return fileData;
    } catch (e) {
      Logger.error(`Failed to load audio file: ${e}`);
      return undefined;
    }
  }

  private async processAudioStream(fileData: Uint8Array): Promise<void> {
    const bufferSize = 640; // 建议的缓冲区大小
    const byteLength = fileData.byteLength;
    let offset = 0;
    const startTime = Date.now();

    Logger.info(`Processing audio stream, total: ${byteLength} bytes`);

    // 模拟实际情况,读文件比录音机返回流快,所以要等待一段时间
    while (offset < byteLength) {
      const nextOffset = Math.min(offset + bufferSize, byteLength);
      const arrayBuffer = fileData.buffer.slice(offset, nextOffset);
      const data = new Uint8Array(arrayBuffer);
      
      const audioData: AudioData = { data: data };
      
      try {
        this.controller.writeAudio(audioData);
        Logger.info(`Wrote audio: ${data.byteLength} bytes, offset: ${offset}`);
      } catch (e) {
        const error = e as BusinessError;
        Logger.error(`Write audio failed at offset ${offset}: ${error.code}`);
        throw error;
      }
      
      offset = nextOffset;
      // 640字节对应约20ms的音频数据
      await this.sleep(bufferSize / 32);
    }

    const endTime = Date.now();
    this.isReading = false;
    Logger.info(`Audio processing completed in ${endTime - startTime}ms`);
  }

  async sleep(time: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, time));
  }

  build() {
    Column({ space: 20 }) {
      Text('AI字幕控件示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(Color.White)

      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(14)
          .fontColor(Color.Red)
          .padding(10)
          .backgroundColor('#FFE0E0')
          .borderRadius(5)
      }

      Row({ space: 10 }) {
        Button(this.isShown ? '隐藏字幕' : '显示字幕')
          .backgroundColor(this.isShown ? '#FF6B6B' : '#4ECDC4')
          .width(150)
          .onClick(() => {
            this.isShown = !this.isShown;
            Logger.info(`Caption visibility: ${this.isShown}`);
          })

        Button(this.isReading ? '停止读取' : '读取PCM音频')
          .backgroundColor(this.isReading ? '#FF6B6B' : '#95E1D3')
          .width(150)
          .enabled(!this.isReading)
          .onClick(() => {
            if (!this.isReading) {
              void this.readPcmAudio();
            }
          })
      }

      Divider()

      // 调用AICaptionComponent组件初始化字幕
      AICaptionComponent({
        isShown: this.isShown,
        controller: this.controller,
        options: this.captionOption
      })
        .width('100%')
        .height(120)
        .backgroundColor('#F7F7F7')
        .borderRadius(10)

      Divider()

      Column({ space: 10 }) {
        Text('使用说明:')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(Color.White)

        Text('1. 点击"显示字幕"按钮启动AI字幕组件')
          .fontSize(14)
          .fontColor(Color.White)

        Text('2. 点击"读取PCM音频"按钮开始处理音频数据')
          .fontSize(14)
          .fontColor(Color.White)

        Text('3. 音频格式要求: PCM, 16000Hz, 单声道, 16位')
          .fontSize(14)
          .fontColor(Color.White)

        Text('4. 数据块长度: 640或1280字节')
          .fontSize(14)
          .fontColor(Color.White)
      }
      .padding(15)
      .backgroundColor('#2C3E50')
      .borderRadius(10)
    }
    .width('100%')
    .height('100%')
    .padding(20)
    .backgroundColor('#34495E')
  }
}