---
name: hmos-asset-store-kit-asset-management
description: 关键资产安全存储全生命周期管理能力,支持新增/查询/更新/删除/批量操作/用户认证查询/群组管理/跨设备同步,覆盖密码/Token等短敏感数据(1-1024字节)场景,以业务身份+别名唯一索引密文存储
---

# Asset Store Kit 关键资产存储管理技能

## 功能描述

本技能提供 HarmonyOS Asset Store Kit 关键资产存储服务的完整管理能力,涵盖增删改查、批量操作、用户认证查询、群组管理和跨设备同步。关键资产以密文形式存储在 ASSET 数据库中,以业务身份+别名(ALIAS)作为唯一索引,适用于密码类(账号/密码)、Token类(应用凭据)、其他关键明文(银行卡号等)等长度较短的用户敏感数据。

### 子功能对比表

| 子功能 | 异步接口 | 同步接口 | 起始API | 核心约束 |
|-------|---------|---------|--------|---------|
| 新增 | asset.add | asset.addSync | 11/12+ | SECRET 1-1024字节,ALIAS 1-256字节,别名唯一 |
| 查询 | asset.query | asset.querySync | 11/12+ | RETURN_TYPE必选,批量查询不超过40条 |
| 更新 | asset.update | asset.updateSync | 11/12+ | 需资产已存在,ALIAS不可更新,DATA_LABEL_CRITICAL不可更新 |
| 删除 | asset.remove | asset.removeSync | 11/12+ | 操作不可逆,删除不存在资产返回NOT_FOUND |
| 批量新增 | asset.batchAdd | - | 26+ | 2-100条,相同GROUP_ID和REQUIRE_ATTR_ENCRYPTED |
| 批量更新 | asset.batchUpdate | - | 26+ | 1-100条,sourceAttributes与destAttributes等长 |
| 批量删除 | asset.batchRemove | - | 26+ | 1-100条,相同GROUP_ID和REQUIRE_ATTR_ENCRYPTED |
| 用户认证查询 | asset.preQuery/query/postQuery | preQuerySync/querySync/postQuerySync | 11/12+ | 三步流程,挑战值32字节,认证有效期1-600秒 |
| 群组管理 | add/remove/update/query+GROUP_ID | - | 18+ | 需在app.json5配置assetAccessGroups |
| 跨设备同步 | add+SYNC_TYPE/querySyncResult | - | 11+ | 设备需解锁且设置锁屏密码,SYNC_TYPE=TRUSTED_DEVICE |

### 核心能力

- 密文存储,安全可靠,基于别名的唯一索引
- 可配置访问控制(ACCESSIBILITY)、用户认证(AUTH_TYPE)、同步策略(SYNC_TYPE)
- 支持异步(Promise)和同步(Sync)两种调用方式
- 支持批量操作(batchAdd/batchUpdate/batchRemove),最多100条
- 支持用户认证查询(preQuery-query-postQuery三步流程)
- 支持群组关键资产(API 18+,多应用共享)
- 支持跨设备同步(SYNC_TYPE=TRUSTED_DEVICE)

## 使用场景

### 触发词

- "新增关键资产" / "保存密码" / "存储Token" / "保存账号密码" / "添加关键资产"
- "查询关键资产" / "查询资产" / "查询密码" / "查询token" / "获取关键资产" / "读取关键资产"
- "更新关键资产" / "更新密码" / "更新token" / "修改关键资产" / "刷新敏感数据"
- "删除关键资产" / "删除Asset" / "移除关键资产" / "清理敏感数据"
- "批量新增关键资产" / "批量添加Asset" / "批量导入密码" / "批量存储Token"
- "批量更新关键资产" / "批量修改密码" / "批量刷新Token"
- "批量删除关键资产" / "批量删除资产" / "批量移除关键资产"
- "查询需要用户认证的关键资产" / "查询用户认证资产" / "获取认证资产明文" / "preQuery查询资产"
- "管理群组关键资产" / "新增群组关键资产" / "多应用共享关键资产"
- "同步关键资产" / "备份关键资产" / "恢复关键资产" / "设备间同步关键资产" / "设备克隆关键资产"

