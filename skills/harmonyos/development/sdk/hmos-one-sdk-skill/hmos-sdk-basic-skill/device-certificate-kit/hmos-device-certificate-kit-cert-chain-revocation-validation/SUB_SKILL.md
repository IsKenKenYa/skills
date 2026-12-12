---
name: hmos-device-certificate-kit-cert-chain-revocation-validation
description: 校验证书链吊销状态，支持本地CRL校验、在线OCSP/CRL校验、忽略网络异常三种模式，适用于SSL/TLS通信、证书验证场景
---

# 证书链在线校验证书吊销状态技能

## 功能描述

本技能提供HarmonyOS证书链吊销状态校验能力，支持三种校验模式：
- **本地CRL校验**：仅校验终端实体证书，使用本地证书吊销列表（CRL）
- **在线校验**：通过访问网络获取CRL或OCSP响应，校验中间CA证书和终端实体证书
- **忽略网络异常**：在线校验时忽略网络不可达异常，继续完成证书链校验

支持配置校验参数，包括信任锚、校验日期、吊销检查选项等，实现灵活的证书链验证策略。

## 使用场景

### 触发词
- "校验证书链吊销状态"
- "检查证书是否被吊销"
- "证书吊销验证"
- "CRL校验"
- "OCSP校验"
- "证书链验证"
- "证书有效性校验"

### 能做
- 创建证书链对象并校验其吊销状态
- 使用本地CRL校验终端实体证书的吊销状态
- 通过网络获取CRL或OCSP响应进行在线校验
- 校验中间CA证书的吊销状态
- 在网络不可达时忽略异常继续校验
- 配置多种吊销检查选项组合

### 绝不做
- 不校验没有信任锚的证书链
- 不处理证书链本身的结构错误（仅关注吊销状态）
- 不替代证书有效期验证
- 不处理证书签名验证
- 不在无网络权限时强制进行在线校验

### 补充
- 从API version 22开始支持本地仅校验终端实体证书和在线校验中间CA证书
- 从API version 23开始支持忽略网络不可达异常
- 需声明`ohos.permission.INTERNET`权限才能进行在线校验
- 在线校验仅支持HTTP协议的CRL分发点和OCSP服务器
- `REVOCATION_CHECK_OPTION_LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT`与`REVOCATION_CHECK_OPTION_CHECK_INTERMEDIATE_CA_ONLINE`不能同时开启

## 调用规范和规则

### 输入约束
- 证书链数据：PEM或DER格式，支持FORMAT_PEM、FORMAT_DER、FORMAT_PKCS7
- 信任锚证书：必须提供至少一个有效的X509Cert对象
- 校验日期：格式为YYYYMMDDHHmmssZ（如20250926080000Z）
- CRL数据：PEM或DER格式，用于本地吊销列表校验
- 吊销检查选项：使用`RevocationCheckOptions`枚举组合

### 执行约束
- 最大校验耗时：30秒（网络请求可能较慢）
- 网络请求频次：每个证书最多尝试获取一次CRL和一次OCSP响应
- 必须在异步环境中执行（使用Promise或AsyncCallback）
- 在线校验需要网络连接和`ohos.permission.INTERNET`权限

### 内容约束
- 禁止使用硬编码的证书数据（需业务自行赋值）
- 禁止同时设置冲突的吊销检查选项
- 禁止在校验失败后修改证书链数据重新校验
- 禁止跳过信任锚配置直接校验

### 降级约束
- 网络不可达：使用`REVOCATION_CHECK_OPTION_IGNORE_NETWORK_ERROR`选项忽略异常继续校验，或使用本地CRL进行校验
- CRL获取失败：尝试使用OCSP响应校验（需开启`REVOCATION_CHECK_OPTION_FALLBACK_NO_PREFER`）
- 无本地CRL：仅校验证书链其他属性（签名、有效期等），跳过吊销状态检查
- 多个吊销检查方法失败：使用`REVOCATION_CHECK_OPTION_FALLBACK_LOCAL`回退到本地CRL校验

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查证书链数据是否有效（非空、格式正确）
2. 检查信任锚证书数据是否有效
3. 检查CRL数据是否有效（用于本地校验）
4. 确认是否需要网络权限（在线校验需声明`ohos.permission.INTERNET`）

**参数准备**：
```typescript
import { cert } from '@kit.DeviceCertificateKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

const encoder = new util.TextEncoder();

let certChainData: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
let trustRootCertPem: string = '-----BEGIN CERTIFICATE-----\n...\n-----END CERTIFICATE-----';
let crlPem: string = '-----BEGIN X509 CRL-----\n...\n-----END X509 CRL-----';

let encodingBlob: cert.EncodingBlob = {
  data: encoder.encodeInto(certChainData),
  encodingFormat: cert.EncodingFormat.FORMAT_PEM
};
```

### 步骤2：创建证书链对象

