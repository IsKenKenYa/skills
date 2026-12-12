---
name: hmos-device-security-kit-super-privacy-mode
description: 查询和订阅HarmonyOS设备超级隐私模式状态及管控策略,支持getSuperPrivacyMode/getSuperPrivacyPolicies查询和on/off事件订阅,需设备支持超级隐私模式选项及API 6.0.2(22)以上,适用于隐私保护状态监控和敏感器件(位置/相机/麦克风)管控场景
---

# 超级隐私模式API技能

## 功能描述

本技能提供HarmonyOS设备超级隐私模式的查询与事件订阅能力。超级隐私模式支持一键关闭位置、相机和麦克风等敏感器件,管控器件范围随版本更新动态调整。应用可通过Device Security Kit提供的接口获取模式状态、查询管控策略,并实时监听状态与策略变化,从而根据隐私保护状态调整业务逻辑。

**核心能力**:
- 查询当前超级隐私模式状态(OFF/ON_WHEN_FOLDED/ALWAYS_ON)
- 查询各类隐私传感器的管控策略信息
- 订阅/取消订阅超级隐私模式状态改变事件
- 订阅/取消订阅超级隐私模式管控策略改变事件

**适用版本**: HarmonyOS API 6.0.2(22)及以上(部分接口从26.0.0起提供)

**系统能力**: SystemCapability.Security.SecurityPrivacyServer

**支持设备**: 具备超级隐私模式选项的Phone、PC/2in1、Tablet

## 使用场景

### 触发词
- "查询超级隐私模式状态"
- "查询超级隐私策略"
- "订阅超级隐私模式"
- "监听隐私模式变化"
- "隐私策略改变"
- "超级隐私管控"
- "敏感器件管控状态"
- "Device Security Kit超级隐私"

### 能做
- 查询设备当前超级隐私模式状态(OFF/ON_WHEN_FOLDED/ALWAYS_ON)
- 获取各类隐私传感器(位置/相机/麦克风)的具体管控策略
- 订阅超级隐私模式状态变化事件,实时接收通知
- 订阅超级隐私模式管控策略改变事件,监听策略更新
- 取消订阅以释放资源
- 根据隐私管控状态调整应用行为(如暂停敏感操作、调整UI显示)

### 绝不做
- 不支持没有超级隐私模式选项的设备(返回错误码1006200005)
- 不直接修改或设置超级隐私模式状态(仅查询和监听)
- 不支持超出超级隐私管控范围的器件查询
- 不绕过超级隐私模式对敏感器件的限制
- 不在回调函数中执行耗时操作(建议不超过100ms)
- 不在后台长时间保持订阅(建议在页面销毁时取消订阅)

### 补充
- 设备需具备超级隐私模式选项(设置 > 隐私和安全 > 超级隐私模式)
- 管控器件范围(位置/相机/麦克风)随版本动态调整
- 建议在调用前检查设备是否支持超级隐私模式
- 建议在页面/组件生命周期内管理订阅,避免内存泄漏
- 回调函数中应使用try-catch捕获异常,避免影响后续回调

## 调用规范和规则

### 输入约束
- 查询接口无需输入参数
- 订阅接口需提供Callback类型回调函数,且必须已定义可调用
- 取消订阅时提供的回调函数必须与订阅时为同一引用
- 确认设备支持超级隐私模式且API版本满足要求

### 执行约束
- 查询接口为异步调用,返回Promise对象
- 订阅操作为同步执行,立即返回结果
- 回调函数在超级隐私模式或策略变化时异步触发
- 同一回调函数不要重复订阅,建议先取消再订阅
- 回调执行时间不超过100ms,避免阻塞主线程

### 内容约束
- 禁止推测或假象API参数
- 禁止忽略错误码处理
- 禁止在回调函数中执行耗时操作(网络请求、文件IO等)
- 禁止在回调函数中修改系统隐私设置
- 必须完整处理返回的SuperPrivacyMode或SuperPrivacyPolicyInfo对象
- 回调函数中应避免异常抛出,使用try-catch捕获

### 降级约束
- 设备不支持(错误码1006200005): 提示用户设备不支持,隐藏相关功能入口或使用轮询降级方案
- 内部错误(错误码1006200002): 重试一次,失败后提示系统内部错误
- 通用错误(错误码1006200001): 记录错误日志,使用默认状态继续业务流程
- 回调异常: 在回调内部捕获异常,不影响后续回调执行

