---
name: hmos-universal-keystore-kit-huks-encryption-decryption-arkts
description: 使用HUKS API进行密钥加解密操作,支持AES/RSA/SM2等多种算法,最大密钥别名128字节,适用于数据加密、安全通信场景
---

# 加解密(ArkTS)技能

## 功能描述

本技能提供基于HarmonyOS Universal Keystore Kit (HUKS) 的密钥加解密能力,支持多种加密算法(AES、RSA、SM2、DES等)的密钥生成、数据加密、数据解密和密钥删除操作。采用三段式接口设计(initSession->finishSession),确保密钥操作的安全性和完整性。

**核心能力**:
- 密钥生成: 支持AES128/256、RSA2048、SM2、DES64等密钥生成
- 数据加密: 支持多种分组模式(CBC/GCM/CCM/ECB)和填充模式
- 数据解密: 使用相同密钥和参数解密数据
- 密钥管理: 密钥生成后可查询、删除

**技术特点**:
- 密钥不出TEE原则: 密钥材料不离开安全环境
- 三段式操作: initSession初始化会话,finishSession完成操作
- 异步接口: 支持Promise和Callback两种调用方式
- 多算法支持: AES、RSA、SM2、DES等多种加密算法

## 使用场景

### 触发词
- "加密数据"
- "解密数据"
- "AES加密"
- "RSA加密"
- "SM2加密"
- "HUKS加解密"
- "密钥加解密"
- "数据加解密"

### 能做
- 生成用于加解密的密钥(AES/RSA/SM2/DES)
- 使用密钥加密数据(支持多种分组模式和填充模式)
- 使用密钥解密数据
- 删除不再使用的密钥
- 支持不同的加密场景(AES/CBC/PKCS7、AES/GCM/NoPadding、RSA/ECB/PKCS1_V1_5等)

### 绝不做
- 密钥导入(需使用importKeyItem接口)
- 密钥导出(需使用exportKeyItem接口)
- 密钥证明(需使用attestKeyItem接口)
- 密钥协商(需使用agreeKey接口)
- 签名验签(需使用sign/verify接口)
- Mac计算(需使用mac接口)

### 补充
- 加解密操作前必须先生成密钥
- 加解密参数必须与密钥生成参数匹配
- 密钥别名最大长度128字节,建议不包含敏感信息
- 不同算法有不同的参数要求(如AES CBC需要IV,GCM需要NONCE和AAD)
- 解密时必须使用加密时的相同密钥和参数

## 调用规范和规则

### 输入约束
- 密钥别名: 最大128字节,字符串格式,建议不包含个人信息等敏感词汇
- 加密数据: Uint8Array格式
- 密钥长度: AES支持128/256/512位,RSA支持2048/3072/4096位,SM2固定256位
- 算法参数:
  - AES CBC模式: 必须提供IV(16字节随机数,等于AES块大小;12字节会触发12000003)
  - AES GCM模式: 可选NONCE(12字节)和AAD
  - AES CCM模式: 可选NONCE(7-13字节)和AAD,必选AEAD_TAG_LEN
  - RSA: 必须指定分组模式(ECB)、填充模式(PKCS1_V1_5/OAEP)、摘要算法(SHA256/SM3)
  - SM2: 必须指定摘要算法SM3

### 执行约束
- 最大耗时: 单次加密/解密操作不超过10秒
- 操作顺序: 必须按照 generateKeyItem -> initSession -> finishSession -> deleteKeyItem 的顺序执行
- 会话管理: initSession后必须在同一会话中完成finishSession或abortSession
- 并发限制: 最大会话数受系统限制(错误码12000010)
- 密钥唯一性: 相同别名密钥只能生成一次(错误码12000017)

### 内容约束
- 禁止使用已删除的密钥进行加解密
- 禁止使用错误的算法参数(会返回错误码12000002/12000003)
- 禁止在未初始化会话时调用finishSession
- 禁止使用不属于加解密用途的密钥(需在生成时指定PURPOSE_ENCRYPT|PURPOSE_DECRYPT)
- 加密和解密必须使用相同的算法参数

