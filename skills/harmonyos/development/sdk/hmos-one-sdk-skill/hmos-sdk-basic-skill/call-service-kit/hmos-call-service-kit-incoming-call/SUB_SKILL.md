---
name: hmos-call-service-kit-incoming-call
description: 上报应用内音/视频来电并管理来电接听/拒接/挂断/静音全流程状态，支持系统横幅通知展示与用户操作事件回调，适用于VoIP通话应用接收来电场景，仅支持Stage模型，起始版本4.1.0(11)，支持Phone/Tablet/Wearable/PC/2in1设备
---

# 来电场景技能

## 功能描述

本技能提供 HarmonyOS Call Service Kit 的来电场景完整开发能力。应用通过 `voipCall` 模块向系统上报来电信息（`VoipCallAttribute`），系统展示来电横幅通知；应用订阅 `voipCallUiEvent` 事件感知用户在横幅上的接听、拒接、挂断、静音/解除静音操作，并通过上报通话状态变化（`reportCallStateChange`）和音频事件（`reportCallAudioEventChange`）驱动横幅样式更新。

支持语音来电与视频来电两种类型，视频来电可通过 `isVoiceAnswerSupported` 控制是否允许语音接听。接听流程支持"两次状态上报"（推荐，ANSWERED → ACTIVE）与"一次状态上报"两种模式。

### 接口清单

| 接口名 | 描述 | 起始版本 |
| --- | --- | --- |
| on(type: 'voipCallUiEvent', callback: Callback\<VoipCallUiEventInfo\>): void | 订阅 voipCallUiEvent 事件 | 4.1.0(11) |
| off(type: 'voipCallUiEvent', callback?: Callback\<VoipCallUiEventInfo\>): void | 取消订阅 voipCallUiEvent 事件 | 4.1.0(11) |
| reportIncomingCall(voipCallAttribute: VoipCallAttribute): Promise\<ErrorReason\> | 上报来电 | 4.1.0(11) |
| reportCallAudioEventChange(callId: string, callAudioEvent: CallAudioEvent): Promise\<void\> | 上报音频事件（静音/解除静音/扬声器） | 5.0.0(12) |
| reportCallStateChange(callId: string, callState: VoipCallState): Promise\<void\> | 上报通话状态改变（不改变通话类型） | 4.1.0(11) |
| reportCallStateChange(callId: string, callState: VoipCallState, callType: VoipCallType): Promise\<void\> | 上报通话状态改变并指定通话类型（用于升降级） | 5.0.0(12) |
| reportIncomingCallError(callId: string, voipCallFailureCause: VoipCallFailureCause): Promise\<void\> | 上报来电消息建立失败原因（降级） | 4.1.0(11) |

## 使用场景

### 触发词
- "来电" / "incoming call" / "上报来电" / "report incoming call"
- "VoIP来电" / "应用内通话来电" / "voipCall"
- "通话横幅" / "来电横幅通知" / "call banner"
- "接听来电" / "拒接来电" / "挂断通话" / "静音通话"
- "来电场景" / "Call Service Kit 来电"

### 能做
- 上报语音/视频来电信息，触发系统来电横幅通知
- 订阅与取消订阅 `voipCallUiEvent` 事件，感知用户在横幅上的操作
- 上报通话状态变化：RINGING → ANSWERED → ACTIVE / DISCONNECTED
- 上报音频事件：静音（AUDIO_EVENT_MUTED）/解除静音（AUDIO_EVENT_UNMUTED）/扬声器开关
- 处理接听流程：支持"两次状态上报"（推荐）与"一次状态上报"两种模式
- 视频来电配置是否允许语音接听（`isVoiceAnswerSupported`）
- 来电上报失败时调用 `reportIncomingCallError` 进行降级通知

### 绝不做
- 不处理去电场景（去电使用 `voipCall.reportOutgoingCall`，需设置 `voipCallState` 为 `VOIP_CALL_STATE_DIALING`）
- 不在 FA 模型下使用（所有接口仅支持 Stage 模型）
- 不处理蜂窝通话（蜂窝通话由系统通话应用管理）
- 不替代应用内通话连接建立（本技能仅负责与 Call Service Kit 的状态同步）
- 不伪造或推测未在 API 参考文档中定义的接口或参数

### 补充
- 设备支持：Phone、Tablet 从 4.1.0(11) 起支持；Wearable 从 6.0.0(20) 起支持；PC/2in1 从 6.1.1(24) 起支持
- 系统能力：SystemCapability.Telephony.VoipCallManager
- 必须在上报来电之前注册 `voipCallUiEvent` 事件
- 来电最多允许 3 路并发，去电只能有 1 路

