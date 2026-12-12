import { AVCastPicker, AVCastPickerState, AVInputCastPicker, avSession } from '@kit.AVSessionKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { resourceManager } from '@kit.LocalizationKit';
import { fileIo } from '@kit.CoreFileKit';

class Options {
  public offset: number = 0;
  public length: number = 0;
}

@Entry
@Component
struct CallFlowExample {
  @State callStatus: string = '未通话';
  @State session: avSession.AVSession | undefined = undefined;
  @State audioRenderer: audio.AudioRenderer | undefined = undefined;
  @State context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  @State outputPickerImage: ResourceStr = $r('app.media.earpiece');
  @State inputPickerImage: ResourceStr = $r('app.media.microphone');
  
  private audioManager: audio.AudioManager | undefined = undefined;
  private audioRoutingManager: audio.AudioRoutingManager | undefined = undefined;
  private fileDescriptor?: resourceManager.RawFileDescriptor | undefined;
  private audioSource = 'test1.wav';
  
  private audioStreamInfo: audio.AudioStreamInfo = {
    samplingRate: audio.AudioSamplingRate.SAMPLE_RATE_48000, // 采样率。
    channels: audio.AudioChannel.CHANNEL_2, // 通道。
    sampleFormat: audio.AudioSampleFormat.SAMPLE_FORMAT_S16LE, // 采样格式。
    encodingType: audio.AudioEncodingType.ENCODING_TYPE_RAW // 编码格式。
  };
  
  private audioRendererInfo: audio.AudioRendererInfo = {
    // 需使用通话场景相应的参数。音频流使用类型：VOIP视频通话，默认为扬声器。
    usage: audio.StreamUsage.STREAM_USAGE_VIDEO_COMMUNICATION,
    rendererFlags: 0 // 音频渲染器标志：默认为0即可。
  };
  
  private audioRendererOptions: audio.AudioRendererOptions = {
    streamInfo: this.audioStreamInfo,
    rendererInfo: this.audioRendererInfo
  };

  async aboutToAppear(): Promise<void> {
    this.audioManager = audio.getAudioManager();
    this.audioRoutingManager = this.audioManager.getRoutingManager();
  }

  async startCall(): Promise<void> {
    this.callStatus = '通话中';
    
    await this.createSession();
    await this.startRenderer();
    await this.setupDeviceObserver();
  }

