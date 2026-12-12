---
name: hmos-universal-keystore-kit-signing-verification
description: 实现HUKS密钥签名验签功能支持本地密钥ECC/SM2/RSA算法和外部密钥Ukey RSA算法及多种摘要算法组合最大密钥长度2048位+本地密钥基于密钥别名操作外部密钥需PIN码认证和resourceId+不处理加密解密密钥协商和非HUKS签名验签+适用于数据完整性验证身份认证交易确认数字签名场景
---

# 签名/验签(ArkTS)技能

## 功能描述

本技能提供HarmonyOS Universal Keystore Kit（HUKS）的签名和验签功能实现，覆盖本地密钥管理和外部密钥管理扩展两大子功能，支持多种密钥算法和摘要算法组合：

- **本地密钥签名/验签**：基于密钥别名操作，密钥不出TEE，支持完整生命周期管理
  - ECC系列：ECC256/SHA256、ECC256/SHA256携带认证信息
  - SM2系列：SM2/SM3、SM2/NoDigest（业务自做SM3摘要）
  - RSA系列：RSA2048/SHA256/PSS、RSA2048/SHA256/PKCS1_V1_5、RSA2048/SHA384/PSS
- **外部密钥(Ukey)签名/验签**：通过resourceId操作外部硬件密钥，需PIN码认证
  - RSA系列：RSA/SHA256/PSS，需HUKS_TAG_KEY_CLASS设置为HUKS_KEY_CLASS_EXTENSION

功能特点：
- 密钥不出TEE原则，保证密钥安全（本地密钥）
- 支持用户身份认证访问控制（携带认证信息的签名）
- 支持三段式API调用流程（initSession -> updateSession -> finishSession）
- 支持密钥生成、导入、删除完整生命周期管理（本地密钥）
- 外部密钥需通过证书选择接口获取keyUri作为resourceId

## 使用场景

### 触发词
- "签名验签"
- "数字签名"
- "HUKS签名"
- "ECC签名"
- "SM2签名"
- "RSA签名"
- "数据验签"
- "密钥签名"
- "携带认证信息签名"
- "外部密钥签名"
- "Ukey签名"
- "使用resourceId签名"

### 能做
- 使用ECC/SM2/RSA算法对数据进行签名和验签（本地密钥）
- 使用外部密钥(Ukey)的RSA算法对数据进行签名和验签
- 生成支持签名验签功能的密钥（本地密钥）
- 通过resourceId(keyUri)操作外部密钥（外部密钥）
- 实现携带用户认证信息的签名（本地密钥，需数字盾服务支持）
- 删除废弃的签名密钥（本地密钥）

### 绝不做
- 不处理密钥加密解密操作（使用专门的加密解密技能）
- 不执行密钥协商操作
- 不处理非HUKS模块的签名验签需求
- 不生成或验证不支持的算法组合
- 不执行外部密钥的生成或导入操作（仅使用已有密钥）
- 不支持未认证PIN码的外部密钥操作

### 补充
- 本地密钥签名验签操作需先生成或导入密钥
- 密钥别名最大长度128字节，建议不包含个人信息
- 携带认证信息的签名需要数字盾服务支持
- SM2/NoDigest场景需业务自行完成SM3摘要计算
- 外部密钥需先通过证书选择接口获取keyUri，再完成PIN码认证

## 调用规范和规则

### 输入约束
- **本地密钥**：
  - 密钥别名：最大128字节，字符串类型
  - 待签名数据：Uint8Array类型，建议不超过64KB
  - 签名数据：验签时输入，Uint8Array类型
  - 密钥长度：ECC/SM2固定256位，RSA支持2048位
  - 算法参数：必须包含HUKS_TAG_ALGORITHM、HUKS_TAG_PURPOSE、HUKS_TAG_DIGEST（或HUKS_DIGEST_NONE）
