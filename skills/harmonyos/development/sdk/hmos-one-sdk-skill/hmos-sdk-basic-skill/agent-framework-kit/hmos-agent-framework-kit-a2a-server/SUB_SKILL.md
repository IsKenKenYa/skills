---
name: hmos-agent-framework-kit-a2a-server
description: 实现 A2A (Agent to Agent) 协议服务端，通过继承 AgentExtensionAbility 创建 A2A Server 实例，接收客户端 Execute/Cancel/PerceptionSuggest/GetOpening 请求，管理任务状态与产物（Artifact），适用于智能体间通信、小艺 AgentChips 感知推荐场景；仅支持 Stage 模型，起始版本 API 26.0.0。
---

# 通过 AgentAbilityExtension 实现 A2A 协议通信服务端

## 功能描述

本技能指导开发者使用 Agent Framework Kit 的 A2A 协议模块，在 ArkTS 应用中构建 A2A（Agent to Agent）协议服务端。服务端继承 `AgentExtensionAbility`，通过 `createA2AServer` 创建 Server 实例，在生命周期回调中启动/停止服务端、转发请求消息，并通过 `OnDataCallback` 处理客户端的 Execute、Cancel、PerceptionSuggest、GetOpening 等操作，使用 `updateStatus` 更新任务状态、`addArtifact` 返回智能体产物。

**核心能力**：
- 接收客户端请求消息（`onMessage`）并触发智能体执行任务（`OnDataCallback`）
- 管理任务全生命周期状态：已提交 → 工作中 → 已完成/已取消/已失败/已拒绝等（`updateStatus` + `TaskState`）
- 生成并返回任务产物 Artifact（`addArtifact`），支持文本、JSON、URL 等多种 Part 类型
- 响应小艺 AgentChips 感知推荐请求（`PerceptionSuggest` method）

**适用版本**：A2A 协议接口起始版本 26.0.0；`AgentExtensionAbility` 起始版本 24.0.0。

## 使用场景

### 触发词
- "实现 A2A 协议服务端"
- "AgentAbilityExtension 实现 A2A 通信"
- "创建 A2A Server"
- "智能体间 A2A 协议通信"
- "AgentChips 推荐内容回复"
- "PerceptionSuggest 请求处理"
- "createA2AServer"
- "AgentExtensionAbility 生命周期"

### 能做
- 继承 `AgentExtensionAbility` 实现 A2A 服务端，处理跨 App 进程的智能体通信
- 在 `onCreate` 中调用 `createA2AServer` 创建 Server 实例
- 在 `onConnect`/`onDisconnect` 中启动/停止 Server
- 在 `onData` 中调用 `server.onMessage` 转发请求并通过 `proxy.sendData` 回传响应
- 实现 `OnDataCallback` 处理 Execute/Cancel/PerceptionSuggest/GetOpening 等 method
- 使用 `server.updateStatus` 推进任务状态（WORKING → COMPLETED 等）
- 使用 `server.addArtifact` 返回结构化产物（文本、JSON、URL 等）
- 响应小艺 AgentChips 的 PerceptionSuggest 请求，返回推荐内容

### 绝不做
- 不实现 A2A 协议客户端（客户端侧调用由调用方 App 负责）
- 不在 HAR 包中使用（AgentExtensionAbility 不支持 HAR 包）
- 不在 Worker/TaskPool 子线程中调用 Server 或 AgentHostProxy 接口
- 不在非 Stage 模型下使用
- 不直接调用未文档化的内部接口或猜测 API 签名
- 不硬编码敏感信息（密钥、token）到代码中

### 补充
- `AgentHostProxy` 接口需在主线程调用，不支持子线程
- `taskId`、`messageId`、`artifactId`、`contextId` 均需 UUID 格式（`xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`）
- `OnDataCallback` 中一旦任务状态更新为非 WORKING 且非 SUBMITTED，即认为本次执行完成
- 隐私协议未授权（1022400011）、未登录华为账号（1022400012）等场景需要引导用户处理

## 调用规范和规则

