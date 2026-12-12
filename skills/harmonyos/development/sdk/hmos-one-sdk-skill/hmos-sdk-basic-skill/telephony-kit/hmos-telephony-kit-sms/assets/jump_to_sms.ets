import { common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

class Contact {
  contactsName: string;
  telephone: number;
  
  constructor(contactsName: string, telephone: number) {
    this.contactsName = contactsName;
    this.telephone = telephone;
  }
}

@Entry
@Component
struct JumpToSms {
  private context = getContext(this) as common.UIAbilityContext;
  
  build() {
    Column() {
      Button('发送短信验证码')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.jumpToSmsApp('+8613300000000', '您的验证码是：123456，有效期5分钟');
        })
      
      Button('发送短信通知')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.jumpToSmsApp('+8613800000000', '您有新的订单，请及时处理');
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  jumpToSmsApp(phoneNumber: string, content: string): void {
    // 准备联系人和短信内容
    const contact = new Contact('收件人', parseInt(phoneNumber.replace('+86', '')));
    const params: Array<Object> = [contact];
    
    const want: Want = {
      bundleName: 'com.ohos.mms',
      abilityName: 'com.ohos.mms.MainAbility',
      parameters: {
        contactObjects: JSON.stringify(params),
        pageFlag: 'conversation',
        // 这里填写短信内容。
        content: content
      }
    };
    
    this.context.startAbilityForResult(want)
      .then((data) => {
        console.info('短信应用启动成功: ' + JSON.stringify(data));
      })
      .catch((err: BusinessError) => {
        console.error('启动短信应用失败: ' + err.message);
        // 降级处理：提示用户手动发送短信
        this.showErrorDialog('无法启动短信应用，请检查短信应用是否安装');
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