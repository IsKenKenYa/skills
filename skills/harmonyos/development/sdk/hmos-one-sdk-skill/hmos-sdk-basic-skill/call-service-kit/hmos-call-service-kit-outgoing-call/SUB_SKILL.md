---
name: hmos-call-service-kit-outgoing-call
description: 应用主动发起音/视频去电通话，向Call Service Kit上报去电并管理通话全生命周期状态（拨号、接通、静音/解除静音、挂断），支持语音和视频通话类型，仅限Stage模型且需5.0.0(12)及以上版本，适用于应用内VoIP通话主动发起场景
---

# 去电场景技能

## 功能描述

本技能实现HarmonyOS应用主动发起音/视频通话（去电场景）的完整开发流程。通过Call Service Kit提供的`voipCall`模块，应用可以：

- 向系统上报去电，在屏幕左上角展示通话胶囊
- 注册并处理用户在实况窗通知上的操作（静音/解除静音、挂断）
- 上报通话状态变化（拨号中、接通、断开），驱动系统UI更新
- 上报通话中的音频事件（静音/扬声器状态变化）

去电场景与来电场景的区别在于：去电时应用在前台，不需要横幅通知，系统展示通话胶囊；来电时应用可能在后台，系统展示来电横幅。两者在静音/解除静音、挂断的处理逻辑上完全相同。

## 使用场景

### 触发词
- "去电" - 应用主动发起通话
- "发起通话" - 主动呼叫场景
- "拨打电话" - VoIP去电
- "outgoing call" - 英文触发
- "reportOutgoingCall" - API名称触发
- "通话胶囊" - 去电UI展示
- "VoIP去电" - 应用内通话主叫

### 能做
- 上报语音去电（VOIP_CALL_VOICE）和视频去电（VOIP_CALL_VIDEO）
- 注册voipCallUiEvent事件，感知用户在实况窗上的静音/解除静音、挂断操作
- 上报通话状态变化：DIALING（拨号中）→ ACTIVE（接通）→ DISCONNECTED（断开）
- 上报通话中音频事件：静音、解除静音、扬声器开关
- 指定接听后加载的应用界面Ability名称
- 配置是否显示横幅通知（showBannerForIncomingCall）

### 绝不做
- 不处理来电场景（来电请使用来电场景技能，上报reportIncomingCall而非reportOutgoingCall）
- 不直接管理通话音频流（音频流的采集/播放由应用自行管理，仅向系统上报状态）
- 不替代运营商蜂窝通话管理
- 不在非Stage模型下使用（所有接口仅支持Stage模型）
- 不在低于5.0.0(12)版本使用reportOutgoingCall（该接口起始版本为5.0.0(12)）

### 补充
- 去电场景支持Phone、Tablet设备，6.0.0(20)版本起支持Wearable，6.1.1(24)版本起支持PC/2in1
- 上报去电时voipCallState必须为VOIP_CALL_STATE_DIALING，否则返回1007200001错误码
- 去电只能有1路，来电最多允许3路，超过返回1007200003错误码
- 运营商通话存在时不能发起应用内去电，返回CELLULAR_CALL_EXISTS错误码
- 用户头像图片推荐112x112px，最大221x221px，图片大小需小于196608bit

## 调用规范和规则

### 输入约束
- callId：非空字符串，应用内通话唯一标识
- voipCallType：仅支持VOIP_CALL_VOICE(0)和VOIP_CALL_VIDEO(1)
- voipCallState（去电上报时）：必须为VOIP_CALL_STATE_DIALING(5)
- userName：非空字符串，用户昵称
- userProfile：image.PixelMap类型，推荐112x112px，最大221x221px，大小<196608bit
- abilityName：非空字符串，接听后加载的Ability名称
- showBannerForIncomingCall：可选，默认true

### 执行约束
- 必须在上报去电之前注册voipCallUiEvent事件
- 通话结束后必须调用off解除voipCallUiEvent事件订阅
- 去电状态流转：DIALING → ACTIVE → DISCONNECTED（不可跳过DIALING直接ACTIVE）
- reportCallStateChange（无callType重载）不能改变通话类型
- 去电只能有1路，不可重复上报同一路去电

