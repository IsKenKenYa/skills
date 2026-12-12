---
name: hmos-health-service-kit-privacy-authorization
description: 管理运动健康服务用户授权(申请/查询/取消授权)+支持Phone/Tablet/Wearable设备+需完成服务申请与init初始化及华为账号登录+适用于健康数据访问权限管理与运动健康应用权限校验场景
---

# 管理用户授权技能

## 功能描述

本技能提供HarmonyOS运动健康服务（Health Service Kit）的用户授权管理功能，支持应用拉起华为账号登录和授权界面，由用户自主授权数据访问权限。覆盖Phone、Tablet、Wearable三类设备的应用开发，包含三个核心功能：

- **用户授权**：拉起授权界面，用户选择授权的数据类型（readDataTypes/writeDataTypes）
- **查询权限**：查询已授权的数据类型读写权限状态
- **取消授权**：取消所有用户授权，撤销数据访问权限

应用所能操作的用户数据，是用户授权和运动健康服务审批通过的数据权限的交集。用户可自主选择授权部分数据权限，不强制全量授权。

## 使用场景

### 触发词
- "运动健康授权" / "申请运动健康权限" - 拉起用户授权界面
- "查询健康权限" / "查询健康数据权限" - 查询已授权的数据类型
- "取消健康授权" / "取消健康授权" - 取消所有用户授权
- "管理用户授权" / "运动健康授权管理" - 综合授权管理场景
- "Health Service Kit授权" - 运动健康服务授权管理

### 能做
- 拉起华为账号登录和授权界面，引导用户完成授权
- 申请指定数据类型的读写权限（如锻炼记录、心率等）
- 查询应用已获得的数据类型读写权限状态
- 取消用户所有授权，撤销数据访问权限
- 处理授权成功/失败的返回结果，获取授权成功的读写数据类型列表
- 支持Phone、Tablet、Wearable多设备类型授权管理

### 绝不做
- 不直接操作用户健康数据（仅管理授权权限）
- 不修改用户授权的权限范围（由用户自主选择）
- 不处理未经用户授权的数据访问请求
- 不绕过用户授权流程直接访问健康数据
- 不处理运动健康服务未审批通过的数据权限
- 不在未初始化healthStore前调用授权接口
- 不在非UIAbilityContext环境下调用授权接口
- 不处理非运动健康相关的授权

### 补充
- **API版本**：Phone/Tablet从API 5.0.0(12)开始支持；Wearable从API 5.1.1(19) Release开始支持
- **前置条件**：必须先完成运动健康服务申请、配置Client ID、用户登录华为账号
- **调用时机**：接口需在页面或自定义组件生命周期内调用
- **初始化要求**：接口首次调用前需先使用healthStore.init()方法初始化，仅首次调用需要
- **权限限制**：授权参数中的权限必须在申请运动健康服务时已勾选
- **隐私协议**：用户必须在运动健康App中同意隐私协议

## 调用规范和规则

### 输入约束
- **数据类型参数**：readDataTypes和writeDataTypes必须为DataType数组，使用healthStore提供的数据类型常量（如exerciseSequenceHelper.DATA_TYPE、samplePointHelper.heartRate.DATA_TYPE）
- **权限要求**：申请的权限必须在AGC平台申请运动健康服务时已勾选相应权限
- **Context类型**：必须为UIAbilityContext类型，通过this.getUIContext().getHostContext()获取
- **scopes参数**（可选）：使用OAuth权限scope字符串，非数据类型权限，从5.1.0(18)开始支持
- **数据类型有效性**：数据类型必须是healthStore支持的数据类型

### 执行约束
- **调用时机**：必须在页面或自定义组件生命周期内调用
- **初始化检查**：调用前必须先调用healthStore.init()完成初始化，仅首次调用需要
- **华为账号状态**：用户必须已登录华为账号
- **隐私协议**：用户必须在运动健康App中同意隐私协议
- **网络状态**：需要网络连接才能完成授权流程
- **查询操作**：应在5秒内完成

### 内容约束
- 禁止伪造授权结果
- 禁止绕过用户授权直接访问数据
- 禁止使用未申请的数据类型权限
- 禁止在非UIAbilityContext环境下调用
- 禁止使用eval、exec等高危函数
- 禁止直接操作系统权限文件
- 不生成硬编码权限列表

