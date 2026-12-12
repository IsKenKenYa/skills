import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CancelAuthorizationExample {
  // 取消所有用户授权，撤销数据访问权限
  async cancelAuthorization() {
    try {
      await healthStore.cancelAuthorizations();

      hilog.info(0x0000, 'CancelAuthorizationExample', 'Succeeded in canceling authorization.');

      AlertDialog.show({
        title: '取消授权成功',
        message: '已成功取消所有用户授权，应用将无法访问运动健康数据',
        confirmText: '确定',
        onConfirm: () => {
          hilog.info(0x0000, 'CancelAuthorizationExample', 'User confirmed cancellation');
        }
      });

    } catch (err) {
      const error: BusinessError = err as BusinessError;
      hilog.error(0x0000, 'CancelAuthorizationExample', `Failed to cancel authorization. Code: ${error.code}, message: ${error.message}`);

      this.handleCancelError(error);
    }
  }

  // 错误码：201权限验证失败；1002700001系统内部错误；1002701001网络错误；1002702001账号未登录
  private handleCancelError(error: BusinessError) {
    let errorMessage = '';

    switch (error.code) {
      case 201:
        errorMessage = '权限验证失败，无法取消授权';
        break;
      case 1002700001:
        errorMessage = '系统内部错误，取消授权失败';
        break;
      case 1002701001:
        errorMessage = '网络错误，请检查网络连接';
        break;
      case 1002702001:
        errorMessage = '账号未登录，无法取消授权';
        break;
      default:
        errorMessage = `取消授权失败: ${error.message}`;
        break;
    }

    AlertDialog.show({
      title: '取消授权失败',
      message: errorMessage
    });
  }

  async showConfirmationDialog() {
    AlertDialog.show({
      title: '确认取消授权',
      message: '取消授权后，应用将无法访问您的运动健康数据。是否继续？',
      primaryButton: {
        value: '取消授权',
        action: () => {
          this.cancelAuthorization();
        }
      },
      secondaryButton: {
        value: '暂不取消',
        action: () => {
          hilog.info(0x0000, 'CancelAuthorizationExample', 'User cancelled the operation');
        }
      }
    });
  }

  build() {
    Column() {
      Text('取消健康授权示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 50, bottom: 30 });

      Button('取消所有授权')
        .width('80%')
        .height(50)
        .backgroundColor('#FF0000')
        .onClick(() => {
          this.showConfirmationDialog();
        });

      Column() {
        Text('注意事项:')
          .fontSize(16)
          .fontWeight(FontWeight.Medium);

        Text('• 取消授权后，应用将无法访问运动健康数据')
          .fontSize(14)
          .margin({ top: 10 });

        Text('• 取消授权后，需要重新授权才能访问数据')
          .fontSize(14)
          .margin({ top: 5 });

        Text('• 此操作会取消所有已授权的数据类型')
          .fontSize(14)
          .margin({ top: 5 });
      }
      .width('80%')
      .padding(15)
      .backgroundColor('#FFF0F0')
      .borderRadius(10)
      .margin({ top: 20 });

      Text('点击按钮将取消所有用户授权')
        .fontSize(14)
        .fontColor('#666666')
        .margin({ top: 20 });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }
}