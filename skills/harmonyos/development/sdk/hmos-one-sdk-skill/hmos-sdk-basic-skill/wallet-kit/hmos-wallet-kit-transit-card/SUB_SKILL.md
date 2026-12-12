---
name: hmos-wallet-kit-transit-card
description: 提供HarmonyOS交通卡全生命周期管理能力，通过Wallet Kit的walletTransitCard模块支持交通卡开通、充值、更新、删除四类操作，需钱包服务授权callerId且仅对受邀应用开放，需设备支持eSE芯片、不支持多线程并发调用，适用于城市交通卡开通、余额充值、有效期续期更新、卡片退订删除等场景
---

# Wallet Kit 交通卡全生命周期管理技能

## 功能描述

本技能提供 HarmonyOS 交通卡全生命周期管理能力，覆盖交通卡的开通、充值、更新、删除四类核心操作。通过 Wallet Kit 的 walletTransitCard 模块提供的 API 接口，开发者可在自有应用中集成完整的交通卡管理功能。

**核心能力**：
- 获取设备上可开卡和已开通的交通卡列表（卡号、余额、设备ID等）
- 交通卡开通：检查开卡条件并获取开卡凭证，完成开卡流程
- 交通卡充值：查询卡片详情，发起充值操作并返回新余额
- 交通卡更新：更新卡内数据（如有效期续期）
- 交通卡删卡：生成删卡订单并执行删除操作

**技术特点**：
- 异步 Promise 调用模式，支持元服务 API（API 12+）
- 需要钱包应用授权并完成环境初始化
- 需要设备具备 eSE 芯片，否则 getCardMetadataInDevice 返回空数组
- 不支持多线程并发调用，必须串行执行

## 使用场景

### 触发词
- "交通卡充值" / "充值交通卡" / "公交卡充值" / "地铁卡充值"
- "开通交通卡" / "添加交通卡" / "交通卡开通流程"
- "交通卡更新" / "更新交通卡" / "卡片有效期更新" / "交通卡续期"
- "删除交通卡" / "删卡" / "退订交通卡" / "移除交通卡"
- "获取交通卡列表" / "查询交通卡" / "Wallet Kit交通卡"

### 能做
- 获取设备上所有可访问的交通卡信息（包含卡号、余额、设备ID等）
- 检查指定交通卡是否可以开通并获取开卡凭证 addCardOpaqueData
- 完成交通卡开通流程并返回卡片基本信息
- 查询指定交通卡的详细信息（customCardData 含余额、过期时间等）
- 发起交通卡充值操作并返回充值后新余额
- 更新指定交通卡的卡内数据（如有效期）
- 执行交通卡删除操作并清除芯片中的卡片数据
- 提供完整的错误码处理和降级方案（环境初始化、网络重试等）

### 绝不做
- 不处理支付订单生成（需开发者后台服务器实现）
- 不支持批量删除交通卡（需逐个调用 deleteTransitCard）
- 不提供卡片删除后的数据恢复功能（删除不可逆）
- 不支持多线程并发调用钱包 API
- 不处理非交通卡类型的卡券操作（如银行卡、门禁卡）
- 不绕过权限检查直接调用 API

### 补充
- 开发者需先联系钱包运营申请交通卡服务获取 callerId（仅对受邀应用开放）
- 充值/开通/更新/删除操作均需开发者后台服务器生成 serverOrderId
- 开卡凭证 addCardOpaqueData 有时效限制，获取后应尽快使用
- 充值失败、开卡失败、删卡失败时钱包会自动发起退款
- 删除操作成功后，卡片数据将从设备芯片中清除
- 获取卡片信息返回空数组时，可能设备无 eSE 芯片或钱包环境未初始化

## 调用规范和规则

### 输入约束
- **callerId**：字符串类型，需向钱包运营申请，不可为空，不可硬编码
- **logicalCardNumber**：字符串类型，必须从 getCardMetadataInDevice 返回值获取，禁止手动构造
- **specifiedDeviceId**：字符串类型，必须从 getCardMetadataInDevice 返回值获取
- **issuerId**：字符串类型，从 getCardMetadataInDevice 返回值获取
- **addCardOpaqueData**：字符串类型，从 canAddTransitCard 返回值获取，禁止修改内容
- **serverOrderId**：字符串类型，由开发者后台服务器生成的真实订单ID，禁止伪造
- **字符长度限制**：所有字符串参数不超过 256 字符

