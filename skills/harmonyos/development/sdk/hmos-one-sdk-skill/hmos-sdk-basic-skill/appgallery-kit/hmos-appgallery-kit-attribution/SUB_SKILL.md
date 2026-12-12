---
name: hmos-appgallery-kit-attribution
description: 登记归因来源与转化事件并接收验签归因结果回传，支持曝光/点击归因来源登记、转化事件登记、SHA256withRSA/PSS验签，API版本≥5.0.0(12)，适用于媒体/分发平台登记广告归因、开发者登记转化事件、分发平台/开发者/归因监测平台接收归因结果场景
---

# 应用归因服务技能

## 功能描述

本技能提供应用归因服务的端侧登记与回传接收能力，涵盖两个核心子功能：
- **登记归因来源及转化**：媒体/分发平台通过ArkTS接口登记广告曝光/点击事件（归因来源），开发者应用登记用户转化行为（转化事件），系统在端侧自动完成归因计算。
- **归因结果回传接收**：应用归因服务将满足隐私要求的归因结果回传给开发者、获胜的分发平台及归因监测平台，接收方通过HTTP POST接口接收数据并使用SHA256withRSA/PSS算法验签。

**技术特点**：
- 不依赖用户标识符的端侧归因能力
- 支持签名验证确保数据安全
- 支持多个归因监测平台
- 支持自定义业务场景和转化事件
- API 6.0.2(22)新增timestamp和serviceTag参数

**API版本要求**：API 5.0.0(12)及以上

## 使用场景

### 触发词
- "登记归因来源"
- "登记转化事件"
- "应用归因"
- "广告归因"
- "登记曝光事件"
- "登记点击事件"
- "接收归因结果"
- "归因结果回传"
- "验签归因数据"
- "attributionManager"
- "Store Attribution"

### 能做
- 为媒体/分发平台提供登记归因来源（曝光/点击）的能力
- 为开发者应用提供登记转化事件的能力
- 支持多个归因监测平台的归因结果回传
- 支持自定义业务场景和转化事件编码
- 支持设置转化事件时间和业务标签（API 6.0.2(22)+）
- 接收应用归因服务回传的归因结果数据
- 使用SHA256withRSA/PSS算法验证回传数据签名
- 处理幂等性请求避免重复处理

### 绝不做
- 不执行归因计算（由系统自动完成）
- 不提供归因结果查询功能
- 不处理非华为应用市场的应用归因
- 不支持API版本低于5.0.0(12)的设备
- 不跳过验签流程直接处理回传数据
- 不修改回传数据的签名值
- 不存储未经验签的归因结果数据

### 补充
- 需要在应用归因云侧注册广告生态伙伴角色并获取adTechId
- 需要生成签名（使用注册时提供的公钥对应的私钥）
- 开发者应用必须上架华为应用市场
- 归因来源登记和转化事件登记有时间限制（偏差不超过10分钟）
- 验签公钥由应用归因服务提供
- 回传URL在注册归因角色时配置
- nonce字段每次回传唯一，可用于防重放攻击

## 调用规范和规则

### 输入约束

**AdSourceInfo（归因来源信息）**：
| 参数 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| adTechId | string | 是 | 分发平台归因角色ID，长度固定8字符 |
| campaignId | string | 是 | 营销任务ID，API 6.0.2(22)前≤6字符，后≤9字符 |
| destinationId | string | 是 | 开发者应用appId（不带C），≤64字符 |
| sourceType | SourceType | 是 | 0：曝光，1：点击 |
| mmpIds | string[] | 否 | 归因监测平台ID，最多2个，每个固定8字符 |
| serviceTag | string | 否 | 分发平台业务信息，≤32字符 |
| nonce | string | 是 | 签名随机数，固定32字符，不带'-' |
| timestamp | number | 是 | 请求广告时间戳（毫秒），偏差≤10分钟 |
| signature | string | 是 | 签名值，≤800字符 |

**AdTriggerInfo（转化事件信息）**：
| 参数 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| businessScene | number | 否 | 业务场景值，范围[0,99] |
| triggerData | number | 是 | 标准转化事件[1,200]，自定义[501,600] |
| timestamp | number | 否 | 转化事件发生时间（毫秒），API 6.0.2(22)+ |
| serviceTag | string | 否 | 开发者业务信息，≤32字符，API 6.0.2(22)+ |

