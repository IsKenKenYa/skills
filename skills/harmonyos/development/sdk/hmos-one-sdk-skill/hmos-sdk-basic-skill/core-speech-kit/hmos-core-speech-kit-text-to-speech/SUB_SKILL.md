---
name: hmos-core-speech-kit-text-to-speech
description: 将文本转换为语音并进行播报，支持中英文文本不超过10000字符，支持聆小珊女声/劳拉女声/凌飞哲男声音色，适用于无障碍播报、语音交互场景
---

# 文本转语音技能

## 功能描述

Core Speech Kit提供文本转语音能力，将不超过10000字符的中英文文本（简体中文、繁体中文、数字、英文）合成为语音，并以选定音色进行播报。支持单词播报、数字播报、静音停顿、汉字发音策略等多种播报策略设置。

### 核心能力
- 文本转语音合成：支持中英文文本转换为语音
- 多音色支持：聆小珊女声音色、英语（美国）劳拉女声音色、凌飞哲男声音色
- 播报策略控制：单词播报方式、数字播报策略、静音停顿、汉字发音指定
- 音频流输出：支持PCM格式音频流回调
- 状态管理：引擎创建、播报控制、状态查询、资源释放

## 使用场景

### 触发词
- "文本转语音" - 将文本转换为语音播报
- "TTS播报" - 使用TTS引擎播报文本
- "语音合成" - 合成文本为音频流
- "无障碍播报" - 为视障人士提供屏幕朗读功能
- "朗读文本" - 播报指定文本内容
- "语音播报" - 语音播报场景

### 能做
- 将中英文文本转换为语音并进行播报
- 设置播报策略（单词播报方式、数字播报策略、静音停顿、汉字发音）
- 控制播报速度、音量、音调
- 获取音频流数据进行自定义播放
- 查询支持的语种和音色信息
- 下载额外的音色资源
- 停止播报、查询引擎状态、释放引擎资源

### 绝不做
- 不处理超过10000字符的文本（返回错误码1002300001）
- 不支持在线模式（当前仅支持离线模式）
- 不支持非中英文语种（返回错误码1002300002）
- 不支持未下载的音色（返回错误码1002300003）
- 不直接播放音频文件（仅提供音频流数据）
- 不处理实时语音识别
- 不支持视频文件处理

### 补充
- 需要先创建引擎实例才能进行播报
- requestId在同一实例内只能使用一次，不可重复
- 音色21（凌飞哲男声）和8（劳拉女声）需要提前下载
- 设备需处于离线模式（online参数设置为1）
- 同一设备上所有应用最多支持3个引擎实例
- 音频流可能因异步IPC导致顺序错乱，需按sequence排序后再播放

## 调用规范和规则

### 输入约束
- 文本长度：不超过10000字符数
- 文本语言：支持中文（zh-CN）、英文（en-US）
- 文本格式：简体中文、繁体中文、数字、英文
- requestId：唯一标识，同一实例内不可重复
- 音色选择：person参数值必须为支持的音色ID（中文：13/0/21，英文：8）

### 执行约束
- 必须先创建引擎实例：调用createEngine成功后再进行播报
- 必须设置回调：调用setListener设置SpeakListener回调
- 播报参数完整：speak调用需要提供完整的SpeakParams
- 最大实例数：同一设备最多3个引擎实例
- 音色资源：部分音色需要提前下载（person=21或8）

### 内容约束
- 禁止使用超过10000字符的文本
- 禁止重复使用相同的requestId
- 禁止在未创建引擎时调用speak方法
- 禁止在未设置listener时调用speak方法
- 禁止使用不支持的语种或音色
- 禁止使用在线模式（online=0）

### 降级约束
- 文本过长：提示用户减少文本长度或分段处理
- 语种不支持：提示用户当前仅支持中英文
- 音色不支持：提示用户下载对应音色或使用默认音色
- 引擎创建失败：检查参数有效性或重新创建
- 播报失败：检查引擎状态或重新创建引擎

## 调用流程和步骤

### 步骤1：导入模块并创建引擎

