---
name: hmos-telephony-kit-sms
description: 短信服务基础能力，支持应用内跳转短信编辑界面、sms协议跳转、创建短信实例、发送短信、获取默认SIM卡信息，需系统权限或使用跳转方式，适用于应用内发送短信、短信验证码、短信通知场景
---

# 短信服务技能

## 功能描述

短信服务提供了管理短信的基础能力，包括：
- **跳转到短信编辑界面**：支持应用内跳转和sms协议跳转，适用于三方应用
- **创建短信实例**：基于PDU创建短信对象
- **发送短信**：直接发送文本或数据短信（需要系统权限）
- **获取SIM卡信息**：获取默认SIM卡槽ID和SIM卡ID
- **检查短信能力**：检查设备是否支持短信收发

**技术特点**：
- 仅支持标准系统
- 发送短信需要ohos.permission.SEND_MESSAGES权限（仅系统应用可申请）
- 三方应用建议使用跳转方式拉起短信应用
- 支持callback和Promise两种异步方式

## 使用场景

### 触发词
- "发送短信" - 跳转短信编辑或直接发送
- "创建短信" - 基于PDU创建短信实例
- "获取SIM卡信息" - 获取默认SIM卡槽或SIM卡ID
- "检查短信能力" - 检查设备短信功能
- "短信验证码" - 发送短信验证码
- "短信通知" - 发送短信通知

### 能做
- 应用内跳转到短信编辑界面，携带收件人号码和短信内容
- 使用sms协议跳转到短信编辑界面（网页或应用）
- 创建短信实例对象（基于PDU）
- 发送文本短信（需系统权限）
- 发送数据短信（需系统权限）
- 获取默认SIM卡槽ID（0或1）
- 获取默认SIM卡ID
- 检查设备是否具备短信收发能力

### 绝不做
- 不支持非标准系统（如轻量系统、小型系统）
- 不为三方应用提供直接发送短信功能（需要系统权限）
- 不处理超出短信长度限制的内容（需自行拆分）
- 不负责短信内容的安全审查
- 不处理短信接收功能（仅发送相关）

### 补充
- 三方应用应使用跳转方式拉起短信应用
- 发送短信前需确保SIM卡已插入且已激活
- 短信内容长度超过限制时会被拆分为多条短信
- 系统应用可直接调用发送短信API
- 建议先调用hasSmsCapability()检查设备能力

## 调用规范和规则

### 输入约束
- **电话号码格式**：必须符合E.164标准，格式为+[国家码][号码]，如+8613800138000
- **短信内容长度**：
  - 文本短信：单条最大160字符（7-bit编码）或70字符（UCS-2编码）
  - 数据短信：字节数组长度无明确限制，建议不超过140字节
- **SIM卡槽ID**：仅支持0或1
- **PDU数据**：必须是有效的协议数据单元数组

### 执行约束
- **权限要求**：发送短信需要ohos.permission.SEND_MESSAGES系统权限
- **前置检查**：发送前必须检查hasSmsCapability()返回true
- **SIM卡状态**：必须插入有效SIM卡且已激活
- **网络状态**：需确保移动网络可用

### 内容约束
- 禁止发送违规违法内容
- 禁止发送垃圾短信
- 禁止频繁发送相同内容（防止被运营商拦截）
- 数据短信必须指定destinationPort参数

### 降级约束
- **无系统权限**：降级使用startAbility跳转到短信应用
- **设备不支持**：提示用户设备不支持短信功能
- **无SIM卡**：提示用户插入SIM卡
- **网络不可用**：提示用户检查网络连接

## 调用流程和步骤

### 场景1：应用内跳转到短信编辑界面（三方应用推荐）

**适用情况**：三方应用需要发送短信，但无系统权限

**步骤1：准备参数**
```typescript
import { common, Want } from '@kit.AbilityKit';

// 准备联系人和短信内容
interface Contact {
  contactsName: string;
  telephone: number;
}

const params: Array<Object> = [
  { contactsName: "张三", telephone: 13300000000 }
];
const smsContent = "您的验证码是：123456";
```

**步骤2：构造Want对象**
```typescript
const want: Want = {
  bundleName: "com.ohos.mms",
  abilityName: "com.ohos.mms.MainAbility",
  parameters: {
    contactObjects: JSON.stringify(params),
    pageFlag: "conversation",
    content: smsContent
  }
};
```

**步骤3：启动短信应用**
```typescript
const context = getContext(this) as common.UIAbilityContext;

context.startAbilityForResult(want)
  .then((data) => {
    console.info("短信应用启动成功: " + JSON.stringify(data));
  })
  .catch((err: Error) => {
    console.error("启动短信应用失败: " + err.message);
    // 降级处理：提示用户手动发送短信
  });
```

**完整示例代码**：参见 [assets/jump_to_sms.ets](assets/jump_to_sms.ets)