- **外部密钥(Ukey)**：
  - keyAlias：必须是JSON格式的resourceId字符串，最大长度128字节
  - plaintext：明文数据，建议不超过1MB
  - signature：RSA2048签名长度256字节
  - 算法参数：必须包含HUKS_TAG_ALGORITHM、HUKS_TAG_KEY_SIZE、HUKS_TAG_PADDING、HUKS_TAG_DIGEST、HUKS_TAG_PURPOSE、HUKS_TAG_KEY_CLASS

### 执行约束
- 最大API调用耗时：本地密钥10秒，外部密钥30秒（含PIN码认证）
- 三段式接口必须按顺序调用：initSession -> updateSession/finishSession
- 会话数量限制：最多同时10个活跃会话
- 必须在finishSession或abortSession后释放会话资源
- 外部密钥必须先完成PIN码认证和openResource

### 内容约束
- 禁止生成：不包含密钥材料内容的代码（密钥不出TEE）
- 禁止操作：直接读取或导出HUKS管理的密钥明文
- 禁止使用：已废弃的huks.init/update/finish接口（API version 9+）
- 禁止缺少：外部密钥HUKS_TAG_KEY_CLASS必须设置为HUKS_KEY_CLASS_EXTENSION
- 禁止操作：未完成PIN码认证的外部密钥
- 必须校验：密钥生成时的算法、用途、长度参数

### 降级约束
- 算法不支持（12000001）：提示选择支持的算法组合
- 密钥不存在（12000011）：提示先生成或导入密钥（本地密钥），或检查resourceId（外部密钥）
- 用户认证失败（12000008/12000009）：提示重新进行身份认证
- 设备环境异常（12000012）：提示检查设备安全环境
- 内存不足（12000014）：建议清理内存或重启应用
- PIN码未认证（12000023）：提示先完成PIN码认证（外部密钥）
- PIN码锁定（12000021）：提示解锁Ukey PIN（外部密钥）
- Provider繁忙（12000024）：建议稍后重试（外部密钥）

## 调用流程和步骤

### 子功能一：本地密钥签名/验签

#### 步骤1：准备阶段

**前置校验**：
1. 检查密钥别名是否符合规范（<=128字节）
2. 检查算法参数是否完整且合法
3. 检查待签名数据是否为Uint8Array类型
4. 如果使用携带认证信息签名，检查数字盾服务是否可用

**参数准备**：
```typescript
import { huks } from '@kit.UniversalKeystoreKit';

function stringToUint8Array(str: string): Uint8Array {
  let arr: number[] = [];
  for (let i = 0; i < str.length; ++i) {
    arr.push(str.charCodeAt(i));
  }
  return new Uint8Array(arr);
}

function getEccSignProperties(): Array<huks.HuksParam> {
  return [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_ECC
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN
  }, {
    tag: huks.HuksTag.HUKS_TAG_DIGEST,
    value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
  }];
}
```

#### 步骤2：生成密钥并执行签名

> **ArkTS 严格模式注意**：
> - 会话句柄 `handle` 不要声明为 `let handle: number;` 后再用 `if (handle !== undefined)` 判断，ArkTS 中 `number` 不可为 `undefined`，会触发 `arkts-strict-types` 错误；应直接使用 `initSession` 返回的 `sessionHandle.handle`，或声明为 `number | undefined`。
> - 不要在 `catch (error)` 中直接 `throw error;`，ArkTS 的 `arkts-limited-throw` 规则禁止抛出 `unknown` 类型值；应改用 `try/finally` 做资源清理，让异常自然向外传播。

```typescript
async function generateSignKey(keyAlias: string): Promise<void> {
  let properties: Array<huks.HuksParam> = [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256 },
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE,
      value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY },
    { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 }
  ];
  let options: huks.HuksOptions = { properties: properties };
  await huks.generateKeyItem(keyAlias, options);
}

async function signData(keyAlias: string, plaintext: string): Promise<Uint8Array> {
  let options: huks.HuksOptions = {
    properties: getEccSignProperties(),
    inData: stringToUint8Array(plaintext)
  };
  let sessionHandle = await huks.initSession(keyAlias, options);
  let handle: number = sessionHandle.handle;
  let needAbort: boolean = true;
  try {
    let result = await huks.finishSession(handle, options);
    needAbort = false;
    if (result.outData === undefined) {
      throw new Error('签名结果为空');
    }
    return result.outData;
  } finally {
    if (needAbort) {
      try {
        await huks.abortSession(handle, { properties: [] });
      } catch (e) {
        // 忽略终止会话错误
      }
    }
  }
}
```

