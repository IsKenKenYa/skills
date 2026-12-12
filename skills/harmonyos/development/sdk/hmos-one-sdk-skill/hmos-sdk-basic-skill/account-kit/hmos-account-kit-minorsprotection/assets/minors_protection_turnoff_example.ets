// 步骤1：导入 minorsProtection 模块及相关公共模块
import { minorsProtection } from '@kit.AccountKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { commonEventManager } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

const TAG = 'MinorsProtectionTurnOff';
const DOMAIN = 0x0000;

// 记录单独关闭的标记（userTurnOffFlag），便于应用重启后与系统重新联动
let userTurnOffFlag: boolean = false;

// verifyMinorsProtectionCredential 接口的错误处理函数
function dealVerifyAllError(error: BusinessError<Object>): void {
  hilog.error(DOMAIN, TAG, `Failed to verify. Code: ${error.code}, message: ${error.message}`);
  switch (error.code) {
    case 1009900002: // 未成年人模式未开启
      hilog.error(DOMAIN, TAG, 'Minors mode is not enabled.');
      break;
    case 1009900003: // 用户取消操作
      hilog.warn(DOMAIN, TAG, 'User canceled the operation.');
      break;
    case 1001502009: // 内部错误
      hilog.error(DOMAIN, TAG, 'Internal error occurred.');
      break;
    case 401: // 参数错误：Context 无效或类型不正确
      hilog.error(DOMAIN, TAG, 'Parameter error. Context is invalid.');
      break;
    default:
      hilog.error(DOMAIN, TAG, `Unknown error: ${error.message}`);
  }
}

// 步骤2：检查设备支持和未成年人模式状态（canIUse、supportMinorsMode、getMinorsProtectionInfoSync）
async function checkMinorsProtectionStatus(): Promise<boolean> {
  try {
    if (canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection')) {
      // 查询是否支持系统未成年人模式
      if (minorsProtection.supportMinorsMode()) {
        const minorsProtectionInfo: minorsProtection.MinorsProtectionInfo =
          minorsProtection.getMinorsProtectionInfoSync();
        // 获取未成年人模式开启状态
        const minorsProtectionMode: boolean = minorsProtectionInfo.minorsProtectionMode;
        // 如开发者有频繁使用到未成年人模式开启状态，这里则需缓存未成年人模式开启状态
        hilog.info(DOMAIN, TAG,
          `Succeeded in getting minorsProtectionMode is: ${minorsProtectionMode.valueOf()}`);
        
        // 未成年人模式已开启，获取年龄段信息
        if (minorsProtectionMode && minorsProtectionInfo.ageGroup) {
          const ageGroup: minorsProtection.AgeGroup = minorsProtectionInfo.ageGroup;
          // 根据年龄段刷新内容展示。如开发者有频繁使用到年龄段信息，这里则需缓存年龄段信息
          hilog.info(DOMAIN, TAG,
            `Age group: [${ageGroup.lowerAge}, ${ageGroup.upperAge})`);
        }
        
        return minorsProtectionMode;
      } else {
        hilog.info(DOMAIN, TAG,
          'The current device environment does not support the minors mode.');
        return false;
      }
    } else {
      hilog.info(DOMAIN, TAG,
        'The current device does not support the minors protection capability.');
      return false;
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG,
      `Failed to get minors protection status. errCode: ${error.code}, errMessage: ${error.message}`);
    return false;
  }
}

// 步骤5：关闭应用未成年人模式（推荐）— 验证家长凭据后仅关闭应用侧，系统模式保持开启
async function verifyAndTurnOffMinorsProtection(context: common.Context): Promise<boolean> {
  try {
    const minorsModeEnabled: boolean = await checkMinorsProtectionStatus();
    if (!minorsModeEnabled) {
      hilog.warn(DOMAIN, TAG, 'Minors mode is not enabled, cannot verify.');
      return false;
    }

    // 拉起未成年人模式密码验证页面，验证家长身份
    const verifyResult: boolean = await minorsProtection.verifyMinorsProtectionCredential(context);
    hilog.info(DOMAIN, TAG, `Succeeded in getting verify result is: ${verifyResult.valueOf()}`);

    if (verifyResult) {
      // 验证成功后，关闭应用的未成年人模式，同时记录单独关闭的标记为true，需要缓存该标记
      userTurnOffFlag = true;
      hilog.info(DOMAIN, TAG, 'Application minors mode turned off successfully.');
      return true;
    } else {
      hilog.warn(DOMAIN, TAG, 'Verification failed, minors mode password incorrect.');
      return false;
    }
  } catch (error) {
    const businessError: BusinessError<Object> = error as BusinessError<Object>;
    dealVerifyAllError(businessError);
    return false;
  }
}

