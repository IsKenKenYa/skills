---
name: hmos-ipc-kit-js-apis-inner-application-uiabilitycontext
description: 实现跨进程通信（IPC/RPC），包括同设备IPC和跨设备RPC，支持连接服务、获取代理、发送消息、死亡监听、断开连接，适用于系统服务通信和跨设备协同场景
---

# IPC与RPC通信开发技能

## 功能描述

本技能提供跨进程通信能力，包括设备内的进程间通信（IPC）和设备间的进程间通信（RPC）。IPC基于Binder驱动，RPC基于软总线驱动。通过连接ServiceExtensionAbility或AppServiceExtensionAbility，获取代理对象（Proxy），实现客户端与服务端的消息传递、死亡监听等功能。

**核心功能**：
- 连接服务：通过Ability Kit连接ServiceExtensionAbility/AppServiceExtensionAbility
- 获取代理：获取IRemoteObject代理对象进行通信
- 消息传递：使用MessageSequence读写数据，通过sendMessageRequest发送消息
- 死亡监听：注册/移除死亡监听，感知服务端状态
- 断开连接：主动断开与服务端的连接

**通信模式**：
- IPC（同设备）：客户端与服务端在同一设备，基于Binder驱动
- RPC（跨设备）：客户端与服务端在不同设备，基于软总线驱动，需获取设备ID和权限

## 使用场景

### 触发词
- "IPC通信"、"进程间通信"
- "RPC通信"、"跨设备通信"
- "连接ServiceExtensionAbility"
- "跨进程发送消息"
- "代理对象通信"
- "死亡监听"

### 能做
- 实现客户端与系统ServiceExtensionAbility的IPC通信（三方应用场景）
- 实现客户端与AppServiceExtensionAbility的RPC通信（API version 20+，2in1设备）
- 实现跨设备RPC通信，包括获取设备ID、权限申请、代理通信
- 发送和接收消息，支持字符串、Parcelable、ArrayBuffer等数据类型
- 注册死亡监听，感知服务端对象析构
- 断开连接，清理代理对象和监听

### 绝不做
- 不支持三方应用直接实现跨进程通信（仅可通过系统ServiceExtensionAbility）
- 不支持低于API version 20的AppServiceExtensionAbility
- 不支持非2in1设备的AppServiceExtensionAbility
- 不支持未授权的跨设备通信（必须申请ohos.permission.DISTRIBUTED_DATASYNC权限）
- 不支持MessageSequence数据写入顺序与读取顺序不一致

### 补充
- 完整IPC/RPC通信需要系统ServiceExtensionAbility实现，本技能仅提供客户端示例
- 三方应用之间可通过动态订阅公共事件进行进程间通信（备选方案）
- MessageSequence对象不再使用时，必须调用reclaim()释放资源
- 死亡监听必须在断开连接前移除，否则可能导致资源泄漏

## 调用规范和规则

### 输入约束
- Want参数：必须包含bundleName和abilityName，RPC场景需包含deviceId
- MessageSequence数据：写入顺序必须与读取顺序严格一致，字符串长度<40960字节
- 代理对象：必须确保proxy对象有效（非undefined）
- 连接ID：disconnectServiceExtensionAbility必须使用connectServiceExtensionAbility返回的connectionId
- 设备ID：RPC场景必须通过distributedDeviceManager获取有效的networkId

### 执行约束
- API调用频次：建议间隔至少0.1秒，避免频繁连接/断开
- 最大耗时：sendMessageRequest建议设置timeout（默认无限制）
- 最大迭代次数：建议重试不超过3次
- 主线程限制：connectServiceExtensionAbility和disconnectServiceExtensionAbility仅支持在主线程调用
- 资源释放：MessageSequence对象使用完毕必须调用reclaim()

### 内容约束
- 禁止生成：不生成ServiceExtensionAbility实现代码（仅客户端）
- 禁止高危函数：禁止使用eval、exec、同步阻塞API
- 禁止操作：禁止在非主线程调用连接/断开API，禁止proxy未校验直接使用
- 错误处理：所有API调用必须包含try-catch异常捕获
- 降级处理：必须提供连接失败、发送失败的降级方案

