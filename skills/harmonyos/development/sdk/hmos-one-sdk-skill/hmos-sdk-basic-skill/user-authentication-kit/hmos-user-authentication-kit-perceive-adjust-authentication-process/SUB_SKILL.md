---
name: hmos-user-authentication-kit-perceive-adjust-authentication-process
description: 感知和调整用户身份认证过程，支持订阅认证中间状态和跳过禁用生物认证，适用于支付、登录等高安全场景，API version 20开始支持
---

# 感知和调整认证过程技能

## 功能描述

从API version 20开始，在应用发起身份认证时，可通过接口调整认证过程，以及感知认证过程。本技能提供以下核心能力：

**调整认证过程**：应用发起认证时通过AuthParam参数的skipLockedBiometricAuth属性控制是否跳过已禁用的生物认证。true表示生物认证冻结时自动跳过倒计时界面直接切换到其他方式的认证；false表示不跳过；默认为false。

**感知认证过程**：通过on('authTip')接口注册回调来获取认证过程中控件的拉起和退出提示，以及认证过程中用户的每一次认证失败结果。正确的顺序为先通过on注册回调，再通过start发起认证，start成功发起认证后on注册的回调才会收到信息。

## 使用场景

### 触发词
- "感知认证过程"
- "调整认证过程"
- "跳过禁用认证"
- "订阅认证状态"
- "认证中间状态"
- "用户认证提示"

### 能做
- 订阅身份认证过程中的提示信息（控件拉起、退出、认证失败）
- 获取认证过程中用户的每一次认证失败结果
- 控制是否跳过已禁用的生物认证方式
- 自动切换到其他可用的认证方式
- 实时感知认证状态变化
- 取消订阅认证过程中的提示信息

### 绝不做
- 不适用于API version 20以下版本（skipLockedBiometricAuth和on('authTip')从API version 20开始支持）
- 不适用于不需要认证过程感知的简单认证场景
- 不支持在没有生物认证凭据的情况下跳过
- 不能替代认证结果处理（需要配合on('result')使用）
- 不处理认证类型不支持的情况（需要提前检查）

### 补充
- **权限要求**：需要申请ohos.permission.ACCESS_BIOMETRIC权限
- **API版本**：skipLockedBiometricAuth和on('authTip')接口从API version 20开始支持
- **调用顺序**：必须先订阅回调（on），再发起认证（start），顺序不可颠倒
- **实例限制**：每个UserAuthInstance只能进行一次认证，需要再次认证时必须重新获取UserAuthInstance
- **认证类型**：支持PIN（锁屏口令）、FACE（人脸）、FINGERPRINT（指纹）三种认证类型
- **认证可信等级**：支持ATL1（低）、ATL2（中）、ATL3（高）、ATL4（极高）四个等级

## 调用规范和规则

### 输入约束
- **挑战值长度**：challenge最大长度为32字节，可传Uint8Array([])
- **认证类型列表**：authType至少指定一种认证类型（PIN/FACE/FINGERPRINT）
- **认证可信等级**：authTrustLevel必须为ATL1/ATL2/ATL3/ATL4之一
- **标题长度**：WidgetParam的title最大长度为500字符，不支持空字串
- **skipLockedBiometricAuth**：可选参数，默认为false

### 执行约束
- **认证实例限制**：每个UserAuthInstance只能进行一次认证
- **订阅顺序**：必须先调用on订阅回调，再调用start发起认证
- **取消订阅时机**：认证完成后应调用off取消订阅
- **最大重试次数**：认证失败时最大重试次数为5次
- **冻结时长**：临时冻结时长由系统决定，永久冻结时长为PERMANENT_LOCKOUT_DURATION（0x7fffffff毫秒）

### 内容约束
- **禁止伪造挑战值**：challenge必须使用真实随机数，不能使用固定值
- **禁止跳过权限检查**：必须在module.json5中声明ohos.permission.ACCESS_BIOMETRIC权限
- **禁止修改认证结果**：不能篡改认证返回的token信息
- **禁止并发认证**：同一UserAuthInstance不能并发调用多次start

