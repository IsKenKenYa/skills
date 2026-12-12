---
name: hmos-telephony-kit-make-call
description: 跳转拨号界面拨打电话+支持tel格式号码+仅三方应用可用+适用于社交、客服场景
---

# 拨打电话技能

## 功能描述

本技能实现HarmonyOS拨打电话功能，通过调用TelephonyKit的makeCall接口跳转到系统拨号界面并显示待拨出的号码。支持从API version 15开始使用tel格式电话号码（如"tel:13xxxx"）。三方应用无需申请特殊权限，系统应用可使用dial接口直接拨打电话。

主要功能：
- 检查设备语音通话能力
- 跳转拨号界面显示号码
- 订阅通话状态变化（可选）

## 使用场景

### 触发词
- "拨打电话" - 基本拨号场景
- "打电话" - 日常通话需求
- "跳转拨号界面" - 显示号码供用户确认
- "发起通话" - 通信场景触发

### 能做
- 检查设备是否具备语音通话能力
- 跳转到系统拨号界面并显示指定号码
- 订阅通话状态变化事件（可选）
- 支持标准电话号码格式（如"138xxxxxxxx")
- 支持tel格式电话号码（如"tel:138xxxxxxxx"，API 15+）

### 绝不做
- 不直接拨打电话（三方应用只能跳转拨号界面）
- 不处理视频通话（仅支持语音通话）
- 不在非UIAbility环境中调用（必须在UIAbility中调用）
- 不处理紧急电话号码判断（需使用isEmergencyPhoneNumber接口）
- 不替代系统电话应用的核心功能

### 补充
- 仅支持在标准系统上运行
- 设备需插入可用的SIM卡
- 从API version 7开始支持makeCall接口
- 从API version 15开始支持tel格式电话号码
- 从API version 11开始在元服务中可用
- 从API version 12开始支持后台调用（需申请ohos.permission.START_ABILITIES_FROM_BACKGROUND权限）

## 调用规范和规则

### 输入约束
- 电话号码格式：
  - 标准格式：数字字符串（如"138xxxxxxxx")
  - tel格式：以"tel:"开头（如"tel:138xxxxxxxx"，API 15+）
- 电话号码长度：通常为11位（中国手机号）
- 字符范围：仅包含数字和"tel:"前缀
- 不能为空字符串或null

### 执行约束
- 调用环境：必须在UIAbility中调用
- 前置检查：必须先调用hasVoiceCapability()确认设备支持
- API调用频次：无限制，但建议避免短时间内重复调用
- 最大耗时：makeCall为异步调用，跳转界面通常<1秒

### 内容约束
- 禁止生成：直接拨打电话的代码（三方应用无权限）
- 禁止使用高危函数：无特殊限制
- 禁止操作：在非UIAbility环境调用、绕过设备能力检查

### 降级约束
- 设备不支持语音通话：提示用户设备不支持并退出
- 跳转失败：捕获错误码，提示用户具体原因（如参数错误、服务连接失败等）
- 无SIM卡：提示用户插入SIM卡（通过订阅simStateChange事件可检测）

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认运行环境为UIAbility
2. 确认设备为标准系统（非轻量系统）
3. 确认设备已插入SIM卡（可选，通过订阅simStateChange检测）

**参数准备**：
```typescript
// 定义电话号码参数
const phoneNumber: string = "138xxxxxxxx"; // 或 "tel:138xxxxxxxx" (API 15+)
```

### 步骤2：检查设备能力

**示例代码**：
```typescript
import { call } from '@kit.TelephonyKit';

// 检查设备是否支持语音通话
const hasVoiceCapability: boolean = call.hasVoiceCapability();
if (!hasVoiceCapability) {
    console.error("设备不支持语音通话功能");
    // 提示用户并退出
    return;
}
console.info("设备支持语音通话功能");
```

### 步骤3：跳转拨号界面

**示例代码（callback方式）**：
```typescript
import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 检查设备能力
const isSupport = call.hasVoiceCapability();
if (isSupport) {
    // 跳转到拨号界面并显示号码
    call.makeCall("138xxxxxxxx", (err: BusinessError) => {
        if (!err) {
            console.info("make call success.");
        } else {
            console.error("make call fail, err is:" + JSON.stringify(err));
        }
    });
}
```