## 调用流程和步骤

### 模块导入

所有子功能共用以下导入语句:

```typescript
import { superPrivacyMode } from '@kit.DeviceSecurityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = "SuperPrivacyModeTest";
```

### 子功能1: 查询超级隐私模式状态

**接口**: `superPrivacyMode.getSuperPrivacyMode(): Promise<SuperPrivacyMode>`

**状态枚举**:
- OFF (0): 超级隐私模式关闭
- ON_WHEN_FOLDED (1): 仅折叠保护(展开时不生效,折叠时生效)
- ALWAYS_ON (2): 始终保护

**核心步骤**:
1. 确认API版本>=6.0.2(22)及设备支持超级隐私模式
2. 调用getSuperPrivacyMode()获取当前状态
3. 根据返回状态执行业务逻辑
4. 捕获并处理错误码

**代码示例**:
```typescript
async function getSuperPrivacyModeStatus(): Promise<superPrivacyMode.SuperPrivacyMode> {
  try {
    const mode = await superPrivacyMode.getSuperPrivacyMode();
    hilog.info(DOMAIN, TAG, `Super privacy mode = ${mode}`);

    switch (mode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is OFF');
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ON_WHEN_FOLDED');
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ALWAYS_ON');
        break;
      default:
        hilog.warn(DOMAIN, TAG, `Unknown mode: ${mode}`);
    }
    return mode;
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Failed to get super privacy mode: ${JSON.stringify(error)}`);
    throw error;
  }
}
```

### 子功能2: 查询超级隐私模式管控策略

**接口**: `superPrivacyMode.getSuperPrivacyPolicies(): Promise<SuperPrivacyPolicyInfo>`

**返回数据结构**:
```typescript
interface SuperPrivacyPolicyInfo {
  superPrivacyMode: SuperPrivacyMode;  // 超级隐私模式状态枚举
  superPrivacyPolicies: object;        // 各类隐私传感器的管控策略
}
```

**核心步骤**:
1. 确认设备支持超级隐私模式(API 26.0.0+)
2. 调用getSuperPrivacyPolicies()获取策略信息
3. 解析superPrivacyMode状态和superPrivacyPolicies策略
4. 根据各器件(camera/microphone/location)管控状态调整业务

**代码示例**:
```typescript
async function getSuperPrivacyPoliciesInfo(): Promise<void> {
  try {
    const policyInfo = await superPrivacyMode.getSuperPrivacyPolicies();
    hilog.info(DOMAIN, TAG, `Super privacy mode = ${policyInfo.superPrivacyMode}`);
    hilog.info(DOMAIN, TAG, `Super privacy policies = ${JSON.stringify(policyInfo.superPrivacyPolicies)}`);

    if (policyInfo.superPrivacyMode === superPrivacyMode.SuperPrivacyMode.ALWAYS_ON) {
      hilog.warn(DOMAIN, TAG, 'Super privacy mode is always on, some features may be restricted');
    }

    const policies = policyInfo.superPrivacyPolicies;
    if (policies['camera'] === 'disabled') {
      hilog.info(DOMAIN, TAG, 'Camera is disabled by super privacy mode');
    }
    if (policies['microphone'] === 'disabled') {
      hilog.info(DOMAIN, TAG, 'Microphone is disabled by super privacy mode');
    }
    if (policies['location'] === 'disabled') {
      hilog.info(DOMAIN, TAG, 'Location is disabled by super privacy mode');
    }
  } catch (err) {
    const errorCode = err?.code;
    hilog.error(DOMAIN, TAG, `call getSuperPrivacyPolicies failed, errCode:${errorCode}, errMessage:${err?.message}`);
    throw err;
  }
}
```

### 子功能3: 订阅超级隐私模式状态改变事件

**接口**:
- 订阅: `superPrivacyMode.on('superPrivacyModeChange', callback: Callback<SuperPrivacyMode>): void`
- 取消订阅: `superPrivacyMode.off('superPrivacyModeChange', callback?: Callback<SuperPrivacyMode>): void`

**核心步骤**:
1. 定义回调函数(必须先定义,用于后续取消订阅)
2. 调用on()订阅状态改变事件
3. 在回调中根据新状态调整业务逻辑
4. 在页面销毁或应用退出时调用off()取消订阅

**代码示例**:
```typescript
const superPrivacyChangedCallback = (mode: superPrivacyMode.SuperPrivacyMode): void => {
  try {
    hilog.info(DOMAIN, TAG, `Super privacy mode changed, mode = ${mode}`);
    switch (mode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        hilog.info(DOMAIN, TAG, 'Sensitive features enabled');
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        hilog.info(DOMAIN, TAG, 'Folded protection active');
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        hilog.info(DOMAIN, TAG, 'Sensitive features disabled');
        break;
      default:
        hilog.warn(DOMAIN, TAG, `Unknown mode: ${mode}`);
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Callback error: ${JSON.stringify(error)}`);
  }
};

function subscribeSuperPrivacyMode(): void {
  try {
    superPrivacyMode.on('superPrivacyModeChange', superPrivacyChangedCallback);
    hilog.info(DOMAIN, TAG, 'Register super privacy mode change listener success');
  } catch (err) {
    hilog.error(DOMAIN, TAG, `Register failed, errCode: ${err?.code}, errMessage: ${err?.message}`);
  }
}

function unsubscribeSuperPrivacyMode(): void {
  try {
    superPrivacyMode.off('superPrivacyModeChange', superPrivacyChangedCallback);
    hilog.info(DOMAIN, TAG, 'Unregister super privacy mode change listener success');
  } catch (err) {
    hilog.error(DOMAIN, TAG, `Unregister failed, errCode: ${err?.code}, errMessage: ${err?.message}`);
  }
}
```

### 子功能4: 订阅超级隐私模式管控策略改变事件

**接口**:
- 订阅: `superPrivacyMode.onSuperPrivacyModeOrPolicyChange(callback: Callback<SuperPrivacyPolicyInfo>): void`
- 取消订阅: `superPrivacyMode.offSuperPrivacyModeOrPolicyChange(callback?: Callback<SuperPrivacyPolicyInfo>): void`

**核心步骤**:
1. 定义Callback<SuperPrivacyPolicyInfo>类型回调函数
2. 调用onSuperPrivacyModeOrPolicyChange()订阅事件
3. 在回调中处理模式状态和管控策略变化
4. 在生命周期结束时调用offSuperPrivacyModeOrPolicyChange()取消订阅

**代码示例**:
```typescript
const superPrivacyPolicyChangedCallback = (policyInfo: superPrivacyMode.SuperPrivacyPolicyInfo): void => {
  try {
    hilog.info(DOMAIN, TAG, `super privacy mode or policy changed`);
    hilog.info(DOMAIN, TAG, `Super privacy mode = ${policyInfo.superPrivacyMode}`);
    hilog.info(DOMAIN, TAG, `Super privacy policies = ${JSON.stringify(policyInfo.superPrivacyPolicies)}`);

    switch (policyInfo.superPrivacyMode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is OFF, sensors available');
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ON_WHEN_FOLDED');
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ALWAYS_ON, sensors restricted');
        break;
      default:
        hilog.warn(DOMAIN, TAG, `Unknown mode: ${policyInfo.superPrivacyMode}`);
    }
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Callback execution error: ${JSON.stringify(error)}`);
  }
};