### 降级约束
- **权限不足**：提示用户授权ohos.permission.ACCESS_BIOMETRIC权限
- **认证类型不支持**：切换到支持的认证类型或提示用户设备不支持
- **凭据未注册**：提示用户先注册相应的认证凭据（如人脸、指纹）
- **认证冻结**：根据skipLockedBiometricAuth参数决定是否跳过或等待冻结解除
- **无可切换认证**：当所有认证方式都被禁用时，返回认证冻结错误码并关闭控件

## 调用流程和步骤

### 步骤1：准备阶段

**权限申请**：
在module.json5文件中声明权限：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_BIOMETRIC"
      }
    ]
  }
}
```

**随机挑战值生成**：
```typescript
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

function getRandData(): Uint8Array | null {
  const rand = cryptoFramework.createRandom();
  const len: number = 16;
  let randData: Uint8Array | null = null;
  let retryCount = 0;
  
  while (retryCount < 3) {
    randData = rand?.generateRandomSync(len)?.data;
    if (randData) {
      break;
    }
    retryCount++;
  }
  
  if (!randData) {
    console.error('Failed to generate random data after 3 retries');
    return null;
  }
  
  return randData;
}
```

### 步骤2：配置认证参数和创建认证对象

**设置认证参数**：
```typescript
import { userAuth } from '@kit.UserAuthenticationKit';

const authParam: userAuth.AuthParam = {
  challenge: randData, // 随机挑战值，最大32字节
  authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT], // 认证类型列表
  authTrustLevel: userAuth.AuthTrustLevel.ATL3, // 认证可信等级
  skipLockedBiometricAuth: true // 跳过已禁用的生物认证
};
```

**配置认证界面**：
```typescript
const widgetParam: userAuth.WidgetParam = {
  title: '请进行身份认证', // 认证界面标题，最大500字符
  // navigationButtonText: '使用其他方式', // 可选：导航按键文本，最大60字符
  // uiContext: context // 可选：模应用方式显示（仅2in1设备）
};
```

**获取认证对象**：
```typescript
const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
console.info('Get userAuth instance successfully');
```

### 步骤3：订阅认证中间状态

**订阅认证提示信息**：
```typescript
userAuthInstance.on('authTip', (authTipInfo: userAuth.AuthTipInfo) => {
  console.info(`AuthTip callback received: ${JSON.stringify(authTipInfo)}`);
  
  // 处理不同的认证中间状态
  switch (authTipInfo.tipCode) {
    case userAuth.UserAuthTipCode.WIDGET_LOADED:
      console.info('Authentication widget loaded');
      break;
    case userAuth.UserAuthTipCode.WIDGET_RELEASED:
      console.info('Authentication widget released');
      break;
    case userAuth.UserAuthTipCode.COMPARE_FAILURE:
      console.info('Authentication failed: compare failure');
      break;
    case userAuth.UserAuthTipCode.COMPARE_FAILURE_WITH_FROZEN:
      console.info('Authentication failed and triggered lockout');
      break;
    case userAuth.UserAuthTipCode.TEMPORARILY_LOCKED:
      console.info('Authentication temporarily locked');
      break;
    case userAuth.UserAuthTipCode.PERMANENTLY_LOCKED:
      console.info('Authentication permanently locked');
      break;
    case userAuth.UserAuthTipCode.TIMEOUT:
      console.info('Authentication timeout');
      break;
    default:
      console.info(`Unknown tip code: ${authTipInfo.tipCode}`);
  }
});
console.info('AuthTip subscription successful');
```

**订阅认证结果**（可选，用于获取最终认证结果）：
```typescript
userAuthInstance.on('result', {
  onResult(result: userAuth.UserAuthResult) {
    console.info(`AuthResult: ${JSON.stringify(result)}`);
    
    if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
      console.info('Authentication successful');
      console.info(`AuthType: ${result.authType}`);
      console.info(`Token: ${result.token}`);
      
      // 认证成功后取消订阅
      userAuthInstance.off('result');
      userAuthInstance.off('authTip');
    } else {
      console.error(`Authentication failed with error code: ${result.result}`);
    }
  }
});
```

### 步骤4：发起认证

**启动认证**：
```typescript
userAuthInstance.start();
console.info('Authentication started successfully');
```

### 步骤5：取消认证和取消订阅

**取消认证**（可选，在需要时调用）：
```typescript
userAuthInstance.cancel();
console.info('Authentication canceled successfully');
```

**取消订阅认证提示**：
```typescript
userAuthInstance.off('authTip');
console.info('AuthTip subscription canceled successfully');
```

### 步骤6：错误处理

**完整的错误处理示例**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  const randData = getRandData();
  if (!randData) {
    console.error('Failed to generate random challenge');
    return;
  }
  
  const authParam: userAuth.AuthParam = {
    challenge: randData,
    authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
    authTrustLevel: userAuth.AuthTrustLevel.ATL3,
    skipLockedBiometricAuth: true
  };
  
  const widgetParam: userAuth.WidgetParam = {
    title: '请进行身份认证'
  };
  
  const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
  
  userAuthInstance.on('authTip', (authTipInfo: userAuth.AuthTipInfo) => {
    console.info(`AuthTip: ${authTipInfo.tipType} - ${authTipInfo.tipCode}`);
  });
  
  userAuthInstance.on('result', {
    onResult(result: userAuth.UserAuthResult) {
      if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
        console.info('Authentication successful');
        userAuthInstance.off('result');
        userAuthInstance.off('authTip');
      } else {
        console.error(`Authentication failed: ${result.result}`);
      }
    }
  });
  
  userAuthInstance.start();
  
} catch (error) {
  const err: BusinessError = error as BusinessError;
  
  switch (err.code) {
    case 201:
      console.error('Permission denied: ohos.permission.ACCESS_BIOMETRIC not granted');
      break;
    case 401:
      console.error('Parameter error: invalid parameter type or value');
      break;
    case 12500002:
      console.error('General operation error');
      break;
    case 12500005:
      console.error('Authentication type not supported');
      break;
    case 12500006:
      console.error('Authentication trust level not supported');
      break;
    case 12500009:
      console.error('Authentication is locked out');
      break;
    case 12500010:
      console.error('Credential not enrolled');
      break;
    default:
      console.error(`Unknown error: ${err.code} - ${err.message}`);
  }
}
```