### 执行约束
- **最大耗时**：单次 API 调用不超过 30 秒
- **并发限制**：不支持多线程调用，必须串行执行
- **重试次数**：网络错误最多重试 3 次，每次间隔 2 秒
- **环境要求**：必须安装钱包应用且完成初始化（用户同意协议并登录华为账号）
- **开卡凭证时效**：addCardOpaqueData 有时效限制，获取后尽快使用，过期需重新调用 canAddTransitCard
- **前置条件**：必须先调用 getCardMetadataInDevice 获取卡片信息，再执行后续操作

### 内容约束
- **禁止硬编码**：callerId 不可硬编码在代码中，应从配置文件或服务端获取
- **禁止预测参数**：logicalCardNumber、specifiedDeviceId、issuerId 必须从 API 返回值获取
- **禁止绕过支付**：serverOrderId 必须对应真实支付订单，禁止伪造订单号
- **禁止过期使用**：开卡凭证过期后不可继续使用 addTransitCard
- **日志脱敏**：日志中禁止输出完整的卡号、余额等敏感信息
- **必须处理所有错误码**：每个操作都有特定的错误码需处理

### 降级约束
- **钱包未安装**：引导用户在应用市场下载并安装钱包应用
- **环境未初始化**：调用 setupWalletEnvironment 接口初始化钱包环境
- **网络失败**：提示用户检查网络并重试，最多重试 3 次
- **无交通卡**：提示用户先开通交通卡（getCardMetadataInDevice 返回空数组时）
- **充值/开卡失败**：提示用户操作失败，告知系统已自动发起退款
- **权限不足**：提示用户联系钱包运营申请权限
- **非机主用户**：提示用户切换到机主用户再操作

## 调用流程和步骤

### 步骤0：通用初始化与获取卡片列表

所有操作的前置步骤：初始化 TransitCardClient 并获取设备交通卡列表。构造方法的第二个入参 callerId 是接口调用方ID，需联系钱包运营申请获取。

```typescript
import { common } from '@kit.AbilityKit';
import { walletTransitCard } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct TransitCardPage {
  private callerId: string = 'YOUR_CALLER_ID'; // 从配置或服务端获取
  private transitCardClient: walletTransitCard.TransitCardClient =
    new walletTransitCard.TransitCardClient(
      this.getUIContext().getHostContext() as common.UIAbilityContext,
      this.callerId
    );
  private deviceCards: walletTransitCard.CardMetadataInDevice[] = [];

  async getCardMetadataInDevice(): Promise<void> {
    try {
      const result: walletTransitCard.CardMetadataInDevice[] =
        await this.transitCardClient.getCardMetadataInDevice(
          walletTransitCard.DeviceType.DEVICE_PHONE
        );
      if (result.length === 0) {
        console.warn('设备上没有可访问的交通卡（可能无eSE芯片或未开通）');
        return;
      }
      this.deviceCards = result;
      for (const device of result) {
        console.info(`设备ID: ${device.deviceId}, 名称: ${device.displayName}`);
        for (const card of device.cardMetadata) {
          const status = card.logicalCardNumber ? '已开通' : '未开通';
          console.info(`卡ID: ${card.issuerId}, 状态: ${status}`);
        }
      }
    } catch (err) {
      const error = err as BusinessError;
      console.error(`获取交通卡列表失败: code=${error.code}, msg=${error.message}`);
      if (error.code === 1010200003) {
        await this.transitCardClient.setupWalletEnvironment();
      }
    }
  }

  build() {}
}
```

> 说明：若需操作手表上的交通卡，将 DeviceType.DEVICE_PHONE 改为 DeviceType.DEVICE_WATCH，并确保手表与手机已配对连接。

### 功能一：交通卡开通

开通过程分四步：获取卡片列表（步骤0）、检查开卡条件获取凭证、生成并支付开卡+首充订单（开发者后台实现）、完成开卡。

**步骤1：检查开卡条件并获取开卡凭证**