**归因结果回传请求（HTTP POST, Content-Type: application/json）**：
| 参数 | 类型 | 必填 | 参与签名 | 说明 |
| --- | --- | --- | --- | --- |
| ad_tech_id | String | 否 | 是 | 归因成功的分发平台ID，固定8字符 |
| campaign_id | String | 否 | 是 | 营销任务ID，满足条件时携带 |
| source_id | String | 否 | 是 | 媒体应用ID，≤64字符 |
| destination_id | String | 否 | 是 | 开发者应用ID，≤64字符 |
| trigger_data | number | 否 | 是 | 标准事件[1,200]，自定义[501,600] |
| nonce | String | 是 | 是 | 签名随机数，每次回传唯一 |
| timestamp | number | 是 | 是 | unix时间戳（毫秒），建议校验≤5分钟 |
| signature | String | 是 | 否 | 签名值，Base64编码 |
| transaction_id | String | 是 | 否 | 事务ID，全局唯一，用于幂等处理 |

### 执行约束
- 登记接口最大耗时：5秒
- 签名生成：必须使用注册时提供的公钥对应的私钥
- 同一adTechId下，同一nonce最多登记5次曝光和5次点击
- 登记归因来源：广告时间与当前时间偏差≤10分钟
- 登记转化事件：调用时间与转化事件发生时间偏差≤10分钟
- 验签算法：SHA256withRSA/PSS
- 验签最大耗时：500毫秒
- HTTP响应最大耗时：2秒
- 幂等性要求：相同transaction_id返回相同结果
- timestamp校验建议：与当前时间差≤5分钟

### 内容约束
- 禁止使用虚假的adTechId
- 禁止使用错误的公私钥对生成签名
- 禁止使用过期的签名
- 禁止在非Stage模型下使用
- 禁止跳过验签流程
- 禁止修改回传数据内容
- 禁止在验签失败时返回成功响应

### 降级约束
- 签名验证失败：检查签名生成规则和公私钥匹配
- 服务连接失败：提示安装应用市场客户端并重试
- 参数校验失败：检查参数格式和取值范围
- 网络错误：提示检查网络连接并重试
- 身份检查失败：检查应用是否上架华为应用市场
- 验签失败：返回resultCode非0的错误响应，记录日志并告警
- timestamp过期：返回错误响应并提示时间戳无效
- 重复请求：检查transaction_id，如已处理则返回缓存结果

## 调用流程和步骤

### 子功能一：登记归因来源及转化（ArkTS）

#### 步骤1：准备阶段

**前置校验**：
1. 确认API版本≥5.0.0(12)
2. 确认已在应用归因云侧注册广告生态伙伴角色并获取adTechId
3. 确认已准备好签名所需的私钥
4. 确认应用已上架华为应用市场并获取appId
5. 确认设备已安装应用市场客户端

**导入模块**：
```typescript
import { attributionManager } from '@kit.AppGalleryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError, deviceInfo } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

const TAG: string = 'Attribution';
```

#### 步骤2：登记归因来源

媒体/分发平台调用registerSource登记广告曝光或点击事件：
```typescript
async function registerAttributionSource(): Promise<void> {
  try {
    const adTechId: string = '20****e8';
    let campaignId: string = '';
    const osApiVersion: number = deviceInfo.sdkApiVersion;

    if (osApiVersion >= 22) {
      campaignId = '1*******9';
    } else {
      campaignId = '1****6';
    }

    const nonce: string = util.generateRandomUUID().replace(/-/g, '');
    const timestamp: number = Date.now();

    const adSourceInfo: attributionManager.AdSourceInfo = {
      adTechId: adTechId,
      campaignId: campaignId,
      destinationId: '10******',
      sourceType: attributionManager.SourceType.IMPRESSION,
      mmpIds: ['2f****5', '2f7***5'],
      serviceTag: '123***2',
      nonce: nonce,
      timestamp: timestamp,
      signature: 'MEQCIEQlmZ****zKBSE8QnhLTIHZZZ****ZpRqRxHss65Ko****JgJKjdrWdkL****juEx2RmFS7da****ZRVZ8RyMyUXg=='
    };

    await attributionManager.registerSource(adSourceInfo);
    hilog.info(0, TAG, 'Succeeded in registering source.');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0, TAG, `registerSource failed. code: ${err.code}, message: ${err.message}`);
  }
}
```