**前置校验**：
1. 确认设备支持Core Speech Kit（API版本 >= 4.1.0(11)）
2. 确认文本长度不超过10000字符
3. 确认语种和音色在支持范围内

**参数准备**：
```typescript
import { textToSpeech } from '@kit.CoreSpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';

let ttsEngine: textToSpeech.TextToSpeechEngine;

// 设置创建引擎参数
let extraParam: Record<string, Object> = {
  'style': 'interaction-broadcast',
  'locate': 'CN',
  'name': 'EngineName'
};

let initParamsInfo: textToSpeech.CreateEngineParams = {
  language: 'zh-CN',       // 语种：中文
  person: 0,               // 音色：聆小珊女声（支持13或0）
  online: 1,               // 模式：离线
  extraParams: extraParam  // 额外参数
};
```

**创建引擎实例**：
```typescript
// 使用callback方式创建引擎
textToSpeech.createEngine(initParamsInfo, (err: BusinessError, textToSpeechEngine: textToSpeech.TextToSpeechEngine) => {
  if (!err) {
    console.info('Succeeded in creating engine');
    ttsEngine = textToSpeechEngine;
  } else {
    console.error(`Failed to create engine. Code: ${err.code}, message: ${err.message}.`);
  }
});

// 或使用Promise方式创建引擎
textToSpeech.createEngine(initParamsInfo).then((res: textToSpeech.TextToSpeechEngine) => {
  ttsEngine = res;
  console.info('Succeeded in creating engine');
}).catch((err: BusinessError) => {
  console.error(`Failed to create engine. Code: ${err.code}, message: ${err.message}.`);
});
```

### 步骤2：设置播报回调监听

**示例代码**：
```typescript
// 设置speak的回调信息
let speakListener: textToSpeech.SpeakListener = {
  // 开始播报回调
  onStart(requestId: string, response: textToSpeech.StartResponse) {
    console.info(`onStart, requestId: ${requestId} response: ${JSON.stringify(response)}`);
  },
  
  // 合成完成及播报完成回调
  onComplete(requestId: string, response: textToSpeech.CompleteResponse) {
    console.info(`onComplete, requestId: ${requestId} response: ${JSON.stringify(response)}`);
  },
  
  // 停止播报回调
  onStop(requestId: string, response: textToSpeech.StopResponse) {
    console.info(`onStop, requestId: ${requestId} response: ${JSON.stringify(response)}`);
  },
  
  // 返回音频流（可选）
  onData(requestId: string, audio: ArrayBuffer, response: textToSpeech.SynthesisResponse) {
    console.info(`onData, requestId: ${requestId} sequence: ${JSON.stringify(response)} audio: ${JSON.stringify(audio)}`);
    // 注意：音频流需按sequence排序后再播放
  },
  
  // 错误回调
  onError(requestId: string, errorCode: number, errorMessage: string) {
    console.error(`onError, requestId: ${requestId} errorCode: ${errorCode} errorMessage: ${errorMessage}`);
    if (errorCode === 1002300007) {
      // 引擎未初始化或已被shutdown
      engineCreated = false;
    }
  }
};

// 设置回调
ttsEngine.setListener(speakListener);
```

### 步骤3：执行文本播报

**示例代码**：
```typescript
// 设置播报内容（可包含播报策略标记）
let originalText: string = 'Hello HarmonyOS';

// 设置播报相关参数
let extraParam: Record<string, Object> = {
  'queueMode': 0,        // 队列模式：0-清除队列播报当前，1-排队播报
  'speed': 1,            // 播报速度：0.5-2.0
  'volume': 2,           // 音量：0-2
  'pitch': 1,            // 音调：0.5-2.0
  'languageContext': 'zh-CN',  // 语言上下文
  'audioType': 'pcm',    // 音频类型
  'soundChannel': 3,     // 声道
  'playType': 1          // 播报类型：0-返回音频流不播报，1-合成并播报
};

let speakParams: textToSpeech.SpeakParams = {
  requestId: '123456' + Date.now(),  // requestId唯一且不可重复
  extraParams: extraParam
};

// 调用播报方法
try {
  ttsEngine.speak(originalText, speakParams);
} catch (err) {
  console.error(`error code: ${err.code}, message: ${err.message}.`);
}
```

