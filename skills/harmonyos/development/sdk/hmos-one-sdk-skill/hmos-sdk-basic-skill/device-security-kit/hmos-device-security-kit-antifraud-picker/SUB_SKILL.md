---
name: hmos-device-security-kit-antifraud-picker
description: 拉起反诈选择器获取用户选择的诈骗消息、诈骗通话记录和诈骗应用信息,仅支持手机和平板设备,仅限反诈类应用使用,需通过ACL申请受限权限,适用于反诈举报和诈骗数据分析场景
---

# Device Security Kit 反诈选择器技能

## 功能描述

本技能提供 Device Security Kit 的反诈选择器能力,通过拉起系统选择器界面让用户主动选择可疑的诈骗数据,应用获取用户选择的结果用于反诈业务处理。涵盖三个子功能:

- **获取诈骗消息** (`selectFraudMessage`):拉起诈骗消息选择器,获取用户选择的短信/彩信详情
- **获取诈骗通话记录** (`selectFraudCallLog`):拉起诈骗通话记录选择器,获取用户选择的通话记录详情
- **获取诈骗应用** (`selectFraudApp`):拉起诈骗应用选择器,获取用户选择的应用元数据

三个接口均采用用户主动选择模式,不支持后台静默获取,确保用户隐私可控。所有接口均为异步 Promise 调用。

## 适用范围与使用限制

**适用范围**:
- 设备类型:仅支持手机(phone)、平板(tablet)设备
- 应用类型:仅限反诈类应用使用
- 系统能力:SystemCapability.Security.Antifraud

**API 版本要求**:
- `selectFraudMessage` / `selectFraudCallLog`:5.0.3(15) 及以上
- `selectFraudApp`:5.1.1(19) 及以上

**权限要求**:

| 接口 | 所需权限 | 权限类型 |
|------|---------|---------|
| selectFraudMessage | ohos.permission.USE_FRAUD_MESSAGES_PICKER | 受限权限(ACL) |
| selectFraudCallLog | ohos.permission.USE_FRAUD_CALL_LOG_PICKER | 受限权限(ACL) |
| selectFraudApp | ohos.permission.USE_FRAUD_APP_PICKER | 受限权限(ACL) |

**使用限制**:
- 三项权限均为受限权限,只允许清单内应用申请,需通过 AGC 审核并使用 ACL 方式申请
- 开发者需向用户说明数据使用的目的、方式和范围
- 仅支持异步 Promise 调用,必须在 UI Ability 上下文中调用
- 同一时间只能有一个选择器实例运行
- 用户取消选择时返回空列表,不抛出异常

## 触发词

- "获取诈骗消息" / "选择诈骗消息" / "举报诈骗短信"
- "获取诈骗通话记录" / "拉起诈骗通话选择器" / "举报诈骗通话"
- "获取诈骗应用" / "选择诈骗应用" / "举报诈骗应用"
- "反诈选择器" / "antifraudPicker"

## 能做与绝不做

**能做**:
- 拉起系统选择器 UI 供用户主动选择诈骗数据
- 获取用户选择的多条数据详情(最多50条)
- 支持设置最大可选项数(取值范围1-50)
- 异步返回选择结果,处理用户取消操作
- 提供完整的错误处理和异常降级方案

**绝不做**:
- 不在非反诈类应用中使用
- 不绕过用户选择器直接获取数据
- 不后台静默获取数据列表
- 不修改或删除原始数据
- 不在权限不足时强行调用 API
- 不将获取的数据用于非反诈业务

## 子功能一:获取诈骗消息 (selectFraudMessage)

### 接口签名

```typescript
selectFraudMessage(
  context: common.Context,
  options?: AntifraudMessageOptions
): Promise<AntifraudMessageResult>
```

### 核心步骤

1. **权限准备**:在 module.json5 声明 `ohos.permission.USE_FRAUD_MESSAGES_PICKER`,通过 ACL 申请权限证书
2. **导入模块**:`import { antifraudPicker } from '@kit.DeviceSecurityKit'`
3. **准备参数**:设置 `maxSelectNumber`(1-50,默认50)
4. **调用接口**:在 UI Ability 上下文中异步调用 `selectFraudMessage`
5. **处理结果**:遍历 `messageInfo` 数组,区分短信('0')和彩信('1'),彩信需处理 `mmsAttachments` 附件

