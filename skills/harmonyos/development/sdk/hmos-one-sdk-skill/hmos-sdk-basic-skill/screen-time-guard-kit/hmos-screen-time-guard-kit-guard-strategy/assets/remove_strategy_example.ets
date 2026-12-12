// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'RemoveStrategyExample';
const DOMAIN = 0x0000;

export class RemoveStrategyManager {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  async initialize(): Promise<void> {
    try {
      const authStatus = await guardService.getUserAuthStatus();
      
      if (authStatus === guardService.AuthStatus.AUTH_GRANTED) {
        hilog.info(DOMAIN, TAG, 'User already authorized');
        return;
      }
      
      if (authStatus === guardService.AuthStatus.AUTH_DENIED) {
        hilog.error(DOMAIN, TAG, 'User has denied authorization');
        throw new Error('User denied authorization');
      }
      
      await guardService.requestUserAuth(this.context);
      hilog.info(DOMAIN, TAG, 'User authorization requested successfully');
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to initialize: code=${err.code}, message=${err.message}`);
      throw error;
    }
  }

  // 策略名称仅支持字母、数字和下划线，长度不超过64字符
  validateStrategyName(strategyName: string): boolean {
    if (!strategyName || strategyName.length === 0) {
      hilog.error(DOMAIN, TAG, 'Strategy name cannot be empty');
      return false;
    }
    
    if (strategyName.length > 64) {
      hilog.error(DOMAIN, TAG, 'Strategy name exceeds 64 characters');
      return false;
    }
    
    if (!/^[a-zA-Z0-9_]+$/.test(strategyName)) {
      hilog.error(DOMAIN, TAG, 
        'Strategy name can only contain letters, numbers and underscores');
      return false;
    }
    
    return true;
  }

  async checkStrategyExists(strategyName: string): Promise<boolean> {
    try {
      const strategies = await guardService.queryGuardStrategies();
      const exists = strategies.some(s => s.name === strategyName);
      hilog.info(DOMAIN, TAG, 
        `Strategy ${strategyName} ${exists ? 'exists' : 'does not exist'}`);
      return exists;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to query strategies: code=${err.code}, message=${err.message}`);
      throw error;
    }
  }

  async removeStrategy(strategyName: string): Promise<void> {
    if (!this.validateStrategyName(strategyName)) {
      throw new Error('Invalid strategy name');
    }

    try {
      const exists = await this.checkStrategyExists(strategyName);
      if (!exists) {
        hilog.warn(DOMAIN, TAG, `Strategy ${strategyName} does not exist`);
        return;
      }

      // 调用removeGuardStrategy删除指定策略，正在执行的策略会自动停止后删除
      await guardService.removeGuardStrategy(strategyName);
      hilog.info(DOMAIN, TAG, `Strategy ${strategyName} removed successfully`);
      
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to remove strategy: code=${err.code}, message=${err.message}`);
      throw error;
    }
  }

  handleError(error: BusinessError): string {
    switch (error.code) {
      case 201:
        return 'Permission denied. Please add ohos.permission.MANAGE_SCREEN_TIME_GUARD in module.json5';
      case 401:
        return 'Invalid parameter. Please check strategy name format';
      case 801:
        return 'Capability not supported on current device';
      case 1019000001:
        return 'Internal error occurred';
      case 1019000002:
        return 'User not authorized. Please call requestUserAuth first';
      case 1019000006:
        return 'Strategy does not exist';
      default:
        return `Unknown error: ${error.message}`;
    }
  }
}

@Entry
@Component
struct RemoveStrategyPage {
  @State strategyName: string = '';
  @State resultMessage: string = '';
  @State isLoading: boolean = false;
  private manager?: RemoveStrategyManager;

  aboutToAppear() {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.manager = new RemoveStrategyManager(context);
  }

  async initializeAuthorization() {
    if (!this.manager) {
      this.resultMessage = 'Manager not initialized';
      return;
    }

    this.isLoading = true;
    this.resultMessage = 'Requesting authorization...';

    try {
      await this.manager.initialize();
      this.resultMessage = 'Authorization successful';
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.resultMessage = `Authorization failed: ${this.manager.handleError(err)}`;
    } finally {
      this.isLoading = false;
    }
  }

  async removeStrategy() {
    if (!this.manager) {
      this.resultMessage = 'Manager not initialized';
      return;
    }

    if (!this.strategyName || this.strategyName.trim().length === 0) {
      this.resultMessage = 'Please enter strategy name';
      return;
    }

    this.isLoading = true;
    this.resultMessage = 'Removing strategy...';

    try {
      await this.manager.removeStrategy(this.strategyName.trim());
      this.resultMessage = `Strategy "${this.strategyName}" removed successfully`;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.resultMessage = `Failed: ${this.manager.handleError(err)}`;
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column({ space: 20 }) {
      Text('Remove Guard Strategy')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40 })

      TextInput({ placeholder: 'Enter strategy name', text: this.strategyName })
        .width('80%')
        .height(50)
        .fontSize(16)
        .onChange((value: string) => {
          this.strategyName = value;
        })

      Row({ space: 20 }) {
        Button('Initialize')
          .width('40%')
          .height(40)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.initializeAuthorization();
          })

        Button('Remove')
          .width('40%')
          .height(40)
          .enabled(!this.isLoading)
          .onClick(() => {
            this.removeStrategy();
          })
      }

      if (this.resultMessage) {
        Text(this.resultMessage)
          .fontSize(14)
          .fontColor(this.resultMessage.includes('success') ? Color.Green : Color.Red)
          .width('80%')
          .textAlign(TextAlign.Center)
      }

      if (this.isLoading) {
        LoadingProgress()
          .width(40)
          .height(40)
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}