#### 步骤3：执行验签

```typescript
async function verifySignature(keyAlias: string, plaintext: string, signature: Uint8Array): Promise<boolean> {
  let verifyProperties: Array<huks.HuksParam> = [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_ECC },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256 },
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY },
    { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 }
  ];
  let options: huks.HuksOptions = {
    properties: verifyProperties,
    inData: stringToUint8Array(plaintext)
  };
  let sessionHandle = await huks.initSession(keyAlias, options);
  let handle: number = sessionHandle.handle;
  try {
    await huks.updateSession(handle, options);
    options.inData = signature;
    await huks.finishSession(handle, options);
    return true;
  } catch (error) {
    try {
      await huks.abortSession(handle, { properties: [] });
    } catch (e) {
      // 忽略终止会话错误
    }
    return false;
  }
}
```

#### 步骤4：错误处理与删除密钥

```typescript
import { BusinessError } from '@kit.BasicServicesKit';

function handleHuksError(error: BusinessError): void {
  switch (error.code) {
    case 401: console.error('参数错误：必填参数缺失或参数类型不正确'); break;
    case 12000001: console.error('算法模式不支持：请使用支持的算法组合'); break;
    case 12000002: console.error('算法参数缺失：请补充必要的算法参数'); break;
    case 12000011: console.error('密钥不存在：请先生成或导入密钥'); break;
    case 12000012: console.error('设备环境异常：请检查设备安全环境'); break;
    case 12000014: console.error('内存不足：请清理内存或重启应用'); break;
    case 12000017: console.error('密钥别名已存在：请使用不同别名或先删除现有密钥'); break;
    default: console.error(`未知错误: ${error.code}, ${error.message}`);
  }
}

async function deleteSignKey(keyAlias: string): Promise<void> {
  await huks.deleteKeyItem(keyAlias, { properties: [] });
}
```

### 子功能二：外部密钥(Ukey)签名/验签

#### 步骤1：准备阶段

**前置校验**：
1. 确认已通过证书选择接口获取keyUri作为resourceId
2. 确认已完成PIN码认证
3. 确认已打开资源(openResource)
4. 校验明文数据格式和长度

**参数准备**：
```typescript
import { huks } from '@kit.UniversalKeystoreKit';
import { BusinessError } from '@kit.BasicServicesKit';

function GetRsaSignProperties(): Array<huks.HuksParam> {
  return [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_RSA },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048 },
    { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_PSS },
    { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 },
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN },
    { tag: huks.HuksTag.HUKS_TAG_KEY_CLASS, value: huks.HuksKeyClassType.HUKS_KEY_CLASS_EXTENSION }
  ];
}
```

#### 步骤2：执行签名（initSession -> finishSession）

> **ArkTS 注意**：同样不要用 `let handle: number;` + `if (handle !== undefined)`，直接使用 `initSession` 返回值的 `handle` 字段；不要 `throw error`，用 `try/finally` 清理。

```typescript
function StringToUint8Array(str: string): Uint8Array {
  let arr: number[] = [];
  for (let i = 0; i < str.length; ++i) { arr.push(str.charCodeAt(i)); }
  return new Uint8Array(arr);
}

async function Sign(keyAlias: string, plaintext: string): Promise<Uint8Array> {
  let options: huks.HuksOptions = { properties: GetRsaSignProperties() };
  let data = await huks.initSession(keyAlias, options);
  let handle: number = data.handle;
  let needAbort: boolean = true;
  try {
    options.inData = StringToUint8Array(plaintext);
    let result = await huks.finishSession(handle, options);
    needAbort = false;
    if (result.outData === undefined) {
      throw new Error('签名结果为空');
    }
    return result.outData;
  } finally {
    if (needAbort) {
      try {
        await huks.abortSession(handle, { properties: [] });
      } catch (e) {
        // 忽略终止会话错误
      }
    }
  }
}
```