### 代码示例

```typescript
import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "AntifraudPickerDemo";
const DOMAIN = 0x0000;

async function selectFraudMessages(context: common.Context, maxSelectNumber: number = 5): Promise<void> {
  try {
    hilog.info(DOMAIN, TAG, 'SelectFraudMessage begin, max=%{public}d', maxSelectNumber);
    let options: antifraudPicker.AntifraudMessageOptions = { maxSelectNumber };
    const result: antifraudPicker.AntifraudMessageResult =
      await antifraudPicker.selectFraudMessage(context, options);

    if (result && result.messageInfo && result.messageInfo.length > 0) {
      hilog.info(DOMAIN, TAG, 'Selected %{public}d messages', result.messageInfo.length);
      for (let message of result.messageInfo) {
        hilog.info(DOMAIN, TAG, 'sender=%{public}s, type=%{public}s',
          message.senderNumber, message.messageType);
        if (message.messageType === '1' && message.mmsAttachments) {
          for (let attachment of message.mmsAttachments) {
            hilog.info(DOMAIN, TAG, 'attachment type=%{public}d, uri=%{public}s',
              attachment.attachmentType, attachment.uri);
          }
        }
      }
    } else {
      hilog.info(DOMAIN, TAG, 'No messages selected.');
    }
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, 'SelectFraudMessage failed: %{public}d %{public}s', e.code, e.message);
    handleSelectError(e);
  }
}

function handleSelectError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      hilog.error(DOMAIN, TAG, '权限不足,请申请 USE_FRAUD_MESSAGES_PICKER');
      break;
    case 401:
      hilog.error(DOMAIN, TAG, '参数错误,请检查 context 和 maxSelectNumber');
      break;
    case 1017100001:
      hilog.error(DOMAIN, TAG, '未知错误,请稍后重试');
      break;
    case 1017100002:
      hilog.error(DOMAIN, TAG, '设备不支持,仅支持手机和平板');
      break;
    default:
      hilog.error(DOMAIN, TAG, '未处理错误: %{public}d', error.code);
  }
}
```

## 子功能二:获取诈骗通话记录 (selectFraudCallLog)

### 接口签名

```typescript
selectFraudCallLog(
  context: common.Context,
  options?: AntifraudCallLogOptions
): Promise<AntifraudCallLogResult>
```

### 核心步骤

1. **权限准备**:声明 `ohos.permission.USE_FRAUD_CALL_LOG_PICKER`,通过 ACL 申请
2. **导入模块**:同上
3. **准备参数**:设置 `maxSelectNumber`(1-50,默认50)
4. **调用接口**:异步调用 `selectFraudCallLog`
5. **处理结果**:遍历 `callLogInfo` 数组,提取号码、时间、时长、类型等信息

### 代码示例

```typescript
import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "FraudCallLogSelector";
const DOMAIN = 0xFF00;

async function selectFraudCallLog(
  context: common.Context,
  maxSelectNumber: number = 5
): Promise<antifraudPicker.AntifraudCallLogResult | null> {
  try {
    if (maxSelectNumber < 1 || maxSelectNumber > 50) {
      hilog.error(DOMAIN, TAG, 'Invalid maxSelectNumber: %{public}d', maxSelectNumber);
      return null;
    }
    let options: antifraudPicker.AntifraudCallLogOptions = { maxSelectNumber };
    hilog.info(DOMAIN, TAG, 'Starting selector, max=%{public}d', maxSelectNumber);
    const result: antifraudPicker.AntifraudCallLogResult =
      await antifraudPicker.selectFraudCallLog(context, options);

    if (result && result.callLogInfo && result.callLogInfo.length > 0) {
      hilog.info(DOMAIN, TAG, 'Selected %{public}d call logs', result.callLogInfo.length);
      result.callLogInfo.forEach((log, index) => {
        hilog.info(DOMAIN, TAG,
          'Log %{public}d: number=%{public}s, time=%{public}d, duration=%{public}d, type=%{public}d',
          index + 1, log.callerNumber, log.receivingTime,
          log.callDuration, log.callLogType);
      });
      return result;
    } else {
      hilog.info(DOMAIN, TAG, 'User canceled or no logs selected');
      return null;
    }
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, 'Failed: code=%{public}d, msg=%{public}s', e.code, e.message);
    return null;
  }
}
```