#### 步骤3：登记转化事件

开发者应用调用registerTrigger登记用户转化行为：
```typescript
async function registerAttributionTrigger(): Promise<void> {
  try {
    const adTriggerInfo: attributionManager.AdTriggerInfo = {
      businessScene: 5,
      triggerData: 123
    };

    const osApiVersion: number = deviceInfo.sdkApiVersion;
    if (osApiVersion >= 22) {
      adTriggerInfo.timestamp = Date.now();
      adTriggerInfo.serviceTag = 'testServiceTag';
    }

    await attributionManager.registerTrigger(adTriggerInfo);
    hilog.info(0, TAG, 'Succeeded in registering trigger data.');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0, TAG, `registerTrigger failed. code: ${err.code}, message: ${err.message}`);
  }
}
```

#### 步骤4：错误处理与降级

```typescript
function handleAttributionError(error: BusinessError): void {
  switch (error.code) {
    case 401:
      hilog.error(0, TAG, 'Parameter error. Check parameter format and value range.');
      break;
    case 1009300001:
      hilog.error(0, TAG, 'Service extension connect failed. Install AppGallery client.');
      break;
    case 1009300003:
      hilog.error(0, TAG, 'Identity check error. Check app publication and partner registration.');
      break;
    case 1009300004:
      hilog.error(0, TAG, 'Signature verification failed. Check signature generation and key pair.');
      break;
    case 1009300101:
      hilog.error(0, TAG, 'Missing adTechId parameter.');
      break;
    case 1009300109:
      hilog.error(0, TAG, 'Missing triggerData parameter.');
      break;
    case 1009300119:
      hilog.error(0, TAG, 'Network error. Check network connection.');
      break;
    default:
      hilog.error(0, TAG, `Unknown error. code: ${error.code}, message: ${error.message}`);
  }
}
```

### 子功能二：归因结果回传接收与验签（Java）

#### 步骤1：接收HTTP POST请求

接收方实现HTTP POST接口，校验请求方法和Content-Type：
```java
public void handlePostback(HttpServletRequest request, HttpServletResponse response) {
    if (!"POST".equalsIgnoreCase(request.getMethod())) {
        response.setStatus(HttpServletResponse.SC_METHOD_NOT_ALLOWED);
        return;
    }
    if (!"application/json".equals(request.getContentType())) {
        response.setStatus(HttpServletResponse.SC_UNSUPPORTED_MEDIA_TYPE);
        return;
    }
    AttributionPostbackRequest postbackRequest = parseRequest(request);
    validateRequiredFields(postbackRequest);
}
```

#### 步骤2：验签处理

按照字段顺序使用`\u2063`分隔符拼接待验签字符串，使用应用归因服务公钥验签：
```java
private static final String PUBLIC_KEY = "MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEA0IgrEtIR1kVF/ImKIo3/...";
private static final String SHA256WITHRSA_PSS_ALGORITHM = "SHA256WithRSA/PSS";

public boolean verifySignature(AttributionPostbackRequest request) throws Exception {
    String content = buildSignatureContent(request);
    byte[] plainContent = content.getBytes(StandardCharsets.UTF_8);
    byte[] signContent = Base64.decodeBase64(request.getSignature().getBytes(StandardCharsets.UTF_8));
    Security.addProvider(new BouncyCastleProvider());
    PublicKey publicKey = getPublicKey(PUBLIC_KEY);
    Signature signature = Signature.getInstance(SHA256WITHRSA_PSS_ALGORITHM);
    signature.initVerify(publicKey);
    signature.update(plainContent);
    return signature.verify(signContent);
}

private String buildSignatureContent(AttributionPostbackRequest request) {
    List<String> fields = new ArrayList<>();
    if (request.getAdTechId() != null) fields.add(request.getAdTechId());
    if (request.getCampaignId() != null) fields.add(request.getCampaignId());
    if (request.getSourceId() != null) fields.add(request.getSourceId());
    if (request.getDestinationId() != null) fields.add(request.getDestinationId());
    if (request.getTriggerData() != null) fields.add(String.valueOf(request.getTriggerData()));
    fields.add(request.getNonce());
    fields.add(String.valueOf(request.getTimestamp()));
    return String.join("\u2063", fields);
}
```