### 降级约束
- 网络失败：RPC场景网络异常时，提示用户检查设备连接状态
- 权限不足：权限申请失败时，提示用户手动授权或使用IPC方案
- 设备离线：目标设备离线时，建议使用本地IPC或等待设备上线
- 代理失效：proxy对象失效时，重新连接或提示服务不可用
- 发送失败：sendMessageRequest失败时，记录错误日志并提供重试机制

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 校验UIAbilityContext是否有效：`this.getUIContext().getHostContext()`
2. IPC场景：确认目标ServiceExtensionAbility的bundleName和abilityName
3. RPC场景：确认已组网设备，申请ohos.permission.DISTRIBUTED_DATASYNC权限
4. 校验导入模块：@kit.IPCKit、@kit.AbilityKit、@kit.DistributedServiceKit（RPC）

**参数准备**：
```typescript
// IPC场景参数
import { Want, common } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';

let want: Want = {
  bundleName: 'com.example.ipc_stub',      // 服务端包名
  abilityName: 'ServiceAbility',           // 服务端Ability名
};

// RPC场景参数（额外）
import { distributedDeviceManager } from '@kit.DistributedServiceKit';

let deviceId: string | undefined;          // 目标设备NetworkId
// 通过distributedDeviceManager获取deviceId
```

### 步骤2：连接服务

**IPC连接示例**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { Want, common } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { JSON } from '@kit.ArkTS';

let proxy: rpc.IRemoteObject | undefined;
let connectId: number | undefined;

// 定义死亡监听
class MyDeathRecipient implements rpc.DeathRecipient {
  onRemoteDied() {
    hilog.info(0x0000, 'testTag', 'server is dead');
  }
}
let deathRecipient = new MyDeathRecipient();

// 连接服务
function connectAbility(context: common.UIAbilityContext) {
  hilog.info(0x00000, 'testTag', 'begin to connect Ability');
  
  let want: Want = {
    bundleName: 'com.example.ipc_stub',
    abilityName: 'ServiceAbility',
  };
  
  let connect: common.ConnectOptions = {
    onConnect: (elementName, remoteProxy) => {
      hilog.info(0x00000, 'testTag', 'onConnect. elementName is :' + JSON.stringify(elementName));
      proxy = remoteProxy;
      
      // 客户端注册死亡监听
      try {
        proxy.registerDeathRecipient(deathRecipient, 0);
        hilog.info(0x00000, 'testTag', 'registerDeathRecipient success');
      } catch (err) {
        let code = (err as BusinessError).code;
        let message = (err as BusinessError).message;
        hilog.error(0x0000, 'testTag', 'register failed, code is ' + code + ', message is ' + message);
      }
    },
    onDisconnect: (elementName) => {
      hilog.info(0x0000, 'testTag', 'onDisconnect. elementName is ' + JSON.stringify(elementName));
      // 移除死亡监听
      try {
        proxy?.unregisterDeathRecipient(deathRecipient, 0);
        hilog.info(0x00000, 'testTag', 'unregisterDeathRecipient success');
      } catch (err) {
        let code = (err as BusinessError).code;
        let message = (err as BusinessError).message;
        hilog.error(0x0000, 'testTag', 'unregister failed, code is ' + code + ', message is ' + message);
      }
      proxy = undefined;
    },
    onFailed: (code: number) => {
      hilog.info(0x0000, 'testTag', 'onFailed. code is ' + code);
      // 降级处理：提示连接失败
    },
  };
  
  try {
    connectId = context.connectServiceExtensionAbility(want, connect);
    hilog.info(0x00000, 'testTag', 'connect Ability end');
  } catch (err) {
    let code = (err as BusinessError).code;
    let message = (err as BusinessError).message;
    hilog.error(0x0000, 'testTag', 'connectAbility failed, code is ' + code + ', message is ' + message);
  }
}
```

**RPC连接示例（额外步骤）**：
```typescript
import { abilityAccessCtrl, PermissionRequestResult, common, Want } from '@kit.AbilityKit';
import { distributedDeviceManager } from '@kit.DistributedServiceKit';

