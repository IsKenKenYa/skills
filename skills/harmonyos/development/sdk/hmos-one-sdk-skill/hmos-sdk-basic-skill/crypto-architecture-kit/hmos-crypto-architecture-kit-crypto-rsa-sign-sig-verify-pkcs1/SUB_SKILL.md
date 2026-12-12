---
name: hmos-crypto-architecture-kit-crypto-rsa-sign-sig-verify-pkcs1
description: 使用RSA密钥对PKCS1模式进行签名验签，支持RSA1024密钥长度，摘要算法SHA256，适用于数据完整性验证、身份认证场景
---

# 使用RSA密钥对（PKCS1模式）签名验签技能

## 功能描述

使用RSA非对称密钥对的PKCS1模式进行数字签名和验签操作。通过私钥对数据进行签名生成数字签名，通过公钥验证签名的有效性，确保数据完整性和身份认证。支持RSA1024密钥长度和SHA256摘要算法，提供异步和同步两种调用方式。

## 使用场景

### 触发词
- "RSA签名"
- "PKCS1签名验签"
- "数字签名"
- "数据签名"
- "签名验证"
- "RSA1024签名"

### 能做
- 生成RSA1024非对称密钥对
- 使用私钥对数据进行数字签名
- 使用公钥验证数据签名的有效性
- 支持分段签名验签（大数据量）
- 提供异步和同步两种调用方式

### 绝不做
- 不支持其他密钥长度（仅支持文档指定的规格）
- 不支持其他填充模式（仅支持PKCS1）
- 不支持其他摘要算法（仅支持文档指定的SHA256等）
- 不执行密钥存储和管理操作
- 不处理超出算法规格的请求

### 补充
- 签名验签需要使用匹配的公私钥对
- 算法字符串必须与签名验签实例保持一致
- 大数据量建议使用分段方式处理

## 调用规范和规则

### 输入约束
- 密钥长度：RSA1024（1024位）
- 填充模式：PKCS1
- 摘要算法：SHA256
- 数据格式：Uint8Array类型的DataBlob
- 签名数据：验签时需提供签名数据DataBlob

### 执行约束
- 签名验签实例不支持重复初始化
- 最大耗时：根据数据量动态调整
- API调用频次：无限制
- 数据量限制：无单次限制，大数据建议分段

### 内容约束
- 禁止使用不匹配的密钥对进行签名验签
- 禁止在签名过程中更改算法参数
- 禁止使用不同算法字符串的Sign和Verify实例
- 禁止跳过init步骤直接调用sign/verify

### 降级约束
- 密钥生成失败：提示检查算法参数和密钥长度
- 签名失败：提示检查私钥和数据格式
- 验签失败：提示检查公钥、签名数据和算法匹配性
- 内存不足：建议使用分段方式处理大数据

## 调用流程和步骤

### 步骤1：准备阶段（密钥生成）

**前置校验**：
1. 验证密钥算法字符串格式（如'RSA1024'）
2. 验证开发环境支持Crypto Architecture Kit
3. 验证数据格式为Uint8Array

**参数准备**：
```typescript
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

let keyGenAlg = 'RSA1024';
let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
```

**生成密钥对**：
```typescript
let keyPair = await generator.generateKeyPair();
let priKey = keyPair.priKey;
let pubKey = keyPair.pubKey;
```

### 步骤2：签名操作

**创建Sign实例**：
```typescript
let signAlg = 'RSA1024|PKCS1|SHA256';
let signer = cryptoFramework.createSign(signAlg);
```

**初始化Sign实例**：
```typescript
await signer.init(priKey);
```

**传入待签名数据**：
```typescript
let input1: cryptoFramework.DataBlob = {
  data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer)
};
await signer.update(input1);
```

**生成签名**：
```typescript
let input2: cryptoFramework.DataBlob = {
  data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer)
};
let signData = await signer.sign(input2);
```

### 步骤3：验签操作

**创建Verify实例**：
```typescript
let verifyAlg = 'RSA1024|PKCS1|SHA256';
let verifier = cryptoFramework.createVerify(verifyAlg);
```

**初始化Verify实例**：
```typescript
await verifier.init(pubKey);
```

**传入待验签数据**：
```typescript
await verifier.update(input1);
```

**验证签名**：
```typescript
let res = await verifier.verify(input2, signData);
console.info('verify result: ' + res);
```

### 步骤4：同步方法示例

**签名同步方法**：
```typescript
function signMessageSync(priKey: cryptoFramework.PriKey): cryptoFramework.DataBlob {
  let signAlg = 'RSA1024|PKCS1|SHA256';
  let signer = cryptoFramework.createSign(signAlg);
  signer.initSync(priKey);
  signer.updateSync(input1);
  let signData = signer.signSync(input2);
  return signData;
}
```