**验签拼接规则**：
```
ad_tech_id + '\u2063' + campaign_id + '\u2063' + source_id + '\u2063' + destination_id + '\u2063' + trigger_data + '\u2063' + nonce + '\u2063' + timestamp
```
非必填字段仅当存在时才拼接。

#### 步骤3：时间戳和幂等性校验

```java
public void validateTimestamp(long timestamp) throws AttributionException {
    long timeDiff = Math.abs(System.currentTimeMillis() - timestamp);
    if (timeDiff > 300000) {
        throw new AttributionException("Timestamp expired or invalid");
    }
}

private ConcurrentHashMap<String, AttributionPostbackResponse> processedRequests = new ConcurrentHashMap<>();

public AttributionPostbackResponse checkIdempotency(String transactionId) {
    return processedRequests.get(transactionId);
}
```

#### 步骤4：业务处理和响应

```java
public void handlePostback(HttpServletRequest request, HttpServletResponse response) {
    try {
        AttributionPostbackRequest postbackRequest = parseRequest(request);

        AttributionPostbackResponse cached = checkIdempotency(postbackRequest.getTransactionId());
        if (cached != null) { sendResponse(response, cached); return; }

        validateTimestamp(postbackRequest.getTimestamp());

        if (!verifySignature(postbackRequest)) {
            sendErrorResponse(response, "SIGNATURE_INVALID", "Signature verification failed");
            return;
        }

        processPostback(postbackRequest);

        AttributionPostbackResponse success = new AttributionPostbackResponse();
        success.setResultCode("0");
        success.setResultDesc("Success.");
        processedRequests.put(postbackRequest.getTransactionId(), success);
        sendResponse(response, success);
    } catch (AttributionException e) {
        sendErrorResponse(response, "PROCESSING_ERROR", e.getMessage());
    }
}
```

## 错误码说明

### 登记接口错误码（ArkTS）

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误 | 检查参数格式和取值范围 |
| 1009300001 | 服务扩展连接失败 | 安装应用市场客户端 |
| 1009300002 | 系统内部错误 | 重试或联系技术支持 |
| 1009300003 | 身份检查错误 | 检查应用是否上架华为应用市场，广告生态伙伴信息是否已注册 |
| 1009300004 | 签名验证失败 | 检查签名生成规则、公私钥匹配、签名长度≤800字符 |
| 1009300101 | 缺失adTechId参数 | 检查参数是否符合入参要求 |
| 1009300102 | 缺失campaignId参数 | 检查参数是否符合入参要求 |
| 1009300104 | 缺失destinationId参数 | 检查参数是否符合入参要求 |
| 1009300105 | 缺失sourceType参数 | 检查参数是否符合入参要求 |
| 1009300106 | 缺失nonce参数 | 检查参数是否符合入参要求 |
| 1009300107 | 缺失timestamp参数 | 检查参数是否符合入参要求 |
| 1009300108 | 缺失signature参数 | 检查参数是否符合入参要求 |
| 1009300109 | 缺失triggerData参数 | 检查参数是否符合入参要求 |
| 1009300114 | 测试环境签名校验失败 | 检查签名生成规则、公私钥匹配、签名长度 |
| 1009300119 | 网络错误 | 检查网络连接或重试 |

### 回传接收错误码（业务自定义）

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| SIGNATURE_INVALID | 签名验证失败 | 检查签名算法、公钥、待签名内容拼接顺序 |
| TIMESTAMP_EXPIRED | 时间戳过期 | 同步服务器时间，校验≤5分钟 |
| MISSING_REQUIRED_FIELD | 缺少必填字段 | 检查nonce、timestamp、signature、transaction_id |
| TRANSACTION_ID_DUPLICATE | 事务ID重复 | 幂等性处理，返回已缓存的成功响应 |
| PUBLIC_KEY_ERROR | 公钥加载失败 | 检查公钥格式是否正确 |
| JSON_PARSE_ERROR | JSON解析失败 | 检查请求Body是否为有效JSON |

## 编译和修复问题

### 依赖声明

**ArkTS（登记接口）**：
- HarmonyOS API版本：≥5.0.0(12)（本技能示例基于 6.1.1(24) 验证通过）
- 设备要求：必须安装应用市场客户端
- 开发环境：DevEco Studio 5.0.0及以上（示例使用 DevEco Studio 6.1.1）
- 命令行构建环境变量：使用 `hvigorw` 命令行构建时，必须设置 `DEVECO_SDK_HOME` 指向 DevEco Studio 的 SDK 根目录（如 `{DevEco Studio安装目录}\sdk`），否则会报 `00303168 Configuration Error: SDK component missing`。DevEco Studio IDE 内构建会自动注入该变量，命令行需手动设置。

