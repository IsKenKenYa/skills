// 导入Screen Time Guard Kit模块以及相关公共模块
import { guardService } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'StopStrategyExample';
const DOMAIN = 0x0000;

@Entry
@Component
struct StopStrategyPage {
  @State strategyName: string = 'TestStrategy';
  @State statusMessage: string = '';
  @State isStopping: boolean = false;

  build() {
    Column({ space: 20 }) {
      Text('停止管控策略示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20 })

      TextInput({ placeholder: '请输入策略名称', text: this.strategyName })
        .width('80%')
        .height(50)
        .onChange((value: string) => {
          this.strategyName = value;
        })

      Button('停止策略')
        .width('80%')
        .height(50)
        .enabled(!this.isStopping)
        .onClick(() => {
          this.stopStrategy();
        })

      if (this.statusMessage) {
        Text(this.statusMessage)
          .fontSize(16)
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  async stopStrategy(): Promise<void> {
    if (!this.strategyName) {
      this.statusMessage = '请输入策略名称';
      return;
    }

    if (!this.validateStrategyName(this.strategyName)) {
      this.statusMessage = '策略名称格式错误：长度不超过64字符，仅支持字母、数字和下划线';
      return;
    }

    this.isStopping = true;
    this.statusMessage = '正在停止策略...';

    try {
      // 调用stopGuardStrategy停止正在执行的管控策略，停止后触发TimeGuardExtensionAbility.onStop回调
      await guardService.stopGuardStrategy(this.strategyName);
      this.statusMessage = `策略 ${this.strategyName} 已成功停止`;
      hilog.info(DOMAIN, TAG, `Strategy ${this.strategyName} stopped successfully`);
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleStopError(err);
      hilog.error(DOMAIN, TAG, 
        `stopGuardStrategy failed, errCode: ${err.code}, errMessage: ${err.message}`);
    } finally {
      this.isStopping = false;
    }
  }

  // 策略名称仅支持字母、数字和下划线，长度不超过64字符
  validateStrategyName(name: string): boolean {
    if (name.length > 64) {
      return false;
    }
    const regex = /^[a-zA-Z0-9_]+$/;
    return regex.test(name);
  }

  handleStopError(err: BusinessError): void {
    switch (err.code) {
      case 201:
        this.statusMessage = '权限不足：请授予应用MANAGE_SCREEN_TIME_GUARD权限';
        break;
      case 401:
        this.statusMessage = '参数错误：策略名称格式不正确';
        break;
      case 801:
        this.statusMessage = '设备不支持：此功能仅支持手机和平板设备';
        break;
      case 1019000001:
        this.statusMessage = '内部错误：请重试或联系技术支持';
        break;
      case 1019000002:
        this.statusMessage = '用户未授权：请先请求用户授权';
        break;
      case 1019000006:
        this.statusMessage = '策略不存在：请检查策略名称是否正确';
        break;
      case 1019000008:
        this.statusMessage = '策略未启动：无法停止未启动的策略';
        break;
      default:
        this.statusMessage = `未知错误：${err.message}`;
    }
  }
}