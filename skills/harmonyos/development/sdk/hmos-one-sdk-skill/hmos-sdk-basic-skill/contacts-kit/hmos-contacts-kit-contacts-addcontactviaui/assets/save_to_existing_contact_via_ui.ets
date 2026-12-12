import { common } from '@kit.AbilityKit';
import { contact } from '@kit.ContactsKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SaveToExistingContactViaUIPage {
  @State message: string = '保存至已有联系人示例';
  @State contactId: number = -1;
  @State contactName: string = '';
  @State phoneNumber: string = '';
  @State resultMessage: string = '';

  build() {
    Column({ space: 20 }) {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Button('选择联系人')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.selectContact();
        })
      
      if (this.contactId !== -1) {
        Text(`已选择联系人ID: ${this.contactId}`)
          .fontSize(16)
          .fontColor('#666666')
      }
      
      TextInput({ placeholder: '请输入更新的姓名' })
        .width('80%')
        .height(40)
        .onChange((value: string) => {
          this.contactName = value;
        })
      
      TextInput({ placeholder: '请输入更新的电话号码' })
        .width('80%')
        .height(40)
        .type(InputType.PhoneNumber)
        .onChange((value: string) => {
          this.phoneNumber = value;
        })
      
      Button('保存至已有联系人')
        .width('80%')
        .height(50)
        .enabled(this.contactId !== -1)
        .onClick(() => {
          this.saveToExistingContactViaUI();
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

  private async selectContact(): Promise<void> {
    try {
      // 调用selectContacts让用户选择联系人
      const contacts = await contact.selectContacts();
      
      if (contacts && contacts.length > 0) {
        // 获取第一个选中的联系人
        this.contactId = contacts[0].id;
        this.contactName = contacts[0].name?.fullName || '';
        this.phoneNumber = contacts[0].phoneNumbers?.[0]?.phoneNumber || '';
        this.resultMessage = `已选择联系人: ${this.contactName}`;
      } else {
        this.resultMessage = '未选择联系人';
      }
    } catch (error) {
      const err = error as BusinessError;
      this.resultMessage = `选择联系人失败: ${err.message}`;
      console.error(`Failed to select contacts. Code: ${err.code}, message: ${err.message}`);
    }
  }

  private async saveToExistingContactViaUI(): Promise<void> {
    try {
      // 前置校验
      if (this.contactId === -1) {
        this.resultMessage = '请先选择联系人';
        return;
      }

      if (!this.contactName || !this.phoneNumber) {
        this.resultMessage = '请填写姓名和电话号码';
        return;
      }

      // 准备联系人信息（id必填）
      const contactInfo: contact.Contact = {
        id: this.contactId,
        name: {
          fullName: this.contactName
        },
        phoneNumbers: [{
          phoneNumber: this.phoneNumber
        }]
      };

      // 获取context
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;

      // 调用saveToExistingContactViaUI接口
      const promise = contact.saveToExistingContactViaUI(context, contactInfo);
      const resultContactId = await promise;

      // 成功处理
      this.resultMessage = `成功保存至联系人，ID: ${resultContactId}`;
      console.info(`Succeeded in save to existing Contact via UI. Contact ID: ${resultContactId}`);

      // 重置状态
      this.contactId = -1;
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
        case 16700101:
          this.resultMessage = '获取联系人数据失败';
          console.error(`Failed to get value. Code: ${err.code}, message: ${err.message}`);
          break;
        case 16700102:
          this.resultMessage = '设置联系人数据失败，请检查格式';
          console.error(`Failed to set value. Code: ${err.code}, message: ${err.message}`);
          break;
        case 16700103:
          this.resultMessage = '已取消保存联系人操作';
          console.info(`User cancelled. Code: ${err.code}, message: ${err.message}`);
          break;
        default:
          this.resultMessage = `操作失败: ${err.message}`;
          console.error(`Unknown error. Code: ${err.code}, message: ${err.message}`);
      }
    }
  }
}