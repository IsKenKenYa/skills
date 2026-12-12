---
name: hmos-core-speech-kit-speechrecognizer-guide
description: 将中文音频转换为文本，支持PCM文件和实时语音输入，短语音≤60s，长语音≤8h，适用于语音转文字、听障人士辅助、实时语音交互场景
---

# 语音识别技能

## 功能描述

语音识别服务提供将中文音频信息（中文、中文语境下的英文）转换为文本的能力。支持 PCM 音频文件和实时语音输入两种方式，短语音模式不超过 60 秒，长语音模式不超过 8 小时。该服务为离线识别，无需联网即可使用。

### 核心特性

- **语种支持**：中文普通话（zh-CN）
- **识别模式**：离线模式（`online=1`）
- **音频格式**：PCM，16000 Hz 采样率，单声道，16 位采样位
- **音频长度限制**：短语音 ≤ 60s，长语音 ≤ 8h
- **音频流写入**：单次 640 字节或 1280 字节，写入间隔 20ms（640B）或 40ms（1280B）
- **API 版本**：起始 4.1.0(11)，本技能工程基线 6.1.1(24)
- **系统能力**：SystemCapability.AI.SpeechRecognizer

## 使用场景

### 触发词
- "语音识别"
- "音频转文字"
- "语音转文本"
- "实时语音识别"
- "PCM 文件识别"
- "离线语音识别"
- "speechRecognizer"
- "Core Speech Kit 语音识别"

### 能做
- 将 PCM 音频文件（resfile/test.pcm）转换为文本
- 将实时麦克风语音输入转换为文本
- 查询语音识别支持的语种信息
- 接收中间结果与最终结果回调
- 配置语音活动检测（VAD：vadBegin / vadEnd / maxAudioDuration）
- 在 EntryAbility 启动时申请麦克风权限

### 绝不做
- 不处理非 PCM 格式音频（如 WAV/MP3/AAC）
- 不识别非中文语种
- 不使用在线识别模式（online != 1）
- 不处理超过 60s 的短语音音频
- 不处理超过 8h 的长语音音频
- 不处理采样率非 16000 的音频
- 不处理多声道或非 16 位采样位的音频
- 不在未声明 `ohos.permission.MICROPHONE` 的情况下使用麦克风

### 补充
- 麦克风权限：必须在 module.json5 声明 `ohos.permission.MICROPHONE`，并在 EntryAbility 调用 `abilityAccessCtrl.requestPermissionsFromUser` 运行时申请
- 单次写入音频流长度：640B 或 1280B
- 写入间隔：20ms（640B）/ 40ms（1280B）
- 最大音频时长：60000ms（短语音）
- 系统热词总数 ≤ 200，每个热词长度 [2, 20]
- 同一引擎实例不要重复调用 `startListening`（错误码 1002200002）
- `finish(sessionId)` 的 sessionId 必须与 `startListening` 使用的 sessionId 一致

## 调用规范和规则

### 输入约束
- **音频格式**：仅 PCM
- **采样率**：16000
- **声道数**：1（单声道）
- **采样位数**：16
- **音频流长度**：640B 或 1280B
- **音频时长**：短语音 ≤ 60000ms，长语音 ≤ 8×60×60×1000ms
- **语种**：zh-CN
- **热词数量**：≤ 200
- **热词长度**：[2, 20]
- **PCM 文件位置**：`entry/src/main/resources/resfile/`（通过 `ctx.resourceDir` 读取）

### 执行约束
- **音频写入间隔**：20ms（640B）/ 40ms（1280B）
- **识别模式**：离线（`online=1`）
- **区域**：`locate='CN'`
- **识别完成等待**：调用 `finish` 后必须等待 `onComplete` 回调
- **资源释放**：使用完毕必须调用 `shutdown` 并将引用置为 `undefined`
- **sessionId 一致性**：`startListening` / `writeAudio` / `finish` 必须使用同一个 sessionId
- **引擎创建异步性**：`createEngine` 为异步回调，必须在回调成功后再调用 `setListener` / `startListening`

### 内容约束
- **禁止生成**：超出音频时长限制的识别请求
- **禁止操作**：重复调用 `startListening`（1002200002）
- **禁止使用**：未初始化或已 `shutdown` 的引擎实例
- **权限要求**：麦克风识别必须获取 `ohos.permission.MICROPHONE` 权限

