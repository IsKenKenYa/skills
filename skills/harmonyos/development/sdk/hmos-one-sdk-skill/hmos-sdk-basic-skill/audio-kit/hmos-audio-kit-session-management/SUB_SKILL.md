---
name: hmos-audio-kit-session-management
description: 管理应用内音频流焦点策略，支持ArkTS和C/C++双语言开发，需API version 12+，适用于多音频流并发播放、短视频焦点恢复、VoIP通话、直播不打断等场景
---

# 音频焦点和音频会话管理

## 功能描述

本技能提供HarmonyOS音频会话管理（AudioSessionManager）的完整开发能力，支持ArkTS和C/C++双语言。当系统默认焦点策略不能满足应用需求时，应用可通过AudioSession主动管理音频流焦点，自定义焦点策略，调整焦点释放时机。

### 两种使用模式

1. **修改焦点策略模式**：AudioSession不持有焦点，仅修改应用内音频流的焦点策略，焦点仍由各音频流持有。
   - 适用场景：播放短视频时希望后台音乐自动恢复、应用音频流与后台音频并发播放。

2. **申请焦点策略模式**：AudioSession持有焦点，用于多音频流播放的连续性管理，后续播放流不再单独申请焦点。
   - 适用场景：连续播放多个音频保持焦点连贯性、VoIP通话、多小视频滑动播放防止漏音。

### 核心能力

- 获取音频会话管理器实例（ArkTS: `getSessionManager` / C: `OH_AudioManager_GetAudioSessionManager`）
- 激活/停用音频会话，指定音频并发模式（DEFAULT/MIX_WITH_OTHERS/DUCK_OTHERS/PAUSE_OTHERS）
- 设置音频会话场景（MEDIA/GAME/VOICE_COMMUNICATION）
- 监听音频会话停用事件和状态变更事件（PAUSE/RESUME/STOP/DUCK等）
- 启用混音播放下静音建议通知（API 23+）
- 设置音频会话行为参数（API 24+）

### 适用范围与限制

- **语言**：ArkTS（`@kit.AudioKit`）和 C/C++（`ohaudio/native_audio_session_manager.h`）
- **API版本**：基础功能 API 12+，场景设置 API 20+，静音建议 API 23+，行为参数 API 24+
- **C/C++限制**：需链接 `libohaudio.so`，使用前需获取 `OH_AudioSessionManager` 实例
- **ArkTS限制**：必须在音频流启动前激活AudioSession，否则自定义焦点策略不生效

## 使用场景

### 触发词

- "音频会话管理" / "音频焦点策略" / "AudioSession"
- "多音频流并发" / "自定义焦点策略" / "音频并发模式"
- "音频会话激活" / "音频会话停用" / "监听音频会话状态"
- "短视频播放焦点" / "VoIP通话焦点" / "直播不打断"
- "OHAudio" / "音频会话场景" / "混音静音建议"

### 能做

- 获取AudioSessionManager实例进行音频会话管理
- 激活音频会话并指定四种并发模式之一
- 停用音频会话释放焦点
- 查询音频会话激活状态
- 设置音频会话场景（MEDIA/GAME/VOICE_COMMUNICATION）
- 监听音频会话停用事件，根据原因（LOWER_PRIORITY/TIMEOUT）处理
- 监听音频会话状态变更事件，处理PAUSE/RESUME/STOP/DUCK等提示
- 启用混音播放下静音建议通知（API 23+）
- 设置音频会话行为参数（MUTE_WHEN_INTERRUPTED，API 24+）
- 实现短视频播放后后台音乐自动恢复
- VoIP通话场景的音频流管理
- 直播场景避免画面中断（保持静音播放）

### 绝不做

- 不处理单个音频流的播放/录制控制（使用AudioRenderer/AudioCapturer技能）
- 不处理音频设备路由管理（使用AudioRoutingManager技能）
- 不处理音量管理（使用AudioVolumeManager技能）
- 不处理音频文件解析和编码
- 不在音频流已启动后才激活AudioSession（焦点策略不会生效）
- 不忽略异步接口的时序问题
- 不在AudioSession激活状态下动态修改场景而不重新激活
- 不忘记在业务结束后主动停用AudioSession释放焦点

