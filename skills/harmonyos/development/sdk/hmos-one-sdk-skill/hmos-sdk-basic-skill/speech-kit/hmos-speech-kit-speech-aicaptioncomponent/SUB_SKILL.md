---
name: hmos-speech-kit-speech-aicaptioncomponent
description: 实现AI字幕功能，将语音实时转换为文本并翻译展示，支持PCM音频输入和自动音频识别，适用于视频播放、音乐播放、会议记录、外语学习等场景
---

# AI字幕控件技能

## 功能描述

AI字幕控件使用AI能力将语音实时转化成文本并翻译，提供原文、译文的展示。该组件适用于音乐类、视频类等音视频内容App，帮助用户在静音环境或不熟悉音频源语言的场景下，通过字幕高效获取信息。

**核心功能**：
- 实时语音转文本
- 多语言翻译支持
- 原文和译文同步展示
- 支持PCM音频数据写入
- 自动识别应用音频生成字幕（5.1.0(18)开始支持）

**起始版本**：5.0.0(12)

## 使用场景

### 触发词
- "AI字幕"
- "语音转字幕"
- "实时字幕"
- "字幕组件"
- "视频字幕"
- "语音识别字幕"
- "Speech Kit AI字幕"

### 能做
- 为音视频应用添加实时字幕功能
- 将PCM音频流转换为字幕文本
- 支持源语言和目标语言配置
- 自定义字幕样式（字体大小、颜色、不透明度）
- 自动识别应用音频并生成字幕
- 处理音频识别错误和异常情况

### 绝不做
- 不处理非PCM格式的音频数据
- 不支持采样率非16000的音频
- 不支持多声道音频（仅支持单声道）
- 不支持采样位非16位的音频
- 不处理音频长度非640或1280字节的数据块
- 不实现音频录制功能（仅接收音频数据）

### 补充
- 音频数据必须符合规格：PCM格式、16000采样率、单声道、16位采样
- 每次写入音频数据长度必须为640或1280字节
- 建议调用间隔为20ms（640字节）或40ms（1280字节）
- 从5.1.0(18)版本开始支持自动识别应用音频生成字幕
- 需要申请系统能力：SystemCapability.AI.AICaption

## 调用规范和规则

### 输入约束
- 音频格式：仅支持PCM编码
- 采样率：仅支持16000Hz
- 声道数：仅支持单声道（1个通道）
- 采样位数：仅支持16位
- 音频数据块长度：640字节或1280字节
- 调用间隔：建议20ms（640字节）或40ms（1280字节）
- 源语言/目标语言：支持的语言代码（如'zh', 'en'等）

### 执行约束
- 最大耗时：单次音频识别<1秒
- 初始化耗时：组件初始化完成后触发onPrepared回调
- 并发限制：同一时刻只能有一个AI字幕控件实例
- 内存限制：音频数据缓存不超过10MB

### 内容约束
- 禁止写入非PCM格式的音频数据
- 禁止使用eval、exec等高危函数处理音频数据
- 禁止在未初始化时调用writeAudio方法
- 禁止在UI线程执行耗时的音频处理操作

### 降级约束
- AI字幕服务繁忙（错误码1012900010）：提示用户稍后重试，建议延时1秒后重新初始化
- 初始化失败（错误码1012900011）：检查是否有其他应用占用字幕服务，提供降级方案为纯文本显示
- 音频识别失败（错误码1012900012）：检查音频数据规格，提示用户音频格式错误并提供修正建议
- 参数错误（错误码401）：返回详细错误信息，提示用户检查参数类型和必填项

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查HarmonyOS版本是否≥5.0.0(12)
2. 确认系统支持SystemCapability.AI.AICaption能力
3. 准备符合规格的PCM音频数据（16000采样率、单声道、16位）
4. 检查是否有其他应用正在使用AI字幕服务

**参数准备**：
```typescript
// 导入必要模块
import { 
  AICaptionComponent, 
  AICaptionController, 
  AICaptionOptions, 
  AICaptionFontSize,
  AudioData 
} from '@kit.SpeechKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

// 定义日志工具类
const TAG = 'AI_CAPTION_DEMO';
class Logger {
  static info(...msg: string[]) {
    hilog.info(0x0000, TAG, msg.join());
  }
  static warn(...msg: string[]) {
    hilog.warn(0x0000, TAG, msg.join());
  }
  static error(...msg: string[]) {
    hilog.error(0x0000, TAG, msg.join());
  }
}
```

