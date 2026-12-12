import { AVCastPicker, AVCastPickerState, avSession } from '@kit.AVSessionKit';
import { audio } from '@kit.AudioKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CustomStyleExample {
  @State message: string = '模拟通话';
  @State session: avSession.AVSession | undefined = undefined;
  @State audioRenderer: audio.AudioRenderer | undefined = undefined;
  @State context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  @State pickerImage: ResourceStr = $r('app.media.earpiece');
  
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
    await this.initSession();
    await this.startAudioRenderer();
    await this.selfObserverDevices();
  }

  async initSession(): Promise<void> {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      // 通话开始时创建voice_call类型的avsession。voice_call表示通话类型，如果不创建，将显示空列表。
      this.session = await avSession.createAVSession(context, 'voiptest', 'voice_call');
      console.info('AVSession created successfully');
    } catch (err) {
      let error = err as BusinessError;
      console.error(`AVSession create failed: Code: ${error.code}, message: ${error.message}`);
    }
  }

  async startAudioRenderer(): Promise<void> {
    try {
      this.audioRenderer = await audio.createAudioRenderer(this.audioRendererOptions);
      await this.audioRenderer.start();
      console.info('AudioRenderer started successfully');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`AudioRenderer create/start failed: Code: ${err.code}, message: ${err.message}`);
    }
  }

  async selfObserverDevices(): Promise<void> {
    let audioManager = audio.getAudioManager();
    let audioRoutingManager = audioManager.getRoutingManager();
    
    // 初次拉起AVCastPicker时需获取当前设备,刷新显示。
    let currentDevice = audioRoutingManager.getPreferredOutputDeviceForRendererInfoSync(this.audioRendererInfo);
    this.changePickerShow(currentDevice);
    
    // 监听当前发声设备切换，及时根据不同设备类型显示不同的样式。
    audioRoutingManager.on('preferOutputDeviceChangeForRendererInfo', this.audioRendererInfo, (desc: audio.AudioDeviceDescriptors) => {
      this.changePickerShow(desc);
    });
  }

  // 设备更新后刷新自定义资源pickerImage。
  private changePickerShow(desc: audio.AudioDeviceDescriptors): void {
    if (!desc || !desc.length || !desc[0]) {
      return;
    }
    
    const deviceType = desc[0].deviceType;
    
    if (deviceType === 2) {
      this.pickerImage = $r('app.media.sound');
    } else if (deviceType === 7) {
      this.pickerImage = $r('app.media.bluetooth');
    } else {
      this.pickerImage = $r('app.media.earpiece');
    }
    
    console.info(`Picker image changed for device type: ${deviceType}`);
  }

  // 设备列表显示状态变化回调（可选）。
  private onStateChange(state: AVCastPickerState): void {
    if (state === AVCastPickerState.STATE_APPEARING) {
      console.info('The picker starts showing.');
    } else if (state === AVCastPickerState.STATE_DISAPPEARING) {
      console.info('The picker finishes presenting.');
    }
  }

  @Builder
  ImageBuilder() {
    Text($r('app.string.switch_OutputDevice'))
      .fontSize(14)
      .fontColor(Color.Black)
    
    Image(this.pickerImage)
      .size({ width: '100%', height: '100%' })
      .backgroundColor('#00000000')
      .fillColor(Color.Black)
  }

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
        
        AVCastPicker({
          customPicker: (): void => this.ImageBuilder(),
          onStateChange: this.onStateChange
        })
          .size({ height: 45, width: 45 })
          .id('AVCastPicker')
        
        Button('结束通话')
          .onClick(async () => {
            await this.endCall();
          })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
    }
    .alignItems(VerticalAlign.Center)
    .width('100%')
    .height('100%')
  }

  async endCall(): Promise<void> {
    if (this.audioRenderer) {
      await this.audioRenderer.release();
      this.audioRenderer = undefined;
    }
    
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
}