---
name: hmos-crypto-architecture-kit-crypto-ecdsa-sign-sig-verify
description: 使用ECDSA密钥对进行签名验签操作，支持ECC256/SHA256算法，提供异步和同步两种实现方式，适用于数据完整性验证、身份认证场景
---

# 使用ECDSA密钥对签名验签(ArkTS)技能

## 功能描述

本技能提供使用ECDSA(Elliptic Curve Digital Signature Algorithm)密钥对进行签名验签操作的完整实现方案。支持ECC256密钥配合SHA256摘要算法，提供异步(Promise)和同步(Sync)两种实现方式，满足不同性能和场景需求。适用于数据完整性验证、身份认证、数字签名等安全场景。

## 使用场景

### 触发词
- "ECDSA签名验签"
- "使用ECC密钥签名"
- "椭圆曲线数字签名"
- "ECDSA密钥对签名"
- "ECC256签名验签"

### 能做
- 生成ECC256非对称密钥对
- 使用私钥对数据进行签名
- 使用公钥对签名进行验证
- 支持异步和同步两种调用方式
- 支持分段数据处理(update操作)

### 绝不做
- 不处理超出ECC算法规格支持的密钥长度(仅支持ECC224/ECC256/ECC384/ECC521)
- 不处理摘要算法不支持的情况(仅支持SHA224/SHA256/SHA384/SHA512)
- 不处理重复初始化Sign/Verify对象的情况
- 不处理DSA算法的NoHash摘要模式(不支持update操作)

### 补充
- ECC256密钥长度为256位，摘要算法使用SHA256
- 签名字符串参数格式为'ECC256|SHA256'
- 支持单次传入完整数据或分段update传入
- 验签操作必须在签名操作完成后进行，使用对应的公钥

## 调用规范和规则

### 输入约束
- 待签名数据：无长度限制，建议大数据量使用分段update
- 密钥算法：仅支持'ECC256'、'ECC224'、'ECC384'、'ECC521'
- 摘要算法：仅支持'SHA224'、'SHA256'、'SHA384'、'SHA512'
- 签名参数格式：必须为'密钥类型|摘要算法'，如'ECC256|SHA256'

### 执行约束
- 最大耗时：异步操作无限制，同步操作建议控制在数秒内
- 最大迭代次数：update操作可多次调用，无次数限制
- API调用顺序：必须遵循init→update(可选)→sign/verify的顺序
- 不支持重复初始化：Sign/Verify对象初始化后不可再次调用init

### 内容约束
- 禁止生成：禁止生成不符合ECC算法规格的密钥
- 禁止使用高危函数：禁止使用未经验证的第三方加密库
- 禁止操作：禁止在签名过程中修改密钥内容
- 必须校验：必须验证签名结果的有效性(验签返回值)

### 降级约束
- 密钥生成失败：提示用户检查算法参数，降级使用默认'ECC256'
- 签名失败：提示用户检查密钥和数据格式，提供错误码详情
- 验签失败：返回false结果，提示用户检查公钥和签名数据匹配性
- 大数据量处理：建议使用分段update方式，避免内存溢出

## 调用流程和步骤

### 步骤1：准备阶段(密钥生成)

**前置校验**：
1. 确认算法参数符合规格要求('ECC256'等)
2. 确认摘要算法支持('SHA256'等)
3. 确认开发环境支持@kit.CryptoArchitectureKit

**参数准备**：
```typescript
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

const keyGenAlg = 'ECC256';
const signAlg = 'ECC256|SHA256';
const verifyAlg = 'ECC256|SHA256';
```

### 步骤2：生成密钥对

**异步方式示例**：
```typescript
async function generateKeyPair(): Promise<cryptoFramework.KeyPair> {
  try {
    const generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
    const keyPair = await generator.generateKeyPair();
    console.info('Key pair generated successfully');
    return keyPair;
  } catch (error) {
    console.error('Failed to generate key pair:', error.message);
    throw error;
  }
}
```

**同步方式示例**：
```typescript
function generateKeyPairSync(): cryptoFramework.KeyPair {
  try {
    const generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
    const keyPair = generator.generateKeyPairSync();
    console.info('Key pair generated successfully');
    return keyPair;
  } catch (error) {
    console.error('Failed to generate key pair:', error.message);
    throw error;
  }
}
```

