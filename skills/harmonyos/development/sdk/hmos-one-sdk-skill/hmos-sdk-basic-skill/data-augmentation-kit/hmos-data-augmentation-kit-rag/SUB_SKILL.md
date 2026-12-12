---
name: hmos-data-augmentation-kit-rag
description: 基于Data Augmentation Kit的RAG（检索增强生成）能力实现端侧知识问答，从知识库智能检索相关内容并由大语言模型流式生成答案，支持思考过程(THOUGHT)、参考来源(REFERENCE)、最终答案(ANSWER)三类流式输出，需开发者自行接入LLM并完成知识加工，适用于企业客服、医疗辅助、IT支持等知识问答场景
---

# RAG 知识问答技能

## 功能描述

本技能提供 HarmonyOS Data Augmentation Kit 中 RAG（Retrieval-Augmented Generation，检索增强生成）模块的端侧知识问答开发能力。RAG 融合智能检索与知识库技术，工作流程为：请求大语言模型解析用户问题 → 智能检索知识库内容 → 大模型融合检索结果生成自然回复。开发者通过接入 `@kit.DataAugmentationKit` 的 `rag` 能力，可快速实现流式知识问答、智慧助手等业务场景。

核心能力包括：
- 创建/关闭 RAG 会话（`createRagSession` / `close`）
- 继承 `ChatLLM` 抽象类实现自定义大模型客户端（`streamChat` / `cancel`）
- 流式问答（`streamRun`），输出思考过程、检索参考、最终答案
- 用户反馈上报（`feedback`）
- 通过资源文件深度定制超参、提示词模板、分析过程模板

**起始版本**：6.0.0(20)
**系统能力**：SystemCapability.DataAugmentation.RAG
**模型约束**：仅可在 Stage 模型下使用；不支持多线程调用（同一时刻仅能有一个 RagSession 执行 streamRun 或 cancel）

## 使用场景

### 触发词
- "RAG知识问答" / "检索增强生成"
- "Data Augmentation Kit RAG"
- "知识问答开发" / "知识库问答"
- "createRagSession" / "streamRun" / "ChatLLM"
- "RAG配置超参" / "配置提示词模板" / "配置分析过程模板"
- "企业客服问答" / "医疗辅助问答" / "IT支持问答"

### 能做
- 创建 RagSession 会话并配置 LLM 客户端与检索参数
- 继承 ChatLLM 实现与任意大语言模型（如 ModelArts qwen3）的流式交互
- 调用 streamRun 发起流式知识问答，按需输出 THOUGHT/REFERENCE/ANSWER
- 通过 cancel 取消进行中的问答
- 通过资源文件配置超参（hyper_param.json）、提示词模板（prompt_template.json）、分析过程模板（thought_template.json）
- 上报用户对问答结果的反馈（feedback）

### 绝不做
- 不提供敏感词风控检测能力（开发者需自行对用户输入与 RAG 返回内容做风控）
- 不提供知识加工能力（需先完成知识加工生成知识库，否则无法问答）
- 不支持多线程调用 streamRun/cancel
- 不支持在非 Stage 模型下使用
- 不替代开发者选择或部署大语言模型（LLM 由开发者自行选择，需上下文长度至少 30k Tokens）

### 补充
- 知识问答需先对数据源进行知识加工生成知识库
- 用户问答时 RAG 可使用的历史记录范围为最近 1 次问答内容
- 开发者应选择上下文长度至少 30k Tokens 的 LLM（如 Qwen2.5-7B-32K、Mistral-7B-Instruct-v0.2、Llama-3.1-8B），否则可能因上下文超限导致问答失败
- 问答支持的语言受所选 LLM 影响

## 调用规范和规则

### 输入约束
- 问题长度：streamRun 的 question 参数上限 1000 字节（UTF-8 下一个汉字占 3 个字符）
- streamChat 的 query 参数：最大 20000 字节（已含 RAG 拼接的提示 prompt）
- LLMStreamAnswer.chunk：单次问答所有流式返回结果长度上限 8192 字节
- LLMStreamAnswer.err.code：取值范围 [1021011000, 1021012000)，超出报 1021000000
- LLMStreamAnswer.err.name/message：长度上限 1000 字符，超出截断
- chatId 取值范围：[0, 2147483647]
- FeedbackInfo.score：取值范围 [1, 5]
- FeedbackInfo.comment：长度上限 1000 字节
- Answer.data：最多返回 600 个 chunk
- 超参取值校验区间：retrieveTimeoutSeconds [3,20]、llmChunkTimeoutSeconds [2,30]、llmOutputTimeoutSeconds [10,200]、defaultHisLen [1,8]、summaryDefaultHisLen [1,8]
- 分析过程模板文本长度上限：600 字节（约 200 汉字）