#### 步骤3：执行验签（initSession -> updateSession -> finishSession）

```typescript
async function Verify(keyAlias: string, plaintext: string, signature: Uint8Array): Promise<boolean> {
  let verifyProperties: Array<huks.HuksParam> = [
    { tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_RSA },
    { tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048 },
    { tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_PSS },
    { tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256 },
    { tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY },
    { tag: huks.HuksTag.HUKS_TAG_KEY_CLASS, value: huks.HuksKeyClassType.HUKS_KEY_CLASS_EXTENSION }
  ];
  let options: huks.HuksOptions = { properties: verifyProperties };
  let data = await huks.initSession(keyAlias, options);
  let handle: number = data.handle;
  try {
    options.inData = StringToUint8Array(plaintext);
    await huks.updateSession(handle, options);
    options.inData = signature;
    await huks.finishSession(handle, options);
    return true;
  } catch (error) {
    try {
      await huks.abortSession(handle, { properties: [] });
    } catch (e) {
      // 忽略终止会话错误
    }
    return false;
  }
}
```

#### 步骤4：错误处理与降级

```typescript
async function SignWithFallback(keyAlias: string, plaintext: string): Promise<Uint8Array | null> {
  try {
    return await Sign(keyAlias, plaintext);
  } catch (error) {
    const err = error as BusinessError;
    if (err.code === 12000023) {
      console.warn('PIN码未认证，提示用户先完成认证');
      return null;
    } else if (err.code === 12000021) {
      console.warn('PIN码锁定，提示用户解锁');
      return null;
    } else if (err.code === 12000024) {
      console.warn('设备繁忙，建议3秒后重试');
      await new Promise(resolve => setTimeout(resolve, 3000));
      return await Sign(keyAlias, plaintext);
    }
    throw error;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误 | 检查必填参数是否正确填写，确保参数类型匹配 |
| 801 | API不支持 | 检查设备API版本，确保 >= 9 |
| 12000001 | 算法模式不支持 | 使用支持的算法组合（ECC256/SM2/RSA2048） |
| 12000002 | 算法参数缺失 | 补充必要的算法参数（ALGORITHM、PURPOSE、DIGEST） |
| 12000003 | 算法参数无效 | 检查参数值是否符合HUKS规范 |
| 12000004 | 文件操作失败 | 检查密钥存储权限和文件系统状态 |
| 12000005 | IPC通信失败 | 重试操作或重启应用 |
| 12000006 | 加密引擎或Ukey驱动错误 | 检查设备安全环境 |
| 12000010 | 会话数量已达上限 | 等待其他会话结束或调用abortSession释放资源 |
| 12000011 | 密钥/实体不存在 | 先生成或导入密钥，或检查resourceId是否正确 |
| 12000012 | 设备环境或输入参数异常 | 检查设备安全环境和输入数据 |
| 12000014 | 内存不足 | 清理内存或重启应用 |
| 12000017 | 相同别名的密钥已存在 | 使用不同别名或先删除现有密钥 |
| 12000018 | 输入参数无效 | 检查参数格式和内容 |
| 12000020 | Provider操作失败 | 检查安全provider状态 |
| 12000021 | Ukey PIN已锁定 | 解锁Ukey PIN后重试 |
| 12000023 | Ukey PIN未认证 | 先完成PIN码认证 |
| 12000024 | Provider或Ukey繁忙 | 等待后重试或检查设备状态 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.UniversalKeystoreKit": "系统Kit，无需安装",
    "@kit.BasicServicesKit": "系统Kit，无需安装"
  }
}
```

