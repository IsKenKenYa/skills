import { audio } from '@kit.AudioKit';
import { fileIo } from '@kit.CoreFileKit';

const TAG = 'PCM_audio';

class Options {
  offset?: number;
  length?: number;
}

export default class PcmPlayer {
  public file: fileIo.File | undefined;
  
  /** 缓存大小 */
  private bufferSize: number = 0;
  /** 音频总大小 */
  private audioDataSize: number = 0;
  /** 播放器 */
  private renderModel: audio.AudioRenderer | null = null;
  
  private audioStreamInfo: audio.AudioStreamInfo = {
    samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_16000,  // 采样率
    channels: audio.AudioChannel.CHANNEL_1,                   // 通道
    sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE, // 采样格式
    encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW   // 编码格式
  };
  
  private audioRendererInfo: audio.AudioRendererInfo = {
    usage: audio.StreamUsage.STREAM_USAGE_ACCESSIBILITY,  // 音频流使用类型
    rendererFlags: 0                                      // 音频渲染器标志
  };
  
  private audioRendererOptions: audio.AudioRendererOptions = {
    streamInfo: this.audioStreamInfo,
    rendererInfo: this.audioRendererInfo
  };
  
  private writeDataCallback = (buffer: ArrayBuffer): audio.AudioDataCallbackResult => {
    let options: Options = {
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
      
      console.info(TAG, 'Reading file success');
      return audio.AudioDataCallbackResult.VALID;  // 系统会判定buffer有效，正常播放
    } catch (error) {
      console.error(TAG, `Reading file failed, error code: ${error.code}, message: ${error.message}.`);
      return audio.AudioDataCallbackResult.INVALID;  // 系统会判定buffer无效，不播放
    }
  };
  
  public async prepare(sampleRate: number): Promise<void> {
    this.audioRendererOptions.streamInfo.samplingRate = sampleRate;
    this.audioRendererOptions.rendererInfo.usage = audio.StreamUsage.STREAM_USAGE_MUSIC;
    
    if (this.renderModel != null) {
      await this.renderModel.release();
    }
    
    let renderModel = await audio.createAudioRenderer(this.audioRendererOptions);
    if (!renderModel) {
      console.error(TAG, `Failed to create audio renderer`);
      return;
    }
    
    console.info(TAG, 'Creating AudioRenderer success');
    this.renderModel = renderModel;
    this.bufferSize = await this.renderModel.getBufferSize();
  }
  
  public async play(data: ArrayBuffer): Promise<number> {
    this.audioDataSize = data.byteLength;
    
    if (this.renderModel != null) {
      try {
        // 启动渲染
        this.renderModel.on('writeData', this.writeDataCallback);
      } catch (err) {
        console.error(`Error code: ${err.code}, message: ${err.message}.`);
      }
      
      await this.renderModel.start();
      console.info(TAG, 'Start AudioRenderer success');
    }
    
    return -1;
  }
  
  public async stop(): Promise<void> {
    console.info(TAG, 'Renderer begin stop');
    
    if (this.renderModel == null) {
      return;
    }
    
    // 只有渲染器状态为running或paused的时候才可以停止
    if (this.renderModel.state !== audio.AudioState.STATE_RUNNING &&
        this.renderModel.state !== audio.AudioState.STATE_PAUSED) {
      console.error(TAG, 'Renderer is not running or paused');
      return;
    }
    
    await this.renderModel.stop();  // 停止渲染
    console.info(TAG, 'Renderer stopped');
  }
  
  public async release(): Promise<void> {
    // 渲染器状态不是released状态，才能release
    if (this.renderModel != null) {
      if (this.renderModel.state === audio.AudioState.STATE_RELEASED) {
        console.error(TAG, 'Renderer already released');
        return;
      }
      
      await this.renderModel.release();  // 释放资源
      this.renderModel = null;
      console.info(TAG, 'Renderer released');
    }
  }
  
  /**
   * 判断当前渲染状态
   *
   * @returns running返回true，否则返回false
   */
  public isPlaying(): boolean {
    if (this.renderModel != null) {
      console.info(TAG, `Player state: ${this.renderModel.state}`);
      return this.renderModel.state === audio.AudioState.STATE_RUNNING;
    }
    return false;
  }
  
  /**
   * 获取当前渲染状态
   *
   * @returns running返回true，否则返回false
   */
  public getRenderState(): number {
    if (this.renderModel != null) {
      console.info(TAG, `Player state: ${this.renderModel.state}`);
      return this.renderModel.state;
    }
    return audio.AudioState.STATE_INVALID;
  }
  
  /**
   * 获取音频渲染器的最小缓冲区大小
   */
  public getBufferSize(): number {
    return this.bufferSize;
  }
}