### 步骤2：初始化AI字幕组件

**示例代码**：
```typescript
@Entry
@Component
struct Index {
  private captionOption?: AICaptionOptions;
  private controller: AICaptionController = new AICaptionController();
  @State isShown: boolean = false;
  isReading: boolean = false;

  aboutToAppear(): void {
    // 配置AI字幕初始化参数
    this.captionOption = {
      // 字幕面板不透明度（Phone和Tablet：0-1，2in1：0/0.5/1）
      initialOpacity: 1,
      
      // 组件初始化完成回调
      onPrepared: () => {
        Logger.info('AI Caption component prepared successfully');
      },
      
      // 错误处理回调
      onError: (error: BusinessError) => {
        Logger.error(`AICaption component error. Code: ${error.code}, Message: ${error.message}`);
        this.handleCaptionError(error);
      },
      
      // 源语言（音频原始语言）
      sourceLanguage: 'zh',
      
      // 目标语言（字幕显示语言）
      targetLanguage: 'zh',
      
      // 字体大小
      fontSize: AICaptionFontSize.NORMAL,
      
      // 字体颜色
      fontColor: Color.Black
    };
  }

  // 错误处理方法
  private handleCaptionError(error: BusinessError): void {
    switch (error.code) {
      case 1012900010: // AI字幕服务忙
        Logger.error('AI caption service is busy, please retry later');
        // 延时1秒后重新初始化
        setTimeout(() => {
          Logger.info('Retrying AI caption initialization...');
        }, 1000);
        break;
        
      case 1012900011: // 初始化失败
        Logger.error('AI caption controller initialized failed');
        // 提示用户检查是否有其他应用占用字幕服务
        break;
        
      case 1012900012: // 音频识别失败
        Logger.error('Audio recognition failed');
        // 检查音频数据规格
        break;
        
      case 401: // 参数错误
        Logger.error('Parameter error, please check parameters');
        break;
        
      default:
        Logger.error(`Unknown error: ${error.code}, ${error.message}`);
    }
  }
}
```

### 步骤3：构建UI界面并显示字幕组件

**示例代码**：
```typescript
build() {
  Column({ space: 20 }) {
    // 控制按钮区域
    Button('切换字幕显示状态：' + (this.isShown ? '显示' : '隐藏'))
      .backgroundColor('#B8BDA0')
      .width(200)
      .onClick(() => {
        this.isShown = !this.isShown;
      })
    
    Button('读取PCM音频')
      .backgroundColor('#B8BDA0')
      .width(200)
      .onClick(() => {
        if (!this.isReading) {
          void this.readPcmAudio();
        }
      })
    
    Divider()
    
    // AI字幕组件
    AICaptionComponent({
      isShown: this.isShown,
      controller: this.controller,
      options: this.captionOption
    })
      .width('100%')
      .height(100)
    
    Divider()
    
    // 字幕区域说明
    if (this.isShown) {
      Text('上面是字幕区域')
        .fontColor(Color.White)
    }
  }
  .width('100%')
  .height('100%')
  .padding(10)
  .backgroundColor('#7A7D6A')
}
```

### 步骤4：写入音频数据并处理识别结果

