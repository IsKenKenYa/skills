import { avSession } from '@kit.AVSessionKit';
import { AVCastPicker, AVCastPickerState } from '@kit.AVSessionKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { http } from '@kit.NetworkKit';

@Entry
@Component
struct VideoCastExample {
  private session: avSession.AVSession | null = null;
  private castController: avSession.AVCastController | null = null;
  private currentPosition: number = 0;

  aboutToAppear() {
    this.createSession();
  }

  aboutToDisappear() {
    this.releaseCast();
  }

  async createSession() {
    try {
      // 创建的AVSession在基础播控与投播场景可以共用；'audio'代表音频应用，'video'代表视频应用。
      this.session = await avSession.createAVSession(getContext(this), 'video_cast_example', 'video');
      await this.session.activate();
      // 请按照如下参数设置，告知系统应用当前支持投播，才能成功投播。
      this.session.setExtras({
        requireAbilityList: ['url-cast'],
      });
      console.info(`Session created. sessionId: ${this.session.sessionId}`);
      this.setMetadata();
      this.registerCastListener();
      this.registerSessionListener();
    } catch (error) {
      console.error(`Create session failed: ${error}`);
    }
  }

  async setMetadata() {
    const metadata: avSession.AVMetadata = {
      assetId: 'VIDEO-EXAMPLE-001',
      title: '示例视频',
      subtitle: '视频投播演示',
      artist: '示例作者',
      // 发现Cast+ Stream 和 DLNA协议设备，TYPE_CAST_PLUS_STREAM为默认必选。
      filter: avSession.ProtocolType.TYPE_CAST_PLUS_STREAM | avSession.ProtocolType.TYPE_DLNA,
      mediaImage: 'https://example.com/video_cover.jpg',
    };
    await this.session?.setAVMetadata(metadata);
  }

  registerSessionListener() {
    this.session?.on('play', () => {
      console.info('Play command received');
    });
    this.session?.on('pause', () => {
      console.info('Pause command received');
    });
  }

  registerCastListener() {
    // 应用监听on('outputDeviceChange')回调，在收到设备切换到对端的信息时刷新应用内播放界面；可在回调中使用castCategory判断是否连接到远端设备。
    this.session?.on('outputDeviceChange', async (connectState: avSession.ConnectionState,
      device: avSession.OutputDeviceInfo) => {
      let currentDevice: avSession.DeviceInfo = device?.devices?.[0];
      if (currentDevice?.castCategory === avSession.AVCastCategory.CATEGORY_REMOTE &&
        connectState === avSession.ConnectionState.STATE_CONNECTED) {
        // 连接成功后通过session获取AVCastController，用于后期的投播控制。
        console.info(`Device connected: ${JSON.stringify(device)}`);
        this.castController = await this.session?.getAVCastController();
        this.startBackgroundTask();
        this.registerControllerListener();
        this.startCastPlayback();
      } else if (connectState === avSession.ConnectionState.STATE_DISCONNECTED) {
        console.info('Device disconnected');
        this.stopBackgroundTask();
        this.castController = null;
      }
    });
  }

  registerControllerListener() {
    // 应用监听对端或播控中心播放状态、实时进度和音量变化事件。
    this.castController?.on('playbackStateChange', 'all', (state: avSession.AVPlaybackState) => {
      if (state?.position?.elapsedTime) {
        // 进度变化，可以根据position来获取对端播放的进度。
        this.currentPosition = state.position.elapsedTime;
      }
      console.info(`Playback state: ${JSON.stringify(state)}`);
    });

    // 应用监听对端投播内容播放完毕事件。应用监听到此回调，可自动切换下一集投播。
    this.castController?.on('endOfStream', () => {
      console.info('End of stream reached');
      this.handleEndOfStream();
    });

    // 应用监听对端或播控中心上下一首/上下一集切换。
    this.castController?.on('playNext', () => {
      console.info('Play next video');
      this.playNextVideo();
    });

    this.castController?.on('playPrevious', () => {
      console.info('Play previous video');
      this.playPreviousVideo();
    });
  }

  async startCastPlayback() {
    let playItem: avSession.AVQueueItem = {
      itemId: 0,
      description: {
        assetId: 'VIDEO-EXAMPLE-001',
        title: '示例视频',
        artist: '示例作者',
        // 网络资源投播，设置mediaUri; 本地资源投播，将本地文件打开后，相关的文件描述符设置到fdSrc
        mediaUri: 'https://example.com/example_video.mp4',
        // 该字段大写，音频'AUDIO'，视频'VIDEO'
        mediaType: 'VIDEO',
        mediaSize: 1024000,
        // startPosition为投播当前进度，设置该字段可将本机播放进度同步到远端
        startPosition: this.currentPosition,
        // 投播资源播放时长，设置该字段可将本机播放时长同步到远端显示
        duration: 120000,
        albumCoverUri: 'https://example.com/video_cover.jpg',
        appName: '视频投播示例',
      }
    };

    try {
      // 准备播放，这个不会触发真正的播放，会进行加载和缓冲
      await this.castController?.prepare(playItem);
      console.info('Preparation done');
      // 启动播放，真正触发对端播放。请在Prepare成功后再调用start。
      await this.castController?.start(playItem);
      console.info('Playback started');
    } catch (error) {
      console.error(`Start cast playback failed: ${error}`);
    }
  }

