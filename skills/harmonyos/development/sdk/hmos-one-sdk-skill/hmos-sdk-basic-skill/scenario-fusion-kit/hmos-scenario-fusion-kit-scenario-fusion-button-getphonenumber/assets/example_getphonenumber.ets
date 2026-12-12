/**
 * 快速验证手机号Button示例
 * 
 * 功能说明：
 * 本示例展示如何使用FunctionalButton组件快速验证用户手机号。
 * 用户点击按钮后，会拉起华为账号授权页面，用户同意后获取临时登录凭证（Authorization Code）。
 * 临时登录凭证需要发送到服务端换取真实手机号，凭证有效期5分钟。
 * 
 * 适用场景：
 * - 用户注册：获取用户手机号完成账号注册
 * - 登录验证：使用手机号快速登录
 * - 身份认证：验证用户手机号身份
 * - 业务办理：需要手机号的必要业务场景
 * 
 * 注意事项：
 * - 仅适用于符合《常见类型移动互联网应用程序必要个人信息范围规定》的必要业务场景
 * - 应用首次使用需要用户授权，授权成功后后续只验证授权手机号
 * - 临时登录凭证有效期仅5分钟，需要立即发送到服务端处理
 * - 支持设备：Phone、Tablet、PC/2in1、TV（5.1.0(18)+）、Car（26.0.0+）
 * 
 * API版本要求：
 * - HarmonyOS 4.1.0(11)及以上
 * - Stage模型
 * - 系统能力：SystemCapability.AtomicserviceComponent.UIComponent
 */

import { FunctionalButton, functionalButtonComponentManager } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PhoneNumberButtonExample';
const LOG_DOMAIN = 0x0000;

@Entry
@Component
struct PhoneNumberButtonExample {
  @State authorizationCode: string = '';
  @State errorMessage: string = '';
  @State isProcessing: boolean = false;