### 步骤7：降级处理

**降级方案示例**：
```typescript
async function performAuthenticationWithFallback(): Promise<void> {
  try {
    // 主方案：使用多种认证类型，跳过禁用认证
    const authParam: userAuth.AuthParam = {
      challenge: getRandData(),
      authType: [userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT, userAuth.UserAuthType.PIN],
      authTrustLevel: userAuth.AuthTrustLevel.ATL3,
      skipLockedBiometricAuth: true
    };
    
    const widgetParam: userAuth.WidgetParam = {
      title: '请进行身份认证'
    };
    
    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
    userAuthInstance.on('authTip', handleAuthTip);
    userAuthInstance.on('result', handleAuthResult);
    userAuthInstance.start();
    
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    
    if (err.code === 12500010) {
      // 降级方案1：凭据未注册，提示用户先注册凭据
      console.warn('Credential not enrolled, please register first');
      promptUserToEnrollCredential();
      
    } else if (err.code === 12500005) {
      // 降级方案2：认证类型不支持，仅使用PIN认证
      console.warn('Biometric auth not supported, fallback to PIN only');
      performPinOnlyAuthentication();
      
    } else if (err.code === 201) {
      // 降级方案3：权限不足，请求权限
      console.warn('Permission denied, requesting permission');
      requestBiometricPermission();
      
    } else {
      // 最终降级：无法完成认证，提示用户
      console.error('Authentication failed, cannot proceed');
      showAuthenticationFailureMessage();
    }
  }
}

// 降级方案函数示例
function performPinOnlyAuthentication(): void {
  try {
    const authParam: userAuth.AuthParam = {
      challenge: getRandData(),
      authType: [userAuth.UserAuthType.PIN],
      authTrustLevel: userAuth.AuthTrustLevel.ATL2,
      skipLockedBiometricAuth: false
    };
    
    const widgetParam: userAuth.WidgetParam = {
      title: '请输入密码'
    };
    
    const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
    userAuthInstance.on('result', handleAuthResult);
    userAuthInstance.start();
    
  } catch (error) {
    console.error('PIN authentication fallback failed');
  }
}
```

## 错误码说明

> 提示：`result.result` 为 `number` 类型，可直接与下列 `UserAuthResultCode` 枚举成员（同为 number）比较。**切勿自行臆造成员名**，如 `NOT_SUPPORT` 不存在，正确为 `TYPE_NOT_SUPPORT`。