**Java（回传接收）**：
```xml
<dependencies>
    <dependency>
        <groupId>org.bouncycastle</groupId>
        <artifactId>bcprov-jdk18on</artifactId>
        <version>1.77</version>
    </dependency>
    <dependency>
        <groupId>commons-codec</groupId>
        <artifactId>commons-codec</artifactId>
        <version>1.15</version>
    </dependency>
    <dependency>
        <groupId>com.fasterxml.jackson.core</groupId>
        <artifactId>jackson-databind</artifactId>
        <version>2.15.0</version>
    </dependency>
</dependencies>
```
- Java版本：Java 8+（建议Java 11+）
- Servlet容器：支持Servlet 3.1+（Tomcat 8.5+、Jetty 9+）

### 命令行构建命令

在工程根目录（含 `build-profile.json5`）下执行：

```bash
# Windows PowerShell（需先设置 SDK 环境变量）
$env:DEVECO_SDK_HOME = "{DevEco Studio安装目录}\sdk"
& "{DevEco Studio安装目录}\tools\node\node.exe" `
  "{DevEco Studio安装目录}\tools\hvigor\bin\hvigorw.js" `
  --mode module -p module=entry@default assembleHap -p buildMode=debug --no-daemon
```

- `assembleHap`：生成 HAP 包；`assembleApp` 生成 APP 包。
- `--no-daemon`：单次构建不启用守护进程，适合 CI。
- 构建成功标志：`BUILD SUCCESSFUL`，退出码 0。

### 构建产物

构建成功后产物路径：

```
{工程根}/entry/build/default/outputs/default/entry-default-unsigned.hap
```

若在 `build-profile.json5` 中配置了 `signingConfigs`，则生成 `entry-default-signed.hap`；未配置时输出 unsigned 包并伴随签名跳过警告（非错误，不影响编译成功）。

### 常见编译问题

**问题1：`00303168 Configuration Error: SDK component missing`**
- 触发场景：命令行执行 `hvigorw` 构建时。
- 根因：未设置 `DEVECO_SDK_HOME` 环境变量，hvigor 找不到 SDK 组件。
- 修复：将 `DEVECO_SDK_HOME` 指向 DevEco Studio 的 SDK 根目录（目录下应包含 `default/hms` 与 `default/openharmony` 子目录）。
- 验证：`Test-Path "$env:DEVECO_SDK_HOME\default\hms"` 应为 True。

**问题2：`arkts-no-any-unknown`（10605008）伴随 `Property 'xxx' does not exist on type 'typeof util'`（10505001）**
- 触发场景：使用 `util.encodeBase64Sync()` / `util.decodeBase64Sync()` 这类静态方法时。
- 根因：上述方法**不存在于 `util` 命名空间**，调用后返回类型被推断为 `any`/`unknown`，同时触发 10505001（属性不存在）和 10605008（禁止 any/unknown）两个错误。
- 修复：改用 `util.Base64Helper` 实例方法，并为变量显式声明类型：
```typescript
// ❌ 错误写法（编译失败）
const keyData = util.decodeBase64Sync(privateKeyBase64);       // 10505001 + 10605008
const signBase64 = util.encodeBase64Sync(signResult.data);      // 10505001 + 10605008

// ✅ 正确写法（编译通过）
const base64Helper: util.Base64Helper = new util.Base64Helper();
const keyData: Uint8Array = base64Helper.decodeSync(privateKeyBase64);
const signBase64: string = base64Helper.encodeToStringSync(signResult.data);
```
- 说明：`util.Base64Helper` 提供 `decodeSync(src): Uint8Array` 与 `encodeToStringSync(src): string`，返回类型明确，避免 any/unknown。

**问题3：找不到 attributionManager 模块**
- 确认项目 API 版本≥5.0.0(12)，`build-profile.json5` 中 `compatibleSdkVersion` 与 `targetSdkVersion` 已正确配置（示例使用 6.1.1(24)）。
- 确认导入语句：`import { attributionManager } from '@kit.AppGalleryKit';`
- 执行 `ohpm install` 同步依赖后重新构建。