### 降级约束
- 密钥不存在: 提示用户先调用密钥生成技能(hmos-universal-keystore-kit-key-generation)
- 算法不支持: 提示可用算法列表,建议使用AES或RSA
- 参数缺失: 根据算法类型提示必需参数(如AES CBC需要IV)
- 密钥别名冲突: 提示密钥已存在,建议删除旧密钥或使用新别名
- 会话失败: 调用abortSession终止会话,提示用户重新开始

## 调用流程和步骤

### 步骤1: 准备阶段

**前置校验**:
1. 检查密钥别名是否存在(使用hasKeyItem接口)
2. 如果密钥已存在,提示用户是否删除旧密钥或使用新别名
3. 验证算法参数是否完整和有效

**参数准备**:

```typescript
import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';

// ArkTS 限制: throw 只能抛出 Error 或其子类。BusinessError 是接口不能 new,
// 故定义 HuksError(extends Error) 携带 code,在各 catch 中统一 throw new HuksError(...)
class HuksError extends Error {
  code: number;
  constructor(code: number, message: string) {
    super(message);
    this.code = code;
    this.name = 'HuksError';
  }
}

// AES加密示例 - 准备密钥别名和IV
// 注意: CBC模式的IV必须为16字节(等于AES块大小);GCM的NONCE才用12字节
let aesKeyAlias = 'test_aesKeyAlias';
let IV = cryptoFramework.createRandom().generateRandomSync(16).data;
let plainText = '123456';

// 转换函数
function stringToUint8Array(str: string): Uint8Array {
  let arr: number[] = [];
  for (let i = 0, j = str.length; i < j; ++i) {
    arr.push(str.charCodeAt(i));
  }
  return new Uint8Array(arr);
}

function uint8ArrayToString(fileData: Uint8Array): string {
  let dataString = '';
  for (let i = 0; i < fileData.length; i++) {
    dataString += String.fromCharCode(fileData[i]);
  }
  return dataString;
}
```

### 步骤2: 生成密钥

**密钥生成参数配置**:

```typescript
function getAesGenerateProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT |
          huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }];
  return properties;
}

async function generateAesKey(): Promise<void> {
  let genProperties = getAesGenerateProperties();
  let options: huks.HuksOptions = {
    properties: genProperties
  };
  
  await huks.generateKeyItem(aesKeyAlias, options)
    .then(() => {
      console.info('promise: generate AES Key success');
    })
    .catch((error: BusinessError) => {
      console.error(`promise: generate AES Key failed, errCode: ${error.code}, errMsg: ${error.message}`);
      throw new HuksError(error.code, error.message);
    });
}
```

### 步骤3: 加密数据

**加密参数配置(AES/CBC/PKCS7)**:

```typescript
function getAesEncryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_PKCS7
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_CBC
  }, {
    tag: huks.HuksTag.HUKS_TAG_IV,
    value: IV  // 必选参数
  }];
  return properties;
}

let handle: number;
let cipherData: Uint8Array;

async function encryptData(): Promise<void> {
  let encryptProperties = getAesEncryptProperties();
  let options: huks.HuksOptions = {
    properties: encryptProperties,
    inData: stringToUint8Array(plainText)
  };
  
  // 步骤3.1: 初始化会话,获取handle
  await huks.initSession(aesKeyAlias, options)
    .then((data) => {
      handle = data.handle;
      console.info('promise: init EncryptData success');
    })
    .catch((error: BusinessError) => {
      console.error(`promise: init EncryptData failed, errCode: ${error.code}, errMsg: ${error.message}`);
      throw new HuksError(error.code, error.message);
    });
  
  // 步骤3.2: 结束会话,获取加密密文
  await huks.finishSession(handle, options)
    .then((data) => {
      cipherData = data.outData as Uint8Array;
      console.info('promise: encrypt data success, cipher: ' + uint8ArrayToString(cipherData));
    })
    .catch((error: BusinessError) => {
      console.error(`promise: encrypt data failed, errCode: ${error.code}, errMsg: ${error.message}`);
      // 出错时终止会话(必须 await,避免未处理的 Promise 拒绝)
      await huks.abortSession(handle, options);
      throw new HuksError(error.code, error.message);
    });
}
```

