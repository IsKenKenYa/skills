---
name: hmos-online-authentication-kit-passwordless-auth
description: 提供FIDO UAF、IFAA、SOTER三类免密身份认证能力，支持通过指纹/3D人脸生物特征完成开通、认证、注销全生命周期管理；要求设备支持ATL4认证可信等级且联网、生物特征已录入并申请ohos.permission.ACCESS_BIOMETRIC权限，不支持密码认证、远程认证及非生物特征认证；适用于免密登录、免密支付、金融支付安全认证等场景
---

# 免密身份认证技能（FIDO/IFAA/SOTER）

## 功能描述

本技能提供HarmonyOS在线认证服务（Online Authentication Kit）中的三类免密身份认证能力，通过用户生物特征（指纹/3D人脸）代替传统密码，实现安全高效的本地身份认证。三种方式均需设备支持ATL4（最高安全可信等级）、联网运行并申请生物识别权限。

### 三种认证方式对比

| 特性 | FIDO UAF | IFAA | SOTER |
| --- | --- | --- | --- |
| 协议标准 | FIDO联盟UAF 1.0 | IIFAA联盟规范 | SOTER协议 |
| 起始版本 | 4.1.0(11) | 4.1.0(11) | 5.0.0(12) |
| 元服务支持 | 5.0.0(12)起 | 5.0.0(12)起 | 5.0.0(12)起 |
| 调用方式 | 异步Promise | 同步+异步 | 同步+异步 |
| 认证报文 | UAF协议JSON报文(≤2048字节) | IIFAA TLV格式Uint8Array | ECC_P256密钥签名 |
| 生物特征 | 指纹(2)/人脸(16) | 指纹/3D人脸 | 指纹/3D人脸 |
| 密钥保护 | TEE | IIFAA服务端签名 | ECC_P256应用/认证密钥 |
| 服务器要求 | 需部署FIDO服务器 | 需接入IIFAA联盟 | 需部署SOTER服务器 |
| 系统能力 | SystemCapability.Security.FIDO | - | SystemCapability.Security.SOTER |
| 错误码前缀 | 1005900xxx | 1006100xxx | 1014500xxx |

### 核心能力

1. **开通认证**：为用户开通指定生物特征类型的免密身份认证能力，建立用户与应用的绑定关系
2. **身份认证**：使用已开通的生物特征进行免密身份认证，验证用户身份
3. **注销认证**：注销已开通的生物特征免密身份认证能力，解除绑定关系
4. **状态查询**：查询免密认证的开通状态、设备认证能力、版本信息

## 使用场景

### 触发词
- "FIDO认证"、"免密登录"、"FIDO注册"、"FIDO注销"、"开通FIDO"、"关闭FIDO"
- "IFAA免密认证"、"IIFAA认证"、"指纹免密支付"、"3D人脸免密认证"、"查询认证状态"
- "SOTER认证"、"生物特征免密登录"、"指纹认证"、"免密支付"、"开通生物特征认证"

### 能做
- 开通/使用/关闭FIDO UAF免密身份认证功能
- 发现设备支持的FIDO认证器能力，检测用户策略开启状态
- 处理UAF协议消息（注册/认证/注销），通知FIDO认证结果
- 开通/使用/关闭IFAA免密身份认证，获取匿名化ID用于服务端交互
- 获取IFAA接口版本号、协议版本号、支持的证书格式，获取预认证challenge
- 生成SOTER应用密钥（AppSecureKey）和认证密钥（AuthKey）并绑定生物特征
- 生成SOTER Challenge用于防重放攻击，使用生物特征进行签名认证
- 查询SOTER密钥生成状态，删除认证密钥和应用密钥
- 查询设备生物特征支持能力，支持自定义认证方式切换（FIDO错误码1005900017）