### 补充

- 音频并发策略优先级：STOP > PAUSE > DUCK > PLAYBOTH，高于默认并发策略的指定策略不会生效
- AudioSession申请的焦点是应用级别的，各模块需协调处理
- 通过AudioSession申请焦点仅对播放流有效，对录音流及部分播放音频流无效
- AudioSession超时停用时，被压低音量的音频会触发恢复，被暂停的音频流会触发停止
- 设置音频会话行为参数后需重新激活AudioSession才能生效

## 调用规范和规则

### 输入约束

- **音频并发模式**：必须使用枚举值
  - ArkTS: `audio.AudioConcurrencyMode.CONCURRENCY_*`
  - C: `OH_AudioSession_ConcurrencyMode` 枚举（0-3）
- **音频会话场景**：必须使用枚举值（API 20+）
  - ArkTS: `audio.AudioSessionScene.AUDIO_SESSION_SCENE_*`
  - C: `OH_AudioSession_Scene` 枚举（0-2）
- **回调函数**：必须提供有效的Callback函数，不能为nullptr
  - ArkTS: 符合 `AudioSessionDeactivatedEvent` 或 `AudioSessionStateChangedEvent` 接口
  - C: 符合 `OH_AudioSession_DeactivatedCallback` 或 `OH_AudioSession_StateChangedCallback` 签名
- **audioSessionManager指针（C）**：必须为有效的 `OH_AudioSessionManager` 实例，不能为nullptr
- **strategy参数（C）**：必须为有效的 `OH_AudioSession_Strategy` 结构体，包含有效的并发模式值

### 执行约束

- **激活时机**：必须在音频流启动前激活AudioSession
- **时序要求**：异步接口需注意执行时序，确保激活后再启动音频流
- **超时限制**：AudioSession激活但无音频流运行会在规定时间后超时停用
- **最大焦点策略优先级**：不能超过系统默认并发策略优先级
- **API调用频次**：激活/停用操作建议不超过10次/秒
- **调用顺序**：获取管理器 -> 设置场景（可选）-> 注册回调（可选）-> 激活会话

### 内容约束

- 禁止使用无效的并发模式或场景枚举值
- 禁止在AudioSession未激活时启动音频流（自定义策略不生效）
- 禁止忽略音频会话停用事件
- 禁止在焦点被抢占后不重新激活AudioSession就恢复播放
- 禁止在AudioSession激活状态下动态修改场景而不重新激活
- 禁止混用修改焦点策略模式和申请焦点策略模式
- 必须包含错误处理代码（返回值检查）
- 必须包含回调函数定义和注册

### 降级约束

- **获取管理器失败**：返回系统错误码，提示用户音频会话管理功能不可用，应用可继续运行但不使用该功能
- **激活失败**：检查参数和状态，使用系统默认焦点策略降级
- **焦点被抢占**：监听停用事件，根据原因（LOWER_PRIORITY/TIMEOUT）决定重新激活或释放资源
- **超时停用**：监听停用事件，可根据业务需求重新激活
- **参数验证失败（6800101）**：检查参数类型和枚举值范围
- **状态不支持（6800103）**：确认当前状态，切换到正确状态再执行操作
- **内存分配失败（6800102）**：销毁当前实例后重新创建
- **系统错误（6800301）**：重新创建业务或上报系统错误

## 调用流程和步骤

### 场景1: 使用音频会话修改焦点策略（ArkTS）

适用于：应用希望自定义焦点策略，但AudioSession不持有焦点。

**步骤1: 获取音频会话管理器并激活**
```typescript
import { audio } from '@kit.AudioKit';
import { BusinessError } from '@kit.BasicServicesKit';

let audioManager = audio.getAudioManager();
let audioSessionManager: audio.AudioSessionManager = audioManager.getSessionManager();

let strategy: audio.AudioSessionStrategy = {
  concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS
};

audioSessionManager.activateAudioSession(strategy).then(() => {
  console.info('Succeeded in activating audio session.');
  let isActivated = audioSessionManager.isAudioSessionActivated();
  console.info(`Audio session activated: ${isActivated}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to activate. Code: ${err.code}, message: ${err.message}`);
});
```