// 获取权限
function getPermission(context: common.UIAbilityContext) {
  try {
    let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
    atManager.requestPermissionsFromUser(context, ['ohos.permission.DISTRIBUTED_DATASYNC'],
      (err: BusinessError, data: PermissionRequestResult) => {
        if (err) {
          hilog.error(0x0000, 'testTag', 'requestPermissions failed, code is ' + err.code);
        } else {
          hilog.info(0x0000, 'testTag', 'requestPermissions success');
        }
      });
  } catch (err) {
    let code = (err as BusinessError).code;
    hilog.error(0x0000, 'testTag', 'getPermission failed, code is ' + code);
  }
}

// 获取设备ID
function getDeviceId() {
  try {
    let dmInstance = distributedDeviceManager.createDeviceManager('com.example.rpc_client');
    let deviceList = dmInstance.getAvailableDeviceListSync();
    if (deviceList.length !== 0) {
      deviceId = deviceList[0].networkId;
      hilog.info(0x0000, 'testTag', 'networkId is ' + deviceId);
    }
  } catch (err) {
    let code = (err as BusinessError).code;
    hilog.error(0x0000, 'testTag', 'getDeviceId failed, code is ' + code);
  }
}

// RPC连接（want包含deviceId）
let want: Want = {
  bundleName: 'com.example.rpc_stub',
  abilityName: 'ServiceAbility',
  deviceId: deviceId,  // 跨设备必须
};
```

### 步骤3：发送消息

**示例代码**：
```typescript
async function sendString(): Promise<void> {
  hilog.info(0x00000, 'testTag', 'begin to send String');
  
  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();
  
  // 写入参数（以字符串为例）
  data.writeString('hello world');
  
  if (proxy != undefined) {
    await proxy.sendMessageRequest(1, data, reply, option)
      .then((result: rpc.RequestResult) => {
        if (result.errCode != 0) {
          hilog.error(0x0000, 'testTag', 'sendMessageRequest failed, errCode is ' + result.errCode);
          return;
        }
        // 读取结果
        let str = result.reply.readString();
        hilog.info(0x0000, 'testTag', 'sendMessageRequest receive str is ' + str);
      })
      .catch((e: Error) => {
        hilog.error(0x0000, 'testTag', 'sendMessageRequest failed, error is ' + JSON.stringify(e));
      })
      .finally(() => {
        // 必须释放资源
        data.reclaim();
        reply.reclaim();
      });
  } else {
    hilog.error(0x0000, 'testTag', 'proxy is invalid');
  }
  
  hilog.info(0x0000, 'testTag', 'sendString end');
}
```

### 步骤4：错误处理

**常见错误码处理**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  connectId = context.connectServiceExtensionAbility(want, connect);
} catch (err) {
  let e: BusinessError = err as BusinessError;
  switch (e.code) {
    case 401:
      console.error('参数错误：检查want和options参数类型');
      break;
    case 16000001:
      console.error('指定的Ability不存在：检查bundleName和abilityName');
      break;
    case 16000011:
      console.error('Context不存在：检查UIAbilityContext有效性');
      break;
    case 201:
      console.error('权限不足：应用无调用权限');
      break;
    default:
      console.error('连接失败，错误码：' + e.code + ', 错误信息：' + e.message);
  }
}
```

**RPC错误处理**：
```typescript
try {
  await proxy.sendMessageRequest(1, data, reply, option);
} catch (err) {
  let e: BusinessError = err as BusinessError;
  switch (e.code) {
    case 1900008:
      console.error('代理对象无效：重新连接服务');
      proxy = undefined;
      // 降级：重新连接
      break;
    case 1900009:
      console.error('写入MessageSequence失败：检查数据大小');
      break;
    case 1900010:
      console.error('读取MessageSequence失败：检查读写顺序一致性');
      break;
    case 1900007:
      console.error('通信失败：远端对象已销毁');
      break;
    default:
      console.error('发送失败，错误码：' + e.code);
  }
}
```

