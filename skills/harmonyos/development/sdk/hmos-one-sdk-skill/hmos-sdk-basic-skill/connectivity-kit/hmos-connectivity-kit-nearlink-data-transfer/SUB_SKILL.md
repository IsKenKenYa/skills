---
name: hmos-connectivity-kit-nearlink-data-transfer
description: 实现星闪设备间数据传输，支持端口注册、连接建立、数据读写，同一设备可同时承担收发角色，需设备间已建立逻辑链路，适用于设备间数据通信场景
---

# 使用星闪传输数据技能

## 功能描述

本技能提供星闪数传相关的端口通道建立和数据传输等功能。基于NearLink技术实现设备间的数据传输，支持端口注册、建立连接、读写数据等能力。同一设备可以同时承担数据发送端和接收端的角色，数据传输通道不保证链路加密，如需加密数传需先进行配对流程。

**起始版本**：5.1.0(18)

**系统能力**：SystemCapability.Communication.NearLink.Core

## 使用场景

### 触发词
- "使用星闪传输数据"
- "星闪数据传输"
- "星闪数传"
- "NearLink数据传输"
- "星闪端口注册"
- "星闪建立连接"

### 能做
- 注册和销毁星闪端口通道
- 建立与远端设备的端口连接
- 通过星闪端口通道发送数据
- 接收远端设备发送的数据
- 订阅端口通道连接状态变更事件
- 订阅端口通道数据接收事件
- 获取端口通道连接状态
- 配对加密（可选，用于加密数据传输）
- 查询链路加密状态

### 绝不做
- 不处理非星闪协议的设备通信
- 不替代星闪扫描和发现功能
- 不处理未建立逻辑链路的设备通信
- 不处理超出MTU限制的大数据传输（需分片）
- 不处理无权限场景下的数据传输

### 补充
- 数据传输前需确保星闪设备间已建立逻辑链路
- 数据传输通道不保证链路加密，如需加密需先配对
- 发送端和接收端需使用相同的UUID注册端口
- MTU范围：0-65535字节，默认512字节
- 需申请ohos.permission.ACCESS_NEARLINK权限

## 调用规范和规则

### 输入约束
- **UUID格式**：16字节星闪服务UUID或2字节标准服务UUID，格式示例：FFFFFFFF-FC70-11EA-B720-000078951234
- **设备地址格式**：格式参考："11:22:33:AA:BB:FF"
- **MTU范围**：[0, 65535]，默认512字节
- **数据包大小**：不超过协商后的MTU值
- **UUID唯一性**：同一UUID不能重复注册，需先销毁再注册

### 执行约束
- **前提条件**：星闪设备间必须已建立逻辑链路
- **权限要求**：必须申请ohos.permission.ACCESS_NEARLINK权限
- **星闪开关**：星闪功能必须开启（设置 > 多设备协同 > 星闪）
- **端口注册顺序**：发送端和接收端均需注册端口，且UUID相同
- **事件订阅**：连接和数据接收事件需在连接前订阅

### 内容约束
- **禁止操作**：禁止未建立连接直接发送数据
- **禁止重复注册**：禁止重复注册同一UUID的端口
- **禁止超限端口**：端口注册数量不能超上限
- **禁止拥塞发送**：禁止在数据拥塞时继续高频发送

### 降级约束
- **连接失败**：提示用户检查设备是否在范围内、星闪是否开启
- **权限不足**：提示用户申请ohos.permission.ACCESS_NEARLINK权限
- **UUID已注册**：调用destroyPort销毁后重新注册
- **数据拥塞**：降低发送频率，等待拥塞解除
- **设备未配对**：如需加密传输，先调用startPairing配对

## 调用流程和步骤

### 步骤1：导入模块和权限准备

**前置校验**：
1. 确认已申请ohos.permission.ACCESS_NEARLINK权限
2. 确认星闪功能已开启
3. 确认设备间已建立逻辑链路