### 绝不做
- 不支持FIDO2协议（仅支持FIDO UAF协议）、不支持密码认证方式
- 不支持远程身份认证（仅本地认证）、不支持非生物特征认证（PIN码、图案锁等）
- 不处理超出2048字节的FIDO UAF请求报文
- 不处理低于ATL4认证可信等级的设备
- 不在无网络环境下使用（三类服务均需联网）
- 不在未获取生物识别权限时调用API
- 不直接访问/存储原始生物特征数据，不绕过认证流程
- 不在代码中硬编码FacetID、密钥别名、服务器地址等敏感信息
- 不支持非ECC_P256的SOTER密钥选型
- 不处理超出keyAlias长度限制（31字符）和info长度限制（511字符）的SOTER参数
- 不直接与IIFAA中心服务器通信（需应用自行从服务端获取签名数据）

### 补充
- FIDO服务需联网才能提供完整在线身份校验服务，应用需向用户明示联网行为并取得同意
- FIDO/IFAA服务会返回匿名化的指纹ID和面容ID等个人信息至三方应用，应用上云前需向用户明示并取得同意
- 移动端设备需支持生物特征（指纹/3D人脸）且支持ATL4认证可信等级，支持设备类型：Phone、PC/2in1、Tablet
- 需要获取`ohos.permission.ACCESS_BIOMETRIC`权限，SOTER还需`ohos.permission.INTERNET`和`ohos.permission.VIBRATE`
- 业务方需自行根据对应标准协议部署服务器（FIDO服务器/IIFAA联盟/SOTER服务器）
- UAF协议报文由FIDO服务器生成，客户端不自行生成报文
- IFAA所有TLV格式数据需按IIFAA协议规范构造，开发者应用需已接入IIFAA联盟
- IFAA调用认证接口前需先调用preAuthSync获取challenge，并通过用户认证模块获取authToken
- SOTER每个keyAlias对应唯一的AuthKey，info应由开发者服务器下发包含业务关键信息

## 调用规范和规则

### 通用输入约束
- Context类型：必须为`common.Context`或`common.UIAbilityContext`，通过`this.getUIContext().getHostContext()`获取
- 生物特征认证：authToken必须通过`userAuth.getUserAuthInstance`获取的真实凭证
- 参数有效性：所有Uint8Array参数长度必须大于0，不能为空数组

### FIDO输入约束
- UAF协议报文大小：最大2048字节（含challenge、transaction等字段）
- uafProtocolMessage格式：必须符合UAF协议规范的JSON字符串
- additionalData格式：必须为JSON字符串格式`{"key": value}`
- FacetID格式：必须为`ohos:app-id:<应用签名值>`格式
- channelBinding参数：各字段长度由三方服务器限制

### IFAA输入约束
- userToken参数：必须是符合IIFAA TLV格式的Uint8Array类型数据
- registerData/authData/deregisterData参数：必须是IIFAA服务器下发的TLV格式数据，转换为Uint8Array
- authToken参数：必须通过用户认证模块获取的有效token

### SOTER输入约束
- keyAlias长度：[1, 31]字符
- keyAlias合法字符：a-z, A-Z, 0-9, -(非首字符), _(非首字符)
- info最大长度：511字符
- keyType：仅支持`soter.KeyType.ECC_P256`

### 执行约束
- 最大API调用频次：FIDO每次认证流程需4-5次API调用（discover、checkPolicy、processUAFOperation、notifyUAFResult）
- 最大认证超时：生物特征认证界面由系统控制，超时时间由系统决定
- 最大重试次数：认证失败后可重试，建议最多3次
- 网络要求：三类服务均需联网，网络超时由服务器配置决定
- 生物特征录入：用户必须已录入指纹或人脸信息

### 内容约束
- 禁止生成UAF协议报文内容（报文由服务器生成）
- 禁止使用高危函数处理密钥和签名数据
- 禁止绕过用户认证直接调用auth接口
- 禁止在未开通状态下直接调用认证接口
- 禁止使用未通过IIFAA联盟认证的签名数据
- 禁止使用伪造的TLV数据

### 降级约束
- 网络失败：提示用户检查网络连接，建议连接WiFi或热点后重试，可降级到密码验证
- 生物特征未录入：引导用户前往设置录入生物特征（FIDO可通过`additionalData`配置`{"isGuideToSetBiometrics": true}`）
- 设备不支持：提示用户设备不支持免密认证，建议使用其他认证方式
- 认证失败：提示用户重试或使用自定义认证方式（FIDO错误码1005900017、SOTER密码验证）
- FacetID不匹配：检查应用签名配置，联系服务器管理员修正配置
- 用户取消：提示用户重新发起认证