### 场景2：使用sms协议跳转到短信编辑界面

**适用情况**：网页或应用中通过超链接跳转

**步骤1：构造sms协议URL**
```typescript
const phoneNumber = "13300000000";
const smsBody = encodeURIComponent("您的验证码是：123456");
const smsUrl = `sms:${phoneNumber}?body=${smsBody}`;
```

**步骤2：启动短信应用**
```typescript
import { common, Want } from '@kit.AbilityKit';

const context = getContext(this) as common.UIAbilityContext;
const want: Want = {
  bundleName: 'com.ohos.mms',
  action: 'ohos.want.action.viewData',
  uri: smsUrl
};

context.startAbility(want)
  .then((data) => {
    console.info("跳转成功: " + JSON.stringify(data));
  })
  .catch((err: Error) => {
    console.error("跳转失败: " + err.message);
  });
```

**完整示例代码**：参见 [assets/sms_scheme_jump.ets](assets/sms_scheme_jump.ets)

### 场景3：检查设备短信能力并获取SIM卡信息（前置检查）

**适用情况**：发送短信前的准备工作

**步骤1：检查设备短信能力**
```typescript
import { sms } from '@kit.TelephonyKit';

const hasSmsCapability = sms.hasSmsCapability();
if (!hasSmsCapability) {
  console.error("设备不支持短信功能");
  return;
}
console.info("设备支持短信功能");
```

**步骤2：获取默认SIM卡槽ID**
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

sms.getDefaultSmsSlotId()
  .then((slotId: number) => {
    console.info(`默认SIM卡槽ID: ${slotId}`); // 0或1
  })
  .catch((err: BusinessError) => {
    console.error(`获取SIM卡槽ID失败: ${err.message}`);
  });
```

**步骤3：获取默认SIM卡ID**
```typescript
sms.getDefaultSmsSimId()
  .then((simId: number) => {
    console.info(`默认SIM卡ID: ${simId}`);
    if (simId === -1) {
      console.error("未插入SIM卡");
    }
  })
  .catch((err: BusinessError) => {
    console.error(`获取SIM卡ID失败: ${err.message}`);
  });
```

**完整示例代码**：参见 [assets/check_sms_capability.ets](assets/check_sms_capability.ets)

### 场景4：发送短信（系统应用）

**适用情况**：系统应用，已申请ohos.permission.SEND_MESSAGES权限

**步骤1：检查设备能力和SIM卡状态**
```typescript
import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 检查设备能力
if (!sms.hasSmsCapability()) {
  console.error("设备不支持短信功能");
  return;
}

// 获取SIM卡ID
const simId = await sms.getDefaultSmsSimId();
if (simId === -1) {
  console.error("未插入SIM卡");
  return;
}
```

**步骤2：准备发送参数**
```typescript
// 定义回调函数
const sendCallback = (err: BusinessError, data: sms.ISendShortMessageCallback) => {
  if (err) {
    console.error(`短信发送失败: ${err.message}`);
    return;
  }
  console.info(`短信发送结果: ${data.result}, URI: ${data.url}, 是否最后一部分: ${data.isLastPart}`);
};

const deliveryCallback = (err: BusinessError, data: sms.IDeliveryShortMessageCallback) => {
  if (err) {
    console.error(`短信送达报告失败: ${err.message}`);
    return;
  }
  console.info(`短信已送达, PDU: ${JSON.stringify(data.pdu)}`);
};

// 准备发送参数
const options: sms.SendMessageOptions = {
  slotId: 0, // 卡槽1
  destinationHost: "+8613300000000",
  content: "您的验证码是：123456",
  serviceCenter: "+8613800000000", // 可选，默认使用SIM卡中的短信中心
  sendCallback: sendCallback,
  deliveryCallback: deliveryCallback
};
```

**步骤3：发送短信**
```typescript
// 方式1: 使用Promise
sms.sendShortMessage(options)
  .then(() => {
    console.info("短信发送成功");
  })
  .catch((err: BusinessError) => {
    console.error(`短信发送失败: ${err.message}`);
    handleSendError(err);
  });

// 方式2: 使用callback
sms.sendShortMessage(options, (err: BusinessError) => {
  if (err) {
    console.error(`短信发送失败: ${err.message}`);
    handleSendError(err);
    return;
  }
  console.info("短信发送成功");
});
```

**完整示例代码**：参见 [assets/send_sms_system.ets](assets/send_sms_system.ets)

### 场景5：发送数据短信（系统应用）

**适用情况**：发送二进制数据短信

**步骤1：准备数据短信内容**
```typescript
import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 准备字节数组
const dataContent: Array<number> = [0x01, 0x02, 0x03, 0x04, 0x05];