### 能做

- 新增/查询/更新/删除单条关键资产(密码、Token、银行卡号等短敏感数据)
- 批量新增/更新/删除多条关键资产(最多100条)
- 配置基于锁屏状态的访问控制(DEVICE_POWERED_ON/DEVICE_FIRST_UNLOCKED/DEVICE_UNLOCKED)
- 配置用户认证保护(PIN/人脸/指纹),通过preQuery-query-postQuery安全查询
- 配置跨设备同步策略(SYNC_TYPE=TRUSTED_DEVICE)
- 配置应用卸载后是否保留资产(IS_PERSISTENT)
- 添加业务自定义附属信息(DATA_LABEL_CRITICAL/NORMAL/NORMAL_LOCAL)
- 设置冲突处理策略(CONFLICT_RESOLUTION=OVERWRITE)
- 管理群组关键资产(多应用通过GROUP_ID共享)
- 查询关键资产同步执行结果(querySyncResult)

### 绝不做

- 存储超过1024字节的敏感数据
- 存储非敏感数据(配置信息、缓存数据)
- 在DATA_LABEL属性中存储敏感个人数据(不会被加密)
- 绕过用户认证访问需认证的关键资产
- 更新ALIAS别名(唯一索引不可修改)
- 更新DATA_LABEL_CRITICAL系列属性(有完整性保护,写入后不可更新)
- 批量操作超过100条资产(需分批处理)
- 批量操作GROUP_ID或REQUIRE_ATTR_ENCRYPTED属性不同的资产
- 在设备未解锁或未设置密码时执行同步操作
- 在日志中输出关键资产明文(SECRET)
- 跨应用删除非当前应用的关键资产

### 补充

- 每条关键资产必须设置唯一的ALIAS(别名)
- 设置IS_PERSISTENT属性需申请ohos.permission.STORE_PERSISTENT_DATA权限
- 未设置锁屏密码时,DEVICE_FIRST_UNLOCKED和DEVICE_UNLOCKED等同于DEVICE_POWERED_ON
- 需用户认证的关键资产需配合preQuery/postQuery使用
- preQuery成功后必须调用postQuery释放资源(否则触发24000016缓存超限)
- 群组关键资产需在app.json5中配置assetAccessGroups
- 批量操作返回BatchResult对象,包含failedCount和failedErrorInfos
- ALIAS和DATA_LABEL属性不会被加密,请勿存放敏感个人数据

## 调用规范和规则

### 输入约束

| 参数 | 类型 | 长度/范围 | 说明 |
|------|------|-----------|------|
| SECRET | Uint8Array | 1-1024字节 | 关键资产明文,必选 |
| ALIAS | Uint8Array | 1-256字节 | 关键资产别名,唯一索引,必选 |
| DATA_LABEL_CRITICAL_1~4 | Uint8Array | 1-2048字节(API 12前为1-512) | 有完整性保护,写入后不可更新 |
| DATA_LABEL_NORMAL_1~4 | Uint8Array | 1-2048字节(API 12前为1-512) | 无完整性保护,可更新 |
| DATA_LABEL_NORMAL_LOCAL_1~4 | Uint8Array | 1-2048字节,API 12+ | 本地信息,不同步 |
| GROUP_ID | Uint8Array | 7-127字节,API 18+ | 关键资产所属群组 |
| ACCESSIBILITY | number | 枚举值 | 锁屏状态访问控制,默认DEVICE_FIRST_UNLOCKED |
| AUTH_TYPE | number | 枚举值 | 用户认证类型,默认NONE |
| SYNC_TYPE | number | 枚举值 | 同步类型,默认NEVER |
| IS_PERSISTENT | boolean | - | 应用卸载时是否保留,默认false |
| CONFLICT_RESOLUTION | number | 枚举值 | 冲突处理策略,默认THROW_ERROR |
| RETURN_TYPE | number | ReturnType.ALL/ATTRIBUTES | 查询返回类型,查询时必选 |
| RETURN_LIMIT | number | 建议不超过40 | 批量查询返回数量 |
| RETURN_OFFSET | number | 1-65536 | 分页偏移量 |
| AUTH_CHALLENGE | Uint8Array | 32字节 | 用户认证挑战值,认证查询必选 |
| AUTH_TOKEN | Uint8Array | API 20+:1-1024字节;API 11-19:148字节 | 用户认证授权令牌 |
| AUTH_VALIDITY_PERIOD | number | 1-600秒 | 用户认证有效期,默认60秒 |