try {
  superPrivacyMode.onSuperPrivacyModeOrPolicyChange(superPrivacyPolicyChangedCallback);
  hilog.info(DOMAIN, TAG, 'register super privacy mode or policy change listener success');
} catch (err) {
  const error = err as BusinessError;
  hilog.error(DOMAIN, TAG, `register failed, errCode:${error?.code}, errMessage:${error?.message}`);
}

try {
  superPrivacyMode.offSuperPrivacyModeOrPolicyChange(superPrivacyPolicyChangedCallback);
  hilog.info(DOMAIN, TAG, 'unregister super privacy mode or policy change listener success');
} catch (err) {
  const error = err as BusinessError;
  hilog.error(DOMAIN, TAG, `unregister failed, errCode:${error?.code}, errMessage:${error?.message}`);
}
```

### 生命周期管理(推荐)

建议在页面/组件生命周期内管理订阅,避免内存泄漏:

```typescript
@Entry
@Component
struct SuperPrivacyModePage {
  aboutToAppear(): void {
    subscribeSuperPrivacyMode();
  }

  aboutToDisappear(): void {
    unsubscribeSuperPrivacyMode();
  }

  build() {
    Column() {
      Text('Super Privacy Mode Monitor')
        .fontSize(20)
    }
  }
}
```

对于UIAbility,在onDestroy中取消订阅:

```typescript
export default class EntryAbility extends UIAbility {
  onDestroy(): void {
    superPrivacyMode.off('superPrivacyModeChange', superPrivacyChangedCallback);
    superPrivacyMode.offSuperPrivacyModeOrPolicyChange(superPrivacyPolicyChangedCallback);
  }
}
```

## 错误码说明

| 错误码 | 错误信息 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 1006200001 | General error. | 通用错误 | 检查参数是否正确,优先重试,若仍失败通过在线提单申请帮助 |
| 1006200002 | Internal error. | 内部错误 | 超级隐私模式内部错误,数据读取失败。优先重试,若仍失败通过在线提单申请帮助 |
| 1006200005 | This device is not support SuperPrivacy. | 设备不支持超级隐私模式 | 检查设备是否支持超级隐私模式(设置>隐私和安全>超级隐私模式),在不支持设备上提供降级方案或提示用户 |

**错误码详细介绍**: 参考 [ArkTS API错误码](references/devicesecurity-arktsapi-errcode-superprivacy.md)

### 错误处理通用函数

```typescript
function handleSuperPrivacyError(error: any): void {
  if (!error || !error.code) {
    hilog.error(DOMAIN, TAG, 'Unknown error occurred');
    return;
  }

  switch (error.code) {
    case 1006200001:
      hilog.error(DOMAIN, TAG, 'General error occurred');
      break;
    case 1006200002:
      hilog.error(DOMAIN, TAG, 'Internal error occurred, please retry');
      break;
    case 1006200005:
      hilog.warn(DOMAIN, TAG, 'This device does not support SuperPrivacy mode');
      break;
    default:
      hilog.error(DOMAIN, TAG, `Unexpected error: code=${error.code}, message=${error.message}`);
  }
}
```

### 降级处理示例

```typescript
async function getSuperPrivacyModeWithFallback(): Promise<superPrivacyMode.SuperPrivacyMode> {
  const DEFAULT_MODE = superPrivacyMode.SuperPrivacyMode.OFF;

  try {
    return await superPrivacyMode.getSuperPrivacyMode();
  } catch (error) {
    if (error?.code === 1006200005) {
      hilog.warn(DOMAIN, TAG, 'Device not supported, using default mode');
      return DEFAULT_MODE;
    }

    if (error?.code === 1006200002) {
      hilog.warn(DOMAIN, TAG, 'Internal error, retrying once...');
      try {
        return await superPrivacyMode.getSuperPrivacyMode();
      } catch (retryError) {
        hilog.error(DOMAIN, TAG, 'Retry failed, using default mode');
        return DEFAULT_MODE;
      }
    }

    hilog.error(DOMAIN, TAG, 'Using default mode due to error');
    return DEFAULT_MODE;
  }
}
```

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DeviceSecurityKit": "^6.0.2",
    "@kit.PerformanceAnalysisKit": "^6.0.2",
    "@kit.BasicServicesKit": "^6.0.2"
  }
}
```