**示例代码**：
```typescript
// 读取PCM音频文件并写入AI字幕组件
async readPcmAudio(): Promise<void> {
  this.isReading = true;
  
  // 从资源目录获取音频文件
  // 注意：ChineseAudio.pcm文件需放在entry/src/main/resources/base/media路径下
  let fileData: Uint8Array | undefined = undefined;
  
  try {
    fileData = await this.getUIContext()?.getHostContext()?.resourceManager.getMediaContent(
      $r('app.media.ChineseAudio').id
    );
  } catch (e) {
    Logger.error(`Failed to read PCM audio file: ${e}`);
    this.isReading = false;
    return;
  }
  
  if (fileData === undefined || fileData.byteLength === 0) {
    Logger.error('Audio file is empty or not found');
    this.isReading = false;
    return;
  }

  // 获取音频信息（可选，用于验证音频格式）
  try {
    const audioInfo = this.controller.getAudioInfo();
    Logger.info(`Audio format: ${audioInfo.audioType}, Sample rate: ${audioInfo.sampleRate}, ` +
                `Channels: ${audioInfo.soundChannel}, Bits: ${audioInfo.sampleBit}`);
  } catch (e) {
    Logger.error(`Failed to get audio info: ${e}`);
  }

  const bufferSize = 640; // 建议的缓冲区大小
  const byteLength = fileData.byteLength;
  let offset = 0;
  
  Logger.info(`Total PCM data size: ${byteLength} bytes`);
  const startTime = new Date().getTime();

  // 分块写入音频数据
  while (offset < byteLength) {
    const nextOffset = Math.min(offset + bufferSize, byteLength);
    
    // 提取当前块的数据
    const arrayBuffer = fileData.buffer.slice(offset, nextOffset);
    const data = new Uint8Array(arrayBuffer);
    
    // 构造音频数据对象
    const audioData: AudioData = {
      data: data
    };
    
    // 写入音频数据
    if (this.controller) {
      try {
        this.controller.writeAudio(audioData);
        Logger.info(`Wrote audio chunk: ${data.byteLength} bytes, offset: ${offset}`);
      } catch (e) {
        const error = e as BusinessError;
        Logger.error(`Failed to write audio at offset ${offset}. ` +
                     `Error code: ${error.code}, message: ${error.message}`);
        
        // 如果是音频识别失败，检查数据规格
        if (error.code === 1012900012) {
          Logger.error('Audio recognition failed. Please check audio format: ' +
                       'PCM, 16000Hz, mono, 16-bit, 640 or 1280 bytes per chunk');
        }
        break;
      }
    }
    
    offset = nextOffset;
    
    // 控制写入速度，模拟实时音频流
    // 640字节对应约20ms的音频数据
    const waitTime = bufferSize / 32; // 约20ms
    await this.sleep(waitTime);
  }

  const endTime = new Date().getTime();
  this.isReading = false;
  
  Logger.info(`Audio playback completed. Total time: ${endTime - startTime}ms`);
}

// 延时辅助方法
async sleep(time: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, time));
}
```

### 步骤5：使用自动音频识别（5.1.0(18)+）

**示例代码**：
```typescript
// 从API 5.1.0(18)开始，支持自动识别应用音频生成字幕
aboutToAppear(): void {
  this.captionOption = {
    initialOpacity: 1,
    onPrepared: () => {
      Logger.info('AI Caption prepared');
    },
    onError: (error: BusinessError) => {
      Logger.error(`Error: ${error.code}, ${error.message}`);
    },
    sourceLanguage: 'zh',
    targetLanguage: 'zh',
    fontSize: AICaptionFontSize.NORMAL,
    fontColor: Color.Black
  };
}

// 无需手动写入音频数据，设置isShown为true即可自动识别应用音频
build() {
  Column() {
    // 其他UI组件...
    
    AICaptionComponent({
      isShown: this.isShown, // true时自动识别应用音频
      controller: this.controller,
      options: this.captionOption
    })
  }
}
```

### 步骤6：错误处理和降级方案

**示例代码**：
```typescript
// 完整的错误处理和降级方案
private async handleCaptionWithFallback(): Promise<void> {
  try {
    // 尝试初始化AI字幕
    // ... 初始化代码
    
  } catch (error) {
    const businessError = error as BusinessError;
    
    // 根据错误类型选择降级方案
    switch (businessError.code) {
      case 1012900010: // 服务繁忙
        // 方案1：延时重试
        Logger.warn('AI caption service busy, retrying in 1 second...');
        await this.sleep(1000);
        // 重新初始化
        break;
        
      case 1012900011: // 初始化失败
        // 方案2：检查占用情况
        Logger.warn('AI caption initialization failed. Checking for conflicts...');
        // 提示用户关闭其他使用字幕的应用
        break;
        
      case 1012900012: // 音频识别失败
        // 方案3：降级为纯文本显示
        Logger.warn('Audio recognition failed, falling back to text-only mode');
        // 显示错误提示
        break;
        
      case 401: // 参数错误
        // 方案4：参数修正
        Logger.error('Invalid parameters. Please check audio format and options.');
        break;
        
      default:
        Logger.error(`Unknown error: ${businessError.code}`);
        // 最终降级方案：显示友好提示
        break;
    }
  }
}
```

## 错误码说明

