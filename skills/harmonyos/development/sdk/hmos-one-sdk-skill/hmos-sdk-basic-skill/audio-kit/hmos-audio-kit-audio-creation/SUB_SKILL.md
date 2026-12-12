---
name: hmos-audio-kit-audio-creation
description: 提供音频编创能力，涵盖离线编辑、实时预览和空间渲染三种模式，使用OHAudioSuite模块处理PCM音频数据，支持均衡器、降噪、声场、音源分离、混音、三维空间渲染等效果节点；仅支持PCM编码，管线最多10条（实时渲染至多1条），节点数量受系统限制，API version 22起支持（空间渲染需23+）；适用于音频编辑、音效处理、卡拉OK、沉浸式空间音频体验和实时音效预览场景
---

# 音频编创技能

## 功能描述

本技能提供HarmonyOS Audio Kit的音频编创能力，使用OHAudioSuite模块实现PCM音频数据的处理和渲染。支持三种工作模式：

1. **离线编辑模式**（AUDIOSUITE_PIPELINE_EDIT_MODE）：非实时场景下对PCM音频进行离线处理，支持均衡器、降噪、声场、环境、声音美化、音源分离、混音等全部效果节点，适用于音频编辑、音效处理、卡拉OK等场景。
2. **实时预览模式**（AUDIOSUITE_PIPELINE_REALTIME_MODE）：在音频播放过程中实时应用均衡器等音效并播放，API version 22仅支持均衡器，API version 23起支持其他效果节点，适用于实时音效预览场景。
3. **空间渲染模式**：在编辑模式下使用空间渲染效果节点（EFFECT_NODE_TYPE_SPACE_RENDER，API version 23起），提供固定摆位、旋转、扩展三种工作模式，将音频源在三维空间中定位、旋转和扩展，适用于沉浸式空间音频体验场景。

**坐标系说明**（空间渲染）：采用左手坐标系，X轴左右（负左正右）、Y轴上下（负下正上）、Z轴前后（负后正前），范围均为[-5.0, 5.0]米。

**支持的效果节点类型**：
- 均衡器（EFFECT_NODE_TYPE_EQUALIZER，输出48000Hz/S16LE/2声道）
- 降噪（EFFECT_NODE_TYPE_NOISE_REDUCTION，输出16000Hz/S16LE/1声道）
- 声场（EFFECT_NODE_TYPE_SOUND_FIELD，输出48000Hz/S16LE/2声道）
- 音源分离（EFFECT_MULTII_OUTPUT_NODE_TYPE_AUDIO_SEPARATION，输出48000Hz/F32LE/4声道）
- 声音美化（EFFECT_NODE_TYPE_VOICE_BEAUTIFIER，输出48000Hz/S16LE/2声道）
- 环境效果（EFFECT_NODE_TYPE_ENVIRONMENT_EFFECT，输出48000Hz/S16LE/2声道）
- 混音（EFFECT_NODE_TYPE_AUDIO_MIXER，输出F32LE/2声道）
- 空间渲染（EFFECT_NODE_TYPE_SPACE_RENDER，API version 23起）

## 使用场景

### 触发词
- "音频编创"、"AudioSuite"、"音频离线编辑"、"PCM音频处理"
- "均衡器效果"、"音源分离"、"音频混音"、"音频效果处理"
- "实时预览音频"、"实时音频效果处理"、"均衡器实时预览"
- "空间渲染"、"三维音频定位"、"固定摆位音频"、"音频旋转效果"、"音频扩展效果"、"沉浸式音频"

### 能做
- 创建音频编创引擎和管线（编辑模式/实时渲染模式）
- 创建输入节点、效果节点、输出节点并连接组网
- 应用均衡器、降噪、声场、环境、声音美化等效果处理PCM音频
- 实现音源分离（人声和背景声分离输出）
- 实现多路音频混音
- 在播放过程中实时预览音频效果
- 将音频源在三维空间中定位、旋转和扩展
- 自定义输入输出音频格式
- 灵活组合多个效果节点构建复杂处理管线

