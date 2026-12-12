import { call, observer } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct MakeCallWithObserver {
  @State phoneNumber: string = '138xxxxxxxx';
  @State message: string = '';
  @State callState: string = '未知';
  @State callNumber: string = '';

  aboutToAppear() {
    this.subscribeCallStateChange();
  }

  aboutToDisappear() {
    this.unsubscribeCallStateChange();
  }

  build() {
    Column() {
      Text('拨打电话示例（订阅通话状态）')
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

      Text('通话状态: ' + this.callState)
        .fontSize(16)
        .margin({ top: 10 });

      Text('通话号码: ' + this.callNumber)
        .fontSize(16)
        .margin({ top: 10 });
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

  subscribeCallStateChange() {
    // 定义卡槽ID
    interface SlotId {
      slotId: number;
    }

    // 定义通话状态回调数据结构
    interface CallStateCallback {
      state: call.CallState;
      number: string;
    }

    // 订阅通话状态变化
    const slotId: SlotId = { slotId: 0 };

    observer.on('callStateChange', slotId, (data: CallStateCallback) => {
      console.info('call state change, data is:' + JSON.stringify(data));
      
      // 根据通话状态处理逻辑
      switch (data.state) {
        case call.CallState.CALL_STATE_IDLE:
          this.callState = '没有正在进行的呼叫';
          break;
        case call.CallState.CALL_STATE_RINGING:
          this.callState = '来电正在振铃';
          break;
        case call.CallState.CALL_STATE_OFFHOOK:
          this.callState = '通话中或呼叫保持状态';
          break;
        case call.CallState.CALL_STATE_UNKNOWN:
          this.callState = '无效状态';
          break;
        default:
          this.callState = '其他状态';
      }
      
      this.callNumber = data.number || '未知';
    });
  }

  unsubscribeCallStateChange() {
    observer.off('callStateChange');
  }
}