| 错误码 | 错误信息 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 401 | Parameter error | 参数检查失败 | 检查必填参数是否传入，参数类型是否正确 |
| 1012900010 | AI caption service is busy | AI字幕服务繁忙 | 建议延时1秒后重试，或在线提单 |
| 1012900011 | AI caption controller initialized failed | AI字幕控制器初始化失败 | 排查是否有其他应用正在使用字幕服务，建议在线提单 |
| 1012900012 | Audio recognition failed | 音频识别失败 | 检查音频字节长度是否为640或1280，检查AI引擎是否初始化成功 |

**错误处理最佳实践**：
1. 初始化时检查返回值，确保组件准备就绪
2. 写入音频前验证数据格式和长度
3. 捕获所有可能的异常并提供友好的用户提示
4. 实现降级方案，确保用户体验连续性

## 编译和修复问题

### 依赖声明

`@kit.SpeechKit` 为系统 Kit，随 HarmonyOS SDK 一并提供，**无需在 `oh-package.json5` 的 `dependencies` 中声明**，也不能通过 ohpm 安装。仅需在 `build-profile.json5` 中将 `compatibleSdkVersion` 设置为 API 12（5.0.0）及以上即可直接 `import` 使用。

**build-profile.json5（项目级，关键片段）**：
```json5
{
  "app": {
    "signingConfigs": [],
    "products": [
      {
        "name": "default",
        "signingConfig": "default",
        "compatibleSdkVersion": "5.0.0(12)",
        "runtimeOS": "HarmonyOS"
      }
    ]
  }
}
```

**oh-package.json5（entry 模块）**：无需新增三方依赖，默认即可。
```json5
{
  "name": "entry",
  "version": "1.0.0",
  "description": "AI字幕控件示例",
  "dependencies": {}
}
```