### 步骤5：断开连接

**示例代码**：
```typescript
function disconnectAbility(context: common.UIAbilityContext) {
  hilog.info(0x00000, 'testTag', 'begin to disconnect Ability. connectId is ' + connectId);
  
  if (connectId != undefined) {
    try {
      // 先移除死亡监听
      if (proxy != undefined) {
        proxy.unregisterDeathRecipient(deathRecipient, 0);
      }
      
      // 断开连接
      context.disconnectServiceExtensionAbility(connectId);
      
      // 清理代理对象
      proxy = undefined;
      hilog.info(0x00000, 'testTag', 'disconnect succeed');
    } catch (err) {
      let code = (err as BusinessError).code;
      let message = (err as BusinessError).message;
      hilog.error(0x0000, 'testTag', 'disconnect failed, code is ' + code + ', message is ' + message);
    }
  } else {
    hilog.warn(0x0000, 'testTag', 'connectId is undefined, skip disconnect');
  }
}
```

## 错误码说明

### IPC连接错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误 | 检查want和options参数类型和必填项 |
| 201 | 权限不足 | 应用无调用权限，检查应用权限配置 |
| 16000001 | 指定的Ability不存在 | 检查bundleName和abilityName是否正确 |
| 16000002 | Ability类型错误 | 确认目标为ServiceExtensionAbility |
| 16000011 | Context不存在 | 检查UIAbilityContext有效性 |
| 16000050 | 内部错误 | 系统内部异常，建议重试 |
| 16000053 | Ability不在顶层UI | 确保UIAbility处于前台 |

### RPC通信错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1900001 | 系统调用mmap失败 | 检查映射内存大小和系统内存压力 |
| 1900008 | 代理对象无效 | 检查proxy有效性，重新连接服务 |
| 1900007 | 远端对象通信失败 | 远端对象已销毁，注册死亡监听感知 |
| 1900009 | 写入MessageSequence失败 | 检查数据大小是否超限 |
| 1900010 | 读取MessageSequence失败 | 检查读写顺序是否一致 |
| 1900011 | 内存分配失败 | 检查写入数据是否过大 |
| 1900013 | 系统调用dup失败 | 检查fd有效性或进程fd资源 |

### 权限错误

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 权限申请失败 | ohos.permission.DISTRIBUTED_DATASYNC未授权 | 提示用户手动授权或使用IPC方案 |
| 16000006 | 跨用户操作不允许 | 确保操作在同一用户下 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.IPCKit": "API version 7+",
    "@kit.AbilityKit": "API version 9+",
    "@kit.DistributedServiceKit": "API version 10+ (RPC场景)",
    "@kit.BasicServicesKit": "API version 9+",
    "@kit.PerformanceAnalysisKit": "API version 7+"
  }
}
```

### 环境要求
- HarmonyOS SDK：API version 7+（IPC），API version 10+（RPC）
- 开发环境：DevEco Studio 3.1+
- 目标设备：IPC无限制，RPC需组网设备且支持分布式能力
- AppServiceExtensionAbility：API version 20+，仅2in1设备

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.IPCKit'
```
**解决方法**：
- 检查HarmonyOS SDK版本是否>=API version 7
- 在oh-package.json5中配置正确的依赖版本
- 确认DevEco Studio已安装IPCKit

**问题2：API不存在**
```
Error: 'registerDeathRecipient' is not a function
```
**解决方法**：
- 检查proxy对象类型是否为rpc.IRemoteObject
- 确认API version >= 9（registerDeathRecipient从API 9开始）
- 检查导入模块是否正确：`import { rpc } from '@kit.IPCKit'`

