// 超级隐私模式页面生命周期订阅示例（API 6.0.2(22)+）。
// 在 ArkUI 组件中通过 on/off('superPrivacyModeChange') 订阅/取消订阅状态改变事件。
// 建议在页面生命周期内管理订阅，aboutToAppear 订阅、aboutToDisappear 取消订阅，避免内存泄漏。
import { superPrivacyMode } from '@kit.DeviceSecurityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = "SuperPrivacyModePage";

let isSubscribed = false;

// 超级隐私模式状态改变回调，mode 为 SuperPrivacyMode 枚举：OFF/ON_WHEN_FOLDED/ALWAYS_ON
const superPrivacyChangedCallback = (mode: superPrivacyMode.SuperPrivacyMode): void => {
  try {
    hilog.info(DOMAIN, TAG, `Super privacy mode changed to: ${mode}`);
    
    switch (mode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        hilog.info(DOMAIN, TAG, 'Mode OFF - sensitive features enabled');
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        hilog.info(DOMAIN, TAG, 'Mode ON_WHEN_FOLDED - folded protection');
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        hilog.info(DOMAIN, TAG, 'Mode ALWAYS_ON - always protection');
        break;
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Callback error: ${JSON.stringify(error)}`);
  }
};

// 订阅超级隐私模式状态改变事件，调用 superPrivacyMode.on('superPrivacyModeChange', callback)
function subscribeSuperPrivacyMode(): void {
  if (isSubscribed) {
    return;
  }
  
  try {
    superPrivacyMode.on('superPrivacyModeChange', superPrivacyChangedCallback);
    isSubscribed = true;
    hilog.info(DOMAIN, TAG, 'Subscribed successfully');
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Subscribe failed: ${error}`);
  }
}

// 取消订阅，需传入与订阅时相同的回调函数引用，否则会导致回调未成功注销
function unsubscribeSuperPrivacyMode(): void {
  if (!isSubscribed) {
    return;
  }
  
  try {
    superPrivacyMode.off('superPrivacyModeChange', superPrivacyChangedCallback);
    isSubscribed = false;
    hilog.info(DOMAIN, TAG, 'Unsubscribed successfully');
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Unsubscribe failed: ${error}`);
  }
}

@Entry
@Component
struct SuperPrivacyModePage {
  @State currentMode: string = 'Unknown';
  @State isDeviceSupported: boolean = false;
  
  // 页面显示时查询当前状态并订阅状态改变事件
  async aboutToAppear(): void {
    hilog.info(DOMAIN, TAG, 'Page appearing - checking device support');
    
    try {
      // 调用 getSuperPrivacyMode() 查询当前超级隐私模式状态
      const mode = await superPrivacyMode.getSuperPrivacyMode();
      this.isDeviceSupported = true;
      this.updateModeDisplay(mode);
      subscribeSuperPrivacyMode();
    } catch (error) {
      const err = error as Error;
      // 1006200005 表示设备不支持超级隐私模式
      if (err?.message?.includes('1006200005')) {
        this.isDeviceSupported = false;
        this.currentMode = 'Device Not Supported';
        hilog.warn(DOMAIN, TAG, 'Device does not support Super Privacy Mode');
      } else {
        hilog.error(DOMAIN, TAG, `Check failed: ${err?.message}`);
      }
    }
  }
  
  // 页面消失时取消订阅，释放资源
  aboutToDisappear(): void {
    hilog.info(DOMAIN, TAG, 'Page disappearing - unsubscribing');
    unsubscribeSuperPrivacyMode();
  }
  
  updateModeDisplay(mode: superPrivacyMode.SuperPrivacyMode): void {
    switch (mode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        this.currentMode = 'OFF (Sensitive Features Enabled)';
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        this.currentMode = 'ON_WHEN_FOLDED (Folded Protection)';
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        this.currentMode = 'ALWAYS_ON (Always Protection)';
        break;
      default:
        this.currentMode = `Unknown (${mode})`;
    }
  }
  
  build() {
    Column() {
      Text('Super Privacy Mode Monitor')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });
      
      if (!this.isDeviceSupported) {
        Text('Device does not support Super Privacy Mode')
          .fontSize(18)
          .fontColor(Color.Red)
          .margin({ top: 20 });
      } else {
        Text('Current Mode:')
          .fontSize(18)
          .margin({ top: 10 });
        
        Text(this.currentMode)
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .margin({ top: 10, bottom: 20 });
        
        Text('Subscription Status: Active')
          .fontSize(16)
          .fontColor(Color.Green)
          .margin({ top: 20 });
        
        Text('The page will unsubscribe when hidden')
          .fontSize(14)
          .fontColor(Color.Gray)
          .margin({ top: 10 });
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
}