/**
 * 快速验证手机号Button示例（带降级方案）
 * 
 * 功能说明：
 * 本示例展示如何使用FunctionalButton组件快速验证用户手机号，并提供完整的降级方案。
 * 当用户拒绝授权或设备不支持时，提供手动输入手机号的替代方案。
 * 
 * 降级策略：
 * - 用户拒绝授权：提供手动输入手机号选项
 * - 设备不支持：提示设备不支持，引导使用其他验证方式
 * - 网络错误：提示网络问题，引导重试
 * - 授权码过期：引导重新获取授权码
 * 
 * 适用场景：
 * - 需要手机号的必要业务场景（如用户注册、登录验证、身份认证等）
 * - 需要处理各种异常情况的完整方案
 * - 需要提供用户友好的错误提示和降级方案
 */

import { FunctionalButton, functionalButtonComponentManager } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'PhoneNumberButtonWithFallback';
const LOG_DOMAIN = 0x0000;

enum AuthMethod {
  QUICK_VERIFY = 'quick_verify',
  MANUAL_INPUT = 'manual_input',
  NONE = 'none'
}

@Entry
@Component
struct PhoneNumberButtonWithFallback {
  @State authorizationCode: string = '';
  @State errorMessage: string = '';
  @State successMessage: string = '';
  @State isProcessing: boolean = false;
  @State authMethod: AuthMethod = AuthMethod.NONE;
  @State manualPhoneNumber: string = '';
  @State showManualInput: boolean = false;
  @State quickVerifyDisabled: boolean = false;

  build() {
    Column() {
      Text('手机号验证（带降级方案）')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40, bottom: 20 })

      if (!this.showManualInput && !this.quickVerifyDisabled) {
        Column() {
          Text('方式一：快速验证')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 15 })