## 调用流程和步骤

### FIDO UAF免密身份认证

#### 步骤1：环境检查与权限声明
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { userAuth } from '@kit.UserAuthenticationKit';
import { fido } from '@kit.OnlineAuthenticationKit';
import { common } from '@kit.AbilityKit';

let uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
try {
  userAuth.getAvailableStatus(userAuth.UserAuthType.FACE, userAuth.AuthTrustLevel.ATL4);
  console.info('Device supports ATL4 authentication trust level');
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`Device does not support ATL4. Code: ${err?.code}, message: ${err?.message}`);
}
```
权限声明需在`module.json5`中添加`ohos.permission.ACCESS_BIOMETRIC`。

#### 步骤2：开通FIDO认证
完整开通流程包含发现认证器、检查策略、执行注册、通知结果四步：
```typescript
private async completeFidoRegistration(uiContext: common.UIAbilityContext) {
  try {
    let discoverData: fido.DiscoveryData = await fido.discover(uiContext);
    discoverData.availableAuthenticators.forEach((auth) => {
      console.info(`Authenticator: ${auth.title}, AAID: ${auth.aaid}`);
    });

    let regMessage = await fetchRegistrationMessageFromServer(discoverData);
    let uafCheckMessage: fido.UAFMessage = { uafProtocolMessage: regMessage, additionalData: '' };
    try {
      await fido.checkPolicy(uiContext, uafCheckMessage);
      console.info('Already registered, no need to register again');
      return;
    } catch (checkError) {
      const checkErr: BusinessError = checkError as BusinessError;
      if (checkErr.code !== 1005900005) { throw checkError; }
    }

    let uafRegMessage: fido.UAFMessage = {
      uafProtocolMessage: regMessage,
      additionalData: '{"isGuideToSetBiometrics": true}'
    };
    let regResponse = await fido.processUAFOperation(uiContext, uafRegMessage, {});

    let notifyMessage = await sendRegResponseToServer(regResponse);
    await fido.notifyUAFResult(uiContext, { uafProtocolMessage: notifyMessage, additionalData: '' });
    console.info('FIDO registration completed successfully');
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Registration flow failed: ${err.message}`);
  }
}
```

#### 步骤3：使用FIDO认证
认证流程与注册类似，先discover再checkPolicy（确认已注册），最后processUAFOperation处理认证报文：
```typescript
let uafAuthMessage: fido.UAFMessage = {
  uafProtocolMessage: authMessage,
  additionalData: '{"navigationButtonText": "使用其他方式验证"}'
};
let authResponse = await fido.processUAFOperation(uiContext, uafAuthMessage, {});
```
additionalData中设置`navigationButtonText`可支持自定义认证方式切换，用户点击后返回错误码1005900017。

#### 步骤4：关闭FIDO认证
注销流程调用processUAFOperation处理Dereg报文：
```typescript
let uafDeregMessage: fido.UAFMessage = { uafProtocolMessage: deregMessage, additionalData: '' };
let deregResponse = await fido.processUAFOperation(uiContext, uafDeregMessage, {});
```

### IFAA免密身份认证

#### 步骤1：开通IFAA认证
```typescript
import { ifaa } from '@kit.OnlineAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';

let userToken = new Uint8Array([0]); // 替换为实际TLV数据
let anonymousId: Uint8Array = ifaa.getAnonymousIdSync(userToken);
console.info('Successfully obtained anonymous ID');

let registerData = new Uint8Array([0]); // 替换为从服务端获取的签名数据
let registerResult = await ifaa.register(registerData);
console.info('Successfully registered IFAA authentication');
```

#### 步骤2：使用IFAA认证
认证前需调用preAuthSync获取challenge，再通过用户认证模块获取authToken：
```typescript
let ifaaChallenge: Uint8Array = ifaa.preAuthSync();
let authParam: userAuth.AuthParam = {
  challenge: ifaaChallenge,
  authType: [userAuth.UserAuthType.FINGERPRINT],
  authTrustLevel: userAuth.AuthTrustLevel.ATL4
};
let userAuthInstance = userAuth.getUserAuthInstance(authParam, {title: 'IFAA免密认证'});
userAuthInstance.on('result', {
  onResult(result) {
    if (result.result === 0) {
      let authToken = result.token;
      let authData = new Uint8Array([0]); // 替换为从服务端获取的签名数据
      let authResult: Uint8Array = ifaa.authSync(authToken, authData);
      console.info('IFAA authentication successful');
    }
  }
});
userAuthInstance.start();
```

#### 步骤3：关闭IFAA认证与状态查询
```typescript
ifaa.deregisterSync(deregisterData); // 注销
let isRegistered: boolean = ifaa.queryStatusSync(userToken); // 查询状态
let apiVersion: number = ifaa.getVersionSync(); // 获取版本号
```

### SOTER免密身份认证

#### 步骤1：开通SOTER认证（生成密钥）
```typescript
import { soter } from '@kit.OnlineAuthenticationKit';
import { userAuth } from '@kit.UserAuthenticationKit';
import { BusinessError } from '@kit.BasicServicesKit';

const keyType: soter.KeyType = soter.KeyType.ECC_P256;
const keyAlias: string = 'myAuthKey_001';

if (!soter.hasAppSecureKeySync(keyType)) {
  const appSecureKey = soter.generateAppSecureKeySync(keyType);
  console.info('应用密钥生成成功');
}
if (!soter.hasAuthKeySync(keyAlias, keyType)) {
  const signedResult = soter.generateAuthKeySync(keyAlias, keyType);
  console.info(`认证密钥生成成功，盐值长度: ${signedResult.saltLength}`);
  // 将signedResult(signature、message、saltLength)上传服务器验证绑定
}
```

#### 步骤2：使用SOTER认证（签名）
```typescript
const soterChallenge = soter.generateChallengeSync(keyAlias);
const authParam: userAuth.AuthParam = {
  challenge: soterChallenge,
  authType: [userAuth.UserAuthType.FINGERPRINT],
  authTrustLevel: userAuth.AuthTrustLevel.ATL4
};
const userAuthInstance = userAuth.getUserAuthInstance(authParam, {title: '请进行生物特征认证'});
userAuthInstance.on('result', {
  onResult(result) {
    if (result.result === 0) {
      const authToken = result.token;
      const authResult = soter.signWithAuthKeySync(keyAlias, authToken, info);
      // 将authResult(signature、message、saltLength)上传服务器验证
    }
  }
});
userAuthInstance.start();
```

#### 步骤3：关闭SOTER认证（删除密钥）
```typescript
soter.deleteAuthKeySync(keyAlias);
soter.deleteAppSecureKeySync();
console.info('SOTER注销成功');
```

## 错误码说明

### 通用错误码

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 401 | 参数错误 | 检查参数类型和格式，确保数据符合对应协议规范 |
| 801 | 设备类型错误 | 确认设备类型为Phone/PC/2in1/Tablet且支持生物特征和ATL4 |

### FIDO错误码

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 1005900003 | 用户取消操作 | 提示用户重新发起认证 |
| 1005900005 | 没有可用认证器 | checkPolicy:重新开启FIDO；processUAFOperation:已开启则直接认证，未开启则先注册 |
| 1005900006 | UAF协议错误 | 检查传入报文是否符合UAF协议规范 |
| 1005900007 | facet id不匹配 | 检查应用签名配置，确保FacetID格式为`ohos:app-id:<签名值>` |
| 1005900009 | 拒绝本次请求 | 关闭当前FIDO认证，重新开启 |
| 1005900014 | 用户未录入生物特征 | 引导用户在设置中录入指纹/人脸 |
| 1005900015 | 系统中断 | 重启设备后重试 |
| 1005900016 | 未知错误 | 重试或重启设备后重试 |
| 1005900017 | 切换到自定义认证方式 | 拉起自定义认证界面或重新发起UAF认证 |

### IFAA错误码

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 1006100001 | 系统中断 | 重启系统后重试操作 |
| 1006100002 | 服务异常 | 先重试操作，若仍失败则重启系统后重试 |

### SOTER错误码

| 错误码 | 说明 | 解决方法 |
| --- | --- | --- |
| 1014500001 | SOTER服务异常 | 1.检查网络连接；2.重启系统；3.稍后重试 |

SOTER参数校验错误（401）详细：keyAlias为空或超长(>31字符)、keyAlias包含非法字符(首字符为-或_)、info超长(>511字符)、keyType不是ECC_P256。

## 编译和修复问题

### 依赖声明
```typescript
import { fido } from '@kit.OnlineAuthenticationKit';        // FIDO
import { ifaa } from '@kit.OnlineAuthenticationKit';         // IFAA
import { soter } from '@kit.OnlineAuthenticationKit';        // SOTER
import { userAuth } from '@kit.UserAuthenticationKit';       // 用户认证模块
import { BusinessError } from '@kit.BasicServicesKit';      // 错误对象
import { common } from '@kit.AbilityKit';                    // Context
```

### 权限配置
在`module.json5`中添加：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.ACCESS_BIOMETRIC", "reason": "用于免密身份认证" },
      { "name": "ohos.permission.INTERNET", "reason": "SOTER服务需联网" },
      { "name": "ohos.permission.VIBRATE", "reason": "SOTER服务需振动" }
    ]
  }
}
```

### 环境要求
- HarmonyOS版本：FIDO/IFAA 4.1.0(11)及以上，SOTER 5.0.0(12)及以上
- 元服务API：5.0.0(12)及以上支持元服务使用
- 设备类型：Phone, PC/2in1, Tablet
- 生物特征：设备需支持指纹识别或3D人脸识别，且支持ATL4级别
- 网络环境：三类服务均需联网

### 常见编译问题

**问题1：找不到@kit.OnlineAuthenticationKit**
```
Error: Cannot find module '@kit.OnlineAuthenticationKit'
```
解决方法：确保HarmonyOS SDK版本满足要求（FIDO/IFAA≥4.1.0，SOTER≥5.0.0），在DevEco Studio中更新SDK，检查build-profile.json5中的compileSdkVersion配置。

**问题2：权限未声明**
```
Error: Permission ohos.permission.ACCESS_BIOMETRIC not granted
```
解决方法：在`module.json5`中添加`ohos.permission.ACCESS_BIOMETRIC`权限声明，确保reason字段和usedScene字段已配置。

**问题3：Context类型错误**
```
Error: Parameter error. Expected common.Context
```
解决方法：使用`this.getUIContext().getHostContext()`获取正确的Context对象，不要直接使用this或空对象。

**问题4：UAF报文格式错误**
```
Error: 1005900006 - A violation of the UAF protocol occurred
```
解决方法：检查UAF报文JSON格式是否符合UAF协议规范，确保报文由服务器生成。

**问题5：SOTER API不存在**
```
Error: Property 'generateAuthKeySync' does not exist on type 'soter'
```
解决方法：检查SDK版本是否≥API 12（5.0.0(12)），检查导入语句是否正确，更新SDK到最新版本。

**问题6：设备不支持ATL4**
```
Error: Authentication trust level not supported
```
解决方法：调用`userAuth.getAvailableStatus`检查设备是否支持ATL4，若不支持则使用其他认证方式。

## 常见问题与解决方法

### Q1：如何获取应用FacetID（FIDO）？
FacetID是应用签名证书的标识，需配置到FIDO服务器。通过`bundleManager.getBundleInfoForSelf`获取，BundleFlag设置为`GET_BUNDLE_INFO_WITH_SIGNATURE_INFO`，提取signatureInfo的appId字段，去除包名前缀和末尾全部"="，拼接为`ohos:app-id:<签名值>`格式。

### Q2：用户未录入生物特征怎么办？
在FIDO的`additionalData`中设置`{"isGuideToSetBiometrics": true}`，FIDO服务会自动引导用户前往设置界面。也可提示用户手动前往设置录入指纹/人脸。

### Q3：如何实现FIDO自定义认证方式切换？
在`additionalData`中设置`{"navigationButtonText": "使用其他方式验证"}`，认证界面会显示切换按钮，用户点击后返回错误码1005900017，应用据此拉起自定义认证界面。

### Q4：如何判断用户是否已开通FIDO？
调用`checkPolicy`接口：成功返回表示用户已注册可直接认证；返回错误码1005900005表示用户未注册需先注册。

### Q5：UAF/IFAA认证报文由谁生成？
UAF报文由FIDO服务器生成，客户端调用`discover`获取设备能力后发送给服务器，服务器根据设备能力生成合适报文，客户端接收后调用FIDO API处理。IFAA的TLV数据由IIFAA服务器下发，客户端不自行生成。

### Q6：IFAA如何选择同步和异步接口？
同步接口（getVersionSync、queryStatusSync、preAuthSync、authSync、deregisterSync）适用于快速查询和轻量操作；异步接口（register）适用于耗时操作避免阻塞主线程，UI交互场景建议使用异步接口。

### Q7：SOTER生成密钥时返回401错误？
检查keyAlias长度必须在[1, 31]范围内，字符只能是a-z, A-Z, 0-9, -(非首字符), _(非首字符)；检查keyType必须使用`soter.KeyType.ECC_P256`。合规示例：`myAuthKey`, `key_001`；错误示例：`-key`, `_key`, `key@123`。

### Q8：SOTER密钥生成后如何与服务器交互？
1. 生成AppSecureKey后上传至开发者服务器绑定应用；2. 生成AuthKey后将SignedResult（signature、message、saltLength）上传服务器验证并绑定用户生物特征；3. 认证签名后将authResult上传服务器验证签名有效性。服务器验证逻辑：使用AppSecureKey验证AuthKey签名，使用AuthKey验证认证签名。

### Q9：如何处理网络失败场景？
三类服务均依赖网络连接。捕获错误码后（FIDO无专属网络码、IFAA 1006100002、SOTER 1014500001），提示用户检查网络设置并重试，提供降级方案：使用密码验证。

### Q10：如何部署对应服务器？
- FIDO：参考FIDO联盟UAF协议规范部署支持UAF 1.0协议的FIDO服务器
- IFAA：接入IIFAA联盟，从IIFAA中心服务器获取签名数据
- SOTER：部署SOTER服务器实现签名验证逻辑

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "authMethod": "FIDO/IFAA/SOTER",
  "operation": "register/auth/deregister/query",
  "biometricType": "fingerprint/face",
  "authTrustLevel": "ATL4",
  "result": "认证结果数据",
  "apiUsed": ["调用的API列表"],
  "errorHandled": "错误处理状态",
  "timestamp": "ISO时间戳"
}
```

