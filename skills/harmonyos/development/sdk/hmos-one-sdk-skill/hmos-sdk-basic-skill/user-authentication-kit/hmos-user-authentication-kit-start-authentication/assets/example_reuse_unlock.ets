import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

@Entry
@Component
struct ReuseUnlockAuthExample {
  @State authResult: string = '未认证';
  @State reuseMode: string = 'AUTH_TYPE_RELEVANT';

  build() {
    Column() {
      Text('复用解锁认证示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(`认证结果: ${this.authResult}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      Text(`复用模式: ${this.reuseMode}`)
        .fontSize(16)
        .margin({ bottom: 20 });

      Button('认证类型相关复用')
        .width('80%')
        .height(50)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.reuseMode = 'AUTH_TYPE_RELEVANT';
          this.startReuseAuth(userAuth.ReuseMode.AUTH_TYPE_RELEVANT);
        });

      Button('认证类型无关复用')
        .width('80%')
        .height(50)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.reuseMode = 'AUTH_TYPE_IRRELEVANT';
          this.startReuseAuth(userAuth.ReuseMode.AUTH_TYPE_IRRELEVANT);
        });

      Button('任意应用认证类型相关复用')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.reuseMode = 'CALLER_IRRELEVANT_AUTH_TYPE_RELEVANT';
          this.startReuseAuth(userAuth.ReuseMode.CALLER_IRRELEVANT_AUTH_TYPE_RELEVANT);
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  startReuseAuth(reuseMode: userAuth.ReuseMode): void {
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

      // 复用解锁认证结果配置，默认为不复用
      const reuseUnlockResult: userAuth.ReuseUnlockResult = {
        reuseMode: reuseMode,
        reuseDuration: userAuth.MAX_ALLOWABLE_REUSE_DURATION,
      };

      // 配置认证参数
      const authParam: userAuth.AuthParam = {
        challenge: randData,
        authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
        authTrustLevel: userAuth.AuthTrustLevel.ATL3,
        reuseUnlockResult: reuseUnlockResult,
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
              console.info(`凭据摘要: ${result.enrolledState?.credentialDigest}`);
              console.info(`凭据数量: ${result.enrolledState?.credentialCount}`);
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
    }
  }
}