| 错误码ID | UserAuthResultCode 成员 | 错误信息 | 说明 | 解决方法 |
|---------|------------------------|---------|------|---------|
| 201 | （非枚举，系统权限错误） | Permission denied | 权限被拒绝，缺少ohos.permission.ACCESS_BIOMETRIC权限 | 在module.json5中声明ohos.permission.ACCESS_BIOMETRIC权限，并引导用户授权 |
| 401 | （非枚举，参数错误） | Parameter error | 参数错误，参数类型不正确或参数值不合法 | 检查AuthParam和WidgetParam参数是否符合规范，确保challenge、authType、authTrustLevel等参数正确 |
| 12500000 | SUCCESS | 执行成功 | 认证成功 | 正常流程，使用 result.token 进行后续安全操作 |
| 12500001 | FAIL | Authentication failed | 认证失败，用户输入与注册凭据不匹配 | 提示用户重试，记录失败次数 |
| 12500002 | GENERAL_ERROR | General operation error | 通用操作错误，系统内部错误 | 检查系统状态，重启应用或设备，如持续出现联系技术支持 |
| 12500003 | CANCELED | Authentication canceled | 认证被取消，用户主动取消或系统取消认证 | 正常情况，可重新发起认证或提示用户 |
| 12500004 | TIMEOUT | Authentication timeout | 认证超时 | 提示用户超时，可重新发起认证 |
| 12500005 | TYPE_NOT_SUPPORT | The authentication type is not supported | 认证类型不支持，设备不支持指定的认证类型 | 检查设备支持的认证类型，使用支持的类型或提示用户设备不支持 |
| 12500006 | TRUST_LEVEL_NOT_SUPPORT | The authentication trust level is not supported | 认证可信等级不支持，设备不支持指定的认证等级 | 降低认证可信等级（如从ATL3降至ATL2），或检查设备安全能力 |
| 12500009 | LOCKED | Authentication is locked out | 认证被冻结，认证尝试次数过多导致临时或永久冻结 | 等待冻结解除（临时冻结），或使用PIN解锁（永久冻结），或使用skipLockedBiometricAuth跳过 |
| 12500010 | NOT_ENROLLED | The type of credential has not been enrolled | 凭据未注册，用户未注册指定的认证凭据 | 提示用户先注册相应的认证凭据（人脸、指纹等），或切换到已注册的认证类型 |
| 12500011 | CANCELED_FROM_WIDGET | Switched to the customized authentication process | 用户取消系统认证方式，选择应用自定义认证 | 正常情况，系统切换到自定义认证，按自定义流程处理 |
| 12500013 | PIN_EXPIRED | Operation failed because of PIN expired | PIN过期，锁屏口令已过期 | 提示用户更新PIN码，引导用户到系统设置更新 |

**认证中间状态错误码（UserAuthTipCode）**：

| 状态码 | 状态值 | 说明 | 处理建议 |
|-------|--------|------|---------|
| COMPARE_FAILURE | 1 | 认证失败，用户输入与注册凭据不匹配 | 提示用户重新尝试，记录失败次数 |
| TIMEOUT | 2 | 认证超时，认证时间超过限制 | 提示用户超时，可重新发起认证 |
| TEMPORARILY_LOCKED | 3 | 临时冻结，认证失败次数过多导致临时冻结 | 提示用户等待冻结解除，或使用skipLockedBiometricAuth跳过 |
| PERMANENTLY_LOCKED | 4 | 永久冻结，需要PIN认证解锁 | 提示用户使用PIN解锁，或引导用户到系统设置 |
| WIDGET_LOADED | 5 | 身份认证界面加载完毕 | 正常状态，可记录日志或更新UI |
| WIDGET_RELEASED | 6 | 当前的身份认证界面退出 | 正常状态，可进行后续操作（如弹出其他窗口） |
| COMPARE_FAILURE_WITH_FROZEN | 7 | 认证失败并触发了认证冻结 | 提示用户认证失败且已冻结，等待解除或切换方式 |

## 编译和修复问题

### 依赖声明