### 执行约束
- 最大检索超时：20 秒（可配，下限 3 秒）
- 最大流式输出超时：30 秒（可配，下限 2 秒）
- 最大 LLM 超时：200 秒（可配，下限 10 秒）
- 不支持多线程：同一时刻仅能有一个 RagSession 执行 streamRun 或 cancel
- 接口需在页面或自定义组件生命周期内调用

### 内容约束
- 禁止使用未通过知识加工的数据库表作为知识库
- 禁止在 streamChat 中使用硬编码的 API Key（生产环境须从安全配置读取）
- 禁止使用 eval、exec 等高危函数
- 配置文件中的超参名称/模板参数名必须与给定名称严格一致才能生效
- thoughtStart 模板值不能为空字符串（会配置失败），其余模板可配置为空

### 降级约束
- LLM 网络失败：streamChat 返回 LLM_REQUEST_ERROR，RAG 报 1021000003，提示用户检查网络并重试
- LLM 超时：streamChat 返回 LLM_TIMEOUT，RAG 报 1021000001，建议优化 LLM 实现或重试
- LLM 繁忙：streamChat 返回 LLM_BUSY，RAG 报 1021000004，建议等待后重试
- LLM 加载失败：streamChat 返回 LLM_LOAD_FAILED，RAG 报 1021000002，建议检查模型资源与内存
- 知识库不可用：报 1021000012，提示检查 knowledge_schema.json 配置
- 会话已关闭：报 1021000008，提示重新创建 RagSession
- 会话繁忙：报 1021000007，提示等待前一次 streamRun 结束

## 调用流程和步骤

### 步骤 1：开发准备

**前置校验**：
1. 确认工程为 Stage 模型。
2. 在 `entry/src/main/module.json5` 中申请网络权限（streamChat 需与 LLM 交互）。
3. 完成知识加工配置（放置 knowledge_schema.json 到 `src/main/resources/rawfile/arkdata/knowledge/`，源数据库需开启 `enableSemanticIndex: true`）。

**权限声明**（详见 [module.json5 示例](assets/module.json5)）：
```json
"requestPermissions": [
  { "name": "ohos.permission.INTERNET" }
]
```

### 步骤 2：导入模块