## 调用规范和规则

### 输入约束
- callId：应用内通话唯一 ID，非空字符串，需通过校验
- userProfile（头像图片）：最大 221×221px，推荐 112×112px，通过 `getPixelBytesNumber` 获取的图片大小须小于 196608 bit
- userName：用户昵称字符串
- abilityName：接听后需加载的应用界面 ability 名称，须为真实存在的 Ability
- voipCallType：仅支持 `VOIP_CALL_VOICE`(0) 和 `VOIP_CALL_VIDEO`(1)
- voipCallState：来电场景须为 `VOIP_CALL_STATE_RINGING`(1)
- showBannerForIncomingCall：可选，默认 true
- isVoiceAnswerSupported：可选，默认 true（仅视频通话有意义）
- 来电并发数：最多 3 路

### 执行约束
- 注册 `voipCallUiEvent` 事件须在上报来电之前完成
- 通话结束后须调用 `off` 取消订阅事件
- 状态上报须遵循状态机：RINGING → ANSWERED → ACTIVE → DISCONNECTED
- 两次状态上报模式：先报 ANSWERED，应用内接听完成后再报 ACTIVE
- API 调用为异步 Promise，须使用 await 或 .then 处理返回值
- 单次来电流程最大耗时建议不超过 30 秒（应用内通话连接建立时间）

### 内容约束
- 禁止使用未在 [API参考说明](references/voipCall-api-reference.md) 中定义的接口或枚举值
- 禁止硬编码敏感信息（如用户手机号、token 等）
- 禁止使用 eval、exec 等高危函数
- 禁止在回调中执行阻塞操作（如同步网络请求）
- 禁止伪造 callId 或重复上报同一路来电

### 降级约束
- 来电上报失败（`errorReason != ERROR_NONE`）：根据错误码处理，调用 `reportIncomingCallError` 通知失败原因
- 头像加载失败：使用 `createPixelMapSync` 创建占位头像，不阻塞来电上报
- 服务未启动（1007200002）：提示用户稍后重试，记录日志
- 参数无效（401/1007200001）：校验参数后重新上报
- 通话数量超限（1007200003）：提示用户先结束现有通话

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用使用 Stage 模型（`UIAbility` / `AbilityConstant`）
2. 确认设备支持：Phone/Tablet/Wearable/PC/2in1
3. 确认系统能力 `SystemCapability.Telephony.VoipCallManager` 可用
4. 准备通话信息：callId、userName、voipCallType、userProfile（头像 PixelMap）

