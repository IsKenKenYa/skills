import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { FunctionComponent, FunctionController } from '@kit.AgentFrameworkKit';

@Entry
@Component
struct AgentFunctionWithFallback {
  // Function 组件控制器，用于与 Function 组件控制交互
  private controller: FunctionController = new FunctionController();
  // 智能体对应的 agentId，由小艺智能体平台在创建智能体时指定
  private agentId: string = 'agentproxy65481da1fa2293a8482d45';
  @State isAgentSupport: boolean = false;
  @State hasError: boolean = false;
  @State isChecking: boolean = true;
  @State errorMessage: string = '';

  // 组件加载时检查 Agent 是否可用
  async aboutToAppear() {
    await this.checkAgentSupport();
  }

  // （可选）可以在组件加载前通过 isAgentSupport 来判断当前的 agentId 是否可用，若 agentId 有效且 Agent 功能支持时再加载组件
  async checkAgentSupport() {
    try {
      this.isChecking = true;
      // 当前 UIAbility 上下文环境，必填
      let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;
      // 查询 Agent 是否可用，返回 true 表示 agentId 有效且 Agent 功能支持
      this.isAgentSupport = await this.controller.isAgentSupport(context, this.agentId);
      
      if (this.isAgentSupport) {
        hilog.info(0x0001, 'AgentFunctionFallback', 'Agent is available');
      } else {
        hilog.warn(0x0001, 'AgentFunctionFallback', 'Agent is not available');
        this.errorMessage = '智能助手当前不可用';
      }
    } catch (err) {
      hilog.error(0x0001, 'AgentFunctionFallback', `Check failed: code=${err.code}, message=${err.message}`);
      this.isAgentSupport = false;
      this.handleCheckError(err);
    } finally {
      this.isChecking = false;
    }
  }

  // 错误码分类处理：参数类型使用联合类型，因为 isAgentSupport 的 catch 分支和 onError 回调传入的错误对象类型可能不同
  handleCheckError(err: BusinessError | Record<string, number>) {
    switch (err.code) {
      // Privacy agreement not accepted. 隐私协议未同意
      case 1022400011:
        this.errorMessage = '请先同意隐私协议';
        break;
      // HUAWEI ID not signed in. 华为账号未登录
      case 1022400012:
        this.errorMessage = '请先登录华为账号';
        break;
      // Internet error. 网络错误
      case 1022400013:
        this.errorMessage = '网络连接失败，请检查网络';
        break;
      // Internal error. 内部错误
      case 1022400014:
        this.errorMessage = '系统错误，请稍后重试';
        break;
      default:
        this.errorMessage = '智能助手暂不可用';
    }
  }

  // 错误回调函数，处理加载失败等异常情况
  handleError(err: BusinessError) {
    hilog.error(0x0001, 'AgentFunctionFallback', `Error: code=${err.code}, message=${err.message}`);
    this.hasError = true;
    this.handleCheckError(err);
  }

  build() {
    Column({ space: 20 }) {
      Text('智能体降级处理示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40 })

      if (this.isChecking) {
        LoadingProgress()
          .width(50)
          .height(50)
          .color('#007DFF')
        
        Text('正在检查智能助手可用性...')
          .fontSize(16)
          .fontColor('#666666')
      } else if (this.isAgentSupport && !this.hasError) {
        // Agent 可用且无错误时，加载 FunctionComponent
        FunctionComponent({
          agentId: this.agentId,
          // 错误回调函数，处理加载失败等异常情况
          onError: (err: BusinessError) => {
            this.handleError(err);
          },
          options: {
            // 组件标题，建议不超过8个中文字符
            title: '智能创建',
            // 初始查询文本
            queryText: '创建一个新的模式',
            // buttonType: 1 为 ButtonType.CAPSULE 胶囊按钮
            buttonType: 1,
            // 是否显示阴影，仅 CAPSULE 类型有效
            isShowShadow: true
          },
          controller: this.controller
        })
        .width('80%')
        .margin({ top: 20 })
      } else {
        // 降级 UI：显示占位按钮或提示信息
        Column({ space: 16 }) {
          Text('智能助手暂不可用')
            .fontSize(18)
            .fontColor('#999999')
          
          Text(this.errorMessage)
            .fontSize(14)
            .fontColor('#666666')
          
          Button('重试')
            .width('60%')
            .onClick(async () => {
              this.hasError = false;
              await this.checkAgentSupport();
            })
            .margin({ top: 20 })
        }
        .width('80%')
        .padding(20)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
      }
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}