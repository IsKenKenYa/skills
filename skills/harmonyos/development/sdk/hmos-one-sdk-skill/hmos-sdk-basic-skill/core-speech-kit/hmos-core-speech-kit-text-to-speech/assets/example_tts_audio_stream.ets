import { textToSpeech } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { audio } from '@kit.AudioKit';
import { fileIo } from '@kit.CoreFileKit';
import { Context } from '@kit.AbilityKit';
import { TreeMap } from '@kit.ArkTS';

const TAG: string = 'TTSAudioStream';
let ttsEngine: textToSpeech.TextToSpeechEngine;
let engineCreated: boolean = false;

// 定义一个函数来拼接ArrayBuffer
function concatenateArrayBuffers(buffers: ArrayBuffer[]): ArrayBuffer {
  const totalLength = buffers.reduce((sum, buffer) => sum + buffer.byteLength, 0);
  const concatenatedBuffer = new ArrayBuffer(totalLength);
  let offset = 0;
  for (const buffer of buffers) {
    const uint8Array = new Uint8Array(buffer);
    new Uint8Array(concatenatedBuffer, offset, uint8Array.length).set(uint8Array);
    offset += uint8Array.length;
  }
  return concatenatedBuffer;
}

export class PcmPlayer {
  private file: fileIo.File | undefined;
  private bufferSize: number = 0;
  private audioDataSize: number = 0;
  private renderModel: audio.AudioRenderer | null = null;
  
  private audioStreamInfo: audio.AudioStreamInfo = {
    samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_16000,  // 采样率
    channels: audio.AudioChannel.CHANNEL_1,                   // 通道
    sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE, // 采样格式
    encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW   // 编码格式
  };
  
  private audioRendererInfo: audio.AudioRendererInfo = {
    usage: audio.StreamUsage.STREAM_USAGE_ACCESSIBILITY,      // 音频流使用类型
    rendererFlags: 0                                          // 音频渲染器标志
  };
  
  private audioRendererOptions: audio.AudioRendererOptions = {
    streamInfo: this.audioStreamInfo,
    rendererInfo: this.audioRendererInfo
  };
  
  private writeDataCallback = (buffer: ArrayBuffer): audio.AudioDataCallbackResult => {
    let options = {
      offset: this.bufferSize,
      length: buffer.byteLength
    };
    try {
      fileIo.readSync(this.file?.fd, buffer, options);
      this.bufferSize += buffer.byteLength;
      if (this.audioDataSize < this.bufferSize) {
        this.renderModel?.off('writeData');
        this.stop();
      }
      return audio.AudioDataCallbackResult.VALID;  // 系统会判定buffer有效，正常播放
    } catch (error) {
      console.error(TAG, `Reading file failed, error: ${error.message}`);
      return audio.AudioDataCallbackResult.INVALID;  // 系统会判定buffer无效，不播放
    }
  };
  
  async prepare(sampleRate: number): Promise<void> {
    this.audioRendererOptions.streamInfo.samplingRate = sampleRate;
    this.audioRendererOptions.rendererInfo.usage = audio.StreamUsage.STREAM_USAGE_MUSIC;
    if (this.renderModel != null) {
      await this.renderModel.release();
    }
    this.renderModel = await audio.createAudioRenderer(this.audioRendererOptions);
    this.bufferSize = await this.renderModel.getBufferSize();
  }
  
  async play(data: ArrayBuffer): Promise<void> {
    this.audioDataSize = data.byteLength;
    if (this.renderModel != null) {
      this.renderModel.on('writeData', this.writeDataCallback);
      await this.renderModel.start();
    }
  }
  
  async stop(): Promise<void> {
    if (this.renderModel == null) return;
    if (this.renderModel.state !== audio.AudioState.STATE_RUNNING && 
        this.renderModel.state !== audio.AudioState.STATE_PAUSED) {
      return;
    }
    await this.renderModel.stop();
  }
  
  async release(): Promise<void> {
    if (this.renderModel != null) {
      if (this.renderModel.state !== audio.AudioState.STATE_RELEASED) {
        await this.renderModel.release();
      }
      this.renderModel = null;
    }
  }
  
  isPlaying(): boolean {
    return this.renderModel != null && 
           this.renderModel.state === audio.AudioState.STATE_RUNNING;
  }
}

export class TTSAudioStreamExample {
  private pcmData: TreeMap<number, Uint8Array> = new TreeMap();
  private pcmPlayer: PcmPlayer = new PcmPlayer();
  private context: Context;
  
  constructor(context: Context) {
    this.context = context;
  }
  
  createEngine(): void {
    // 设置创建引擎参数
    let extraParam: Record<string, Object> = {
      'style': 'interaction-broadcast',
      'locate': 'CN',
      'name': 'EngineName'
    };
    
    let initParamsInfo: textToSpeech.CreateEngineParams = {
      language: 'zh-CN',       // 语种：中文
      person: 0,               // 音色：聆小珊女声（支持13或0）
      online: 1,               // 模式：离线
      extraParams: extraParam  // 额外参数
    };
    
    // 调用createEngine方法
    textToSpeech.createEngine(initParamsInfo, (err: BusinessError, textToSpeechEngine: textToSpeech.TextToSpeechEngine) => {
      if (!err) {
        console.info(TAG, 'Succeeded in creating engine');
        // 接收创建引擎的实例
        ttsEngine = textToSpeechEngine;
        engineCreated = true;
      } else {
        console.error(TAG, `Failed to create engine. Code: ${err.code}, message: ${err.message}.`);
      }
    });
  }
  