### 执行约束

- 系统能力: SystemCapability.Security.Asset
- 异步接口返回Promise,同步接口失败时抛出异常
- 同步接口从API 12开始支持,在UI线程中应优先使用异步接口
- 元服务API从API 14开始支持
- 批量操作从API 26开始支持,单次最多100条
- 查询明文(SECRET)需解密,查询时间较长;仅查询属性耗时短
- 批量查询通过IPC传输,受缓冲区大小限制,建议不超过40条

### 内容约束

- 禁止在DATA_LABEL属性中存储敏感个人数据(不会被加密)
- 禁止硬编码敏感信息(如密码、Token)
- 禁止使用eval、exec等高危函数
- 禁止在日志中输出关键资产明文(SECRET)
- 必须使用util.TextEncoder进行字符串到Uint8Array的转换
- 必须使用asset.Tag枚举值设置属性键
- 必须使用对应的枚举值设置属性值

### 降级约束

- 资产不存在(24000002): 查询时提示用户先新增;更新/删除时提示资产不存在
- 资产已存在(24000003): 使用OVERWRITE策略覆盖或更换别名
- 服务不可用(24000001): 提示用户稍后重试
- 内存不足(24000006): 提示用户清理内存或减少批量数量
- 权限不足(201): 提示用户申请ohos.permission.STORE_PERSISTENT_DATA权限
- 参数错误(401): 检查参数类型和取值范围
- 锁屏状态不匹配(24000005): 提示用户解锁设备或设置锁屏密码
- 批量查询超限: 自动分批查询,每次最多40条

## 调用流程和步骤

### 步骤1: 准备阶段

导入模块和工具函数:

```typescript
import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

function arrayToString(arr: Uint8Array): string {
  let textDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
  return textDecoder.decodeToString(arr, { stream: false });
}
```

前置校验:
1. 检查SECRET长度(1-1024字节)和ALIAS长度(1-256字节)
2. 确认ALIAS唯一性(除非使用OVERWRITE冲突策略)
3. 如需IS_PERSISTENT,确认已申请ohos.permission.STORE_PERSISTENT_DATA权限
4. 确认满足访问控制条件(如屏幕解锁状态、用户认证等)

### 步骤2: 新增关键资产

```typescript
let attr: asset.AssetMap = new Map();
attr.set(asset.Tag.SECRET, stringToArray('demo_pwd'));
attr.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
attr.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('demo_label'));

// 可选: 应用卸载后保留
attr.set(asset.Tag.IS_PERSISTENT, true);
// 可选: 冲突时覆盖
attr.set(asset.Tag.CONFLICT_RESOLUTION, asset.ConflictResolution.OVERWRITE);

try {
  await asset.add(attr);
  console.info('Succeeded in adding Asset.');
} catch (error) {
  let err = error as BusinessError;
  console.error(`Failed to add Asset. Code is ${err.code}, message is ${err.message}`);
}
// 同步调用(API 12+): asset.addSync(attr);
```

### 步骤3: 查询关键资产

```typescript
// 查询单条明文(需解密,耗时较长)
let query: asset.AssetMap = new Map();
query.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);

try {
  let res: Array<asset.AssetMap> = await asset.query(query);
  if (res.length > 0) {
    let secret: Uint8Array = res[0].get(asset.Tag.SECRET) as Uint8Array;
    let secretStr: string = arrayToString(secret);
    console.info(`Secret: ${secretStr}`);
  }
} catch (error) {
  let err = error as BusinessError;
  console.error(`Failed to query Asset. Code is ${err.code}, message is ${err.message}`);
}

// 批量查询属性(无需解密,耗时短)
let batchQuery: asset.AssetMap = new Map();
batchQuery.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ATTRIBUTES);
batchQuery.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('demo_label'));
batchQuery.set(asset.Tag.RETURN_LIMIT, 10);
batchQuery.set(asset.Tag.RETURN_ORDERED_BY, asset.Tag.DATA_LABEL_NORMAL_1);
let batchRes: Array<asset.AssetMap> = await asset.query(batchQuery);
```