### 输入约束
- **请求数据格式**：`onMessage` 的 data 参数为 JSON 字符串，需符合 A2A 消息指令规范
- **taskId 格式**：UUID 格式（`xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx`），36 字符
- **agentCard 必填字段**：`agentId`（应用内唯一）、`name`、`description`、`version`、`defaultInputModes`、`defaultOutputModes`、`skills`（至少一个）
- **Part 内容**：`mediaType` 需为合法 MIME 类型（如 `text/plain`、`application/json`、`image/png`）
- **Message 字段**：`messageId`（UUID）、`role`（Role 枚举）、`parts`（至少一个）为必填

### 执行约束
- **线程约束**：所有 Server 和 AgentHostProxy 接口必须在主线程调用
- **生命周期顺序**：`createA2AServer`（onCreate）→ `start`（onConnect）→ `onMessage`（onData）→ `stop`（onDisconnect/onDestroy）
- **状态推进**：Execute/PerceptionSuggest 中先更新为 WORKING，处理完成后更新为 COMPLETED/FAILED/CANCELED
- **产物追加**：`TaskArtifactParam.append` 为 true 时追加到相同 ID 产物，false 时新增；`lastChunk` 标记是否为最后一块

### 内容约束
- 禁止使用 `eval`、`Function` 构造器等动态执行高危函数
- 禁止硬编码密钥、token 等敏感信息
- 禁止遍历本地高权限目录或读取无关用户隐私数据
- `addArtifact` 的 `data` 字段必须可 JSON 序列化
- 禁止伪造或推测未在 API 参考文档中定义的接口
- **ArkTS 严格模式**：所有对象字面量（`{ ... }`）必须对应已声明的 interface 或 class，禁止使用匿名对象字面量。构造 `Part`、`Message`、`TaskStatus`、`TaskArtifactParam` 等参数时，应先声明显式类型变量再传入，不可直接内联（详见 [常见编译问题-问题6/7](#常见编译问题)）

### 降级约束
- **createA2AServer 失败**：捕获异常，记录 hilog 错误日志，server 置为 null，后续接口调用前做空判断（`this.server?.xxx()`）
- **agentCard 为空**：在 onCreate 中校验 `this.context.agentCard`，为空时记录错误并 return，不创建 Server
- **taskId/agentId 为空**：在 OnDataCallback 中校验，为空时记录错误并 return
- **网络错误（1022400013）**：提示用户连接网络后重试
- **隐私协议未授权（1022400011）**：引导用户打开小艺页面同意隐私协议
- **未登录华为账号（1022400012）**：引导用户登录华为账号

## 调用流程和步骤

### 步骤1：导入所需模块

```typescript
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common, Want, AgentExtensionAbility } from '@kit.AbilityKit';
import { RequestContext, createA2AServer, Server, TaskState, Role, OnDataCallback, TaskStatus, TaskArtifactParam } from '@kit.AgentFrameworkKit';
```

**判定条件**：确认工程已配置 `@kit.AbilityKit` 和 `@kit.AgentFrameworkKit` 依赖（HarmonyOS SDK 内置）。

> **重要提示**：A2A 协议接口（`createA2AServer`、`Server`、`RequestContext`、`OnDataCallback`、`TaskState`、`Role`、`TaskStatus`、`TaskArtifactParam` 等）起始版本为 **26.0.0**。若当前 SDK 低于 API 26（如 API 24），`@kit.AgentFrameworkKit` 仅导出 FunctionComponent 等非 A2A 接口，上述 import 会报 "Module has no exported member" 错误。此时需将 `compatibleSdkVersion`/`targetSdkVersion` 升级到 26.0.0 及以上；若暂时无法升级，可创建本地类型声明文件（`.ets`）定义所需接口和 `createA2AServer` 桩函数，将 import 改为从本地文件导入，详见 [常见编译问题-问题5](#常见编译问题)。

### 步骤2：继承 AgentExtensionAbility 并定义 OnDataCallback

```typescript
const TAG: string = '=====A2AServer====';
const DOMAIN: number = 0x0000;

export default class MyAgentExtensionAbility extends AgentExtensionAbility {
  private server: Server | null = null;

  private agentOnData: OnDataCallback = (method: string, context: RequestContext): void => {
    const agentId: string = context.getAgentId() ?? '';
    if (!agentId) {
      hilog.error(DOMAIN, TAG, 'Agent ID not found in request context');
      return;
    }
    const taskId: string = context.getTaskId() ?? '';
    switch (method) {
      case 'Execute':
        this.handleExecute(context, taskId);
        break;
      case 'Cancel':
        this.handleCancel(taskId);
        break;
      case 'PerceptionSuggest':
        this.handlePerceptionSuggest(context, taskId);
        break;
      default:
        hilog.warn(DOMAIN, TAG, `Unsupported method: ${method}`);
        break;
    }
  };
}
```

**分支逻辑**：
- method 为 `Execute`：触发执行操作，更新 WORKING → 生成 Artifact → 更新 COMPLETED
- method 为 `Cancel`：停止指定任务，更新 CANCELED
- method 为 `PerceptionSuggest`：返回感知推荐 chips，更新 COMPLETED
- method 为 `GetOpening`：返回开场白，更新 COMPLETED
- 其他 method：记录 warn 日志并忽略

**终止条件**：任务状态更新为非 WORKING 且非 SUBMITTED 时，本次执行完成。

### 步骤3：实现 onCreate，创建 A2A Server

```typescript
async onCreate(want: Want): Promise<void> {
  try {
    const card = this.context.agentCard;
    if (!card) {
      hilog.error(DOMAIN, TAG, 'AgentCard is empty, cannot create A2A server');
      return;
    }
    this.server = createA2AServer(card, this.agentOnData, want);
    hilog.info(DOMAIN, TAG, 'A2A Server created successfully');
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Failed to create server: ${JSON.stringify(error)}`);
  }
}
```

**参数说明**：
- `agentCard`：来自 `this.context.agentCard`，在 `agent_config.json` 中配置
- `onData`：OnDataCallback 回调函数
- `want`（可选）：包含 A2A 版本信息的 Want 对象

### 步骤4：实现 onConnect，启动服务端

```typescript
onConnect(want: Want, proxy: common.AgentHostProxy): void {
  hilog.info(DOMAIN, TAG, `onConnect, abilityName: ${want.abilityName}`);
  this.server?.start();
}
```

### 步骤5：实现 onData，转发请求消息

```typescript
async onData(proxy: common.AgentHostProxy, data: string): Promise<void> {
  try {
    this.server?.onMessage(data, (response: string) => {
      proxy.sendData(response);
    });
  } catch (error) {
    hilog.error(DOMAIN, TAG, `onData failed: ${JSON.stringify(error)}`);
  }
}
```

**说明**：`onMessage` 接收客户端 JSON 请求字符串，通过 `sender` 回调返回响应，响应经 `proxy.sendData` 发回客户端。

### 步骤6：实现 onDisconnect 和 onDestroy，停止服务端

```typescript
onDisconnect(want: Want, proxy: common.AgentHostProxy): void {
  hilog.info(DOMAIN, TAG, 'onDisconnect');
  this.server?.stop();
}

