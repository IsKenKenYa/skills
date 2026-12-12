---
name: hmos-device-certificate-kit-create-parse-verify-cert-object
description: 创建X509证书对象并解析其字段信息(版本、序列号、颁发者、主体等),验证证书签名和有效期,适用于证书有效性校验场景
---

# 证书对象的创建、解析和校验技能

## 功能描述

本技能提供X509证书对象的创建、解析和校验功能。支持基于PEM或DER格式的证书数据创建证书对象,解析证书的关键字段信息(版本、序列号、颁发者名称、主体名称等),验证证书签名有效性,以及校验证书在指定日期的有效期。

**核心能力**:
- 创建X509证书对象(支持PEM/DER格式)
- 解析证书字段信息(版本、序列号、颁发者、主体、公钥等)
- 验证证书签名
- 校验证书有效期

**适用范围**: X.509标准证书,支持PEM和DER两种编码格式

**限制条件**: 
- 证书数据必须为有效的X.509格式
- 验证签名需要提供正确的公钥
- 有效期校验需使用ASN.1时间格式

**典型场景**: 证书有效性验证、SSL/TLS证书校验、数字证书管理

## 使用场景

### 触发词
- "创建证书对象"
- "解析证书"
- "验证证书"
- "校验证书有效性"
- "证书验签"
- "X509证书操作"

### 能做
- 创建X509证书对象并获取证书实例
- 提取证书版本、序列号、颁发者、主体等字段信息
- 获取证书公钥并验证签名
- 校验证书在指定日期的有效性
- 获取证书的字符串表示形式

### 绝不做
- 不处理证书链验证(仅支持单个证书)
- 不执行证书吊销状态检查
- 不生成或签发新证书
- 不修改证书内容

### 补充
- 自签名证书可使用自身公钥验签
- 有效期校验日期格式为ASN.1时间格式(如"20230930000001Z")
- 证书数据需转换为Uint8Array格式传入
- `getCertSerialNumber()` 返回bigint类型(API 10+),旧方法`getSerialNumber()`已废弃
- `getIssuerName(EncodingType)` API 20+返回string,`getSubjectName(EncodingType)` 始终返回DataBlob(需解码`.data`字段)
- `getPublicKey()` 返回`cryptoFramework.PubKey`类型,需导入`@kit.CryptoArchitectureKit`

## 调用规范和规则

### 输入约束
- **证书数据格式**: PEM或DER格式
- **证书数据类型**: Uint8Array
- **编码格式**: 必须指定cert.EncodingFormat.FORMAT_PEM或FORMAT_DER
- **有效期日期**: ASN.1时间格式字符串(如"YYMMDDHHMMSSZ")
- **证书大小**: 无明确限制,但受系统内存约束

### 执行约束
- **异步调用**: 所有API支持callback和Promise两种异步模式
- **错误处理**: 必须捕获BusinessError异常
- **公钥来源**: 自签名证书使用本证书公钥,非自签名需上级证书公钥
- **编码类型**: getSubjectName支持可选的EncodingType参数(API 12+)
- **异常处理要求**: `getVersion()`、`getCertSerialNumber()`、`getIssuerName()`、`getSubjectName()`、`toString()`、`getPublicKey()`、`checkValidityWithDate()` 等方法可能抛出异常,ArkTS编译器会对此类方法产生"Function may throw exceptions"警告,必须使用try-catch包裹,否则可能影响编译
- **API版本差异**: `getIssuerName(EncodingType)` 和 `toString(EncodingType)` 重载从API 20+开始支持,返回string类型;API 20以下使用无参版本,返回DataBlob类型

### 内容约束
- **禁止操作**: 不允许修改证书原始数据
- **禁止伪造**: 禁止使用虚假证书数据进行验签
- **数据完整性**: 证书数据必须完整,不能截断或损坏

### 降级约束
- **证书格式错误**: 提示证书数据无效,建议检查格式
- **验签失败**: 提示签名验证失败,建议检查公钥匹配性
- **有效期过期**: 提示证书已过期,建议更新证书
- **内存错误**: 建议减少证书数据大小或分批处理

## 调用流程和步骤

### 步骤1:准备阶段

**前置校验**:
1. 验证证书数据是否为有效的PEM或DER格式
2. 检查证书数据是否完整(PEM格式需包含BEGIN和END标记)
3. 确认编码格式与证书数据匹配