**导入依赖**：
```typescript
import { voipCall } from '@kit.CallServiceKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 步骤2：注册 voipCallUiEvent 事件

在上报来电之前注册事件，感知用户在横幅上的接听/拒接/挂断/静音操作。

```typescript
voipCall.on('voipCallUiEvent', (data: voipCall.VoipCallUiEventInfo) => {
  hilog.info(0x0000, 'CallDemo', `callId: ${data.callId}, event: ${data.voipCallUiEvent}`);
});
```

### 步骤3：上报来电

构造 `VoipCallAttribute` 并调用 `reportIncomingCall`。若应用在后台，系统会展示来电横幅。

```typescript
let voipCallAttribute: voipCall.VoipCallAttribute = {
  callId: 'callId123',
  voipCallType: voipCall.VoipCallType.VOIP_CALL_VOICE,
  userName: 'Callman',
  userProfile: image.createPixelMapSync(new ArrayBuffer(100), { size: { width: 90, height: 90 } }),
  abilityName: 'VoipCallAbility',
  voipCallState: voipCall.VoipCallState.VOIP_CALL_STATE_RINGING,
  showBannerForIncomingCall: true
};
voipCall.reportIncomingCall(voipCallAttribute).then(errorReason => {
  if (errorReason == voipCall.ErrorReason.ERROR_NONE) {
    hilog.info(0x0000, 'CallDemo', 'Succeeded in reporting the incoming call');
  } else {
    hilog.error(0x0000, 'CallDemo', 'Failed to report: %{public}d', errorReason);
  }
});
```

视频通话可通过 `isVoiceAnswerSupported` 指定是否允许语音接听（设为 false 时横幅不显示语音接听按钮）。

### 步骤4：处理接听/拒接

**接听（两次状态上报，推荐）**：
```typescript
voipCall.on('voipCallUiEvent', callback => {
  if (callback?.voipCallUiEvent == voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_VOICE_ANSWER) {
    voipCall.reportCallStateChange(callback.callId, voipCall.VoipCallState.VOIP_CALL_STATE_ANSWERED);
    // ...应用内完成接听
    voipCall.reportCallStateChange(callback.callId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE);
  }
});
```

**拒接**：
```typescript
voipCall.on('voipCallUiEvent', callback => {
  if (callback?.voipCallUiEvent == voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_REJECT) {
    // ...应用内完成拒接
    voipCall.reportCallStateChange(callback.callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
  }
});
```

### 步骤5：处理静音/解除静音

```typescript
voipCall.on('voipCallUiEvent', callback => {
  if (callback?.voipCallUiEvent == voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTED) {
    voipCall.reportCallAudioEventChange(callback.callId, voipCall.CallAudioEvent.AUDIO_EVENT_MUTED);
  } else if (callback?.voipCallUiEvent == voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_UNMUTED) {
    voipCall.reportCallAudioEventChange(callback.callId, voipCall.CallAudioEvent.AUDIO_EVENT_UNMUTED);
  }
});
```

### 步骤6：处理挂断

```typescript
voipCall.on('voipCallUiEvent', callback => {
  if (callback?.voipCallUiEvent == voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_HANGUP) {
    // ...应用内完成挂断
    voipCall.reportCallStateChange(callback.callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
  }
});
```

### 步骤7：通话结束后取消订阅

```typescript
voipCall.off('voipCallUiEvent', callback => {
  hilog.info(0x0000, 'CallDemo', `Unregistered, callId: ${callback.callId}`);
});
```

### 步骤8：错误处理与降级

```typescript
try {
  const errorReason = await voipCall.reportIncomingCall(voipCallAttribute);
  if (errorReason !== voipCall.ErrorReason.ERROR_NONE) {
    switch (errorReason) {
      case voipCall.ErrorReason.CELLULAR_CALL_EXISTS:
        hilog.warn(0x0000, 'CallDemo', 'Cellular call exists.');
        break;
      case voipCall.ErrorReason.VOIP_CALL_EXISTS:
        hilog.warn(0x0000, 'CallDemo', 'Another voip call exists.');
        break;
      default:
        await voipCall.reportIncomingCallError(callId, voipCall.VoipCallFailureCause.CONNECTION_FAILED);
    }
  }
} catch (err) {
  const e: BusinessError = err as BusinessError;
  hilog.error(0x0000, 'CallDemo', 'Exception: %{public}d %{public}s', e.code, e.message);
}
```

## 错误码说明

### ErrorReason 枚举（reportIncomingCall 返回值）

| 错误码 | 名称 | 说明 | 解决方法 |
|-------|------|---------|---------|
| 0 | ERROR_NONE | 无错误 | 来电上报成功 |
| 1 | CELLULAR_CALL_EXISTS | 当前已存在蜂窝通话 | 提示用户先结束蜂窝通话 |
| 2 | VOIP_CALL_EXISTS | 当前已存在其他应用内通话 | 提示用户先结束现有 VoIP 通话 |
| 3 | INVALID_CALL | 通话无效（callId 未通过校验等） | 检查 callId 是否唯一非空 |
| 4 | USER_ANSWER_CELLULAR_FIRST | 用户选择接听蜂窝 | 无需处理，用户已选择蜂窝 |

### 系统错误码

| 错误码ID | 错误信息 | 说明 | 解决方法 |
|---------|---------|------|---------|
| 401 | Parameter error | 参数类型/数量不匹配 | 检查参数类型与必填项 |
| 1007200001 | Invalid parameter value | 参数无效 | 检查 callId 唯一性、通话状态/类型正确性、避免重复上报 |
| 1007200002 | Operation failed. Cannot connect to service | Call Service Kit 未启动 | 通过在线提单反馈 |
| 1007200003 | System internal error | 内部错误（通话超限/运营商冲突） | 检查并发通话数（来电≤3路），避免与运营商通话冲突 |
| 1007200999 | Unknown error code | 未知错误 | 通过在线提单反馈 |

详见 [ArkTS API错误码](references/arkts-api-error-code.md)。

## 编译和修复问题

### 依赖声明

在 `oh-package.json5` 中声明依赖（Call Service Kit 为系统 Kit，无需额外 ohpm 依赖）：
```json
{
  "dependencies": {}
}
```

所需导入的 Kit 均为系统内置：
- `@kit.CallServiceKit` — voipCall 模块
- `@kit.ImageKit` — image.PixelMap（用户头像）
- `@kit.PerformanceAnalysisKit` — hilog 日志
- `@kit.AbilityKit` — UIAbility（Stage 模型）
- `@kit.LocalizationKit` — resourceManager（读取头像资源）
- `@kit.BasicServicesKit` — BusinessError

### 环境要求
- HarmonyOS SDK：≥ 4.1.0(11)（基础接口）；静音/扬声器/ANSWERED 状态需 ≥ 5.0.0(12)
- 设备类型：Phone / Tablet（4.1.0+）；Wearable（6.0.0(20)+）；PC/2in1（6.1.1(24)+）
- 模型约束：仅 Stage 模型

### 常见编译问题

**问题1：Cannot find module '@kit.CallServiceKit'**
```
Error: Cannot find name 'voipCall'
```
**解决方法**：确认 SDK 版本 ≥ 4.1.0(11)，在 `import { voipCall } from '@kit.CallServiceKit'` 中正确导入。

**问题2：API version mismatch**
```
Error: reportCallAudioEventChange is not available in current API version
```
**解决方法**：`reportCallAudioEventChange` 和 `CallAudioEvent` 起始版本为 5.0.0(12)，确认 `compileSdkVersion` ≥ 12。

**问题3：Stage model only**
```
Error: This interface can only be used in Stage model.
```
**解决方法**：确认 Ability 继承 `UIAbility` 而非 `Ability`（FA 模型），module.json5 中 `"type": "entry"`。

## 常见问题与解决方法

### Q1：上报来电后横幅未显示
**原因**：`showBannerForIncomingCall` 设为 false，或应用在前台且未配置横幅权限。
**解决方法**：
- 确认 `showBannerForIncomingCall` 未设为 false（默认 true）
- 确认 `abilityName` 指向真实存在的 Ability
- 确认 `errorReason` 返回 `ERROR_NONE`

### Q2：用户点击接听后横幅长时间无变化
**原因**：采用"一次状态上报"模式，应用内接听耗时较长导致横幅停留。
**解决方法**：
- 改用"两次状态上报"：接听回调后立即上报 `VOIP_CALL_STATE_ANSWERED`，应用内接听完成后再报 `VOIP_CALL_STATE_ACTIVE`

### Q3：reportCallStateChange 报 1007200001
**原因**：传入的 callId 在已有通话中查不到，或通话状态不符合状态机。
**解决方法**：
- 确认 callId 与 `reportIncomingCall` 时一致
- 确认状态上报顺序正确（不能从 RINGING 直接跳到 DISCONNECTED 之外的非法跳转）

### Q4：视频来电语音接听后通话类型未更新
**原因**：使用了两参数的 `reportCallStateChange`，未指定 callType。
**解决方法**：
- 视频来电语音接听、通话中升降级须调用三参数版本：`reportCallStateChange(callId, state, callType)`

### Q5：来电上报失败如何降级
**原因**：网络异常或服务未就绪导致 `errorReason != ERROR_NONE`。
**解决方法**：
- 调用 `voipCall.reportIncomingCallError(callId, voipCall.VoipCallFailureCause.CONNECTION_FAILED)` 通知系统来电建立失败

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "scenario": "incoming-call",
  "callId": "callId123",
  "voipCallType": "VOIP_CALL_VOICE",
  "voipCallState": "VOIP_CALL_STATE_RINGING",
  "bannerShown": true,
  "apiUsed": [
    "voipCall.on",
    "voipCall.reportIncomingCall",
    "voipCall.reportCallStateChange",
    "voipCall.reportCallAudioEventChange",
    "voipCall.off"
  ]
}
```

## 参考文档

- [来电场景开发指南](references/incoming-calls-guide.md) — 原始 API 开发指南，含业务流程图与开发步骤
- [voipCall API参考说明](references/voipCall-api-reference.md) — voipCall 模块完整接口定义、枚举与类型说明
- [ArkTS API错误码](references/arkts-api-error-code.md) — Call Service Kit 错误码详细说明

## 完整示例代码

- [VoipCallAbility.ets](assets/VoipCallAbility.ets) — 完整来电场景 Ability 实现，涵盖注册事件、上报来电、接听/拒接/挂断/静音全流程与错误降级
- [module.json5](assets/module.json5) — 模块配置示例，含 Ability 声明与设备类型
