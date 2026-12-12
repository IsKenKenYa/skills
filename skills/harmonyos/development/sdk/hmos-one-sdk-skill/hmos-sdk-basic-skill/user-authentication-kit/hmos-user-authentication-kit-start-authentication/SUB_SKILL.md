---
name: hmos-user-authentication-kit-start-authentication
description: 发起用户身份认证请求并获取认证结果，支持人脸/指纹/锁屏口令单一或组合认证，挑战值最大32字节，认证可信等级ATL1-ATL4，适用于支付、登录、设备解锁场景
---

# 发起认证技能

## 功能描述

本技能用于发起用户身份认证请求，通过统一用户认证控件完成身份认证交互，并获取认证结果。支持人脸认证、指纹认证、锁屏口令认证及其组合认证方式，可配置认证可信等级和复用解锁认证结果功能。

**核心能力**：
- 获取UserAuthInstance认证对象
- 配置认证参数（挑战值、认证类型、认证可信等级）
- 配置认证控件界面参数
- 订阅认证结果回调
- 启动认证流程
- 处理认证成功/失败结果

**技术特点**：
- 使用统一用户认证控件，保护用户生物特征信息
- 支持多种认证类型组合（人脸+指纹+锁屏口令）
- 支持复用设备解锁认证结果（API 12+）
- 支持模应用弹窗方式（2in1设备，API 18+）
- 支持认证冻结状态查询（API 22+）

## 使用场景

### 触发词
- "发起用户认证"
- "启动身份认证"
- "用户身份验证"
- "生物特征认证"
- "人脸认证"
- "指纹认证"
- "锁屏口令认证"

### 能做
- 发起单一认证类型（人脸/指纹/锁屏口令）
- 发起组合认证（人脸+指纹+锁屏口令）
- 配置认证可信等级（ATL1/ATL2/ATL3/ATL4）
- 复用设备解锁认证结果
- 以模应用方式发起认证（2in1设备）
- 获取认证令牌信息
- 查询认证冻结状态

### 绝不做
- 不处理认证类型未注册的场景（需先引导用户注册凭据）
- 不在无权限情况下发起认证（必须申请ohos.permission.ACCESS_BIOMETRIC权限）
- 不在后台发起认证（仅系统应用可申请USER_AUTH_FROM_BACKGROUND权限，API 20+）
- 不重复使用已完成的UserAuthInstance对象（每个实例只能认证一次）
- 不跳过认证控件直接获取认证结果

### 补充
- 认证控件标题不支持空字符串，最大长度500字符
- 导航按钮文本最大长度60字符，仅在单指纹、单人脸场景支持（API 10-17），人脸+指纹场景从API 18开始支持
- 挑战值最大长度32字节，可传Uint8Array([])
- 认证可信等级划分原则参见认证可信等级划分原则
- 每个UserAuthInstance只能进行一次认证，再次认证需重新获取实例

## 调用规范和规则

### 输入约束
- 挑战值长度：最大32字节，类型为Uint8Array
- 认证类型：必须指定至少一种（PIN/FACE/FINGERPRINT）
- 认证可信等级：必须指定（ATL1/ATL2/ATL3/ATL4）
- 控件标题：非空字符串，最大500字符
- 导航按钮文本（可选）：最大60字符
- 复用解锁时长（可选）：大于0，最大MAX_ALLOWABLE_REUSE_DURATION（300000毫秒）

### 执行约束
- 最大认证耗时：无固定限制，依赖用户交互
- 每个UserAuthInstance实例只能认证一次
- 必须订阅认证结果回调后才能启动认证
- 必须申请ohos.permission.ACCESS_BIOMETRIC权限
- API version要求：核心接口从API 10开始，复用功能从API 12开始，模应用方式从API 18开始

### 内容约束
- 禁止使用已完成的UserAuthInstance对象再次认证
- 禁止在未订阅回调的情况下启动认证
- 禁止传递空字符串作为控件标题
- 禁止传递无效的认证可信等级
- 禁止在后台发起认证（非系统应用）