**验签同步方法**：
```typescript
function verifyMessageSync(signMessageBlob: cryptoFramework.DataBlob, pubKey: cryptoFramework.PubKey): boolean {
  let verifyAlg = 'RSA1024|PKCS1|SHA256';
  let verifier = cryptoFramework.createVerify(verifyAlg);
  verifier.initSync(pubKey);
  verifier.updateSync(input1);
  let res = verifier.verifySync(input2, signMessageBlob);
  return res;
}
```

### 步骤5：错误处理

```typescript
try {
  let keyPair = await generator.generateKeyPair();
  let signData = await signMessagePromise(keyPair.priKey);
  let verifyResult = await verifyMessagePromise(signData, keyPair.pubKey);
  if (verifyResult === true) {
    console.info('verify result: success.');
  } else {
    console.error('verify result: failed.');
  }
} catch (error) {
  console.error('Operation failed:', error.message);
  switch (error.code) {
    case 401:
      console.error('Invalid parameters');
      break;
    case 17620001:
      console.error('Memory operation failed');
      break;
    case 17630001:
      console.error('Crypto operation error');
      break;
    default:
      console.error('Unknown error');
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 非法入参，参数类型错误或缺少必填参数 | 检查算法字符串格式、密钥类型、数据格式 |
| 801 | 操作不支持 | 检查算法规格是否支持当前参数组合 |
| 17620001 | 内存操作失败 | 检查系统内存，减少数据量或使用分段处理 |
| 17620002 | ArkTS和C之间参数转换失败 | 检查数据类型转换，确保参数格式正确 |
| 17630001 | 调用三方算法库API出错 | 检查算法参数配置，确保符合算法规格 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CryptoArchitectureKit": "系统Kit",
    "@kit.ArkTS": "系统Kit"
  }
}
```

### 环境要求
- HarmonyOS API version 9+（异步方法）
- HarmonyOS API version 12+（同步方法）
- 开发环境：DevEco Studio
- 运行环境：HarmonyOS设备或模拟器

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.CryptoArchitectureKit'
```
**解决方法**：确保项目API version >= 9，在module.json5中添加必要权限

**问题2：类型错误**
```
Type 'Uint8Array' is not assignable to type 'DataBlob'
```
**解决方法**：使用正确的DataBlob结构 `{ data: new Uint8Array(...) }`

**问题3：异步方法调用错误**
```
Cannot use 'await' outside async function
```
**解决方法**：确保调用异步方法的函数声明为async

## 常见问题与解决方法

### Q1：签名验签失败，返回false
**原因**：公私钥不匹配、算法字符串不一致、数据被修改
**解决方法**：
- 确保使用同一个密钥对的公私钥
- 确保Sign和Verify使用相同的算法字符串
- 确保验签的数据与签名时的数据完全一致

### Q2：密钥生成失败
**原因**：算法字符串格式错误、不支持该密钥长度
**解决方法**：
- 检查算法字符串格式（如'RSA1024'）
- 参考算法规格文档确认支持的密钥长度

### Q3：大数据量签名内存不足
**原因**：一次性传入过大数据导致内存溢出
**解决方法**：
- 使用update方法分段传入数据
- 参考分段签名验签文档处理大数据

### Q4：同步方法不可用
**原因**：API version低于12
**解决方法**：
- 升级HarmonyOS API version至12+
- 使用异步方法替代

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "RSA_PKCS1_sign_verify",
  "keyLength": "1024",
  "algorithm": "RSA1024|PKCS1|SHA256",
  "signatureGenerated": true,
  "verificationResult": true,
  "apiUsed": [
    "cryptoFramework.createAsyKeyGenerator",
    "AsyKeyGenerator.generateKeyPair",
    "cryptoFramework.createSign",
    "Sign.init",
    "Sign.update",
    "Sign.sign",
    "cryptoFramework.createVerify",
    "Verify.init",
    "Verify.update",
    "Verify.verify"
  ]
}
```

## 参考文档

- [签名验签算法规格：RSA](references/crypto-sign-sig-verify-overview.md)
- [非对称密钥生成和转换规格：RSA](references/crypto-asym-key-generation-conversion-spec.md)
- [随机生成非对称密钥对](references/crypto-generate-asym-key-pair-randomly.md)
- [分段签名验签](references/crypto-rsa-sign-sig-verify-pkcs1-by-segment.md)
- [API参考：js-apis-cryptoframework](references/js-apis-cryptoframework.md)

## 完整示例代码

- [异步方法示例](assets/example_async.ets)
- [同步方法示例](assets/example_sync.ets)
- [完整流程示例](assets/example_complete.ets)