### 降级约束
- **引擎创建失败（1002200001）**：检查语种 / 模式 / 区域配置，稍后重试
- **识别失败（1002200002）**：检查是否重复 `startListening`，必要时使用新 sessionId
- **权限不足（1002200012）**：引导用户授予麦克风权限，或回退到 PCM 文件识别模式
- **服务忙碌（1002200006）**：调用 `isBusy` 查询状态，等待空闲后重试
- **音频超长（1002200003）**：提示分段处理或切换长语音模式
- **PCM 文件缺失**：检查 `resources/resfile/test.pcm` 是否存在，给出明确提示

## 调用流程和步骤

### 步骤 1：准备阶段

**前置校验**：
1. 检查 `module.json5` 是否声明 `ohos.permission.MICROPHONE`（麦克风场景必需）
2. 检查 PCM 文件是否位于 `entry/src/main/resources/resfile/`（文件识别场景）
3. 检查音频参数：16000 采样率、单声道、16 位
4. 检查音频时长是否在限制范围内

**导入模块**：
```typescript
import { speechRecognizer } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { PromptAction } from '@kit.ArkUI';
```

**引擎创建参数**：
```typescript
let extraParam: Record<string, Object> = {
  'locate': 'CN',
  'recognizerMode': 'short' // 或 'long'
};
let initParamsInfo: speechRecognizer.CreateEngineParams = {
  language: 'zh-CN',
  online: 1,
  extraParams: extraParam
};
```

### 步骤 2：创建引擎

```typescript
let asrEngine: speechRecognizer.SpeechRecognitionEngine | undefined = undefined;
let sessionId: string = '123456';

speechRecognizer.createEngine(initParamsInfo, (err: BusinessError, speechRecognitionEngine:
  speechRecognizer.SpeechRecognitionEngine) => {
  if (!err) {
    console.info('Succeeded in creating engine.');
    asrEngine = speechRecognitionEngine;
  } else {
    console.error(`Failed to create engine. Code: ${err.code}, message: ${err.message}.`);
  }
});
```

> 注意：`createEngine` 是异步回调，引擎实例仅在回调成功后可用。示例工程在 onClick 中先调用 `createByCallback()`，再 `sleep(500)` 后调用 `setListener()`，正是为了等待引擎就绪。

### 步骤 3：设置回调监听

```typescript
let listener: speechRecognizer.RecognitionListener = {
  onStart: (sessionId: string, eventMessage: string) => {
    console.info(`onStart, sessionId: ${sessionId} eventMessage: ${eventMessage}`);
  },
  onEvent: (sessionId: string, eventCode: number, eventMessage: string) => {
    console.info(`onEvent, sessionId: ${sessionId} eventCode: ${eventCode} eventMessage: ${eventMessage}`);
  },
  onResult: (sessionId: string, result: speechRecognizer.SpeechRecognitionResult) => {
    console.info(`onResult, sessionId: ${sessionId} result: ${JSON.stringify(result)}`);
    // result.result 为识别文本；result.isFinal 区分中间 / 最终结果
  },
  onComplete: (sessionId: string, eventMessage: string) => {
    console.info(`onComplete, sessionId: ${sessionId} eventMessage: ${eventMessage}`);
  },
  onError: (sessionId: string, errorCode: number, errorMessage: string) => {
    console.error(`onError, sessionId: ${sessionId} errorCode: ${errorCode} errorMessage: ${errorMessage}`);
  }
};
asrEngine?.setListener(listener);
```

### 步骤 4：启动识别

**PCM 文件转文字**（不使用 VAD，通过 `writeAudio` 主动喂数据）：
```typescript
let audioParam: speechRecognizer.AudioInfo = {
  audioType: 'pcm', sampleRate: 16000, soundChannel: 1, sampleBit: 16
};
let recognizerParams: speechRecognizer.StartParams = {
  sessionId: sessionId,
  audioInfo: audioParam
};
asrEngine?.startListening(recognizerParams);
```

**实时麦克风录音转文字**（启用 VAD）：
```typescript
let audioParam: speechRecognizer.AudioInfo = {
  audioType: 'pcm', sampleRate: 16000, soundChannel: 1, sampleBit: 16
};
let extraParam: Record<string, Object> = {
  'recognitionMode': 0, // 0：实时录音
  'vadBegin': 2000,
  'vadEnd': 3000,
  'maxAudioDuration': 20000
};
let recognizerParams: speechRecognizer.StartParams = {
  sessionId: sessionId,
  audioInfo: audioParam,
  extraParams: extraParam
};
asrEngine?.startListening(recognizerParams);
```

### 步骤 5：写入音频流（PCM 文件模式）