> **ArkTS 语法约束(arkts-limited-throw)**: ArkTS 中 `throw` 语句只接受 `Error` 或其子类的实例,不接受任意类型值。`throw error`(error 为 `unknown`)和 `throw error as BusinessError` 都会被编译器拒绝(报错 arkts-limited-throw)。`BusinessError` 是接口而非类,不能直接 `new`。正确做法是定义一个继承 `Error` 的具体类来携带 code:

```typescript
class HuksError extends Error {
  code: number;
  constructor(code: number, message: string) {
    super(message);
    this.code = code;
    this.name = 'HuksError';
  }
}
```

> 然后在 catch 中 `throw new HuksError(error.code, error.message);` 重新抛出,调用方再用 `error as BusinessError` 读取 code/message。

### 步骤4: 解密数据

**解密参数配置**:

```typescript
function getAesDecryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_PKCS7
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_CBC
  }, {
    tag: huks.HuksTag.HUKS_TAG_IV,
    value: IV  // 必须使用加密时的相同IV
  }];
  return properties;
}

async function decryptData(): Promise<void> {
  let decryptOptions = getAesDecryptProperties();
  let options: huks.HuksOptions = {
    properties: decryptOptions,
    inData: cipherData
  };
  
  // 步骤4.1: 初始化会话
  await huks.initSession(aesKeyAlias, options)
    .then((data) => {
      handle = data.handle;
      console.info('promise: init DecryptData success');
    })
    .catch((error: BusinessError) => {
      console.error(`promise: init DecryptData failed, errCode: ${error.code}, errMsg: ${error.message}`);
      throw new HuksError(error.code, error.message);
    });
  
  // 步骤4.2: 结束会话,获取解密结果
  await huks.finishSession(handle, options)
    .then((data) => {
      console.info('promise: decrypt data success, plain: ' + uint8ArrayToString(data.outData as Uint8Array));
    })
    .catch((error: BusinessError) => {
      console.error(`promise: decrypt data failed, errCode: ${error.code}, errMsg: ${error.message}`);
      await huks.abortSession(handle, options);
      throw new HuksError(error.code, error.message);
    });
}
```

### 步骤5: 删除密钥

**密钥清理**:

```typescript
async function deleteKey(): Promise<void> {
  let emptyOptions: huks.HuksOptions = {
    properties: []
  };
  
  await huks.deleteKeyItem(aesKeyAlias, emptyOptions)
    .then(() => {
      console.info('promise: delete key success');
    })
    .catch((error: BusinessError) => {
      console.error(`promise: delete key failed, errCode: ${error.code}, errMsg: ${error.message}`);
      throw new HuksError(error.code, error.message);
    });
}
```

### 步骤6: 完整流程示例

```typescript
import { BusinessError } from '@kit.BasicServicesKit';

async function encryptionDecryptionFlow(): Promise<void> {
  try {
    // 1. 生成密钥
    await generateAesKey();
    
    // 2. 加密数据
    await encryptData();
    
    // 3. 解密数据
    await decryptData();
    
    // 4. 删除密钥(可选,根据需求)
    await deleteKey();
    
    console.info('Complete encryption-decryption flow success');
  } catch (error) {
    console.error('Encryption-decryption flow failed:', error);
  }
}
```

### 其他算法示例

**AES/GCM/NoPadding加密**:

