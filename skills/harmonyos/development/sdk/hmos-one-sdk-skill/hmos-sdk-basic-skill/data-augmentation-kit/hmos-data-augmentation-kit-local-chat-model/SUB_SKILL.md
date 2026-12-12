---
name: hmos-data-augmentation-kit-local-chat-model
description: 通过localChatModel模块实现端侧大模型问答，支持流式和非流式问答模式，数据不出端，仅支持PC/2in1设备，适用于RAG问答、智能客服、个人知识助理场景
---

# 端侧问答模型技能

## 功能描述

本技能通过localChatModel模块接入端侧问答模型，实现数据不出端的智能问答能力。应用通过init接口拉起模型管理应用后，使用chat接口与端侧大模型进行交互，支持流式和非流式两种问答模式。默认调用模型为Qwen25-7B-Instruct，模型资源来自Matrix模型库。

**核心能力**：
- **模型初始化**：通过init接口拉起本地AI模型管理应用
- **流式问答**：isStream为true时，模型逐段返回回答内容
- **非流式问答**：isStream为false时，模型一次性返回完整回答
- **问题ID管理**：questionId取值范围[0, 65535]，同一应用运行时保持唯一

**优势**：
- 免除云端大模型的运维成本
- 增强用户数据安全性（数据在端侧处理）

## 使用场景

### 触发词
- "端侧问答"
- "端侧大模型"
- "本地AI问答"
- "localChatModel"
- "端侧模型初始化"
- "流式问答"
- "数据不出端问答"

### 能做
- 初始化端侧问答模型，拉起模型管理应用
- 与端侧模型进行流式问答交互
- 与端侧模型进行非流式问答交互
- 管理问答会话（questionId唯一标识）
- 在RAG流程中替代云端大模型

### 绝不做
- 不替代云端大模型的全部能力（端侧模型能力有限）
- 不处理超出Data Augmentation Kit范围的问答请求
- 不在非PC/2in1设备上调用端侧问答接口
- 不绕过模型管理应用直接操作模型文件

### 补充
- 当前端侧模型问答仅支持PC/2in1设备类型
- 当前端侧模型问答仅对企业开发者提供申请能力
- 需申请ohos.permission.INTERNET权限
- 默认模型为Qwen25-7B-Instruct
- 建议content长度不超过4500字节
- 仅可在Stage模型下使用
- 系统能力：SystemCapability.DataAugmentation.LocalChatModel
- 起始版本：6.0.0(20)

## 调用规范和规则

### 输入约束
- questionId：number类型，取值范围[0, 65535]，同一应用运行时保持唯一性
- content：string类型，建议不超过4500字节
- isStream：boolean类型，true表示流式问答，false表示非流式问答
- 调用chat前必须先调用init初始化模型
- 回调类型：AsyncCallback<Answer>

### 执行约束
- API调用方式：Promise异步回调（init） + AsyncCallback回调（chat）
- 模型管理应用首次拉起会弹出隐私声明，用户同意后下载默认模型
- 非首次拉起时需引导用户到设置 > 系统 > 本地AI模型管理下载模型
- 流式模式下回调会被多次调用，直到ans.isFinished为true
- 非流式模式下回调被调用一次，ans.isFinished为true

### 内容约束
- 禁止生成：非DataAugmentationKit的localChatModel API调用代码
- 禁止使用：未经验证的第三方端侧模型方案
- 禁止操作：在模型未初始化完成时调用chat接口

### 降级约束
- 模型初始化失败：提示用户检查设备类型和模型管理应用
- 模型下载失败：引导用户到设置 > 系统 > 本地AI模型管理重新下载
- 问答超时（1021900001）：建议缩短问题内容后重试
- 模型加载失败（1021900002）：提示用户重新下载模型
- 请求失败（1021900003）：记录日志并提示用户重试
- 模型繁忙（1021900004）：提示用户稍后重试
- 参数校验失败（1021900005）：检查 questionId 取值范围[0,65535]、content 非空且不超过4500字节、isStream 为 boolean

## 调用流程和步骤

### 步骤1：申请权限

在 `module.json5` 中声明 `ohos.permission.INTERNET` 权限（系统权限，SDK 已预定义，无需 `definePermissions`），并在 `resources/base/element/string.json` 中提供 `reason` 引用的字符串资源：

```json5
// entry/src/main/module.json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": ["2in1"],   // 端侧模型仅支持 PC/2in1，合法枚举值为 2in1；"pc" 不是合法 deviceTypes
    "requestPermissions": [
      {
        "name": "ohos.permission.INTERNET",
        "reason": "$string:reason_internet",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```

```json
// entry/src/main/resources/base/element/string.json
{ "string": [ { "name": "reason_internet", "value": "端侧问答模型初始化与下载默认模型需要访问网络" } ] }
```