### 降级约束
- 认证类型不支持：提示用户该设备不支持该认证类型，建议使用其他认证方式
- 凭据未注册：提示用户先注册对应凭据（人脸/指纹/锁屏口令）
- 权限不足：提示用户申请ohos.permission.ACCESS_BIOMETRIC权限
- 认证冻结：提示用户认证已冻结，需等待冻结时间结束或使用PIN解锁（永久冻结）
- 认证取消：提示用户认证已取消，可重新发起认证

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查是否已申请ohos.permission.ACCESS_BIOMETRIC权限
2. 检查目标认证类型是否已注册凭据（可通过getEnrolledState查询）
3. 检查认证是否处于冻结状态（可通过getAuthLockState查询，API 22+）
4. 检查设备是否支持目标认证类型

**参数准备**：
```typescript
import { userAuth } from '@kit.UserAuthenticationKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';

// 生成挑战值（防重放攻击）
const rand = cryptoFramework.createRandom();
const len: number = 16;
let randData: Uint8Array | null = null;
let retryCount = 0;
while(retryCount < 3) {
  randData = rand?.generateRandomSync(len)?.data;
  if(randData) {
    break;
  }
  retryCount++;
}
if(!randData) {
  console.error('Failed to generate challenge');
  return;
}

// 配置认证参数
const authParam: userAuth.AuthParam = {
  challenge: randData,
  authType: [userAuth.UserAuthType.PIN, userAuth.UserAuthType.FACE, userAuth.UserAuthType.FINGERPRINT],
  authTrustLevel: userAuth.AuthTrustLevel.ATL3,
};

// 配置认证界面
const widgetParam: userAuth.WidgetParam = {
  title: '请进行身份认证',
};
```

### 步骤2：获取认证对象

**示例代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  const userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
  console.info('get userAuth instance successfully');
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`getUserAuthInstance failed, code: ${err?.code}, message: ${err?.message}`);
  // 处理错误
  switch(err?.code) {
    case 12500005:
      console.error('认证类型不支持');
      break;
    case 12500006:
      console.error('认证可信等级不支持');
      break;
    default:
      console.error('未知错误');
  }
}
```

### 步骤3：订阅认证结果

**示例代码**：
```typescript
userAuthInstance.on('result', {
  onResult: (result: userAuth.UserAuthResult) => {
    try {
      console.info(`userAuthInstance callback result = ${JSON.stringify(result)}`);
      
      // 处理认证结果
      if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
        console.info('认证成功');
        console.info(`认证类型: ${result.authType}`);
        console.info(`认证令牌: ${result.token}`);
        // 认证成功后的业务逻辑
      } else {
        console.error(`认证失败，错误码: ${result.result}`);
        // 认证失败的处理逻辑
      }
      
      // 取消订阅
      userAuthInstance.off('result');
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`onResult failed, code: ${err?.code}, message: ${err?.message}`);
    }
  }
});
console.info('subscribe auth result successfully');
```

### 步骤4：启动认证

**示例代码**：
```typescript
try {
  userAuthInstance.start();
  console.info('auth start successfully');
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`auth start failed, code: ${err?.code}, message: ${err?.message}`);
  
  // 处理启动错误
  switch(err?.code) {
    case 201:
      console.error('权限不足，请申请ohos.permission.ACCESS_BIOMETRIC权限');
      break;
    case 12500009:
      console.error('认证已冻结，请等待冻结时间结束');
      break;
    case 12500010:
      console.error('凭据未注册，请先注册认证凭据');
      break;
    default:
      console.error('未知错误');
  }
}
```

### 步骤5：错误处理

**完整错误处理代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

function handleAuthError(errorCode: number): void {
  switch(errorCode) {
    case 201:
      console.error('权限不足。可能原因：1.未申请ohos.permission.ACCESS_BIOMETRIC权限；2.非系统应用尝试在后台发起认证');
      break;
    case 401:
      console.error('参数错误。可能原因：1.必填参数未指定；2.参数类型错误；3.参数验证失败');
      break;
    case 12500002:
      console.error('通用操作错误');
      break;
    case 12500003:
      console.error('认证已取消');
      break;
    case 12500005:
      console.error('认证类型不支持');
      break;
    case 12500006:
      console.error('认证可信等级不支持');
      break;
    case 12500009:
      console.error('认证已冻结');
      break;
    case 12500010:
      console.error('凭据未注册');
      break;
    case 12500011:
      console.error('已切换到自定义认证流程');
      break;
    case 12500013:
      console.error('PIN已过期');
      break;
    default:
      console.error(`未知错误，错误码: ${errorCode}`);
  }
}
```

### 步骤6：降级处理

