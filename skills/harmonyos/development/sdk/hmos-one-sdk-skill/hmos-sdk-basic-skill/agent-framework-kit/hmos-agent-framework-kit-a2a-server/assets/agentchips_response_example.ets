import { hilog } from '@kit.PerformanceAnalysisKit';
import { common, Want, AgentExtensionAbility } from '@kit.AbilityKit';
import { RequestContext, createA2AServer, Server, TaskState, Role, OnDataCallback, TaskStatus, TaskArtifactParam, Part, Message } from '@kit.AgentFrameworkKit';

const TAG: string = '=====A2AChips====';
const DOMAIN: number = 0x0000;

interface SuggestionCandidate {
  text: string;
  reply: string;
}

interface ChipsData {
  suggestionCandidates: SuggestionCandidate[];
}

// AgentChips 感知推荐响应示例：响应小艺 PerceptionSuggest 请求，返回推荐内容
export default class ChipsAgentExtensionAbility extends AgentExtensionAbility {
  private server: Server | null = null;

  // 定义 Agent 业务处理逻辑
  private agentOnData: OnDataCallback = (method: string, context: RequestContext): void => {
    switch (method) {
      // 小艺请求类型为 PerceptionSuggest，Agent 可以按示例报文格式回复推荐内容
      case 'PerceptionSuggest': {
        this.handleChips(context);
        break;
      }
      case 'Execute': {
        this.handleExecute(context);
        break;
      }
      default: {
        hilog.warn(DOMAIN, TAG, `Unsupported method: ${method}`);
        break;
      }
    }
  };

  // 处理 PerceptionSuggest：构造推荐内容 chips 并返回给小艺
  private handleChips(context: RequestContext): void {
    // 获取任务 ID
    const taskId: string | undefined = context.getTaskId();
    if (!taskId) {
      hilog.error(DOMAIN, TAG, 'Task ID not found in PerceptionSuggest context');
      return;
    }

    // 生成 ArtifactID，示例中为固定值
    const artId: string = 'artifact-1';
    const candidate1: SuggestionCandidate = { text: '最新的电视剧', reply: '最新的电视剧' };
    const candidate2: SuggestionCandidate = { text: '热门电影推荐', reply: '热门电影推荐' };
    const candidate3: SuggestionCandidate = { text: '综艺看点', reply: '综艺看点' };
    const candidates: SuggestionCandidate[] = [candidate1, candidate2, candidate3];
    const chipsData: ChipsData = { suggestionCandidates: candidates };

    const chipsPart: Part = {
      data: chipsData,
      mediaType: 'application/json'
    };
    const chipsArtifact: TaskArtifactParam = {
      artifactId: artId,
      parts: [chipsPart],
      append: false,
      lastChunk: true
    };
    // 模拟 Agent 分析推荐结果，将推荐结果返回给小艺
    this.server?.addArtifact(taskId, chipsArtifact);

    const completedPart: Part = {
      mediaType: 'text/plain',
      text: 'Task completed successfully!'
    };
    const completedMessage: Message = {
      messageId: 'chips-msg-' + Date.now(),
      role: Role.AGENT,
      parts: [completedPart]
    };
    const completedStatus: TaskStatus = {
      state: TaskState.COMPLETED,
      message: completedMessage
    };
    // 通知 AgentChips 任务完成
    this.server?.updateStatus(taskId, completedStatus);
  }

  // 处理 Execute：更新 WORKING → 生成 Artifact → 更新 COMPLETED
  private handleExecute(context: RequestContext): void {
    // 获取任务 ID
    const taskId: string | undefined = context.getTaskId();
    if (!taskId) {
      hilog.error(DOMAIN, TAG, 'Task ID not found in Execute context');
      return;
    }

    // 更新为 WORKING 状态
    const workingPart: Part = {
      mediaType: 'text/plain',
      text: 'Processing your request...'
    };
    const workingMessage: Message = {
      messageId: 'exec-working-' + Date.now(),
      role: Role.AGENT,
      parts: [workingPart]
    };
    const workingStatus: TaskStatus = {
      state: TaskState.WORKING,
      message: workingMessage
    };
    // 使用 server.updateStatus，更新任务执行状态
    this.server?.updateStatus(taskId, workingStatus);

    // 生成并添加产物 Artifact
    const resultPart: Part = {
      mediaType: 'text/plain',
      text: 'Here are the details you requested.'
    };
    const resultArtifact: TaskArtifactParam = {
      artifactId: 'exec-result-' + Date.now(),
      parts: [resultPart],
      append: false,
      lastChunk: true
    };
    this.server?.addArtifact(taskId, resultArtifact);

    // 更新为 COMPLETED 状态
    const donePart: Part = {
      mediaType: 'text/plain',
      text: 'Done!'
    };
    const doneMessage: Message = {
      messageId: 'exec-done-' + Date.now(),
      role: Role.AGENT,
      parts: [donePart]
    };
    const doneStatus: TaskStatus = {
      state: TaskState.COMPLETED,
      message: doneMessage
    };
    // 通知任务完成
    this.server?.updateStatus(taskId, doneStatus);
  }

  // 实现 onCreate 方法，确保在首次收到请求时调用 createA2AServer 创建 A2A Server 对象
  async onCreate(want: Want): Promise<void> {
    try {
      // agentCard 来自 this.context.agentCard，在 agent_config.json 中配置
      const card = this.context.agentCard;
      if (!card) {
        hilog.error(DOMAIN, TAG, 'AgentCard is empty, cannot create A2A server');
        return;
      }
      // 创建并获取 Server 实例，用于处理 A2A 协议通信
      this.server = createA2AServer(card, this.agentOnData, want);
      hilog.info(DOMAIN, TAG, 'Chips A2A Server created successfully');
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to create server: ${JSON.stringify(error)}`);
    }
  }

  // 实现 onConnect，客户端建连时触发，启动服务端
  onConnect(want: Want, proxy: common.AgentHostProxy): void {
    hilog.info(DOMAIN, TAG, 'onConnect');
    // 客户端连接时触发的回调，启动 A2A 服务端实例
    this.server?.start();
  }

  // 接收客户端请求时触发 onData，需要调用 server.onMessage 传递请求体
  async onData(proxy: common.AgentHostProxy, data: string): Promise<void> {
    try {
      // 处理请求的回调函数：onMessage 接收客户端 JSON 请求字符串，通过 sender 回调返回响应
      this.server?.onMessage(data, (response: string) => {
        // 响应经 proxy.sendData 发回客户端
        proxy.sendData(response);
      });
    } catch (error) {
      hilog.error(DOMAIN, TAG, `onData failed: ${JSON.stringify(error)}`);
    }
  }

  // 客户端断开连接时，在 onDisconnect 中关闭服务端
  onDisconnect(want: Want, proxy: common.AgentHostProxy): void {
    hilog.info(DOMAIN, TAG, 'onDisconnect');
    // 客户端断开连接时触发的回调，停止服务器实例
    this.server?.stop();
  }

  // 服务对象销毁时触发 onDestroy，清理资源
  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'onDestroy');
    // 清理资源
    this.server?.stop();
    this.server = null;
  }
}