// 步骤6：订阅未成年人模式开启/关闭公共事件，实时感知状态变化
function subscribeMinorsModeEvents(): void {
  // 订阅者信息
  const subscriber = commonEventManager.createSubscriber({
    events: [
      commonEventManager.CommonEventSupport.COMMON_EVENT_MINORSMODE_ON,
      commonEventManager.CommonEventSupport.COMMON_EVENT_MINORSMODE_OFF
    ]
  });

  // 订阅公共事件
  commonEventManager.subscribeCommonEvent(subscriber, (err, data) => {
    if (err) {
      hilog.error(DOMAIN, TAG, `Failed to subscribe event: ${err.message}`);
      return;
    }
    // 订阅到开启事件，可以调用获取年龄段的接口，根据年龄段刷新内容展示，同时如开发者有缓存年龄段或未成年人模式开启状态，则需要刷新缓存
    if (data.event === commonEventManager.CommonEventSupport.COMMON_EVENT_MINORSMODE_ON) {
      hilog.info(DOMAIN, TAG, 'Minors mode turned on.');
      if (!userTurnOffFlag) {
        const info = minorsProtection.getMinorsProtectionInfoSync();
        if (info.ageGroup) {
          hilog.info(DOMAIN, TAG,
            `Age group: [${info.ageGroup.lowerAge}, ${info.ageGroup.upperAge})`);
        }
      }
    } else if (data.event === commonEventManager.CommonEventSupport.COMMON_EVENT_MINORSMODE_OFF) {
      // 订阅到关闭事件，关闭当前应用的未成年人模式，刷新应用内容展示，取消年龄限制，如开发者有缓存未成年人模式开启状态，则需要刷新缓存
      hilog.info(DOMAIN, TAG, 'Minors mode turned off.');
      userTurnOffFlag = false;
    }
  });
}

// 取消订阅未成年人模式事件（unsubscribe 返回 void，仅支持回调形式，不支持 Promise）
function unsubscribeMinorsModeEvents(subscriber: commonEventManager.CommonEventSubscriber): void {
  commonEventManager.unsubscribeCommonEvent(subscriber, (err) => {
    if (err) {
      hilog.error(DOMAIN, TAG, `Failed to unsubscribe event: ${err.message}`);
    } else {
      hilog.info(DOMAIN, TAG, 'Unsubscribed minors mode events successfully.');
    }
  });
}

@Entry
@Component
struct MinorsProtectionTurnOffPage {
  private context: common.Context | null = null;
  private eventSubscriber: commonEventManager.CommonEventSubscriber | null = null;

  // 推荐在 aboutToAppear 生命周期中订阅事件、获取状态
  aboutToAppear(): void {
    this.context = this.getUIContext().getHostContext();
    subscribeMinorsModeEvents();
  }

  aboutToDisappear(): void {
    if (this.eventSubscriber) {
      unsubscribeMinorsModeEvents(this.eventSubscriber);
    }
  }

  build() {
    Column() {
      Text('关闭应用未成年人模式')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Button('验证并关闭未成年人模式')
        .width('80%')
        .height(50)
        .onClick(async () => {
          if (this.context) {
            const result: boolean = await verifyAndTurnOffMinorsProtection(this.context);
            if (result) {
              // 在界面上告知用户：仅关闭应用的未成年人模式，系统的未成年人模式仍保持开启
              AlertDialog.show({
                title: '提示',
                message: '应用的未成年人模式已关闭，系统的未成年人模式仍保持开启',
                confirm: {
                  value: '确定',
                  action: () => {}
                }
              });
            }
          } else {
            hilog.error(DOMAIN, TAG, 'Context is null, cannot verify.');
          }
        });

      Text(`关闭状态标记: ${userTurnOffFlag ? '已关闭' : '未关闭'}`)
        .fontSize(16)
        .margin({ top: 20 });

      Text('注意: 仅关闭应用的未成年人模式，系统的未成年人模式仍保持开启')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 10, bottom: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center);
  }
}
