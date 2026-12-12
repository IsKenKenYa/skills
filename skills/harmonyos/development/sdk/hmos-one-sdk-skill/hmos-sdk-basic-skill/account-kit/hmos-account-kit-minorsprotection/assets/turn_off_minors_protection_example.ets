// 步骤1：导入 minorsProtection 模块及相关公共模块
import { minorsProtection } from '@kit.AccountKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { commonEventManager } from '@kit.BasicServicesKit';

const TAG = 'MinorsProtection';
const DOMAIN = 0x0000;

@Entry
@Component
struct TurnOffMinorsProtectionPage {
  @State minorsProtectionMode: boolean = false;
  @State ageGroup: minorsProtection.AgeGroup | undefined = undefined;
  @State message: string = '';
  @State isProcessing: boolean = false;

  // 推荐在 aboutToAppear 生命周期中订阅事件、获取状态
  aboutToAppear() {
    this.checkMinorsProtectionStatus();
    this.subscribeMinorsModeEvents();
  }

  aboutToDisappear() {
    this.unsubscribeMinorsModeEvents();
  }

  // 步骤2：检查设备支持和未成年人模式状态（canIUse、supportMinorsMode、getMinorsProtectionInfoSync）
  checkMinorsProtectionStatus() {
    if (!canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection')) {
      this.message = '当前设备不支持未成年人保护模式';
      hilog.info(DOMAIN, TAG, 'Device does not support minors protection');
      return;
    }

    try {
      // 查询是否支持系统未成年人模式
      if (minorsProtection.supportMinorsMode()) {
        const info = minorsProtection.getMinorsProtectionInfoSync();
        // 获取未成年人模式开启状态
        this.minorsProtectionMode = info.minorsProtectionMode;
        // 如开发者有频繁使用到未成年人模式开启状态，这里则需缓存未成年人模式开启状态
        this.ageGroup = info.ageGroup;

        // 未成年人模式已开启，获取年龄段信息
        if (this.minorsProtectionMode) {
          this.message = '系统未成年人模式已开启';
          hilog.info(DOMAIN, TAG, `Minors mode is ON, ageGroup: ${JSON.stringify(this.ageGroup)}`);
        } else {
          // 未成年人模式未开启，应用需跟随系统未成年人模式，展示内容不做限制
          this.message = '系统未成年人模式未开启';
          hilog.info(DOMAIN, TAG, 'Minors mode is OFF');
        }
      } else {
        this.message = '当前设备环境不支持未成年人模式';
        hilog.info(DOMAIN, TAG, 'Device environment does not support minors mode');
      }
    } catch (error) {
      this.message = `获取状态失败: ${error.message}`;
      hilog.error(DOMAIN, TAG, `Failed to check status: code=${error.code}, message=${error.message}`);
    }
  }

  // 步骤4：关闭系统未成年人模式 — 调用 leadToTurnOffMinorsMode 引导用户关闭整个系统的未成年人模式
  turnOffMinorsProtection() {
    if (this.isProcessing) {
      hilog.warn(DOMAIN, TAG, 'Operation is already in progress');
      return;
    }

    if (!canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection')) {
      this.message = '当前设备不支持此接口';
      return;
    }

    try {
      // 查询是否支持系统未成年人模式
      if (!minorsProtection.supportMinorsMode()) {
        this.message = '当前设备环境不支持未成年人模式';
        return;
      }

      if (!this.minorsProtectionMode) {
        this.message = '未成年人模式已关闭，无需重复操作';
        return;
      }

      this.isProcessing = true;
      this.message = '正在引导用户关闭未成年人模式...';

      // 引导用户关闭系统的未成年人模式（此示例需在自定义组件实例中使用，并传入有效的Context上下文对象）
      minorsProtection.leadToTurnOffMinorsMode(this.getUIContext().getHostContext())
        .then(() => {
          // 接口调用完成，如需显示弹窗，请在此处处理
          this.isProcessing = false;
          this.minorsProtectionMode = false;
          this.ageGroup = undefined;
          this.message = '系统未成年人模式已关闭';
          hilog.info(DOMAIN, TAG, 'Successfully turned off minors mode');
        })
        .catch((error: BusinessError<Object>) => {
          this.isProcessing = false;
          this.handleTurnOffError(error);
        });
    } catch (error) {
      this.isProcessing = false;
      this.message = `调用失败: ${error.message}`;
      hilog.error(DOMAIN, TAG, `Exception: code=${error.code}, message=${error.message}`);
    }
  }