调用 canAddTransitCard 传入 issuerId 和 specifiedDeviceId，钱包会检查目标卡片的开卡条件是否满足，条件满足则返回开卡凭证 addCardOpaqueData。

```typescript
async checkAndPrepareForCardOpening(issuerId: string, deviceId: string): Promise<string | null> {
  try {
    const addCardOpaqueData: string =
      await this.transitCardClient.canAddTransitCard(issuerId, deviceId);
    console.info('开卡条件检查通过，已获取开卡凭证');
    return addCardOpaqueData;
  } catch (err) {
    const error = err as BusinessError;
    // 1010210201 设备不支持  1010210202 已存在冲突卡  1010210203 卡已存在
    // 1010210204 开卡服务下线  1010200009 芯片空间已满
    console.error(`开卡条件检查失败: code=${error.code}, msg=${error.message}`);
    return null;
  }
}
```

**步骤2：完成交通卡开通**

开发者后台生成 serverOrderId 后（需先提交 addCardOpaqueData 和订单信息到后台、完成支付、下发到 SP TSM 服务器），调用 addTransitCard 完成开卡。开卡过程会跳转钱包应用页面，成功后返回卡片基本数据。

```typescript
async openTransitCard(addCardOpaqueData: string, serverOrderId: string): Promise<void> {
  try {
    const cardMetadata: walletTransitCard.CardMetadata =
      await this.transitCardClient.addTransitCard(addCardOpaqueData, serverOrderId);
    console.info(`交通卡开通成功, 卡号: ${cardMetadata.cardNumber}, 卡ID: ${cardMetadata.issuerId}`);
    if (cardMetadata.balance !== undefined) {
      console.info(`余额: ${cardMetadata.balance} 分`);
    }
  } catch (err) {
    const error = err as BusinessError;
    // 1010210301 凭证已过期需重新获取  1010210302 订单确认失败将自动退款
    // 1010210319 添加卡失败  1010200017 钱包被用户关闭
    console.error(`交通卡开通失败: code=${error.code}, msg=${error.message}`);
  }
}
```

> 完整开通流程示例参见 [assets/transit-card-opening-example.ets](assets/transit-card-opening-example.ets)

### 功能二：交通卡充值

充值过程分三步：卡片展示（步骤0）、生成并支付充值订单（开发者后台实现）、发起充值。

**步骤1：查询交通卡详情**

```typescript
async selectAndQueryCard(logicalCardNumber: string, deviceId: string): Promise<void> {
  try {
    const cardInfo: walletTransitCard.TransitCardInfo =
      await this.transitCardClient.getTransitCardInfo(logicalCardNumber, deviceId);
    if (cardInfo.customCardData) {
      const cardData = JSON.parse(cardInfo.customCardData);
      console.info(`余额: ${cardData.balance} 分, 过期: ${cardData.expireDate}`);
    }
  } catch (err) {
    const error = err as BusinessError;
    // 1010210101 卡状态不正确  1010210119 读取卡数据失败
    console.error(`查询卡片详情失败: code=${error.code}, msg=${error.message}`);
  }
}
```

**步骤2：发起交通卡充值**

订单支付完成后，调用 rechargeTransitCard 将金额充值到卡内。成功返回充值后新余额；失败时钱包会自动发起退款请求。

```typescript
async rechargeTransitCard(logicalCardNumber: string, deviceId: string, serverOrderId: string): Promise<number> {
  try {
    const newBalance: number = await this.transitCardClient.rechargeTransitCard(
      logicalCardNumber, deviceId, serverOrderId
    );
    console.info(`充值成功，新余额: ${newBalance} 分`);
    return newBalance;
  } catch (err) {
    const error = err as BusinessError;
    // 1010210401 卡不存在  1010210402 卡状态不正确  1010210403 订单确认失败将自动退款
    // 1010210419 余额充值失败
    console.error(`充值失败: code=${error.code}, msg=${error.message}`);
    throw error;
  }
}
```

> 完整充值流程示例参见 [assets/transit-card-recharge-complete.ets](assets/transit-card-recharge-complete.ets)

### 功能三：交通卡更新

更新过程分三步：卡片展示（步骤0）、生成更新业务订单（开发者后台实现）、发起更新。适用于卡片有效期续期、卡内数据更新等场景。