const options: sms.SendMessageOptions = {
  slotId: 0,
  destinationHost: "+8613300000000",
  content: dataContent, // 字节数组
  destinationPort: 1000, // 数据短信必须指定端口
  sendCallback: (err: BusinessError, data: sms.ISendShortMessageCallback) => {
    if (err) {
      console.error(`数据短信发送失败: ${err.message}`);
      return;
    }
    console.info(`数据短信发送结果: ${data.result}`);
  },
  deliveryCallback: (err: BusinessError, data: sms.IDeliveryShortMessageCallback) => {
    if (err) {
      console.error(`数据短信送达报告失败: ${err.message}`);
      return;
    }
    console.info(`数据短信已送达`);
  }
};
```

**步骤2：发送数据短信**
```typescript
sms.sendShortMessage(options)
  .then(() => {
    console.info("数据短信发送成功");
  })
  .catch((err: BusinessError) => {
    console.error(`数据短信发送失败: ${err.message}`);
  });
```

**完整示例代码**：参见 [assets/send_data_sms.ets](assets/send_data_sms.ets)

### 场景6：创建短信实例

**适用情况**：基于PDU创建短信对象

**步骤1：准备PDU数据**
```typescript
import { sms } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

const pdu: Array<number> = [
  0x01, 0x00, 0x05, 0x81, 0x01, 0x80, 0xF6,
  0x00, 0x00, 0x05, 0xE8, 0x32, 0x9B, 0xFD, 0x06
];
const specification: string = '3gpp'; // 或 '3gpp2'
```

**步骤2：创建短信实例**
```typescript
// 方式1: 使用Promise
sms.createMessage(pdu, specification)
  .then((shortMessage: sms.ShortMessage) => {
    console.info(`创建短信实例成功`);
    console.info(`短信正文: ${shortMessage.visibleMessageBody}`);
    console.info(`发送者地址: ${shortMessage.visibleRawAddress}`);
    console.info(`短信类型: ${shortMessage.messageClass}`);
  })
  .catch((err: BusinessError) => {
    console.error(`创建短信实例失败: ${err.message}`);
  });