### 步骤4: 更新关键资产

```typescript
let query: asset.AssetMap = new Map();
query.set(asset.Tag.ALIAS, stringToArray('demo_alias'));

let attrsToUpdate: asset.AssetMap = new Map();
attrsToUpdate.set(asset.Tag.SECRET, stringToArray('demo_pwd_new'));
attrsToUpdate.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('demo_label_new'));

try {
  await asset.update(query, attrsToUpdate);
  console.info('Succeeded in updating Asset.');
} catch (error) {
  let err = error as BusinessError;
  if (err.code === 24000002) {
    console.error('Asset not found, please add asset first.');
  }
}
// 同步调用(API 12+): asset.updateSync(query, attrsToUpdate);
```

### 步骤5: 删除关键资产

```typescript
// 按别名删除单条
let query: asset.AssetMap = new Map();
query.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
try {
  await asset.remove(query);
  console.info('Succeeded in removing Asset.');
} catch (error) {
  let err = error as BusinessError;
  console.error(`Failed to remove Asset. Code is ${err.code}, message is ${err.message}`);
}

// 批量删除(不指定ALIAS,按条件删除)
let batchQuery: asset.AssetMap = new Map();
batchQuery.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
await asset.remove(batchQuery);
// 同步调用(API 12+): asset.removeSync(query);
```

### 步骤6: 批量新增关键资产(API 26+)

```typescript
let attributesArray: asset.AssetMap[] = [];

let attr1: asset.AssetMap = new Map();
attr1.set(asset.Tag.SECRET, stringToArray('demo_pwd1'));
attr1.set(asset.Tag.ALIAS, stringToArray('demo_alias1'));
attr1.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
attributesArray.push(attr1);

let attr2: asset.AssetMap = new Map();
attr2.set(asset.Tag.SECRET, stringToArray('demo_pwd2'));
attr2.set(asset.Tag.ALIAS, stringToArray('demo_alias2'));
attr2.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
attributesArray.push(attr2);

try {
  let result: asset.BatchResult = await asset.batchAdd(attributesArray);
  console.info(`Batch add completed. Failed count: ${result.failedCount}`);
  if (result.failedCount > 0) {
    for (let info of result.failedErrorInfos) {
      console.error(`Index ${info.index}: errCode ${info.errCode}, message ${info.message}`);
    }
  }
} catch (error) {
  let err = error as BusinessError;
  console.error(`Failed to batch add. Code is ${err.code}, message is ${err.message}`);
}
```

### 步骤7: 批量更新和批量删除(API 26+)

```typescript
// 批量更新
let srcAttrs: asset.AssetMap[] = [];
let srcAttr1: asset.AssetMap = new Map();
srcAttr1.set(asset.Tag.ALIAS, stringToArray('demo_alias1'));
srcAttrs.push(srcAttr1);

let destAttrs: asset.AssetMap[] = [];
let destAttr1: asset.AssetMap = new Map();
destAttr1.set(asset.Tag.SECRET, stringToArray('demo_pwd_new1'));
destAttrs.push(destAttr1);

let updateResult: asset.BatchResult = await asset.batchUpdate(srcAttrs, destAttrs);

// 批量删除
let assetsToRemove: asset.AssetMap[] = [];
let removeQuery1: asset.AssetMap = new Map();
removeQuery1.set(asset.Tag.ALIAS, stringToArray('demo_alias1'));
assetsToRemove.push(removeQuery1);
let removeQuery2: asset.AssetMap = new Map();
removeQuery2.set(asset.Tag.ALIAS, stringToArray('demo_alias2'));
assetsToRemove.push(removeQuery2);

await asset.batchRemove(assetsToRemove);
```

### 步骤8: 查询需要用户认证的关键资产

三步流程: preQuery获取挑战值 -> 用户认证 -> query查询明文 -> postQuery释放资源。