**示例代码（Promise方式）**：
```typescript
import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 检查设备能力
const isSupport = call.hasVoiceCapability();
if (isSupport) {
    // 跳转到拨号界面并显示号码
    call.makeCall("138xxxxxxxx").then(() => {
        console.info("makeCall success");
    }).catch((err: BusinessError) => {
        console.error("makeCall fail, promise: err->" + JSON.stringify(err));
    });
}
```

**示例代码（带Context，API 12+）**：
```typescript
import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 获取context（在UIAbility中）
let context = this.getUIContext().getHostContext() as Context;

// 检查设备能力
const isSupport = call.hasVoiceCapability();
if (isSupport) {
    // 跳转到拨号界面并显示号码
    call.makeCall(context, "138xxxxxxxx").then(() => {
        console.info("makeCall success");
    }).catch((err: BusinessError) => {
        console.error("makeCall fail, promise: err->" + JSON.stringify(err));
    });
}
```

### 步骤4：订阅通话状态变化（可选）

**示例代码**：
```typescript
import { call, observer } from '@kit.TelephonyKit';

// 定义卡槽ID
interface SlotId {
    slotId: number;
}

// 定义通话状态回调数据结构
interface CallStateCallback {
    state: call.CallState;
    number: string;
}

// 订阅通话状态变化
const slotId: SlotId = { slotId: 0 };
observer.on("callStateChange", slotId, (data: CallStateCallback) => {
    console.info("call state change, data is:" + JSON.stringify(data));
    
    // 根据通话状态处理逻辑
    switch (data.state) {
        case call.CallState.CALL_STATE_IDLE:
            console.info("没有正在进行的呼叫");
            break;
        case call.CallState.CALL_STATE_RINGING:
            console.info("来电正在振铃");
            break;
        case call.CallState.CALL_STATE_OFFHOOK:
            console.info("通话中或呼叫保持状态");
            break;
        case call.CallState.CALL_STATE_UNKNOWN:
            console.info("无效状态");
            break;
    }
});
```

### 步骤5：错误处理

**错误处理代码**：
```typescript
import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

try {
    const isSupport = call.hasVoiceCapability();
    if (!isSupport) {
        throw new Error("设备不支持语音通话");
    }
    
    call.makeCall("138xxxxxxxx", (err: BusinessError) => {
        if (err) {
            // 根据错误码处理
            switch (err.code) {
                case 401:
                    console.error("参数错误：必填参数未指定或参数类型错误");
                    break;
                case 8300001:
                    console.error("无效的参数值");
                    break;
                case 8300002:
                    console.error("操作失败，无法连接到服务");
                    break;
                case 8300003:
                    console.error("系统内部错误");
                    break;
                case 8300999:
                    console.error("未知错误");
                    break;
                default:
                    console.error("其他错误：" + err.message);
            }
        } else {
            console.info("跳转拨号界面成功");
        }
    });
} catch (error) {
    console.error("拨打电话失败：" + error.message);
}
```

### 步骤6：降级处理

**降级处理代码**：
```typescript
import { call } from '@kit.TelephonyKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function makeCallWithFallback(phoneNumber: string): Promise<void> {
    // 检查设备能力
    const hasCapability = call.hasVoiceCapability();
    
    if (!hasCapability) {
        // 降级方案1：提示用户设备不支持
        console.warn("当前设备不支持语音通话功能");
        // 可以考虑其他通信方式（如发送短信）
        return;
    }
    
    // 尝试跳转拨号界面
    try {
        await call.makeCall(phoneNumber);
        console.info("跳转拨号界面成功");
    } catch (err) {
        const error = err as BusinessError;
        
        // 降级方案2：根据错误类型提示用户
        if (error.code === 8300002) {
            console.warn("电话服务不可用，请检查SIM卡是否插入");
        } else if (error.code === 401) {
            console.warn("电话号码格式错误，请检查号码：" + phoneNumber);
        } else {
            console.warn("拨打电话失败，错误：" + error.message);
        }
    }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | Parameter error. Possible causes: 1.Mandatory parameters are left unspecified; 2. Incorrect parameters types; | 检查电话号码参数是否为空、类型是否为string |
| 8300001 | Invalid parameter value. | 检查电话号码格式是否正确，是否为有效号码 |
| 8300002 | Operation failed. Cannot connect to service. | 检查电话服务是否正常、SIM卡是否插入、设备是否为标准系统 |
| 8300003 | System internal error. | 系统内部错误，尝试重启应用或设备，联系技术支持 |
| 8300999 | Unknown error code. | 未知错误，记录错误日志，联系技术支持 |

**通话状态码说明**：

| 状态码 | 值 | 说明 |
|-------|---|------|
| CALL_STATE_UNKNOWN | -1 | 无效状态，当获取呼叫状态失败时返回 |
| CALL_STATE_IDLE | 0 | 表示没有正在进行的呼叫 |
| CALL_STATE_RINGING | 1 | 表示来电正在振铃或等待 |
| CALL_STATE_OFFHOOK | 2 | 表示至少有一个呼叫处于拨号、通话中或呼叫保持状态 |
| CALL_STATE_ANSWERED | 3 | 表示来电已经接听（API 11+） |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.TelephonyKit": "API 7+",
    "@kit.BasicServicesKit": "API 7+"
  }
}
```