## 子功能三:获取诈骗应用 (selectFraudApp)

### 接口签名

```typescript
selectFraudApp(
  context: common.Context,
  options?: AntifraudAppOptions
): Promise<AntifraudAppResult>
```

### 核心步骤

1. **权限准备**:声明 `ohos.permission.USE_FRAUD_APP_PICKER`,通过 ACL 申请
2. **确认 API 版本**:需 5.1.1(19) 及以上
3. **导入模块**:同上
4. **准备参数**:设置 `maxSelectNumber`(1-50,默认50)
5. **调用接口**:异步调用 `selectFraudApp`
6. **处理结果**:遍历 `appInfo` 数组,提取应用名称、包名、版本、安装时间、安装来源等

### 代码示例

```typescript
import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "AntifraudPicker";
const DOMAIN = 0x0000;

async function selectFraudApp(
  context: common.Context
): Promise<antifraudPicker.AntifraudAppResult | null> {
  let options: antifraudPicker.AntifraudAppOptions = { maxSelectNumber: 5 };
  try {
    hilog.info(DOMAIN, TAG, 'Start selecting fraud apps.');
    const result: antifraudPicker.AntifraudAppResult =
      await antifraudPicker.selectFraudApp(context, options);
    hilog.info(DOMAIN, TAG, 'Selected %{public}d fraud apps.', result.appInfo.length);
    result.appInfo.forEach((app, index) => {
      hilog.info(DOMAIN, TAG,
        'App %{public}d: %{public}s (%{public}s), v%{public}s, source=%{public}s',
        index + 1, app.label, app.bundleName, app.versionName, app.installSource);
    });
    return result;
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, 'SelectFraudApp failed: %{public}d %{public}s', e.code, e.message);
    switch (e.code) {
      case 201:
        hilog.error(DOMAIN, TAG, '权限不足,请申请 USE_FRAUD_APP_PICKER');
        break;
      case 1017600001:
        hilog.error(DOMAIN, TAG, '未知错误,建议重试');
        break;
      case 1017600002:
        hilog.error(DOMAIN, TAG, '设备不支持,仅支持手机和平板');
        break;
      case 1017600003:
        hilog.error(DOMAIN, TAG, '参数校验失败');
        break;
      default:
        hilog.error(DOMAIN, TAG, '未处理错误: %{public}d', e.code);
    }
    return null;
  }
}
```

## 数据结构说明

### 请求参数

三个接口的请求参数结构一致,仅类型名不同:

| 参数类型 | 字段 | 类型 | 可选 | 说明 |
|---------|------|------|------|------|
| AntifraudMessageOptions | maxSelectNumber | number | 是 | 1-50,默认50 |
| AntifraudCallLogOptions | maxSelectNumber | number | 是 | 1-50,默认50 |
| AntifraudAppOptions | maxSelectNumber | number | 是 | 1-50,默认50 |

### 诈骗消息结果 (AntifraudMessageResult)

| 字段 | 类型 | 说明 |
|------|------|------|
| messageInfo | SingleAntifraudMessageInfo[] | 诈骗消息列表 |

**单条诈骗消息** (SingleAntifraudMessageInfo):

| 字段 | 类型 | 说明 |
|------|------|------|
| senderNumber | string | 发送方号码 |
| receivingTime | number | 接收时间戳(毫秒) |
| messageContent | string | 消息内容(最长17152字符) |
| senderName | string | 发送方名称 |
| senderPlace | string | 发送方号码归属地 |
| messageType | string | '0'-短信,'1'-彩信 |
| mmsSubject | string | 彩信主题(仅彩信,可选) |
| mmsAttachments | MmsAttachmentInfo[] | 彩信附件列表(仅彩信,可选) |

**彩信附件** (MmsAttachmentInfo):

| 字段 | 类型 | 说明 |
|------|------|------|
| attachmentType | number | -1未下载,0smil,1图片,2视频,3音频,4联系人,5主题,6幻灯片,7文本,8位置 |
| uri | string | 附件URI |

### 诈骗通话记录结果 (AntifraudCallLogResult)

| 字段 | 类型 | 说明 |
|------|------|------|
| callLogInfo | SingleAntifraudCallLogInfo[] | 通话记录列表 |