```typescript
import { rag, retrieval } from '@kit.DataAugmentationKit';
import { relationalStore } from '@kit.ArkData';
import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤 3：实现 HTTP 工具类与大模型交互

创建 HttpUtils 工具类，负责拼装 LLM 请求报文、注册流式接收回调、发起流式 HTTP 请求。推荐使用流式交互以获得更好用户体验。

> 完整代码见 [HttpUtils.ets](assets/HttpUtils.ets)

```typescript
class HttpUtils {
  httpRequest?: http.HttpRequest;
  url: string = 'https://api.modelarts-maas.com/v1/chat/completions';
  isFinished: boolean = false;
  // 拼装请求 option（含 stream:true、temperature、model 等）
  initOption(question: string): http.HttpRequestOptions { /* ... */ }
  // 发起流式请求
  async requestInStream(question: string): Promise<void> { /* ... */ }
  // 注册数据接收回调
  on(callback: Callback<ArrayBuffer>): void { /* ... */ }
  // 释放资源
  end(): void { /* ... */ }
  cancel(): void { /* ... */ }
}
```

**判定条件**：LLM 返回数据需以 `data:` 前缀的 SSE 格式逐行解析；遇到 `[DONE]` 标记时 `isFinished = true`。

### 步骤 4：继承 ChatLLM 实现大模型客户端

继承 `rag.ChatLLM`，实现 `streamChat`（RAG 在问题预处理与回答生成时回调）和 `cancel`。在 streamChat 中解析 LLM 返回报文，组装 `LLMStreamAnswer` 并通过 callback 返回给 RagSession。

> 完整代码见 [MyChatLlm.ets](assets/MyChatLlm.ets)

```typescript
export default class MyChatLLM extends rag.ChatLLM {
  async streamChat(query: string, callback: Callback<rag.LLMStreamAnswer>): Promise<rag.LLMRequestInfo> {
    let ret: rag.LLMRequestStatus = rag.LLMRequestStatus.LLM_SUCCESS;
    try {
      let dataCallback = (data: ArrayBuffer) => {
        const answer = parseLLMResponse(data); // 解析 SSE data: 块
        if (answer) { HttpUtils.isFinished = answer.isFinished; callback(answer); }
      };
      HttpUtils.on(dataCallback);
      HttpUtils.requestInStream(query);
    } catch (err) {
      hilog.error(0, TAG, `Request LLM failed, code: ${err.code}, msg: ${err.message}`);
      ret = rag.LLMRequestStatus.LLM_REQUEST_ERROR;
    }
    return { chatId: 0, status: ret };
  }
  cancel(chatId: number): void { HttpUtils.cancel(); }
}
```

**分支逻辑**：若 LLM 返回 `error_code` 字段，组装 `LLMStreamAnswer.err`（code 在 [1021011000,1021012000)）并通过 callback 上报。

### 步骤 5：构造 Config 配置

组装 `rag.Config`，包含三个属性：
- `llm`：步骤 4 的 ChatLLM 实例
- `retrievalConfig`：知识库数据库配置（向量库 + 倒排索引库两个 ChannelConfig）
- `retrievalCondition`：检索条件与多路召回排序配置（InvertedIndexRecallCondition + VectorRecallCondition + RerankMethod）

> 完整代码见 [Config.ets](assets/Config.ets)

```typescript
let config: rag.Config = {
  llm: new MyChatLlm(),
  retrievalConfig: retrievalConfig,
  retrievalCondition: retrievalCondition
};
```

**终止条件**：Config 构造完成，所有字段满足 API 约束（retrievalConfig 参考 [dataaugmentation-retrieval-api.md](references/dataaugmentation-retrieval-api.md)）。

### 步骤 6：创建 RagSession

在 Ability 的 `onWindowStageCreate` 中调用 `rag.createRagSession`，存入 AppStorage 供全局使用。

> 完整代码见 [EntryAbility.ets](assets/EntryAbility.ets)

```typescript
rag.createRagSession(this.context, config.getRAGConfig()).then((data: rag.RagSession) => {
  AppStorage.setOrCreate<rag.RagSession>('RagSessionObject', data);
}).catch((err: BusinessError) => {
  hilog.error(DOMAIN, TAG, `createRagSession failed, code: ${err.code}, msg: ${err.message}.`);
});
```

**错误处理**：若报 1021000006（会话已存在），可复用原 session 或先 close 再重建。

### 步骤 7：发起流式问答

调用 `session.streamRun`，传入问题、RunConfig（answerTypes）与回调。按 `stream.type` 分别累加 THOUGHT/REFERENCE/ANSWER 数据。

> 完整代码见 [Index.ets](assets/Index.ets)

```typescript
let config: rag.RunConfig = { answerTypes: [rag.StreamType.THOUGHT, rag.StreamType.ANSWER] };
session.streamRun(this.inputStr, config, (err: BusinessError, stream: rag.Stream) => {
  if (err) {
    this.answerStr = `streamRun inner failed. code: ${err.code}, msg: ${err.message}`;
  } else {
    switch (stream.type) {
      case rag.StreamType.THOUGHT: this.thoughtStr += stream.answer.chunk; break;
      case rag.StreamType.ANSWER:  this.answerStr += stream.answer.chunk; break;
      case rag.StreamType.REFERENCE: hilog.info(0, TAG, `ref: ${JSON.stringify(stream)}`); break;
    }
  }
}).catch((e: BusinessError) => {
  this.answerStr = `streamRun failed. code: ${e.code}, msg: ${e.message}`;
});
```

**终止条件**：回调中 `stream.isFinished === true` 表示本轮问答结束。

### 步骤 8：取消问答（可选）

```typescript
await session.cancel(runId); // runId 为 streamRun 返回值
```

### 步骤 9：关闭会话与释放资源

在 `onWindowStageDestroy` 中调用 `session.close()` 并关闭数据库连接。

```typescript
const session = AppStorage.get<rag.RagSession>('RagSessionObject') as rag.RagSession;
session?.close().catch(() => { hilog.error(DOMAIN, TAG, 'close rag session failed'); });
```

### 步骤 10：可选配置（资源文件）

在 `src/main/resources/rawfile/arkdata/rag/` 下放置配置文件实现深度定制：
- [hyper_param.json](assets/hyper_param.json)：超参（检索超时、LLM 超时、历史轮数等，共 9 个参数）
- [prompt_template.json](assets/prompt_template.json)：3 组提示词模板（指代消除/关键词提取/总结），支持 {history}/{input}/{question}/{time}/{query}/{retrieval} 占位符
- [thought_template.json](assets/thought_template.json)：8 个分析过程模板，支持 {text} 占位符动态替换

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1021000000 | 系统资源不足或内存访问异常 | 清理内存后重试；提示用户重启应用/升级设备 |
| 1021000001 | 调用 LLM 超时 | 重新调用 streamRun；优化 streamChat 中 LLM 实现 |
| 1021000002 | 调用 LLM 加载失败 | 重新调用 streamRun；检查模型资源与内存 |
| 1021000003 | 调用 LLM 时请求失败 | 重新调用 streamRun；检查网络与 query 参数 |
| 1021000004 | LLM 繁忙 | 等待后重试 |
| 1021000005 | LLM 输出不符合约束 | 检查 LLM 响应解析，累计转发数据是否超 8192 字节 |
| 1021000006 | RAG 会话已存在 | 复用原 session 或先 close 再 createRagSession |
| 1021000007 | RAG 会话繁忙 | 等待前一次 streamRun 结束再发起新问答 |
| 1021000008 | RAG 会话已关闭 | 调用接口前确认存在打开的 RagSession |
| 1021000009 | 用户已取消 streamRun | 按需取消，正常行为 |
| 1021000010 | 会话中发生超时 | 重试 streamRun（检索器超时） |
| 1021000011 | 某些参数不满足约束 | 检查 Config 各字段是否符合 API 约束 |
| 1021000012 | 知识库不可用 | 确认已配置 knowledge_schema.json 且格式正确 |
| 1021000013 | 检索过程中发生错误 | 检查输入参数；确保服务初始化正常 |
| 1021000014 | 存在无效主键 | 检查各 RecallCondition 主键是否一致且非空 |
| 1021000015 | 使用了不支持复合主键的重排序算法 | 除 RRF 外其他算法不支持多主键 |
| 1021000016 | 筛选器输入无效 | 检查 filter 参数（between 需 range，其他需 value） |
| 1021000017 | RecallCondition 中存在无效召回名称 | 确保各 recallName 不重复 |
| 1021000018 | VectorQuery 相似度阈值高于分层阈值 | 检查 VectorQuery.similarityThreshold 配置 |
| 1021000019 | RerankMethod 参数与通道类型不匹配 | 检查通道类型与参数匹配关系 |
| [1021011000,1021012000) | 开发者自定义 LLM 错误码 | 在 streamChat 中通过 LLMStreamAnswer.err 上报 |

> 完整错误码列表见 [ArkTS API 错误码](references/dataaugmentation-arkts-errorcode.md)

## 编译和修复问题

### 依赖声明

```json5
// oh-package.json5
{
  "dependencies": {}
}
```

RAG 所需 Kit 均为系统内置，无需额外安装第三方依赖。使用的 Kit 导入路径：
- `@kit.DataAugmentationKit`（rag、retrieval）
- `@kit.ArkData`（relationalStore）
- `@kit.NetworkKit`（http）
- `@kit.AbilityKit`（UIAbility、common）
- `@kit.BasicServicesKit`（BusinessError）
- `@kit.PerformanceAnalysisKit`（hilog）
- `@kit.ArkTS`（util、JSON、buffer）

### 环境要求
- HarmonyOS SDK：>= 6.0.0(20)
- 设备：支持 SystemCapability.DataAugmentation.RAG 的设备
- 模型：Stage 模型
- LLM：需上下文长度 >= 30k Tokens（如 Qwen2.5-7B-32K）

### 常见编译问题

**问题 1：import rag from '@hms.data.rag' 报错**
```
Cannot find module '@hms.data.rag'
```
**解决方法**：使用 `import { rag } from '@kit.DataAugmentationKit'` 替代旧路径 `import rag from '@hms.data.rag'`。

**问题 2：ChatLLM 未实现 abstract 方法**
```
Non-abstract class 'MyChatLLM' does not implement inherited abstract member 'streamChat' from class 'ChatLLM'
```
**解决方法**：必须实现 `streamChat(query, callback)` 和 `cancel(chatId)` 两个抽象方法。

**问题 3：缺少网络权限导致请求失败**
```
requestInStream failed, error code=201
```
**解决方法**：在 module.json5 中声明 `ohos.permission.INTERNET` 权限。

**问题 4：relationalStore 未配置 enableSemanticIndex**
```
知识加工未触发，知识库未生成
```
**解决方法**：源数据库 StoreConfig 需设置 `enableSemanticIndex: true` 且 `tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER`。

## 常见问题与解决方法

### Q1：streamRun 报 1021000012 知识库不可用
**原因**：未配置知识加工 schema，或 schema 内容不合法。
**解决方法**：
- 确认 knowledge_schema.json 已放置在 `src/main/resources/rawfile/arkdata/knowledge/` 目录
- 确认源数据库已开启 enableSemanticIndex 并触发知识加工
- 检查 schema 中 knowledgeFields、referenceFields 配置是否符合约束

### Q2：streamRun 报 1021000007 会话繁忙
**原因**：前一次 streamRun 未结束就发起新一轮问答。
**解决方法**：
- 等待前一次 streamRun 回调 `isFinished: true` 后再发起新问答
- 如需中断当前问答，先调用 `session.cancel(runId)`

### Q3：LLM 返回内容为空或乱码
**原因**：LLM 返回报文解析逻辑与所选模型不匹配。
**解决方法**：
- 检查 parseLLMResponse 中的 SSE 解析逻辑（`data:` 前缀、`[DONE]` 标记）
- 确认 TextDecoder 使用 `utf-8` 编码
- 确认 LLM 返回的 choices[0].delta.content 或 reasoning_content 字段路径正确

### Q4：LLM API Key 无效
**原因**：HttpUtils 中 Authorization 头的 API Key 错误或过期。
**解决方法**：
- 将 `Bearer ****replace your API key in here****` 替换为真实 API Key
- 生产环境不要硬编码，从安全配置读取

### Q5：超参配置不生效
**原因**：超参名称与给定名称不一致，或文件路径不对。
**解决方法**：
- 确认 hyper_param.json 放置在 `src/main/resources/rawfile/arkdata/rag/` 目录
- 确认超参名称严格匹配（retrieveTimeoutSeconds、llmChunkTimeoutSeconds 等）
- 5 个校验区间超参超出范围会自动截断为上下限值

### Q6：分析过程模板 thoughtStart 配置失败
**原因**：thoughtStart 是唯一不能为空字符串的模板。
**解决方法**：
- thoughtStart 必须配置为非空字符串
- 其余 7 个模板可配置为空字符串（不输出对应内容）
- 模板文本不超过 600 字节（约 200 汉字）

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "sessionId": "RagSession 实例已创建并存入 AppStorage",
  "runId": "streamRun 返回的本次调用 ID",
  "answer": "拼接后的最终答案字符串",
  "thought": "拼接后的思考过程字符串（如配置了 THOUGHT 输出）",
  "references": "检索到的参考来源数据（如配置了 REFERENCE 输出）",
  "apiUsed": [
    "rag.createRagSession",
    "rag.ChatLLM.streamChat",
    "RagSession.streamRun",
    "RagSession.cancel",
    "RagSession.close",
    "rag.feedback"
  ]
}
```