```typescript
import { userAuth } from '@kit.UserAuthenticationKit';

// step1: preQuery获取挑战值
let preQuery: asset.AssetMap = new Map();
preQuery.set(asset.Tag.ALIAS, stringToArray('user_auth_asset'));
let challenge: Uint8Array = await asset.preQuery(preQuery);

// step2: 用户认证(PIN码)
const authParam: userAuth.AuthParam = {
  challenge: challenge,
  authType: [userAuth.UserAuthType.PIN],
  authTrustLevel: userAuth.AuthTrustLevel.ATL1,
};
const widgetParam: userAuth.WidgetParam = { title: '请输入锁屏密码' };
let userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
// ...监听result事件,获取authToken

// step3: query查询明文(传入挑战值和授权令牌)
let query: asset.AssetMap = new Map();
query.set(asset.Tag.ALIAS, stringToArray('user_auth_asset'));
query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
query.set(asset.Tag.AUTH_CHALLENGE, challenge);
query.set(asset.Tag.AUTH_TOKEN, authToken);
let res: asset.AssetMap[] = await asset.query(query);

// step4: postQuery释放资源(必须调用)
let handle: asset.AssetMap = new Map();
handle.set(asset.Tag.AUTH_CHALLENGE, challenge);
await asset.postQuery(handle);
```

### 步骤9: 管理群组关键资产(API 18+)

前置: 在app.json5中配置assetAccessGroups:
```json
{
  "app": {
    "assetAccessGroups": ["demo_group_id"]
  }
}
```

```typescript
// 新增群组关键资产
let attr: asset.AssetMap = new Map();
attr.set(asset.Tag.SECRET, stringToArray('demo_pwd'));
attr.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
attr.set(asset.Tag.GROUP_ID, stringToArray('demo_group_id'));
await asset.add(attr);

// 查询群组关键资产明文
let query: asset.AssetMap = new Map();
query.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
query.set(asset.Tag.GROUP_ID, stringToArray('demo_group_id'));
let res: Array<asset.AssetMap> = await asset.query(query);

// 删除群组关键资产(不指定ALIAS可删除群组内所有资产)
let removeQuery: asset.AssetMap = new Map();
removeQuery.set(asset.Tag.GROUP_ID, stringToArray('demo_group_id'));
await asset.remove(removeQuery);
```

### 步骤10: 同步关键资产到可信设备

```typescript
// 新增支持同步的关键资产
let attr: asset.AssetMap = new Map();
attr.set(asset.Tag.SECRET, stringToArray('demo_pwd'));
attr.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
attr.set(asset.Tag.SYNC_TYPE, asset.SyncType.TRUSTED_DEVICE);
await asset.add(attr);

// 查询同步结果
let query: asset.AssetMap = new Map();
let syncResult: asset.SyncResult = await asset.querySyncResult(query);
console.info(`Sync result: resultCode=${syncResult.resultCode}, totalCount=${syncResult.totalCount}, failedCount=${syncResult.failedCount}`);
```

### 步骤11: 错误处理

```typescript
function handleAssetError(err: BusinessError): void {
  switch (err.code) {
    case 201:
      console.error('权限不足: 需申请ohos.permission.STORE_PERSISTENT_DATA权限');
      break;
    case 401:
      console.error('参数错误: 请检查参数类型和取值范围');
      break;
    case 24000001:
      console.error('服务不可用: 请稍后重试');
      break;
    case 24000002:
      console.error('资产不存在: 请先新增关键资产');
      break;
    case 24000003:
      console.error('资产已存在: 请使用OVERWRITE策略或更换别名');
      break;
    case 24000004:
      console.error('访问被拒绝: 请检查用户认证状态');
      break;
    case 24000005:
      console.error('锁屏状态不匹配: 请解锁设备或设置锁屏密码');
      break;
    case 24000006:
      console.error('内存不足: 请清理内存后重试');
      break;
    case 24000016:
      console.error('缓存超限: 请调用postQuery释放preQuery资源');
      break;
    default:
      console.error(`未知错误: Code ${err.code}, message ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 调用方无权限 | 申请ohos.permission.STORE_PERSISTENT_DATA权限 |