```typescript
async updateTransitCard(logicalCardNumber: string, deviceId: string, serverOrderId: string): Promise<void> {
  try {
    await this.transitCardClient.updateTransitCard(logicalCardNumber, deviceId, serverOrderId);
    console.info('交通卡更新成功');
  } catch (err) {
    const error = err as BusinessError;
    // 1010210501 卡不存在  1010210502 卡状态不正确  1010210503 订单确认失败  1010210519 卡更新失败
    console.error(`更新失败: code=${error.code}, msg=${error.message}`);
    if (error.code === 1010200003) {
      await this.transitCardClient.setupWalletEnvironment();
    }
    throw error;
  }
}
```

> 完整更新流程示例参见 [assets/wallet_transport_update_example.ets](assets/wallet_transport_update_example.ets)

### 功能四：交通卡删卡

删卡过程分三步：卡片展示（步骤0）、生成删卡业务订单（开发者后台实现）、执行删除。删除不可逆，会清除芯片中的卡片数据，建议删除前提示用户确认。

```typescript
async deleteTransitCard(logicalCardNumber: string, deviceId: string, serverOrderId: string): Promise<void> {
  try {
    await this.transitCardClient.deleteTransitCard(logicalCardNumber, deviceId, serverOrderId);
    console.info('交通卡删除成功');
  } catch (err) {
    const error = err as BusinessError;
    // 1010210601 订单确认失败  1010210619 删除卡失败
    // 1010200014 非机主用户  1010200006 手表无法连接
    console.error(`删除失败: code=${error.code}, msg=${error.message}`);
    throw error;
  }
}
```

> 完整删卡流程示例参见 [assets/delete-transit-card-example.ets](assets/delete-transit-card-example.ets)

### 错误处理与降级方案

通用错误处理逻辑，覆盖各操作常见错误码，钱包环境未初始化时自动降级重试。

```typescript
private async handleWalletError(error: BusinessError, retryFn?: () => Promise<void>): Promise<boolean> {
  switch (error.code) {
    case 1010200001:
      console.error('无权限访问钱包API，请联系钱包运营申请权限');
      return false;
    case 1010200002:
      console.error('钱包应用未安装，请引导用户安装');
      return false;
    case 1010200003:
      console.warn('钱包环境未初始化，尝试初始化后重试');
      try {
        await this.transitCardClient.setupWalletEnvironment();
        if (retryFn) { await retryFn(); return true; }
      } catch (e) {
        console.error('钱包环境初始化失败，请打开钱包应用同意协议并登录');
      }
      return false;
    case 1010200006:
      console.error('配对的手表无法连接，请检查连接状态');
      return false;
    case 1010200010:
      console.error('网络连接失败，请检查网络设置');
      return false;
    case 1010200014:
      console.error('非机主用户，请切换到机主用户');
      return false;
    default:
      console.error(`未知错误: code=${error.code}, msg=${error.message}`);
      return false;
  }
}
```

## 错误码说明

### 通用错误码（所有操作共用）

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数校验失败 | 检查参数类型和格式是否正确 |
| 1010200001 | 无权限访问钱包API | 联系钱包运营申请交通卡服务权限 |
| 1010200002 | 钱包应用未安装 | 引导用户在应用市场安装钱包应用 |
| 1010200003 | 钱包环境未初始化 | 调用 setupWalletEnvironment 或引导用户打开钱包同意协议并登录 |
| 1010200006 | 配对的手表无法连接 | 检查手表设备蓝牙连接状态 |
| 1010200007 | 系统版本过低 | 升级系统版本 |
| 1010200008 | 钱包版本过低 | 升级钱包应用 |
| 1010200009 | 芯片空间已满 | 删除不用的卡片释放空间 |
| 1010200010 | 网络连接失败 | 检查网络连接并重试 |
| 1010200011 | 钱包环境初始化失败 | 引导用户打开钱包同意协议并登录华为账号 |
| 1010200013 | 钱包内部错误 | 通过在线提单提交问题 |
| 1010200014 | 非机主用户 | 切换到机主用户 |
| 1010200016 | 当前国家或地区不支持此卡 | 切换用户服务地到国内 |
| 1010200017 | 钱包被用户关闭 | 重新打开钱包应用 |
| 1010210701 | Caller Token 校验失败 | 检查 callerToken 是否正确 |
| 1010210702 | 获取卡元数据失败 | 重新调用接口重试 |