```typescript
// 从 entry/src/main/resources/resfile/test.pcm 读取并按 1280B 分片写入
let ctx = this.getUIContext().getHostContext() as Context;
let filenames: string[] = fileIo.listFileSync(ctx.resourceDir);
let filePath: string = ctx.resourceDir + '/' + filenames[0];

this.mFileCapturer.setFilePath(filePath);
this.mFileCapturer.init((dataBuffer: ArrayBuffer) => {
  let uint8Array: Uint8Array = new Uint8Array(dataBuffer);
  asrEngine?.writeAudio(sessionId, uint8Array); // sessionId 必须与 startListening 一致
});
await this.mFileCapturer.start();
```

> FileCapturer 默认每片 1280B、间隔 40ms，符合 API 约束。

### 步骤 6：结束识别

```typescript
// sessionId 必须与步骤 4 startListening 的 sessionId 一致
asrEngine?.finish(sessionId);
```

> ⚠️ 易错点：示例工程 audioToText 用 sessionId2 启动识别，故 `finish` 必须传 `this.sessionId2`，不能传 `this.sessionId`。

### 步骤 7：取消识别（可选）

```typescript
asrEngine?.cancel(sessionId);
```

### 步骤 8：查询语种信息（可选）

```typescript
let languageQuery: speechRecognizer.LanguageQuery = {
  sessionId: sessionId
};
asrEngine?.listLanguages(languageQuery, (err: BusinessError, languages: string[]) => {
  if (!err) {
    console.info(`Succeeded in listing languages, result: ${JSON.stringify(languages)}`);
  } else {
    console.error(`Failed to list languages. Code: ${err.code}, message: ${err.message}.`);
  }
});
```

### 步骤 9：释放资源

```typescript
asrEngine?.shutdown();
asrEngine = undefined;
```

### 步骤 10：错误处理

```typescript
try {
  asrEngine?.startListening(recognizerParams);
} catch (error) {
  let err = error as BusinessError;
  switch (err.code) {
    case 1002200001:
      console.error('创建引擎失败，请检查语种和模式配置');
      break;
    case 1002200002:
      console.error('开始识别失败，请勿重复调用 startListening');
      break;
    case 1002200003:
      console.error('超过最大音频长度，建议音频不超过 60000ms');
      break;
    case 1002200006:
      console.error('服务忙碌中，请稍后重试');
      break;
    case 1002200007:
      console.error('引擎未初始化，请先调用 createEngine');
      break;
    case 1002200012:
      console.error('缺少麦克风权限，请授予权限后重试');
      break;
    default:
      console.error(`未知错误: Code ${err.code}, Message: ${err.message}`);
  }
}
```

### 步骤 11：EntryAbility 运行时申请麦克风权限

