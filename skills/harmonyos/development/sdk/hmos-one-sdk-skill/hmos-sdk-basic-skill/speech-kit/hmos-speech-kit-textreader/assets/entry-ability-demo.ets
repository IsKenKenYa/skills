import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { WindowManager } from '@kit.SpeechKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class EntryAbility extends UIAbility {
  // 注意：onCreate 必须保留完整签名 (want, launchParam)，缺省参数在 strict 模式会报错
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
      // 2in1适配前置：在 onCreate 中创建全局状态变量，保证 SubAbility 的 AppStorage.link 能取到键
      AppStorage.setOrCreate('isReadyToStart', false);
      let eventHub = this.context.eventHub;
      // 2in1适配：注册 onShowPanel 事件回调（用于拉起 SubAbility）
      eventHub.on('onShowPanel', this.onShowPanel);
      console.info('Ability onCreate');
    } catch (err) {
      const error = err as BusinessError;
      console.error(`onCreate error: ${error.code}, message: ${error.message}`);
    }
  }

  onDestroy(): void {
    console.info('Ability onDestroy');
    let eventHub = this.context.eventHub;
    eventHub.off('onShowPanel');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('Ability onWindowStageCreate');
    WindowManager.setWindowStage(windowStage);
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        console.error(`Failed to load the content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info(`Succeeded in loading the content. Data: ${JSON.stringify(data)}.`);
    });
  }

  onWindowStageDestroy(): void {
    console.info('Ability onWindowStageDestroy');
  }

  onForeground(): void {
    console.info('Ability onForeground');
  }

  onBackground(): void {
    console.info('Ability onBackground');
  }

  onShowPanel = () => {
    let context: common.UIAbilityContext = this.context;
    let want: Want = {
      deviceId: '',
      bundleName: 'com.example.speechkit', // 需替换成实际应用包名
      abilityName: 'SubAbility',
      parameters: {
        info: 'From EntryAbility onShowPanel'
      }
    };
    
    context?.startAbility(want).then(() => {
      console.info('Succeeded in starting SubAbility');
    }).catch((e: BusinessError) => {
      console.error(`Failed to start SubAbility. Code: ${e.code}, message: ${e.message}`);
    });
  };
}