**步骤2: 监听停用事件并停用**
```typescript
audioSessionManager.on('audioSessionDeactivated', 
  (event: audio.AudioSessionDeactivatedEvent) => {
  if (event.reason === audio.AudioSessionDeactivatedReason.DEACTIVATED_LOWER_PRIORITY) {
    console.warn('Focus was taken by higher priority app');
  } else if (event.reason === audio.AudioSessionDeactivatedReason.DEACTIVATED_TIMEOUT) {
    console.warn('AudioSession timeout deactivated');
  }
});

// 业务结束后
audioSessionManager.off('audioSessionDeactivated');
audioSessionManager.deactivateAudioSession();
```

### 场景2: 使用音频会话申请焦点策略（ArkTS）

适用于：需要启动多个音频流并保证流程连续性，AudioSession持有焦点。

**步骤1: 设置场景、注册状态变更回调并激活**
```typescript
audioSessionManager.setAudioSessionScene(audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA);

let stateChangedCallback = (event: audio.AudioSessionStateChangedEvent) => {
  switch (event.stateChangeHint) {
    case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
      console.warn('System paused audio stream');
      break;
    case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
      console.info('System resumed AudioSession');
      break;
    case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
      console.error('System stopped audio stream (permanently lost focus)');
      break;
    case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_DUCK:
      console.info('System ducked volume');
      break;
    case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_UNDUCK:
      console.info('System unducked volume');
      break;
    default:
      break;
  }
};
audioSessionManager.on('audioSessionStateChanged', stateChangedCallback);

let strategy: audio.AudioSessionStrategy = {
  concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_PAUSE_OTHERS
};
audioSessionManager.activateAudioSession(strategy);
```

### 场景3: C/C++ 完整流程

**步骤1: 获取管理器、注册回调、激活**
```c
#include "ohaudio/native_audio_session_manager.h"

OH_AudioSessionManager *audioSessionManager = nullptr;
OH_AudioCommon_Result result;

// 回调函数定义
int32_t MyDeactivatedCallback(OH_AudioSession_DeactivatedEvent event) {
    switch (event.reason) {
        case DEACTIVATED_LOWER_PRIORITY:
            // 应用焦点被抢占
            break;
        case DEACTIVATED_TIMEOUT:
            // 超时停用
            break;
    }
    return 0;
}

void MyStateChangedCallback(OH_AudioSession_StateChangedEvent event) {
    switch (event.stateChangeHint) {
        case AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
            // 暂停播放
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
            // 恢复播放
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
            // 停止播放
            break;
        case AUDIO_SESSION_STATE_CHANGE_HINT_DUCK:
            // 降低音量
            break;
        default:
            break;
    }
}

// 获取管理器
result = OH_AudioManager_GetAudioSessionManager(&audioSessionManager);
if (result != AUDIOCOMMON_RESULT_SUCCESS) {
    printf("Failed to get AudioSessionManager, error: %d\n", result);
    return result;
}

// 注册回调
OH_AudioSessionManager_RegisterSessionDeactivatedCallback(audioSessionManager, MyDeactivatedCallback);
OH_AudioSessionManager_RegisterStateChangeCallback(audioSessionManager, MyStateChangedCallback);

// 设置场景（API 20+）
OH_AudioSessionManager_SetScene(audioSessionManager, AUDIO_SESSION_SCENE_MEDIA);

// 激活音频会话
OH_AudioSession_Strategy strategy = {CONCURRENCY_MIX_WITH_OTHERS};
result = OH_AudioSessionManager_ActivateAudioSession(audioSessionManager, &strategy);
if (result != AUDIOCOMMON_RESULT_SUCCESS) {
    printf("Failed to activate, error: %d\n", result);
    return result;
}

bool isActivated = OH_AudioSessionManager_IsAudioSessionActivated(audioSessionManager);
```

**步骤2: 停用并清理**
```c
// 停用音频会话
OH_AudioSessionManager_DeactivateAudioSession(audioSessionManager);

// 取消注册回调
OH_AudioSessionManager_UnregisterSessionDeactivatedCallback(audioSessionManager, MyDeactivatedCallback);
OH_AudioSessionManager_UnregisterStateChangeCallback(audioSessionManager, MyStateChangedCallback);
```