**参数准备**:
```typescript
import { cert } from '@kit.DeviceCertificateKit';
import { util } from '@kit.ArkTS';

// PEM格式证书数据
let certData = '-----BEGIN CERTIFICATE-----\n' +
  'MIIBLzCB1QIUO/QDVJwZLIpeJyPjyTvE43xvE5cwCgYIKoZIzj0EAwIwGjEYMBYG\n' +
  'A1UEAwwPRXhhbXBsZSBSb290IENBMB4XDTIzMDkwNDExMjAxOVoXDTI2MDUzMDEx\n' +
  'MjAxOVowGjEYMBYGA1UEAwwPRXhhbXBsZSBSb290IENBMFkwEwYHKoZIzj0CAQYI\n' +
  'KoZIzj0DAQcDQgAEHjG74yMIueO7z3T+dyuEIrhxTg2fqgeNB3SGfsIXlsiUfLTa\n' +
  'tUsU0i/sePnrKglj2H8Abbx9PK0tsW/VgqwDIDAKBggqhkjOPQQDAgNJADBGAiEA\n' +
  '0ce/fvA4tckNZeB865aOApKXKlBjiRlaiuq5mEEqvNACIQDPD9WyC21MXqPBuRUf\n' +
  'BetUokslUfjT6+s/X4ByaxycAA==\n' +
  '-----END CERTIFICATE-----\n';

// 转换为Uint8Array
let textEncoder = new util.TextEncoder();
let encodingBlob: cert.EncodingBlob = {
  data: textEncoder.encodeInto(certData),
  encodingFormat: cert.EncodingFormat.FORMAT_PEM
};
```

### 步骤2:创建证书对象

**示例代码(Callback模式)**:
```typescript
import { cert } from '@kit.DeviceCertificateKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

function createAndParseCert(): void {
  let textEncoder = new util.TextEncoder();
  let certData = '-----BEGIN CERTIFICATE-----\n' +
    'MIIBLzCB1QIUO/QDVJwZLIpeJyPjyTvE43xvE5cwCgYIKoZIzj0EAwIwGjEYMBYG\n' +
    'A1UEAwwPRXhhbXBsZSBSb290IENBMB4XDTIzMDkwNDExMjAxOVoXDTI2MDUzMDEx\n' +
    'MjAxOVowGjEYMBYGA1UEAwwPRXhhbXBsZSBSb290IENBMFkwEwYHKoZIzj0CAQYI\n' +
    'KoZIzj0DAQcDQgAEHjG74yMIueO7z3T+dyuEIrhxTg2fqgeNB3SGfsIXlsiUfLTa\n' +
    'tUsU0i/sePnrKglj2H8Abbx9PK0tsW/VgqwDIDAKBggqhkjOPQQDAgNJADBGAiEA\n' +
    '0ce/fvA4tckNZeB865aOApKXKlBjiRlaiuq5mEEqvNACIQDPD9WyC21MXqPBuRUf\n' +
    'BetUokslUfjT6+s/X4ByaxycAA==\n' +
    '-----END CERTIFICATE-----\n';
  
  let encodingBlob: cert.EncodingBlob = {
    data: textEncoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  
  cert.createX509Cert(encodingBlob, (err, x509Cert) => {
    if (err != null) {
      console.error(`createX509Cert failed, errCode:${err.code}, errMsg:${err.message}`);
      return;
    }
    console.info('createX509Cert result: success.');
    
    // 继续步骤3:解析证书字段
    parseCertFields(x509Cert);
  });
}
```