### 环境要求
- HarmonyOS API version：>= 9（推荐 >= 11以支持元服务）；本文档示例已在 **API 24**（HarmonyOS 6.x）环境编译验证通过
- DevEco Studio：>= 3.1（推荐 6.x）
- ArkTS语言支持：已启用
- 系统能力：SystemCapability.Security.Huks.Core（本地密钥）
- 系统能力：SystemCapability.Security.Huks.Extension（外部密钥扩展）

### 编译验证流程
2. 编辑后可先做 ArkTS 静态检查以快速捕获语法错误，再执行完整编译。
3. 编译命令：在工程根目录（含 `build-profile.json5`）执行构建（debug 模式）。
4. 关注 `CompileArkTS` 阶段输出，按 `Error:` / `error:` 行定位文件与行号；修复后重新编译，最多重试 3 次。
5. 编译成功标志：`BUILD SUCCESSFUL`，产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。
6. 签名警告（`No signingConfigs profile`）不阻塞编译，仅影响安装，可忽略；需要真机运行时再配置签名。

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.UniversalKeystoreKit' or its corresponding type declarations.
```
解决方法：确保DevEco Studio版本 >= 3.1，检查项目API version配置 >= 9

**问题2：类型定义错误**
```
Property 'HUKS_TAG_ALGORITHM' does not exist on type 'HuksTag'.
```
解决方法：使用正确的枚举命名空间：huks.HuksTag.HUKS_TAG_ALGORITHM

**问题3：BusinessError未定义**
```
Cannot find name 'BusinessError'.
```
解决方法：导入BusinessError：`import { BusinessError } from '@kit.BasicServicesKit';`

**问题4：HuksParam类型错误**
```
Type 'number' is not assignable to type 'boolean|number|bigint|Uint8Array'.
```
解决方法：确保HuksParam的value类型与tag匹配，使用正确的枚举值

**问题5：throw语句不能抛出unknown类型值（arkts-limited-throw）**
```
Error: "throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
**原因**：在 `catch (error)` 块中直接 `throw error;`，ArkTS 严格模式下 `error` 的类型为 `unknown`，禁止抛出任意类型值；`throw error as BusinessError` 的类型断言同样不满足规则。
**解决**：不要 catch 后再 re-throw 原始 error。改用 `try/finally` 做资源清理（如 `abortSession`），让异常自然向外传播；确需抛出请抛 `new Error(...)`：
```typescript
// 错误：throw error; 或 throw error as BusinessError;
// 正确：
let handle: number = sessionHandle.handle;
let needAbort: boolean = true;
try {
  let result = await huks.finishSession(handle, options);
  needAbort = false;
  return result.outData;  // outData 为 undefined 时单独处理
} finally {
  if (needAbort) {
    try { await huks.abortSession(handle, { properties: [] }); } catch (e) { /* 忽略 */ }
  }
}
```

**问题6：handle 与 undefined 比较报错（arkts-strict-types）**
```
Error: Operator '!==' cannot be applied to types 'number' and 'undefined' (arkts-strict-types)
```
**原因**：声明 `let handle: number;` 后未赋值就用 `if (handle !== undefined)` 判断是否初始化，ArkTS 中 `number` 类型不可为 `undefined`，比较非法。
**解决**：直接使用 `huks.initSession` 返回的 `sessionHandle.handle`（已确定有值），避免“先声明后赋值再判空”的写法；如确需可空，显式声明 `let handle: number | undefined = undefined;`：
```typescript
// 错误：let handle: number; ... if (handle !== undefined) { ... }
// 正确：
let sessionHandle = await huks.initSession(keyAlias, options);
let handle: number = sessionHandle.handle;
```

**问题7：finishSession 返回的 outData 可能为空（arkts-strict-undefined）**
```
Error: Type 'Uint8Array | undefined' is not assignable to type 'Uint8Array'.
```
**原因**：`huks.finishSession` 返回值 `outData` 为可选属性（`Uint8Array | undefined`），直接 `result.outData as Uint8Array` 在 ArkTS 严格模式下会报错或被警告。
**解决**：使用前显式判空：
```typescript
if (result.outData === undefined) {
  throw new Error('签名结果为空');
}
return result.outData;  // 此时已确定非空
```

