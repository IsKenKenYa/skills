import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct MakeCallErrorHandling {
  @State phoneNumber: string = '138xxxxxxxx';
  @State message: string = '';
  @State errorDetail: string = '';

  build() {
    Column() {
      Text('拨打电话示例（完整错误处理）')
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
          this.makeCallWithErrorHandling();
        });

      Text(this.message)
        .fontSize(16)
        .margin({ top: 20 });

      if (this.errorDetail) {
        Text('错误详情: ' + this.errorDetail)
          .fontSize(14)
          .fontColor(Color.Red)
          .margin({ top: 10 });
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  makeCallWithErrorHandling() {
    try {
      // 检查设备能力
      const isSupport: boolean = call.hasVoiceCapability();
      
      if (!isSupport) {
        throw new Error('设备不支持语音通话');
      }

      if (!this.phoneNumber || this.phoneNumber.trim() === '') {
        throw new Error('电话号码为空');
      }

      const trimmedNumber = this.phoneNumber.trim();
      
      // 跳转到拨号界面并显示号码
      call.makeCall(trimmedNumber, (err: BusinessError) => {
        if (err) {
          this.handleMakeCallError(err);
        } else {
          this.message = '跳转拨号界面成功';
          this.errorDetail = '';
          console.info('跳转拨号界面成功');
        }
      });
    } catch (error) {
      const err = error as Error;
      this.message = '拨打电话失败';
      this.errorDetail = err.message;
      console.error('拨打电话失败：' + err.message);
    }
  }

  handleMakeCallError(err: BusinessError) {
    this.message = '拨打电话失败';
    
    // 根据错误码处理
    switch (err.code) {
      case 401:
        this.errorDetail = '参数错误：必填参数未指定或参数类型错误';
        console.error('参数错误：必填参数未指定或参数类型错误');
        break;
      case 8300001:
        this.errorDetail = '无效的参数值';
        console.error('无效的参数值');
        break;
      case 8300002:
        this.errorDetail = '操作失败，无法连接到服务';
        console.error('操作失败，无法连接到服务，请检查SIM卡是否插入');
        break;
      case 8300003:
        this.errorDetail = '系统内部错误';
        console.error('系统内部错误');
        break;
      case 8300999:
        this.errorDetail = '未知错误';
        console.error('未知错误');
        break;
      default:
        this.errorDetail = '其他错误：' + err.message;
        console.error('其他错误：' + err.message);
    }
  }
}