### 绝不做
- 不处理非PCM编码的音频数据（如MP3、AAC，需先解码为PCM）
- 不进行音频录制（需使用AudioCapturer）
- 不在管线运行状态下销毁节点或修改节点连接
- 不创建超过系统限制的管线和节点数量
- 不在实时渲染模式下使用空间渲染节点（仅支持均衡器节点）
- 不支持超出坐标范围[-5.0, 5.0]米的空间定位
- 不在实时预览过程中创建新的效果节点

### 补充
- API版本要求：API version 22及以上（均衡器、离线编辑、实时预览），空间渲染需API version 23及以上
- 系统能力：SystemCapability.Multimedia.Audio.SuiteEngine
- 管线数量限制：最多10条管线，其中至多1条实时渲染管线
- 节点数量限制：输入节点≤5个、输出节点≤1个、混音节点≤3个、音源分离节点≤1个、其他效果节点≤5个
- 输入音频必须是PCM格式，支持8kHz-192kHz采样率
- 帧大小计算：采样率11025Hz使用40ms计算，其他采样率使用20ms计算
- 建议在管线停止状态下修改节点连接关系

## 调用规范和规则

### 输入约束
- 音频数据格式：PCM编码（AUDIO_ENCODING_TYPE_RAW）
- 支持采样率：8kHz、11.025kHz、12kHz、16kHz、22.05kHz、24kHz、32kHz、44.1kHz、48kHz、64kHz、88.2kHz、96kHz、176.4kHz、192kHz
- 支持采样格式：U8、S16LE、S24LE、S32LE、F32LE
- 声道数：根据声道布局配置（单声道、立体声、多声道）
- 空间渲染坐标参数范围：[-5.0, 5.0]米
- 数据大小：每次回调写入的数据不超过audioDataSize，建议按帧大小分批处理

### 执行约束
- 最大管线数：10条（实时渲染管线至多1条）
- 最大节点数：输入节点≤5、输出节点≤1、混音节点≤3、音源分离节点≤1、其他效果节点≤5
- 管线状态切换：启动前必须完成节点连接，停止后才能销毁节点或修改连接
- 渲染帧调用：finishedFlag为true后不应继续调用渲染接口
- 回调函数返回值：必须在[0, audioDataSize]范围内
- 空间渲染节点必须在编辑模式下使用
- 实时预览过程中只能修改效果节点参数，不能创建新节点

### 内容约束
- 禁止空指针传递：所有API调用前必须检查指针有效性
- 禁止无效参数：requestFrameSize必须>0，audioDataSize必须>0
- 禁止状态违规：不在管线运行状态下销毁节点或修改拓扑
- 必须校验返回值：所有API调用后必须检查OH_AudioSuite_Result

### 降级约束
- 系统不支持：使用OH_AudioSuiteEngine_IsNodeTypeSupported查询，不支持时提示用户
- 内存分配失败：AUDIOSUITE_ERROR_MEMORY_ALLOC_FAILED错误，建议释放资源后重试
- 管线数量超限：AUDIOSUITE_ERROR_CREATED_EXCEED_SYSTEM_LIMITS错误，建议销毁闲置管线
- 音频格式不支持：AUDIOSUITE_ERROR_UNSUPPORTED_FORMAT错误，建议转换音频格式
- 渲染超时：减少帧大小或降低处理复杂度

## 调用流程和步骤

### 一、离线编辑模式（AUDIOSUITE_PIPELINE_EDIT_MODE）

#### 步骤1：开发准备

**前置校验**：检查API版本≥22，确认系统支持SystemCapability.Multimedia.Audio.SuiteEngine，准备PCM音频数据及其格式参数。

**CMake配置和头文件**：
```cmake
target_link_libraries(sample PUBLIC libohaudiosuite.so)
```
```cpp
#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
```

**音频数据结构定义**：
```cpp
struct AudioDataInfo {
    uint8_t *buffer = nullptr;
    int32_t bufferSize = 0;
    int32_t totalWriteSize = 0;
    int32_t totalReadSize = 0;
};

OH_AudioFormat audioFormat;
audioFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
audioFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
audioFormat.channelCount = 2;
audioFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
audioFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
```