```typescript
// GCM模式需要NONCE(12字节)和AAD
let NONCE = cryptoFramework.createRandom().generateRandomSync(12).data;
let AAD = stringToUint8Array('1234567890123456');

function getAesGcmEncryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_NONE
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_GCM
  }, {
    tag: huks.HuksTag.HUKS_TAG_NONCE,
    value: NONCE  // 可选参数
  }, {
    tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA,
    value: AAD  // 可选参数
  }];
  return properties;
}

// GCM解密时需要从密文末尾提取AEAD_TAG(GCM固定16字节),并显式附加到解密参数
// 注意: 加密结果 = 密文主体 + AEAD_TAG(末尾16字节)
function getAesGcmDecryptProperties(cipherData: Uint8Array): huks.HuksParam[] {
  let tag = cipherData.slice(cipherData.length - 16);  // 必选:从密文末尾提取
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_NONE
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_GCM
  }, {
    tag: huks.HuksTag.HUKS_TAG_NONCE,
    value: NONCE  // 必须与加密时一致
  }, {
    tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA,
    value: AAD  // 必须与加密时一致
  }, {
    tag: huks.HuksTag.HUKS_TAG_AE_TAG,
    value: tag
  }];
  return properties;
}
```

> **GCM 解密关键**: 解密时 `inData` 传**去掉末尾16字节TAG后的密文主体**,`HUKS_TAG_AE_TAG` 传末尾16字节。若把完整密文(含TAG)作为 inData 又同时传 AE_TAG,会触发 12000003。

**RSA/ECB/PKCS1_V1_5加密**:

```typescript
function getRsaGenerateProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_RSA
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT |
          huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }];
  return properties;
}

function getRsaEncryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_RSA
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_PKCS1_V1_5
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_ECB
  }, {
    tag: huks.HuksTag.HUKS_TAG_DIGEST,
    value: huks.HuksKeyDigest.HUKS_DIGEST_NONE
  }];
  return properties;
}
```

**SM2加密**:

```typescript
function getSm2GenerateProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_SM2
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT |
          huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }];
  return properties;
}

function getSm2EncryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_SM2
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_DIGEST,
    value: huks.HuksKeyDigest.HUKS_DIGEST_SM3  // SM2必须使用SM3摘要
  }];
  return properties;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。可能原因:1.必选参数未指定 2.参数类型不正确 3.参数校验失败 | 检查密钥别名、算法参数等是否正确填写 |
| 801 | API不支持 | 检查API版本是否满足要求(API version ≥ 9) |
| 12000001 | 算法模式不支持 | 使用支持的算法(AES/RSA/SM2/DES),检查分组模式和填充模式组合 |
| 12000002 | 算法参数缺失 | 补充必需参数(如AES CBC需要IV,GCM需要NONCE,AAD可选) |
| 12000003 | 算法参数无效 | 检查参数值是否在有效范围内(如密钥长度、IV长度等) |
| 12000004 | 文件操作失败 | 检查密钥存储权限,确保应用有访问HUKS的权限 |
| 12000005 | IPC通信失败 | 检查系统服务状态,可能是HUKS服务异常 |
| 12000006 | 密码引擎错误 | 检查算法库是否正常,可能是硬件或驱动问题 |
| 12000010 | 会话数已达上限 | 等待其他会话结束,或调用abortSession释放会话 |
| 12000011 | 查询实体不存在(密钥不存在) | 先调用generateKeyItem生成密钥 |
| 12000012 | 设备环境或输入参数异常 | 检查设备环境,确保HUKS服务正常运行 |
| 12000014 | 内存不足 | 减少并发操作数量,释放系统资源 |
| 12000017 | 相同别名密钥已存在 | 删除旧密钥或使用新的密钥别名 |
| 12000018 | 输入参数无效 | 检查输入数据格式(Uint8Array),确保数据不为空 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.UniversalKeystoreKit": "系统Kit,无需声明",
    "@kit.CryptoArchitectureKit": "系统Kit,无需声明",
    "@kit.BasicServicesKit": "系统Kit,无需声明"
  }
}
```

