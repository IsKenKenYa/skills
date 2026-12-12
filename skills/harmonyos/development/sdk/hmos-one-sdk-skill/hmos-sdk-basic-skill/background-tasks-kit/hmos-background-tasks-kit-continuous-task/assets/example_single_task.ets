/**
 * 示例：申请单一长时任务（音视频播放）
 * 功能：在后台播放音频时申请长时任务，防止应用被挂起
 * API版本：API 9+，支持元服务（API 12+）
 */

import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
// 在元服务中，请删除WantAgent导入

@Entry
@Component
struct AudioPlaybackExample {
  @State message: string = 'ContinuousTask Example';
  private context: Context | undefined = this.getUIContext().getHostContext();
  private isPlaying: boolean = false;

  // 申请长时任务（音视频播放）
  async startContinuousTask(): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    let wantAgentInfo: wantAgent.WantAgentInfo = {
      // 点击通知后，将要执行的动作列表
      wants: [
        {
          bundleName: 'com.example.audioapp',
          abilityName: 'EntryAbility'
        }
      ],
      // 指定点击通知栏消息后的动作是拉起ability
      actionType: wantAgent.OperationType.START_ABILITY,
      // 使用者自定义的一个私有值
      requestCode: 0,
      // 点击通知后，动作执行属性
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    try {
      // 通过wantAgent模块获取WantAgent对象
      // 在元服务中：const wantAgentObj: object = await wantAgent.getWantAgent(wantAgentInfo);
      const wantAgentObj: WantAgent = await wantAgent.getWantAgent(wantAgentInfo);

      try {
        // 申请音视频播放类型长时任务
        await backgroundTaskManager.startBackgroundRunning(
          this.context,
          backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK,
          wantAgentObj
        );
        
        console.info('StartBackgroundRunning succeeded');
        this.isPlaying = true;
        
        // 此处执行具体的长时任务逻辑，如播放音频等
        // 系统会对业务场景的真实性进行检测，如果没有实际执行对应的业务，系统可能会取消对应的长时任务并挂起应用
        this.startAudioPlayback();
        
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`Failed to startBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
        
        // 根据错误码处理
        if (businessError.code === 201) {
          console.error('Permission denied. Please apply for ohos.permission.KEEP_BACKGROUND_RUNNING');
        } else if (businessError.code === 9800005) {
          console.error('Continuous task verification failed. Check backgroundModes declaration');
        }
      }
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to getWantAgent. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 取消长时任务
  async stopContinuousTask(): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    try {
      await backgroundTaskManager.stopBackgroundRunning(this.context);
      console.info('StopBackgroundRunning succeeded');
      this.isPlaying = false;
      
      // 此处结束具体的长时任务的执行
      // 后台播放音频的应用，在停止长时任务的同时，需要暂停或停止音频流，否则应用会被系统强制终止
      this.stopAudioPlayback();
      
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to stopBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 模拟音频播放（实际应用中应使用真实的音频播放API）
  private startAudioPlayback(): void {
    console.info('Starting audio playback...');
    // 实际应用中：
    // 1. 使用AVSession接入媒体会话服务（API 12+必须）
    // 2. 使用AVPlayer或AudioRenderer播放音频
    // 3. 监听音频暂停事件，暂停时取消长时任务
  }

  // 模拟停止音频播放
  private stopAudioPlayback(): void {
    console.info('Stopping audio playback...');
    // 实际应用中：
    // 1. 暂停或停止音频播放
    // 2. 取消AVSession会话
  }

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(50)
          .fontWeight(FontWeight.Bold)

        Button() {
          Text('申请长时任务')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
        }
        .type(ButtonType.Capsule)
        .margin({ top: 20 })
        .backgroundColor('#0D9FFB')
        .width(250)
        .height(40)
        .onClick(() => {
          this.startContinuousTask();
        })

        Button() {
          Text('取消长时任务')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
        }
        .type(ButtonType.Capsule)
        .margin({ top: 20 })
        .backgroundColor('#FF5733')
        .width(250)
        .height(40)
        .onClick(() => {
          this.stopContinuousTask();
        })

        if (this.isPlaying) {
          Text('长时任务运行中...')
            .fontSize(20)
            .margin({ top: 20 })
            .fontColor('#0D9FFB')
        }
      }
      .width('100%')
    }
    .height('100%')
  }
}