#### 步骤2：创建引擎和管线

```cpp
OH_AudioSuiteEngine *audioSuiteEngine = nullptr;
OH_AudioSuite_Result result = OH_AudioSuiteEngine_Create(&audioSuiteEngine);
if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || audioSuiteEngine == nullptr) {
    return -1;
}

OH_AudioSuitePipeline *audioSuitePipeline = nullptr;
result = OH_AudioSuiteEngine_CreatePipeline(
    audioSuiteEngine, &audioSuitePipeline,
    OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_EDIT_MODE);
if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || audioSuitePipeline == nullptr) {
    OH_AudioSuiteEngine_Destroy(audioSuiteEngine);
    return -1;
}
```

#### 步骤3：创建节点构造器和输入节点

**输入节点回调函数**：
```cpp
static int32_t InputNodeWriteDataCallBack(OH_AudioNode *audioNode, void *userData,
                                          void *audioData, int32_t audioDataSize, bool *finished) {
    if (audioNode == nullptr || userData == nullptr || audioData == nullptr ||
        audioDataSize <= 0 || finished == nullptr) {
        return -1;
    }
    AudioDataInfo *info = static_cast<AudioDataInfo *>(userData);
    int32_t actualDataSize = std::min(audioDataSize, info->bufferSize - info->totalWriteSize);
    if (actualDataSize > 0) {
        std::copy(info->buffer + info->totalWriteSize,
                  info->buffer + info->totalWriteSize + actualDataSize,
                  static_cast<uint8_t *>(audioData));
    }
    info->totalWriteSize += actualDataSize;
    if (info->totalWriteSize >= info->bufferSize) {
        *finished = true;
    }
    return actualDataSize;
}
```

**创建输入节点**：
```cpp
OH_AudioNodeBuilder *nodeBuilder = nullptr;
OH_AudioSuiteNodeBuilder_Create(&nodeBuilder);
OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT);
OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);

AudioDataInfo *audioInfo = new AudioDataInfo();
audioInfo->buffer = pcmBuffer;
audioInfo->bufferSize = bufferSize;
OH_AudioSuiteNodeBuilder_SetRequestDataCallback(nodeBuilder, InputNodeWriteDataCallBack,
    static_cast<void *>(audioInfo));

OH_AudioNode *inputNode = nullptr;
OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &inputNode);
```

#### 步骤4：创建效果节点

重置构造器（OH_AudioSuiteNodeBuilder_Reset），设置节点类型为对应效果节点，创建节点后设置效果参数：

```cpp
OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_EQUALIZER);
OH_AudioNode *eqNode = nullptr;
OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &eqNode);

// 设置均衡器预置效果
OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(eqNode, OH_EQUALIZER_PARAM_POP);
```

对于音源分离节点，创建后使用OH_AudioSuiteEngine_MultiRenderFrame获取多路输出（人声和背景声）；对于混音节点，创建多个输入节点连接到混音节点。

#### 步骤5：创建输出节点并连接组网

```cpp
OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT);
OH_AudioFormat outputFormat;
outputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
outputFormat.channelCount = 2;
outputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
outputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, outputFormat);

OH_AudioNode *outputNode = nullptr;
OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &outputNode);
OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);

// 连接节点：输入 -> 效果 -> 输出
OH_AudioSuiteEngine_ConnectNodes(inputNode, eqNode);
OH_AudioSuiteEngine_ConnectNodes(eqNode, outputNode);
```

#### 步骤6：渲染处理

```cpp
int32_t frameSize = 20 * 48000 * 2 * 2 / 1000; // 20ms帧大小
uint8_t *audioData = (uint8_t *)malloc(frameSize);
int32_t responseSize = 0;
bool finished = false;

OH_AudioSuiteEngine_StartPipeline(audioSuitePipeline);
do {
    result = OH_AudioSuiteEngine_RenderFrame(
        audioSuitePipeline, audioData, frameSize, &responseSize, &finished);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || responseSize <= 0) {
        break;
    }
} while (!finished);

OH_AudioSuiteEngine_StopPipeline(audioSuitePipeline);
free(audioData);
```

