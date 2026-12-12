import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SendSmsSystem {
  build() {
    Column() {
      Button('发送文本短信')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.sendTextMessage('+8613300000000', '您的验证码是：123456，有效期5分钟');
        })
      
      Button('发送长短信')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          const longMessage = '这是一条超过160字符的长短信测试内容，用于验证系统自动拆分长短信的功能。长短信会被拆分为多条短信发送，接收方会自动合并显示。这是为了确保用户能够看到完整的短信内容。';
          this.sendTextMessage('+8613300000000', longMessage);
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  async sendTextMessage(phoneNumber: string, content: string): Promise<void> {
    try {
      // 检查设备能力
      const hasCapability = sms.hasSmsCapability();
      if (!hasCapability) {
        this.showErrorDialog('设备不支持短信功能');
        return;
      }
      
      // 获取SIM卡ID
      const simId = await sms.getDefaultSmsSimId();
      if (simId === -1) {
        this.showErrorDialog('未插入SIM卡，请先插入SIM卡');
        return;
      }
      
      const slotId = await sms.getDefaultSmsSlotId();
      
      // 定义回调函数
      const sendCallback = (err: BusinessError, data: sms.ISendShortMessageCallback) => {
        if (err) {
          console.error(`短信发送回调失败: ${err.message}`);
          this.handleSendError(err);
          return;
        }
        
        // 短信发送结果、存储已发送短信的URI和是否为长短信的最后一部分
        console.info(`短信发送结果: ${data.result}, URI: ${data.url}, 是否最后一部分: ${data.isLastPart}`);
        
        if (data.result === sms.SendSmsResult.SEND_SMS_SUCCESS) {
          this.showSuccessDialog('短信发送成功');
        } else {
          this.showErrorDialog('短信发送失败，请重试');
        }
      };
      
      // 短信送达结果回调，返回短信递送报告
      const deliveryCallback = (err: BusinessError, data: sms.IDeliveryShortMessageCallback) => {
        if (err) {
          console.error(`短信送达报告失败: ${err.message}`);
          return;
        }
        console.info('短信已送达，PDU: ' + JSON.stringify(data.pdu));
      };
      
      // 准备发送参数
      const options: sms.SendMessageOptions = {
        slotId: slotId, // 用于发送短信的SIM卡槽ID（0：卡槽1，1：卡槽2）
        destinationHost: phoneNumber, // 短信的发送地址
        content: content,
        sendCallback: sendCallback,
        deliveryCallback: deliveryCallback
      };
      
      await sms.sendShortMessage(options);
      console.info('短信发送请求已提交');
      
    } catch (err) {
      const error = err as BusinessError;
      console.error(`发送短信失败: ${error.message}`);
      this.handleSendError(error);
    }
  }
  
  handleSendError(err: BusinessError): void {
    switch (err.code) {
      case 201:
        this.showErrorDialog('权限被拒绝，需要系统应用权限');
        break;
      case 401:
        this.showErrorDialog('参数错误，请检查电话号码格式');
        break;
      case 8300001:
        this.showErrorDialog('无效的参数值');
        break;
      case 8300002:
        this.showErrorDialog('无法连接服务，请检查系统服务');
        break;
      case 8300003:
        this.showErrorDialog('系统内部错误，请重试');
        break;
      case 8300004:
        this.showErrorDialog('未插入SIM卡');
        break;
      case 8301001:
        this.showErrorDialog('SIM卡未激活');
        break;
      default:
        this.showErrorDialog('发送失败: ' + err.message);
    }
  }
  
  showSuccessDialog(message: string): void {
    AlertDialog.show({
      title: '发送结果',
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