**module.json5权限配置**：
```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_BIOMETRIC",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**包导入**：
```typescript
import { userAuth } from '@kit.UserAuthenticationKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 环境要求
- **HarmonyOS版本**：API version 20及以上（skipLockedBiometricAuth和on('authTip')从API version 20开始支持）
- **DevEco Studio版本**：5.0及以上
- **设备要求**：支持生物认证（人脸、指纹）的设备，或至少支持PIN认证
- **元服务支持**：从API version 12开始支持在元服务中使用，从API version 20开始支持认证中间状态订阅

### 常见编译问题

**问题1：权限未声明导致编译错误**
```
Error: Permission 'ohos.permission.ACCESS_BIOMETRIC' is not declared in module.json5
```
**解决方法**：在module.json5的requestPermissions数组中添加ohos.permission.ACCESS_BIOMETRIC权限声明。

**问题2：API版本不匹配**
```
Error: Property 'skipLockedBiometricAuth' does not exist on type 'AuthParam'
```
**解决方法**：确保项目编译目标API version为20及以上，检查build-profile.json5中的compileSdkVersion配置。

**问题3：类型导入错误**
```
Error: Cannot find name 'userAuth'
```
**解决方法**：确保正确导入userAuth模块：`import { userAuth } from '@kit.UserAuthenticationKit';`

**问题4：认证实例重复使用**
```
Error: UserAuthInstance can only be used for one authentication session
```
**解决方法**：每个UserAuthInstance只能进行一次认证，需要再次认证时必须重新调用getUserAuthInstance获取新的实例。

**问题5：订阅顺序错误**
```
Warning: Authentication started before callback subscription, callbacks may not receive events
```
**解决方法**：必须先调用on订阅回调，再调用start发起认证，确保订阅顺序正确。

**问题6：UserAuthResultCode 枚举成员名错误（ArkTS 编译报错）**
```
ERROR: Property 'NOT_SUPPORT' does not exist on type 'typeof UserAuthResultCode'.
```
**原因**：开发者容易根据错误码说明表中的"认证类型不支持"想当然地使用 `UserAuthResultCode.NOT_SUPPORT`，但该成员在 SDK 中并不存在。

**解决方法**：使用 SDK 中实际存在的枚举成员名。完整的 `UserAuthResultCode` 成员对照如下（均为 number 类型，可直接与 `result.result` 比较）：

| 成员名 | 值 | 说明 |
|--------|---------|------|
| SUCCESS | 12500000 | 执行成功 |
| FAIL | 12500001 | 认证失败 |
| GENERAL_ERROR | 12500002 | 操作通用错误 |
| CANCELED | 12500003 | 认证取消 |
| TIMEOUT | 12500004 | 认证超时 |
| TYPE_NOT_SUPPORT | 12500005 | 认证类型不支持（注意是 `TYPE_NOT_SUPPORT`，不是 `NOT_SUPPORT`） |
| TRUST_LEVEL_NOT_SUPPORT | 12500006 | 认证等级不支持 |
| BUSY | 12500007 | 系统繁忙 |
| INVALID_PARAMETERS | 12500008 | 参数校验失败（API 20+） |
| LOCKED | 12500009 | 认证器已锁定 |
| NOT_ENROLLED | 12500010 | 用户未录入指定凭据 |
| CANCELED_FROM_WIDGET | 12500011 | 用户取消系统认证方式选择自定义认证 |
| PIN_EXPIRED | 12500013 | 锁屏口令过期 |

**问题7：UserAuthResult.authType 为可选属性（ArkTS 类型错误）**
```
ERROR: Argument of type 'UserAuthType | undefined' is not assignable to parameter of type 'UserAuthType'.
```
**原因**：`UserAuthResult.authType` 在 SDK 类型定义中为可选属性（`UserAuthType | undefined`），认证失败时该字段可能不存在，不能直接作为 `UserAuthType` 类型的参数传递。

**解决方法**：将消费 `result.authType` 的函数参数声明为 `userAuth.UserAuthType | undefined`，并在使用前判空：
```typescript
function useAuthenticationToken(token: Uint8Array | undefined, authType: userAuth.UserAuthType | undefined): void {
  if (!token || authType === undefined) {
    return;
  }
  console.info(`auth type: ${authType}`);
}
```
同理，`result.token` 也为可选，使用前需判空。

