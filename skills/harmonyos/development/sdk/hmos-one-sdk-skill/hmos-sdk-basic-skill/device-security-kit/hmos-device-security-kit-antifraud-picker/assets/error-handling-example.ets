// 诈骗应用选择器错误处理与重试示例（API 5.1.1(19)+）。
// 提供带重试机制和降级方案的错误处理模式，需申请 ohos.permission.USE_FRAUD_APP_PICKER 受限权限（ACL）。
import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "FraudAppErrorHandler";
const DOMAIN = 0x0000;

// 诈骗应用选择器，带重试机制（最多3次，延迟1秒）和降级方案
export class FraudAppSelector {
  private static readonly MAX_RETRY_COUNT = 3;
  private static readonly RETRY_DELAY = 1000;

  // 带重试的诈骗应用选择。权限错误和设备不支持不重试，未知错误重试，失败后降级为手动输入
  static async selectFraudAppWithRetry(
    context: common.Context,
    maxSelectNumber: number = 5
  ): Promise<antifraudPicker.AntifraudAppResult | null> {
    let retryCount = 0;

    while (retryCount < this.MAX_RETRY_COUNT) {
      try {
        const result = await this.doSelectFraudApp(context, maxSelectNumber);
        return result;
      } catch (err) {
        const error = err as BusinessError;
        const shouldRetry = await this.handleSelectError(error, retryCount);
        
        if (!shouldRetry) {
          return null;
        }
        
        retryCount++;
        if (retryCount < this.MAX_RETRY_COUNT) {
          hilog.warn(DOMAIN, TAG, `Retrying ${retryCount}/${this.MAX_RETRY_COUNT}...`);
          await this.delay(this.RETRY_DELAY);
        }
      }
    }

    hilog.error(DOMAIN, TAG, 'Max retry count reached. Fallback to manual input.');
    this.showManualInputDialog();
    return null;
  }

  // 调用 selectFraudApp 拉起选择器，maxSelectNumber 取值范围 1-50，不传默认50
  private static async doSelectFraudApp(
    context: common.Context,
    maxSelectNumber: number
  ): Promise<antifraudPicker.AntifraudAppResult> {
    const options: antifraudPicker.AntifraudAppOptions = {
      maxSelectNumber: maxSelectNumber
    };

    hilog.info(DOMAIN, TAG, 'Starting fraud app selection...');
    
    const result = await antifraudPicker.selectFraudApp(context, options);
    
    if (!result || !result.appInfo) {
      hilog.warn(DOMAIN, TAG, 'No fraud apps selected.');
      return { appInfo: [] };
    }

    hilog.info(DOMAIN, TAG, `Successfully selected ${result.appInfo.length} fraud apps.`);
    return result;
  }

  // 错误处理：201 权限校验失败（不重试）；1017600001 未知异常（重试）；1017600002 不支持的设备类型（不重试）；1017600003 参数检查失败（不重试）
  private static async handleSelectError(error: BusinessError, retryCount: number): Promise<boolean> {
    hilog.error(DOMAIN, TAG, `Error code: ${error.code}, message: ${error.message}`);

    switch (error.code) {
      case 201:
        await this.handlePermissionError();
        return false;

      case 1017600001:
        return await this.handleUnknownError(retryCount);

      case 1017600002:
        await this.handleUnsupportedDeviceError();
        return false;

      case 1017600003:
        await this.handleParameterError();
        return false;

      default:
        hilog.error(DOMAIN, TAG, `Unhandled error: ${error.code}`);
        await this.showGenericErrorDialog(error.message);
        return false;
    }
  }

  // 201 权限校验失败：需申请 ohos.permission.USE_FRAUD_APP_PICKER 受限权限
  private static async handlePermissionError(): Promise<void> {
    hilog.error(DOMAIN, TAG, 'Permission denied. ohos.permission.USE_FRAUD_APP_PICKER is required.');
    
    AlertDialog.show({
      title: '权限不足',
      message: '应用缺少必要的权限，无法使用此功能。请联系开发者申请权限。',
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }

  private static async handleUnknownError(retryCount: number): Promise<boolean> {
    if (retryCount < this.MAX_RETRY_COUNT - 1) {
      hilog.warn(DOMAIN, TAG, 'Unknown error occurred. Will retry...');
      return true;
    }

    hilog.error(DOMAIN, TAG, 'Unknown error persisted after retries.');
    
    AlertDialog.show({
      title: '系统异常',
      message: '发生未知错误，请稍后重试。如果问题持续存在，请联系客服。',
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
    
    return false;
  }

  private static async handleUnsupportedDeviceError(): Promise<void> {
    hilog.error(DOMAIN, TAG, 'Device type not supported. Only phones and tablets are supported.');
    
    AlertDialog.show({
      title: '设备不支持',
      message: '当前设备不支持此功能，仅支持手机和平板设备。',
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }

  private static async handleParameterError(): Promise<void> {
    hilog.error(DOMAIN, TAG, 'Parameter verification failed.');
    
    AlertDialog.show({
      title: '参数错误',
      message: '请求参数有误，请检查后重试。',
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }

  private static async showGenericErrorDialog(message: string): Promise<void> {
    AlertDialog.show({
      title: '错误',
      message: `发生错误: ${message}`,
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }

  private static showManualInputDialog(): void {
    hilog.info(DOMAIN, TAG, 'Showing manual input dialog as fallback.');
    
    AlertDialog.show({
      title: '手动输入',
      message: '选择功能暂时不可用，您可以手动输入应用信息进行举报。',
      confirm: {
        value: '去输入',
        action: () => {
          // TODO: 跳转到手动输入页面
        }
      },
      cancel: {
        value: '取消',
        action: () => {}
      }
    });
  }

  private static delay(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}

export async function selectFraudApp(context: common.Context): Promise<antifraudPicker.AntifraudAppResult | null> {
  return await FraudAppSelector.selectFraudAppWithRetry(context, 5);
}