**降级处理代码**：
```typescript
async function fallbackAuthentication(): Promise<void> {
  try {
    // 尝试使用更低的认证可信等级
    const fallbackAuthParam: userAuth.AuthParam = {
      challenge: randData,
      authType: [userAuth.UserAuthType.PIN],
      authTrustLevel: userAuth.AuthTrustLevel.ATL1,
    };
    
    const fallbackWidgetParam: userAuth.WidgetParam = {
      title: '请输入密码',
    };
    
    const fallbackInstance = userAuth.getUserAuthInstance(fallbackAuthParam, fallbackWidgetParam);
    
    fallbackInstance.on('result', {
      onResult: (result: userAuth.UserAuthResult) => {
        if (result.result === userAuth.UserAuthResultCode.SUCCESS) {
          console.info('降级认证成功');
        } else {
          console.error('降级认证失败，请手动操作');
        }
        fallbackInstance.off('result');
      }
    });
    
    fallbackInstance.start();
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`降级认证失败: ${err?.message}`);
    console.warn('所有认证方式失败，请用户手动操作或联系管理员');
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限不足 | 申请ohos.permission.ACCESS_BIOMETRIC权限；系统应用可申请USER_AUTH_FROM_BACKGROUND权限在后台认证 |
| 401 | 参数错误 | 检查必填参数是否指定；检查参数类型；检查参数验证规则 |
| 12500002 | 通用操作错误 | 检查系统状态，重试操作 |
| 12500003 | 认证已取消 | 用户主动取消认证，可重新发起认证 |
| 12500005 | 认证类型不支持 | 检查设备是否支持该认证类型；使用其他认证类型 |
| 12500006 | 认证可信等级不支持 | 检查设备是否支持该认证可信等级；使用更低的认证可信等级 |
| 12500009 | 认证已冻结 | 等待冻结时间结束；永久冻结需使用PIN认证解锁 |
| 12500010 | 凭据未注册 | 引导用户先注册对应凭据（人脸/指纹/锁屏口令） |
| 12500011 | 已切换到自定义认证流程 | 使用自定义认证流程处理 |
| 12500013 | PIN已过期 | 引导用户更新PIN码 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.UserAuthenticationKit": "API 10+",
    "@kit.CryptoArchitectureKit": "API 10+",
    "@kit.BasicServicesKit": "API 10+"
  }
}
```