> ⚠️ `deviceTypes` 的合法枚举为 `default`、`phone`、`tablet`、`tv`、`wearable`、`car`、`2in1`，**不包含 `pc`**。填写 `"pc"` 会触发 `00303038 Configuration Error: Schema validate failed`。端侧模型场景应使用 `"2in1"`。

### 步骤2：初始化端侧问答模型

```typescript
import { BusinessError } from "@kit.BasicServicesKit";
import { localChatModel } from '@kit.DataAugmentationKit'

async function initModel(): Promise<void> {
  try {
    await localChatModel.init();
    console.info('端侧问答模型初始化完成');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`模型初始化出错: ${error.message}`);
  }
}
```

### 步骤3：进行端侧问答

`chat` 返回 `Promise<void>`，运行时错误（1021900001~1021900004）通过回调的 `err` 参数返回；同步参数校验错误（1021900005）会通过 Promise rejection 抛出。因此调用处**必须 `await` chat 并同时处理 callback 的 err**。

回调签名必须为 `(err: BusinessError, ans: localChatModel.Answer): void`（**不要写成 `async`**，`AsyncCallback` 期望返回 `void`）。流式模式下回调会被多次调用，需累加 `ans.content`，直到 `ans.isFinished === true`。

```typescript
import { BusinessError } from "@kit.BasicServicesKit";
import { localChatModel } from '@kit.DataAugmentationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const MAX_QUESTION_ID: number = 65535;

async function doChat(questionId: number, question: string, isStream: boolean): Promise<void> {
  const questionInfo: localChatModel.QuestionInfo = {
    questionId: questionId,
    content: question
  };
  const config: localChatModel.Config = {
    isStream: isStream
  };

  // 累加流式回答内容
  let streaming: string = '';

  const callback = (err: BusinessError, ans: localChatModel.Answer): void => {
    if (err) {
      hilog.error(0x0001, 'LocalChat', 'chat err: code=%{public}d msg=%{public}s', err.code, err.message);
      return;
    }
    if (ans.content && ans.content.trim().length > 0) {
      streaming += ans.content;
    }
    if (ans.isFinished) {
      hilog.info(0x0001, 'LocalChat', 'finished: %{public}s', streaming);
    }
  };

  try {
    // 必须 await：1021900005（参数校验失败）会在此处抛出
    await localChatModel.chat(questionInfo, config, callback);
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    // error.code === 1021900005 表示 questionId/content/isStream 不满足约束
    hilog.error(0x0001, 'LocalChat', 'chat throw: code=%{public}d msg=%{public}s', error.code, error.message);
  }
}

// questionId 取值范围 [0, 65535]，超过则回绕
function nextQuestionId(counter: number): number {
  return counter % (MAX_QUESTION_ID + 1);
}
```

## 编译与工程配置

### 依赖声明

