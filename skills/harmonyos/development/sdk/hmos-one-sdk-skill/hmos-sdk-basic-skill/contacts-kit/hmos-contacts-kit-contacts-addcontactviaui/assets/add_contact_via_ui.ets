import { common } from '@kit.AbilityKit';
import { contact } from '@kit.ContactsKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct AddContactViaUIPage {
  @State message: string = '新建联系人示例';
  @State contactName: string = '';
  @State phoneNumber: string = '';
  @State resultMessage: string = '';

  build() {
    Column({ space: 20 }) {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      TextInput({ placeholder: '请输入联系人姓名' })
        .width('80%')
        .height(40)
        .onChange((value: string) => {
          this.contactName = value;
        })
      
      TextInput({ placeholder: '请输入电话号码' })
        .width('80%')
        .height(40)
        .type(InputType.PhoneNumber)
        .onChange((value: string) => {
          this.phoneNumber = value;
        })
      
      Button('打开新建联系人界面')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.addContactViaUI();
        })
      
      Text(this.resultMessage)
        .fontSize(16)
        .fontColor('#333333')
        .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  private async addContactViaUI(): Promise<void> {
    try {
      // 前置校验
      if (!this.contactName || !this.phoneNumber) {
        this.resultMessage = '请填写姓名和电话号码';
        return;
      }

      // 准备联系人信息
      const contactInfo: contact.Contact = {
        name: {
          fullName: this.contactName
        },
        phoneNumbers: [{
          phoneNumber: this.phoneNumber
        }]
      };

      // 获取context
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;

      // 调用addContactViaUI接口
      const promise = contact.addContactViaUI(context, contactInfo);
      const contactId = await promise;

      // 成功处理
      this.resultMessage = `成功新建联系人，ID: ${contactId}`;
      console.info(`Succeeded in add Contact via UI. Contact ID: ${contactId}`);

      // 清空输入框
      this.contactName = '';
      this.phoneNumber = '';

    } catch (error) {
      const err = error as BusinessError;
      
      // 错误处理
      switch (err.code) {
        case 401:
          this.resultMessage = '参数错误，请检查输入信息格式';
          console.error(`Parameter error. Code: ${err.code}, message: ${err.message}`);
          break;
        case 801:
          this.resultMessage = '系统能力不支持，请检查设备版本';
          console.error(`Capability not supported. Code: ${err.code}, message: ${err.message}`);
          break;
        case 16700001:
          this.resultMessage = '系统错误，请稍后重试';
          console.error(`General error. Code: ${err.code}, message: ${err.message}`);
          break;
        case 16700102:
          this.resultMessage = '设置联系人数据失败，请检查格式';
          console.error(`Failed to set value. Code: ${err.code}, message: ${err.message}`);
          break;
        case 16700103:
          this.resultMessage = '已取消新建联系人操作';
          console.info(`User cancelled. Code: ${err.code}, message: ${err.message}`);
          break;
        default:
          this.resultMessage = `操作失败: ${err.message}`;
          console.error(`Unknown error. Code: ${err.code}, message: ${err.message}`);
      }
    }
  }
}