#### 步骤7：资源销毁

按逆序销毁：节点（OH_AudioSuiteEngine_DestroyNode）-> 管线（OH_AudioSuiteEngine_DestroyPipeline）-> 引擎（OH_AudioSuiteEngine_Destroy），最后释放AudioDataInfo等用户数据。

### 二、实时预览模式（AUDIOSUITE_PIPELINE_REALTIME_MODE）

#### 步骤1：创建管线和节点

创建引擎后，使用AUDIOSUITE_PIPELINE_REALTIME_MODE创建管线。创建输入节点（设置PCM格式和回调）、均衡器节点（EFFECT_NODE_TYPE_EQUALIZER）、输出节点，连接组网。实时渲染模式仅支持均衡器效果节点。

```cpp
#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <ohaudio/native_audiorenderer.h>
#include <ohaudio/native_audiostreambuilder.h>

// 创建管线（实时渲染模式）
OH_AudioSuiteEngine_CreatePipeline(audioSuiteEngine, &audioSuitePipeline,
    OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_REALTIME_MODE);
// 创建输入节点、均衡器节点、输出节点并连接
OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(eqNode, OH_EQUALIZER_PARAM_POP);
```

#### 步骤2：创建音频播放器并启动管线

```cpp
static OH_AudioData_Callback_Result AudioRendererOnWriteData(
    OH_AudioRenderer *renderer, void *userData, void *audioData, int32_t audioDataSize) {
    bool finishedFlag = false;
    int32_t writeSize = 0;
    OH_AudioSuite_Result result = OH_AudioSuiteEngine_RenderFrame(
        static_cast<OH_AudioSuitePipeline *>(userData),
        audioData, audioDataSize, &writeSize, &finishedFlag);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        return AUDIO_DATA_CALLBACK_RESULT_INVALID;
    }
    return AUDIO_DATA_CALLBACK_RESULT_VALID;
}

OH_AudioStreamBuilder *rendererBuilder = nullptr;
OH_AudioStreamBuilder_Create(&rendererBuilder, AUDIOSTREAM_TYPE_RENDERER);
OH_AudioStreamBuilder_SetSamplingRate(rendererBuilder, SAMPLE_RATE_48000);
OH_AudioStreamBuilder_SetChannelCount(rendererBuilder, 2);
OH_AudioStreamBuilder_SetSampleFormat(rendererBuilder, AUDIOSTREAM_SAMPLE_S16LE);
OH_AudioStreamBuilder_SetEncodingType(rendererBuilder, AUDIOSTREAM_ENCODING_TYPE_RAW);
OH_AudioStreamBuilder_SetRendererInfo(rendererBuilder, AUDIOSTREAM_USAGE_MUSIC);
int32_t frameSize = 20 * 48000 * 2 * 2 / 1000;
OH_AudioStreamBuilder_SetFrameSizeInCallback(rendererBuilder, frameSize);
OH_AudioStreamBuilder_SetRendererWriteDataCallback(
    rendererBuilder, AudioRendererOnWriteData, static_cast<void *>(audioSuitePipeline));

OH_AudioSuiteEngine_StartPipeline(audioSuitePipeline);
// 创建并启动播放器
// OH_AudioStreamBuilder_GenerateRenderer(rendererBuilder, &audioRenderer);
// OH_AudioRenderer_Start(audioRenderer);
```

#### 步骤3：资源销毁

停止管线后，按逆序销毁播放器构造器、节点、管线、引擎和用户数据。

### 三、空间渲染模式（编辑模式下）

#### 步骤1：创建空间渲染节点

空间渲染节点（EFFECT_NODE_TYPE_SPACE_RENDER）必须在编辑模式下使用。创建引擎和编辑模式管线后，创建输入节点和空间渲染节点：

```cpp
OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder,
    OH_AudioNode_Type::EFFECT_NODE_TYPE_SPACE_RENDER);
OH_AudioNode *spaceNode = nullptr;
OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &spaceNode);
```