  build() {
    Column() {
      Text('快速验证手机号示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40, bottom: 20 })

      Text('点击下方按钮获取手机号授权')
        .fontSize(16)
        .fontColor('#666666')
        .margin({ bottom: 30 })

      FunctionalButton({
        params: {
          // OpenType.GET_PHONE_NUMBER表示该按钮用于快速验证手机号码
          openType: functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER,
          label: '快速验证手机号',
          // 调整按钮样式
          styleOption: {
            bgColor: functionalButtonComponentManager.ColorType.DEFAULT,
            size: functionalButtonComponentManager.SizeType.DEFAULT,
            plain: false,
            disabled: this.isProcessing,
            loading: this.isProcessing,
            hoverClass: functionalButtonComponentManager.HoverClassType.HOVER_CLASS,
            hoverStartTime: 20,
            hoverStayTime: 70,
            styleConfig: new functionalButtonComponentManager.ButtonConfig()
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
          }
        },
        // 当OpenType为GET_PHONE_NUMBER时，回调必须为onGetPhoneNumber
        controller: new functionalButtonComponentManager.FunctionalButtonController()
          .onGetPhoneNumber((err, data) => {
            if (err) {
              this.handleGetPhoneNumberError(err);
              return;
            }
            this.handleGetPhoneNumberSuccess(data);
          })
      })
      .margin({ bottom: 30 })

      if (this.authorizationCode) {
        Column() {
          Text('授权成功')
            .fontSize(18)
            .fontColor('#00AA00')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 10 })

          Text(`授权码: ${this.authorizationCode}`)
            .fontSize(16)
            .margin({ bottom: 10 })

          Text('注意：授权码有效期5分钟，请及时发送到服务端处理')
            .fontSize(14)
            .fontColor('#FF9800')
            .margin({ bottom: 20 })

          Button('发送到服务端')
            .fontSize(16)
            .onClick(() => {
              this.sendAuthorizationCodeToServer(this.authorizationCode);
            })
        }
        .margin({ top: 20, bottom: 20 })
        .padding(20)
        .backgroundColor('#F0F0F0')
        .borderRadius(10)
      }

      if (this.errorMessage) {
        Column() {
          Text('授权失败')
            .fontSize(18)
            .fontColor('#FF0000')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 10 })

          Text(this.errorMessage)
            .fontSize(16)
            .fontColor('#FF0000')
        }
        .margin({ top: 20, bottom: 20 })
        .padding(20)
        .backgroundColor('#FFF0F0')
        .borderRadius(10)
      }

      Column() {
        Text('使用说明')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 })

        Text('1. 点击"快速验证手机号"按钮')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('2. 用户同意授权后获取临时登录凭证')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('3. 将授权码发送到服务端换取真实手机号')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('4. 授权码有效期5分钟，请及时处理')
          .fontSize(14)
          .margin({ bottom: 5 })
      }
      .margin({ top: 30 })
      .padding(20)
      .backgroundColor('#E8E8E8')
      .borderRadius(10)
      .width('90%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  private handleGetPhoneNumberError(err: Error): void {
    this.isProcessing = false;
    this.authorizationCode = '';

    hilog.error(LOG_DOMAIN, TAG, 'Failed to get phone number, error: %{public}d %{public}s', err.code, err.message);

    switch (err.code) {
      case 801:
        this.errorMessage = '设备不支持快速验证手机号功能（仅支持Phone/Tablet/PC/2in1/TV/Car设备）';
        break;
      case 1001500001:
        this.errorMessage = '用户拒绝授权手机号，请提供替代方案（如手动输入手机号）';
        break;
      case 1001500002:
        this.errorMessage = '授权码获取失败，请检查账号服务状态后重试';
        break;
      case 1001500003:
        this.errorMessage = '账号服务异常，请检查华为账号登录状态';
        break;
      case 12300001:
        this.errorMessage = '账号未登录，请先登录华为账号';
        break;
      case 12300002:
        this.errorMessage = '账号服务网络错误，请检查网络连接后重试';
        break;
      case 12300003:
        this.errorMessage = '账号服务内部错误，服务暂时不可用，请稍后重试';
        break;
      default:
        this.errorMessage = `未知错误 (错误码: ${err.code}): ${err.message}`;
    }
  }

  private handleGetPhoneNumberSuccess(data: functionalButtonComponentManager.GetPhoneNumberResult): void {
    this.isProcessing = false;
    this.errorMessage = '';

    hilog.info(LOG_DOMAIN, TAG, 'succeeded in authenticating');

    if (!data.code) {
      this.errorMessage = '授权码获取失败：返回的授权码为空';
      hilog.error(LOG_DOMAIN, TAG, 'Authorization code is null');
      return;
    }

    // 获取授权码
    this.authorizationCode = data.code;
    hilog.info(LOG_DOMAIN, TAG, 'Authorization code obtained: %{public}s', this.authorizationCode);

    hilog.info(LOG_DOMAIN, TAG, 'Authorization code will expire in 5 minutes. Please send it to server immediately.');
  }

  private async sendAuthorizationCodeToServer(authorizationCode: string): Promise<void> {
    this.isProcessing = true;
    hilog.info(LOG_DOMAIN, TAG, 'Sending authorization code to server...');

    try {
      const response = await this.callServerApi('/api/getPhoneNumber', {
        authorizationCode: authorizationCode,
        timestamp: Date.now()
      });

      if (response.success) {
        const phoneNumber = response.data.phoneNumber;
        hilog.info(LOG_DOMAIN, TAG, 'Phone number obtained from server: %{public}s', phoneNumber);

        this.errorMessage = '';
        this.isProcessing = false;

        hilog.info(LOG_DOMAIN, TAG, 'Phone number validation completed successfully');
      } else {
        this.errorMessage = response.message || '服务端处理失败';
        this.isProcessing = false;
        hilog.error(LOG_DOMAIN, TAG, 'Server error: %{public}s', response.message);
      }
    } catch (error) {
      this.errorMessage = '服务端请求失败，请检查网络连接';
      this.isProcessing = false;
      hilog.error(LOG_DOMAIN, TAG, 'Failed to call server API: %{public}s', error.message);
    }
  }

  private async callServerApi(apiPath: string, params: object): Promise<any> {
    hilog.info(LOG_DOMAIN, TAG, 'Calling server API: %{public}s', apiPath);

    return new Promise((resolve, reject) => {
      setTimeout(() => {
        resolve({
          success: true,
          data: {
            phoneNumber: '138****1234'
          },
          message: 'Success'
        });
      }, 2000);
    });
  }
}