### 环境要求
- HarmonyOS API version: ≥ 9 (本技能验证基于 API 24 / SDK 6.1.1)
- 开发环境: DevEco Studio
- 运行环境: HarmonyOS设备
- 系统能力: SystemCapability.Security.Huks.Core (API 9-11为Extension,API 12+为Core)
- **Windows 路径长度限制**: hvigor 构建工具受 Windows MAX_PATH(259字符)限制。项目根路径过长会导致 `:entry:default@ProcessResource` 报错 `00306001 Specification Limit Violation: The length of path exceeds the maximum length: 259`。**解决方法**: 将工程放在短路径下(如 `D:\h154\<AppName>`),或简化项目名/模块名,避免 junction(junction 会被 hvigor 解析回真实长路径,无效)。
- **签名配置**: 仅构建(不入设备)时无需签名,build 会输出 `*-unsigned.hap`/`*-unsigned.app` 并 WARN "No signingConfigs profile is configured"。入设备运行前需在 DevEco Studio 中配置 signingConfigs。

### 常见编译问题

**问题1: 导入模块失败**
```
Module '@kit.UniversalKeystoreKit' not found
```
**解决方法**: 确保使用HarmonyOS API version ≥ 9,在DevEco Studio中正确配置项目SDK版本

**问题2: BusinessError类型未定义**
```
Cannot find name 'BusinessError'
```
**解决方法**: 添加导入语句 `import { BusinessError } from '@kit.BasicServicesKit';`

**问题3: HuksParam等类型未定义**
```
Cannot find name 'HuksParam'
```
**解决方法**: 使用完整类型名称 `huks.HuksParam`,或确保正确导入huks模块

**问题4: cryptoFramework未定义**
```
Cannot find name 'cryptoFramework'
```
**解决方法**: 添加导入语句 `import { cryptoFramework } from '@kit.CryptoArchitectureKit';`

**问题5: IV生成失败**
```
generateRandomSync is not a function
```
**解决方法**: 使用正确的API调用方式 `cryptoFramework.createRandom().generateRandomSync(12).data`

**问题6: ArkTS throw 语句报错(arkts-limited-throw)**
```
"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
**原因**: `throw error` 中 catch 的 `error` 是 `unknown` 类型,ArkTS 只允许抛出 `Error` 或其子类。`throw error as BusinessError` 同样被拒(`as` 表达式形式不被接受)。`BusinessError` 是接口不能直接 `new`。
**解决方法**: 定义继承 `Error` 的具体类携带 code,在 catch 中 `throw new HuksError(code, message)`:
```typescript
class HuksError extends Error {
  code: number;
  constructor(code: number, message: string) {
    super(message);
    this.code = code;
    this.name = 'HuksError';
  }
}
// catch 中: throw new HuksError((error as BusinessError).code, (error as BusinessError).message);
```

**问题7: 路径超长导致 ProcessResource 失败**
```
00306001 Specification Limit Violation: The length of path exceeds the maximum length: 259.
```
**解决方法**: 把工程移到短路径(如 `D:\xx\<AppName>`),简化项目名/模块名。junction 无效(hvigor 会解析回真实路径)。

**问题8: abortSession 未 await 导致未处理的 Promise 拒绝**
**解决方法**: catch 中清理会话必须 `await huks.abortSession(handle, options);`,不能省略 `await`,否则 abort 本身失败时会产生未捕获拒绝。

**问题9: hasKeyItem 接口用法**
检查密钥是否存在(步骤1前置校验):
```typescript
let emptyOptions: huks.HuksOptions = { properties: [] };
let exists: boolean = await huks.hasKeyItem(keyAlias, emptyOptions);
if (exists) {
  await huks.deleteKeyItem(keyAlias, emptyOptions);  // 清理旧密钥
}
```

## 常见问题与解决方法

### Q1: 密钥生成失败,提示密钥已存在(错误码12000017)
**原因**: 使用了已存在的密钥别名
**解决方法**:
- 先使用deleteKeyItem删除旧密钥
- 或使用新的密钥别名
- 使用hasKeyItem接口检查密钥是否已存在

### Q2: 加密失败,提示参数缺失(错误码12000002)
**原因**: 未提供算法必需的参数
**解决方法**:
- AES CBC模式: 必须提供IV参数
- AES GCM模式: 提供NONCE(可选)和AAD(可选)
- AES CCM模式: 提供NONCE、AAD、AEAD_TAG_LEN
- RSA: 必须指定BLOCK_MODE、PADDING、DIGEST

### Q3: 解密失败,密文格式错误
**原因**: 解密参数与加密参数不匹配
**解决方法**:
- 确保使用相同的密钥别名
- 确保使用相同的IV/NONCE/AAD参数
- GCM模式解密时需要提取AEAD_TAG(密文最后16字节)
- CCM模式解密时需要提取AEAD_TAG(长度由AEAD_TAG_LEN决定)

### Q4: 会话初始化失败(错误码12000010)
**原因**: 系统并发会话数已达上限
**解决方法**:
- 等待其他会话结束
- 调用abortSession释放未完成的会话
- 减少并发加解密操作数量

### Q5: 密钥删除后再次使用失败(错误码12000011)
**原因**: 使用了已删除的密钥
**解决方法**:
- 使用hasKeyItem检查密钥是否存在
- 如果密钥已删除,重新生成密钥
- 避免在密钥删除后继续使用

### Q6: 数据类型转换错误
**原因**: 输入数据类型不正确
**解决方法**:
- 使用stringToUint8Array函数将字符串转换为Uint8Array
- 确保plainText、IV、NONCE等参数为Uint8Array类型
- 使用uint8ArrayToString函数查看Uint8Array内容

### Q7: 算法不支持(错误码12000001)
**原因**: 使用了不支持的算法或参数组合
**解决方法**:
- 查看支持的算法规格(参考加密_解密介绍及算法规格文档)
- 使用推荐的算法组合(AES/CBC/PKCS7、AES/GCM/NoPadding、RSA/ECB/PKCS1_V1_5)
- 避免使用不支持的分组模式或填充模式组合

### Q8: 多次加密使用相同密钥失败
**原因**: 未正确管理密钥生命周期
**解决方法**:
- 密钥生成后可多次使用,无需每次重新生成
- 使用hasKeyItem检查密钥状态
- 在应用退出或密钥废弃时删除密钥

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "operation": "encryption-decryption",
  "keyAlias": "test_aesKeyAlias",
  "algorithm": "AES-128-CBC-PKCS7",
  "plainTextSize": 6,
  "cipherDataSize": 16,
  "decryptedText": "123456",
  "apiUsed": [
    "huks.generateKeyItem",
    "huks.initSession",
    "huks.finishSession",
    "huks.deleteKeyItem"
  ],
  "sessionHandle": 12345,
  "executionTime": "2.5s"
}
```