  speakOnData(text: string): void {
    if (!engineCreated) {
      console.error(TAG, 'Engine not created');
      return;
    }
    
    this.pcmData.clear();
    
    // 创建回调对象
    let speakListener: textToSpeech.SpeakListener = {
      // 开始识别成功回调
      onStart: (utteranceId: string, response: textToSpeech.StartResponse) => {
        console.info(TAG, `onStart | utteranceId: ${utteranceId}`);
      },
      
      // 返回音频流
      onData: (utteranceId: string, audio: ArrayBuffer, response: textToSpeech.SynthesisResponse) => {
        // 将ArrayBuffer转换为Uint8Array
        let uint8Array = new Uint8Array(audio);
        this.pcmData.set(response.sequence, uint8Array);
        console.info(TAG, `onData | sequence: ${response.sequence}, length: ${uint8Array.length}`);
      },
      
      // 识别完成回调
      onComplete: (utteranceId: string, response: textToSpeech.CompleteResponse) => {
        console.info(TAG, `onComplete | utteranceId: ${utteranceId}`);
        this.playAudioData();
      },
      
      // 停止播报回调
      onStop: (utteranceId: string, response: textToSpeech.StopResponse) => {
        console.info(TAG, `onStop | utteranceId: ${utteranceId}`);
      },
      
      // 错误回调
      onError: (utteranceId: string, errorCode: number, errorMessage: string) => {
        console.error(TAG, `onError | errorCode: ${errorCode}, errorMessage: ${errorMessage}`);
        if (errorCode === 1002300007) {
          engineCreated = false;
        }
      }
    };
    
    // 设置回调
    ttsEngine.setListener(speakListener);
    
    // 设置播报相关参数
    let extraParam: Record<string, Object> = {
      'queueMode': 0,
      'speed': 1.2,
      'volume': 2,
      'pitch': 1,
      'languageContext': 'zh-CN',
      'audioType': 'pcm',
      'soundChannel': 1,
      'playType': 0
    };
    
    let speakParams: textToSpeech.SpeakParams = {
      requestId: 'request-' + Date.now(),  // requestId在同一实例内仅能用一次，请勿重复设置
      extraParams: extraParam
    };
    
    // 调用speak播报方法
    try {
      ttsEngine.speak(text, speakParams);
    } catch (err) {
      console.error(TAG, `error code: ${err.code}, message: ${err.message}.`);
    }
  }
  
  private async playAudioData(): Promise<void> {
    let buffers: ArrayBuffer[] = [];
    
    // 遍历Map，将ArrayBuffer添加到数组中
    this.pcmData?.forEach((value: Uint8Array) => {
      buffers.push(value.buffer.slice(0));
    });
    
    // 按照顺序拼接所有的ArrayBuffer
    let audioData = concatenateArrayBuffers(buffers);
    console.info(TAG, `audioData length: ${audioData.byteLength}`);
    
    let path = this.context.filesDir;
    let filePath = `${path}/tts_output.pcm`;
    
    try {
      let stream = await fileIo.createStream(filePath, 'w+');
      await stream.write(audioData);
      
      this.pcmPlayer.file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
      await this.pcmPlayer.prepare(audio.AudioSamplingRate.SAMPLE_RATE_16000);
      await this.pcmPlayer.play(audioData);
      
      console.info(TAG, 'Audio playback started');
    } catch (error) {
      console.error(TAG, `Error: ${error.message}`);
    }
  }
  
  stop(): void {
    if (engineCreated && ttsEngine.isBusy()) {
      ttsEngine.stop();  // 停止合成及播报
    }
    if (this.pcmPlayer.isPlaying()) {
      this.pcmPlayer.stop();
    }
  }
  
  shutdown(): void {
    if (engineCreated) {
      this.pcmPlayer.release();
      ttsEngine.shutdown();  // 关闭引擎，释放资源
      engineCreated = false;
    }
  }
}

@Entry
@Component
struct TTSAudioStreamPage {
  @State originalText: string = 'Hello HarmonyOS, this is a text-to-speech example';
  private ttsExample: TTSAudioStreamExample = new TTSAudioStreamExample(this.getUIContext().getHostContext() as Context);
  
  build() {
    Column() {
      TextArea({ placeholder: 'Enter text', text: this.originalText })
        .onChange((value: string) => {
          this.originalText = value;
        })
        .width('80%')
        .height(100)
      
      Button('Create Engine')
        .onClick(() => {
          this.ttsExample.createEngine();
        })
        .width('80%')
      
      Button('Speak with Audio Stream')
        .onClick(() => {
          this.ttsExample.speakOnData(this.originalText);
        })
        .width('80%')
      
      Button('Stop')
        .onClick(() => {
          this.ttsExample.stop();
        })
        .width('80%')
      
      Button('Shutdown')
        .onClick(() => {
          this.ttsExample.shutdown();
        })
        .width('80%')
    }
  }
}