**单条诈骗通话记录** (SingleAntifraudCallLogInfo):

| 字段 | 类型 | 说明 |
|------|------|------|
| callerNumber | string | 来电方号码 |
| receivingTime | number | 接听时间戳(毫秒) |
| callLogType | number | 0-来电,1-拨出 |
| callerName | string | 来电方名称 |
| callDuration | number | 通话时长(毫秒) |

### 诈骗应用结果 (AntifraudAppResult)

| 字段 | 类型 | 说明 |
|------|------|------|
| appInfo | SingleAntifraudAppInfo[] | 诈骗应用列表 |

**单条诈骗应用** (SingleAntifraudAppInfo):

| 字段 | 类型 | 说明 |
|------|------|------|
| applicationName | string | 应用程序名称 |
| bundleName | string | 应用包名 |
| versionCode | number | 应用版本编码 |
| versionName | string | 应用版本名称 |
| installTime | number | 安装时间戳(毫秒) |
| appId | string | 应用ID |
| label | string | 用户视角应用名称 |
| installSource | string | 安装来源:pre-installed/ota/recovery/包名/unknown |

## 错误码说明

### 消息与通话记录错误码 (5.0.3(15))

| 错误码 | 说明 | 解决方法 |
|--------|------|---------|
| 201 | 权限被拒绝,调用者无对应权限 | 检查 module.json5 权限声明,通过 ACL 申请受限权限证书 |
| 401 | 输入参数错误:必填参数未指定/类型错误/校验失败 | 检查 context 是否有效,maxSelectNumber 是否在1-50范围 |
| 1017100001 | 未知错误 | 记录详细日志,提示用户稍后重试 |
| 1017100002 | 设备类型不支持 | 仅支持手机和平板,提供降级方案 |

### 诈骗应用错误码 (5.1.1(19))

| 错误码 | 说明 | 解决方法 |
|--------|------|---------|
| 201 | 权限校验失败 | 申请 ohos.permission.USE_FRAUD_APP_PICKER 受限权限 |
| 1017600001 | 未知异常 | 优先重试,持续失败则提单申请帮助 |
| 1017600002 | 不支持的设备类型 | 换用手机或平板设备 |
| 1017600003 | 参数检查失败 | 检查必选参数和参数类型规格 |

## 权限配置

在 module.json5 中声明权限(按需选择对应权限):

```json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": ["phone", "tablet"],
    "requestPermissions": [
      {
        "name": "ohos.permission.USE_FRAUD_MESSAGES_PICKER",
        "reason": "$string:permission_reason_message",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.USE_FRAUD_CALL_LOG_PICKER",
        "reason": "$string:permission_reason_calllog",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.USE_FRAUD_APP_PICKER",
        "reason": "$string:permission_reason_app",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```

在 string.json 中添加权限说明:

```json
{
  "string": [
    { "name": "permission_reason_message", "value": "用于获取诈骗消息以进行举报和分析" },
    { "name": "permission_reason_calllog", "value": "用于获取诈骗通话记录以进行举报和分析" },
    { "name": "permission_reason_app", "value": "用于获取诈骗应用信息以进行举报和分析" }
  ]
}
```

受限权限需通过 ACL 方式申请

## 调用规范与降级策略

### 调用规范
- **context**:必须为有效的 common.Context 对象,通过 `this.getUIContext().getHostContext() as common.Context` 获取
- **调用时机**:必须在 UI Ability 上下文中调用,在主线程执行
- **并发限制**:同一时间只能有一个选择器实例
- **用户交互**:必须等待用户完成选择或取消,不设超时强制中断

### 降级策略

| 错误场景 | 降级方案 |
|---------|---------|
| 权限不足(201) | 提示用户应用无权限,引导检查权限配置或引导申请权限 |
| 设备不支持(1017100002/1017600002) | 提示设备限制,提供手动输入降级方案 |
| 用户取消 | 正常处理,返回空列表,不抛出异常 |
| 未知错误(1017100001/1017600001) | 重试机制(最多3次,延迟1秒),失败后提供手动输入 |
| 参数错误(401/1017600003) | 检查参数类型和取值范围,修正后重试 |

### 重试与降级示例