### 高级功能: 静音建议和行为参数

**ArkTS - 启用静音建议（API 23+）**
```typescript
audioSessionManager.setAudioSessionScene(audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA);
audioSessionManager.enableMuteSuggestionWhenMixWithOthers(true);

let strategy: audio.AudioSessionStrategy = {
  concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS
};
audioSessionManager.activateAudioSession(strategy);
// 在状态变更回调中处理 MUTE_SUGGESTION / UNMUTE_SUGGESTION
```

**ArkTS - 设置行为参数避免直播画面中断（API 24+）**
```typescript
audioSessionManager.setAudioSessionScene(audio.AudioSessionScene.AUDIO_SESSION_SCENE_MEDIA);
audioSessionManager.setAudioSessionBehavior(audio.AudioSessionBehaviorFlags.MUTE_WHEN_INTERRUPTED);

let strategy: audio.AudioSessionStrategy = {
  concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_PAUSE_OTHERS
};
audioSessionManager.activateAudioSession(strategy);
```

**C - 设置行为参数（API 24+）**
```c
OH_AudioSessionManager_SetScene(audioSessionManager, AUDIO_SESSION_SCENE_MEDIA);
uint32_t behavior = OH_AudioSession_BehaviorFlags::MUTE_WHEN_INTERRUPTED;
OH_AudioSessionManager_SetBehavior(audioSessionManager, behavior);
// 设置后需重新激活
OH_AudioSession_Strategy strategy = {CONCURRENCY_PAUSE_OTHERS};
OH_AudioSessionManager_ActivateAudioSession(audioSessionManager, &strategy);
```

## 错误码说明

### 通用错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | Parameter error | 检查必填参数是否提供、参数类型是否正确 |
| 6800101 | Parameter verification failed | 验证参数值是否在有效枚举范围内 |
| 6800102 | Allocate memory failed | 检查系统内存状态，销毁失效实例后重新创建 |
| 6800103 | Operation not permit at current state | 确认当前状态，切换到正确状态再执行操作 |
| 6800104 | Operation unsupported | API version 不满足，检查 setAudioSessionScene(20+)/enableMuteSuggestion(23+)/setAudioSessionBehavior(24+) |
| 6800301 | System error | 系统内部错误，重新创建业务或稍后重试 |

### C/C++ 错误码（OH_AudioCommon_Result）

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| AUDIOCOMMON_RESULT_SUCCESS (0) | 操作成功 | 无需处理 |
| AUDIOCOMMON_RESULT_ERROR_INVALID_PARAM (6800101) | 入参错误 | 检查audioSessionManager是否为nullptr，strategy/scene参数是否有效 |
| AUDIOCOMMON_RESULT_ERROR_NO_MEMORY (6800102) | 无内存 | 检查系统内存状态，释放资源后重试 |
| AUDIOCOMMON_RESULT_ERROR_ILLEGAL_STATE (6800103) | 非法状态 | 确保在激活前已完成准备工作 |
| AUDIOCOMMON_RESULT_ERROR_UNSUPPORTED (6800104) | 操作不支持 | 检查API version是否满足要求 |
| AUDIOCOMMON_RESULT_ERROR_SYSTEM (6800301) | 系统通用错误 | 检查音频服务是否正常，重启应用 |

### 音频会话停用原因

| 原因码 | 说明 | 处理建议 |
|-------|------|---------|
| DEACTIVATED_LOWER_PRIORITY (0) | 应用焦点被抢占 | 可等待焦点恢复或提示用户 |
| DEACTIVATED_TIMEOUT (1) | 应用停流后超时 | 重新激活音频会话即可 |

### 音频会话状态变更提示

