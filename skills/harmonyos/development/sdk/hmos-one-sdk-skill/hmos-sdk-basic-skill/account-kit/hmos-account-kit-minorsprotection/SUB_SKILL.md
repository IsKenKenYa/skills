---
name: hmos-account-kit-minorsprotection
description: 引导应用内开启/关闭系统未成年人模式、验证家长凭据调整应用内设置、查询和订阅未成年人模式状态与年龄段信息，仅支持中国境内账号和Stage模型，适用于应用与系统未成年人模式联动场景
---

# 未成年人模式技能

## 功能描述

本技能整合 HarmonyOS Account Kit 未成年人模式的全部子功能，提供应用与系统未成年人模式联动的完整实现方案。通过调用 `minorsProtection` 模块相关 API，应用可检查设备支持状态、获取/订阅未成年人模式状态与年龄段信息、引导用户开启或关闭未成年人模式、验证家长凭据以调整应用内设置。

### 子功能对比

| 子功能 | 核心 API | 前提条件 | 说明 |
|-------|---------|---------|------|
| 开启未成年人模式 | leadToTurnOnMinorsMode | 模式未开启 | 引导用户设置家长密码并开启系统未成年人模式 |
| 关闭系统未成年人模式 | leadToTurnOffMinorsMode | 模式已开启 | 验证家长密码后关闭整个系统的未成年人模式 |
| 关闭应用未成年人模式(推荐) | verifyMinorsProtectionCredential | 模式已开启 | 验证家长密码后仅关闭应用侧，系统模式保持开启 |
| 调整应用内设置 | verifyMinorsProtectionCredential | 模式已开启 | 验证家长身份后修改内容偏好/使用时长等设置 |
| 状态查询与订阅 | getMinorsProtectionInfoSync / getMinorsProtectionInfo | 无 | 查询模式状态和年龄段，订阅公共事件实时联动 |

## 使用场景

### 触发词
- "开启未成年人模式" / "引导开启未成年人模式"
- "关闭未成年人模式" / "关闭应用的未成年人模式" / "关闭系统未成年人模式"
- "验证未成年人模式密码" / "家长身份验证" / "调整未成年人模式设置"
- "查询未成年人模式状态" / "订阅未成年人模式事件" / "获取年龄段信息"
- "应用与系统未成年人模式联动" / "未成年人保护"

### 能做
- 检查当前设备环境是否支持未成年人模式（supportMinorsMode）
- 获取系统未成年人模式的开启状态和年龄段信息（同步/异步两种方式）
- 引导用户开启系统未成年人模式（拉起系统设置页面）
- 引导用户关闭系统未成年人模式（验证家长密码后关闭）
- 验证未成年人模式密码以调整应用内设置或单独关闭应用未成年人模式
- 订阅系统未成年人模式开启/关闭公共事件，实时同步状态
- 根据年龄段信息进行内容分级展示

### 绝不做
- 不支持海外账号调用相关接口（返回错误码 1009900007）
- 不支持在隐私空间中调用相关接口（返回错误码 1009900011）
- 不支持在半模态、弹出框、子窗口等非全页面组件中调用 leadToTurnOnMinorsMode / leadToTurnOffMinorsMode / verifyMinorsProtectionCredential
- 不支持在页面或自定义组件生命周期外调用上述接口
- 不支持在设备开机未解锁状态下依赖 getMinorsProtectionInfoSync 返回的状态（此时 minorsProtectionMode 字段返回 false）
- 不支持在未成年人模式未开启时调用验证密码接口（返回错误码 1009900002）
- 不绕过设备支持检查直接调用开启/关闭/验证接口
- 不使用 eval、exec 等高危函数处理验证结果

### 补充
- 未成年人模式开启时，设备开发者调试模式会被禁用，需在设置中验证健康使用设备密码后解除
- 开启/关闭接口如需弹出 toast 或弹框提示用户，必须在接口 then 方法中处理，否则系统页面未完全关闭会导致 toast 无法展示
- 建议缓存未成年人模式状态和年龄段信息，通过订阅公共事件刷新缓存，避免频繁调用接口
- 关闭应用未成年人模式（推荐方案）需在应用侧记录 userTurnOffFlag 标记，便于应用重启后与系统重新联动
- 此技能接口无需配置公钥指纹、Client ID，也无需申请账号权限
- PC/2in1 设备暂不支持从控制中心开启未成年人模式

## 调用规范和规则