### 权限配置
在module.json5中添加权限声明：
```json
{
  "module": {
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

### 环境要求
- HarmonyOS API version：≥ 10（核心功能）
- 复用解锁认证结果：≥ API 12
- 模应用方式：≥ API 18（仅2in1设备）
- 认证冻结状态查询：≥ API 22
- 编译验证：本技能示例代码已在 DevEco Studio 6.1.1（API 24，HarmonyOS 6.1.1(24) SDK）下编译通过，产物为 `entry-default-unsigned.hap`，无 ArkTS 编译错误。建议目标工程 `compileSdkVersion` ≥ 10 即可使用核心认证接口。

### 常见编译问题

**问题1：权限未声明**
```
Error: Permission denied. Code is 201
```
**解决方法**：在module.json5中添加ohos.permission.ACCESS_BIOMETRIC权限声明

**问题2：导入模块失败**
```
Error: Cannot find module '@kit.UserAuthenticationKit'
```
**解决方法**：确保HarmonyOS SDK版本≥ API 10，检查项目配置

**问题3：参数类型错误**
```
Error: Parameter error. Code is 401
```
**解决方法**：检查参数类型，确保challenge为Uint8Array，authType为数组，authTrustLevel为枚举值

**问题4：认证类型不支持**
```
Error: Authentication type is not supported. Code is 12500005
```
**解决方法**：检查设备是否支持目标认证类型，使用getEnrolledState查询凭据注册状态

### ArkTS 严格模式注意事项（编译验证补充）

> 以下内容基于在 API 24（DevEco 6.1.1）下将示例代码集成到工程入口页面并编译通过的实际验证，记录若干 ArkTS 严格模式下的健壮性写法，供开发者参考。

- **挑战值生成的可选链写法**：`cryptoFramework.createRandom()` 返回非空 `Random`，`rand?.generateRandomSync(len)?.data` 属防御性可选链写法，可编译通过；建议保留重试循环（最多3次）并在拿到 `randData` 后做空值判断，避免后续 `AuthParam.challenge` 传入 `undefined`。
- **`result.token` 访问**：`UserAuthResult.token` 类型为 `Uint8Array`，读取长度时建议使用 `result.token ? result.token.length : 0` 或 `result.token?.length`，避免在认证失败（token 可能为空）时出现空指针。
- **回调内更新 `@State`**：`userAuthInstance.on('result', { onResult: (result) => {...} })` 的回调为箭头函数，`this` 指向所属 `@Component` 实例，可直接通过 `this.authResult = ...` 更新状态并触发刷新；切勿改写为普通 `function`，否则 `this` 丢失。
- **日志建议**：示例中使用 `console.info/error` 便于演示；生产代码建议改用 `@kit.PerformanceAnalysisKit` 的 `hilog`，便于按级别过滤与问题定位。
- **`UserAuthInstance` 一次性使用**：每个实例只能 `start()` 一次并在 `onResult` 回调中 `off('result')` 取消订阅；再次认证必须重新 `userAuth.getUserAuthInstance(authParam, widgetParam)` 获取新实例，复用旧实例会抛错。

## 常见问题与解决方法

### Q1：认证控件标题为空导致失败
**原因**：控件标题不支持空字符串，必须传入非空字符串
**解决方法**：
- 传入有效的标题字符串，建议传入认证目的（如"用于支付"、"登录应用"）
- 标题最大长度500字符，避免超长

### Q2：挑战值生成失败
**原因**：cryptoFramework.createRandom()生成随机数失败
**解决方法**：
- 添加重试机制（建议最多3次）
- 检查CryptoArchitectureKit是否可用
- 可传入Uint8Array([])作为空挑战值

### Q3：认证冻结无法继续认证
**原因**：认证失败次数过多触发冻结机制
**解决方法**：
- 等待冻结时间结束（临时冻结）
- 永久冻结需使用PIN认证解锁
- 使用getAuthLockState查询冻结状态（API 22+）

### Q4：凭据未注册导致认证失败
**原因**：用户未注册人脸/指纹/锁屏口令凭据
**解决方法**：
- 使用getEnrolledState查询凭据注册状态
- 引导用户先在系统设置中注册对应凭据
- 降级使用其他已注册的认证类型

### Q5：复用解锁认证结果失败
**原因**：复用参数配置错误或超出有效时长
**解决方法**：
- 检查reuseMode和reuseDuration参数
- reuseDuration必须>0且≤MAX_ALLOWABLE_REUSE_DURATION（300000毫秒）
- 确保设备解锁认证在有效时长内

### Q6：模应用方式在非2in1设备失败
**原因**：uiContext参数仅在2in1设备有效
**解决方法**：
- 检查设备类型，仅在2in1设备传入uiContext参数
- 其他设备类型不传入uiContext，使用默认模系统方式
- 确保uiContext为有效的Context对象

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success/failed",
  "authResult": {
    "result": "SUCCESS/FAILED",
    "authType": "PIN/FACE/FINGERPRINT",
    "token": "Uint8Array认证令牌",
    "enrolledState": {
      "credentialDigest": "凭据摘要",
      "credentialCount": "凭据数量"
    }
  },
  "apiUsed": [
    "userAuth.getUserAuthInstance",
    "userAuthInstance.on('result')",
    "userAuthInstance.start",
    "userAuthInstance.off('result')"
  ],
  "authParams": {
    "challenge": "挑战值",
    "authType": ["认证类型列表"],
    "authTrustLevel": "认证可信等级"
  },
  "widgetParams": {
    "title": "控件标题",
    "navigationButtonText": "导航按钮文本",
    "uiContext": "Context对象"
  }
}
```

## 参考文档

- [发起认证开发指导](references/start-authentication.md)
- [用户认证API参考](references/js-apis-useriam-userauth.md)
- [认证可信等级划分原则](references/user-authentication-overview.md)
- [申请权限](references/prerequisites.md)
- [切换自定义认证](references/apply-custom-authentication.md)

## 完整示例代码

- [ArkTS示例-基础认证](assets/example_basic_auth.ets)
- [ArkTS示例-复用解锁认证](assets/example_reuse_unlock.ets)
- [ArkTS示例-模应用方式](assets/example_modal_app.ets)
- [完整项目示例](https://gitcode.com/openharmony/applications_app_samples/blob/master/code/DocsSample/UserAuthentication)