### 环境要求
- HarmonyOS SDK：≥5.0.0(12)（API 12），推荐 API 18+ 以使用自动识别应用音频能力
- DevEco Studio：≥5.0（版本：6.1.1，HarmonyOS SDK API 24）
- 系统能力：SystemCapability.AI.AICaption
- 设备类型：Phone、Tablet、2in1

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.SpeechKit'
```
**解决方法**：
- `@kit.SpeechKit` 是系统 Kit，不在 `oh-package.json5` 中声明，切勿通过 ohpm 安装
- 检查 `build-profile.json5` 中 `compatibleSdkVersion` 是否 ≥ `5.0.0(12)`（API 12）
- 确认 DevEco Studio 与 HarmonyOS SDK 版本满足要求，执行 File > Sync and Refresh Project 同步配置

**问题2：AICaptionComponent 未定义/无法使用**
```
Error: Property 'AICaptionComponent' does not exist ...
```
**解决方法**：
- 确认设备/模拟器系统版本 ≥ 5.0.0(12)，并具备 `SystemCapability.AI.AICaption` 能力
- 确认 import 语句从 `@kit.SpeechKit` 导入了 `AICaptionComponent`、`AICaptionController`、`AICaptionOptions` 等符号

**问题3：权限错误**
```
Error: Permission denied
```
**解决方法**：
- 若需后台运行字幕，在 `module.json5` 中声明 `ohos.permission.KEEP_BACKGROUND_RUNNING`
- 自动识别应用音频（5.1.0(18)+）通常无需额外麦克风权限

**问题4：音频识别失败**
```
Error: Audio recognition failed (1012900012)
```
**解决方法**：
- 确认音频格式为 PCM
- 检查采样率为 16000Hz
- 检查声道数为 1（单声道）
- 检查采样位数为 16 位
- 确认数据块长度为 640 或 1280 字节

**问题5：媒体资源引用报错**
```
Error: getMediaContent failed / 资源未找到 app.media.ChineseAudio
```
**解决方法**：
- 将 `ChineseAudio.pcm` 文件放置在 `entry/src/main/resources/base/media/` 目录下
- 文件名（不含扩展名）即为资源名，使用 `$r('app.media.ChineseAudio')` 引用
- 通过 `resourceManager.getMediaContent($r('app.media.ChineseAudio').id)` 获取原始字节

### 编译验证结论

以下结论已通过实际工程编译验证（DevEco Studio 6.1.1 / HarmonyOS SDK API 24，BUILD SUCCESSFUL，产物 `entry-default-unsigned.hap`）：

- **系统 Kit 无需 ohpm 依赖**：`@kit.SpeechKit` 直接 `import` 即可，`oh-package.json5` 不添加任何依赖项，编译通过。
- **`isShown` 传值方式**：`AICaptionComponent` 的 `isShown` 虽标注为 `@Link`，但作为系统动态组件，父组件直接传普通布尔值 `isShown: this.isShown` 即可编译通过，**无需**使用 `$isShown` 前缀语法。
- **`AICaptionOptions` 扩展字段可用**：除 API 参考文档列出的 `initialOpacity`、`onPrepared`、`onError` 外，`sourceLanguage`、`targetLanguage`、`fontSize`（`AICaptionFontSize`）、`fontColor`（`Color`）字段均可赋值且编译通过。
- **`AICaptionFontSize` 枚举**：`AICaptionFontSize.NORMAL` 由 `@kit.SpeechKit` 导出，直接使用无需额外声明。
- **媒体资源引用**：将 `ChineseAudio.pcm` 置于 `entry/src/main/resources/base/media/` 后，`$r('app.media.ChineseAudio')` 可正常解析，`getMediaContent` 返回原始字节。
- **`getUIContext()?.getHostContext()?.resourceManager`** 调用链在 `@Entry` 组件内可用，无需额外导入 `Context`。
- **`deviceTypes`**：AI 字幕支持 Phone、Tablet、2in1；若需在这些设备运行，在 `module.json5` 的 `deviceTypes` 中补充 `tablet`、`2in1`（模板默认仅含 `phone`，不影响编译）。

## 常见问题与解决方法

### Q1：AI字幕组件初始化失败怎么办？
**原因**：
- 其他应用正在使用AI字幕服务
- 系统资源不足
- HarmonyOS版本过低

**解决方法**：
1. 检查是否有其他应用占用字幕服务
2. 重启应用或设备
3. 检查系统版本≥5.0.0(12)
4. 实现重试机制，延时1秒后重新初始化

### Q2：音频识别失败如何处理？
**原因**：
- 音频数据不符合规格
- 数据块长度不正确
- 音频格式错误

**解决方法**：
1. 验证音频格式：PCM、16000Hz、单声道、16位
2. 确保数据块长度为640或1280字节
3. 控制写入间隔：20ms（640字节）或40ms（1280字节）
4. 检查音频数据是否损坏

### Q3：如何实现实时音频流字幕？
**解决方法**：
1. 方案一（API 5.1.0(18)+）：设置isShown为true，自动识别应用音频
2. 方案二（所有版本）：从音频录制器获取PCM数据，分块写入AICaptionController
3. 示例代码：
```typescript
// 从AudioCapturer获取音频数据并写入字幕组件
audioCapturer.on('readData', (buffer: ArrayBuffer) => {
  const data = new Uint8Array(buffer);
  const audioData: AudioData = { data: data };
  controller.writeAudio(audioData);
});
```

### Q4：字幕显示位置和样式如何调整？
**解决方法**：
- 通过AICaptionComponent的width和height调整组件大小
- 通过AICaptionOptions配置字体大小和颜色
- 通过initialOpacity调整字幕背景透明度
- 使用Column/Row等容器组件控制布局位置

### Q5：如何支持多语言翻译？
**解决方法**：
- 配置sourceLanguage为音频原始语言（如'zh'中文、'en'英文）
- 配置targetLanguage为目标显示语言
- AI引擎会自动进行语言识别和翻译
- 示例：
```typescript
captionOption = {
  sourceLanguage: 'en', // 英文音频
  targetLanguage: 'zh', // 显示中文字幕
  // 其他配置...
}
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "component": "AICaptionComponent",
  "apisUsed": [
    "AICaptionComponent",
    "AICaptionController",
    "AICaptionOptions",
    "AudioData",
    "AudioInfo"
  ],
  "features": [
    "实时语音转文本",
    "多语言翻译",
    "字幕样式自定义",
    "PCM音频数据写入",
    "自动音频识别（5.1.0+）"
  ],
  "constraints": {
    "audioFormat": "PCM",
    "sampleRate": 16000,
    "channels": 1,
    "sampleBit": 16,
    "dataChunkSize": [640, 1280]
  },
  "apiVersion": "5.0.0(12)+"
}
```

## 参考文档

- [AI字幕控件开发指南](references/speech-aicaption-guide.md)
- [AICaptionComponent API参考](references/speech-aicaptioncomponent.md)
- [ArkTS API错误码](references/speech-errorcode.md)

## 完整示例代码

- [ArkTS示例：AI字幕控件完整实现](assets/ai-caption-example.ets)
- [配置文件示例](assets/config-example.json)