### 输入约束
- Context 类型：必须是有效的 UIAbilityContext 或 UIExtensionContext（元服务仅支持 UIAbilityContext）
- 调用时机：leadToTurnOnMinorsMode、leadToTurnOffMinorsMode、verifyMinorsProtectionCredential 必须在页面或自定义组件生命周期内调用
- 设备状态：设备必须已解锁（未解锁时 getMinorsProtectionInfoSync 返回的 minorsProtectionMode 为 false）
- 账号类型：必须是中国境内账号（香港特别行政区、澳门特别行政区、中国台湾除外）
- 模型约束：仅可在 Stage 模型下使用

### 执行约束
- 系统能力检查：必须先使用 canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection') 检查
- 设备支持检查：必须先调用 supportMinorsMode 检查设备环境
- 状态检查：开启/关闭/验证前建议先调用 getMinorsProtectionInfoSync 检查当前状态，避免重复操作
- 订阅事件：需在 Ability onCreate 生命周期创建订阅者，在 onDestroy 中取消订阅
- 异步处理：leadToTurnOnMinorsMode、leadToTurnOffMinorsMode 使用 Promise 异步回调，需正确处理 then 和 catch

### 内容约束
- 禁止在非全页面组件（半模态、弹出框、子窗口）中使用 UIExtensionContext 调用
- 禁止绕过验证直接修改未成年人模式设置
- 禁止在代码中硬编码密码或敏感信息
- 禁止在未成年人模式未开启状态下调用验证密码接口

### 降级约束
- 设备不支持未成年人模式：提示用户当前设备环境不支持，建议手动设置或构建应用自己的未成年人模式
- 海外账号登录：提示用户登录中国境内账号，或构建应用自己的未成年人模式
- 隐私空间环境：提示用户退出隐私空间，或构建应用自己的未成年人模式
- 用户取消操作：应用无需特殊处理，保持当前状态
- 网络错误：使用缓存的状态信息（如有），提示用户检查网络连接

## 调用流程和步骤

### 步骤1：准备阶段

**参数准备**：
```typescript
import { minorsProtection } from '@kit.AccountKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
```

### 步骤2：检查设备支持和未成年人模式状态

所有子功能的前置校验逻辑一致，必须按顺序执行 canIUse、supportMinorsMode、getMinorsProtectionInfoSync 三步检查：

```typescript
function checkDeviceAndStatus(): minorsProtection.MinorsProtectionInfo | null {
  if (!canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection')) {
    hilog.info(0x0000, 'testTag', '当前设备不支持未成年人保护API');
    return null;
  }
  try {
    if (!minorsProtection.supportMinorsMode()) {
      hilog.info(0x0000, 'testTag', '当前设备环境不支持未成年人模式');
      return null;
    }
    const info = minorsProtection.getMinorsProtectionInfoSync();
    hilog.info(0x0000, 'testTag', `未成年人模式状态: ${info.minorsProtectionMode}`);
    if (info.minorsProtectionMode && info.ageGroup) {
      hilog.info(0x0000, 'testTag',
        `年龄段: [${info.ageGroup.lowerAge}, ${info.ageGroup.upperAge})`);
    }
    return info;
  } catch (error) {
    hilog.error(0x0000, 'testTag',
      `检查状态失败。Code: ${error.code}, Message: ${error.message}`);
    return null;
  }
}
```

### 步骤3：开启未成年人模式

当未成年人模式未开启时，调用 leadToTurnOnMinorsMode 引导用户开启：

```typescript
async function guideUserToTurnOnMinorsMode(context: common.Context): Promise<void> {
  const info = checkDeviceAndStatus();
  if (info && info.minorsProtectionMode) {
    hilog.info(0x0000, 'testTag', '未成年人模式已开启，无需重复开启');
    return;
  }
  try {
    await minorsProtection.leadToTurnOnMinorsMode(context);
    // 必须在 then 方法中弹出提示
    hilog.info(0x0000, 'testTag', '引导开启未成年人模式流程已完成');
  } catch (error) {
    const businessError = error as BusinessError<Object>;
    handleMinorsModeError(businessError);
  }
}
```

### 步骤4：关闭系统未成年人模式

当未成年人模式已开启时，调用 leadToTurnOffMinorsMode 引导用户关闭整个系统的未成年人模式：

```typescript
async function turnOffSystemMinorsMode(context: common.Context): Promise<void> {
  const info = checkDeviceAndStatus();
  if (!info || !info.minorsProtectionMode) {
    hilog.info(0x0000, 'testTag', '未成年人模式未开启，无需关闭');
    return;
  }
  try {
    await minorsProtection.leadToTurnOffMinorsMode(context);
    // 必须在 then 方法中弹出提示
    hilog.info(0x0000, 'testTag', '系统未成年人模式已关闭');
  } catch (error) {
    const businessError = error as BusinessError<Object>;
    handleMinorsModeError(businessError);
  }
}
```