// 方式2: 使用callback
sms.createMessage(pdu, specification, (err: BusinessError, shortMessage: sms.ShortMessage) => {
  if (err) {
    console.error(`创建短信实例失败: ${err.message}`);
    return;
  }
  console.info(`短信正文: ${shortMessage.visibleMessageBody}`);
});
```

**完整示例代码**：参见 [assets/create_message.ets](assets/create_message.ets)

## 错误码说明

| 错误码ID | 错误信息 | 说明 | 解决方法 |
|---------|---------|------|---------|
| 201 | Permission denied | 权限被拒绝 | 检查是否申请了ohos.permission.SEND_MESSAGES权限，该权限仅系统应用可申请 |
| 401 | Parameter error | 参数错误 | 检查必填参数是否缺失，参数类型是否正确 |
| 8300001 | Invalid parameter value | 无效的参数值 | 检查参数值是否在有效范围内，如slotId只能是0或1 |
| 8300002 | Operation failed. Cannot connect to service | 操作失败，无法连接服务 | 检查系统服务是否正常运行，尝试重启设备 |
| 8300003 | System internal error | 系统内部错误 | 系统内部错误，建议重试或联系技术支持 |
| 8300004 | Do not have sim card | 未插入SIM卡 | 插入有效的SIM卡 |
| 8300999 | Unknown error code | 未知错误 | 未知错误，建议重试或联系技术支持 |
| 8301001 | SIM card is not activated | SIM卡未激活 | 激活SIM卡 |

### 错误处理示例

```typescript
function handleSendError(err: BusinessError): void {
  switch (err.code) {
    case 201:
      console.error("权限被拒绝，请检查是否申请了SEND_MESSAGES权限");
      // 降级处理：跳转到短信应用
      jumpToSmsApp();
      break;
    case 8300004:
      console.error("未插入SIM卡，请插入SIM卡后重试");
      break;
    case 8301001:
      console.error("SIM卡未激活，请激活SIM卡后重试");
      break;
    case 8300002:
      console.error("无法连接服务，请检查系统服务或重启设备");
      break;
    default:
      console.error(`发送失败: ${err.message}`);
  }
}
```

## 编译和修复问题

### 依赖声明
```json
{
  "name": "sms_example",
  "version": "1.0.0",
  "dependencies": {
    "@kit.TelephonyKit": "^1.0.0",
    "@kit.AbilityKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK: API 10+（示例代码已在 API 24 / SDK 6.1.1 验证编译通过）
- 开发环境: DevEco Studio 3.1+
- 目标设备: 标准系统设备（不支持轻量系统和小型系统）

### 权限配置

**module.json5配置**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.SEND_MESSAGES",
        "reason": "$string:send_messages_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**说明**：ohos.permission.SEND_MESSAGES权限仅系统应用可申请，三方应用无法申请此权限，需要使用跳转方式。

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.TelephonyKit' or its corresponding type declarations.
```
**解决方法**：
- 检查HarmonyOS SDK版本是否为API 10或以上
- 检查项目的compileSdkVersion配置
- 同步项目依赖：DevEco Studio -> File -> Sync Project with Gradle Files

**问题2：权限被拒绝**
```
Error: Permission denied: ohos.permission.SEND_MESSAGES
```
**解决方法**：
- 检查应用是否为系统应用
- 三方应用请使用startAbility跳转到短信应用
- 系统应用需在module.json5中配置权限

**问题3：SIM卡相关错误**
```
Error: Do not have sim card (8300004)
```
**解决方法**：
- 发送前调用getDefaultSmsSimId()检查SIM卡状态
- 返回-1表示未插入SIM卡，提示用户插入SIM卡

**问题4：AlertDialog按钮属性名错误（API 18+）**
```
Error: Type '{ text: string; action: () => void; }' is not assignable to type 'AlertDialogButtonOptions'.
Object literal may only specify known properties, and 'text' does not exist in type 'AlertDialogButtonOptions'.
```
**原因**：从 HarmonyOS API 18 起，`AlertDialog` 按钮选项（`AlertDialogButtonOptions`）的文本属性名由 `text` 变更为 `value`，旧写法会编译失败。
**解决方法**：将 `AlertDialog.show()` 中 `buttons` 数组里每个按钮的 `text` 属性改为 `value`：
```typescript
AlertDialog.show({
  title: '提示',
  message: '内容',
  buttons: [
    { value: '确定', action: () => {} }  // 使用 value，不要再用 text
  ]
});
```

**问题5：getContext 与 AlertDialog.show 废弃警告**
```
WARN: 'getContext' has been deprecated.
WARN: 'show' has been deprecated.
```
**原因**：`getContext(this)` 与 `AlertDialog.show()` 在高版本 SDK 中标记为废弃（仅为警告，不阻断编译）。
**解决方法**：如需消除警告，可改用 UIContext 替代方案：
- 获取上下文：`this.getUIContext().getHostContext() as common.UIAbilityContext`
- 弹窗：`this.getUIContext().showAlertDialog({ ... })`

## 常见问题与解决方法

### Q1：三方应用如何发送短信？
**原因**：三方应用无法申请ohos.permission.SEND_MESSAGES权限
**解决方法**：
- 使用startAbility跳转到短信应用（推荐）
- 使用sms协议超链接跳转
- 参见场景1和场景2的示例代码

### Q2：如何判断设备是否支持短信功能？
**原因**：部分设备可能不支持短信功能
**解决方法**：
```typescript
const hasCapability = sms.hasSmsCapability();
if (!hasCapability) {
  console.error("设备不支持短信功能");
  return;
}
```

### Q3：发送长短信如何处理？
**原因**：短信有长度限制，超出限制会被拆分
**解决方法**：
- 系统会自动拆分长短信
- 在sendCallback中检查isLastPart字段判断是否为最后一部分
- 无需手动拆分短信内容

### Q4：如何获取短信中心地址？
**原因**：发送短信需要指定短信中心地址
**解决方法**：
- serviceCenter参数可选，不指定时默认使用SIM卡中的短信中心地址
- 如需指定，请联系运营商获取正确的短信中心地址
- 格式为+[国家码][号码]，如+8613800000000

### Q5：发送短信失败如何降级处理？
**原因**：权限不足或设备不支持导致发送失败
**解决方法**：
```typescript
sms.sendShortMessage(options)
  .then(() => {
    console.info("短信发送成功");
  })
  .catch((err: BusinessError) => {
    if (err.code === 201) {
      // 权限不足，降级跳转到短信应用
      jumpToSmsApp();
    } else {
      console.error("发送失败: " + err.message);
    }
  });
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "send_sms",
  "phoneNumber": "+8613300000000",
  "messageLength": 15,
  "slotId": 0,
  "result": "SEND_SMS_SUCCESS",
  "uri": "content://sms/123",
  "isLastPart": true,
  "apiUsed": [
    "sms.hasSmsCapability",
    "sms.getDefaultSmsSlotId",
    "sms.sendShortMessage"
  ]
}
```

## 参考文档

- [API开发指南](references/telephony-sms.md)
- [API参考说明](references/js-apis-sms.md)
- [电话子系统错误码](references/errorcode-telephony.md)

## 完整示例代码

- [应用内跳转到短信编辑界面](assets/jump_to_sms.ets)
- [sms协议跳转到短信编辑界面](assets/sms_scheme_jump.ets)
- [检查短信能力](assets/check_sms_capability.ets)
- [发送文本短信（系统应用）](assets/send_sms_system.ets)
- [发送数据短信（系统应用）](assets/send_data_sms.ets)
- [创建短信实例](assets/create_message.ets)