  // leadToTurnOffMinorsMode 接口的错误处理函数
  handleTurnOffError(error: BusinessError<Object>) {
    hilog.error(DOMAIN, TAG, `Failed to turn off: code=${error.code}, message=${error.message}`);

    switch (error.code) {
      case 1009900003: // 用户取消操作
        this.message = '用户取消了关闭操作';
        hilog.info(DOMAIN, TAG, 'User canceled the operation');
        break;
      case 1009900006: // 未成年人模式已经关闭
        this.message = '未成年人模式已经关闭';
        this.minorsProtectionMode = false;
        hilog.info(DOMAIN, TAG, 'Minors mode is already off');
        break;
      case 1009900011: // 服务不可用（隐私空间）
        this.message = '服务不可用，请退出隐私空间后重试';
        hilog.warn(DOMAIN, TAG, 'Service not available, user may be in privacy space');
        break;
      case 401: // 参数错误
        this.message = '参数错误，请检查调用方式';
        hilog.error(DOMAIN, TAG, 'Parameter error');
        break;
      case 1001502009: // 内部错误
        this.message = '内部错误，请重启设备后重试';
        hilog.error(DOMAIN, TAG, 'Internal error');
        break;
      default:
        this.message = `关闭失败: ${error.message}`;
        hilog.error(DOMAIN, TAG, `Unknown error: ${error.code}`);
        break;
    }
  }

  // 步骤6：订阅未成年人模式开启/关闭公共事件，实时感知状态变化
  subscribeMinorsModeEvents() {
    try {
      // 订阅到开启事件，可以调用获取年龄段的接口，根据年龄段刷新内容展示，同时如开发者有缓存年龄段或未成年人模式开启状态，则需要刷新缓存
      commonEventManager.subscribe('usual.event.MINORSMODE_ON', (data) => {
        hilog.info(DOMAIN, TAG, 'Received MINORSMODE_ON event');
        this.checkMinorsProtectionStatus();
      });

      // 订阅到关闭事件，关闭当前应用的未成年人模式，刷新应用内容展示，取消年龄限制，如开发者有缓存未成年人模式开启状态，则需要刷新缓存
      commonEventManager.subscribe('usual.event.MINORSMODE_OFF', (data) => {
        hilog.info(DOMAIN, TAG, 'Received MINORSMODE_OFF event');
        this.minorsProtectionMode = false;
        this.ageGroup = undefined;
        this.message = '系统未成年人模式已关闭';
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to subscribe events: ${error.message}`);
    }
  }

  // 取消订阅未成年人模式事件
  unsubscribeMinorsModeEvents() {
    try {
      commonEventManager.unsubscribe('usual.event.MINORSMODE_ON');
      commonEventManager.unsubscribe('usual.event.MINORSMODE_OFF');
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to unsubscribe events: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('关闭系统未成年人模式')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(`当前状态: ${this.message}`)
        .fontSize(16)
        .margin({ bottom: 10 });

      if (this.minorsProtectionMode && this.ageGroup) {
        Text(`年龄段: ${this.ageGroup.lowerAge}-${this.ageGroup.upperAge}岁`)
          .fontSize(14)
          .margin({ bottom: 20 });
      }

      Button(this.isProcessing ? '处理中...' : '关闭未成年人模式')
        .width('80%')
        .height(50)
        .enabled(!this.isProcessing && this.minorsProtectionMode)
        .onClick(() => {
          this.turnOffMinorsProtection();
        })
        .margin({ bottom: 20 });

      Button('刷新状态')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.checkMinorsProtectionStatus();
        })
        .margin({ bottom: 20 });

      if (!this.minorsProtectionMode) {
        Text('提示: 系统未成年人模式已关闭')
          .fontSize(14)
          .fontColor('#999999')
          .margin({ top: 20 });
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
}