**导入模块**：
```typescript
import { dataTransfer, remoteDevice, constant } from '@kit.NearLinkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { abilityAccessCtrl, bundleManager, common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';
```

**运行时权限校验与申请**（ACCESS_NEARLINK 为用户授权类权限，普通应用必须在运行时主动申请）：
```typescript
// 检查权限是否已授予（checkAccessToken 返回 Promise<GrantStatus>，必须 await）
async function checkPermission(): Promise<boolean> {
  try {
    const atManager = abilityAccessCtrl.createAtManager();
    const bundleInfo = await bundleManager.getBundleInfoForSelf(
      bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
    const tokenId = bundleInfo.appInfo.accessTokenId;
    const status = await atManager.checkAccessToken(tokenId, 'ohos.permission.ACCESS_NEARLINK');
    return status === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
  } catch (err) {
    return false;
  }
}

// 弹窗向用户申请权限（需在 UIAbility/UI 组件中调用）
async function requestPermission(context: common.UIAbilityContext): Promise<boolean> {
  const atManager = abilityAccessCtrl.createAtManager();
  const result = await atManager.requestPermissionsFromUser(
    context, ['ohos.permission.ACCESS_NEARLINK']);
  return result.authResults[0] === 0;
}
```

### 步骤2：配对加密（可选）

如需加密数传，需先进行配对流程。该步骤执行后，将依据本端与远端设备的输入输出能力标识弹出不同类型的弹窗（免输入配对弹窗、数字比较弹窗与通行码鉴权弹窗）。