### 步骤4：播报策略设置（可选）

**单词播报方式**：
```typescript
// [hN] N=0/1/2
// 0-智能判断，1-逐字母播报，2-单词方式播报
let text = 'hello[h1] world';  // hello逐字母播报，world单词播报
```

**数字播报策略**：
```typescript
// [nN] N=0/1/2
// 0-智能判断，1-号码逐数字播报，2-数值播报（不超过18位）
let text = '[n2]123[n1]456[n0]';  // 123按数值播报，456按号码播报
```

**插入静音停顿**：
```typescript
// [pN] N为毫秒数
let text = '你好[p500]小艺';  // 在"你好"后插入500ms停顿
```

**指定汉字发音**：
```typescript
// [=MN] M为拼音，N为声调（1-5）
// 1-阴平，2-阳平，3-上声，4-去声，5-轻声
let text = '着[=zhuo2]手';  // "着"字读作"zhuó"
```

### 步骤5：错误处理

```typescript
try {
  ttsEngine.speak(originalText, speakParams);
} catch (err) {
  switch (err.code) {
    case 401:
      console.error('参数错误，请检查参数类型和取值范围');
      break;
    case 1002300001:
      console.error('文本长度超过10000字符或为空');
      // 降级方案：分段处理文本
      break;
    case 1002300002:
      console.error('不支持该语种，当前仅支持中英文');
      // 降级方案：切换为支持的语种
      break;
    case 1002300003:
      console.error('不支持该音色，请下载或切换音色');
      // 降级方案：使用默认音色或下载音色
      break;
    case 1002300007:
      console.error('引擎未初始化或已被shutdown');
      // 降级方案：重新创建引擎
      engineCreated = false;
      break;
    default:
      console.error(`未知错误: ${err.message}`);
  }
}
```

### 步骤6：辅助功能调用（可选）

**停止播报**：
```typescript
// 检查引擎状态
if (ttsEngine.isBusy()) {
  ttsEngine.stop();  // 停止合成及播报
}
```

**查询引擎状态**：
```typescript
let isBusy: boolean = ttsEngine.isBusy();
console.info(`Engine is busy: ${isBusy}`);
```

**查询支持的音色**：
```typescript
let voicesQuery: textToSpeech.VoiceQuery = {
  requestId: '12345678',
  online: 1
};

ttsEngine.listVoices(voicesQuery, (err: BusinessError, voiceInfo: textToSpeech.VoiceInfo[]) => {
  if (!err) {
    console.info(`Supported voices: ${JSON.stringify(voiceInfo)}`);
  } else {
    console.error(`Failed to list voices. Code: ${err.code}, message: ${err.message}`);
  }
});
```