| 提示码 | 说明 | 处理建议 |
|-------|------|---------|
| RESUME (0) | 音频会话恢复 | 应用可恢复播放 |
| PAUSE (1) | 音频会话暂停 | 应用需暂停播放，等待RESUME |
| STOP (2) | 音频会话停止 | 应用需停止播放，永久失去焦点 |
| TIME_OUT_STOP (3) | 超时停止 | 需用户主动触发恢复 |
| DUCK (4) | 躲避开始 | 降低音量播放（默认20%） |
| UNDUCK (5) | 躲避结束 | 恢复音量播放 |
| MUTE_SUGGESTION (6) | 静音建议 | 可选择静音或继续混音（API 23+） |
| UNMUTE_SUGGESTION (7) | 取消静音建议 | 可选择取消静音（API 23+） |

## 编译和修复问题

### 依赖声明

**ArkTS**：`@kit.AudioKit`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit` 均为系统 Kit，**无需在 `oh-package.json5` 的 `dependencies` 中声明**，直接 `import` 即可。oh-package.json5 仅声明第三方库依赖（如 `@ohos/hypium`）。

**C/C++（CMakeLists.txt）**：
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(AudioSessionExample CXX)

add_executable(${PROJECT_NAME} audio_session_example.cpp)
target_link_libraries(${PROJECT_NAME} PUBLIC libohaudio.so)
```

### 环境要求

- HarmonyOS SDK: API 12+（基础），20+（场景设置/状态监听），23+（静音建议），24+（行为参数）
- DevEco Studio: 5.0+
- 系统能力: SystemCapability.Multimedia.Audio.Core
- C/C++: CMake 3.4.1+，链接 libohaudio.so

### 常见编译问题

**问题1: 导入模块失败**
```
Error: Cannot find module '@kit.AudioKit'
```
解决：确保HarmonyOS SDK正确安装，检查项目API版本 >= 12。`@kit.*` 为系统 Kit，无需在 oh-package.json5 声明，直接 `import { audio } from '@kit.AudioKit'` 即可。

**问题2: API不存在**
```
Error: Property 'setAudioSessionScene' does not exist on type 'AudioSessionManager'
```
解决：确认API version >= 20（setAudioSessionScene/on('audioSessionStateChanged')），检查SDK版本和编译目标版本。enableMuteSuggestionWhenMixWithOthers 需 API 23+，setAudioSessionBehavior 需 API 24+。

**问题3: 类型不匹配**
```
Error: Type 'string' is not assignable to type 'AudioConcurrencyMode'
```
解决：使用 `audio.AudioConcurrencyMode` 枚举值，不使用字符串或数字。

**问题4: C/C++ 找不到头文件**
```
fatal error: 'ohaudio/native_audio_session_manager.h' file not found
```
解决：检查HarmonyOS SDK是否正确安装，确保CMake的include_directories路径正确，确认OHOS_SDK_ROOT环境变量已设置。

**问题5: C/C++ 链接失败**
```
ld: cannot find -lohaudio
```
解决：确保 `target_link_libraries` 正确配置 `libohaudio.so`，检查设备是否支持OHAudio（API 12+）。

**问题6: C/C++ 回调函数类型不匹配**
```
error: cannot convert 'int (OH_AudioSession_DeactivatedEvent)' to 'OH_AudioSession_DeactivatedCallback'
```
解决：确保回调函数签名与API定义完全一致：
- `OH_AudioSession_DeactivatedCallback`: `int32_t (*)(OH_AudioSession_DeactivatedEvent)`
- `OH_AudioSession_StateChangedCallback`: `void (*)(OH_AudioSession_StateChangedEvent)`

**问题7: 回调变量类型歧义(ArkTS)**
```
Error: Type 'void | null' is not assignable to type 'Callback<T>'
```
解决：回调变量类型应写为 `((event: audio.AudioSessionDeactivatedEvent) => void) | null`，而非 `(event) => void | null`（后者会被解析为返回 `void | null` 的函数类型）。

**问题8: off() 注销参数不一致(ArkTS)**
```
Error: Expected 1 arguments, but got 2
```
解决：`off('audioSessionDeactivated')` 不传回调参数即可注销该类型全部监听；若需注销单个监听，确保 on() 注册时保存的回调引用与 off() 传入的引用一致。推荐用不传回调形式注销全部。