```typescript
const MAX_RETRY = 3;
const RETRY_DELAY = 1000;

async function selectWithRetry(
  context: common.Context,
  options: antifraudPicker.AntifraudAppOptions
): Promise<antifraudPicker.AntifraudAppResult | null> {
  let retryCount = 0;
  while (retryCount < MAX_RETRY) {
    try {
      const result = await antifraudPicker.selectFraudApp(context, options);
      if (result && result.appInfo && result.appInfo.length > 0) {
        return result;
      }
      return null;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      // 权限错误和设备不支持不重试
      if (e.code === 201 || e.code === 1017600002 || e.code === 1017600003) {
        return null;
      }
      retryCount++;
      if (retryCount < MAX_RETRY) {
        hilog.warn(0x0000, TAG, 'Retry %{public}d/%{public}d', retryCount, MAX_RETRY);
        await new Promise(resolve => setTimeout(resolve, RETRY_DELAY));
      } else {
        hilog.error(0x0000, TAG, 'Max retries reached, fallback to manual input');
        return null;
      }
    }
  }
  return null;
}
```

## 编译与环境要求

- **HarmonyOS SDK**:5.0.3(15) 及以上(selectFraudApp 需 5.1.1(19)+)
- **DevEco Studio**:5.0 及以上版本
- **build-profile.json5**:compileSdkVersion 和 compatibleSdkVersion 需满足对应 API 版本
- **设备类型**:手机、平板

常见编译问题:

| 问题 | 原因 | 解决方法 |
|------|------|---------|
| Cannot find module '@kit.DeviceSecurityKit' | SDK 版本过低 | 升级 SDK 至 5.0.3(15)+,selectFraudApp 需 5.1.1(19)+ |
| Permission is a restricted permission | 权限为受限权限 | 通过 ACL 方式申请,提供权限使用说明 |
| Property 'selectFraudApp' does not exist | API 版本不匹配 | 检查 compileSdkVersion 是否 >= 5.1.1(19) |
| Context type error | context 类型不匹配 | 使用 `this.getUIContext().getHostContext() as common.Context` |
| 'await' only in async function | 非异步函数 | 将调用函数声明为 async |

## 常见问题

**Q1:应用不是反诈类应用能否使用?**
此功能仅限反诈类应用,需通过 AGC 申请权限证书。非反诈类应用无法使用,建议重新评估应用定位或使用其他数据访问方式。

**Q2:如何申请受限权限?**
1. 在 AGC 提交应用信息和使用场景说明
2. 申请发布 Profile 时申请对应权限
3. 等待审核通过后在 module.json5 声明权限
4. 参考:申请使用受限权限文档

**Q3:用户取消选择如何处理?**
用户取消时返回空列表(数组长度为0),不视为错误。代码中判断返回结果是否为空,为用户提供友好提示即可。

**Q4:maxSelectNumber 设为多少合适?**
推荐5-10条,单次举报场景设1-5条,批量场景可设20-50条。API 限制最大50条。

**Q5:能否后台静默获取数据?**
不支持。三个接口均设计为用户主动选择模式,必须通过选择器界面让用户手动选择,这是隐私保护的设计。

**Q6:获取的数据如何安全处理?**
仅提取必要信息,对敏感信息脱敏或加密,避免长期存储,明确告知用户数据用途,遵守隐私保护法规,仅用于反诈业务。

**Q7:如何判断设备是否支持?**
调用前检查 `deviceInfo.deviceType`,仅 phone 和 tablet 支持。不支持的设备会返回 1017100002 或 1017600002 错误码。

**Q8:彩信附件如何处理?**
检查 `messageType` 为 '1' 时,遍历 `mmsAttachments`,根据 `attachmentType` 判断附件类型,使用 `uri` 字段访问附件内容。

## 参考文档

- [API参考:AntifraudPicker](references/devicesecurity-antifraudpicker-api.md)

## 完整示例代码

- [诈骗通话记录示例](assets/select-fraud-call-log-example.ets):完整的诈骗通话记录选择、处理和举报示例
- [诈骗应用示例](assets/select-fraud-app-example.ets):ArkTS UI 页面示例,含选择和举报流程
- [诈骗消息示例](assets/select-fraud-message-example.ets):完整的诈骗消息获取和彩信附件处理示例
- [错误处理与重试示例](assets/error-handling-example.ets):带重试机制和降级方案的错误处理模式
- [权限配置示例](assets/module.json5):module.json5 权限声明配置
