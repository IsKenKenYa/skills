import { TextReader, WindowManager } from '@kit.SpeechKit';
import { emitter } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';

export default class SubAbility extends UIAbility {
  private link: SubscribedAbstractProperty<boolean> = AppStorage.link('isReadyToStart');

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    let info = want?.parameters?.info;
    console.info(`SubAbility onCreate, info: ${info}`);
  }

  onDestroy(): void {
    console.info('SubAbility onDestroy');
  }

  // 主窗口正在被创建，为此窗口设置主页面
  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('SubAbility onWindowStageCreate');
    WindowManager.setWindowStage(windowStage);
    
    let eventData: emitter.EventData = {
      data: {
        'state': 'publish'
      }
    };
    emitter.emit('onLoadSubAbility', eventData);
    this.link.set(true);
    console.debug(`onWindowStageCreate::isReadyToStart: ${AppStorage.get<boolean>('isReadyToStart')}`);
  }

  // 主窗口正在被销毁，隐藏面板并停止播放
  async onWindowStageDestroy(): Promise<void> {
    console.info('SubAbility onWindowStageDestroy');
    
    try {
      TextReader.hidePanel();
      await TextReader.stop();
      this.link.set(false);
      console.debug(`onWindowStageDestroy::isReadyToStart: ${AppStorage.get<boolean>('isReadyToStart')}`);
    } catch (e) {
      console.error(`onWindowStageDestroy fail, msg: ${e}`);
    }
  }

  onForeground(): void {
    console.info('SubAbility onForeground');
  }

  onBackground(): void {
    console.info('SubAbility onBackground');
  }
}