## 参考文档

- [FIDO API开发指南](references/onlineauthentication-fido-guide.md) - 场景介绍、基本概念、业务流程、开发步骤
- [FIDO API参考说明](references/onlineauthentication-fido-api.md) - ChannelBinding、UAFMessage、DiscoveryData等类型与discover、checkPolicy、processUAFOperation、notifyUAFResult接口
- [FIDO免密认证错误码](references/onlineauthentication-error-code-fido.md) - 1005900003~1005900017错误码详细说明
- [IFAA免密身份认证开发指南](references/onlineauthentication-ifaa.md)
- [IFAA API参考](references/onlineauthentication-ifaa-api.md)
- [SOTER免密身份认证开发指南](references/onlineauthentication-soter.md)
- [SOTER API参考](references/onlineauthentication-soter-api.md)
- [个人数据处理说明](references/onlineauthentication-personal-data-processing-description.md)
- [UAF协议规范](https://fidoalliance.org/specs/uaf/)

## 完整示例代码

- [FIDO完整流程示例（开通/使用/关闭）](assets/fido_complete_flow_example.ets) - 包含设备检查、发现认证器、注册、认证、注销完整流程
- [IFAA身份认证示例](assets/ifaa_auth_example.ets) - 包含状态查询、指纹/人脸认证、错误处理
- [SOTER认证示例](assets/soter_auth_example.ets) - 包含设备检查、开通、认证、注销、错误处理完整流程
- [权限配置示例](assets/module.json5) - 包含ACCESS_BIOMETRIC、INTERNET、VIBRATE权限配置
