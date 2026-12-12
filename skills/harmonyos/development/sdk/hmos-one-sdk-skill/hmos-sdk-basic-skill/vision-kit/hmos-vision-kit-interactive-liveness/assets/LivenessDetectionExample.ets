import { common, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { interactiveLiveness } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'LivenessDetectionExample';
const DOMAIN = 0x0001;

@Entry
@Component
struct LivenessDetectionExample {
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
  private permissions: Array<Permissions> = ['ohos.permission.CAMERA'];
  
  @State actionsNum: number = 3;
  @State routeMode: string = 'replace';
  @State speechSwitch: boolean = true;
  @State resultInfo: interactiveLiveness.InteractiveLivenessResult = {
    livenessType: 0
  };
  @State errorMessage: string = '';
  @State isSuccess: boolean = false;
  @State isDetecting: boolean = false;

  build() {
    Column({ space: 20 }) {
      Text('人脸活体检测示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40 });

      this.ConfigSection();
      this.StatusSection();
      this.ActionButtons();
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }

  @Builder
  ConfigSection() {
    Column({ space: 15 }) {
      Text('配置选项')
        .fontSize(18)
        .fontWeight(FontWeight.Medium);

      Flex({ direction: FlexDirection.Row, alignItems: ItemAlign.Center }) {
        Text('路由模式：')
          .fontSize(16)
          .width('30%');
        
        Row({ space: 15 }) {
          Radio({ value: 'replace', group: 'routeMode' })
            .checked(this.routeMode === 'replace')
            .onChange(() => this.routeMode = 'replace');
          Text('replace')
            .fontSize(14);
        }
        
        Row({ space: 15 }) {
          Radio({ value: 'back', group: 'routeMode' })
            .checked(this.routeMode === 'back')
            .onChange(() => this.routeMode = 'back');
          Text('back')
            .fontSize(14);
        }
      }
      .width('70%');

      Flex({ direction: FlexDirection.Row, alignItems: ItemAlign.Center }) {
        Text('动作数量：')
          .fontSize(16)
          .width('30%');
        
        Row({ space: 15 }) {
          Radio({ value: '3', group: 'actionsNum' })
            .checked(this.actionsNum === 3)
            .onChange(() => this.actionsNum = 3);
          Text('3个')
            .fontSize(14);
        }
        
        Row({ space: 15 }) {
          Radio({ value: '4', group: 'actionsNum' })
            .checked(this.actionsNum === 4)
            .onChange(() => this.actionsNum = 4);
          Text('4个')
            .fontSize(14);
        }
      }
      .width('70%');

      Flex({ direction: FlexDirection.Row, alignItems: ItemAlign.Center }) {
        Text('语音播报：')
          .fontSize(16)
          .width('30%');
        
        Toggle({ type: ToggleType.Switch, isOn: this.speechSwitch })
          .onChange((isOn: boolean) => {
            this.speechSwitch = isOn;
          });
      }
      .width('70%');
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#F0F0F0')
    .borderRadius(10);
  }

  @Builder
  StatusSection() {
    Column({ space: 10 }) {
      Text('检测结果')
        .fontSize(18)
        .fontWeight(FontWeight.Medium);

      if (this.isDetecting) {
        LoadingProgress()
          .width(50)
          .height(50);
        Text('正在检测中...')
          .fontSize(16);
      } else if (this.isSuccess) {
        if (this.resultInfo.mPixelMap) {
          Image(this.resultInfo.mPixelMap)
            .width(200)
            .height(200)
            .borderRadius(10);
        }
        Text('检测成功')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#00AA00');
      } else if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(16)
          .fontColor('#FF0000')
          .textAlign(TextAlign.Center);
      }
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#F0F0F0')
    .borderRadius(10)
    .minHeight(200);
  }

  @Builder
  ActionButtons() {
    Column({ space: 15 }) {
      Button('开始检测', { type: ButtonType.Normal })
        .width('80%')
        .height(50)
        .fontSize(18)
        .backgroundColor('#317AFF')
        .borderRadius(25)
        .enabled(!this.isDetecting)
        .onClick(() => {
          this.startDetection();
        });

      Button('重新检测', { type: ButtonType.Normal })
        .width('80%')
        .height(50)
        .fontSize(18)
        .backgroundColor('#FF9500')
        .borderRadius(25)
        .enabled(this.isSuccess || this.errorMessage !== '')
        .onClick(() => {
          this.resetAndRestart();
        });
    }
    .width('100%')
    .margin({ top: 20 });
  }

  private async startDetection(): Promise<void> {
    this.isDetecting = true;
    this.errorMessage = '';
    this.isSuccess = false;

    try {
      // 校验CAMERA权限
      const hasPermission = await this.checkAndRequestPermission();
      if (!hasPermission) {
        this.errorMessage = '需要授权相机权限才能使用活体检测功能';
        this.isDetecting = false;
        return;
      }

      // 跳转到人脸活体检测控件
      await this.launchLivenessDetection();
    } catch (error) {
      const err = error as BusinessError;
      this.handleError(err);
    }
  }

  private async checkAndRequestPermission(): Promise<boolean> {
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(
        this.context, 
        this.permissions
      );

      for (let i = 0; i < result.permissions.length; i++) {
        if (result.permissions[i] === 'ohos.permission.CAMERA' && 
            result.authResults[i] === 0) {
          hilog.info(DOMAIN, TAG, 'Camera permission granted');
          return true;
        }
      }

      hilog.warn(DOMAIN, TAG, 'Camera permission denied');
      return false;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to request permission: ${err.code}, ${err.message}`);
      return false;
    }
  }

  private async launchLivenessDetection(): Promise<void> {
    // 检查设备是否支持
    if (!canIUse('SystemCapability.AI.Component.LivenessDetect')) {
      this.errorMessage = '当前设备不支持活体检测功能';
      this.isDetecting = false;
      return;
    }

    const config: interactiveLiveness.InteractiveLivenessConfig = {
      isSilentMode: 'INTERACTIVE_MODE' as interactiveLiveness.DetectionMode, // 动作活体检测模式
      routeMode: this.routeMode as interactiveLiveness.RouteRedirectionMode, // 路由跳转模式
      actionsNum: this.actionsNum as interactiveLiveness.ActionsNumber, // 动作数量：3或4
      speechSwitch: this.speechSwitch // 语音播报开关
    };

    try {
      if (this.routeMode === 'back') {
        await this.startWithCallback(config);
      } else {
        await this.startWithPromise(config);
      }
    } catch (error) {
      const err = error as BusinessError;
      this.handleError(err);
    }
  }

  private async startWithPromise(
    config: interactiveLiveness.InteractiveLivenessConfig
  ): Promise<void> {
    const isSuccess = await interactiveLiveness.startLivenessDetection(config);
    
    if (isSuccess) {
      hilog.info(DOMAIN, TAG, 'Liveness detection started successfully');
    } else {
      hilog.warn(DOMAIN, TAG, 'Liveness detection redirection failed');
      this.errorMessage = '启动检测失败，请重试';
      this.isDetecting = false;
    }
  }

  private async startWithCallback(
    config: interactiveLiveness.InteractiveLivenessConfig
  ): Promise<void> {
    await interactiveLiveness.startLivenessDetection(
      config,
      (err: BusinessError, result: interactiveLiveness.InteractiveLivenessResult | undefined) => { // 当路由跳转错误时，获取结果失败，result返回undefined
        this.isDetecting = false;
        
        if (err.code !== 0 && !result) { // 在发生错误如路由跳转失败/参数错误/权限被拒绝时，会抛出错误码
          hilog.error(DOMAIN, TAG, 
            `Detection failed: ${err.code}, ${err.message}`);
          this.handleError(err);
          return;
        }

        if (result) {
          this.handleSuccessResult(result);
        }
      }
    );
  }

  onPageShow(): void {
    if (this.routeMode === 'replace' && this.isDetecting) {
      this.getDetectionResult();
    }
  }

  private async getDetectionResult(): Promise<void> {
    try {
      // getInteractiveLivenessResult接口调用完会释放资源
      if (!canIUse('SystemCapability.AI.Component.LivenessDetect')) {
        this.errorMessage = '当前设备不支持活体检测功能';
        this.isDetecting = false;
        return;
      }

      // 获取验证结果
      const result = await interactiveLiveness.getInteractiveLivenessResult();
      this.handleSuccessResult(result);
    } catch (error) {
      const err = error as BusinessError;
      this.handleError(err);
    } finally {
      this.isDetecting = false;
    }
  }

  private handleSuccessResult(result: interactiveLiveness.InteractiveLivenessResult): void {
    this.resultInfo = result;
    this.isSuccess = true;
    this.isDetecting = false;
    this.errorMessage = '';
    
    hilog.info(DOMAIN, TAG, 
      `Detection succeeded. Type: ${result.livenessType}`);
    
    // 检查活体类型
    if (result.livenessType === interactiveLiveness.LivenessType.INTERACTIVE_LIVENESS) {
      hilog.info(DOMAIN, TAG, 'Interactive liveness detection passed');
    }
  }

  private handleError(error: BusinessError): void {
    this.isDetecting = false;
    this.isSuccess = false;

    switch (error.code) {
      case 201:
        this.errorMessage = '权限被拒绝，请授权相机权限';
        break;
      case 401:
        this.errorMessage = '参数错误，请检查配置';
        break;
      case 1008301002:
        this.errorMessage = '路由跳转失败，请稍后重试';
        break;
      case 1008302000:
        this.errorMessage = '检测算法初始化中，请稍后重试';
        break;
      case 1008302001:
        this.errorMessage = '检测超时，请在规定时间内完成动作';
        break;
      case 1008302002:
        this.errorMessage = '动作错误，请按提示完成动作';
        break;
      case 1008302003:
        this.errorMessage = '连续性检测失败，请按顺序完成动作';
        break;
      case 1008302004:
        this.errorMessage = '检测未完成，请勿中途退出';
        break;
      case 1013700002:
        this.errorMessage = '服务异常，请联系技术支持';
        break;
      default:
        this.errorMessage = `检测失败: ${error.message}`;
    }

    hilog.error(DOMAIN, TAG, 
      `Detection error: ${error.code}, ${error.message}`);
  }

  private resetAndRestart(): void {
    this.resultInfo = { livenessType: 0 };
    this.isSuccess = false;
    this.errorMessage = '';
    this.isDetecting = false;
    
    this.startDetection();
  }
}