  handleEndOfStream() {
    console.info('Handle end of stream - play next video');
    this.playNextVideo();
  }

  async playNextVideo() {
    let nextPlayItem: avSession.AVQueueItem = {
      itemId: 1,
      description: {
        assetId: 'VIDEO-EXAMPLE-002',
        title: '下一集视频',
        artist: '示例作者',
        mediaUri: 'https://example.com/next_video.mp4',
        mediaType: 'VIDEO',
        startPosition: 0,
        duration: 120000,
      }
    };

    try {
      await this.castController?.prepare(nextPlayItem);
      await this.castController?.start(nextPlayItem);
      console.info('Next video started');
    } catch (error) {
      console.error(`Play next video failed: ${error}`);
    }
  }

  async playPreviousVideo() {
    let prevPlayItem: avSession.AVQueueItem = {
      itemId: -1,
      description: {
        assetId: 'VIDEO-EXAMPLE-000',
        title: '上一集视频',
        mediaUri: 'https://example.com/prev_video.mp4',
        mediaType: 'VIDEO',
        startPosition: 0,
        duration: 120000,
      }
    };

    try {
      await this.castController?.prepare(prevPlayItem);
      await this.castController?.start(prevPlayItem);
      console.info('Previous video started');
    } catch (error) {
      console.error(`Play previous video failed: ${error}`);
    }
  }

  async sendPlayCommand() {
    // 应用向对端设备下发播放命令
    let command: avSession.AVCastControlCommand = { command: 'play' };
    try {
      await this.castController?.sendControlCommand(command);
      console.info('Play command sent');
    } catch (error) {
      console.error(`Send play command failed: ${error}`);
    }
  }

  async sendPauseCommand() {
    // 应用向对端设备下发暂停命令
    let command: avSession.AVCastControlCommand = { command: 'pause' };
    try {
      await this.castController?.sendControlCommand(command);
      console.info('Pause command sent');
    } catch (error) {
      console.error(`Send pause command failed: ${error}`);
    }
  }

  async seekToPosition(position: number) {
    // 应用调节对端设备进度
    let command: avSession.AVCastControlCommand = {
      command: 'seek',
      parameter: position
    };
    try {
      await this.castController?.sendControlCommand(command);
      console.info(`Seek to position ${position} sent`);
    } catch (error) {
      console.error(`Seek command failed: ${error}`);
    }
  }

  async setVolume(volume: number) {
    // 应用调节对端设备音量
    let command: avSession.AVCastControlCommand = {
      command: 'setVolume',
      parameter: volume
    };
    try {
      await this.castController?.sendControlCommand(command);
      console.info(`Set volume to ${volume} sent`);
    } catch (error) {
      console.error(`Set volume failed: ${error}`);
    }
  }

  // 申请投播长时任务，避免应用在投播时进入后台时被系统冻结，导致无法持续投播。
  startBackgroundTask() {
    let context = getContext(this);
    let wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: "com.example.videocast",
          abilityName: "EntryAbility",
        }
      ],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0,
      wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj) => {
      backgroundTaskManager.startBackgroundRunning(context,
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, wantAgentObj).then(() => {
        console.info('Background task started successfully');
      }).catch((error: BusinessError) => {
        console.error(`Start background task failed: ${error.code}, ${error.message}`);
      });
    });
  }

  stopBackgroundTask() {
    let context = getContext(this);
    backgroundTaskManager.stopBackgroundRunning(context).then(() => {
      console.info('Background task stopped successfully');
    }).catch((error: BusinessError) => {
      console.error(`Stop background task failed: ${error.code}, ${error.message}`);
    });
  }

  async releaseCast() {
    try {
      // 一般来说，应用退出时，而不希望继续投播，可以主动结束
      await this.session?.stopCasting();
      await this.session?.destroy();
      this.session = null;
      this.castController = null;
      console.info('Cast released successfully');
    } catch (error) {
      console.error(`Release cast failed: ${error}`);
    }
  }

  // 应用可以通过onStateChange接口监听组件拉起的面板的显示/消失状态，当面板显示时建议不要销毁AVCastPicker组件；当面板消失时，再根据业务需要隐藏AVCastPicker。
  private onPickerStateChange(state: AVCastPickerState) {
    if (state === AVCastPickerState.STATE_APPEARING) {
      console.info('Picker appearing');
    } else if (state === AVCastPickerState.STATE_DISAPPEARING) {
      console.info('Picker disappearing');
    }
  }

  build() {
    Column() {
      Row() {
        AVCastPicker({
          normalColor: Color.Blue,
          onStateChange: this.onPickerStateChange
        })
          .width('50vp')
          .height('50vp')
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding(20)

      Row() {
        Button('播放')
          .onClick(() => this.sendPlayCommand())
          .width(80)
          .height(40)

        Button('暂停')
          .onClick(() => this.sendPauseCommand())
          .width(80)
          .height(40)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .padding(10)

      Row() {
        Button('上一集')
          .onClick(() => this.playPreviousVideo())
          .width(80)
          .height(40)

        Button('下一集')
          .onClick(() => this.playNextVideo())
          .width(80)
          .height(40)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .padding(10)

      Slider({
        value: this.currentPosition,
        min: 0,
        max: 120000,
        step: 1000
      })
        .width('80%')
        .onChange((value: number) => {
          this.seekToPosition(value);
        })
    }
    .width('100%')
    .height('100%')
  }
}