### 步骤3：签名操作(异步)

**完整流程示例**：
```typescript
async function signMessagePromise(priKey: cryptoFramework.PriKey): Promise<cryptoFramework.DataBlob> {
  try {
    const signer = cryptoFramework.createSign(signAlg);
    await signer.init(priKey);
    
    const input1: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer) 
    };
    const input2: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer) 
    };
    
    await signer.update(input1);
    const signData = await signer.sign(input2);
    console.info('Message signed successfully');
    return signData;
  } catch (error) {
    console.error('Failed to sign message:', error.message);
    throw error;
  }
}
```

### 步骤4：验签操作(异步)

**完整流程示例**：
```typescript
async function verifyMessagePromise(
  signMessageBlob: cryptoFramework.DataBlob, 
  pubKey: cryptoFramework.PubKey
): Promise<boolean> {
  try {
    const verifier = cryptoFramework.createVerify(verifyAlg);
    await verifier.init(pubKey);
    
    const input1: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer) 
    };
    const input2: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer) 
    };
    
    await verifier.update(input1);
    const result = await verifier.verify(input2, signMessageBlob);
    console.info('Verification result:', result);
    return result;
  } catch (error) {
    console.error('Failed to verify message:', error.message);
    throw error;
  }
}
```

### 步骤5：同步方式实现

**签名示例**：
```typescript
function signMessageSync(priKey: cryptoFramework.PriKey): cryptoFramework.DataBlob {
  try {
    const signer = cryptoFramework.createSign(signAlg);
    signer.initSync(priKey);
    
    const input1: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer) 
    };
    const input2: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer) 
    };
    
    signer.updateSync(input1);
    const signData = signer.signSync(input2);
    console.info('Message signed successfully');
    return signData;
  } catch (error) {
    console.error('Failed to sign message:', error.message);
    throw error;
  }
}
```

**验签示例**：
```typescript
function verifyMessageSync(
  signMessageBlob: cryptoFramework.DataBlob, 
  pubKey: cryptoFramework.PubKey
): boolean {
  try {
    const verifier = cryptoFramework.createVerify(verifyAlg);
    verifier.initSync(pubKey);
    
    const input1: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer) 
    };
    const input2: cryptoFramework.DataBlob = { 
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer) 
    };
    
    verifier.updateSync(input1);
    const result = verifier.verifySync(input2, signMessageBlob);
    console.info('Verification result:', result);
    return result;
  } catch (error) {
    console.error('Failed to verify message:', error.message);
    throw error;
  }
}
```

### 步骤6：完整流程示例

**异步完整流程**：
```typescript
async function mainAsync() {
  try {
    const keyPair = await generateKeyPair();
    const signData = await signMessagePromise(keyPair.priKey);
    const verifyResult = await verifyMessagePromise(signData, keyPair.pubKey);
    
    if (verifyResult === true) {
      console.info('Verification successful: The signature is valid.');
    } else {
      console.error('Verification failed: The signature is invalid.');
    }
  } catch (error) {
    console.error('Error in main flow:', error.message);
  }
}
```

**同步完整流程**：
```typescript
function mainSync() {
  try {
    const keyPair = generateKeyPairSync();
    const signData = signMessageSync(keyPair.priKey);
    const verifyResult = verifyMessageSync(signData, keyPair.pubKey);
    
    if (verifyResult === true) {
      console.info('Verification successful: The signature is valid.');
    } else {
      console.error('Verification failed: The signature is invalid.');
    }
  } catch (error) {
    console.error('Error in main flow:', error.message);
  }
}
```

### 步骤7：错误处理