**示例代码(Promise模式)**:
```typescript
import { cert } from '@kit.DeviceCertificateKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

async function createAndParseCertAsync(): Promise<void> {
  let textEncoder = new util.TextEncoder();
  let certData = '-----BEGIN CERTIFICATE-----\n...';
  
  let encodingBlob: cert.EncodingBlob = {
    data: textEncoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  
  try {
    let x509Cert = await cert.createX509Cert(encodingBlob);
    console.info('createX509Cert result: success.');
    parseCertFields(x509Cert);
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createX509Cert failed, errCode:${e.code}, errMsg:${e.message}`);
  }
}
```

### 步骤3:解析证书字段信息

> **重要**: `getVersion()`、`getCertSerialNumber()`、`getIssuerName()`、`getSubjectName()`、`toString()` 等方法可能抛出BusinessError异常,必须用try-catch包裹。

**字段解析代码**:
```typescript
function parseCertFields(x509Cert: cert.X509Cert): void {
  try {
    // 获取证书版本
    let version = x509Cert.getVersion();
    console.info(`X509 version: ${version}`);
    
    // 获取证书序列号(返回bigint类型)
    let serial = x509Cert.getCertSerialNumber();
    console.info(`X509 serial: ${serial}`);
    
    // 获取证书颁发者名称
    // API 20+: getIssuerName(EncodingType) 返回 string
    // API 20以下: getIssuerName() 返回 DataBlob,需用TextDecoder解码
    let issuerName = x509Cert.getIssuerName(cert.EncodingType.ENCODING_UTF8);
    console.info(`X509 issuerName: ${issuerName}`);
    
    // 获取证书主体名称
    // 注意: getSubjectName() 始终返回 DataBlob,即使传入EncodingType也需解码
    let subjectNameBin = x509Cert.getSubjectName(cert.EncodingType.ENCODING_UTF8);
    let encoder = util.TextDecoder.create();
    let subjectName = encoder.decodeToString(subjectNameBin.data);
    console.info(`X509 subjectName: ${subjectName}`);
    
    // 获取证书字符串表示
    // API 20+: toString(EncodingType) 返回 string
    // API 20以下: toString() 返回 string
    let certString = x509Cert.toString(cert.EncodingType.ENCODING_UTF8);
    console.info(`X509 certString: ${certString}`);
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`parseCertFields failed, errCode:${e.code}, errMsg:${e.message}`);
  }
  
  // 继续步骤4:验证签名
  verifyCertSignature(x509Cert);
}
```

### 步骤4:验证证书签名

**签名验证代码**:
```typescript
function verifyCertSignature(x509Cert: cert.X509Cert): void {
  try {
    // 获取公钥(自签名证书使用自身公钥)
    // 返回类型为 cryptoFramework.PubKey,需导入 @kit.CryptoArchitectureKit
    let pubKey: cryptoFramework.PubKey = x509Cert.getPublicKey();
    
    // 验证签名
    x509Cert.verify(pubKey, (err, data) => {
      if (err == null) {
        console.info('verify result: success.');
        // 继续步骤5:校验有效期
        checkCertValidity(x509Cert);
      } else {
        console.error(`verify failed, errCode: ${err.code}, errMsg:${err.message}`);
      }
    });
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`getPublicKey failed, errCode: ${e.code}, errMsg:${e.message}`);
  }
}
```

### 步骤5:校验证书有效期

**有效期校验代码**:
```typescript
function checkCertValidity(x509Cert: cert.X509Cert): void {
  // 指定校验日期(ASN.1时间格式)
  let date = '20230930000001Z';
  
  try {
    x509Cert.checkValidityWithDate(date);
    console.info(`Certificate is valid at date: ${date}`);
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    if (e.code === 19030003) {
      console.error('Certificate has not taken effect yet.');
    } else if (e.code === 19030004) {
      console.error('Certificate has expired.');
    } else {
      console.error(`checkValidityWithDate failed, errCode: ${e.code}, errMsg:${e.message}`);
    }
  }
}
```

### 步骤6:错误处理和降级

**完整错误处理示例**:
```typescript
import { cert } from '@kit.DeviceCertificateKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