### 环境要求
- HarmonyOS API版本: 6.0.2(22)及以上(部分接口26.0.0+)
- 设备类型: 支持超级隐私模式的Phone、PC/2in1、Tablet
- 系统能力: SystemCapability.Security.SecurityPrivacyServer
- 开发工具: DevEco Studio 4.0及以上

### 常见编译问题

**问题1: 模块导入失败**
```
Error: Cannot find module '@kit.DeviceSecurityKit'
```
**解决方法**: 确认项目API版本>=6.0.2(22),在build-profile.json5中配置正确的compileSdkVersion,运行ohpm install安装依赖。

**问题2: 类型定义错误**
```
Error: Property 'SuperPrivacyMode' does not exist on type 'typeof superPrivacyMode'
```
**解决方法**: 确认API版本满足要求,检查导入语句`import { superPrivacyMode } from '@kit.DeviceSecurityKit';`,清理项目缓存并重新编译。

**问题3: 运行时错误1006200005**
```
Error: This device is not support SuperPrivacy
```
**解决方法**: 确认设备支持超级隐私模式(设置>隐私和安全>超级隐私模式),在不支持设备上提供降级方案或隐藏功能入口。

**问题4: 回调函数类型不匹配**
```
Error: Argument of type 'xxx' is not assignable to parameter of type 'Callback<SuperPrivacyPolicyInfo>'
```
**解决方法**: 确保回调函数参数类型正确,使用`Callback<SuperPrivacyPolicyInfo>`而非`any`类型。