**释放引擎资源**：
```typescript
ttsEngine.shutdown();  // 关闭引擎，释放资源
engineCreated = false;
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误（必填参数缺失、参数类型错误、参数验证失败） | 检查参数完整性、类型和取值范围 |
| 1002300001 | 文本长度超过10000字符或为空 | 减少文本长度至10000字符以内，确保文本非空 |
| 1002300002 | 不支持该语种 | 切换为支持的语种（中文zh-CN、英文en-US） |
| 1002300003 | 不支持该音色 | 下载对应音色或使用默认音色（中文：13/0，英文：8） |
| 1002300005 | 创建引擎失败 | 检查引擎参数有效性，确认资源可用 |
| 1002300007 | 合成及播报失败（引擎未初始化） | 重新创建引擎实例 |
| 1002300008 | 下载音色失败 | 检查网络连接，确认设备为Phone/Tablet |
| 1002300009 | 下载参数错误 | 检查下载参数完整性 |
| 1002300010 | 音色已下载 | 无需重复下载 |

详细错误码参见：references/errorcode-corespeech.md

## 编译和修复问题

### 依赖声明

> **重要说明**：`@kit.CoreSpeechKit`、`@kit.BasicServicesKit`、`@kit.AudioKit`、`@kit.CoreFileKit`、`@kit.ArkUI`、`@kit.ArkTS`、`@kit.AbilityKit` 均为 HarmonyOS **系统 Kit**，通过 `import { xxx } from '@kit.XXX'` 语法直接引入，**不需要** 也**不能** 在 `oh-package.json5` 的 `dependencies` 中声明。系统 Kit 的可用性由 `build-profile.json5` 中的 `compatibleSdkVersion` / `targetSdkVersion` 决定。

工程级 `oh-package.json5`（可编译，仅声明测试依赖）：
```json5
{
  "modelVersion": "6.1.1",
  "description": "TtsDemo 文本转语音示例工程",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

模块级 `entry/oh-package.json5`（可编译）：
```json5
{
  "name": "entry",
  "version": "1.0.0",
  "description": "entry module",
  "main": "",
  "author": "",
  "license": "",
  "dependencies": {}
}
```

### build-profile.json5 配置（可编译）

工程级 `build-profile.json5` 关键配置：
```json5
{
  "app": {
    "signingConfigs": [],
    "products": [
      {
        "name": "default",
        "signingConfig": "default",
        "targetSdkVersion": "6.1.1(24)",
        "compatibleSdkVersion": "6.1.1(24)",
        "runtimeOS": "HarmonyOS",
        "buildOption": {
          "strictMode": {
            "caseSensitiveCheck": true,
            "useNormalizedOHMUrl": true
          }
        }
      }
    ],
    "buildModeSet": [
      { "name": "debug" },
      { "name": "release" }
    ]
  },
  "modules": [
    {
      "name": "entry",
      "srcPath": "./entry",
      "targets": [
        { "name": "default", "applyToProducts": ["default"] }
      ]
    }
  ]
}
```

### 环境要求
- HarmonyOS API版本：>= 4.1.0(11)（本技能使用 6.1.1(24)）
- 设备类型：支持Phone、Tablet设备
- 系统能力：SystemCapability.AI.TextToSpeech
- 开发语言：ArkTS（声明式UI）
- 构建工具：DevEco Studio 内置的 hvigorw 与 ohpm（版本：DevEco Studio 6.1.1）
- 环境变量：构建前需设置 `DEVECO_SDK_HOME` 与 `OHOS_SDK_HOME` 指向 HarmonyOS SDK 目录

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.CoreSpeechKit' or its corresponding type declarations
```
**解决方法**：
- 确认HarmonyOS API版本 >= 4.1.0(11)（在 `build-profile.json5` 中将 `compatibleSdkVersion` 设为 `6.1.1(24)` 或更高）
- 确认 `DEVECO_SDK_HOME` / `OHOS_SDK_HOME` 环境变量已正确指向 HarmonyOS SDK
- 确认Core Speech Kit系统能力（SystemCapability.AI.TextToSpeech）可用
- **注意**：`@kit.*` 是系统 Kit，不要写入 `oh-package.json5` 的 dependencies，否则 ohpm 会报找不到包

**问题2：类型错误**
```
Type 'Record<string, Object>' is not assignable to type 'ExtraParams'
```
**解决方法**：
- 确认extraParams参数类型为Record<string, Object>
- 检查参数键值是否符合规范（style、locate、name等）
- 在 `build-profile.json5` 中确认 `strictMode.caseSensitiveCheck` 与 `useNormalizedOHMUrl` 的设置与 SDK 版本兼容

**问题3：运行时错误 - 引擎创建失败**
```
Failed to create engine. Code: 1002300005
```
**解决方法**：
- 检查language参数是否为支持的语种（zh-CN、en-US）
- 检查person参数是否为支持的音色（中文：13/0/21，英文：8）
- 检查online参数是否设置为1（离线模式）
- 确认引擎实例数量不超过3个

**问题4：签名告警（非错误）**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
**解决方法**：
- 此为告警而非编译错误，HAP 产物（`entry-default-unsigned.hap`）仍会正常生成
- 若需生成可安装的签名 HAP，在 `build-profile.json5` 的 `app.signingConfigs` 中配置证书与 profile，并将 product 的 `signingConfig` 指向该配置
- 调试阶段可直接使用 DevEco Studio 的自动签名（File → Project Structure → Signing Configs → 勾选 Automatically generate signature）

**问题5：ohpm install 失败 / 拉包超时**
```
ohpm ERROR: fetch meta info of package '@ohos/hypium' failed
```
**解决方法**：
- 检查网络连接与 ohpm 仓库地址（默认 `https://ohpm.openharmony.cn/ohpm/`）
- 重试 `ohpm install`，或使用 `ohpm install --registry <镜像地址>` 指定镜像
- 确认 `ohpm` 可执行文件路径在 PATH 中（DevEco Studio 安装目录下 `tools/ohpm/bin`）

## 常见问题与解决方法

### Q1：文本长度超过限制
**原因**：文本超过10000字符或文本为空
**解决方法**：
- 减少文本长度至10000字符以内
- 将长文本分段处理，多次播报
- 确保文本内容不为空

### Q2：音色不支持
**原因**：使用了未下载或不支持的音色
**解决方法**：
- 中文使用默认音色：person=13或person=0（聆小珊女声）
- 英文使用默认音色：person=8（劳拉女声，需下载）
- 男声音色：person=21（凌飞哲男声，需下载）
- 使用downloadVoice接口下载音色资源

### Q3：引擎创建失败
**原因**：参数错误、资源不存在、实例数量超限
**解决方法**：
- 检查参数完整性和有效性
- 确认设备支持Core Speech Kit能力
- 检查实例数量是否超过3个
- 确认引擎资源可用

### Q4：播报无声音
**原因**：未设置回调、音量设置过低、音频流处理问题
**解决方法**：
- 确保已调用setListener设置回调
- 检查volume参数设置（范围0-2）
- 确认playType参数设置正确（1为播报模式）
- 如果使用音频流（playType=0），需自行实现播放逻辑

### Q5：音频流顺序错乱
**原因**：异步IPC导致音频流回调顺序不一致
**解决方法**：
- 在onData回调中按response.sequence排序
- 播放前对音频流数据进行排序处理
- 使用缓冲区存储音频流，按序拼接后播放

### Q6：requestId重复使用
**原因**：同一实例内多次使用相同requestId
**解决方法**：
- 使用Date.now()生成唯一requestId
- requestId = 'request-' + Date.now()
- 确保每次speak调用使用不同的requestId

### Q7：后台播报不支持
**原因**：未设置isBackStage参数
**解决方法**：
- 在创建引擎时设置extraParams: {'isBackStage': true}
- 确认应用具有后台运行权限

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "requestId": "123456",
  "textLength": 100,
  "language": "zh-CN",
  "person": 0,
  "audioType": "pcm",
  "duration": 5000,
  "apiUsed": [
    "textToSpeech.createEngine",
    "textToSpeech.TextToSpeechEngine.setListener",
    "textToSpeech.TextToSpeechEngine.speak",
    "textToSpeech.TextToSpeechEngine.isBusy",
    "textToSpeech.TextToSpeechEngine.stop",
    "textToSpeech.TextToSpeechEngine.shutdown"
  ],
  "engineStatus": "ready",
  "errorMessage": ""
}
```

## 参考文档

- [文本转语音开发指南](references/texttospeech-guide.md)
- [文本转语音API参考](references/hms-ai-texttospeech.md)
- [Core Speech Kit错误码](references/errorcode-corespeech.md)
- [API参考文档汇总（本地）](references/api_references.md)

## 完整示例代码

### 代码片段示例

- [ArkTS完整示例 - 基础播报](assets/example_tts_basic.ets)
- [ArkTS完整示例 - 音频流处理](assets/example_tts_audio_stream.ets)
- [ArkTS完整示例 - PCM播放器](assets/pcm_player.ets)
- [配置文件示例](assets/config.json)
