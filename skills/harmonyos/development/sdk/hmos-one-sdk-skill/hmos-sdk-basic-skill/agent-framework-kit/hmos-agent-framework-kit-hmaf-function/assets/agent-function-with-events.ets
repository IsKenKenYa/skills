import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { FunctionComponent, FunctionController } from '@kit.AgentFrameworkKit';

@Entry
@Component
struct AgentFunctionWithEvents {
  // Function 组件控制器，用于与 Function 组件控制交互（事件监听）
  private controller: FunctionController = new FunctionController();
  // 智能体对应的 agentId，由小艺智能体平台在创建智能体时指定
  private agentId: string = 'agentproxy65481da1fa2293a8482d45';
  @State dialogStatus: string = '未打开';

  // 组件加载时添加订阅事件
  aboutToAppear() {
    this.initListeners();
  }

  // 组件销毁时取消订阅
  aboutToDisappear() {
    // 取消智能体对话框打开事件的监听
    this.controller?.off('agentDialogOpened');
    // 取消智能体对话框关闭事件的监听
    this.controller?.off('agentDialogClosed');
  }

  // 添加订阅事件
  initListeners() {
    // 监听智能体对话框打开事件
    this.controller?.on('agentDialogOpened', this.onAgentOpenedCallback);
    // 监听智能体对话框关闭事件
    this.controller?.on('agentDialogClosed', this.onAgentClosedCallback);
  }

  // 对话框打开后的处理逻辑
  onAgentOpenedCallback = () => {
    hilog.info(0x0001, 'AgentFunctionEvents', 'Agent dialog opened');
    this.dialogStatus = '已打开';
  };

  // 对话框关闭后的处理逻辑
  onAgentClosedCallback = () => {
    hilog.info(0x0001, 'AgentFunctionEvents', 'Agent dialog closed');
    this.dialogStatus = '已关闭';
  };

  build() {
    Column({ space: 20 }) {
      Text('智能体事件监听示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40 })

      Text(`对话框状态: ${this.dialogStatus}`)
        .fontSize(16)
        .fontColor('#666666')

      // Agent 功能组件，可以实现拉起智能体功能
      FunctionComponent({
        agentId: this.agentId,
        // 错误回调函数，处理加载失败等异常情况
        onError: (err: BusinessError) => {
          hilog.error(0x0001, 'AgentFunctionEvents', `Error: ${JSON.stringify(err)}, message: ${err.message}`);
        },
        options: {
          // 组件标题，建议不超过8个中文字符
          title: '智能助手',
          // 初始查询文本
          queryText: '请问有什么可以帮助您的？',
          // buttonType: 1 为 ButtonType.CAPSULE 胶囊按钮
          buttonType: 1,
          // 是否显示阴影，仅 CAPSULE 类型有效
          isShowShadow: true,
          // 标题字体大小，范围 [14, 16]
          titleFontSize: 16,
          // 图标大小，范围 [16, 24]
          iconSize: 20
        },
        controller: this.controller
      })
      .width('80%')
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}