### 步骤5：关闭应用未成年人模式（推荐）/ 验证凭据调整设置

当未成年人模式已开启时，调用 verifyMinorsProtectionCredential 验证家长身份。验证通过后可单独关闭应用未成年人模式（记录 userTurnOffFlag），或调整应用内设置：

```typescript
let userTurnOffFlag: boolean = false;

async function verifyAndTurnOffAppMinorsMode(context: common.Context): Promise<void> {
  const info = checkDeviceAndStatus();
  if (!info || !info.minorsProtectionMode) {
    hilog.warn(0x0000, 'testTag', '未成年人模式未开启，无法验证');
    return;
  }
  try {
    const verifyResult = await minorsProtection.verifyMinorsProtectionCredential(context);
    hilog.info(0x0000, 'testTag', `验证结果: ${verifyResult}`);
    if (verifyResult) {
      userTurnOffFlag = true;
      hilog.info(0x0000, 'testTag', '应用未成年人模式已关闭，系统模式保持开启');
    }
  } catch (error) {
    const businessError = error as BusinessError<Object>;
    handleMinorsModeError(businessError);
  }
}
```

### 步骤6：订阅未成年人模式事件

在 Ability onCreate 生命周期中订阅公共事件，实时感知未成年人模式状态变化：

```typescript
let subscriber: commonEventManager.CommonEventSubscriber | null = null;

function subscribeMinorsModeEvents(): void {
  const subscribeInfo: commonEventManager.CommonEventSubscribeInfo = {
    events: [
      commonEventManager.Support.COMMON_EVENT_MINORSMODE_ON,
      commonEventManager.Support.COMMON_EVENT_MINORSMODE_OFF
    ]
  };
  commonEventManager.createSubscriber(subscribeInfo)
    .then((commonEventSubscriber: commonEventManager.CommonEventSubscriber) => {
      subscriber = commonEventSubscriber;
      commonEventManager.subscribe(subscriber,
        (error: BusinessError, data: commonEventManager.CommonEventData) => {
          if (error) {
            hilog.error(0x0000, 'testTag',
              `订阅失败。Code: ${error.code}, message: ${error.message}`);
            return;
          }
          if (data.event === commonEventManager.Support.COMMON_EVENT_MINORSMODE_ON) {
            hilog.info(0x0000, 'testTag', '收到未成年人模式开启事件');
            if (!userTurnOffFlag) {
              const info = minorsProtection.getMinorsProtectionInfoSync();
              if (info.ageGroup) {
                hilog.info(0x0000, 'testTag',
                  `年龄段: [${info.ageGroup.lowerAge}, ${info.ageGroup.upperAge})`);
              }
            }
          } else if (data.event === commonEventManager.Support.COMMON_EVENT_MINORSMODE_OFF) {
            hilog.info(0x0000, 'testTag', '收到未成年人模式关闭事件');
            userTurnOffFlag = false;
          }
        });
    })
    .catch((error: BusinessError) => {
      hilog.error(0x0000, 'testTag',
        `创建订阅者失败。Code: ${error.code}, message: ${error.message}`);
    });
}

function unsubscribeMinorsModeEvents(): void {
  if (subscriber) {
    const target = subscriber;
    // 注意：commonEventManager.unsubscribe 返回 void，仅支持回调形式，不支持 Promise
    commonEventManager.unsubscribe(target, (error: BusinessError) => {
      if (error) {
        hilog.error(0x0000, 'testTag',
          `取消订阅失败。Code: ${error.code}, message: ${error.message}`);
      } else {
        subscriber = null;
      }
    });
  }
}
```

### 步骤7：错误处理

统一的错误处理函数，覆盖所有子功能的错误码：

