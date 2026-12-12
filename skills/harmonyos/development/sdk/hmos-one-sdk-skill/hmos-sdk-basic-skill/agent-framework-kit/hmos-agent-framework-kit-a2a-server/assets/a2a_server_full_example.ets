import { hilog } from '@kit.PerformanceAnalysisKit';
import { common, Want, AgentExtensionAbility } from '@kit.AbilityKit';
import { RequestContext, createA2AServer, Server, TaskState, Role, OnDataCallback, TaskStatus, TaskArtifactParam, Part, Message } from '@kit.AgentFrameworkKit';

const TAG: string = '=====A2AServer====';
const DOMAIN: number = 0x0000;

interface ExecutionResultData {
  action: string;
  result: string;
  input: string;
}

// 继承 AgentExtensionAbility 实现 A2A 协议通信服务端
export default class MyAgentExtensionAbility extends AgentExtensionAbility {
  private server: Server | null = null;

  // OnDataCallback 函数，从结构化的上下文参数 context 中，获取 AgentID 等信息
  private agentOnData: OnDataCallback = (method: string, context: RequestContext): void => {
    // 从结构化的上下文参数 context 中，获取 AgentID 等信息
    const agentId: string = context.getAgentId() ?? '';
    if (!agentId) {
      hilog.error(DOMAIN, TAG, 'Agent ID not found in request context');
      return;
    }
    const taskId: string = context.getTaskId() ?? '';
    if (!taskId) {
      hilog.error(DOMAIN, TAG, 'Task ID not found in request context');
      return;
    }

    switch (method) {
      // method 为 Execute：触发执行操作，更新 WORKING → 生成 Artifact → 更新 COMPLETED
      case 'Execute': {
        this.handleExecute(context, taskId);
        break;
      }
      // method 为 Cancel：停止指定任务，更新 CANCELED
      case 'Cancel': {
        this.handleCancel(taskId);
        break;
      }
      // method 为 PerceptionSuggest：返回感知推荐 chips，更新 COMPLETED
      case 'PerceptionSuggest': {
        this.handlePerceptionSuggest(context, taskId);
        break;
      }
      // method 为 GetOpening：返回开场白，更新 COMPLETED
      case 'GetOpening': {
        this.handleGetOpening(taskId);
        break;
      }
      default: {
        hilog.warn(DOMAIN, TAG, `Unsupported method: ${method}`);
        break;
      }
    }
  };

  // 处理 Execute 业务逻辑：更新 WORKING → 生成 Artifact → 更新 COMPLETED
  private handleExecute(context: RequestContext, taskId: string): void {
    // 获取用户输入内容
    const userInput: string = context.getUserInput(';');
    hilog.info(DOMAIN, TAG, `Execute called, taskId: ${taskId}, userInput: ${userInput}`);

    // 更新为 WORKING 状态
    const workingPart: Part = {
      mediaType: 'text/plain',
      text: 'Starting work on your request...'
    };
    const workingMessage: Message = {
      messageId: 'msg-working-' + Date.now(),
      role: Role.AGENT,
      parts: [workingPart]
    };
    const workingStatus: TaskStatus = {
      state: TaskState.WORKING,
      message: workingMessage
    };
    // 使用 server.updateStatus，更新任务执行状态
    this.server?.updateStatus(taskId, workingStatus);

    // 等待 Agent 生成产物，生成并添加产物 Artifact
    const resultData: ExecutionResultData = {
      action: 'completed',
      result: 'Task finished successfully',
      input: userInput
    };
    const artifactPart: Part = {
      mediaType: 'application/json',
      data: resultData
    };
    const artifactParam: TaskArtifactParam = {
      artifactId: 'result-artifact-' + Date.now(),
      name: 'ExecutionResult',
      parts: [artifactPart],
      append: false,
      lastChunk: true
    };
    this.server?.addArtifact(taskId, artifactParam);

    // 更新为 COMPLETED 状态
    const completedPart: Part = {
      mediaType: 'text/plain',
      text: 'Task completed successfully!'
    };
    const completedMessage: Message = {
      messageId: 'msg-completed-' + Date.now(),
      role: Role.AGENT,
      parts: [completedPart]
    };
    const completedStatus: TaskStatus = {
      state: TaskState.COMPLETED,
      message: completedMessage
    };
    // 通知任务完成
    this.server?.updateStatus(taskId, completedStatus);
  }

  // 根据任务 ID，通知 Agent 处理取消任务的请求，更新 CANCELED
  private handleCancel(taskId: string): void {
    hilog.info(DOMAIN, TAG, `Cancel called, taskId: ${taskId}`);
    const canceledPart: Part = {
      mediaType: 'text/plain',
      text: 'Task has been canceled.'
    };
    const canceledMessage: Message = {
      messageId: 'msg-canceled-' + Date.now(),
      role: Role.AGENT,
      parts: [canceledPart]
    };
    const canceledStatus: TaskStatus = {
      state: TaskState.CANCELED,
      message: canceledMessage
    };
    this.server?.updateStatus(taskId, canceledStatus);
  }

  // 处理 PerceptionSuggest：返回感知推荐 chips，更新 COMPLETED
  private handlePerceptionSuggest(context: RequestContext, taskId: string): void {
    // 获取客户端请求的元数据，用于附带额外的请求信息
    const metadata: object = context.getMetadata();
    hilog.info(DOMAIN, TAG, `PerceptionSuggest called, taskId: ${taskId}, metadata: ${JSON.stringify(metadata)}`);

    const completedPart: Part = {
      mediaType: 'text/plain',
      text: 'Perception suggestion task completed.'
    };
    const completedMessage: Message = {
      messageId: 'msg-perception-' + Date.now(),
      role: Role.AGENT,
      parts: [completedPart]
    };
    const completedStatus: TaskStatus = {
      state: TaskState.COMPLETED,
      message: completedMessage
    };
    this.server?.updateStatus(taskId, completedStatus);
  }

  // 处理 GetOpening：返回应用开场白，更新 COMPLETED
  private handleGetOpening(taskId: string): void {
    hilog.info(DOMAIN, TAG, `GetOpening called, taskId: ${taskId}`);
    const openingPart: Part = {
      mediaType: 'text/plain',
      text: 'Hello, I am your assistant. How can I help you?'
    };
    const openingMessage: Message = {
      messageId: 'msg-opening-' + Date.now(),
      role: Role.AGENT,
      parts: [openingPart]
    };
    const completedStatus: TaskStatus = {
      state: TaskState.COMPLETED,
      message: openingMessage
    };
    this.server?.updateStatus(taskId, completedStatus);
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
      hilog.info(DOMAIN, TAG, 'A2A Server created successfully');
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to create server: ${JSON.stringify(error)}`);
    }
  }

  // 实现 onConnect，客户端建连时触发，启动服务端
  onConnect(want: Want, proxy: common.AgentHostProxy): void {
    hilog.info(DOMAIN, TAG, `onConnect, want.abilityName: ${want.abilityName}`);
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
    hilog.info(DOMAIN, TAG, `onDisconnect, abilityName: ${want.abilityName}`);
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