#### 步骤2：配置空间渲染参数

**固定摆位模式**：将音频源放置在固定位置。
```cpp
OH_AudioSuite_SpaceRenderPositionParams positionParams;
positionParams.x = -2.5f;
positionParams.y = 0.0f;
positionParams.z = -2.5f;
OH_AudioSuiteEngine_SetSpaceRenderPositionParams(spaceNode, positionParams);
```

**旋转模式**：设定环绕时间和时针方向。
```cpp
OH_AudioSuite_SpaceRenderRotationParams rotationParams;
rotationParams.x = 2.5f;
rotationParams.y = 0.0f;
rotationParams.z = 2.5f;
rotationParams.rotationPeriod = 10.0f;
rotationParams.clockwise = true;
OH_AudioSuiteEngine_SetSpaceRenderRotationParams(spaceNode, rotationParams);
```

**扩展模式**：按半径和角度扩展。
```cpp
OH_AudioSuite_SpaceRenderExtensionParams extensionParams;
extensionParams.radius = 3.0f;
extensionParams.angle = 120.0f;
OH_AudioSuiteEngine_SetSpaceRenderExtensionParams(spaceNode, extensionParams);
```

#### 步骤3：连接组网和渲染

创建混音节点（EFFECT_NODE_TYPE_AUDIO_MIXER）和输出节点，连接拓扑：输入节点 -> 空间渲染节点 -> 混音节点 -> 输出节点。多路音频可分别创建输入节点和空间渲染节点后汇入同一混音节点。

```cpp
// 连接节点拓扑
OH_AudioSuiteEngine_ConnectNodes(inputNodeForVocals, spaceNodeForVocals);
OH_AudioSuiteEngine_ConnectNodes(spaceNodeForVocals, mixerNode);
OH_AudioSuiteEngine_ConnectNodes(mixerNode, outputNode);

// 启动管线并渲染
OH_AudioSuiteEngine_StartPipeline(audioSuitePipeline);
int32_t frameSize = 40 * 48000 * 2 * 2 / 1000;
uint8_t *outputBuffer = new uint8_t[frameSize];
int32_t responseSize = 0;
bool finishedFlag = false;
OH_AudioSuiteEngine_RenderFrame(audioSuitePipeline, outputBuffer, frameSize,
    &responseSize, &finishedFlag);
```

坐标参数必须在[-5.0, 5.0]范围内，超出范围将导致渲染失败。使用OH_AudioSuiteEngine_IsNodeTypeSupported查询设备是否支持空间渲染节点。

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| AUDIOSUITE_SUCCESS (0) | 调用成功 | 无需处理 |
| AUDIOSUITE_ERROR_INVALID_PARAM (1) | 输入参数无效 | 检查参数是否为空指针或超出范围 |
| AUDIOSUITE_ERROR_INVALID_STATE (2) | 非法状态 | 确保管线状态正确，停止后再操作 |
| AUDIOSUITE_ERROR_SYSTEM (3) | 系统通用错误 | 检查系统资源、权限配置 |
| AUDIOSUITE_ERROR_UNSUPPORTED_FORMAT (4) | 不支持的音频格式 | 使用支持的采样率、位深、声道数 |
| AUDIOSUITE_ERROR_ENGINE_NOT_EXIST (5) | 引擎不存在 | 确保引擎已创建且未销毁 |
| AUDIOSUITE_ERROR_PIPELINE_NOT_EXIST (6) | 管线不存在 | 确保管线已创建且未销毁 |
| AUDIOSUITE_ERROR_NODE_NOT_EXIST (7) | 节点不存在 | 确保节点已创建且未销毁 |
| AUDIOSUITE_ERROR_UNSUPPORTED_CONNECT (8) | 节点之间不支持连接 | 检查节点连接顺序：输入->效果->输出 |
| AUDIOSUITE_ERROR_UNSUPPORTED_OPERATION (9) | 不支持的操作 | 检查操作是否适用于当前节点类型 |
| AUDIOSUITE_ERROR_CREATED_EXCEED_SYSTEM_LIMITS (10) | 创建超过系统限制 | 减少管线或节点数量 |
| AUDIOSUITE_ERROR_REQUIRED_PARAMETERS_MISSING (11) | 缺少必要参数 | 补充节点类型、音频格式或回调函数 |
| AUDIOSUITE_ERROR_TIMEOUT (12) | 操作超时 | 减少帧大小或降低复杂度 |
| AUDIOSUITE_ERROR_MEMORY_ALLOC_FAILED (13) | 内存申请失败 | 释放内存或减少数据大小 |