```typescript
function handleMinorsModeError(error: BusinessError<Object>): void {
  hilog.error(0x0000, 'testTag',
    `操作失败。Code: ${error.code}, message: ${error.message}`);
  switch (error.code) {
    case 401:
      hilog.error(0x0000, 'testTag', '参数错误：Context 无效或类型不正确');
      break;
    case 1001502009:
      hilog.error(0x0000, 'testTag', '内部错误，建议重启设备后重试');
      break;
    case 1009900002:
      hilog.error(0x0000, 'testTag', '未成年人模式未开启');
      break;
    case 1009900003:
      hilog.info(0x0000, 'testTag', '用户取消了操作');
      break;
    case 1009900005:
      hilog.info(0x0000, 'testTag', '未成年人模式已经开启');
      break;
    case 1009900006:
      hilog.info(0x0000, 'testTag', '未成年人模式已经关闭');
      break;
    case 1009900007:
      hilog.error(0x0000, 'testTag', '不支持的账号（海外账号）');
      break;
    case 1009900011:
      hilog.error(0x0000, 'testTag', '服务不可用（隐私空间）');
      break;
    default:
      hilog.error(0x0000, 'testTag', `未知错误: ${error.code}`);
      break;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。Context 无效或类型不正确 | 确保 Context 为有效的 UIAbilityContext 或 UIExtensionContext，且在页面或自定义组件生命周期内调用 |
| 801 | 该设备不支持此 API | 通过 canIUse 判断设备是否支持，在不支持的设备上避免调用 |
| 1001502009 | 内部错误 | 重启设备后重试，或通过在线提单提交问题 |
| 1009900002 | 未成年人模式未开启 | 调用 getMinorsProtectionInfoSync 检查状态，确认已开启后再调用验证/关闭接口 |
| 1009900003 | 用户取消操作 | 应用无需特殊处理，保持当前状态 |
| 1009900005 | 未成年人模式已经开启 | 开启前先检查状态，避免重复调用 leadToTurnOnMinorsMode |
| 1009900006 | 未成年人模式已经关闭 | 关闭前先检查状态，避免重复调用 leadToTurnOffMinorsMode |
| 1009900007 | 不支持的账号（海外账号） | 引导用户登录中国境内账号（香港、澳门、台湾除外） |
| 1009900011 | 服务不可用（隐私空间） | 引导用户退出隐私空间，或构建应用自己的未成年人模式 |

## 编译和修复问题

### 依赖声明

`@kit.AccountKit`、`@kit.PerformanceAnalysisKit`、`@kit.BasicServicesKit`、`@kit.AbilityKit` 均为 HarmonyOS 系统 Kit，通过 SDK 内置提供，**无需在 `oh-package.json5` 的 `dependencies` 中声明**。仅需在源文件中通过 `import { ... } from '@kit.XxxKit'` 导入即可。

`oh-package.json5` 中只需保留测试依赖（如 DevEco 模板自带的 `@ohos/hypium`、`@ohos/hamock`）：

```json5
{
  "devDependencies": {
    "@ohos/hypium": "1.0.21",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API 版本：minorsProtection 接口起始版本 5.0.0(12)；DevEco Studio 当前要求 `--api-level` 不低于 17（对应 5.0.5(17)），高版本 SDK 向下兼容 5.0.0(12) 的 minorsProtection 接口
- 运行环境：Stage 模型
- 系统能力：SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection
- 设备类型：手机、平板、PC/2in1
- 账号要求：中国境内（香港特别行政区、澳门特别行政区、中国台湾除外）华为账号

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.AccountKit'
```
解决方法：`@kit.*` 是系统 Kit，无需在 `oh-package.json5` 中声明依赖。确保 `build-profile.json5` 中 `compatibleSdkVersion` 不低于 `5.0.5(17)`（DevEco 模板默认值，已包含 5.0.0(12) 起的 minorsProtection 接口）。若仍报错，检查 SDK 是否已安装 HarmonyOS 5.0.0(12) 及以上版本。

**问题2：unsubscribe 返回 void，不支持 Promise 链式调用**
```
error: Property 'then' does not exist on type 'void'.
```
原因：`commonEventManager.unsubscribe(subscriber)` 在当前 API 中返回 `void`，仅支持回调形式（`AsyncCallback<void>`），**不支持 Promise 形式**。直接 `.then()`/`.catch()` 会触发 ArkTS 编译错误。
解决方法：改用回调形式调用：
```typescript
const target = subscriber;
commonEventManager.unsubscribe(target, (error: BusinessError) => {
  if (error) {
    hilog.error(0x0000, 'testTag', `取消订阅失败。Code: ${error.code}, message: ${error.message}`);
  } else {
    subscriber = null;
  }
});
```
> 注意：`commonEventManager.createSubscriber` 支持 Promise，但 `unsubscribe` 不支持，二者调用形式不同。

**问题3：Context 参数类型错误**
```
Parameter error. Incorrect parameter types.
```
解决方法：确保在自定义组件实例中使用 `this.getUIContext().getHostContext()` 获取 Context，并断言为 `common.Context`。不要在半模态、弹出框、子窗口中使用。示例：
```typescript
const context: common.Context = this.getUIContext().getHostContext() as common.Context;
await minorsProtection.leadToTurnOnMinorsMode(context);
```

**问题4：系统能力不支持**
```
The current device does not support this API.
```
解决方法：使用 `canIUse('SystemCapability.AuthenticationServices.HuaweiID.MinorsProtection')` 先检查系统能力，不支持时提供降级方案。

**问题5：error 类型推断失败，无法访问 code/message**
```
error: Property 'code' does not exist on type 'Object'.
```
原因：ArkTS 严格模式下 `catch (error)` 的 `error` 为 `unknown`/`BusinessError`，不可直接访问属性。
解决方法：使用类型断言 `error as BusinessError` 再访问：
```typescript
} catch (error) {
  const businessError = error as BusinessError;
  hilog.error(0x0000, 'testTag', `Code: ${businessError.code}, message: ${businessError.message}`);
}
```

**问题6：开发者调试模式被禁用导致 hilog 日志无法展示**
解决方法：执行 `hdc shell hilog -G 16M` 扩大 hilog 日志缓存区，或取出 hilog 日志本地查看。也可进入设置-系统-开发者选项，点击 USB 调试开关，校验健康使用设备密码后解除限制。

## 常见问题与解决方法

### Q1：海外账号无法使用未成年人模式
原因：未成年人模式仅支持中国境内账号（香港、澳门、台湾除外）。
解决方法：引导用户登录中国境内账号，或构建应用自己的未成年人模式作为降级方案。

### Q2：隐私空间中无法调用接口
原因：隐私空间不支持未成年人模式服务，调用会返回错误码 1009900011。
解决方法：提醒用户进入"设置">"隐私和安全">"隐私空间"退出隐私空间，或构建应用自己的未成年人模式。

### Q3：设备开机未解锁状态下状态不准确
原因：设备开机未解锁时，getMinorsProtectionInfoSync 返回的 minorsProtectionMode 字段为 false。
解决方法：等待设备解锁后再获取状态，或通过订阅 COMMON_EVENT_SCREEN_UNLOCKED 事件在解锁后刷新状态。

### Q4：Toast 提示无法正常显示
原因：在接口调用过程中弹出 Toast，系统页面未完全关闭导致 Toast 无法展示。
解决方法：在接口的 then 方法中弹出 Toast 或弹框，确保系统页面完全关闭后再显示提示。

### Q5：应用重启后如何处理关闭状态标记
原因：应用重启时需根据记录的 userTurnOffFlag 决定是否与系统联动。
解决方法：应用启动时查询 userTurnOffFlag 缓存状态，为 true 则保持应用未成年人模式关闭，为 false 则与系统联动；订阅系统未成年人模式事件刷新状态。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "minorsProtectionMode": true,
  "ageGroup": {
    "lowerAge": 3,
    "upperAge": 8
  },
  "userTurnOffFlag": false,
  "apiUsed": [
    "supportMinorsMode",
    "getMinorsProtectionInfoSync",
    "leadToTurnOnMinorsMode"
  ],
  "eventsSubscribed": [
    "COMMON_EVENT_MINORSMODE_ON",
    "COMMON_EVENT_MINORSMODE_OFF"
  ]
}
```

## 参考文档

- [应用内开启未成年人模式开发指南](references/account-app-turn-on-minorsprotection.md)
- [关闭应用的未成年人模式（推荐）开发指南](references/account-appself-turn-off-minorsprotection.md)
- [关闭系统的未成年人模式开发指南](references/account-system-turn-off-minorsprotection.md)
- [应用与系统联动切换未成年人模式开发指南](references/account-system-minorsprotection-guide.md)
- [minorsProtection API 参考](references/account-api-minorsprotection.md)
- [Account Kit 错误码说明](references/account-api-error-code.md)
- [系统公共事件定义](references/commoneventmanager-definitions.md)
- [Context 公共模块](references/js-apis-app-ability-common.md)

## 完整示例代码

### 代码片段示例

- [应用内开启未成年人模式完整示例](assets/minors-protection-turn-on-example.ets)
- [验证家长凭据并调整设置示例](assets/verify_minorsprotection_credential.ets)
- [关闭应用未成年人模式（推荐）示例](assets/minors_protection_turnoff_example.ets)
- [关闭系统未成年人模式示例](assets/turn_off_minors_protection_example.ets)
- [应用与系统联动完整示例（查询+订阅+内容分级）](assets/minors-protection-complete-example.ets)
- [订阅未成年人模式事件示例](assets/minors-protection-event-subscription.ets)