async function certOperationWithFallback(): Promise<void> {
  let textEncoder = new util.TextEncoder();
  let certData = '...'; // 证书数据
  let encodingBlob: cert.EncodingBlob = {
    data: textEncoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  
  try {
    let x509Cert = await cert.createX509Cert(encodingBlob);
    
    // 解析字段(可能抛出异常,需try-catch)
    try {
      let version = x509Cert.getVersion();
      let serial = x509Cert.getCertSerialNumber();
    } catch (parseError) {
      let pe: BusinessError = parseError as BusinessError;
      console.error(`Parse fields failed, errCode:${pe.code}, errMsg:${pe.message}`);
    }
    
    // 验签
    try {
      let pubKey: cryptoFramework.PubKey = x509Cert.getPublicKey();
      await x509Cert.verify(pubKey);
      console.info('Signature verification passed.');
    } catch (verifyError) {
      console.warn('Signature verification failed. Using fallback validation.');
      // 降级方案:仅检查有效期而不验签
      let date = '20230930000001Z';
      x509Cert.checkValidityWithDate(date);
    }
    
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    if (e.code === 401) {
      console.error('Invalid certificate parameters. Check certificate format.');
    } else if (e.code === 19020001) {
      console.error('Memory allocation failed. Certificate data may be too large.');
    } else if (e.code === 19030001) {
      console.error('Crypto operation error. Certificate may be corrupted.');
    } else {
      console.error(`Certificate operation failed: ${e.message}`);
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误:必填参数缺失、类型错误或校验失败 | 检查证书数据格式和参数类型 |
| 801 | 操作不支持 | 检查API版本兼容性 |
| 19020001 | 内存分配失败 | 减少证书数据大小或优化内存使用 |
| 19020002 | 运行时错误:内存拷贝失败、空指针等 | 检查证书数据完整性 |
| 19020003 | 参数检查失败(API 20+) | 验证EncodingType参数范围 |
| 19030001 | 加密算法操作错误 | 检查证书数据是否损坏 |
| 19030002 | 证书签名验证失败 | 检查公钥是否匹配证书 |
| 19030003 | 证书尚未生效 | 等待证书生效日期或调整校验日期 |
| 19030004 | 证书已过期 | 更换有效证书或调整校验日期 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DeviceCertificateKit": "系统Kit,无需额外安装,提供cert模块",
    "@kit.CryptoArchitectureKit": "系统Kit,无需额外安装,提供cryptoFramework.PubKey类型(verify方法公钥参数)",
    "@kit.BasicServicesKit": "系统Kit,用于BusinessError类型",
    "@kit.ArkTS": "系统Kit,用于util.TextEncoder/TextDecoder"
  }
}
```

> **注意**: `X509Cert.verify()` 的公钥参数类型为 `cryptoFramework.PubKey`,需导入 `@kit.CryptoArchitectureKit`。`X509Cert.getPublicKey()` 返回值即为该类型。

### 环境要求
- **HarmonyOS API**: API version 9+ (基础功能), API 12+ (EncodingType参数), API 20+ (getIssuerName/toString带EncodingType重载返回string)
- **设备类型**: 支持SystemCapability.Security.Cert的所有设备
- **元服务**: API version 12+支持在元服务中使用

### 常见编译问题

**问题1:找不到@kit.DeviceCertificateKit模块**
```
Error: Cannot find module '@kit.DeviceCertificateKit'
```
**解决方法**: 确保项目基于HarmonyOS SDK开发,DeviceCertificateKit为系统内置Kit

**问题2:TextEncoder未定义**
```
Error: 'TextEncoder' is not defined
```
**解决方法**: 导入util模块 `import { util } from '@kit.ArkTS'`

**问题3:EncodingType参数错误(API 12以下)**
```
Error: Property 'ENCODING_UTF8' does not exist
```
**解决方法**: API 12以下版本不支持EncodingType参数,使用无参数版本的方法

**问题4:证书数据格式错误**
```
Error: invalid parameters (errCode: 401)
```
**解决方法**: 
- PEM格式需包含完整的BEGIN/END标记
- DER格式需为二进制数据
- 确认encodingFormat与实际格式匹配

**问题5:ArkTS编译警告"Function may throw exceptions"**
```
WARN: ArkTS:WARN Function may throw exceptions. Special handling is required.
```
**解决方法**: `getVersion()`、`getCertSerialNumber()`、`getIssuerName()`、`getSubjectName()`、`toString()`、`getPublicKey()`、`checkValidityWithDate()` 等方法在API声明中标注了可能抛出异常,ArkTS编译器要求用try-catch包裹调用。将此类方法调用放入try-catch块中即可消除警告。

**问题6:getIssuerName(EncodingType)返回类型在不同API版本不同**
```
Error: Type 'DataBlob' is not assignable to type 'string'
```
**解决方法**: 
- API 20+: `getIssuerName(cert.EncodingType.ENCODING_UTF8)` 返回 `string`
- API 20以下: `getIssuerName()` 无参版本返回 `DataBlob`,需用 `util.TextDecoder.create().decodeToString(result.data)` 解码
- `getSubjectName()` 即使传入EncodingType也始终返回 `DataBlob`,必须解码`.data`字段

**问题7:项目路径过长导致编译失败(es2abc错误)**
```
ERROR: Failed to execute es2abc.
Error: Failed to find file '...filesInfo.txt' during input file resolution.
```
**解决方法**: Windows系统路径长度限制为260字符,深层目录中的项目编译缓存路径可能超限。将项目移至较短的根路径(如`C:\xxx`)后重新编译。或在`hvigor/hvigor-config.json5`中设置 `"daemon": false` 减少缓存路径层级。

**问题8:hvigor daemon崩溃(Specification Limit Violation)**
```
ERROR: 00306056 Specification Limit Violation
The daemon process was stopped.
```
**解决方法**: 在 `hvigor/hvigor-config.json5` 的 `execution` 节点中设置 `"daemon": false` 禁用守护进程,或增大 `nodeOptions.maxOldSpaceSize` 内存限制。多个hvigor daemon同时运行时也可能触发此问题,建议先关闭其他项目的daemon。

## 常见问题与解决方法

### Q1:如何区分PEM和DER格式证书?
**原因**: 证书编码格式不同
**解决方法**:
- PEM格式:文本格式,以`-----BEGIN CERTIFICATE-----`开头,以`-----END CERTIFICATE-----`结尾
- DER格式:二进制格式,无文本标记
- 根据格式设置对应的encodingFormat参数

### Q2:自签名证书如何验证签名?
**原因**: 自签名证书的签名者即证书主体
**解决方法**:
- 使用`x509Cert.getPublicKey()`获取本证书的公钥
- 使用该公钥调用`x509Cert.verify(pubKey)`验签
- 非自签名证书需使用上级证书的公钥

### Q3:有效期校验日期格式是什么?
**原因**: ASN.1时间格式要求
**解决方法**:
- 格式为"YYMMDDHHMMSSZ"(UTC时间)
- 例如:"20230930000001Z"表示2023年9月30日00:00:01 UTC
- 必须以'Z'结尾表示UTC时间

### Q4:getCertSerialNumber返回bigint而非number?
**原因**: API version 10+使用bigint类型支持更大序列号
**解决方法**:
- 使用`getCertSerialNumber()`获取bigint类型序列号(API 10+)
- 旧方法`getSerialNumber()`已废弃,返回number类型

### Q5:证书解析时某些字段返回Uint8Array?
**原因**: 部分字段返回DER编码的二进制数据(DataBlob),需手动解码
**解决方法**:
- `getSubjectName(EncodingType)` 始终返回 `DataBlob`,需用 `util.TextDecoder.create().decodeToString(result.data)` 解码
- `getIssuerName(EncodingType)` API 20+直接返回 `string`,无需解码
- `getIssuerName()` 无参版本(API 20以下)返回 `DataBlob`,需解码
- `getCertSerialNumber()` 返回 `bigint`,用 `.toString()` 转换为字符串

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "certificateCreated": true,
  "certificateParsed": true,
  "fieldsExtracted": [
    "version",
    "serialNumber",
    "issuerName",
    "subjectName",
    "publicKey"
  ],
  "signatureValid": true,
  "validityChecked": true,
  "checkDate": "20230930000001Z",
  "isValid": true,
  "apiUsed": [
    "cert.createX509Cert",
    "X509Cert.getVersion",
    "X509Cert.getCertSerialNumber",
    "X509Cert.getIssuerName",
    "X509Cert.getSubjectName",
    "X509Cert.toString",
    "X509Cert.getPublicKey",
    "X509Cert.verify",
    "X509Cert.checkValidityWithDate"
  ]
}
```

## 参考文档

- [证书对象的创建、解析和校验开发指南](references/create-parse-verify-cert-object.md)
- [证书模块API参考](references/js-apis-cert.md)

## 完整示例代码

- [ArkTS完整示例(Callback模式)](assets/cert_operation_callback.ets)
- [ArkTS完整示例(Promise模式)](assets/cert_operation_promise.ets)
- [证书数据示例](assets/sample_cert.pem)

> **注意**: 完整示例代码需补充 `import { cryptoFramework } from '@kit.CryptoArchitectureKit'` 导入,以支持 `getPublicKey()` 返回值的类型标注和 `verify()` 的公钥参数类型。