**示例代码**：
```typescript
let addr: string = '00:11:22:33:AA:FF'; // 扫描获取到的远端设备地址
let device: remoteDevice.RemoteDevice;

try {
  // 创建远端设备实例
  device = remoteDevice.createRemoteDevice(addr);
  
  // 发起配对
  device.startPairing().then(() => {
    console.info('start pairing success');
    
    // 查询配对状态
    let pairingState: remoteDevice.PairingState = device.getPairingState();
    console.info('pairing state: ' + pairingState);
  }).catch((err: BusinessError) => {
    console.error('startPairing failed, errCode: ' + err.code + ', errMessage: ' + err.message);
  });
} catch (err) {
  console.error('createRemoteDevice failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

**查询链路加密状态**：
```typescript
try {
  let acbState: remoteDevice.AcbState = device.getAcbState();
  console.info('ACB state: ' + acbState);
  
  // ENCRYPTED状态表示链路已加密（AcbState 枚举成员：DISCONNECTED=0、CONNECTED=1、ENCRYPTED=2）
  if (acbState === constant.AcbState.ENCRYPTED) {
    console.info('Link is encrypted, ready for secure data transfer');
  }
} catch (err) {
  console.error('getAcbState failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

### 步骤3：注册端口通道

发送端和接收端均需注册端口，并需保证发送端和接收端UUID相同。

**示例代码**：
```typescript
let serviceUuid: string = 'FFFFFFFF-FC70-11EA-B720-000078951234'; // 星闪服务UUID

try {
  // 注册端口通道
  dataTransfer.createPort(serviceUuid);
  console.info('create port success, UUID: ' + serviceUuid);
} catch (err) {
  let error = err as BusinessError;
  console.error('createPort failed, errCode: ' + error.code + ', errMessage: ' + error.message);
  
  // 错误处理
  if (error.code === 1009700020) {
    console.error('UUID already registered, need to destroy first');
    // 销毁已注册的端口
    dataTransfer.destroyPort(serviceUuid);
    // 重新注册
    dataTransfer.createPort(serviceUuid);
  }
}
```

### 步骤4：订阅端口通道连接状态变更事件

在建立连接前订阅连接状态变更事件，以便监听连接成功或失败。

**示例代码**：
```typescript
let onConnectionStateChanged: (data: dataTransfer.ConnectionResult) => void = 
  (data: dataTransfer.ConnectionResult) => {
  console.info('Connection state changed, data: ' + JSON.stringify(data));
  
  // 处理连接结果（注意：枚举值需通过 constant.ConnectionState 访问，
  // 成员名为 STATE_CONNECTED / STATE_DISCONNECTED，不是 CONNECTED / DISCONNECTED）
  if (data.state === constant.ConnectionState.STATE_CONNECTED) {
    console.info('Connected successfully to device: ' + data.address);
    console.info('Negotiated MTU: ' + data.mtu + ' bytes');
  } else if (data.state === constant.ConnectionState.STATE_DISCONNECTED) {
    console.info('Disconnected from device: ' + data.address);
  }
};

try {
  dataTransfer.on('connectionStateChanged', onConnectionStateChanged);
  console.info('Subscribe connectionStateChanged event success');
} catch (err) {
  console.error('Subscribe connectionStateChanged failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

### 步骤5：订阅端口通道数据接收事件

订阅数据接收事件，以便接收远端设备发送的数据。

**示例代码**：
```typescript
let onReadData: (data: dataTransfer.DataParams) => void = 
  (data: dataTransfer.DataParams) => {
  console.info('Received data from device: ' + data.address);
  console.info('Service UUID: ' + data.uuid);
  
  // 处理接收到的数据
  let receivedData = new Uint8Array(data.data);
  console.info('Data length: ' + receivedData.length + ' bytes');
  console.info('Data content: ' + Array.from(receivedData).join(','));
};

try {
  dataTransfer.on('readData', onReadData);
  console.info('Subscribe readData event success');
} catch (err) {
  console.error('Subscribe readData failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

### 步骤6：连接远端设备，建立端口通道

构造连接参数，连接远端设备建立端口通道。UUID需与步骤3中注册的UUID相同。

**示例代码**：
```typescript
// 构造端口通道建立参数
let connectionParams: dataTransfer.ConnectionParams = {
  address: addr, // 扫描获取到的远端设备地址
  uuid: serviceUuid, // 星闪服务UUID，需与注册端口时UUID相同
  mtu: 1024 // 期望发送数据包的字节大小（可选），范围[0, 65535]，默认512
};

try {
  dataTransfer.connect(connectionParams).then(() => {
    console.info('connect success, address: ' + addr);
    
    // 查询连接状态
    let stateParams: dataTransfer.ConnectionStateParams = {
      address: addr,
      uuid: serviceUuid
    };
    let state: dataTransfer.ConnectionState = dataTransfer.getConnectionState(stateParams);
    console.info('Connection state: ' + state);
  }).catch((err: BusinessError) => {
    console.error('connect failed, errCode: ' + err.code + ', errMessage: ' + err.message);
  });
} catch (err) {
  console.error('connect exception, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

### 步骤7：发送数据到远端设备

构造发送数据参数，通过设备地址和UUID向远端设备发送数据。UUID需与注册端口时UUID相同。

**示例代码**：
```typescript
// 构造发送数据
let transferValueBuffer: Uint8Array = new Uint8Array(4);
transferValueBuffer[0] = 1;
transferValueBuffer[1] = 2;
transferValueBuffer[2] = 3;
transferValueBuffer[3] = 4;

// 构造发送数据参数
let dataParams: dataTransfer.DataParams = {
  address: addr, // 星闪远端设备地址
  uuid: serviceUuid, // 星闪服务UUID，需与注册端口时UUID相同
  data: transferValueBuffer.buffer // 星闪设备间传输的数据
};

try {
  dataTransfer.writeData(dataParams).then(() => {
    console.info('writeData success, sent ' + transferValueBuffer.length + ' bytes');
  }).catch((err: BusinessError) => {
    console.error('writeData failed, errCode: ' + err.code + ', errMessage: ' + err.message);
    
    // 错误处理
    if (err.code === 1009700023) {
      console.error('Data write congested, need to slow down');
      // 降低发送频率，等待拥塞解除
    }
  });
} catch (err) {
  console.error('writeData exception, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

### 步骤8：断开连接和清理资源

数据传输完成后，断开连接并销毁端口通道。

**示例代码**：
```typescript
// 断开连接
try {
  let disconnectParams: dataTransfer.ConnectionParams = {
    address: addr,
    uuid: serviceUuid
  };
  
  dataTransfer.disconnect(disconnectParams).then(() => {
    console.info('disconnect success');
  }).catch((err: BusinessError) => {
    console.error('disconnect failed, errCode: ' + err.code + ', errMessage: ' + err.message);
  });
} catch (err) {
  console.error('disconnect exception, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}

// 取消订阅事件
try {
  dataTransfer.off('connectionStateChanged');
  dataTransfer.off('readData');
  console.info('Unsubscribe events success');
} catch (err) {
  console.error('Unsubscribe events failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}

// 销毁端口通道
try {
  dataTransfer.destroyPort(serviceUuid);
  console.info('destroy port success');
} catch (err) {
  console.error('destroyPort failed, errCode: ' + (err as BusinessError).code + ', errMessage: ' + (err as BusinessError).message);
}
```

## 错误码说明

| 错误码 | 错误信息 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 201 | Permission denied | 权限不足 | 申请ohos.permission.ACCESS_NEARLINK权限 |
| 401 | Invalid parameter | 参数错误 | 检查UUID格式、设备地址格式、参数类型是否正确 |
| 801 | Capability not supported | 能力不支持 | 检查设备是否支持星闪功能 |
| 1009700003 | NearLink is off | 星闪未开启 | 在设置中开启星闪功能：设置 > 多设备协同 > 星闪 |
| 1009700020 | The UUID is already registered | UUID已注册 | 先调用destroyPort销毁端口，再重新注册 |
| 1009700021 | Port is exceeds the upper limit | 端口数量超限 | 销毁其他已注册端口，释放端口资源 |
| 1009700022 | The UUID is not registered | UUID未注册 | 先调用createPort注册端口 |
| 1009700023 | Write data congest | 数据写入拥塞 | 降低发送频率，等待拥塞解除 |
| 1009700099 | Operation failed | 操作失败 | 重试操作或在线提单反馈问题 |

## 编译和修复问题

### 依赖声明
`@kit.NearLinkKit`、`@kit.BasicServicesKit`、`@kit.AbilityKit`、`@kit.ArkTS` 均为系统 Kit，**不要**写入 `oh-package.json5` 的 `dependencies`，直接 `import` 即可；否则 `ohpm install` 会失败（找不到包）。`oh-package.json5` 仅需保留业务自身依赖：
```json
{
  "name": "entry",
  "version": "1.0.0",
  "description": "Please describe the basic information.",
  "main": "",
  "author": "",
  "license": "",
  "dependencies": {}
}
```

### 环境要求
- **HarmonyOS版本**：5.1.0(18)及以上
- **系统能力**：SystemCapability.Communication.NearLink.Core
- **权限配置**：在module.json5中配置ohos.permission.ACCESS_NEARLINK权限
- **星闪开关**：设备需开启星闪功能

### module.json5权限配置示例
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_NEARLINK",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["MainAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.NearLinkKit'
```
**解决方法**：
- 确认HarmonyOS版本≥5.1.0(18)
- 更新DevEco Studio和SDK版本
- 检查项目配置和依赖声明

**问题2：权限未配置**
```
Permission denied: ohos.permission.ACCESS_NEARLINK
```
**解决方法**：
- 在module.json5中添加权限配置
- 确认权限申请理由和使用场景

**问题3：API不存在**
```
Property 'createPort' does not exist on type 'dataTransfer'
```
**解决方法**：
- 确认HarmonyOS版本≥5.1.0(18)
- 确认导入模块正确：`import { dataTransfer } from '@kit.NearLinkKit'`

**问题4：运行时星闪未开启**
```
NearLink is off (1009700003)
```
**解决方法**：
- 在设备设置中开启星闪：设置 > 多设备协同 > 星闪
- 不同设备路径可能略有不同

### ArkTS 编译约束（实测 HarmonyOS 6.1.1 / API 24）

以下约束在 `CompileArkTS` 阶段会直接报错，开发时务必遵守：

**约束1：ConnectionState / AcbState 枚举成员名**
```
ERROR: 10505001 ArkTS Compiler Error
Property 'CONNECTED' does not exist on type 'typeof ConnectionState'.
```
- `dataTransfer.ConnectionState` 与 `remoteDevice.AcbState` 在 SDK 中都是 `type ... = constant.xxx` 的**类型别名**，不是枚举命名空间，无法通过它们访问枚举成员。
- 必须先 `import { constant } from '@kit.NearLinkKit'`，再用 `constant.ConnectionState.STATE_CONNECTED` / `constant.ConnectionState.STATE_DISCONNECTED` / `constant.AcbState.ENCRYPTED` 访问。
- 枚举成员名带 `STATE_` 前缀（`STATE_CONNECTING=0`、`STATE_CONNECTED=1`、`STATE_DISCONNECTING=2`、`STATE_DISCONNECTED=3`），**不是** `CONNECTED`/`DISCONNECTED`。`AcbState` 成员名则不带前缀（`DISCONNECTED=0`、`CONNECTED=1`、`ENCRYPTED=2`）。

**约束2：禁止 throw 接口类型对象（arkts-limited-throw）**
```
ERROR: 10605087 ArkTS Compiler Error
"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
- `BusinessError` 是接口类型，`const error = err as BusinessError; throw error;` 会被拒绝。ArkTS 只允许抛出 `Error` 及其子类（class）的实例。
- 正确做法：在 catch 中处理错误后**不要 re-throw BusinessError**；如需把错误传递给调用方，推荐让方法返回 `Promise<boolean>` 并通过 `getLastError(): BusinessError | null` 暴露最近一次错误；或抛出 `new Error(...)` 的自定义子类。

**约束3：checkAccessToken 返回 Promise**
```
ERROR: 10505001 ArkTS Compiler Error
This comparison appears to be unintentional because the types 'Promise<GrantStatus>' and 'GrantStatus.PERMISSION_GRANTED' have no overlap.
```
- `atManager.checkAccessToken(tokenId, permission)` 在 API 24 返回 `Promise<GrantStatus>`，必须 `await`，不能当同步返回值比较。

**约束4：废弃 API 警告（arkts-no-deprecated）**
- `getContext(this)` 已废弃 → 改用 `this.getUIContext().getHostContext() as common.UIAbilityContext`
- 模块级 `promptAction.showToast(...)` 已废弃 → 改用 `this.getUIContext().getPromptAction().showToast(...)`
- 调用可能抛异常的函数（如 `showToast`、`requestPermissionsFromUser`）需用 `try-catch` 包裹，否则触发 `addTryCatch` 警告。

**约束5：oh-package.json5 不要声明系统 Kit**
- `@kit.NearLinkKit`、`@kit.BasicServicesKit`、`@kit.ArkTS`、`@kit.AbilityKit` 均为系统 Kit，通过 `import` 直接引入即可，写入 `dependencies` 会导致 `ohpm install` 失败。

**约束6：TextEncoder 不要用全局对象**
- ArkTS 下不存在全局 `TextEncoder`，需 `import { util } from '@kit.ArkTS'` 后使用 `new util.TextEncoder()` 的 `encodeInto(text)`。

## 常见问题与解决方法

### Q1：如何确保数据传输安全？
**原因**：数据传输通道不保证链路加密
**解决方法**：
1. 调用startPairing发起配对流程
2. 通过getAcbState查询链路状态
3. 确认AcbState为ENCRYPTED后再传输数据

### Q2：UUID已注册错误如何处理？
**原因**：重复调用createPort注册同一UUID
**解决方法**：
- 先调用destroyPort销毁已注册的端口
- 然后重新调用createPort注册
- 避免重复注册同一UUID

### Q3：数据发送拥塞如何处理？
**原因**：协议层或芯片处理数据拥塞
**解决方法**：
- 降低数据发送频率
- 增加发送间隔时间
- 监听拥塞解除后继续发送
- 避免高频连续发送大数据

### Q4：连接失败如何排查？
**原因**：设备未在范围内、星闪未开启、逻辑链路未建立等
**解决方法**：
1. 检查设备是否在星闪通信范围内
2. 确认双方设备星闪功能已开启
3. 确认设备间已建立逻辑链路
4. 检查UUID是否匹配
5. 检查权限是否已申请

### Q5：如何选择合适的MTU值？
**原因**：MTU影响数据传输效率和成功率
**解决方法**：
- 默认MTU为512字节，适合大多数场景
- 可根据实际数据大小设置MTU（范围0-65535）
- 注意协商后的MTU可能小于期望值
- 数据包大小不能超过协商后的MTU

### Q6：端口数量超限如何处理？
**原因**：数传业务通道分配达到上限
**解决方法**：
- 调用destroyPort销毁其他已注册端口
- 合理规划端口使用，及时销毁不再使用的端口
- 避免同时注册过多端口

### Q7：设备未配对能否传输数据？
**原因**：数据传输不强制要求配对，但未配对不加密
**解决方法**：
- 可以传输数据，但数据不加密
- 如需加密传输，必须先配对
- 配对后链路状态为ENCRYPTED

### Q8：如何接收大数据？
**原因**：单个数据包不超过MTU，大数据需分片
**解决方法**：
- 在readData回调中累积接收数据片段
- 自定义协议标识数据包序号和总大小
- 接收完成后组装完整数据

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "星闪数据传输",
  "deviceAddress": "设备地址",
  "serviceUuid": "星闪服务UUID",
  "connectionState": "连接状态（CONNECTED/DISCONNECTED）",
  "mtu": "协商后的MTU值",
  "dataSent": "发送数据大小（字节）",
  "dataReceived": "接收数据大小（字节）",
  "encryptionState": "加密状态（ENCRYPTED/UNENCRYPTED）",
  "apiUsed": [
    "dataTransfer.createPort",
    "dataTransfer.connect",
    "dataTransfer.writeData",
    "dataTransfer.on('connectionStateChanged')",
    "dataTransfer.on('readData')",
    "dataTransfer.disconnect",
    "dataTransfer.destroyPort",
    "remoteDevice.createRemoteDevice",
    "remoteDevice.startPairing",
    "remoteDevice.getAcbState"
  ]
}
```

## 参考文档

- [API开发指南 - 使用星闪传输数据](references/nearlink-start-data-transfer.md)
- [API参考 - dataTransfer（星闪数传能力）](references/nearlink-data-transfer-api.md)
- [API参考 - remoteDevice（对端设备的连接能力）](references/nearlink-remote_device.md)
- [API参考 - ArkTS API错误码](references/nearlink-error-code.md)

## 完整示例代码

- [ArkTS完整示例](assets/nearlink-data-transfer-example.ets)（已适配 ArkTS 编译约束：`constant.ConnectionState.STATE_CONNECTED` / `STATE_DISCONNECTED`、`constant.AcbState.ENCRYPTED`；不 `throw` BusinessError，改用返回 `Promise<boolean>` + `getLastError()`；UI 使用 `this.getUIContext().getPromptAction()` 非废弃 API） - 包含配对、端口注册、连接、数据发送接收、断开连接全流程
- [配置文件示例](assets/module.json5) - module.json5权限配置示例