| 401 | 参数错误(必填参数缺失、类型错误、校验失败) | 检查参数类型、取值范围,确保SECRET和ALIAS已设置 |
| 24000001 | 关键资产服务不可用 | 稍后重试,检查系统服务状态 |
| 24000002 | 未找到关键资产 | 确认资产已存在,检查ALIAS是否正确,或先新增关键资产 |
| 24000003 | 关键资产已存在(别名重复) | 使用OVERWRITE策略或更换唯一别名 |
| 24000004 | 访问被拒绝 | 检查用户认证状态,传递匹配的挑战值与授权令牌 |
| 24000005 | 锁屏状态不匹配 | 设置锁屏密码或解锁设备后再访问 |
| 24000006 | 系统内存不足 | 关闭其他应用释放内存,或减少批量操作数量 |
| 24000007 | 关键资产损坏 | 恢复出厂设置 |
| 24000008 | 数据库操作失败 | 先调用add创建数据库,或稍后重试 |
| 24000009 | 算法库操作失败(加密/解密失败) | 查看错误信息,排查算法库异常 |
| 24000010 | 进程通信错误(IPC) | 稍后重试,检查IPC通信状态 |
| 24000011 | 包管理服务异常 | 检查应用包状态,稍后重试 |
| 24000012 | 账号系统服务异常 | 检查账号登录状态 |
| 24000013 | 访问控制服务异常 | 检查权限token状态 |
| 24000014 | 文件操作失败 | 重启设备,若仍未解决恢复出厂设置 |
| 24000015 | 获取系统时间失败 | 调整成正确的系统时间 |
| 24000016 | 缓存数量超限 | 调用postQuery释放preQuery资源 |
| 24000017 | 该子功能不支持 | 检查API版本,使用替代调用方式 |
| 24000018 | 参数校验失败(API 20+) | 根据错误信息调整API参数 |

## 编译和修复问题

### 依赖声明

所有Kit均为系统Kit,无需额外安装:
- @kit.AssetStoreKit (核心)
- @kit.ArkTS (util.TextEncoder/TextDecoder)
- @kit.BasicServicesKit (BusinessError)
- @kit.UserAuthenticationKit (用户认证查询时需要)

### 环境要求

- HarmonyOS API 11+ (add/query/update/remove异步接口)
- HarmonyOS API 12+ (addSync/querySync/updateSync/removeSync同步接口)
- HarmonyOS API 14+ (元服务支持)
- HarmonyOS API 18+ (群组管理GROUP_ID)
- HarmonyOS API 26+ (batchAdd/batchUpdate/batchRemove批量接口)
- DevEco Studio 3.1+
- 系统能力: SystemCapability.Security.Asset

### 常见编译问题

**问题1: 导入模块失败**
```
Error: Cannot find module '@kit.AssetStoreKit'
```
解决方法: 确保项目targetSDKVersion >= 11,在build-profile.json5中配置正确的API版本。

**问题2: 类型错误**
```
Error: Type 'string' is not assignable to type 'Uint8Array'
```
解决方法: 使用util.TextEncoder将字符串转换为Uint8Array。

**问题3: batchAdd/batchUpdate/batchRemove接口未定义**
```
Error: Property 'batchAdd' does not exist on type 'asset'
```
解决方法: 确保API version >= 26,更新SDK到最新版本。

**问题4: 权限缺失**
```
Error: Permission denied (code: 201)
```
解决方法: 在module.json5中声明ohos.permission.STORE_PERSISTENT_DATA权限(仅设置IS_PERSISTENT时需要):
```json
{
  "requestPermissions": [
    { "name": "ohos.permission.STORE_PERSISTENT_DATA" }
  ]
}
```

## 常见问题与解决方法

### Q1: 如何选择ACCESSIBILITY访问控制策略?

- DEVICE_POWERED_ON: 开机即可访问,安全性最低,适合无需保护的数据
- DEVICE_FIRST_UNLOCKED: 首次解锁后可访问(默认值),适合大多数场景
- DEVICE_UNLOCKED: 仅解锁状态可访问,安全性最高,适合敏感数据
- 注意: 未设置锁屏密码时,DEVICE_FIRST_UNLOCKED和DEVICE_UNLOCKED等同于DEVICE_POWERED_ON