  async createSession(): Promise<void> {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      // 通话开始时创建voice_call类型的avsession。
      this.session = await avSession.createAVSession(context, 'voiptest', 'voice_call');
      console.info('AVSession created successfully');
    } catch (err) {
      let error = err as BusinessError;
      console.error(`AVSession create failed: Code: ${error.code}, message: ${error.message}`);
    }
  }

  async getStageFileDescriptor(fileName: string): Promise<resourceManager.RawFileDescriptor | undefined> {
    let fileDescriptor: resourceManager.RawFileDescriptor | undefined = undefined;
    if (this.context) {
      let mgr = this.context.resourceManager;
      this.fileDescriptor = mgr.getRawFdSync(fileName);
      await mgr.getRawFd(fileName).then(value => {
        fileDescriptor = value;
        console.info('getRawFileDescriptor success fileName: ' + fileName);
      }).catch((error: BusinessError) => {
        console.error('getRawFileDescriptor err: ' + error);
      });
    }
    return fileDescriptor;
  }

  async startRenderer(): Promise<void> {
    if (this.audioRenderer !== undefined) {
      return;
    }
    
    this.getStageFileDescriptor(this.audioSource).then((res) => {
      this.fileDescriptor = res;
    });
    
    if (!this.fileDescriptor) {
      return;
    }
    
    let file: resourceManager.RawFileDescriptor = this.fileDescriptor;
    
    try {
      this.audioRenderer = await audio.createAudioRenderer(this.audioRendererOptions);
    } catch (error) {
      let err = error as BusinessError;
      console.error(`audioRenderer create failed: Code: ${err.code}, message: ${err.message}`);
      return;
    }
    
    let bufferSize: number = this.fileDescriptor.offset;
    let writeDataCallback = (buffer: ArrayBuffer) => {
      let options: Options = {
        offset: bufferSize,
        length: buffer.byteLength
      }
      fileIo.readSync(file.fd, buffer, options);
      bufferSize += buffer.byteLength;
    };
    
    this.audioRenderer.on('writeData', writeDataCallback);
    await this.audioRenderer.start();
    console.info('AudioRenderer started successfully');
  }

  async setupDeviceObserver(): Promise<void> {
    if (!this.audioRoutingManager) {
      return;
    }
    
    // 初次拉起AVCastPicker时需获取当前设备,刷新显示。
    let currentOutputDevice = this.audioRoutingManager.getPreferredOutputDeviceForRendererInfoSync(this.audioRendererInfo);
    this.changeOutputPickerShow(currentOutputDevice);
    
    // 可选监听当前发声设备切换回调。
    this.audioRoutingManager.on('preferOutputDeviceChangeForRendererInfo', this.audioRendererInfo, (desc: audio.AudioDeviceDescriptors) => {
      this.changeOutputPickerShow(desc);
    });
  }

  private changeOutputPickerShow(desc: audio.AudioDeviceDescriptors): void {
    if (!desc || !desc.length || !desc[0]) {
      return;
    }
    
    const deviceType = desc[0].deviceType;
    
    if (deviceType === 2) {
      this.outputPickerImage = $r('app.media.sound');
    } else if (deviceType === 7) {
      this.outputPickerImage = $r('app.media.bluetooth');
    } else {
      this.outputPickerImage = $r('app.media.earpiece');
    }
    
    console.info(`Output device changed to: ${deviceType}`);
  }

  async endCall(): Promise<void> {
    this.callStatus = '未通话';
    
    await this.stopRenderer();
    this.destroySession();
  }

  async stopRenderer(): Promise<void> {
    if (this.audioRenderer) {
      await this.audioRenderer.release();
      this.audioRenderer = undefined;
    }
    
    if (this.fileDescriptor) {
      await this.closeResource(this.audioSource);
      this.fileDescriptor = undefined;
    }
  }

  async closeResource(fileName: string): Promise<void> {
    if (this.context) {
      let mgr = this.context.resourceManager;
      await mgr.closeRawFd(fileName).then(() => {
        console.info('closeRawFd success fileName: ' + fileName);
      }).catch((error: BusinessError) => {
        console.error('closeRawFd err: ' + error);
      });
    }
  }

  destroySession(): void {
    // 通话结束销毁第一步创建的session。
    this.session?.destroy((err) => {
      if (err) {
        console.error(`Failed to destroy session. Code: ${err.code}, message: ${err.message}`);
      } else {
        console.info('Session destroyed successfully');
        this.session = undefined;
      }
    });
  }

  // 设备列表显示状态变化回调（可选）。
  private onOutputPickerStateChange(state: AVCastPickerState): void {
    if (state === AVCastPickerState.STATE_APPEARING) {
      console.info('Output picker starts showing.');
    } else if (state === AVCastPickerState.STATE_DISAPPEARING) {
      console.info('Output picker finishes presenting.');
    }
  }

  // 设备列表显示状态变化回调（可选）。
  private onInputPickerStateChange(state: AVCastPickerState): void {
    if (state === AVCastPickerState.STATE_APPEARING) {
      console.info('Input picker starts showing.');
    } else if (state === AVCastPickerState.STATE_DISAPPEARING) {
      console.info('Input picker finishes presenting.');
    }
  }

  @Builder
  OutputPickerBuilder() {
    Text($r('app.string.switch_OutputDevice'))
      .fontSize(14)
      .fontColor(Color.Black)
    
    Image(this.outputPickerImage)
      .size({ width: '100%', height: '100%' })
      .backgroundColor('#00000000')
      .fillColor(Color.Black)
  }

  @Builder
  InputPickerBuilder() {
    Text($r('app.string.switch_InputDevice'))
      .fontSize(14)
      .fontColor(Color.Black)
    
    Image(this.inputPickerImage)
      .size({ width: '100%', height: '100%' })
      .backgroundColor('#00000000')
      .fillColor(Color.Black)
  }

  build() {
    Column() {
      Text(this.callStatus)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })
      
      Row() {
        Column() {
          Text('输出设备')
            .fontSize(16)
          
          AVCastPicker({
            customPicker: (): void => this.OutputPickerBuilder(),
            onStateChange: this.onOutputPickerStateChange
          })
            .size({ height: 45, width: 45 })
            .id('AVCastPicker')
        }
        .width('50%')
        .alignItems(HorizontalAlign.Center)
        
        Column() {
          Text('输入设备')
            .fontSize(16)
          
          AVInputCastPicker({
            customPicker: this.InputPickerBuilder.bind(this),
            onStateChange: this.onInputPickerStateChange
          })
            .size({ height: 45, width: 45 })
            .id('AVInputCastPicker')
        }
        .width('50%')
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .margin({ top: 20, bottom: 20 })
      
      Row() {
        Button('开始通话')
          .onClick(async () => {
            await this.startCall();
          })
          .enabled(this.callStatus === '未通话')
        
        Button('结束通话')
          .onClick(async () => {
            await this.endCall();
          })
          .enabled(this.callStatus === '通话中')
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
    }
    .width('100%')
    .height('100%')
  }
}