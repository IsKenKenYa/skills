import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct MakeCallBasic {
  @State phoneNumber: string = '138xxxxxxxx';
  @State message: string = '';

  build() {
    Column() {
      Text('拨打电话示例')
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
          this.makeCall();
        });

      Text(this.message)
        .fontSize(16)
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  makeCall() {
    // 检查设备是否支持语音通话
    const isSupport: boolean = call.hasVoiceCapability();
    
    if (!isSupport) {
      this.message = '设备不支持语音通话功能';
      console.error('设备不支持语音通话功能');
      return;
    }

    // 跳转到拨号界面并显示号码
    call.makeCall(this.phoneNumber, (err: BusinessError) => {
      if (!err) {
        this.message = '跳转拨号界面成功';
        console.info('make call success.');
      } else {
        this.message = '拨打电话失败: ' + err.message;
        console.error('make call fail, err is:' + JSON.stringify(err));
      }
    });
  }
}