onDestroy(): void {
  hilog.info(DOMAIN, TAG, 'onDestroy');
  this.server?.stop();
  this.server = null;
}
```

### 步骤7（可选）：处理 Execute 业务逻辑

> **ArkTS 严格模式注意**：以下代码使用显式类型变量（`Part`、`Message`、`TaskStatus`、`TaskArtifactParam`）代替内联对象字面量，以符合 `arkts-no-untyped-obj-literals` 规则。详见 [常见编译问题-问题6](#常见编译问题)。

```typescript
private handleExecute(context: RequestContext, taskId: string): void {
  const userInput: string = context.getUserInput(';');
  hilog.info(DOMAIN, TAG, `Execute, taskId: ${taskId}, input: ${userInput}`);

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
  this.server?.updateStatus(taskId, workingStatus);

  // 生成并添加产物 Artifact
  const artifactPart: Part = {
    mediaType: 'application/json',
    data: { action: 'completed', result: 'Task finished successfully', input: userInput }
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
  this.server?.updateStatus(taskId, completedStatus);
}
```

### 步骤8（可选）：处理 PerceptionSuggest（AgentChips 场景）

> **ArkTS 严格模式注意**：与步骤7相同，使用显式类型变量。`data` 字段中的结构化数据建议定义对应 interface。

```typescript
interface SuggestionCandidate {
  text: string;
  reply: string;
}

interface ChipsData {
  suggestionCandidates: SuggestionCandidate[];
}

private handlePerceptionSuggest(context: RequestContext, taskId: string): void {
  const metadata: object = context.getMetadata();
  hilog.info(DOMAIN, TAG, `PerceptionSuggest, metadata: ${JSON.stringify(metadata)}`);

  // 构造推荐内容 chips
  const candidates: SuggestionCandidate[] = [
    { text: '最新的电视剧', reply: '最新的电视剧' },
    { text: '热门电影推荐', reply: '热门电影推荐' }
  ];
  const chipsData: ChipsData = { suggestionCandidates: candidates };
  const chipsPart: Part = {
    data: chipsData,
    mediaType: 'application/json'
  };
  const chipsArtifact: TaskArtifactParam = {
    artifactId: 'artifact-1',
    parts: [chipsPart],
    append: false,
    lastChunk: true
  };
  this.server?.addArtifact(taskId, chipsArtifact);

  // 更新为 COMPLETED 状态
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
  this.server?.updateStatus(taskId, completedStatus);
}
```

### 步骤9：错误处理

```typescript
try {
  this.server?.updateStatus(taskId, status);
} catch (error) {
  const err = error as Error & { code?: number; message?: string };
  switch (err.code) {
    case 1022400010:
      hilog.error(DOMAIN, TAG, 'Invalid parameter, check taskId format and status fields');
      break;
    case 1022420001:
      hilog.error(DOMAIN, TAG, 'Memory allocation failed, check device memory');
      break;
    default:
      hilog.error(DOMAIN, TAG, `updateStatus failed: ${err.code}, ${err.message}`);
  }
}
```

### 步骤10：降级处理

```typescript
if (this.server === null) {
  hilog.warn(DOMAIN, TAG, 'Server not initialized, skip processing');
  return;
}
```

## 核心 API 速查

| 接口/类型 | 签名 | 说明 | 起始版本 |
| --- | --- | --- | --- |
| `createA2AServer` | `createA2AServer(agentCard, onData, want?): Server` | 创建 A2A Server 实例 | 26.0.0 |
| `Server.start` | `start(): void` | 启动服务端 | 26.0.0 |
| `Server.stop` | `stop(): void` | 停止服务端 | 26.0.0 |
| `Server.onMessage` | `onMessage(data: string, sender: ProxySender): void` | 处理客户端消息请求 | 26.0.0 |
| `Server.onAuth` | `onAuth(data: string): string` | 处理密钥协商请求 | 26.0.0 |
| `Server.updateStatus` | `updateStatus(taskId: string, status: TaskStatus): void` | 更新任务状态 | 26.0.0 |
| `Server.addArtifact` | `addArtifact(taskId: string, param: TaskArtifactParam): void` | 添加任务产物 | 26.0.0 |
| `OnDataCallback` | `(method: string, context: RequestContext) => void` | 请求处理回调 | 26.0.0 |
| `RequestContext.getAgentId` | `getAgentId(): string \| undefined` | 获取智能体 ID | 26.0.0 |
| `RequestContext.getTaskId` | `getTaskId(): string \| undefined` | 获取任务 ID | 26.0.0 |
| `RequestContext.getUserInput` | `getUserInput(delimiter?: string): string` | 获取用户输入 | 26.0.0 |
| `RequestContext.getMessage` | `getMessage(): Message \| undefined` | 获取消息体 | 26.0.0 |
| `RequestContext.getMetadata` | `getMetadata(): object` | 获取元数据 | 26.0.0 |
| `RequestContext.getRelatedTasks` | `getRelatedTasks(): Task[]` | 获取关联任务 | 26.0.0 |
| `RequestContext.getCurrentTask` | `getCurrentTask(): Task \| undefined` | 获取当前任务 | 26.0.0 |
| `RequestContext.getContextId` | `getContextId(): string \| undefined` | 获取上下文 ID | 26.0.0 |
| `TaskState` | 枚举 | SUBMITTED(0)/WORKING(1)/INPUT_REQUIRED(2)/COMPLETED(3)/CANCELED(4)/FAILED(5)/REJECTED(6)/AUTH_REQUIRED(7)/UNSPECIFIED(8) | 26.0.0 |
| `Role` | 枚举 | AGENT(0)/USER(1)/UNSPECIFIED(2) | 26.0.0 |
| `AgentHostProxy.sendData` | `sendData(data: string): void` | 向客户端发送数据 | 24.0.0 |
| `AgentHostProxy.authorize` | `authorize(handshakeData: string): void` | 发送安全认证请求 | 24.0.0 |
| `AgentExtensionAbility.context` | `AgentExtensionContext` | 上下文，含 `agentCard` 属性 | 24.0.0 |

> 完整 API 定义详见 [references/a2a-protocol-api-reference.md](references/a2a-protocol-api-reference.md) 和 [references/agent-extension-ability-reference.md](references/agent-extension-ability-reference.md)。

## OnDataCallback method 取值说明

| method 值 | 触发场景 | 服务端处理 |
| --- | --- | --- |
| `Execute` | 客户端发送 SendMessage/SendStreamingMessage，触发对话交互/长任务陪伴/UI控制陪伴/原生控制 | 读取 context 信息 → updateStatus(WORKING) → addArtifact → updateStatus(COMPLETED) |
| `Cancel` | 客户端发送 CancelTask 请求 | 停止指定任务 → updateStatus(CANCELED) |
| `PerceptionSuggest` | 小艺初始化期间获取感知建议 chips | 读取 metadata → addArtifact(推荐内容) → updateStatus(COMPLETED) |
| `GetOpening` | 小艺初始化期间获取应用开场白 | 返回开场白文本 → updateStatus(COMPLETED) |

## 错误码说明

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 1022400010 | Invalid parameter（参数错误） | 检查 taskId（UUID 格式）、agentCard 必填字段、status 参数是否符合要求 |
| 1022400011 | Privacy agreement not accepted（隐私协议未授权） | 引导用户打开小艺页面时同意隐私协议 |
| 1022400012 | HUAWEI ID not signed in（未登录华为账号） | 引导用户登录设备上的华为账号 |
| 1022400013 | Internet error（网络错误） | 连接网络后重新尝试 |
| 1022400014 | Internal error（内部错误） | 建议到应用市场下载最新版小艺 App |
| 1022420001 | Memory allocation failed（内存分配失败） | 检查设备内存占用，重启 Agent 所在 App |
| 35600002 | Failed to send the IPC message（IPC 消息发送失败） | 检查客户端连接状态，确保 proxy 有效 |

> 完整错误码定义详见 [references/error-codes-reference.md](references/error-codes-reference.md)。

## 编译和修复问题

### 依赖声明

本技能依赖以下 HarmonyOS 内置 Kit，无需额外安装 npm 包：

| Kit | 导入路径 | 说明 |
| --- | --- | --- |
| Agent Framework Kit | `@kit.AgentFrameworkKit` | A2A 协议接口（createA2AServer、Server 等） |
| Ability Kit | `@kit.AbilityKit` | AgentExtensionAbility、common、Want |
| Performance Analysis Kit | `@kit.PerformanceAnalysisKit` | hilog 日志 |

### 环境要求
- HarmonyOS SDK：API version 26.0.0 及以上（A2A 协议接口 `createA2AServer`、`Server`、`RequestContext` 等要求）；`AgentExtensionAbility` 及 `AgentHostProxy` 从 API 24.0.0 起可用
- 模型约束：仅支持 Stage 模型
- AgentExtensionAbility 不支持在 HAR 包中使用
- **SDK 版本检查**：若 `@kit.AgentFrameworkKit` 无法导入 A2A 类型，检查 `build-profile.json5` 中 `compatibleSdkVersion` 和 `targetSdkVersion` 是否 ≥ 26.0.0；若 SDK 仅有 API 24（如 HarmonyOS 6.1.1），A2A 类型不可用，需升级 SDK 或使用本地类型声明降级方案（见 [常见编译问题-问题5](#常见编译问题)）

### 模块配置（module.json5）

在 `module.json5` 的 `extensionAbilities` 中注册 AgentExtensionAbility，并配置 `agent_config` metadata：

```json5
{
  "module": {
    "extensionAbilities": [
      {
        "name": "MyAgentExtensionAbility",
        "srcEntry": "./ets/agentability/MyAgentExtensionAbility.ets",
        "type": "service",
        "exported": true,
        "metadata": [
          {
            "name": "ohos.agent.agent_config",
            "resource": "$profile:agent_config"
          }
        ]
      }
    ]
  }
}
```

> 完整 module.json5 示例见 [assets/module.json5](assets/module.json5)，agent_config.json 示例见 [assets/agent_config.json](assets/agent_config.json)。

### 常见编译问题

**问题1：导入 `@kit.AgentFrameworkKit` 报错 "Cannot find module"**
```
Error: Cannot find module '@kit.AgentFrameworkKit'
```
**解决方法**：确认工程的 `compileSdkVersion` / `compatibleSdkVersion` 设置为 26.0.0 及以上，且 SDK 已正确安装。

**问题2：AgentExtensionAbility 类型未找到**
```
Error: Cannot find name 'AgentExtensionAbility'
```
**解决方法**：确认从 `@kit.AbilityKit` 导入：`import { AgentExtensionAbility } from '@kit.AbilityKit';`

**问题3：createA2AServer 参数类型不匹配**
```
Error: Argument of type 'X' is not assignable to parameter of type 'common.AgentCard'
```
**解决方法**：确保 `agentCard` 来自 `this.context.agentCard`（类型为 `common.AgentCard`），不要手动构造不完整的对象。

**问题4：HAR 包中使用 AgentExtensionAbility 报错**
**解决方法**：AgentExtensionAbility 不支持在 HAR 包中使用，需将能力放在主模块（HAP）中。

**问题5：`@kit.AgentFrameworkKit` 导入 A2A 类型报 "Module has no exported member"**
```
Error: Module '"@kit.AgentFrameworkKit"' has no exported member 'createA2AServer'.
Error: Module '"@kit.AgentFrameworkKit"' has no exported member 'RequestContext'.
Error: 'createA2AServer' is not exported from Kit '@kit.AgentFrameworkKit'.
```
**原因**：当前 SDK 版本低于 API 26（如 API 24 / HarmonyOS 6.1.1），`@kit.AgentFrameworkKit` 仅导出 `FunctionComponent`、`FunctionController` 等非 A2A 接口，A2A 协议接口从 API 26.0.0 起才开始导出。
**解决方法**：
1. **首选**：将工程的 `compatibleSdkVersion` 和 `targetSdkVersion` 升级到 26.0.0 及以上，确保 SDK 已安装 API 26 组件。
2. **降级方案**（SDK 暂不支持 API 26 时）：创建本地类型声明文件（如 `A2ATypes.ets`），定义所需的接口（`Server`、`RequestContext`、`Part`、`Message`、`TaskStatus`、`TaskArtifactParam` 等）、枚举（`TaskState`、`Role`）、回调类型（`OnDataCallback`、`ProxySender`）以及 `createA2AServer` 桩函数。将 import 从 `@kit.AgentFrameworkKit` 改为从本地文件导入（如 `import { ... } from './A2ATypes'`）。待 SDK 升级到 API 26 后，再将 import 切回 `@kit.AgentFrameworkKit`。
   > **桩函数实现注意**：`createA2AServer` 桩函数返回的 `Server` 实例**必须用 `class` 实现**（如 `class A2AServerStub implements Server { ... }` 然后 `return new A2AServerStub()`），**不能用对象字面量**（即使是 `const stub: Server = { start(): void {} ... }` 这种带类型注解的写法也会触发 `arkts-no-untyped-obj-literals`，因为对象字面量中的方法简写语法不被 ArkTS 严格模式接受）。详见 [常见编译问题-问题8](#问题8createa2aserver-桩函数使用对象字面量报-arkts-no-untyped-obj-literals)。

**问题6：ArkTS 严格模式报 "Object literal must correspond to some explicitly declared class or interface" (arkts-no-untyped-obj-literals)**
```
Error: Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)
```
**原因**：ArkTS 严格模式禁止使用匿名对象字面量（如 `{ mediaType: 'text/plain', text: '...' }`），所有对象字面量必须对应已声明的 interface 或 class。
**解决方法**：为每个对象字面量定义显式类型变量。例如，将内联写法：
```typescript
// 错误写法 - ArkTS 严格模式不允许
this.server?.updateStatus(taskId, {
  state: TaskState.WORKING,
  message: {
    messageId: 'msg1',
    role: Role.AGENT,
    parts: [{ mediaType: 'text/plain', text: 'Starting...' }]
  }
});
```
改为显式类型变量写法：
```typescript
// 正确写法 - 每个对象字面量都有显式类型
const part: Part = { mediaType: 'text/plain', text: 'Starting...' };
const message: Message = { messageId: 'msg1', role: Role.AGENT, parts: [part] };
const status: TaskStatus = { state: TaskState.WORKING, message: message };
this.server?.updateStatus(taskId, status);
```

**问题7：ArkTS 严格模式报 "Array literals must contain elements of only inferrable types" (arkts-no-noninferrable-arr-literals)**
```
Error: Array literals must contain elements of only inferrable types (arkts-no-noninferrable-arr-literals)
```
**原因**：数组中包含匿名对象字面量时，编译器无法推断元素类型。
**解决方法**：先将数组元素赋值给显式类型变量，再放入数组。例如 `const part: Part = { ... }; parts: [part]` 而非 `parts: [{ ... }]`。参见问题6的解决方法。

<a id="问题8createa2aserver-桩函数使用对象字面量报-arkts-no-untyped-obj-literals"></a>
**问题8：`createA2AServer` 桩函数使用对象字面量报 `arkts-no-untyped-obj-literals`**
```
Error: Object literal must correspond to some explicitly declared class or interface (arkts-no-no-untyped-obj-literals)
At File: .../A2ATypes.ets:105:24
```
**原因**：在使用 [问题5](#问题5kitagentframeworkkit-导入-a2a-类型报-module-has-no-exported-member) 的降级方案创建本地 `A2ATypes.ets` 时，若 `createA2AServer` 桩函数返回值用对象字面量实现（即使变量有 `: Server` 显式类型注解），ArkTS 严格模式仍会报 `arkts-no-untyped-obj-literals`。这是因为对象字面量中的**方法简写语法**（`start(): void { ... }`、`onMessage(data: string, sender: ProxySender): void { ... }`）不被严格模式接受——即使外层变量有类型注解，内层的方法简写仍会被视为匿名对象结构。
**错误写法**：
```typescript
// 错误 - 即使有 `: Server` 注解，方法简写语法仍触发 arkts-no-untyped-obj-literals
export function createA2AServer(agentCard: common.AgentCard, onData: OnDataCallback, want?: Want): Server {
  const stub: Server = {
    start(): void { },
    stop(): void { },
    onMessage(data: string, sender: ProxySender): void { sender(data); },
    onAuth(data: string): string { return data; },
    updateStatus(taskId: string, status: TaskStatus): void { },
    addArtifact(taskId: string, param: TaskArtifactParam): void { },
  };
  return stub;
}
```
**正确写法**（用 `class implements Server` 返回类实例）：
```typescript
class A2AServerStub implements Server {
  start(): void { }
  stop(): void { }
  onMessage(data: string, sender: ProxySender): void { sender(data); }
  onAuth(data: string): string { return data; }
  updateStatus(taskId: string, status: TaskStatus): void { }
  addArtifact(taskId: string, param: TaskArtifactParam): void { }
}

