/**
 * 设置应用访问限制完整示例
 * 
 * 本示例展示如何调用Screen Time Guard Kit的setAppsRestriction接口
 * 设置应用访问限制，包含完整的错误处理和降级处理流程
 */

import { guardService } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'SetAppsRestrictionExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct SetAppsRestrictionExample {
  @State message: string = '应用访问限制设置';
  @State authStatus: guardService.AuthStatus = guardService.AuthStatus.AUTH_INIT;
  @State selectedAppTokens: string[] = [];
  @State restrictionType: guardService.RestrictionType = guardService.RestrictionType.BLOCKLIST_TYPE;
  @State resultMessage: string = '';

  build() {
    Column({ space: 20 }) {
      Text(this.message)
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
      
      Text(`授权状态: ${this.getAuthStatusText(this.authStatus)}`)
        .fontSize(16)
      
      Text(`选中的应用数量: ${this.selectedAppTokens.length}`)
        .fontSize(16)
      
      Text(`限制类型: ${this.getRestrictionTypeText(this.restrictionType)}`)
        .fontSize(16)
      
      if (this.resultMessage) {
        Text(this.resultMessage)
          .fontSize(14)
          .fontColor(Color.Red)
      }

      Row({ space: 10 }) {
        Button('检查授权状态')
          .onClick(() => this.checkAuthStatus())
        
        Button('请求授权')
          .onClick(() => this.requestUserAuth())
      }
      
      Button('选择应用')
        .onClick(() => this.selectApps())
      
      Row({ space: 10 }) {
        Button('禁用清单')
          .onClick(() => {
            this.restrictionType = guardService.RestrictionType.BLOCKLIST_TYPE;
          })
        
        Button('许可清单')
          .onClick(() => {
            this.restrictionType = guardService.RestrictionType.TRUSTLIST_TYPE;
          })
      }
      
      Button('设置应用访问限制')
        .onClick(() => this.setAppsRestriction())
        .enabled(this.selectedAppTokens.length > 0 || this.restrictionType === guardService.RestrictionType.TRUSTLIST_TYPE)
      
      Button('清除限制')
        .onClick(() => this.releaseAppsRestriction())
    }
    .width('100%')
    .padding(20)
  }

  private getAuthStatusText(status: guardService.AuthStatus): string {
    switch (status) {
      case guardService.AuthStatus.AUTH_INIT:
        return '初始状态';
      case guardService.AuthStatus.AUTH_GRANTED:
        return '已授权';
      case guardService.AuthStatus.AUTH_DENIED:
        return '已拒绝';
      default:
        return '未知';
    }
  }

  private getRestrictionTypeText(type: guardService.RestrictionType): string {
    return type === guardService.RestrictionType.BLOCKLIST_TYPE ? '禁用清单' : '许可清单';
  }

  /**
   * 检查用户授权状态
   */
  private async checkAuthStatus(): Promise<void> {
    try {
      const status = await guardService.getUserAuthStatus();
      this.authStatus = status;
      hilog.info(DOMAIN, TAG, `Auth status: ${status}`);
      this.resultMessage = `授权状态: ${this.getAuthStatusText(status)}`;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `checkAuthStatus failed, code: ${err.code}, message: ${err.message}`);
      this.resultMessage = `检查授权状态失败: ${err.message}`;
    }
  }

  /**
   * 请求用户授权
   * 注意：返回 boolean 以避免 ArkTS 在 await 后回读枚举 @State 成员触发的"类型无重叠"编译错误
   */
  private async requestUserAuth(): Promise<boolean> {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await guardService.requestUserAuth(context);
      this.authStatus = guardService.AuthStatus.AUTH_GRANTED;
      hilog.info(DOMAIN, TAG, 'requestUserAuth success');
      this.resultMessage = '用户授权成功';
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `requestUserAuth failed, code: ${err.code}, message: ${err.message}`);
      if (err.code === 1019000003) {
        this.authStatus = guardService.AuthStatus.AUTH_DENIED;
      }
      this.handleAuthError(err);
      return false;
    }
  }

  /**
   * 选择应用
   * 注意：这里需要调用startAppPicker接口，本示例简化处理
   */
  private async selectApps(): Promise<void> {
    try {
      // 实际应用中应该调用 guardService.startAppPicker()
      // 这里仅作为示例，使用模拟数据
      hilog.info(DOMAIN, TAG, 'Select apps - should call startAppPicker in real app');
      this.resultMessage = '请在实际应用中调用startAppPicker选择应用';
      
      // 模拟选中的应用token（实际应用中从startAppPicker返回）
      // this.selectedAppTokens = ['token1', 'token2', 'token3'];
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `selectApps failed: ${err.message}`);
      this.resultMessage = `选择应用失败: ${err.message}`;
    }
  }

  /**
   * 设置应用访问限制（带降级处理）
   */
  private async setAppsRestriction(): Promise<void> {
    try {
      // 检查授权状态
      if (this.authStatus !== guardService.AuthStatus.AUTH_GRANTED) {
        hilog.warn(DOMAIN, TAG, 'User not authorized, requesting authorization...');
        const granted: boolean = await this.requestUserAuth();
        if (!granted) {
          this.resultMessage = '用户未授权，无法设置限制';
          return;
        }
      }

      // 构造appInfo参数，appTokens需通过appPicker.startAppPicker获取
      const appInfo: guardService.AppInfo = { 
        appTokens: this.selectedAppTokens 
      };

      // 调用setAppsRestriction接口，限制类型为禁用清单时对应用数组中的应用做限制，许可清单时对应用数组以外的应用做限制
      await guardService.setAppsRestriction(appInfo, this.restrictionType);
      
      hilog.info(DOMAIN, TAG, 'setAppsRestriction success');
      this.resultMessage = `应用访问限制设置成功 - ${this.getRestrictionTypeText(this.restrictionType)}模式，应用数量: ${this.selectedAppTokens.length}`;
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `setAppsRestriction failed, code: ${err.code}, message: ${err.message}`);
      this.handleSetAppsRestrictionError(err);
    }
  }

  /**
   * 解除应用访问限制
   */
  private async releaseAppsRestriction(): Promise<void> {
    try {
      // 解除时传入的限制类型与appTokens必须与设置时对称，系统仅解除本应用设置的限制
      const appInfo: guardService.AppInfo = { 
        appTokens: this.selectedAppTokens 
      };
      
      await guardService.releaseAppsRestriction(appInfo, this.restrictionType);
      
      hilog.info(DOMAIN, TAG, 'releaseAppsRestriction success');
      this.resultMessage = '应用访问限制已解除';
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, `releaseAppsRestriction failed: ${err.message}`);
      this.resultMessage = `解除限制失败: ${err.message}`;
    }
  }

  /**
   * 处理授权错误
   */
  private handleAuthError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        this.resultMessage = '权限验证失败，请检查module.json5权限声明';
        break;
      case 401:
        this.resultMessage = '参数错误，请检查传入的context';
        break;
      case 801:
        this.resultMessage = '设备不支持，仅支持Phone/Tablet设备';
        break;
      case 1019000001:
        this.resultMessage = '内部错误，请稍后重试';
        break;
      case 1019000003:
        this.resultMessage = '用户取消授权';
        this.authStatus = guardService.AuthStatus.AUTH_DENIED;
        break;
      default:
        this.resultMessage = `授权失败: ${error.message}`;
    }
  }

  /**
   * 处理setAppsRestriction错误
   */
  private handleSetAppsRestrictionError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        this.resultMessage = '权限验证失败，请声明ohos.permission.MANAGE_SCREEN_TIME_GUARD权限';
        break;
      case 401:
        this.resultMessage = '参数错误，请检查appInfo和restrictionType';
        break;
      case 801:
        this.resultMessage = '设备不支持，仅支持Phone/Tablet设备';
        break;
      case 1019000001:
        this.resultMessage = '内部错误，请稍后重试';
        break;
      case 1019000002:
        this.resultMessage = '用户未授权，请先调用requestUserAuth';
        break;
      case 1019000009:
        this.resultMessage = '无效参数，请检查应用token有效性';
        break;
      default:
        this.resultMessage = `设置限制失败: ${error.message}`;
    }
  }
}