## 常见问题与解决方法

### Q1: 如何判断设备是否支持超级隐私模式?
**解决方法**:
- 调用getSuperPrivacyMode()并捕获错误码1006200005
- 在设备上检查"设置 > 隐私和安全 > 超级隐私模式"选项是否存在
- 使用try-catch处理不支持的情况,提供降级方案

### Q2: 订阅后为什么收不到回调?
**可能原因**: 订阅失败、设备不支持、回调函数被覆盖
**解决方法**:
- 使用getSuperPrivacyMode()确认设备支持
- 检查订阅是否成功(查看日志)
- 手动触发超级隐私模式状态变化(在设置中切换)
- 确认回调函数没有被重复订阅覆盖

### Q3: 取消订阅失败怎么办?
**原因**: 提供的回调函数与订阅时不一致
**解决方法**:
- 确保取消订阅时使用与订阅时相同的回调函数引用
- 不要使用匿名函数,应使用已定义的函数变量

### Q4: 超级隐私模式管控的器件范围是什么?
**解决方法**:
- 当前版本支持: 位置、相机、麦克风
- 后续版本可能新增其他敏感器件
- 通过返回的superPrivacyPolicies对象获取具体器件管控状态

### Q5: 如何在应用退出时确保取消订阅?
**解决方法**:
- 在UIAbility的onDestroy中取消订阅
- 在页面的aboutToDisappear中取消订阅
- 遵循"谁订阅谁取消"原则

### Q6: 如何避免重复订阅?
**解决方法**:
```typescript
let isSubscribed = false;

function safeSubscribe(): void {
  if (isSubscribed) {
    hilog.warn(DOMAIN, TAG, 'Already subscribed, skip');
    return;
  }
  try {
    superPrivacyMode.on('superPrivacyModeChange', superPrivacyChangedCallback);
    isSubscribed = true;
  } catch (error) {
    hilog.error(DOMAIN, TAG, `Subscribe failed: ${error}`);
  }
}
```

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success|failed",
  "operation": "query_mode|query_policies|subscribe_mode|subscribe_policy|unsubscribe",
  "superPrivacyMode": "OFF|ON_WHEN_FOLDED|ALWAYS_ON",
  "superPrivacyPolicies": {
    "camera": "enabled|disabled",
    "microphone": "enabled|disabled",
    "location": "enabled|disabled"
  },
  "deviceSupport": true,
  "apiUsed": [
    "superPrivacyMode.getSuperPrivacyMode()",
    "superPrivacyMode.getSuperPrivacyPolicies()",
    "superPrivacyMode.on('superPrivacyModeChange', callback)",
    "superPrivacyMode.off('superPrivacyModeChange', callback)",
    "superPrivacyMode.onSuperPrivacyModeOrPolicyChange(callback)",
    "superPrivacyMode.offSuperPrivacyModeOrPolicyChange(callback)"
  ],
  "errorCode": null,
  "errorMessage": null
}
```

## 参考文档

- [API参考 - SuperPrivacyMode](references/devicesecurity-superprivacymode-api.md)
- [API开发指南 - 查询超级隐私模式状态场景](references/devicesecurity-getsuperprivacymode.md)
- [API开发指南 - 订阅超级隐私模式状态改变事件场景](references/devicesecurity-subscribe-superprivacymode.md)
- [ArkTS API错误码](references/devicesecurity-arktsapi-errcode-superprivacy.md)

## 完整示例代码

- [查询超级隐私模式管控策略示例](assets/example_getsuperprivacypolicies.ets): getSuperPrivacyPolicies完整示例,含错误处理和降级方案
- [查询超级隐私模式状态完整管理器](assets/super_privacy_mode_full.ets): 单例模式管理器,含查询和订阅on/off superPrivacyModeChange
- [订阅管控策略改变事件示例](assets/subscribe_super_privacy_policy.ets): onSuperPrivacyModeOrPolicyChange订阅与生命周期管理
- [页面生命周期订阅示例](assets/superprivacymode-page-lifecycle.ets): ArkUI组件中订阅/取消订阅on('superPrivacyModeChange')
