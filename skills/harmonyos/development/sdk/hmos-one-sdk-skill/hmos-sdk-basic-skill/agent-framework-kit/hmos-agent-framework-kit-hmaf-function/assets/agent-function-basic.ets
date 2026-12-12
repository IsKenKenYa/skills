import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { FunctionComponent } from '@kit.AgentFrameworkKit';

@Entry
@Component
struct AgentFunctionBasic {
  // 智能体对应的 agentId，由小艺智能体平台在创建智能体时指定
  private agentId: string = 'agentproxy65481da1fa2293a8482d45';

  build() {
    Column({ space: 20 }) {
      Text('智能体基础示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 40 })

      // Agent 功能组件，可以实现拉起智能体功能
      FunctionComponent({
        agentId: this.agentId,
        // 错误回调函数，处理加载失败等异常情况
        onError: (err: BusinessError) => {
          hilog.error(0x0001, 'AgentFunctionBasic', `Error code: ${err.code}, message: ${err.message}`);
        },
        options: {
          // 组件标题，建议不超过8个中文字符
          title: '智能创建',
          // 初始查询文本
          queryText: '创建一个新的模式'
        }
      })
      .width('80%')
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .padding(20)
  }
}