**统一错误处理代码**：
```typescript
function handleError(error: any): void {
  const errorCode = error.code || 'UNKNOWN';
  const errorMsg = error.message || 'Unknown error occurred';
  
  switch (errorCode) {
    case 401:
      console.error('Invalid parameters:', errorMsg);
      console.error('Possible causes: Missing mandatory parameters, incorrect types, or verification failed');
      break;
    case 801:
      console.error('Operation not supported:', errorMsg);
      break;
    case 17620001:
      console.error('Memory operation failed:', errorMsg);
      break;
    case 17620002:
      console.error('Parameter conversion failed:', errorMsg);
      break;
    case 17630001:
      console.error('Crypto operation error:', errorMsg);
      break;
    default:
      console.error('Unknown error:', errorMsg);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 非法入参 | 检查参数是否完整、类型是否正确、是否符合验证要求 |
| 801 | 操作不支持 | 检查算法参数是否在支持的规格范围内 |
| 17620001 | 内存操作失败 | 检查系统内存状态，减少数据量或使用分段处理 |
| 17620002 | 参数转换失败 | 检查参数格式，确保使用正确的ArkTS类型 |
| 17630001 | 加密操作错误 | 检查算法库状态，确认密钥和数据格式正确 |
| 17630001 | DSA NoHash不支持update | 使用其他摘要算法或直接调用sign接口 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CryptoArchitectureKit": "系统Kit，无需额外安装",
    "@kit.ArkTS": "系统Kit，无需额外安装"
  }
}
```

### 环境要求
- HarmonyOS API version 9+ (异步接口)
- HarmonyOS API version 12+ (同步接口)
- DevEco Studio 3.0+

### 常见编译问题

**问题1：找不到@kit.CryptoArchitectureKit**
```
Error: Cannot find module '@kit.CryptoArchitectureKit'
```
**解决方法**：确认项目SDK版本>=9，在oh-package.json5中添加依赖声明

**问题2：接口不存在**
```
Error: Property 'createSign' does not exist on type 'cryptoFramework'
```
**解决方法**：检查API version是否符合要求，同步接口需要API version 12+

**问题3：同步接口调用失败**
```
Error: sync failed: errCode: 17620001
```
**解决方法**：检查内存状态，大数据量建议使用异步接口或分段处理

## 常见问题与解决方法

### Q1：生成的密钥长度不符合预期
**原因**：算法参数字符串格式不正确
**解决方法**：
- 确认使用正确的算法字符串'ECC256'、'ECC384'等
- 不要使用'ECC-256'或其他分隔符格式
- 参考[非对称密钥生成和转换规格](references/crypto-asym-key-generation-conversion-spec.md)

### Q2：签名操作失败
**原因**：密钥未初始化或参数格式错误
**解决方法**：
- 确保在调用sign前已完成init操作
- 确认签名算法字符串格式为'密钥类型|摘要算法'
- 检查私钥(PriKey)是否正确传入

### Q3：验签返回false
**原因**：公钥不匹配或数据不一致
**解决方法**：
- 确认使用签名时对应的公钥(PubKey)
- 验证update传入的数据与签名时的数据一致
- 检查签名数据(signMessageBlob)是否完整未损坏

### Q4：update操作报错
**原因**：初始化未完成或数据格式错误
**解决方法**：
- 确保在update前已完成init操作
- 检查DataBlob数据格式，确保data为Uint8Array
- 对于大数据量，建议分段调用update避免内存溢出

### Q5：同步接口耗时过长导致失败
**原因**：主线程时间限制或数据量过大
**解决方法**：
- 对于大密钥(RSA2048以上)或大数据量，使用异步接口
- 考虑使用多线程并发处理
- 分段调用updateSync减少单次处理数据量

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "keyPairGenerated": true,
  "signOperation": "completed",
  "verifyResult": true,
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
  ],
  "algorithm": "ECC256|SHA256",
  "implementation": "async/sync"
}
```

## 参考文档

- [使用ECDSA密钥对签名验签开发指导](references/crypto-ecdsa-sign-sig-verify.md)
- [签名验签算法规格：ECDSA](references/crypto-sign-sig-verify-overview.md)
- [非对称密钥生成和转换规格：ECC](references/crypto-asym-key-generation-conversion-spec.md)
- [随机生成非对称密钥对](references/crypto-generate-asym-key-pair-randomly.md)
- [cryptoFramework API参考](references/js-apis-cryptoframework.md)

## 完整示例代码

- [异步方式完整示例](assets/ecdsa_sign_verify_async.ets)
- [同步方式完整示例](assets/ecdsa_sign_verify_sync.ets)
- [分段处理示例](assets/ecdsa_sign_verify_segment.ets)