**问题3：RPC权限不足**
```
Error: The application does not have permission
```
**解决方法**：
- 在module.json5中声明权限：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.DISTRIBUTED_DATASYNC",
      "reason": "跨设备通信需要分布式数据同步权限"
    }
  ]
}
```
- 动态申请权限：使用abilityAccessCtrl.requestPermissionsFromUser

**问题4：主线程调用限制**
```
Error: Only support call in main thread
```
**解决方法**：
- 确保connectServiceExtensionAbility和disconnectServiceExtensionAbility在主线程调用
- 避免在Worker线程或子线程调用连接API
- 使用UIAbility的onForeground/onCreate生命周期回调

## 常见问题与解决方法

### Q1：连接成功但proxy为undefined
**原因**：onConnect回调中remoteProxy赋值时机错误，或proxy类型声明错误
**解决方法**：
- 确认onConnect回调正确赋值：`proxy = remoteProxy`
- 检查proxy声明类型：`let proxy: rpc.IRemoteObject | undefined`
- 在发送消息前校验proxy有效性：`if (proxy != undefined)`

### Q2：sendMessageRequest返回errCode非0
**原因**：服务端处理失败，或数据格式不匹配
**解决方法**：
- 检查服务端onRemoteMessageRequest实现是否正确
- 确认MessageSequence写入数据类型与读取类型一致
- 查看服务端日志，定位具体错误原因
- 尝试简化数据（如先发送简单字符串测试）

### Q3：死亡监听未触发
**原因**：未注册死亡监听，或服务端未析构
**解决方法**：
- 确认注册死亡监听：`proxy.registerDeathRecipient(deathRecipient, 0)`
- 检查服务端生命周期，确认何时析构
- 手动触发：在服务端调用terminateSelf
- 注意：死亡监听仅在远端对象析构时触发

### Q4：RPC通信跨设备失败
**原因**：设备未组网、权限不足、deviceId无效
**解决方法**：
- 确认设备已组网：使用distributedDeviceManager.getAvailableDeviceListSync
- 检查权限：动态申请ohos.permission.DISTRIBUTED_DATASYNC
- 确认deviceId：使用deviceList[0].networkId而非deviceId字段
- 检查网络状态：确保设备间网络连通

### Q5：MessageSequence资源未释放导致内存泄漏
**原因**：未调用reclaim()方法
**解决方法**：
- 在finally块中释放资源：
```typescript
.finally(() => {
  data.reclaim();
  reply.reclaim();
});
```
- 避免提前return导致跳过reclaim
- 使用try-catch-finally确保资源释放

### Q6：断开连接后proxy仍有效
**原因**：未清理proxy对象，或断开连接失败
**解决方法**：
- 断开连接后强制置空：`proxy = undefined`
- 确认disconnect成功：检查connectId是否有效
- 移除死亡监听：避免监听回调继续触发
- 检查onDisconnect回调是否正确清理

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "connectionId": "number",
  "proxyValid": "boolean",
  "messageSent": "boolean",
  "responseReceived": "boolean",
  "apiUsed": [
    "connectServiceExtensionAbility",
    "registerDeathRecipient",
    "sendMessageRequest",
    "readString",
    "unregisterDeathRecipient",
    "disconnectServiceExtensionAbility",
    "MessageSequence.create",
    "MessageSequence.reclaim"
  ],
  "errorHandling": "完整异常捕获和降级处理",
  "resourceManagement": "MessageSequence资源已释放"
}
```

## 参考文档

- [IPC与RPC通信开发指导](references/ipc-rpc-development-guideline.md)
- [RPC API参考](references/js-apis-rpc.md)
- [UIAbilityContext API参考](references/js-apis-inner-application-uiabilitycontext.md)
- [RPC错误码](references/errorcode-rpc.md)

## 完整示例代码

- [IPC客户端完整示例](assets/ipc_client_example.ets) - 同设备IPC通信示例
- [RPC客户端完整示例](assets/rpc_client_example.ets) - 跨设备RPC通信示例
- [死亡监听示例](assets/death_recipient_example.ets) - 注册和移除死亡监听
- [MessageSequence数据传递示例](assets/message_sequence_example.ets) - 字符串、Parcelable、ArrayBuffer传递
