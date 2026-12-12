import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

@Entry
@Component
struct BasicAuthExample {
  @State authResult: string = '未认证';

  build() {
    Column() {
      Text('用户身份认证示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(`认证结果: ${this.authResult}`)
        .fontSize(18)
        .margin({ bottom: 20 });

      Button('发起人脸+指纹+口令认证')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.startAuthentication();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  startAuthentication(): void {
    try {
      // 生成挑战值（防重放攻击）
      const rand = cryptoFramework.createRandom();
      const len: number = 16;
      let randData: Uint8Array | null = null;
      let retryCount = 0;

      while (retryCount < 3) {
        randData = rand?.generateRandomSync(len)?.data;
        if (randData) {
          break;
        }
        retryCount++;
      }

      if (!randData) {
        this.authResult = '挑战值生成失败';
        console.error('Failed to generate challenge');
        return;
      }

      // 配置认证参数
      const authParam: userAuth.AuthParam = {
        challenge: randData,
        authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL3,
      };

      // 配置认证界面
      const widgetParam: userAuth.WidgetParam = {
        title: '请进行身份认证',
      };

      // 获取认证对象
      const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
      console.info('get userAuth instance successfully');

      // 订阅认证结果
      userAuthInstance.on('result', {
        onResult: (result: userAuth.UserAuthResult) => {
          try {
            console.info(`userAuthInstance callback result = ${JSON.stringify(result)}`);

            // 处理认证结果
            if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
              this.authResult = `认证成功 - 类型: ${result.authType}`;
              console.info(`认证类型: ${result.authType}`);
              console.info(`认证令牌长度: ${result.token?.length}`);
            } else {
              this.authResult = `认证失败 - 错误码: ${result.result}`;
              console.error(`认证失败，错误码: ${result.result}`);
            }

            // 取消订阅
            userAuthInstance.off('result');
          } catch (error) {
            const err: BusinessError = error as BusinessError;
            console.error(`onResult failed, code: ${err?.code}, message: ${err?.message}`);
            this.authResult = `回调处理失败: ${err?.message}`;
          }
        }
      });

      // 启动认证
      userAuthInstance.start();
      console.info('auth start successfully');
      this.authResult = '认证进行中...';

    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`auth failed, code: ${err?.code}, message: ${err?.message}`);
      this.authResult = `认证失败: ${err?.message}`;

      switch (err?.code) {
        case 201:
          console.error('权限不足，请申请ohos.permission.ACCESS_BIOMETRIC权限');
          break;
        case 12500009:
          console.error('认证已冻结');
          break;
        case 12500010:
          console.error('凭据未注册');
          break;
        case 12500005:
          console.error('认证类型不支持');
          break;
        default:
          console.error('未知错误');
      }
    }
  }
}