export function createA2AServer(agentCard: common.AgentCard, onData: OnDataCallback, want?: Want): Server {
  return new A2AServerStub();
}
```
**解决方法**：将桩函数的返回值实现为 `class XxxStub implements Server`，然后 `return new XxxStub()`。类实例不会被 `arkts-no-untyped-obj-literals` 规则检查，是最可靠的桩实现方式。

## 常见问题与解决方法

### Q1：onCreate 中 `this.context.agentCard` 为空
**原因**：未在 `module.json5` 中配置 `agent_config` metadata，或 `agent_config.json` 文件路径不正确。
**解决方法**：
- 在 `extensionAbilities` 中添加 `metadata`，name 为 `ohos.agent.agent_config`，resource 指向 `$profile:agent_config`
- 将 `agent_config.json` 放在 `resources/base/profile/` 目录下
- 确认 `agent_config.json` 包含必填字段：`agentId`、`name`、`description`、`version`、`skills`

### Q2：OnDataCallback 中 context.getTaskId() 返回 undefined
**原因**：部分 method（如 GetOpening）可能不携带 taskId。
**解决方法**：对 taskId 做空判断 `context.getTaskId() ?? ''`，为空时根据 method 类型决定是否跳过 updateStatus/addArtifact。

### Q3：调用 server.updateStatus 后客户端未收到状态更新
**原因**：可能未调用 `server.start()`，或 `onData` 中未正确调用 `server.onMessage` 转发请求。
**解决方法**：
- 确认 `onConnect` 中调用了 `this.server?.start()`
- 确认 `onData` 中调用了 `this.server?.onMessage(data, sender)` 并通过 `proxy.sendData(response)` 回传
- 确认 `onDisconnect`/`onDestroy` 中调用了 `stop()` 但不是过早调用

### Q4：PerceptionSuggest 请求返回的 chips 客户端不显示
**原因**：Artifact 的 `mediaType` 不是 `application/json`，或 `data` 结构不符合小艺 AgentChips 报文格式。
**解决方法**：
- 确认 `parts[0].mediaType` 为 `"application/json"`
- 确认 `data` 包含 `suggestionCandidates` 数组，每项含 `text` 和 `reply` 字段

### Q5：调用 proxy.sendData 抛出 35600002 错误
**原因**：IPC 消息发送失败，客户端可能已断开连接。
**解决方法**：用 try-catch 捕获异常，记录日志，等待 `onDisconnect` 回调清理资源。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "skillName": "hmos-agentframework-kit-a2a-server",
  "abilityClass": "MyAgentExtensionAbility extends AgentExtensionAbility",
  "serverLifecycle": "onCreate(createA2AServer) -> onConnect(start) -> onData(onMessage) -> onDisconnect(stop) -> onDestroy(stop)",
  "supportedMethods": ["Execute", "Cancel", "PerceptionSuggest", "GetOpening"],
  "apiUsed": [
    "createA2AServer",
    "Server.start",
    "Server.stop",
    "Server.onMessage",
    "Server.updateStatus",
    "Server.addArtifact",
    "RequestContext.getAgentId",
    "RequestContext.getTaskId",
    "RequestContext.getUserInput",
    "RequestContext.getMessage",
    "RequestContext.getMetadata",
    "AgentHostProxy.sendData",
    "AgentExtensionContext.agentCard"
  ],
  "apiVersion": "26.0.0"
}
```

## 参考文档

- [API 开发指南 - 通过 AgentAbilityExtension 实现 A2A 协议通信](references/hmaf-a2a-dev-guide.md)
- [A2A 协议 API 参考（A2A 模块）](references/a2a-protocol-api-reference.md)
- [AgentExtensionAbility API 参考](references/agent-extension-ability-reference.md)
- [AgentHostProxy API 参考](references/agent-host-proxy-reference.md)
- [AgentExtensionContext API 参考](references/agent-extension-context-reference.md)
- [AgentCard API 参考](references/agent-card-reference.md)
- [ArkTS API 错误码参考](references/error-codes-reference.md)

## 完整示例代码

- [标准 A2A 服务端完整示例（Execute/Cancel/PerceptionSuggest/GetOpening）](assets/a2a_server_full_example.ets)
- [AgentChips 感知推荐响应示例](assets/agentchips_response_example.ets)
- [agent_config.json 配置示例](assets/agent_config.json)
- [module.json5 模块配置示例](assets/module.json5)
