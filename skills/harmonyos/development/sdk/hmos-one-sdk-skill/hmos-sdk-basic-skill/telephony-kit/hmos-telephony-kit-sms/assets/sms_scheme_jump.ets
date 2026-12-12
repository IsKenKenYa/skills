import { common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SmsSchemeJump {
  private context = getContext(this) as common.UIAbilityContext;
  
  build() {
    Column() {
      Button('sms协议跳转（带内容）')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.jumpWithSmsScheme('+8613300000000', '您的验证码是：123456');
        })
      
      Button('sms协议跳转（无内容）')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.jumpWithSmsScheme('+8613800000000', '');
        })
      
      Button('sms协议跳转（多收件人）')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.jumpWithMultipleRecipients();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  jumpWithSmsScheme(phoneNumber: string, body: string): void {
    // 构造sms协议URL
    let smsUrl = `sms:${phoneNumber}`;
    
    if (body && body.length > 0) {
      smsUrl += `?body=${encodeURIComponent(body)}`;
    }
    
    const want: Want = {
      bundleName: 'com.ohos.mms',
      action: 'ohos.want.action.viewData',
      uri: smsUrl
    };
    
    this.context.startAbility(want)
      .then((data) => {
        console.info('sms协议跳转成功: ' + JSON.stringify(data));
      })
      .catch((err: BusinessError) => {
        console.error('sms协议跳转失败: ' + err.message);
        this.showErrorDialog('无法启动短信应用');
      });
  }
  
  jumpWithMultipleRecipients(): void {
    const phoneNumbers = '+8613300000000,+8613800000000';
    const smsUrl = `sms:${phoneNumbers}?body=${encodeURIComponent('群发短信内容')}`;
    
    const want: Want = {
      bundleName: 'com.ohos.mms',
      action: 'ohos.want.action.viewData',
      uri: smsUrl
    };
    
    this.context.startAbility(want)
      .then((data) => {
        console.info('群发短信跳转成功: ' + JSON.stringify(data));
      })
      .catch((err: BusinessError) => {
        console.error('群发短信跳转失败: ' + err.message);
      });
  }
  
  showErrorDialog(message: string): void {
    AlertDialog.show({
      title: '错误提示',
      message: message,
      buttons: [
        {
          value: '确定',
          action: () => {}
        }
      ]
    });
  }
}