**问题9: AudioSessionStrategy 字面量缺类型(ArkTS)**
```
Error: Object literal may only specify known properties
```
解决：显式声明 strategy 对象类型：`let strategy: audio.AudioSessionStrategy = { concurrencyMode: audio.AudioConcurrencyMode.CONCURRENCY_MIX_WITH_OTHERS };`，字段值必须为枚举。

**问题10: BusinessError 未导入或未转换(ArkTS)**
```
Error: Cannot find name 'BusinessError' / Property 'code' does not exist on type 'Error'
```
解决：`import { BusinessError } from '@kit.BasicServicesKit'`，catch 块中用 `const err = error as BusinessError` 转换后再取 `err.code`/`err.message`。

## ArkTS 严格模式注意事项

1. **回调变量类型**：声明为 `((event: audio.AudioSessionDeactivatedEvent) => void) | null`，避免 `(event) => void | null` 的歧义写法（被解析为返回 `void | null` 的函数）。
2. **off() 注销形式**：推荐 `off('audioSessionDeactivated')` 不传回调，注销该类型全部监听；传回调形式需保证与 on() 的引用完全一致。
3. **AudioSessionStrategy 字面量**：必须显式声明 `audio.AudioSessionStrategy` 类型，`concurrencyMode` 字段使用 `audio.AudioConcurrencyMode` 枚举值，不可用字符串/数字。
4. **非空断言守卫**：调用管理器方法前用 `ensureManager()` 懒初始化守卫 + `this.sessionManager!` 非空断言，避免 null 传参。
5. **BusinessError 转换**：`import { BusinessError } from '@kit.BasicServicesKit'`，catch 块统一 `const err = error as BusinessError` 后取 `err.code`/`err.message`。
6. **枚举值使用**：所有并发模式/场景/提示/行为参数均使用 `audio.*` 枚举常量，禁止字符串或数字字面量；switch-case 分支也用枚举常量比对。

## 编译验证

本技能已通过 ArkTS 编译验证：

- **验证环境**: API 24 (HarmonyOS 6.1.1)，DevEco CLI 1.3.5
- **检查结果**: 0 error，0 warning（2 个 .ets 文件）
- **构建结果**: `BUILD SUCCESSFUL`（22s 660ms，ArkTS 编译 11s 219ms）
- **构建产物**: `entry-default-unsigned.hap`（181.8KB，未签名；签名属环境配置，非代码问题）

## 常见问题与解决方法

### Q1: 音频会话激活成功但自定义焦点策略不生效

**原因**：AudioSession在音频流启动后才激活，导致策略不生效。

**解决方法**：
- 在音频流启动前激活AudioSession
- 使用Promise.then()确保激活成功后再启动音频流
- 检查异步接口执行的时序

### Q2: AudioSession被意外停用（焦点抢占或超时）

**原因**：焦点被更高优先级应用抢占，或长时间无音频流运行导致超时。

**解决方法**：
- 监听 `audioSessionDeactivated` 事件，根据reason判断
- DEACTIVATED_LOWER_PRIORITY：可等待焦点恢复或提示用户
- DEACTIVATED_TIMEOUT：重新激活音频会话即可
- 及时停用AudioSession避免超时

### Q3: 如何选择合适的音频并发模式

**解决方法**：
- CONCURRENCY_DEFAULT：系统默认策略，适用于一般应用
- CONCURRENCY_MIX_WITH_OTHERS：与其他音频混音，适用于游戏、背景音乐
- CONCURRENCY_DUCK_OTHERS：降低其他音频音量，适用于通知、语音播报
- CONCURRENCY_PAUSE_OTHERS：暂停其他音频，适用于重要提示、电话通话

### Q4: 多个音频流播放时焦点混乱

**原因**：混用了修改焦点策略模式和申请焦点策略模式。

**解决方法**：
- 修改焦点策略模式：AudioSession不持有焦点，各音频流独立持有
- 申请焦点策略模式：AudioSession持有焦点，先设置场景再激活
- 应用内各模块协调使用AudioSession，避免冲突

### Q5: AudioSessionScene设置不生效

**原因**：在AudioSession激活状态下修改场景。

**解决方法**：
- 在激活AudioSession前调用setAudioSessionScene
- 如果已激活，需要重新调用activateAudioSession才能生效
- 检查API version >= 20