### 环境要求
- HarmonyOS API version：最低7（makeCall接口）
- 设备类型：标准系统（不支持轻量系统）
- 运行环境：UIAbility
- 必需硬件：SIM卡插槽、语音通话硬件

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.TelephonyKit'
```
**解决方法**：确保HarmonyOS SDK版本>=API 7，检查项目配置文件中的SDK依赖

**问题2：类型定义错误**
```
Error: Property 'CallState' does not exist on type 'call'
```
**解决方法**：导入完整的类型定义，使用`import { call } from '@kit.TelephonyKit'`

**问题3：Context类型错误**
```
Error: Property 'getUIContext' does not exist
```
**解决方法**：确保在UIAbility实例中调用，检查this指针指向

**问题4：权限错误**
```
Error: Permission denied
```
**解决方法**：三方应用无需申请权限，使用makeCall接口；系统应用申请ohos.permission.PLACE_CALL权限使用dial接口

## 常见问题与解决方法

### Q1：拨打电话时提示"设备不支持语音通话"
**原因**：设备硬件不支持语音通话功能，或设备为非标准系统
**解决方法**：
- 调用hasVoiceCapability()检查设备能力
- 提示用户当前设备不支持通话功能
- 考虑提供其他通信方式（如短信、网络通话）

### Q2：跳转拨号界面失败，返回错误码8300002
**原因**：无法连接到电话服务
**解决方法**：
- 检查设备是否插入SIM卡
- 检查SIM卡是否激活
- 检查电话服务是否正常运行
- 尝试重启设备

### Q3：电话号码格式错误
**原因**：电话号码不符合规范
**解决方法**：
- 使用标准数字格式："138xxxxxxxx"
- 使用tel格式："tel:138xxxxxxxx"（API 15+）
- 检查号码长度和字符范围
- 使用formatPhoneNumber接口格式化号码

### Q4：如何判断当前是否有通话正在进行？
**原因**：需要在拨打电话前检查通话状态
**解决方法**：
- 使用call.hasCall()或call.hasCallSync()判断是否存在通话
- 使用call.getCallState()或call.getCallStateSync()获取详细通话状态
- 如果状态为CALL_STATE_IDLE，表示没有正在进行的呼叫，可以拨打新电话

### Q5：订阅通话状态变化时，无法获取电话号码
**原因**：number字段受权限管控，仅系统应用可获取
**解决方法**：
- 三方应用只能获取state通话状态
- 系统应用可申请相应权限获取number
- 使用callStateChangeEx接口（API 21+）获取更详细的通话状态

### Q6：在后台调用makeCall失败
**原因**：后台调用需要特殊权限
**解决方法**：
- 申请ohos.permission.START_ABILITIES_FROM_BACKGROUND权限
- 使用带Context参数的makeCall接口（API 12+）
- 确保应用在后台时仍能调用

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "phoneNumber": "138xxxxxxxx",
  "deviceCapability": true,
  "callState": "CALL_STATE_IDLE",
  "apiUsed": [
    "call.hasVoiceCapability",
    "call.makeCall",
    "observer.on('callStateChange')"
  ],
  "timestamp": "2026-07-03T22:13:00Z",
  "message": "成功跳转到拨号界面"
}
```

## 参考文档

- [API开发指南](references/telephony-call.md)
- [call模块API参考](references/js-apis-call.md)
- [observer模块API参考](references/js-apis-observer.md)
- [电话子系统错误码](references/errorcode-telephony.md)

## 完整示例代码

- [ArkTS示例（基本用法）](assets/make-call-basic.ets)
- [ArkTS示例（订阅通话状态）](assets/make-call-with-observer.ets)
- [ArkTS示例（带Context）](assets/make-call-with-context.ets)
- [错误处理示例](assets/make-call-error-handling.ets)