**示例代码**：
```typescript
async function createCertChain(certData: string): Promise<cert.X509CertChain> {
  let encodingBlob: cert.EncodingBlob = {
    data: encoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  let x509CertChain: cert.X509CertChain = {} as cert.X509CertChain;
  try {
    x509CertChain = await cert.createX509CertChain(encodingBlob);
    console.info('createCertChain result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createCertChain failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
  return x509CertChain;
}
```

### 步骤3：创建信任锚证书对象

**示例代码**：
```typescript
async function createCert(certData: string): Promise<cert.X509Cert> {
  let encodingBlob: cert.EncodingBlob = {
    data: encoder.encodeInto(certData),
    encodingFormat: cert.EncodingFormat.FORMAT_PEM
  };
  let x509Cert: cert.X509Cert = {} as cert.X509Cert;
  try {
    x509Cert = await cert.createX509Cert(encodingBlob);
    console.info('createCert result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createCert failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
  return x509Cert;
}
```

### 步骤4：创建证书吊销列表对象（可选，用于本地校验）

**示例代码**：
```typescript
async function createCRL(crlPem: string): Promise<cert.CertCRLCollection> {
  try {
    let crlEncodingBlob: cert.EncodingBlob = {
      data: encoder.encodeInto(crlPem),
      encodingFormat: cert.EncodingFormat.FORMAT_PEM
    };
    let crl: cert.X509CRL = await cert.createX509CRL(crlEncodingBlob);
    let collection: cert.CertCRLCollection = cert.createCertCRLCollection([], [crl]);
    console.info('createCRL result: success.');
    return collection;
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`createCRL failed: errCode: ${e.code}, message: ${e.message}`);
    throw error;
  }
}
```

### 步骤5：构造校验参数并执行校验

**本地CRL仅校验终端实体证书示例**：
```typescript
async function validateWithLocalCRL() {
  try {
    let x509CertChain: cert.X509CertChain = await createCertChain(certChainData);
    let x509Cert: cert.X509Cert = await createCert(trustRootCertPem);
    let caCollection: cert.CertCRLCollection = await createCRL(crlPem);
    
    const param: cert.CertChainValidationParameters = {
      date: '20250926080000Z',
      trustAnchors: [{
        CACert: x509Cert
      }],
      certCRLs: [caCollection],
      revocationCheckParam: {
        options: [
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT
        ],
      }
    };
    
    await x509CertChain.validate(param);
    console.info('validate result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`validate failed: errCode: ${e.code}, message: ${e.message}`);
  }
}
```

**在线校验中间CA证书示例**：
```typescript
async function validateWithOnlineCACheck() {
  try {
    let x509CertChain: cert.X509CertChain = await createCertChain(caChain);
    let x509Cert: cert.X509Cert = await createCert(caTrustCert);
    
    const param: cert.CertChainValidationParameters = {
      trustAnchors: [{
        CACert: x509Cert
      }],
      revocationCheckParam: {
        options: [
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_ACCESS_NETWORK,
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_CHECK_INTERMEDIATE_CA_ONLINE
        ],
      }
    };
    
    await x509CertChain.validate(param);
    console.info('validate result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`validate failed: errCode: ${e.code}, message: ${e.message}`);
  }
}
```

**忽略网络不可达异常示例**：
```typescript
async function validateWithIgnoreNetworkError() {
  try {
    let x509CertChain: cert.X509CertChain = await createCertChain(certChainData);
    let x509Cert: cert.X509Cert = await createCert(trustRootCertPem);
    
    const param: cert.CertChainValidationParameters = {
      trustAnchors: [{ CACert: x509Cert }],
      revocationCheckParam: {
        options: [
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_IGNORE_NETWORK_ERROR,
          cert.RevocationCheckOptions.REVOCATION_CHECK_OPTION_ACCESS_NETWORK
        ],
      }
    };
    
    await x509CertChain.validate(param);
    console.info('validate result: success.');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`validate failed: errCode: ${e.code}, message: ${e.message}`);
  }
}
```

### 步骤6：错误处理

```typescript
try {
  await validateWithLocalCRL();
} catch (error) {
  let e: BusinessError = error as BusinessError;
  switch (e.code) {
    case 401:
      console.error('参数错误：必填参数缺失或类型错误');
      break;
    case 19030002:
      console.error('证书签名验证失败');
      break;
    case 19030003:
      console.error('证书尚未生效');
      break;
    case 19030004:
      console.error('证书已过期');
      break;
    case 19030005:
      console.error('无法获取证书颁发者');
      break;
    default:
      console.error(`校验失败: errCode: ${e.code}, message: ${e.message}`);
  }
}
```

### 步骤7：降级处理