### Q6: 直播被打断时画面中断

**原因**：默认行为是暂停播放，导致音频和画面同时暂停。

**解决方法**：
- 设置 `MUTE_WHEN_INTERRUPTED` 行为参数（API 24+）
- ArkTS: `audioSessionManager.setAudioSessionBehavior(audio.AudioSessionBehaviorFlags.MUTE_WHEN_INTERRUPTED)`
- C: `OH_AudioSessionManager_SetBehavior(audioSessionManager, MUTE_WHEN_INTERRUPTED)`
- 打断时保持静音播放而非暂停，避免画面中断
- 设置后需重新激活AudioSession

### Q7: 如何启用混音播放下的静音建议通知

**解决方法**：
- 设置并发模式为 CONCURRENCY_MIX_WITH_OTHERS
- 调用 `enableMuteSuggestionWhenMixWithOthers(true)`（ArkTS）/ `OH_AudioSessionManager_EnableMuteSuggestionWhenMixWithOthers(manager, true)`（C）
- 注册状态变更回调监听 MUTE_SUGGESTION / UNMUTE_SUGGESTION 事件
- 根据业务需求选择是否静音

### Q8: C/C++ 回调函数没有被触发

**原因**：回调未正确注册或音频会话未激活。

**解决方法**：
- 确保回调函数已正确注册（返回值为AUDIOCOMMON_RESULT_SUCCESS）
- 确保音频会话已激活（IsAudioSessionActivated返回true）
- 检查回调函数签名是否正确
- 对于状态变更回调，确保设置了场景参数（API 20+）

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "audioSessionActivated": true,
  "audioSessionScene": "AUDIO_SESSION_SCENE_MEDIA",
  "concurrencyMode": "CONCURRENCY_MIX_WITH_OTHERS",
  "isActivated": true,
  "eventsMonitored": ["audioSessionDeactivated", "audioSessionStateChanged"],
  "apiUsed": [
    "getAudioManager + getSessionManager",
    "activateAudioSession(async/await)",
    "deactivateAudioSession(async/await)",
    "isAudioSessionActivated",
    "setAudioSessionScene",
    "on('audioSessionDeactivated') / off('audioSessionDeactivated')",
    "on('audioSessionStateChanged') / off('audioSessionStateChanged')",
    "enableMuteSuggestionWhenMixWithOthers",
    "setAudioSessionBehavior(MUTE_WHEN_INTERRUPTED)"
  ],
  "apiVersion": "API 24 (基础 API 12+, 场景 API 20+, 静音建议 API 23+, 行为参数 API 24+)",
  "language": "ArkTS",
  "buildVerification": {
    "arktsCheck": "0 error",
    "build": "BUILD SUCCESSFUL",
    "artifact": "entry-default-unsigned.hap",
    "artifactSize": "181.8KB"
  }
}
```

## 参考文档

- [C/C++ API开发指南](references/api-guide-c-cpp.md)
- [C/C++ API参考说明](references/api-reference-c-cpp.md)
- [ArkTS API开发指南](references/api-guide-arkts.md)
- [音频焦点介绍](references/audio-playback-concurrency.md)
- [音频会话管理(ArkTS)](references/audio-session-management.md)
- [使用OHAudio开发音频会话功能(C/C++)](references/using-ohaudio-for-session.md)
- [AudioSessionManager API参考(ArkTS)](references/arkts-apis-audio-audiosessionmanager.md)
- [OH_AudioSessionManager结构体(C)](references/capi-ohaudio-oh-audiosessionmanager.md)
- [Audio错误码](references/errorcode-audio.md)

## 完整示例代码

### ArkTS 示例

- [修改焦点策略完整示例](assets/audio-session-modify-strategy.ets)
- [申请焦点策略完整示例](assets/audio-session-request-focus.ets)
- [监听事件处理示例](assets/audio-session-event-handler.ets)
- [完整流程Helper类](assets/audio-session-complete.ets)

### C/C++ 示例

- [C/C++ 完整示例](assets/audio_session_example.cpp)
- [CMake 配置示例](assets/CMakeLists.txt)
