import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct SendDataSms {
  build() {
    Column() {
      Button('发送数据短信')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.sendDataMessage('+8613300000000', 1000);
        })
      
      Button('发送配置数据')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          const configData = [0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08];
          this.sendDataMessage('+8613300000000', 1000, configData);
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  async sendDataMessage(phoneNumber: string, port: number, customData?: Array<number>): Promise<void> {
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
        this.showErrorDialog('未插入SIM卡');
        return;
      }
      
      const slotId = await sms.getDefaultSmsSlotId();
      
      // 准备字节数组
      const dataContent: Array<number> = customData || [0x01, 0x02, 0x03, 0x04, 0x05];
      
      const sendCallback = (err: BusinessError, data: sms.ISendShortMessageCallback) => {
        if (err) {
          console.error(`数据短信发送失败: ${err.message}`);
          this.handleSendError(err);
          return;
        }
        
        console.info(`数据短信发送结果: ${data.result}, 是否最后一部分: ${data.isLastPart}`);
        
        if (data.result === sms.SendSmsResult.SEND_SMS_SUCCESS) {
          this.showSuccessDialog('数据短信发送成功');
        } else {
          this.showErrorDialog('数据短信发送失败');
        }
      };
      
      const deliveryCallback = (err: BusinessError, data: sms.IDeliveryShortMessageCallback) => {
        if (err) {
          console.error(`数据短信送达报告失败: ${err.message}`);
          return;
        }
        console.info('数据短信已送达');
      };
      
      const options: sms.SendMessageOptions = {
        slotId: slotId,
        destinationHost: phoneNumber,
        content: dataContent, // 字节数组（数据短信）
        destinationPort: port, // 数据短信必须指定端口
        sendCallback: sendCallback,
        deliveryCallback: deliveryCallback
      };
      
      await sms.sendShortMessage(options);
      console.info(`数据短信发送请求已提交，目标端口: ${port}`);
      
    } catch (err) {
      const error = err as BusinessError;
      console.error(`发送数据短信失败: ${error.message}`);
      this.handleSendError(error);
    }
  }
  
  handleSendError(err: BusinessError): void {
    switch (err.code) {
      case 201:
        this.showErrorDialog('权限被拒绝，需要系统应用权限');
        break;
      case 401:
        this.showErrorDialog('参数错误，请检查参数格式和端口值');
        break;
      case 8300001:
        this.showErrorDialog('无效的参数值');
        break;
      case 8300002:
        this.showErrorDialog('无法连接服务');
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