### Q2: DATA_LABEL_CRITICAL和DATA_LABEL_NORMAL有什么区别?

- DATA_LABEL_CRITICAL: 有完整性保护,写入后不可更新,适合重要附属信息
- DATA_LABEL_NORMAL: 无完整性保护,可更新,适合普通附属信息
- DATA_LABEL_NORMAL_LOCAL: 仅本地使用,不会同步(API 12+)
- 注意: 三种属性都不会加密,禁止存储敏感个人数据

### Q3: 如何处理资产已存在的错误(24000003)?

- 方案1: 更换唯一别名
- 方案2: 设置CONFLICT_RESOLUTION为OVERWRITE覆盖旧资产
- 方案3: 先删除旧资产再新增新资产

### Q4: 查询需要用户认证的关键资产的完整流程是什么?

1. 调用asset.preQuery获取挑战值(challenge,32字节)
2. 传入挑战值,通过userAuth.getUserAuthInstance拉起用户认证(PIN/人脸/指纹)
3. 用户认证通过后,传入挑战值和授权令牌(authToken),调用asset.query查询明文
4. 查询完成后(无论成功或失败),调用asset.postQuery释放资源
- 注意: preQuery成功后必须调用postQuery,否则触发24000016缓存超限错误

### Q5: 批量操作有什么限制?

- 批量操作(batchAdd/batchUpdate/batchRemove)从API 26开始支持
- 单次最多100条资产,超过需分批处理(建议每批50-80条)
- 批量新增的关键资产必须具有相同的GROUP_ID和REQUIRE_ATTR_ENCRYPTED属性
- batchAdd/batchUpdate返回BatchResult对象,包含failedCount和failedErrorInfos
- batchRemove为原子操作,要么全部成功要么全部失败

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success | failed | partial_failure",
  "operation": "add | query | update | remove | batchAdd | batchUpdate | batchRemove | queryAuth | groupManage | sync",
  "alias": "关键资产别名",
  "secretLength": 8,
  "accessibility": "DEVICE_FIRST_UNLOCKED",
  "hasCustomLabel": true,
  "apiUsed": ["asset.add", "asset.AssetMap", "asset.Tag.SECRET", "asset.Tag.ALIAS"],
  "batchResult": {
    "totalAssets": 2,
    "successCount": 2,
    "failedCount": 0,
    "failedErrorInfos": []
  },
  "timestamp": "2024-01-01T10:00:00Z",
  "apiVersion": "11+"
}
```

## 参考文档

- [API参考说明 - @ohos.security.asset](references/api-reference.md) - 完整API参考,覆盖所有接口
- [新增关键资产开发指南](references/asset-js-add-guide.md) - 新增操作属性表和代码示例
- [关键资产存储服务错误码](references/errorcode-asset.md) - 完整错误码说明
- [查询需要用户认证的关键资产指南](references/asset-js-query-auth-guide.md) - preQuery/query/postQuery三步流程
- [管理群组关键资产指南](references/asset-js-group-access-control-guide.md) - 群组管理属性和代码示例
- [批量新增关键资产指南](references/asset-js-batch-add-guide.md) - batchAdd接口属性表和约束

## 完整示例代码

- [新增关键资产完整示例](assets/example_add_complete.ets) - 新增关键资产的完整业务示例
- [异步查询关键资产示例](assets/query_asset_async.ets) - 异步查询关键资产明文和属性
- [查询需要用户认证的关键资产示例](assets/query_user_auth_asset.ets) - preQuery-query-postQuery完整流程
- [同步关键资产完整示例](assets/example_full_sync.ets) - 新增同步资产和查询同步结果
- [群组关键资产管理示例](assets/group_asset_management.ets) - 群组资产的增删改查完整示例
- [批量更新关键资产示例](assets/batch_update_asset.ets) - batchUpdate接口使用示例
- [批量删除关键资产示例](assets/batch_remove_example.ets) - batchRemove接口使用示例
- [异步删除关键资产示例](assets/remove_asset_async.ets) - 异步删除单条和批量删除示例
