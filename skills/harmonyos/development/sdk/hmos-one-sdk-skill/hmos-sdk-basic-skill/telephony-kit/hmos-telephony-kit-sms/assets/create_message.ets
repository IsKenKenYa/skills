import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CreateMessage {
  build() {
    Column() {
      Button('创建短信实例（Promise）')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.createMessagePromise();
        })
      
      Button('创建短信实例（Callback）')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.createMessageCallback();
        })
      
      Button('解析短信信息')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.parseShortMessage();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  createMessagePromise(): void {
    const pdu: Array<number> = [
      0x01, 0x00, 0x05, 0x81, 0x01, 0x80, 0xF6,
      0x00, 0x00, 0x05, 0xE8, 0x32, 0x9B, 0xFD, 0x06
    ];
    const specification: string = '3gpp'; // 或 '3gpp2'
    
    // 方式1: 使用Promise
    sms.createMessage(pdu, specification)
      .then((shortMessage: sms.ShortMessage) => {
        console.info('创建短信实例成功');
        this.displayShortMessage(shortMessage);
      })
      .catch((err: BusinessError) => {
        console.error('创建短信实例失败: ' + err.message);
        this.showErrorDialog('创建短信实例失败: ' + err.message);
      });
  }
  
  createMessageCallback(): void {
    const pdu: Array<number> = [
      0x01, 0x00, 0x05, 0x81, 0x01, 0x80, 0xF6,
      0x00, 0x00, 0x05, 0xE8, 0x32, 0x9B, 0xFD, 0x06
    ];
    const specification: string = '3gpp'; // 或 '3gpp2'
    
    // 方式2: 使用callback
    sms.createMessage(pdu, specification, (err: BusinessError, shortMessage: sms.ShortMessage) => {
      if (err) {
        console.error('创建短信实例失败: ' + err.message);
        this.showErrorDialog('创建短信实例失败: ' + err.message);
        return;
      }
      
      console.info('创建短信实例成功');
      this.displayShortMessage(shortMessage);
    });
  }
  
  parseShortMessage(): void {
    const pdu: Array<number> = [
      0x01, 0x00, 0x05, 0x81, 0x01, 0x80, 0xF6,
      0x00, 0x00, 0x05, 0xE8, 0x32, 0x9B, 0xFD, 0x06
    ];
    const specification: string = '3gpp';
    
    sms.createMessage(pdu, specification)
      .then((message: sms.ShortMessage) => {
        const messageInfo = {
          '短信正文': message.visibleMessageBody,
          '发送者地址': message.visibleRawAddress,
          '短信类型': this.getMessageClassText(message.messageClass),
          '短信中心地址': message.scAddress,
          '协议标识': message.protocolId,
          '是否包含回复路径': message.hasReplyPath,
          '是否为替换短信': message.isReplaceMessage,
          '是否为状态报告': message.isSmsStatusReportMessage
        };
        
        const infoText = Object.entries(messageInfo)
          .map(([key, value]) => `${key}: ${value}`)
          .join('\n');
        
        this.showSuccessDialog(infoText);
      })
      .catch((err: BusinessError) => {
        this.showErrorDialog('解析失败: ' + err.message);
      });
  }
  
  displayShortMessage(shortMessage: sms.ShortMessage): void {
    console.info('=== 短信信息 ===');
    console.info('短信正文: ' + shortMessage.visibleMessageBody);
    console.info('发送者地址: ' + shortMessage.visibleRawAddress);
    console.info('短信类型: ' + this.getMessageClassText(shortMessage.messageClass));
    console.info('短信中心地址: ' + shortMessage.scAddress);
    console.info('协议标识: ' + shortMessage.protocolId);
    console.info('时间戳: ' + shortMessage.scTimestamp);
    console.info('是否包含回复路径: ' + shortMessage.hasReplyPath);
    console.info('是否为替换短信: ' + shortMessage.isReplaceMessage);
    console.info('是否为状态报告: ' + shortMessage.isSmsStatusReportMessage);
    
    const info = `短信正文: ${shortMessage.visibleMessageBody}\n发送者: ${shortMessage.visibleRawAddress}\n类型: ${this.getMessageClassText(shortMessage.messageClass)}`;
    this.showSuccessDialog(info);
  }
  
  getMessageClassText(messageClass: sms.ShortMessageClass): string {
    switch (messageClass) {
      case sms.ShortMessageClass.UNKNOWN:
        return '未知类型';
      case sms.ShortMessageClass.INSTANT_MESSAGE:
        return '即时消息';
      case sms.ShortMessageClass.OPTIONAL_MESSAGE:
        return '可选消息';
      case sms.ShortMessageClass.SIM_MESSAGE:
        return 'SIM卡消息';
      case sms.ShortMessageClass.FORWARD_MESSAGE:
        return '转发消息';
      default:
        return '未知';
    }
  }
  
  showSuccessDialog(message: string): void {
    AlertDialog.show({
      title: '短信信息',
      message: message,
      buttons: [
        {
          value: '确定',
          action: () => {}
        }
      ]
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