### 降级约束
- **用户取消授权**：尊重用户选择，不强制要求授权，提示授权后才能使用完整功能，提供不依赖授权的降级功能体验
- **网络失败**：提示用户检查网络连接，建议稍后重试
- **账号未登录**：引导用户登录华为账号后重新申请授权
- **隐私未同意**：引导用户启动运动健康App并同意隐私协议
- **权限未申请**：提示开发者在AGC平台申请相应权限，检查运动健康服务申请配置

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查是否已完成运动健康服务申请和Client ID配置
2. 检查是否已调用healthStore.init()完成初始化（仅首次调用需要）
3. 检查用户是否已登录华为账号
4. 检查用户是否已在运动健康App同意隐私协议
5. 检查当前环境是否为UIAbilityContext

**参数准备**：
```typescript
import { healthStore } from '@kit.HealthServiceKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

**初始化**（首次调用前执行）：
```typescript
try {
  await healthStore.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
  hilog.info(0x0000, 'testTag', 'Succeeded in initing.');
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to init. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤2：用户授权流程

**创建授权请求**：确保授权参数中的权限已在申请运动健康服务时勾选。
```typescript
let authorizationParameter: healthStore.AuthorizationRequest = {
  readDataTypes: [healthStore.exerciseSequenceHelper.DATA_TYPE, healthStore.samplePointHelper.heartRate.DATA_TYPE],
  writeDataTypes: [healthStore.exerciseSequenceHelper.DATA_TYPE, healthStore.samplePointHelper.heartRate.DATA_TYPE]
};
```

**调用授权API**：
```typescript
try {
  let authorizationResponse = await healthStore.requestAuthorizations(
    this.getUIContext().getHostContext() as common.UIAbilityContext,
    authorizationParameter
  );
  hilog.info(0x0000, 'testTag', 'Succeeded in requesting authorization.');
  authorizationResponse.writeDataTypes.forEach(dataType => {
    hilog.info(0x0000, 'testTag', `grantedWriteDataType is : ${dataType.name}`);
  });
  authorizationResponse.readDataTypes.forEach(dataType => {
    hilog.info(0x0000, 'testTag', `grantedReadDataTypes is : ${dataType.name}`);
  });
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to request authorization. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤3：查询权限流程

**创建查询请求并调用查询API**：
```typescript
let queryAuthorizationRequest: healthStore.AuthorizationRequest = {
  readDataTypes: [healthStore.exerciseSequenceHelper.DATA_TYPE, healthStore.samplePointHelper.heartRate.DATA_TYPE],
  writeDataTypes: [healthStore.exerciseSequenceHelper.DATA_TYPE, healthStore.samplePointHelper.heartRate.DATA_TYPE]
};

try {
  let queryAuthorizationResponse = await healthStore.getAuthorizations(queryAuthorizationRequest);
  hilog.info(0x0000, 'testTag', 'Succeeded in getting authorization.');
  queryAuthorizationResponse.writeDataTypes.forEach(dataType => {
    hilog.info(0x0000, 'testTag', `grantedWriteDataType is : ${dataType.name}`);
  });
  queryAuthorizationResponse.readDataTypes.forEach(dataType => {
    hilog.info(0x0000, 'testTag', `grantedReadDataTypes is : ${dataType.name}`);
  });
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to get authorization. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤4：取消授权流程

```typescript
try {
  await healthStore.cancelAuthorizations();
  hilog.info(0x0000, 'testTag', 'Succeeded in canceling authorization.');
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to cancel authorization. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤5：错误处理

**通用错误处理模式**：
```typescript
try {
  await healthStore.requestAuthorizations(context, authorizationParameter);
} catch (err) {
  const error: BusinessError = err as BusinessError;
  switch (error.code) {
    case 201:
      hilog.error(0x0000, 'testTag', 'Permission verification failed. Check fingerprint and authorization.');
      break;
    case 401:
      hilog.error(0x0000, 'testTag', 'Parameter error. Check mandatory parameters and types.');
      break;
    case 801:
      hilog.error(0x0000, 'testTag', 'Capability not supported on this device.');
      break;
    case 1001502001:
      hilog.error(0x0000, 'testTag', 'Account not logged in. Please login with HUAWEI ID.');
      break;
    case 1001502005:
      hilog.error(0x0000, 'testTag', 'Network error. Check network connection.');
      break;
    case 1001502012:
      hilog.error(0x0000, 'testTag', 'User canceled authorization.');
      break;
    case 1001502014:
      hilog.error(0x0000, 'testTag', 'App not authorized. Check scopes/permissions in AGC.');
      break;
    case 1002701001:
      hilog.error(0x0000, 'testTag', 'Network error. Check network connection.');
      break;
    case 1002702001:
      hilog.error(0x0000, 'testTag', 'Account not logged in. Please login with HUAWEI ID.');
      break;
    case 1002703001:
      hilog.error(0x0000, 'testTag', 'User privacy not agreed. Launch Health app first.');
      break;
    default:
      hilog.error(0x0000, 'testTag', `Unknown error. Code: ${error.code}, message: ${error.message}`);
  }
}
```

### 步骤6：降级处理

**网络失败重试降级**：
```typescript
async function requestAuthorizationWithRetry(
  context: common.UIAbilityContext,
  request: healthStore.AuthorizationRequest
): Promise<void> {
  const maxRetryCount = 3;
  let retryCount = 0;
  while (retryCount < maxRetryCount) {
    try {
      await healthStore.requestAuthorizations(context, request);
      return;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      if ((error.code === 1002701001 || error.code === 1001502005) && retryCount < maxRetryCount - 1) {
        retryCount++;
        await new Promise(resolve => setTimeout(resolve, 1000));
        continue;
      }
      throw err;
    }
  }
}
```

**账号未登录检查降级**：
```typescript
async function checkAccountLogin(): Promise<boolean> {
  try {
    await healthStore.getAuthorizations({ readDataTypes: [], writeDataTypes: [] });
    return true;
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    if (error.code === 1002702001 || error.code === 1001502001) {
      hilog.warn(0x0000, 'testTag', 'Account not logged in, please login first.');
      return false;
    }
    throw err;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 鉴权失败，权限验证不通过 | 检查AGC应用指纹证书配置，确认用户已授权相关权限，检查是否为白名单用户，完成管理台应用验收 |
| 401 | 参数错误，必填参数未指定或类型错误 | 检查参数必填项、取值范围，确认数据类型是否正确 |
| 801 | 设备不支持此API | 避免在不支持的设备上调用，或在代码中判断规避 |
| 1001500001 | 应用指纹证书校验失败 | 检查AGC上应用指纹证书配置 |
| 1001500002 | 重复请求 | 实现点击控制，防止连续点击发起相同请求 |
| 1001502001 | 华为账号未登录 | 引导用户登录华为账号后重新调用 |
| 1001502002 | 应用未授权 | 检查应用授权状态 |
| 1001502003 | 无效参数 | 检查接口传参是否异常 |
| 1001502005 | 网络异常 | 检查网络连接状态，提示用户重试 |
| 1001502009 | 内部错误 | 根据message提示解决，或在线提单 |
| 1001502012 | 用户取消授权 | 尊重用户选择，不强制授权，提供降级功能 |
| 1001502014 | 应用未申请scopes或permissions权限 | 检查运动健康服务申请配置，在AGC平台申请相应权限 |
| 1002700001 | 系统内部错误 | 根据具体message提示解决，或在线提单 |
| 1002700002 | 数据库处理错误 | 在线提单寻求华为支持 |
| 1002701001 | 网络错误，网络不可用 | 检查网络配置，确认网络连接正常 |
| 1002702001 | 账号错误，用户未登录华为账号 | 拉起登录授权，登录账号后重新调用接口 |
| 1002702002 | 账号错误，获取账号信息失败 | 在线提单寻求华为支持 |
| 1002703001 | 用户隐私未同意 | 引导用户启动运动健康App并同意隐私协议 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.HealthServiceKit": "5.0.0(12)+",
    "@kit.AbilityKit": "5.0.0(12)+",
    "@kit.PerformanceAnalysisKit": "5.0.0(12)+",
    "@kit.BasicServicesKit": "5.0.0(12)+"
  }
}
```

### 环境要求
- **HarmonyOS SDK**：Phone/Tablet最低版本5.0.0(12)；Wearable最低版本5.1.1(19) Release
- **设备类型**：Phone、Tablet、Wearable
- **运动健康App**：需用户首次启动并同意隐私协议
- **华为账号**：需用户登录华为账号
- **应用配置**：需在AGC平台申请运动健康服务并配置Client ID

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.HealthServiceKit'
```
**解决方法**：确保HarmonyOS SDK版本不低于5.0.0(12)，在module.json5中添加依赖声明

**问题2：context类型错误**
```
Error: Type 'Context' is not assignable to type 'UIAbilityContext'
```
**解决方法**：在组件内使用`this.getUIContext().getHostContext()`获取UIAbilityContext，使用`as common.UIAbilityContext`进行类型转换

**问题3：init未调用**
```
Error: Health service not initialized
```
**解决方法**：首次调用授权API前，必须调用`healthStore.init(context)`初始化，仅首次调用需要

**问题4：DataType未定义**
```
Property 'DATA_TYPE' does not exist on type 'exerciseSequenceHelper'
```
**解决方法**：检查数据类型是否正确，参考数据类型常量文档确认healthStore支持的数据类型

## 常见问题与解决方法

### Q1：用户授权后返回的数据类型列表为空
**原因**：用户取消了授权或未选择任何数据类型；应用申请的权限与用户授权的权限交集为空
**解决方法**：
- 提示用户授权失败原因，引导用户重新授权并选择数据类型
- 检查AGC平台申请的权限列表，确认AuthorizationRequest中的readDataTypes和writeDataTypes
- 通过AuthorizationResponse查看用户实际授权的数据类型

### Q2：查询权限返回权限不足
**原因**：应用未在申请运动健康服务时勾选对应权限
**解决方法**：
- 登录AGC管理台检查运动健康服务申请配置
- 确认已勾选所需的数据类型权限
- 参考申请运动健康服务文档重新申请

### Q3：授权界面未拉起
**原因**：账号未登录或网络异常或未初始化
**解决方法**：
- 检查华为账号登录状态
- 检查网络连接是否正常
- 检查是否已调用init方法初始化
- 检查是否在组件生命周期内调用

### Q4：调用授权接口返回1002703001错误
**原因**：用户从未启动过运动健康App，未同意隐私协议
**解决方法**：
- 引导用户手动启动运动健康App
- 用户在运动健康App中同意隐私协议后重新调用

### Q5：用户取消授权后如何处理
**原因**：用户主动取消授权流程
**解决方法**：
- 不强制要求用户授权
- 提示用户授权后才能使用完整功能
- 提供不依赖授权的降级功能体验

### Q6：如何判断用户是否已授权
**原因**：需要在调用数据接口前检查权限状态
**解决方法**：
- 使用getAuthorizations查询权限状态
- 根据返回的readDataTypes和writeDataTypes判断
- 如果权限为空数组则未授权

### Q7：取消授权后无法重新授权
**原因**：取消授权操作未完成或缓存问题
**解决方法**：
- 确认取消授权API调用成功
- 等待几秒后重新调用requestAuthorizations
- 检查错误码处理是否正确

### Q8：Wearable设备调用失败
**原因**：部分API在Wearable设备上有行为差异或不支持
**解决方法**：
- 确认Wearable设备API版本不低于5.1.1(19) Release
- 检查API文档中的设备行为差异说明
- 针对不同设备类型做适配处理

## 输出结果报告

执行完成后输出以下信息：

**用户授权输出**：
```json
{
  "status": "success",
  "operation": "requestAuthorization",
  "grantedReadDataTypes": ["exerciseSequence", "heartRate"],
  "grantedWriteDataTypes": ["exerciseSequence"],
  "apiUsed": [
    "healthStore.requestAuthorizations",
    "healthStore.AuthorizationRequest",
    "healthStore.AuthorizationResponse"
  ],
  "timestamp": "1698633801000"
}
```

**查询权限输出**：
```json
{
  "status": "success",
  "operation": "getAuthorizations",
  "currentReadDataTypes": ["exerciseSequence"],
  "currentWriteDataTypes": ["exerciseSequence"],
  "apiUsed": [
    "healthStore.getAuthorizations"
  ]
}
```

**取消授权输出**：
```json
{
  "status": "success",
  "operation": "cancelAuthorizations",
  "message": "All authorizations canceled",
  "apiUsed": [
    "healthStore.cancelAuthorizations"
  ]
}
```

## 参考文档

- [API开发指南 - 管理用户授权(Phone/Tablet)](references/health-add-permissions.md)
- [API开发指南 - 管理用户授权(Wearable)](references/health-wearable-add-permissions.md)
- [API参考说明 - healthStore](references/health-api-healthstore.md)
- [错误码说明](references/errorcode-healthservice.md)
- [申请运动健康服务](references/health-apply.md)
- [配置Client ID](references/health-configuration-client-id.md)
- [权限说明](references/health-permission-description.md)
- [Health Service Kit常见问题](references/health-faqs.md)

## 完整示例代码

- [ArkTS用户授权示例(Phone/Tablet)](assets/authorization_example.ets)
- [ArkTS查询权限示例(Phone/Tablet)](assets/query_authorization_example.ets)
- [ArkTS取消授权示例(Phone/Tablet)](assets/cancel_authorization_example.ets)
- [完整授权管理示例(Phone/Tablet)](assets/full_authorization_management.ets)
- [授权管理器示例(Wearable)](assets/authorization_manager.ets)