### 开通交通卡专属错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1010210201 | 设备不支持此交通卡 | 检查设备配置 |
| 1010210202 | 已存在冲突的交通卡 | 删除冲突的卡片 |
| 1010210203 | 交通卡已存在 | 无需重复开通 |
| 1010210204 | 开卡服务暂时下线 | 稍后重试 |
| 1010210301 | 开卡凭证已过期 | 重新调用 canAddTransitCard 获取新凭证 |
| 1010210302 | 订单确认失败 | 订单会自动退款，检查订单状态 |
| 1010210319 | 添加卡失败 | 检查芯片空间或重试 |

### 查询交通卡详情错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1010210101 | 卡状态不正确 | 调用 getCardMetadataInDevice 检查卡片是否存在 |
| 1010210102 | Caller Token 校验失败 | 检查 token 是否正确 |
| 1010210119 | 读取卡数据失败 | 调用 getCardMetadataInDevice 检查卡片是否存在 |

### 充值交通卡错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1010210401 | 指定的卡不存在 | 检查卡片是否被删除 |
| 1010210402 | 卡状态不正确 | 检查卡的状态是否正常 |
| 1010210403 | 订单确认失败 | 系统自动退款，检查 serverOrderId 和订单状态 |
| 1010210419 | 余额充值失败 | 检查参数是否正确并重试 |

### 更新交通卡错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1010210501 | 指定的卡不存在 | 检查 logicalCardNumber 是否正确 |
| 1010210502 | 卡状态不正确 | 重新调用 updateTransitCard 接口 |
| 1010210503 | 确认订单失败 | 检查 serverOrderId 是否正确 |
| 1010210519 | 卡更新失败 | 重新调用 updateTransitCard 接口 |

### 删除交通卡错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1010210601 | 确认订单失败 | 检查 serverOrderId 是否正确，检查订单状态 |
| 1010210619 | 删除卡失败 | 调用 getCardMetadataInDevice 接口检查卡片是否存在 |