### 内容约束
- 禁止在去电上报时使用非DIALING状态
- 禁止使用无效的callId（空字符串或与已上报通话不匹配的callId）
- 禁止使用无效的voipCallType（非0/1的值）
- 禁止在运营商通话存在时强制发起去电
- 禁止硬编码敏感信息（如用户真实手机号等）

### 降级约束
- reportOutgoingCall返回CELLULAR_CALL_EXISTS：提示用户先结束蜂窝通话
- reportOutgoingCall返回VOIP_CALL_EXISTS：提示用户已有进行中的VoIP通话
- reportOutgoingCall返回INVALID_CALL：检查callId等参数合法性后重试
- 服务未启动（1007200002）：提示系统服务异常，引导用户稍后重试或在线提单
- 内部错误（1007200003）：检查通话数量是否超限，引导用户在线提单

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认运行环境为Stage模型
2. 确认系统版本不低于5.0.0(12)（reportOutgoingCall起始版本）
3. 确认当前无运营商蜂窝通话进行中
4. 确认当前无其他应用内VoIP通话进行中（去电仅允许1路）
5. 准备好callId（应用内唯一）、userName、userProfile（PixelMap）、abilityName等参数

**导入依赖**：
```typescript
import { voipCall } from '@kit.CallServiceKit';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤2：注册voipCallUiEvent事件

在上报去电之前注册事件，以感知用户在实况窗上的静音/解除静音、挂断操作。

```typescript
voipCall.on('voipCallUiEvent', (data: voipCall.VoipCallUiEventInfo) => {
  hilog.info(0x0000, 'CallDemo', `voipCallUiEvent. callId: ${data.callId}, event: ${data.voipCallUiEvent}`);
  switch (data.voipCallUiEvent) {
    case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_MUTED:
      voipCall.reportCallAudioEventChange(data.callId, voipCall.CallAudioEvent.AUDIO_EVENT_MUTED);
      break;
    case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_UNMUTED:
      voipCall.reportCallAudioEventChange(data.callId, voipCall.CallAudioEvent.AUDIO_EVENT_UNMUTED);
      break;
    case voipCall.VoipCallUiEvent.VOIP_CALL_EVENT_HANGUP:
      voipCall.reportCallStateChange(data.callId, voipCall.VoipCallState.VOIP_CALL_STATE_DISCONNECTED);
      break;
    default:
      break;
  }
});
```

**判定条件**：注册成功后进入步骤3；注册失败则检查错误码并降级处理。

### 步骤3：上报去电

应用内部建立通话连接后，构建VoipCallAttribute并调用reportOutgoingCall。系统会在屏幕左上角展示通话胶囊。

```typescript
let voipCallAttribute: voipCall.VoipCallAttribute = {
  callId: 'callId123',
  voipCallType: voipCall.VoipCallType.VOIP_CALL_VOICE,
  userName: 'Jack',
  userProfile: image.createPixelMapSync(new ArrayBuffer(100), { size: { width: 112, height: 112 } }),
  abilityName: 'VoipCallAbility',
  voipCallState: voipCall.VoipCallState.VOIP_CALL_STATE_DIALING,
  showBannerForIncomingCall: true
};

