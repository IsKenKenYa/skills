// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService, appPicker } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'ReleaseAppsRestrictionExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct ReleaseAppsRestrictionPage {
  @State selectedTokens: string[] = [];
  @State message: string = '';

  build() {
    Column() {
      Text('解除应用访问限制示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 });

      Button('获取用户授权')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.requestUserAuth();
        });

      Button('选择应用')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.startAppPicker();
        });

      Button('解除禁用清单限制')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.releaseBlocklistRestriction();
        });

      Button('解除许可清单限制')
        .width('80%')
        .margin({ bottom: 10 })
        .onClick(async () => {
          await this.releaseTrustlistRestriction();
        });

      Text(this.message)
        .fontSize(16)
        .margin({ top: 20 })
        .width('80%');
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  // 调用requestUserAuth拉起健康使用设备，校验开发者是否申请权限、用户是否授权
  async requestUserAuth(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await guardService.requestUserAuth(context);
      this.message = '用户授权成功';
      hilog.info(DOMAIN, TAG, 'requestUserAuth success');
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.message = `授权失败: ${err.message}`;
      hilog.error(DOMAIN, TAG, `requestUserAuth failed: ${err.code} - ${err.message}`);
    }
  }

  // 调用appPicker.startAppPicker拉起应用选择页，用户勾选后返回token数组
  async startAppPicker(): Promise<void> {
    try {
      const context = this.getUIContext().getHostContext();
      const tokens = await appPicker.startAppPicker(context, { appTokens: this.selectedTokens });
      this.selectedTokens = tokens;
      this.message = `已选择 ${tokens.length} 个应用`;
      hilog.info(DOMAIN, TAG, `startAppPicker success, selected ${tokens.length} apps`);
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.message = `选择应用失败: ${err.message}`;
      hilog.error(DOMAIN, TAG, `startAppPicker failed: ${err.code} - ${err.message}`);
    }
  }

  async releaseBlocklistRestriction(): Promise<void> {
    try {
      if (this.selectedTokens.length === 0) {
        this.message = '请先选择应用';
        return;
      }

      // 禁用清单：对appInfo内的应用做限制，解除时传入的限制类型必须与设置时对称
      const appInfo: guardService.AppInfo = {
        appTokens: this.selectedTokens
      };

      // 系统先判断传入应用是否被其他三方或健康使用设备策略管控，被管控的不解除，对剩余应用解除限制
      await guardService.releaseAppsRestriction(appInfo, guardService.RestrictionType.BLOCKLIST_TYPE);
      this.message = `成功解除 ${this.selectedTokens.length} 个应用的禁用清单限制`;
      hilog.info(DOMAIN, TAG, `releaseAppsRestriction (BLOCKLIST) success`);
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.handleReleaseError(err);
    }
  }

  async releaseTrustlistRestriction(): Promise<void> {
    try {
      if (this.selectedTokens.length === 0) {
        this.message = '请先选择应用';
        return;
      }

      // 许可清单：对appInfo外的应用做限制，解除时传入的限制类型必须与设置时对称
      const appInfo: guardService.AppInfo = {
        appTokens: this.selectedTokens
      };

      await guardService.releaseAppsRestriction(appInfo, guardService.RestrictionType.TRUSTLIST_TYPE);
      this.message = `成功解除 ${this.selectedTokens.length} 个应用的许可清单限制`;
      hilog.info(DOMAIN, TAG, `releaseAppsRestriction (TRUSTLIST) success`);
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      this.handleReleaseError(err);
    }
  }

  handleReleaseError(err: BusinessError): void {
    let errorMsg = '';
    switch (err.code) {
      case 201:
        errorMsg = '权限验证失败，请申请ohos.permission.MANAGE_SCREEN_TIME_GUARD权限';
        break;
      case 401:
        errorMsg = '参数错误，请检查应用token和限制类型';
        break;
      case 801:
        errorMsg = '设备不支持，仅支持Phone/Tablet设备';
        break;
      case 1019000001:
        errorMsg = '内部错误，请稍后重试';
        break;
      case 1019000002:
        errorMsg = '用户未授权，请先获取用户授权';
        break;
      case 1019000009:
        errorMsg = '无效参数，解除限制类型与限制类型不匹配';
        break;
      default:
        errorMsg = `未知错误: ${err.message}`;
        break;
    }
    this.message = errorMsg;
    hilog.error(DOMAIN, TAG, `releaseAppsRestriction failed: ${err.code} - ${err.message}`);
  }
}