> 完整错误码说明参见 [references/wallet-error-code.md](references/wallet-error-code.md)

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.AbilityKit": ">=5.0.0",
    "@kit.WalletKit": ">=5.0.0",
    "@kit.BasicServicesKit": ">=5.0.0"
  }
}
```

### 环境要求
- HarmonyOS API：5.0.0(12) 及以上（支持元服务 API）
- 设备要求：支持 eSE 芯片的 HarmonyOS 设备
- 钱包应用：需安装最新版本且用户已同意协议、登录华为账号
- DevEco Studio：4.0 及以上
- 配置示例参见 [assets/module.json5](assets/module.json5)

### 常见编译问题

**问题1：找不到 @kit.WalletKit 模块**
```
Error: Cannot find module '@kit.WalletKit'
```
解决方法：确保项目使用 HarmonyOS API 12 及以上版本，在 build-profile.json5 中配置正确的 compileSdkVersion，同步项目依赖。

**问题2：TransitCardClient 构造函数参数错误**
```
Error: Argument type mismatch / Property 'TransitCardClient' does not exist
```
解决方法：确保使用正确的导入语句 `import { walletTransitCard } from '@kit.WalletKit'`，并在 @Entry @Component 装饰的组件内通过 `this.getUIContext().getHostContext() as common.UIAbilityContext` 获取上下文。

**问题3：权限不足错误 1010200001**
```
Error: No permission to access the Wallet APIs
```
解决方法：在 AGC 注册应用并接入服务，联系钱包运营申请交通卡服务并获取 callerId，确保应用签名与申请时一致。

**问题4：Promise 异步调用未正确处理**
```
Warning: Unhandled promise rejection
```
解决方法：使用 async/await 或 .then().catch() 正确处理 Promise，在 catch 块中添加错误处理逻辑。

## 常见问题与解决方法

### Q1：如何获取 callerId？
callerId 是钱包服务对受邀应用开放的身份标识。需在 AGC 注册应用并接入服务，联系钱包服务对接人申请交通卡服务接入权限，审核通过后获取 callerId 并配置到应用中。仅对受邀应用开放申请。

### Q2：getCardMetadataInDevice 返回空数组？
可能原因：设备不支持 eSE 芯片、设备上没有开通交通卡、钱包环境未初始化。解决方法：检查设备是否支持 NFC 和 eSE 芯片；确认钱包应用已安装；确认用户已登录华为账号并同意用户协议；必要时先调用 setupWalletEnvironment 初始化环境。

### Q3：调用 API 报错 1010200003（钱包环境未初始化）？
用户未同意协议或未登录华为账号。解决方法：调用 setupWalletEnvironment 接口尝试初始化；引导用户打开钱包应用并同意协议、登录华为账号。

### Q4：充值/开卡失败收到订单确认失败错误码（1010210403/1010210302）？
订单确认失败，可能是 serverOrderId 错误或服务商后台未正确返回数据。钱包会自动发起退款，告知用户退款进度。检查 serverOrderId 是否正确、确认服务商后台订单状态。

### Q5：开卡凭证 addCardOpaqueData 的有效期是多久？
开卡凭证有时效限制（通常几分钟到几小时，具体由卡公司决定）。获取后应尽快使用，不要长时间保存。如果过期，重新调用 canAddTransitCard 获取新的凭证。

### Q6：删除后的交通卡可以恢复吗？
删除是不可逆操作，会清除设备芯片中的卡片数据，无法恢复。建议在删除前给用户明确提示和确认，提醒用户余额问题避免财产损失。用户可以重新开卡，但需要重新充值。

### Q7：如何在手表上操作交通卡？
在调用 getCardMetadataInDevice 时传入 DeviceType.DEVICE_WATCH，确保手表与手机已配对连接，后续操作时使用手表对应的 deviceId。若报错 1010200006 表示手表无法连接，检查连接状态。

### Q8：如何判断交通卡是否已开通？
通过 getCardMetadataInDevice 返回的 CardMetadata 中的 logicalCardNumber 字段判断：存在表示已开通，不存在表示未开通。基于此决定显示卡片信息还是开通入口。

## 输出结果报告

执行完成后输出以下信息（以充值为例，其他操作类似）：

```json
{
  "status": "success",
  "operation": "transit_card_recharge | transit_card_open | transit_card_update | transit_card_delete",
  "logicalCardNumber": "string - 交通卡卡号",
  "specifiedDeviceId": "string - 设备ID",
  "serverOrderId": "string - 订单ID",
  "cardInfo": {
    "issuerId": "交通卡产品ID",
    "cardNumber": "显示卡号",
    "balance": "余额（分）"
  },
  "timestamp": "number - 操作时间戳",
  "apiUsed": [
    "walletTransitCard.TransitCardClient.constructor",
    "walletTransitCard.TransitCardClient.getCardMetadataInDevice",
    "walletTransitCard.TransitCardClient.rechargeTransitCard"
  ]
}
```

## 参考文档

- [walletTransitCard API参考](references/wallet-wallettransitcard-reference.md) - 完整 API 签名、参数、返回值与类型定义
- [钱包服务错误码](references/wallet-error-code.md) - 完整错误码说明、可能原因与处理步骤
- [交通卡开通开发指南](references/wallet-transport-operation-guide.md) - 开通流程官方说明与开发步骤
- [交通卡充值开发指南](references/wallet-transport-recharge.md)
- [交通卡更新开发指南](references/wallet-transport-update.md)
- [交通卡删卡开发指南](references/wallet-transport-delete.md)

## 完整示例代码

- [交通卡充值完整示例(ArkTS)](assets/transit-card-recharge-complete.ets) - 充值全流程含订单生成与错误处理
- [交通卡开通示例(ArkTS)](assets/transit-card-opening-example.ets) - 开通全流程含开卡凭证获取
- [交通卡更新示例(ArkTS)](assets/wallet_transport_update_example.ets) - 更新流程含降级处理
- [交通卡删除示例(ArkTS)](assets/delete-transit-card-example.ets) - 删卡全流程含列表加载与确认
- [配置文件示例](assets/module.json5) - module.json5 权限与能力配置