          Text('点击按钮快速获取手机号授权')
            .fontSize(14)
            .fontColor('#666666')
            .margin({ bottom: 20 })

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
        }
        .margin({ bottom: 30 })
        .padding(20)
        .backgroundColor('#F5F5F5')
        .borderRadius(10)
        .width('90%')
      }

      if (this.showManualInput) {
        Column() {
          Text('方式二：手动输入')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 15 })

          Text('快速验证不可用，请手动输入手机号')
            .fontSize(14)
            .fontColor('#FF9800')
            .margin({ bottom: 20 })

          TextInput({ placeholder: '请输入11位手机号' })
            .type(InputType.PhoneNumber)
            .maxLength(11)
            .onChange((value) => {
              this.manualPhoneNumber = value;
            })
            .margin({ bottom: 15 })

          Row() {
            Button('提交手机号')
              .fontSize(16)
              .enabled(this.manualPhoneNumber.length === 11)
              .onClick(() => {
                this.validateManualPhoneNumber(this.manualPhoneNumber);
              })
              .margin({ right: 10 })

            Button('重新尝试快速验证')
              .fontSize(16)
              .backgroundColor('#E0E0E0')
              .onClick(() => {
                this.resetToQuickVerify();
              })
          }
        }
        .margin({ bottom: 30 })
        .padding(20)
        .backgroundColor('#FFF8E1')
        .borderRadius(10)
        .width('90%')
      }

      if (this.authorizationCode) {
        Column() {
          Text('授权成功（快速验证）')
            .fontSize(18)
            .fontColor('#00AA00')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 10 })

          Text(`授权码: ${this.authorizationCode}`)
            .fontSize(16)
            .margin({ bottom: 10 })

          Text('注意：授权码有效期5分钟')
            .fontSize(14)
            .fontColor('#FF9800')
            .margin({ bottom: 15 })

          Button('发送到服务端')
            .fontSize(16)
            .onClick(() => {
              this.sendAuthorizationCodeToServer(this.authorizationCode);
            })
        }
        .margin({ bottom: 20 })
        .padding(20)
        .backgroundColor('#E8F5E9')
        .borderRadius(10)
        .width('90%')
      }

      if (this.errorMessage) {
        Column() {
          Text('验证失败')
            .fontSize(18)
            .fontColor('#FF0000')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 10 })

          Text(this.errorMessage)
            .fontSize(16)
            .fontColor('#FF0000')
            .margin({ bottom: 15 })

          if (!this.showManualInput) {
            Button('切换到手动输入')
              .fontSize(16)
              .backgroundColor('#FF9800')
              .onClick(() => {
                this.switchToManualInput();
              })
          }
        }
        .margin({ bottom: 20 })
        .padding(20)
        .backgroundColor('#FFEBEE')
        .borderRadius(10)
        .width('90%')
      }

      if (this.successMessage) {
        Column() {
          Text('验证成功')
            .fontSize(18)
            .fontColor('#00AA00')
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 10 })

          Text(this.successMessage)
            .fontSize(16)
            .fontColor('#00AA00')
        }
        .margin({ bottom: 20 })
        .padding(20)
        .backgroundColor('#E8F5E9')
        .borderRadius(10)
        .width('90%')
      }

      Column() {
        Text('使用说明')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 })

        Text('快速验证：点击按钮自动获取授权')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('手动输入：设备不支持或用户拒绝时使用')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('两种方式可根据实际情况灵活切换')
          .fontSize(14)
          .margin({ bottom: 5 })
      }
      .margin({ top: 20 })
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
        this.errorMessage = '设备不支持快速验证功能（仅支持Phone/Tablet/PC/2in1/TV/Car），请使用手动输入';
        this.quickVerifyDisabled = true;
        this.switchToManualInput();
        break;
      case 1001500001:
        this.errorMessage = '用户拒绝授权，请使用手动输入手机号';
        this.switchToManualInput();
        break;
      case 1001500002:
        this.errorMessage = '授权码获取失败，请稍后重试或使用手动输入';
        break;
      case 1001500003:
        this.errorMessage = '账号服务异常，请检查账号登录状态或使用手动输入';
        break;
      case 12300001:
        this.errorMessage = '账号未登录，请先登录华为账号或使用手动输入';
        break;
      case 12300002:
        this.errorMessage = '网络错误，请检查网络后重试';
        break;
      case 12300003:
        this.errorMessage = '账号服务暂时不可用，请稍后重试或使用手动输入';
        this.switchToManualInput();
        break;
      default:
        this.errorMessage = `未知错误 (${err.code}): ${err.message}，建议使用手动输入`;
    }
  }

  private handleGetPhoneNumberSuccess(data: functionalButtonComponentManager.GetPhoneNumberResult): void {
    this.isProcessing = false;
    this.errorMessage = '';
    this.authMethod = AuthMethod.QUICK_VERIFY;

    hilog.info(LOG_DOMAIN, TAG, 'succeeded in authenticating');

    if (!data.code) {
      this.errorMessage = '授权码获取失败：返回的授权码为空';
      hilog.error(LOG_DOMAIN, TAG, 'Authorization code is null');
      this.switchToManualInput();
      return;
    }

    // 获取授权码
    this.authorizationCode = data.code;
    hilog.info(LOG_DOMAIN, TAG, 'Authorization code obtained successfully');
  }

  private switchToManualInput(): void {
    this.showManualInput = true;
    this.authMethod = AuthMethod.MANUAL_INPUT;
    hilog.info(LOG_DOMAIN, TAG, 'Switched to manual input method');
  }

  private resetToQuickVerify(): void {
    this.showManualInput = false;
    this.manualPhoneNumber = '';
    this.errorMessage = '';
    this.successMessage = '';
    this.authMethod = AuthMethod.NONE;
    hilog.info(LOG_DOMAIN, TAG, 'Reset to quick verify method');
  }

  private validateManualPhoneNumber(phoneNumber: string): void {
    this.isProcessing = true;
    hilog.info(LOG_DOMAIN, TAG, 'Validating manual phone number: %{public}s', phoneNumber);

    const phoneRegex = /^1[3-9]\d{9}$/;
    if (!phoneRegex.test(phoneNumber)) {
      this.errorMessage = '手机号格式不正确，请输入正确的11位手机号';
      this.isProcessing = false;
      hilog.error(LOG_DOMAIN, TAG, 'Invalid phone number format');
      return;
    }

    this.errorMessage = '';
    this.authMethod = AuthMethod.MANUAL_INPUT;

    setTimeout(() => {
      this.isProcessing = false;
      this.successMessage = '手机号验证成功（手动输入）';
      hilog.info(LOG_DOMAIN, TAG, 'Manual phone number validated successfully');
    }, 1000);
  }

  private async sendAuthorizationCodeToServer(authorizationCode: string): Promise<void> {
    this.isProcessing = true;
    hilog.info(LOG_DOMAIN, TAG, 'Sending authorization code to server');

    try {
      const response = await this.callServerApi('/api/getPhoneNumber', {
        authorizationCode: authorizationCode,
        timestamp: Date.now()
      });

      if (response.success) {
        const phoneNumber = response.data.phoneNumber;
        hilog.info(LOG_DOMAIN, TAG, 'Phone number obtained from server');

        this.errorMessage = '';
        this.successMessage = `手机号验证成功（快速验证）：${phoneNumber}`;
        this.isProcessing = false;
      } else {
        this.errorMessage = response.message || '服务端处理失败';
        this.successMessage = '';
        this.isProcessing = false;
        hilog.error(LOG_DOMAIN, TAG, 'Server error: %{public}s', response.message);
      }
    } catch (error) {
      this.errorMessage = '服务端请求失败，请检查网络连接';
      this.successMessage = '';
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