## 编译和修复问题

### 依赖声明
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(audio_suite_sample)

target_link_libraries(sample PUBLIC libohaudio.so libohaudiosuite.so)

target_include_directories(sample PRIVATE
    ${OHOS_SDK_ROOT}/native/sysroot/usr/include/ohaudiosuite
)
```

### 环境要求
- API版本：API version 22及以上（均衡器、离线编辑、实时预览），空间渲染需API version 23及以上
- 系统能力：SystemCapability.Multimedia.Audio.SuiteEngine
- 编译工具：CMake 3.4.1及以上
- 动态库：libohaudio.so, libohaudiosuite.so

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: ohaudiosuite/native_audio_suite_base.h: No such file or directory
```
解决方法：确认HarmonyOS Native SDK已安装，CMakeLists.txt中添加正确的头文件路径，检查OHOS_SDK_ROOT环境变量。

**问题2：链接库失败**
```
undefined reference to 'OH_AudioSuiteEngine_Create'
```
解决方法：在CMakeLists.txt中添加target_link_libraries(sample PUBLIC libohaudiosuite.so libohaudio.so)。

**问题3：API版本不匹配**
```
AUDIOSUITE_ERROR_SYSTEM when calling OH_AudioSuiteEngine_Create
```
解决方法：检查设备API版本是否≥22（空间渲染需≥23），使用OH_AudioSuiteEngine_IsNodeTypeSupported查询系统支持。

## 常见问题与解决方法

### Q1：如何选择合适的工作模式？
- 离线编辑模式：非实时音频处理，支持全部效果节点，适用于音频编辑、音效处理
- 实时预览模式：播放时实时处理，API 22仅支持均衡器，适用于实时音效预览
- 空间渲染模式：编辑模式下使用，提供固定摆位/旋转/扩展三种子模式

### Q2：如何判断设备是否支持特定效果节点？
使用OH_AudioSuiteEngine_IsNodeTypeSupported接口查询，该接口不依赖引擎及管线状态，仅跟系统相关。

### Q3：如何处理多路音频混音？
为每路音频创建独立的输入节点（配置不同的回调函数和userData），创建混音节点（EFFECT_NODE_TYPE_AUDIO_MIXER），将所有输入节点连接到混音节点，混音节点连接到输出节点。

### Q4：如何实现音源分离？
创建音源分离节点（EFFECT_MULTII_OUTPUT_NODE_TYPE_AUDIO_SEPARATION），使用OH_AudioSuiteEngine_MultiRenderFrame接口渲染，配置OH_AudioDataArray设置arraySize=2，audioDataArray[0]接收人声，audioDataArray[1]接收背景声。该节点只能连接输出节点。

### Q5：如何选择预置均衡器效果？
OH_EQUALIZER_PARAM_DEFAULT（默认）、BALLADS（民谣）、CHINESE_STYLE（中国风）、CLASSICAL（古典）、DANCE_MUSIC（舞曲）、JAZZ（爵士）、POP（流行）、RB（R&B）、ROCK（摇滚），通过OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains设置。

### Q6：如何选择合适的帧大小？
采样率11025Hz使用40ms计算帧大小，其他采样率使用20ms。计算公式：frameSize = 帧时长(ms) × 采样率 × 声道数 × 位深字节数 / 1000。示例：48000Hz、立体声、16位：frameSize = 20 × 48000 × 2 × 2 / 1000 = 3840字节。