```typescript
async function validateWithFallback() {
  try {
    await validateWithOnlineCACheck();
  } catch (onlineError) {
    console.warn('在线校验失败，尝试本地CRL校验');
    try {
      await validateWithLocalCRL();
      console.info('降级校验成功');
    } catch (localError) {
      console.error('本地CRL校验也失败，跳过吊销状态检查');
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 非法参数：必填参数缺失或参数类型错误 | 检查参数是否完整且类型正确，确保证书数据格式正确 |
| 801 | 操作不支持 | 检查API版本是否支持该功能，升级SDK版本 |
| 19020001 | 内存错误 | 检查设备内存状态，减少同时处理的证书数量 |
| 19020002 | 运行时错误：内存拷贝失败或空指针 | 检查参数有效性，确保证书对象创建成功 |
| 19030001 | 加密操作错误 | 检查证书算法是否支持，确认证书格式正确 |
| 19030002 | 证书签名验证失败 | 检查证书链完整性，确认信任锚配置正确 |
| 19030003 | 证书尚未生效 | 检查校验日期参数，调整date参数或等待证书生效 |
| 19030004 | 证书已过期 | 检查校验日期参数，更新证书或调整date参数 |
| 19030005 | 无法获取证书颁发者 | 检查证书链完整性，补充缺失的中间证书 |
| 19030006 | 密钥用途不含证书签名 | 检查CA证书的密钥用途扩展字段 |
| 19030007 | 密钥用途不含数字签名 | 检查证书的密钥用途扩展字段 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DeviceCertificateKit": "API 12+",
    "@kit.BasicServicesKit": "API 12+",
    "@kit.ArkTS": "API 12+"
  }
}
```

### 环境要求
- HarmonyOS API version：最低12（基础功能），API 22+（支持本地仅校验终端实体和在线校验中间CA），API 23+（支持忽略网络异常）
- 开发环境：DevEco Studio 3.1+
- 运行环境：HarmonyOS设备或模拟器

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.DeviceCertificateKit'
```
**解决方法**：确保项目配置文件中声明了正确的Kit依赖，API version >= 12

**问题2：RevocationCheckOptions未定义**
```
Error: 'RevocationCheckOptions' is not defined
```
**解决方法**：确保API version >= 12，检查导入语句是否正确

**问题3：网络权限未声明**
```
Error: Permission denied for network access
```
**解决方法**：在module.json5中声明`ohos.permission.INTERNET`权限

**问题4：证书格式错误**
```
Error: Invalid certificate encoding format
```
**解决方法**：检查证书数据格式，确保encodingFormat与实际数据格式匹配

## 常见问题与解决方法

### Q1：如何选择合适的吊销检查模式？
**原因**：三种模式适用场景不同
**解决方法**：
- 本地CRL仅校验终端实体证书：适用于离线场景或性能要求高的场景
- 在线校验中间CA证书：适用于需要全面校验的场景，需网络权限
- 忽略网络异常：适用于网络不稳定场景，允许在无法获取在线信息时继续校验

### Q2：在线校验失败怎么办？
**原因**：网络不可达、CRL/OCSP服务器无响应、证书中无CDP/AIA扩展
**解决方法**：
- 使用`REVOCATION_CHECK_OPTION_IGNORE_NETWORK_ERROR`忽略网络异常
- 使用`REVOCATION_CHECK_OPTION_FALLBACK_NO_PREFER`启用备用校验方法
- 使用`REVOCATION_CHECK_OPTION_FALLBACK_LOCAL`回退到本地CRL校验
- 手动提供CRL分发点地址（`crlDownloadURI`）或OCSP服务器地址（`ocspResponderURI`）

### Q3：如何配置多个吊销检查选项？
**原因**：部分选项存在冲突
**解决方法**：
- 合理组合选项：`REVOCATION_CHECK_OPTION_ACCESS_NETWORK` + `REVOCATION_CHECK_OPTION_CHECK_INTERMEDIATE_CA_ONLINE`
- 避免冲突：`REVOCATION_CHECK_OPTION_LOCAL_CRL_ONLY_CHECK_END_ENTITY_CERT`与`REVOCATION_CHECK_OPTION_CHECK_INTERMEDIATE_CA_ONLINE`不能同时使用
- 设置优先级：`REVOCATION_CHECK_OPTION_PREFER_OCSP`优先使用OCSP

### Q4：证书链校验成功但吊销状态校验失败？
**原因**：证书确实被吊销或吊销信息获取失败
**解决方法**：
- 检查CRL中是否包含该证书序列号
- 尝试使用OCSP响应验证（需配置OCSP服务器）
- 联系证书颁发机构确认证书状态

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "validationResult": {
    "trustAnchor": "X509TrustAnchor对象",
    "entityCert": "X509Cert对象（实体证书）"
  },
  "revocationCheckMethod": "LOCAL_CRL | ONLINE_OCSP | ONLINE_CRL",
  "checkedCertificates": [
    "终端实体证书",
    "中间CA证书1",
    "中间CA证书2"
  ],
  "apiUsed": [
    "cert.createX509CertChain",
    "cert.createX509Cert",
    "cert.createX509CRL",
    "cert.createCertCRLCollection",
    "x509CertChain.validate"
  ]
}
```

## 参考文档

- [API开发指南](references/create-verify-cerchainvalidator-revocation-object.md)
- [API参考说明](references/js-apis-cert.md)

## 完整示例代码

- [本地CRL校验示例](assets/example_local_crl.ets)
- [在线校验示例](assets/example_online_check.ets)
- [忽略网络异常示例](assets/example_ignore_network_error.ets)
