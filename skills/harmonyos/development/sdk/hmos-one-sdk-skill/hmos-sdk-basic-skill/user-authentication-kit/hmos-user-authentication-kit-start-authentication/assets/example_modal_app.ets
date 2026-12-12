import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

@Entry
@Component
struct ModalAppAuthExample {
  @State authResult: string = '未认证';
  @State widgetLoaded: boolean = false;
  @State widgetReleased: boolean = false;

  build() {
    Column() {
      Text('模应用方式认证示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      Text(`认证结果: ${this.authResult}`)
        .fontSize(18)
        .margin({ bottom: 10 });

      Text(`控件加载状态: ${this.widgetLoaded ? '已加载' : '未加载'}`)
        .fontSize(16)
        .margin({ bottom: 10 });

      Text(`控件释放状态: ${this.widgetReleased ? '已释放' : '未释放'}`)
        .fontSize(16)
        .margin({ bottom: 20 });

      Button('发起模应用方式认证')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.startModalAppAuth();
        });
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center);
  }

  startModalAppAuth(): void {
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

      const uiContext: UIContext = this.getUIContext();
      const context: Context | undefined = uiContext.getHostContext();

      // 配置认证界面，传入uiContext以模应用弹窗方式显示（仅支持2in1设备）
      const widgetParam: userAuth.WidgetParam = {
        title: '请进行身份认证',
        uiContext: context, // 以模应用方式显示认证对话框，仅支持2in1设备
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

              if (this.widgetReleased) {
                console.info('控件已释放，可以弹出其他窗口');
              } else {
                console.warn('控件未释放，请等待WIDGET_RELEASED消息');
              }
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

      // 订阅authTip获取认证中间状态，模应用方式下需等待WIDGET_RELEASED后再弹出其他窗口
      userAuthInstance.on('authTip', (authTipInfo: userAuth.AuthTipInfo) => {
        console.info(`userAuthInstance callback authTipInfo = ${JSON.stringify(authTipInfo)}`);

        switch (authTipInfo.tipCode) {
          case userAuth.UserAuthTipCode.WIDGET_LOADED:
            this.widgetLoaded = true;
            console.info('身份认证界面加载完毕');
            break;
          case userAuth.UserAuthTipCode.WIDGET_RELEASED:
            this.widgetReleased = true;
            console.info('身份认证界面退出，可以弹出其他窗口');
            break;
          case userAuth.UserAuthTipCode.COMPARE_FAILURE:
            console.warn('认证失败，请重试');
            break;
          case userAuth.UserAuthTipCode.TEMPORARILY_LOCKED:
            console.error('认证临时冻结');
            break;
          case userAuth.UserAuthTipCode.PERMANENTLY_LOCKED:
            console.error('认证永久冻结，需使用PIN解锁');
            break;
          default:
            console.info(`其他提示: ${authTipInfo.tipCode}`);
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