**问题4：SourceType 枚举找不到**
- 确认使用正确枚举路径：`attributionManager.SourceType.IMPRESSION` / `attributionManager.SourceType.CLICK`。
- 枚举通过 `@kit.AppGalleryKit` 导入，无需单独 import。

**问题5：BouncyCastle 类找不到（Java 回传接收侧）**
- 添加 `bcprov-jdk18on` 依赖。
- 显式注册 Provider：`Security.addProvider(new BouncyCastleProvider());`

**问题6：`SHA256WithRSA/PSS` 算法不支持（Java 回传接收侧）**
- 确认 Java 版本≥8。
- 显式添加 BouncyCastle Provider（JDK 默认不支持 PSS 填充的 SHA256WithRSA/PSS）。

**问题7：`Will skip sign 'hos_hap'. No signingConfigs profile is configured`（警告，非错误）**
- 根因：`build-profile.json5` 未配置 `signingConfigs`。
- 影响：仅生成 unsigned HAP，不影响编译成功；如需生成可安装的 signed HAP，需在 DevEco Studio 中配置签名证书。

## 常见问题与解决方法

### Q1：如何获取adTechId？
在应用归因云侧管理平台注册广告生态伙伴角色（媒体或分发平台），注册成功后获取8字符长度的adTechId。

### Q2：如何生成签名？
使用注册时提供的公钥对应的私钥，按照归因来源签名计算规则生成签名，确保签名长度≤800字符。参考[签名工具类](assets/sign_util.ets)。

### Q3：调用接口返回1009300003错误怎么办？
- 确认应用已上架华为应用市场
- 确认已在应用归因云侧注册广告生态伙伴信息
- 检查广告生态伙伴信息是否被删除

### Q4：同一nonce可以登记多少次？
同一adTechId下，同一nonce最多登记5次曝光和5次点击。建议每次广告请求生成新的nonce。

### Q5：timestamp时间戳有什么限制？
- 登记归因来源时：广告时间与当前时间偏差≤10分钟
- 登记转化事件时：调用时间与转化事件发生时间偏差≤10分钟
- 回传接收时：建议校验timestamp与当前时间差≤5分钟

### Q6：API 6.0.2(22)版本有什么新特性？
- AdSourceInfo和AdTriggerInfo新增timestamp和serviceTag参数
- campaignId长度限制从6字符扩展到9字符
- 使用deviceInfo.sdkApiVersion判断API版本并适配

### Q7：验签总是失败怎么办？
- 严格按照字段顺序使用`\u2063`分隔符拼接字符串
- 仅包含参与签名的字段（非必填字段不存在时不拼接）
- 确认使用应用归因服务提供的最新公钥
- 检查signature字段是否完整，没有空格或换行

### Q8：如何处理重复的回传请求？
实现幂等性处理，使用transaction_id作为唯一标识，缓存已处理请求的响应结果，相同transaction_id直接返回缓存结果。

### Q9：如何区分标准转化事件和自定义转化事件？
- 标准转化事件：trigger_data范围 [1, 200]
- 自定义转化事件：trigger_data范围 [501, 600]

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "register_source/register_trigger/receive_postback",
  "apiUsed": [
    "attributionManager.registerSource",
    "attributionManager.registerTrigger",
    "Attribution Postback API"
  ],
  "apiVersion": ">=5.0.0(12)",
  "verification_result": "success/failed",
  "timestamp": "2024-01-01T12:00:00.000Z"
}
```

## 参考文档

- [API开发指南](references/store-attribution-developmentguide.md)
- [API参考说明](references/store-attributionmanager.md)
- [ArkTS API错误码](references/store-error-code.md)
- [管理归因角色](references/store-attribution-register.md)
- [归因来源签名计算规则](references/appgallery-attribution-appendix-triger.md)
- [归因结果回传](references/store-attribution-receive.md)

## 完整示例代码

- [ArkTS示例：登记归因来源](assets/register_source_example.ets)
- [ArkTS示例：登记转化事件](assets/register_trigger_example.ets)
- [ArkTS示例：签名工具类](assets/sign_util.ets)
- [Java示例：回传处理与验签](assets/AttributionPostbackHandler.java)
- [Java示例：请求响应模型](assets/AttributionPostbackModel.java)