**问题8：降级代码违反 ArkTS 严格模式（编译报错）**
```
ERROR: Variable 'lockStates' is not assigned a type annotation.
ERROR: Property 'join' does not exist on type 'UserAuthType[]'.
ERROR: Generic 'Promise' requires 1 type argument.
```
**原因**：ArkTS 严格模式对类型推断比 TS 更严格，示例中常见的几处写法会直接编译失败。

**解决方法**：
- 空数组必须显式标注元素类型，推荐先定义 interface 再声明数组：
  ```typescript
  interface AuthLockStateItem { authType: userAuth.UserAuthType; isLocked: boolean; lockoutDuration: number; }
  const lockStates: AuthLockStateItem[] = [];
  ```
- 枚举数组没有 `.join()` 方法，需先映射为字符串或改用 `.length` 输出。
- `new Promise(...)` 必须带类型参数：`new Promise<void>((resolve: () => void) => setTimeout(resolve, duration))`。
- `.filter` / `.find` 的回调参数需显式标注类型，如 `.filter((authType: userAuth.UserAuthType) => ...)`。

**问题9：调用可能抛异常的 API 未包裹 try-catch（ArkTS 警告）**
```
WARN: Function may throw exceptions. Special handling is required.
```
**原因**：`getUserAuthInstance`、`on`、`off`、`start`、`cancel`、`getAuthLockState`、`getEnrolledState`、`generateRandomSync` 等接口均可能抛出 `BusinessError`，ArkTS 编译器要求调用处有异常处理。

**解决方法**：在调用这些接口的函数体（尤其回调内部、辅助方法）外层补 `try { ... } catch (error) { const err: BusinessError = error as BusinessError; ... }`。主入口 `perceiveAndAdjustAuthentication` 已包裹 try-catch，但 `on('result')`/`on('authTip')` 回调和降级辅助方法内部同样需要。

## 常见问题与解决方法

### Q1：认证中间状态回调未触发
**原因**：
- 订阅顺序错误（先start后on）
- UserAuthInstance未成功发起认证
- 认证过程异常提前结束

**解决方法**：
- 确保调用顺序：先on订阅回调，再start发起认证
- 检查start()调用是否成功，查看日志确认认证已启动
- 检查是否有其他错误导致认证提前结束

### Q2：skipLockedBiometricAuth设置为true但仍然显示冻结界面
**原因**：
- 所有认证类型都被冻结，无可切换的认证方式
- 仅设置了一种认证类型且该类型被冻结
- skipLockedBiometricAuth参数未正确传递

**解决方法**：
- authType列表应包含多种认证类型（如PIN+FACE+FINGERPRINT）
- 当所有认证类型都被冻结时，会返回错误码12500009并关闭控件
- 确认authParam.skipLockedBiometricAuth参数已正确设置为true

### Q3：认证冻结如何解除
**原因**：
- 认证失败次数过多（超过最大尝试次数5次）导致临时或永久冻结

**解决方法**：
- **临时冻结**：等待系统设定的冻结时长（lockoutDuration）自动解除
- **永久冻结**：使用PIN认证解锁，或引导用户到系统设置解锁
- **跳过冻结**：使用skipLockedBiometricAuth=true自动跳过冻结的生物认证

### Q4：如何判断用户是否注册了生物认证凭据
**原因**：
- 调用认证前未检查凭据注册状态，导致错误码12500010

**解决方法**：
- 使用userAuth.getEnrolledState(authType)查询凭据注册状态
- 检查返回的EnrolledState.credentialCount是否大于0
- 提示用户先注册相应凭据，或切换到已注册的认证类型

### Q5：认证成功后token如何使用
**原因**：
- 不清楚认证成功返回的token用途和使用方法

**解决方法**：
- token是认证成功的凭证，可用于后续的安全操作（如支付、数据访问）
- token最大长度1024字节，应安全存储和传输
- token具有时效性，应在有效期内使用
- 具体使用方法参考业务场景的安全要求

### Q6：如何在2in1设备上使用模应用方式认证
**原因**：
- 2in1设备支持模应用方式显示认证对话框，需要特殊配置

**解决方法**：
- 在WidgetParam中传入uiContext参数：`widgetParam.uiContext = context;`
- 获取UIContext：`const uiContext: UIContext = this.getUIContext();`
- 获取Context：`const context: Context | undefined = uiContext.getHostContext();`
- 注意：认证完成后如需弹出其他窗口，应先订阅WIDGET_RELEASED消息