```typescript
import { AbilityConstant, ConfigurationConstant, UIAbility, Want, abilityAccessCtrl } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const PERMISSION_MICROPHONE = 'ohos.permission.MICROPHONE';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.requestMicrophonePermission();
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, 'EntryAbility', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
    });
  }

  private requestMicrophonePermission(): void {
    try {
      let atManager = abilityAccessCtrl.createAtManager();
      atManager.requestPermissionsFromUser(this.context, [PERMISSION_MICROPHONE])
        .then((result) => {
          hilog.info(0x0000, 'EntryAbility', 'requestPermissionsFromUser result: %{public}s', JSON.stringify(result));
        })
        .catch((err: BusinessError) => {
          hilog.error(0x0000, 'EntryAbility', 'Failed to request microphone permission: %{public}s', JSON.stringify(err));
        });
    } catch (err) {
      let e = err as BusinessError;
      hilog.error(0x0000, 'EntryAbility', 'requestMicrophonePermission catch: %{public}s', JSON.stringify(e));
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1002200001 | 创建引擎失败 | 检查语种 zh-CN、模式 online=1、区域 CN；稍后重试 |
| 1002200002 | 开始识别失败 | 不要重复调用 startListening；如需新任务使用不同 sessionId |
| 1002200003 | 超过最大音频长度 | 短语音 ≤ 60000ms；长语音 ≤ 8h |
| 1002200004 | 结束识别失败 | 先调用 startListening 启动识别任务 |
| 1002200005 | 取消识别失败 | 先调用 startListening 启动识别任务 |
| 1002200006 | 服务忙碌 | 调用 isBusy 查询状态，等待空闲后重试 |
| 1002200007 | 引擎未初始化 | 先调用 createEngine 初始化引擎 |
| 1002200008 | 引擎已被销毁 | 重新调用 createEngine 初始化引擎 |
| 1002200009 | 内部服务错误 | 根据错误信息处理，无法解决时在线提单 |
| 1002200010 | 语音识别未启动 | 先调用 startListening 启动语音识别任务 |
| 1002200011 | 语音识别异常 | 调用 startListening 方法重试 |
| 1002200012 | 没有获取麦克风权限 | 在 module.json5 声明 ohos.permission.MICROPHONE 并运行时申请 |

## 编译和修复问题

### 依赖声明（oh-package.json5）

工程根 `oh-package.json5`：
```json5
{
  "modelVersion": "6.1.1",
  "description": "AsrDemo for speechRecognizer guide",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

Kit 依赖通过 `@kit.*` 形式导入，无需在 oh-package.json5 显式声明：
- `@kit.CoreSpeechKit`（speechRecognizer）
- `@kit.BasicServicesKit`（BusinessError）
- `@kit.CoreFileKit`（fileIo / BundleVersion / BackupExtensionAbility）
- `@kit.ArkUI`（PromptAction / window）
- `@kit.AbilityKit`（UIAbility / abilityAccessCtrl / AbilityConstant / Want）
- `@kit.PerformanceAnalysisKit`（hilog）

### 环境要求

- **DevEco Studio**：6.1.1 及以上
- **HarmonyOS SDK**：6.1.1(24) 及以上（兼容起始版本 4.1.0(11)）
- **runtimeOS**：HarmonyOS
- **目标 / 兼容 SDK**：`6.1.1(24)`
- **buildMode**：debug / release

### 权限配置（module.json5）

```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.MICROPHONE",
        "reason": "$string:reason_microphone",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

字符串资源 `entry/src/main/resources/base/element/string.json`：
```json
{
  "string": [
    { "name": "reason_microphone", "value": "用于语音识别，将麦克风采集的音频转换为文本" }
  ]
}
```

### 编译命令

> 以下命令在本技能工程 `assets/` 对应的 AsrDemo 工程上验证通过，产物为 `entry-default-unsigned.hap`。

环境变量：
```powershell
$env:DEVECO_SDK_HOME = "{DevEco Studio安装目录}\sdk"
$env:HOS_SDK_HOME = $env:DEVECO_SDK_HOME
```

查看可用任务：
```powershell
hvigorw tasks --no-daemon -p product=default
hvigorw taskTree --no-daemon -p product=default
```

编译 HAP（含类型检查）：
```powershell
hvigorw --no-daemon -p product=default -p buildMode=debug assembleHap --type-check
```

产物路径：
```
AsrDemo/entry/build/default/outputs/default/entry-default-unsigned.hap
```

> 签名警告 `WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured` 属于正常现象，不影响 ArkTS 编译与打包产物生成。如需生成可安装的签名 HAP，请在 `build-profile.json5` 中配置 `signingConfigs`。

### 编译验证结果

- `CompileArkTS`：4.256 s，无错误
- `CompileResource`：276 ms，无错误
- `PackageHap`：454 ms，生成 `entry-default-unsigned.hap`（约 218 KB）
- `--type-check`：TYPE CHECK SUCCESSFUL（328 ms）
- `BUILD SUCCESSFUL in 8 s 879 ms`

### 常见编译问题

**问题 1：导入模块失败 `Cannot find module '@kit.CoreSpeechKit'`**
- 解决：确认 `build-profile.json5` 的 `compatibleSdkVersion` ≥ `4.1.0(11)`，本工程基线为 `6.1.1(24)`；检查 DevEco Studio SDK 配置。

**问题 2：权限未声明 `Permission denied for ohos.permission.MICROPHONE`**
- 解决：在 `module.json5` 声明 `ohos.permission.MICROPHONE`，并在 EntryAbility 调用 `requestPermissionsFromUser`。

**问题 3：PCM 文件找不到 `File not found`**
- 解决：将 PCM 文件放置在 `entry/src/main/resources/resfile/test.pcm`，运行时通过 `ctx.resourceDir` 读取。

**问题 4：`finish` 调用错误导致 1002200004**
- 原因：`audioToText` 用 `sessionId2` 启动 `startListening`，但 `finish` 误传 `sessionId`。
- 解决：`finish` 的 sessionId 必须与 `startListening` 一致，统一使用 `this.sessionId2`。

**问题 5：未初始化引擎 1002200007**
- 原因：`createEngine` 异步回调未完成就调用 `startListening`。
- 解决：在 `createEngine` 回调成功后再执行后续流程；示例工程通过 `sleep(500)` 等待。

**问题 6：ArkTS 类型检查报错 `Type 'X' is not assignable to type 'Y'`**
- 解决：使用 `let e = err as BusinessError;` 显式断言；避免使用 `any`；回调数组类型用 `string[]` 而非 `Array<string>`。

**问题 7：签名警告 `Will skip sign 'hos_hap'`**
- 说明：未配置 `signingConfigs` 时输出此警告，编译仍可成功并产出 `entry-default-unsigned.hap`；如需安装到设备，需在 `build-profile.json5` 配置签名。

## 常见问题与解决方法

### Q1：创建引擎失败（1002200001）
**原因**：语种不支持、模式不支持、初始化超时、资源不存在
**解决方法**：
- 确认语种为 zh-CN
- 确认模式为离线（online=1）
- 确认区域为 CN（locate='CN'）
- 稍后重新尝试

### Q2：重复启动识别失败（1002200002）
**原因**：已启动语音识别，重复调用 startListening
**解决方法**：
- 检测识别是否已启动
- 不要重复调用 startListening
- 使用不同的 sessionId 启动新识别任务

### Q3：音频长度超过限制（1002200003）
**原因**：音频长度超过 60000ms
**解决方法**：
- 短语音模式使用不超过 60s 的音频
- 长语音模式使用不超过 8h 的音频

### Q4：麦克风权限缺失（1002200012）
**原因**：未获取 ohos.permission.MICROPHONE 权限
**解决方法**：
- 在 module.json5 声明 ohos.permission.MICROPHONE
- 在 EntryAbility 调用 `abilityAccessCtrl.requestPermissionsFromUser`
- 使用 PCM 文件识别模式替代麦克风录音

### Q5：引擎未初始化（1002200007）
**原因**：未调用 createEngine 或回调未完成
**解决方法**：
- 先调用 createEngine 初始化引擎
- 在 createEngine 回调成功后再使用引擎实例
- 必要时引入 sleep 等待引擎就绪

### Q6：服务忙碌（1002200006）
**原因**：引擎正在识别中，多个应用同时调用
**解决方法**：
- 调用 isBusy 查询服务状态
- 等待服务空闲后重新尝试
- 避免多个应用同时调用语音识别引擎

### Q7：音频写入失败
**原因**：音频流长度不符合要求或写入间隔错误
**解决方法**：
- 单次写入 640B 或 1280B
- 写入间隔 20ms（640B）/ 40ms（1280B）
- 先调用 startListening 启动识别后再写入音频

### Q8：finish 后未收到最终结果
**原因**：finish 的 sessionId 与 startListening 不一致
**解决方法**：
- 确认 `finish(sessionId)` 与 `startListening` 使用同一 sessionId
- 示例工程 audioToText 流程统一使用 `this.sessionId2`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "sessionId": "123456",
  "recognitionMode": "short",
  "audioFormat": "PCM",
  "audioDuration": "音频时长(ms)",
  "result": "识别文本结果",
  "isFinal": true,
  "isLast": true,
  "buildArtifact": "AsrDemo/entry/build/default/outputs/default/entry-default-unsigned.hap",
  "apiUsed": [
    "speechRecognizer.createEngine",
    "SpeechRecognitionEngine.setListener",
    "SpeechRecognitionEngine.startListening",
    "SpeechRecognitionEngine.writeAudio",
    "SpeechRecognitionEngine.finish",
    "SpeechRecognitionEngine.listLanguages",
    "SpeechRecognitionEngine.shutdown"
  ]
}
```

## 参考文档

- [语音识别开发指南](references/speechrecognizer-guide.md)
- [speechRecognizer API 参考](references/hms-ai-speechrecognizer.md)
- [Core Speech Kit 错误码](references/errorcode-corespeech.md)

## 完整示例代码

- [Index.ets](assets/Index.ets) - 完整 UI 页面：引擎创建（callback）、回调监听、PCM 文件转文字（audioToText）、实时麦克风录音转文字（startRecording）、语种查询、shutdown 释放；编译验证通过。
- [FileCapturer.ets](assets/FileCapturer.ets) - PCM 文件读取工具：按 1280B 分片、40ms 间隔读取并回调写入 asrEngine.writeAudio；编译验证通过。

> 示例工程目录：`AsrDemo/`（含 entry 模块、AppScope、resources/resfile/test.pcm、module.json5 权限声明、EntryAbility 运行时权限申请）。编译命令：`hvigorw --no-daemon -p product=default -p buildMode=debug assembleHap --type-check`。
