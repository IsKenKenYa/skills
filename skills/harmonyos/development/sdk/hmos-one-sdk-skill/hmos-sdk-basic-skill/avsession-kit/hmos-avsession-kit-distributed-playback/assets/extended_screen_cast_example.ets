import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { avSession } from '@kit.AVSessionKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class AbilityA extends UIAbility {
  private session: avSession.AVSession | undefined = undefined;
  private extCastDisplayInfo: avSession.CastDisplayInfo | undefined = undefined;

  // 注册监听可投屏设备变化事件
  private onCastDisplayChangedCallback = (castDisplayInfo: avSession.CastDisplayInfo) => {
    // 新增扩展屏,进入扩展屏显示
    if (this.extCastDisplayInfo === undefined && castDisplayInfo.state === avSession.CastDisplayState.STATE_ON) {
      console.info('Succeeded in opening the cast display');
      this.extCastDisplayInfo = castDisplayInfo;
      this.startExternalDisplay();
    } else if (this.extCastDisplayInfo?.id == castDisplayInfo.id) {
      this.extCastDisplayInfo = castDisplayInfo;
      // 扩展屏不可用，退出扩展屏显示
      if (castDisplayInfo.state === avSession.CastDisplayState.STATE_OFF) {
        console.info('Succeeded in closing the cast display');
        this.stopExternalDisplay();
        this.extCastDisplayInfo = undefined;
      }
    }
  };

  // 创建AVSession, 获取可用扩展屏投播设备并注册监听
  async initAVSession(context: Context): Promise<void> {
    try {
      this.session = await avSession.createAVSession(context, 'CastDisplay', 'video');
      this.session.on('castDisplayChange', this.onCastDisplayChangedCallback);
      
      // 获取当前系统可用的扩展屏显示设备
      const infoArr = await this.session.getAllCastDisplays();
      console.info(`Found ${infoArr.length} cast displays`);
      
      // 有多个扩展屏时可以提供用户选择，也可使用其中任一个作为扩展屏使用。
      if (infoArr.length > 0) {
        this.extCastDisplayInfo = infoArr[0];
        this.startExternalDisplay();
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`Failed to init AVSession. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 扩展屏启动UIAbilityB
  startExternalDisplay(): void {
    if (this.extCastDisplayInfo !== undefined &&
      this.extCastDisplayInfo.id !== 0 &&
      this.extCastDisplayInfo.state === avSession.CastDisplayState.STATE_ON) {
      const id = this.extCastDisplayInfo.id;
      console.info(`Succeeded in starting ability and the id of display is ${id}`);
      this.context.startAbility({
        bundleName: 'com.example.myapplication',
        abilityName: 'AbilityB'
      }, {
        displayId: id
      });
      AppStorage.setOrCreate('CastDisplayState', 1);
    }
  }

  // 停止使用扩展屏
  stopExternalDisplay(): void {
    AppStorage.setOrCreate('CastDisplayState', 0);
  }

  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    super.onCreate(want, launchParam);
    await this.initAVSession(this.context);
  }

  onDestroy(): void {
    this.stopExternalDisplay();
    // 去注册监听
    if (this.session) {
      this.session.off('castDisplayChange');
    }
  }
}