### Q7：认证过程中如何获取剩余尝试次数和冻结时长
**原因**：
- 需要实时监控认证状态，提供用户友好的提示

**解决方法**：
- 使用userAuth.getAuthLockState(authType)查询认证冻结状态（API version 22+）
- 返回AuthLockState包含isLocked、remainingAuthAttempts、lockoutDuration
- remainingAuthAttempts：认证未冻结时的剩余尝试次数（最大5次）
- lockoutDuration：认证冻结时的剩余冻结时间（毫秒）

### Q8：认证失败后如何自动重试
**原因**：
- 用户可能因操作失误导致认证失败，需要自动重试机制

**解决方法**：
- 认证控件本身支持多次尝试（在冻结前）
- 不需要手动实现重试逻辑，用户可在控件内多次尝试
- 监听authTip回调获取每次失败状态
- 达到最大尝试次数后会触发冻结，此时需要等待或切换方式

### Q9：如何复用设备解锁认证结果
**原因**：
- 用户刚解锁设备，希望复用解锁结果避免重复认证

**解决方法**：
- 在AuthParam中设置reuseUnlockResult参数（API version 12+）
- reuseMode：AUTH_TYPE_RELEVANT（与认证类型相关）或AUTH_TYPE_IRRELEVANT（无关）
- reuseDuration：复用有效时长，最大为MAX_ALLOWABLE_REUSE_DURATION（300000毫秒）
- 注意：复用结果可能因凭据变化而失效，需处理相应异常

### Q10：如何区分临时冻结和永久冻结
**原因**：
- 需要根据冻结类型提供不同的用户提示和处理方案

**解决方法**：
- 监听authTip回调，tipCode为TEMPORARILY_LOCKED（3）表示临时冻结
- tipCode为PERMANENTLY_LOCKED（4）表示永久冻结
- 临时冻结：等待lockoutDuration毫秒自动解除
- 永久冻结：需要PIN认证解锁，lockoutDuration为PERMANENT_LOCKOUT_DURATION（0x7fffffff）
- 也可通过getAuthLockState查询冻结状态和时长

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "authResult": {
    "result": "SUCCESS",
    "authType": "FACE",
    "token": "Uint8Array[...]",
    "enrolledState": {
      "credentialDigest": 12345,
      "credentialCount": 1
    }
  },
  "authTipEvents": [
    {
      "tipType": "FACE",
      "tipCode": "WIDGET_LOADED",
      "timestamp": "2026-07-03T14:30:00Z"
    },
    {
      "tipType": "FACE",
      "tipCode": "COMPARE_FAILURE",
      "timestamp": "2026-07-03T14:30:15Z"
    },
    {
      "tipType": "FACE",
      "tipCode": "WIDGET_RELEASED",
      "timestamp": "2026-07-03T14:30:30Z"
    },
    {
      "tipType": "PIN",
      "tipCode": "WIDGET_LOADED",
      "timestamp": "2026-07-03T14:30:35Z"
    },
    {
      "tipType": "PIN",
      "tipCode": "WIDGET_RELEASED",
      "timestamp": "2026-07-03T14:31:00Z"
    }
  ],
  "apiUsed": [
    "userAuth.getUserAuthInstance",
    "UserAuthInstance.on('authTip')",
    "UserAuthInstance.on('result')",
    "UserAuthInstance.start",
    "UserAuthInstance.off('authTip')",
    "UserAuthInstance.off('result')"
  ],
  "skipLockedBiometricAuth": true,
  "authTypesUsed": ["PIN", "FACE", "FINGERPRINT"],
  "authTrustLevel": "ATL3"
}
```

## 参考文档

- [API开发指南：感知和调整认证过程](references/perceive-adjust-authentication-process.md)
- [API参考：@ohos.userIAM.userAuth（用户认证）](references/js-apis-useriam-userauth.md)

**在线文档链接**：
- [开发指南：感知和调整认证过程](references/perceive-adjust-authentication-process.md)
- [API参考：用户认证API](references/js-apis-useriam-userauth.md)

## 完整示例代码

- [ArkTS示例：感知和调整认证过程](assets/perceive-adjust-authentication-process.ets)
- [权限配置示例](assets/module.json5)
- [降级处理示例](assets/authentication-fallback.ets)