voipCall.reportOutgoingCall(voipCallAttribute).then(errorReason => {
  if (errorReason == voipCall.ErrorReason.ERROR_NONE) {
    hilog.info(0x0000, 'CallDemo', 'Succeeded in reporting the outgoing call');
  } else {
    hilog.error(0x0000, 'CallDemo', 'Failed to report the outgoing call: %{public}d', errorReason);
  }
});
```

**判定条件**：errorReason为ERROR_NONE则去电成功，进入步骤4；否则根据错误码降级处理。

> **关键约束**：voipCallState必须为VOIP_CALL_STATE_DIALING，否则返回1007200001错误码。

### 步骤4：上报通话接通

对端接听后，上报VOIP_CALL_STATE_ACTIVE状态。系统会更新通话胶囊，开始展示通话计时。

```typescript
let answeredCallId = 'callId123';
voipCall.reportCallStateChange(answeredCallId, voipCall.VoipCallState.VOIP_CALL_STATE_ACTIVE);
```

### 步骤5：处理通话中事件（静音/挂断）

通话中的静音、解除静音、挂断事件处理逻辑与来电场景相同，详见[来电场景：静音与解除静音](references/incoming-calls-guide.md)和[来电场景：用户点击挂断](references/incoming-calls-guide.md)。

已在步骤2的voipCallUiEvent回调中处理这些事件。

### 步骤6：通话结束，解除事件订阅

通话结束后，解除voipCallUiEvent事件订阅。

```typescript
voipCall.off('voipCallUiEvent');
```

**终止条件**：通话状态已上报DISCONNECTED，事件订阅已解除，流程结束。

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数类型或数量不匹配 | 检查参数类型和数量是否符合接口定义 |
| 1007200001 | 参数无效 | 检查：1)必填参数是否传递 2)去电状态是否为DIALING 3)通话类型是否合法 4)callId是否匹配 5)是否重复上报 |
| 1007200002 | 服务未启动 | Call Service Kit服务启动失败，通过在线提单提交问题 |
| 1007200003 | 内部错误 | 检查：1)通话数量是否超限（去电仅1路）2)是否与运营商通话冲突。通过在线提单提交问题 |
| 1007200999 | 未知错误 | 通过在线提单提交问题 |

### ErrorReason枚举值（reportOutgoingCall返回值）

| ErrorReason | 值 | 说明 | 处理建议 |
|------------|---|------|---------|
| ERROR_NONE | 0 | 无错误 | 去电成功，继续后续流程 |
| CELLULAR_CALL_EXISTS | 1 | 已存在蜂窝通话 | 提示用户先结束蜂窝通话 |
| VOIP_CALL_EXISTS | 2 | 已存在其他应用内通话 | 提示用户已有VoIP通话进行中 |
| INVALID_CALL | 3 | 通话无效 | 检查callId等参数合法性 |
| USER_ANSWER_CELLULAR_FIRST | 4 | 用户选择接听蜂窝 | 结束当前去电流程 |

详细错误码说明参见[ArkTS API错误码](references/call-error-code.md)。

## 编译和修复问题

### 依赖声明
本技能依赖以下HarmonyOS系统Kit，无需额外安装npm包：
- `@kit.CallServiceKit` - voipCall模块
- `@kit.ImageKit` - image.PixelMap（用户头像）
- `@kit.PerformanceAnalysisKit` - hilog日志
- `@kit.AbilityKit` - UIAbility（Ability基类）
- `@kit.ArkUI` - window（窗口管理）
- `@kit.BasicServicesKit` - BusinessError（错误类型）

在`oh-package.json5`中声明依赖：
```json5
{
  "dependencies": {}
}
```
> 以上Kit均为系统内置，无需在dependencies中声明。

### 环境要求
- HarmonyOS API版本：不低于5.0.0(12)（reportOutgoingCall起始版本）
- 模型约束：仅Stage模型
- 设备类型：Phone、Tablet（6.0.0(20)起支持Wearable，6.1.1(24)起支持PC/2in1）
- 系统能力：SystemCapability.Telephony.VoipCallManager

### 常见编译问题

**问题1：无法找到voipCall模块**
```
Error: Cannot find module '@kit.CallServiceKit'
```
**解决方法**：确认项目SDK版本不低于5.0.0(12)，在`build-profile.json5`中配置正确的compatibleSdkVersion。

**问题2：VOIP_CALL_STATE_DIALING未定义**
```
Error: Property 'VOIP_CALL_STATE_DIALING' does not exist on type 'VoipCallState'
```
**解决方法**：VOIP_CALL_STATE_DIALING起始版本为5.0.0(12)，确认SDK版本符合要求。

**问题3：reportOutgoingCall接口不存在**
```
Error: Property 'reportOutgoingCall' does not exist on type 'voipCall'
```
**解决方法**：reportOutgoingCall起始版本为5.0.0(12)，升级SDK版本。

**问题4：Stage模型约束报错**
```
Error: This interface can only be used in Stage model.
```
**解决方法**：确认项目使用Stage模型（非FA模型），在`module.json5`中配置为Stage模型。

## 常见问题与解决方法

### Q1：上报去电后返回1007200001错误码
**原因**：参数无效，最常见的是voipCallState不是VOIP_CALL_STATE_DIALING。
**解决方法**：
- 确认voipCallAttribute.voipCallState设置为voipCall.VoipCallState.VOIP_CALL_STATE_DIALING
- 检查callId是否非空且唯一
- 检查voipCallType是否为VOIP_CALL_VOICE或VOIP_CALL_VIDEO
- 确认没有对同一路通话重复上报去电

### Q2：上报去电返回CELLULAR_CALL_EXISTS
**原因**：当前已存在运营商蜂窝通话。
**解决方法**：
- 提示用户先结束蜂窝通话
- 如需在运营商通话中发起VoIP主叫，可设置`isDialingAllowedDuringCarrierCall: true`（需6.0.2(22)及以上版本）

### Q3：用户在实况窗点击静音但系统UI未更新
**原因**：应用收到VOIP_CALL_EVENT_MUTED事件后未调用reportCallAudioEventChange上报音频状态。
**解决方法**：
- 在voipCallUiEvent回调中处理VOIP_CALL_EVENT_MUTED事件
- 调用voipCall.reportCallAudioEventChange(callId, voipCall.CallAudioEvent.AUDIO_EVENT_MUTED)上报

### Q4：通话胶囊不显示或状态不更新
**原因**：可能未正确上报通话状态变化。
**解决方法**：
- 确认reportOutgoingCall返回ERROR_NONE
- 对端接听后及时调用reportCallStateChange上报VOIP_CALL_STATE_ACTIVE
- 通话结束时调用reportCallStateChange上报VOIP_CALL_STATE_DISCONNECTED

### Q5：通话结束后再次发起去电失败
**原因**：上一次通话的事件订阅未解除，或通话状态未正确上报为DISCONNECTED。
**解决方法**：
- 通话结束后调用voipCall.off('voipCallUiEvent')解除订阅
- 确认已上报VOIP_CALL_STATE_DISCONNECTED状态

### Q6：用户头像显示异常
**原因**：PixelMap图片大小不符合要求。
**解决方法**：
- 推荐图片大小112x112px
- 最大不超过221x221px
- 通过getPixelBytesNumber获取的图片大小需小于196608bit

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "callId": "应用内通话唯一ID",
  "callType": "VOIP_CALL_VOICE | VOIP_CALL_VIDEO",
  "voipCallState": "VOIP_CALL_STATE_DIALING → VOIP_CALL_STATE_ACTIVE → VOIP_CALL_STATE_DISCONNECTED",
  "errorReason": "ERROR_NONE",
  "apiUsed": [
    "voipCall.on('voipCallUiEvent')",
    "voipCall.reportOutgoingCall",
    "voipCall.reportCallStateChange",
    "voipCall.reportCallAudioEventChange",
    "voipCall.off('voipCallUiEvent')"
  ]
}
```

## 参考文档

- [去电场景开发指南](references/outgoing-calls-guide.md) - 原始API开发指南
- [voipCall API参考说明](references/voipcall-api-reference.md) - voipCall模块完整API参考
- [ArkTS API错误码](references/call-error-code.md) - Call Service Kit错误码说明
- [来电场景开发指南](references/incoming-calls-guide.md) - 来电场景（去电场景静音/挂断逻辑复用）

## 完整示例代码

- [ArkTS去电场景完整示例](assets/outgoing_call_example.ets) - 包含事件注册、去电上报、状态管理、静音/挂断处理、事件解除的完整UIAbility示例
- [模块配置示例](assets/module.json5) - module.json5配置示例，包含OutgoingCallAbility声明