**问题8：ArkTS 警告 "Function may throw exceptions. Special handling is required."**
**原因**：调用 `huks.initSession/updateSession/finishSession/abortSession` 等可能抛异常的异步函数时，编译器发出提示性警告。
**影响**：仅为警告，不阻塞编译（`BUILD SUCCESSFUL` 仍会出现）。
**解决**：可不处理；若要消除，在调用处包裹 try/catch 或在函数签名标注可能抛出。

## 常见问题与解决方法

### Q1：签名结果长度不符合预期？
- ECC256签名：64字节（R+S各32字节）
- SM2签名：64字节
- RSA2048签名：256字节
- 确认密钥长度和算法参数正确

### Q2：验签总是失败？
- 确保验签使用的密钥别名与签名一致
- 确保验签的算法参数与签名时一致
- 确保验签的明文数据与签名时一致
- 确保验签输入的签名数据正确（未修改或截断）

### Q3：携带认证信息签名如何使用？
- 在密钥生成时添加HUKS_TAG_USER_AUTH_TYPE、HUKS_TAG_KEY_AUTH_ACCESS_TYPE等参数
- 在签名时添加HUKS_TAG_KEY_SECURE_SIGN_TYPE = HUKS_SECURE_SIGN_WITH_AUTHINFO
- 调用数字盾服务获取AuthToken
- 在finishSession时传入AuthToken参数

### Q4：SM2/NoDigest场景如何处理？
- 业务自行计算SM3摘要
- 将摘要值（32字节）作为明文数据传入签名接口
- 验签时同样传入摘要值而非原始数据

### Q5：如何获取resourceId作为keyAlias（外部密钥）？
- 调用证书选择接口获取keyUri
- 将keyUri格式化为JSON字符串作为keyAlias
- 参考格式：`JSON.stringify({providerName, bundleName, abilityName, index})`

### Q6：PIN码未认证错误（12000023）如何处理？
- 先调用证书选择接口
- 调用openResource接口打开资源
- 完成PIN码认证后才能执行签名验签

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "signing_verification",
  "keyType": "local_key 或 external_key",
  "keyAlias": "密钥别名或resourceId",
  "algorithm": "ECC256/SHA256 或 RSA/SHA256/PSS",
  "signatureLength": 64,
  "verificationResult": true,
  "apiUsed": ["huks.generateKeyItem", "huks.initSession", "huks.finishSession", "huks.deleteKeyItem"],
  "executionTime": "850ms"
}
```

## 参考文档

- [签名/验签介绍及算法规格（本地密钥）](references/huks-signing-signature-verification-overview.md)
- [签名/验签介绍及算法规格（外部密钥）](references/huks-ukey-signing-signature-verification-overview.md)
- [密钥生成介绍及算法规格](references/huks-key-generation-overview.md)
- [密钥导入介绍及算法规格](references/huks-key-import-overview.md)
- [密钥删除(ArkTS)](references/huks-delete-key-arkts.md)
- [HUKS ArkTS API参考](references/js-apis-huks.md)

## 完整示例代码

### 本地密钥签名验签示例
- [ECC256/SHA256签名验签](assets/ecc256_sha256_sign_verify.ets)：ECC算法签名验签完整流程
- [SM2/SM3签名验签](assets/sm2_sm3_sign_verify.ets)：国密算法签名验签完整流程
- [RSA2048/SHA256/PSS签名验签](assets/rsa2048_sha256_pss_sign_verify.ets)：RSA算法签名验签完整流程
- [完整签名验签流程](assets/complete_sign_verify_flow.ets)：多算法选择和错误处理的完整流程

### 外部密钥(Ukey)签名验签示例
- [Ukey RSA签名验签示例](assets/huks_ukey_sign_verify_example.ets)：外部密钥RSA/SHA256/PSS签名验签
