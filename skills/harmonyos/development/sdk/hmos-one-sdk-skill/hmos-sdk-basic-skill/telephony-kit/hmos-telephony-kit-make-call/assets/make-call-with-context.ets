import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct MakeCallWithContext {
  @State phoneNumber: string = '138xxxxxxxx';
  @State message: string = '';
  private context: common.UIAbilityContext | null = null;

  aboutToAppear() {
    // 获取context（在UIAbility中）
    this.context = getContext(this) as common.UIAbilityContext;
  }

  build() {
    Column() {
      Text('拨打电话示例（带Context）')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      TextInput({ placeholder: '请输入电话号码', text: this.phoneNumber })
        .width('80%')
        .height(40)
        .margin({ bottom: 20 })
        .onChange((value: string) => {
          this.phoneNumber = value;
        });

      Button('拨打电话')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.makeCallWithContext();
        });

      Text(this.message)
        .fontSize(16)
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  makeCallWithContext() {
    if (!this.context) {
      this.message = '无法获取Context';
      console.error('无法获取Context');
      return;
    }

    // 检查设备能力
    const isSupport: boolean = call.hasVoiceCapability();
    
    if (!isSupport) {
      this.message = '设备不支持语音通话功能';
      console.error('设备不支持语音通话功能');
      return;
    }

    // 跳转到拨号界面并显示号码
    call.makeCall(this.context, this.phoneNumber).then(() => {
      this.message = '跳转拨号界面成功';
      console.info('makeCall success');
    }).catch((err: BusinessError) => {
      this.message = '拨打电话失败: ' + err.message;
      console.error('makeCall fail, promise: err->' + JSON.stringify(err));
    });
  }
}