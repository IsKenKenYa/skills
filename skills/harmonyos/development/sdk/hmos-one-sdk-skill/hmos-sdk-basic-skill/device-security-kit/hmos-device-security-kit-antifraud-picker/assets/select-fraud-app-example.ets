// 诈骗应用选择器示例（API 5.1.1(19)+）。
// 拉起诈骗应用选择器，获取用户选择的诈骗应用信息。需申请 ohos.permission.USE_FRAUD_APP_PICKER 受限权限（ACL）。
// 仅支持手机和平板设备，仅限反诈类应用使用。
import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "AntifraudPicker";
const DOMAIN = 0x0000;

@Entry
@Component
struct SelectFraudAppPage {
  @State selectedApps: antifraudPicker.SingleAntifraudAppInfo[] = [];
  @State isLoading: boolean = false;

  // 拉起诈骗应用选择器并获取用户选择的应用。maxSelectNumber 取值范围 1-50，不传默认50。
  async selectFraudApp() {
    this.isLoading = true;
    
    // context 必须为有效的 common.Context，通过 getUIContext().getHostContext() 获取
    let context = this.getUIContext().getHostContext() as common.Context;
    let options: antifraudPicker.AntifraudAppOptions = {
      maxSelectNumber: 5
    };

    try {
      hilog.info(DOMAIN, TAG, 'Start selecting fraud apps.');
      
      // 调用 selectFraudApp 拉起选择器，使用 Promise 异步回调返回诈骗应用结果
      const result: antifraudPicker.AntifraudAppResult = await antifraudPicker.selectFraudApp(context, options);
      
      hilog.info(DOMAIN, TAG, `Selected ${result.appInfo.length} fraud apps.`);
      
      this.selectedApps = result.appInfo;
      
      if (this.selectedApps.length === 0) {
        // 用户取消选择时返回空列表，不抛出异常
        hilog.warn(DOMAIN, TAG, 'User cancelled or no apps selected.');
        AlertDialog.show({
          title: '提示',
          message: '未选择应用或已取消'
        });
      } else {
        this.showSelectedApps();
      }
      
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `SelectFraudApp failed: ${e.code} ${e.message}`);
      this.handleError(e);
    } finally {
      this.isLoading = false;
    }
  }

  // 错误处理：201 权限校验失败；1017600001 未知异常；1017600002 不支持的设备类型；1017600003 参数检查失败
  handleError(error: BusinessError) {
    let message = '';
    
    switch (error.code) {
      case 201:
        message = '权限不足，请申请ohos.permission.USE_FRAUD_APP_PICKER权限';
        break;
      case 1017600001:
        message = '系统异常，请稍后重试';
        break;
      case 1017600002:
        message = '当前设备不支持此功能';
        break;
      case 1017600003:
        message = '参数错误，请检查输入';
        break;
      default:
        message = `未知错误: ${error.message}`;
    }
    
    AlertDialog.show({
      title: '错误',
      message: message
    });
  }

  showSelectedApps() {
    AlertDialog.show({
      title: '已选择应用',
      message: `共选择${this.selectedApps.length}个应用`,
      confirm: {
        value: '查看详情',
        action: () => {
          this.selectedApps.forEach((app, index) => {
            hilog.info(DOMAIN, TAG, `\nApp ${index + 1}:`);
            // label：用户视角的应用名称（如"时钟"）
            hilog.info(DOMAIN, TAG, `  应用名称: ${app.label}`);
            // bundleName：应用包名
            hilog.info(DOMAIN, TAG, `  包名: ${app.bundleName}`);
            // versionName：应用版本名称；versionCode：应用版本编码
            hilog.info(DOMAIN, TAG, `  版本: ${app.versionName} (${app.versionCode})`);
            // installTime：应用安装时间戳，单位毫秒
            hilog.info(DOMAIN, TAG, `  安装时间: ${new Date(app.installTime).toLocaleString()}`);
            // installSource：安装来源（pre-installed/ota/recovery/包名/unknown）
            hilog.info(DOMAIN, TAG, `  安装来源: ${app.installSource}`);
          });
        }
      }
    });
  }

  reportFraudApps() {
    if (this.selectedApps.length === 0) {
      AlertDialog.show({
        title: '提示',
        message: '请先选择要举报的应用'
      });
      return;
    }

    hilog.info(DOMAIN, TAG, `Reporting ${this.selectedApps.length} fraud apps...`);
    
    this.selectedApps.forEach(app => {
      hilog.info(DOMAIN, TAG, `Reporting app: ${app.bundleName}`);
      // TODO: 将应用信息提交到反诈平台
    });
    
    AlertDialog.show({
      title: '成功',
      message: '举报成功，感谢您的反馈'
    });
  }

  build() {
    Column() {
      Text('诈骗应用举报')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 30 })

      Button('选择诈骗应用')
        .width('80%')
        .height(50)
        .enabled(!this.isLoading)
        .onClick(() => {
          this.selectFraudApp();
        })
        .margin({ bottom: 20 })

      if (this.selectedApps.length > 0) {
        Text(`已选择 ${this.selectedApps.length} 个应用`)
          .fontSize(16)
          .margin({ bottom: 20 })

        List() {
          ForEach(this.selectedApps, (app: antifraudPicker.SingleAntifraudAppInfo, index: number) => {
            ListItem() {
              Row() {
                Text(`${index + 1}. ${app.label}`)
                  .fontSize(14)
                  .layoutWeight(1)
                Text(`v${app.versionName}`)
                  .fontSize(12)
                  .fontColor('#666666')
              }
              .width('100%')
              .padding(10)
              .backgroundColor('#F5F5F5')
              .borderRadius(5)
              .margin({ bottom: 10 })
            }
          })
        }
        .width('90%')
        .layoutWeight(1)
        .margin({ bottom: 20 })

        Button('提交举报')
          .width('80%')
          .height(50)
          .onClick(() => {
            this.reportFraudApps();
          })
      }

      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#007DFF')
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}