### Q7：实时预览卡顿如何处理？
减少效果节点数量，优化音频数据大小，降低采样率或声道数，调整frameSize参数。

### Q8：空间渲染坐标参数超出范围？
坐标范围限制为[-5.0, 5.0]米，检查x、y、z参数是否在范围内，使用std::clamp限制参数范围。

### Q9：管线启动失败（AUDIOSUITE_ERROR_INVALID_STATE）？
确保管线包含至少1个输入节点和1个输出节点，检查节点连接顺序是否正确（输入->效果->输出），检查所有节点是否已正确创建。

### Q10：如何在管线运行时修改节点连接？
先停止管线（OH_AudioSuiteEngine_StopPipeline），修改节点连接关系（ConnectNodes/DisconnectNodes），重新启动管线（StartPipeline）。建议在设计阶段确定拓扑结构，避免运行时修改。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "pipeline_mode": "AUDIOSUITE_PIPELINE_EDIT_MODE",
  "nodes_created": {
    "input_nodes": 1,
    "effect_nodes": ["EFFECT_NODE_TYPE_EQUALIZER"],
    "mixer_nodes": 0,
    "output_nodes": 1
  },
  "inputAudioFormat": {
    "samplingRate": 48000,
    "channelCount": 2,
    "sampleFormat": "AUDIO_SAMPLE_S16LE",
    "encodingType": "AUDIO_ENCODING_TYPE_RAW"
  },
  "outputAudioFormat": {
    "samplingRate": 48000,
    "channelCount": 2,
    "sampleFormat": "AUDIO_SAMPLE_S16LE"
  },
  "totalProcessedBytes": 1920000,
  "renderingTimeMs": 1250,
  "apiUsed": [
    "OH_AudioSuiteEngine_Create",
    "OH_AudioSuiteEngine_CreatePipeline",
    "OH_AudioSuiteNodeBuilder_Create",
    "OH_AudioSuiteNodeBuilder_SetNodeType",
    "OH_AudioSuiteNodeBuilder_SetFormat",
    "OH_AudioSuiteNodeBuilder_SetRequestDataCallback",
    "OH_AudioSuiteEngine_CreateNode",
    "OH_AudioSuiteEngine_ConnectNodes",
    "OH_AudioSuiteEngine_StartPipeline",
    "OH_AudioSuiteEngine_RenderFrame",
    "OH_AudioSuiteEngine_StopPipeline",
    "OH_AudioSuiteEngine_DestroyNode",
    "OH_AudioSuiteEngine_DestroyPipeline",
    "OH_AudioSuiteEngine_Destroy"
  ]
}
```

## 参考文档

- [空间渲染开发指南](references/audio-suite-space-render-guide.md)
- [离线编辑开发指南](references/audio-suite-manual-rendering-guide.md)
- [实时预览开发指南](references/audio-suite-real-time-rendering.md)
- [native_audio_suite_base.h头文件参考](references/api-reference-base.md)
- [native_audio_suite_engine.h头文件参考](references/api-reference-engine.md)
- [OHAudioSuite模块](references/capi-ohaudiosuite.md)
- [使用OHAudio开发音频播放功能](references/using-ohaudio-for-playback.md)

## 示例代码

### 空间渲染
- [空间渲染固定摆位示例](assets/space_render_position.cpp)：固定摆位模式参数配置和渲染
- [空间渲染完整示例](assets/space_render_complete.cpp)：多路音频空间渲染完整流程

### 离线编辑
- [基础均衡器示例](assets/example_basic_equalizer.cpp)：均衡器效果节点处理PCM音频
- [音频混音示例](assets/example_audio_mixer.cpp)：多路音频混音与级联
- [音源分离示例](assets/example_audio_separation.cpp)：人声和背景声分离

### 实时预览
- [实时预览完整示例](assets/example.cpp)：均衡器实时预览和播放完整实现
- [实时预览渲染示例](assets/example_real_time_rendering.cpp)：实时渲染管线构建

### 编译配置
- [CMakeLists.txt](assets/CMakeLists.txt)：项目编译配置