`@kit.DataAugmentationKit`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit` 等以 `@kit.` 为前缀的模块由 HarmonyOS SDK（HMS 侧）提供，**不需要也不能**在 `oh-package.json5` 的 `dependencies` 中声明。其类型声明位于：

- `{DEVECO_SDK_HOME}/sdk/default/hms/ets/kits/@kit.DataAugmentationKit.d.ts`
- `{DEVECO_SDK_HOME}/sdk/default/hms/ets/api/@hms.data.localChatModel.d.ts`

`oh-package.json5` 只需保留 ArkTS 项目自身的测试依赖：

```json5
{
  "modelVersion": "6.1.1",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求

- HarmonyOS SDK：6.1.1（API 24）或更高（端侧问答模型 `localChatModel` 起始版本 6.0.0(20)）
- DevEco Studio：6.1.1 或更高
- 设备类型：`module.json5` 的 `deviceTypes` 必须为 `["2in1"]`（端侧模型仅支持 PC/2in1）
- 编译命令（在工程根目录执行）：

```powershell
$env:DEVECO_SDK_HOME = "<DevEco Studio 安装路径>\sdk"
$env:DEVECO_HOME    = "<DevEco Studio 安装路径>"
$env:PATH           = "$env:DEVECO_HOME\tools\hvigor\bin;$env:DECO_HOME\tools\ohpm\bin;$env:PATH"
ohpm install --all
hvigorw --no-daemon assembleHap --mode module -p product=default
```

构建成功后产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。

### ArkTS 严格模式适配要点

本技能所有代码必须通过 ArkTS 严格模式编译。典型规则与修复方式：

| 规则 | 触发条件 | 修复方式 |
|------|---------|---------|
| `arkts-strict-typing` / `arkts-no-any` | 变量/参数/返回值未显式标注 | 所有变量、参数、返回值显式标注类型，禁用 `any` |
| 回调签名不匹配 | `chat` 的回调写成 `async (err, ans): Promise<void>` | 改为 `(err: BusinessError, ans: localChatModel.Answer): void`（`AsyncCallback` 期望返回 `void`） |
| 未捕获的 Promise rejection | `localChatModel.chat(...)` 未 `await` | `await localChatModel.chat(...)` 并 `try/catch`，否则 1021900005 参数校验错误会被吞掉 |
| 对象字面量无显式接口（`arkts-no-untyped-obj-literals`） | `QuestionInfo`/`Config` 字面量未标注 | 赋值给已声明类型的变量：`const info: localChatModel.QuestionInfo = { ... }` |
| `promptAction.showToast` 已废弃 | `import { promptAction } from '@kit.ArkUI'` 后直接调用 | 在 `@Component` 内改用 `this.getUIContext().getPromptAction().showToast(...)` |
| showToast 可能抛出（`Function may throw exceptions`） | 直接调用 `showToast` 未包 try/catch，触发 lint WARN | 封装私有方法并在内部 `try { ... } catch (err) { ... }` |
| 自定义组件方法名冲突基类 | `@Component struct` 内方法名以 `on` 开头且与基类同名（如 `onDetach`） | 改用 `handle*` / `do*` 前缀或业务名 |
| `throw` 类型受限（`arkts-limited-throw`） | `throw err;` 中 `err` 为 `BusinessError` 接口类型 | `throw err as Error;` 或 `throw new Error(msg)` |

### 常见编译问题

**问题1：deviceTypes 取值非法**
```
ERROR: 00303038 Configuration Error
Error Message: Schema validate failed, at file: .../module.json5
instancePath: 'module.deviceTypes[1]', keyword: 'enum'
allowedValues: ['default', 'phone', 'tablet', 'tv', 'wearable', 'car', '2in1']
```
**原因**：`deviceTypes` 误填 `"pc"`，但合法枚举不含 `pc`。
**解决方法**：改为 `["2in1"]`（端侧模型仅支持 PC/2in1）。

**问题2：showToast 调用产生 lint WARN**
```
WARN: ArkTS:WARN ... Function may throw exceptions. Special handling is required.
```
**原因**：`getUIContext().getPromptAction().showToast` 声明了 `@throws`，直接调用未包 try/catch 会触发 lint 警告。
**解决方法**：封装私有方法集中处理：
```typescript
private showToast(message: string, duration: number = 2000): void {
  try {
    this.getUIContext().getPromptAction().showToast({ message: message, duration: duration });
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    hilog.error(0x0001, 'LocalChat', 'showToast failed: %{public}s', error.message);
  }
}
```

**问题3：`Cannot find module '@kit.DataAugmentationKit'`**
```
ERROR: 10505001 ArkTS Compiler Error
Error Message: Cannot find module '@kit.DataAugmentationKit' or its corresponding type declarations.
```
**原因**：当前 SDK 未安装 HMS 侧的 Data Augmentation Kit 类型声明（`hms/ets/kits/@kit.DataAugmentationKit.d.ts`）。
**解决方法**：升级到 HarmonyOS SDK 6.1.1（API 24）及以上；该 Kit 自 6.0.0(20) 起在 HMS 侧提供，**无法**通过 `oh-package.json5` 安装，也不要在工程内放置 `.d.ts` 桩（ArkTS 编译器通过 Kit 配置映射做白名单校验，仅放桩无效）。

## 关键接口

| 接口名 | 描述 |
|--------|------|
| init(): Promise<boolean> | 初始化端侧问答模型，拉起模型管理应用 |
| chat(info, config, callback): Promise<void> | 与端侧模型交互，实现问答功能 |

## 数据结构

### Config
| 名称 | 类型 | 说明 |
|------|------|------|
| isStream | boolean | 是否支持流式问答 |

### QuestionInfo
| 名称 | 类型 | 说明 |
|------|------|------|
| questionId | number | 问题ID，取值范围[0, 65535] |
| content | string | 问题内容，建议不超过4500字节 |

### Answer
| 名称 | 类型 | 说明 |
|------|------|------|
| questionId | number | 问题ID |
| content | string | 回答内容 |
| isFinished | boolean | 是否回答完成 |

## 错误码

| 错误码 | 说明 |
|--------|------|
| 1021900001 | 调用端侧问答模型超时 |
| 1021900002 | 端侧问答模型加载失败 |
| 1021900003 | 端侧问答模型请求失败 |
| 1021900004 | 端侧问答模型繁忙 |
| 1021900005 | 部分参数不满足约束（questionId/content/isStream 校验失败） |

## 完整示例代码

- [ArkTS 示例代码](assets/local_chat_model_example.ets) — 端侧问答模型最小可用示例（init + 流式/非流式 chat）
