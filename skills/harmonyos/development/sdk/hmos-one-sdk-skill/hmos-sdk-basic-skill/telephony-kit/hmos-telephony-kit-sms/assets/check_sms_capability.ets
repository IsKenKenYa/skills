import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CheckSmsCapability {
  build() {
    Column() {
      Button('检查短信能力')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.checkSmsCapability();
        })
      
      Button('获取默认SIM卡槽ID')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.getDefaultSlotId();
        })
      
      Button('获取默认SIM卡ID')
        .width('80%')
        .height(50)
        .margin({ top: 20 })
        .onClick(() => {
          this.getDefaultSimId();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
  
  checkSmsCapability(): void {
    // 检查设备短信能力
    const hasCapability = sms.hasSmsCapability();
    
    if (hasCapability) {
      console.info('设备支持短信功能');
      this.showSuccessDialog('设备支持短信发送和接收能力');
    } else {
      console.error('设备不支持短信功能');
      this.showErrorDialog('设备不支持短信功能，无法发送短信');
    }
  }
  
  getDefaultSlotId(): void {
    // 获取默认SIM卡槽ID（0或1）
    sms.getDefaultSmsSlotId()
      .then((slotId: number) => {
        console.info(`默认SIM卡槽ID: ${slotId}`); // 0或1
        const slotName = slotId === 0 ? '卡槽1' : '卡槽2';
        this.showSuccessDialog(`默认发送短信的SIM卡槽: ${slotName} (ID: ${slotId})`);
      })
      .catch((err: BusinessError) => {
        console.error(`获取SIM卡槽ID失败: ${err.message}`);
        this.showErrorDialog('获取默认SIM卡槽ID失败: ' + err.message);
      });
  }
  
  getDefaultSimId(): void {
    // 获取默认SIM卡ID
    sms.getDefaultSmsSimId()
      .then((simId: number) => {
        console.info(`默认SIM卡ID: ${simId}`);
        
        // 未插入SIM卡
        if (simId === -1) {
          this.showErrorDialog('未插入SIM卡，请先插入SIM卡');
        } else {
          this.showSuccessDialog(`默认SIM卡ID: ${simId}`);
        }
      })
      .catch((err: BusinessError) => {
        console.error(`获取SIM卡ID失败: ${err.message}`);
        
        if (err.code === 8300004) {
          this.showErrorDialog('未插入SIM卡');
        } else if (err.code === 8301001) {
          this.showErrorDialog('SIM卡未激活');
        } else {
          this.showErrorDialog('获取SIM卡ID失败: ' + err.message);
        }
      });
  }
  
  showSuccessDialog(message: string): void {
    AlertDialog.show({
      title: '检查结果',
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