## 参考文档

- [RAG 概述](references/data-augmentation-rag-overview.md)
- [知识问答开发指南](references/data-augmentation-rag-development.md)
- [RAG 配置入口](references/data-augmentation-rag-config.md)
- [配置超参](references/data-augmentation-hyperparam.md)
- [配置分析过程模板](references/data-augmentation-analyze-config.md)
- [配置提示词模板](references/data-augmentation-config-prompt-template.md)
- [完整示例代码指南](references/data-augmentation-rag-demo.md)
- [RAG 目录索引](references/dataaugmentation-rag.md)
- [RAG API 参考（检索增强生成）](references/dataaugmentation-rag-api.md)
- [Retrieval API 参考（智慧化数据平台）](references/dataaugmentation-retrieval-api.md)
- [ArkTS API 错误码](references/dataaugmentation-arkts-errorcode.md)

## 完整示例代码

- [EntryAbility.ets - 应用入口 Ability](assets/EntryAbility.ets)
- [SetUp.ets - 数据源构造与知识库初始化](assets/SetUp.ets)
- [HttpUtils.ets - 大模型 HTTP 交互工具类](assets/HttpUtils.ets)
- [MyChatLlm.ets - ChatLLM 实现类](assets/MyChatLlm.ets)
- [Config.ets - RAG 配置组装](assets/Config.ets)
- [Index.ets - 问答界面](assets/Index.ets)
- [knowledge_schema.json - 知识加工 schema](assets/knowledge_schema.json)
- [sourceData.json - 示例数据源](assets/sourceData.json)
- [hyper_param.json - 超参配置](assets/hyper_param.json)
- [thought_template.json - 分析过程模板](assets/thought_template.json)
- [prompt_template.json - 提示词模板](assets/prompt_template.json)
- [module.json5 - 权限声明](assets/module.json5)
