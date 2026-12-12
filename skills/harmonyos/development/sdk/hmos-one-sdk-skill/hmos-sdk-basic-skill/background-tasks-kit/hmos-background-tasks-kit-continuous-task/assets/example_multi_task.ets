/**
 * 示例：申请多个长时任务（音视频播放 + 定位导航 + 蓝牙业务）
 * 功能：同时申请多种类型的长时任务
 * API版本：API 21+（支持最多10个长时任务）
 */

import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';

@Entry
@Component
struct MultiContinuousTaskExample {
  @State message: string = 'Multi-ContinuousTask Example';
  private context: Context | undefined = this.getUIContext().getHostContext();
  private taskIds: Array<number> = [];
  private notificationId: number = 0;

  // 申请多个长时任务
  async startMultipleContinuousTasks(): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    let wantAgentInfo: wantAgent.WantAgentInfo = {
      wants: [
        {
          bundleName: 'com.example.multiapp',
          abilityName: 'EntryAbility'
        }
      ],
      actionType: wantAgent.OperationType.START_ABILITY,
      requestCode: 0,
      actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
    };

    try {
      const wantAgentObj: WantAgent = await wantAgent.getWantAgent(wantAgentInfo);

      try {
        // 申请多个类型的长时任务（API 21+）
        let bgModes: Array<backgroundTaskManager.BackgroundMode> = [
          backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK,
          backgroundTaskManager.BackgroundMode.LOCATION,
          backgroundTaskManager.BackgroundMode.BLUETOOTH_INTERACTION
        ];

        const res: backgroundTaskManager.ContinuousTaskNotification =
          await backgroundTaskManager.startBackgroundRunning(this.context, {
            bgModes: bgModes,
            wantAgent: wantAgentObj
          });

        this.notificationId = res.notificationId;
        console.info(`StartBackgroundRunning succeeded, notificationId: ${res.notificationId}`);
        
        // 此处执行具体的长时任务逻辑
        this.startAllTasks();
        
      } catch (error) {
        const businessError = error as BusinessError;
        console.error(`Failed to startBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
      }
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to getWantAgent. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 取消所有长时任务
  async stopAllContinuousTasks(): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    try {
      await backgroundTaskManager.stopBackgroundRunning(this.context);
      console.info('StopBackgroundRunning succeeded');
      this.taskIds = [];
      
      // 结束所有长时任务
      this.stopAllTasks();
      
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to stopBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 取消指定ID的长时任务
  async stopSpecificContinuousTask(taskId: number): Promise<void> {
    if (!this.context) {
      console.error('Context is undefined');
      return;
    }

    try {
      await backgroundTaskManager.stopBackgroundRunning(this.context, taskId);
      console.info(`StopBackgroundRunning succeeded for taskId: ${taskId}`);
      
      // 从任务列表中移除
      this.taskIds = this.taskIds.filter(id => id !== taskId);
      
    } catch (error) {
      const businessError = error as BusinessError;
      console.error(`Failed to stopBackgroundRunning. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }

  // 执行所有长时任务的业务逻辑
  private startAllTasks(): void {
    console.info('Starting all continuous tasks...');
    // 实际应用中：
    // 1. 播放音频（AUDIO_PLAYBACK）
    // 2. 执行定位导航（LOCATION）
    // 3. 蓝牙数据传输（BLUETOOTH_INTERACTION）
  }

  // 结束所有长时任务
  private stopAllTasks(): void {
    console.info('Stopping all continuous tasks...');
    // 实际应用中：
    // 1. 暂停音频播放
    // 2. 停止定位导航
    // 3. 关闭蓝牙连接
  }

  build() {
    Row() {
      Column() {
        Text(this.message)
          .fontSize(50)
          .fontWeight(FontWeight.Bold)

        Button() {
          Text('申请多个长时任务')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
        }
        .type(ButtonType.Capsule)
        .margin({ top: 20 })
        .backgroundColor('#0D9FFB')
        .width(250)
        .height(40)
        .onClick(() => {
          this.startMultipleContinuousTasks();
        })

        Button() {
          Text('取消所有长时任务')
            .fontSize(25)
            .fontWeight(FontWeight.Bold)
        }
        .type(ButtonType.Capsule)
        .margin({ top: 20 })
        .backgroundColor('#FF5733')
        .width(250)
        .height(40)
        .onClick(() => {
          this.stopAllContinuousTasks();
        })

        if (this.notificationId > 0) {
          Text(`通知ID: ${this.notificationId}`)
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