**字段说明**:
- status: 操作状态(success/failed)
- operation: 操作类型(encryption/decryption/encryption-decryption)
- keyAlias: 密钥别名
- algorithm: 加密算法(格式: 算法-密钥长度-分组模式-填充模式)
- plainTextSize: 明文数据长度(字节)
- cipherDataSize: 密文数据长度(字节)
- decryptedText: 解密后的文本内容
- apiUsed: 使用的API列表
- sessionHandle: 会话句柄值
- executionTime: 执行耗时

## 参考文档

- [加密/解密介绍及算法规格](references/huks-encryption-decryption-overview.md)
- [密钥生成介绍及算法规格](references/huks-key-generation-overview.md)
- [密钥导入介绍及算法规格](references/huks-key-import-overview.md)
- [密钥删除(ArkTS)](references/huks-delete-key-arkts.md)
- [HUKS API参考(js-apis-huks)](references/js-apis-huks.md)

## 完整示例代码

- [AES/CBC/PKCS7加解密完整示例](assets/aes_cbc_pkcs7_encryption_decryption.ets)
- [AES/GCM/NoPadding加解密完整示例](assets/aes_gcm_nopadding_encryption_decryption.ets)
- [AES/CCM/NoPadding加解密完整示例](assets/aes_ccm_nopadding_encryption_decryption.ets)
- [RSA/ECB/PKCS1_V1_5加解密完整示例](assets/rsa_ecb_pkcs1_v1_5_encryption_decryption.ets)
- [RSA/ECB/OAEP/SHA256加解密完整示例](assets/rsa_ecb_oaep_sha256_encryption_decryption.ets)
- [SM2加解密完整示例](assets/sm2_encryption_decryption.ets)
