---
name: hmos-distributed-service-kit-ability-connection
description: 跨设备连接UIAbility实现多端应用协同和跨设备数据传输，支持文本和字节流通信，仅支持API version 18及以上，需设备组网和权限配置，适用于智能手表控制手机相机、跨设备实时双向数据交互等场景
---

# 跨设备连接UIAbility技能

## 功能描述

本技能实现HarmonyOS应用跨设备连接UIAbility的能力，通过分布式组件管理框架建立多端应用协同关系。支持跨设备拉起应用、跨设备数据传输（文本信息和字节流），实现分布式组网环境下的应用间协作。

核心能力：
- 跨设备拉起UIAbility应用
- 跨设备文本信息传输（最大1KB）
- 跨设备字节流数据传输（ArrayBuffer）
- 协同会话管理（创建、连接、断连、销毁）
- 事件监听（连接、断连、接收消息、接收数据）

适用场景：
- 智能手表端拍照控制应用远程调用手机端相机功能
- 多终端设备协同完成同一业务场景
- 跨设备实时双向数据交互
- 分布式组网环境下的应用协作

## 使用场景

### 触发词
- "跨设备连接UIAbility"
- "应用多端协同"
- "跨设备数据传输"
- "分布式应用连接"
- "跨设备拉起应用"
- "abilityConnectionManager"
- "多端应用协作"
- "跨设备通信"

### 能做
- 创建跨设备协同会话（createAbilityConnectionSession）
- 连接对端设备UIAbility（connect/acceptConnect）
- 发送文本信息到对端设备（sendMessage，最大1KB）
- 发送字节流数据到对端设备（sendData）
- 监听协同事件（on/off）
- 断开协同连接（disconnect）
- 销毁协同会话（destroyAbilityConnectionSession）
- 获取对端应用信息（getPeerInfoById）
- 拒绝连接请求（reject）

### 绝不做
- 不支持API version 18以下版本
- 不支持模拟器环境
- 不处理超出1KB的文本信息
- 不处理隐私敏感数据的审查（需开发者自行处理）
- 不执行未组网设备间的连接
- 不创建超出系统限制的协同会话数量

### 补充
- **API版本要求**：仅支持API version 18及以上版本设备
- **组网要求**：设备必须组网成功（登录同账号、双端打开蓝牙）或通过Device Manager完成设备绑定
- **权限要求**：必须配置ohos.permission.INTERNET、ohos.permission.GET_NETWORK_INFO、ohos.permission.SET_NETWORK_INFO和ohos.permission.DISTRIBUTED_DATASYNC权限
- **模型约束**：仅可在Stage模型下使用
- **数据类型限制**：三方应用仅支持文本信息传输，系统应用支持文本、字节流、图片、传输流
- **生命周期限制**：未申请长时任务的应用，锁屏或退至后台5秒以上会被结束协同状态
- **服务名称一致性**：双端应用的serviceName必须一致（最大长度256字符）

## 调用规范和规则

### 输入约束
- **设备组网**：设备A和设备B必须组网成功（同账号登录+蓝牙开启，或通过Device Manager绑定）
- **API版本**：双端设备必须为API version 18及以上
- **应用信息**：peerInfo必须包含deviceId、bundleName、moduleName、abilityName，serviceName可选
- **服务名称**：serviceName最大长度256字符，双端必须一致
- **文本信息**：sendMessage的msg内容最大限制1KB
- **字节流数据**：sendData的data为ArrayBuffer类型
- **会话ID**：sessionId为number类型，必须为已创建的有效会话ID
- **token参数**：acceptConnect的token为string类型，来自协同参数

### 执行约束
- **权限校验**：调用前必须确保已申请必要权限
- **组网校验**：调用前必须验证设备组网状态
- **会话管理**：协同完成后必须及时断连或销毁会话
- **生命周期**：未申请长时任务的应用需注意锁屏/退后台5秒限制
- **错误处理**：所有API调用必须包含try-catch错误捕获
- **异步调用**：connect、acceptConnect、sendMessage、sendData使用Promise异步回调

### 内容约束
- **禁止高危操作**：禁止传输隐私敏感数据而不提醒用户
- **禁止推测API**：禁止使用未验证的API或参数
- **禁止过度授权**：禁止申请超出必要范围的权限
- **禁止隐式依赖**：禁止依赖未明确声明的模块或服务

### 降级约束
- **组网失败**：提示用户检查设备组网状态，引导使用Device Manager完成组网
- **权限不足**：提示用户申请必要权限，提供权限配置示例
- **连接失败**：检查peerInfo配置、deviceId正确性、服务名称一致性
- **数据发送失败**：检查数据大小限制（文本1KB）、会话连接状态
- **版本不支持**：提示用户升级设备至API version 18及以上
- **多设备匹配**：提供设备选择列表，避免deviceId指向错误设备

## 调用流程和步骤

### 步骤1：环境准备

**前置校验**：
1. 验证设备API版本是否为18及以上
2. 检查设备组网状态（同账号登录、蓝牙开启）
3. 确认已申请必要权限（INTERNET、GET_NETWORK_INFO、SET_NETWORK_INFO、DISTRIBUTED_DATASYNC）
4. 准备应用上下文Context

**参数准备**：
```typescript
import { abilityConnectionManager, distributedDeviceManager } from '@kit.DistributedServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

let dmClass: distributedDeviceManager.DeviceManager;
let sessionId: number = -1;

function initDmClass(): void {
  try {
    dmClass = distributedDeviceManager.createDeviceManager('com.example.yourapp');
  } catch (err) {
    hilog.error(0x0000, 'testTag', 'createDeviceManager err: ' + JSON.stringify(err));
  }
}
```

### 步骤2：发现并选择设备

**示例代码**：
```typescript
function getRemoteDeviceId(): string | undefined {
  initDmClass();
  if (typeof dmClass === 'object' && dmClass !== null) {
    hilog.info(0x0000, 'testTag', 'getRemoteDeviceId begin');
    let list = dmClass.getAvailableDeviceListSync();
    if (typeof (list) === 'undefined' || typeof (list.length) === 'undefined') {
      hilog.info(0x0000, 'testTag', 'getRemoteDeviceId err: list is null');
      return;
    }
    if (list.length === 0) {
      hilog.info(0x0000, 'testTag', 'getRemoteDeviceId err: list is empty');
      return;
    }
    return list[0].networkId;
  } else {
    hilog.info(0x0000, 'testTag', 'getRemoteDeviceId err: dmClass is null');
    return;
  }
}
```

### 步骤3：设备A创建会话并连接

**示例代码**：
```typescript
createSession(): void {
  const peerInfo: abilityConnectionManager.PeerInfo = {
    deviceId: getRemoteDeviceId()!,
    bundleName: 'com.example.targetapp',
    moduleName: 'entry',
    abilityName: 'EntryAbility',
    serviceName: 'collabTest'
  };
  
  const myRecord: Record<string, string> = {
    'newKey1': 'value1',
  };
  
  const connectOptions: abilityConnectionManager.ConnectOptions = {
    needSendData: true,
    startOptions: abilityConnectionManager.StartOptionParams.START_IN_FOREGROUND,
    parameters: myRecord
  };
  
  let context = this.getUIContext().getHostContext();
  try {
    this.sessionId = abilityConnectionManager.createAbilityConnectionSession('collabTest', context, peerInfo, connectOptions);
    hilog.info(0x0000, 'testTag', 'createSession sessionId is', this.sessionId);
    
    abilityConnectionManager.connect(this.sessionId).then((connectResult) => {
      if (!connectResult.isConnected) {
        hilog.info(0x0000, 'testTag', 'connect failed');
        return;
      }
      hilog.info(0x0000, 'testTag', 'connect success');
    }).catch((error) => {
      hilog.error(0x0000, 'testTag', 'connect failed: ' + JSON.stringify(error));
    });
  } catch (error) {
    hilog.error(0x0000, 'testTag', 'createSession error: ' + JSON.stringify(error));
  }
}
```

### 步骤4：设备B处理协同请求

**示例代码**：
```typescript
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';

export default class EntryAbility extends UIAbility {
  onCollaborate(wantParam: Record<string, Object>): AbilityConstant.CollaborateResult {
    hilog.info(0x0000, 'testTag', '%{public}s', 'on collaborate');
    let param = wantParam['ohos.extra.param.key.supportCollaborateIndex'] as Record<string, Object>;
    this.onCollab(param);
    return 0;
  }
  
  onCollab(collabParam: Record<string, Object>) {
    const sessionId = this.createSessionFromWant(collabParam);
    if (sessionId == -1) {
      hilog.info(0x0000, 'testTag', 'Invalid session ID.');
      return;
    }
    this.registerSessionEvent(sessionId);
    const collabToken = collabParam['ohos.dms.collabToken'] as string;
    
    abilityConnectionManager.acceptConnect(sessionId, collabToken).then(() => {
      hilog.info(0x0000, 'testTag', 'acceptConnect success');
      AppStorage.setOrCreate<number>('sessionId', sessionId);
    }).catch((error) => {
      hilog.error(0x0000, 'testTag', 'acceptConnect failed: ' + JSON.stringify(error));
    });
  }
  
  createSessionFromWant(collabParam: Record<string, Object>): number {
    let sessionId = -1;
    const peerInfo = collabParam['PeerInfo'] as abilityConnectionManager.PeerInfo;
    if (peerInfo == undefined) {
      return sessionId;
    }
    const options = collabParam['ConnectOption'] as abilityConnectionManager.ConnectOptions;
    try {
      sessionId = abilityConnectionManager.createAbilityConnectionSession('collabTest', this.context, peerInfo, options);
      hilog.info(0x0000, 'testTag', 'createSession sessionId is' + sessionId);
    } catch (error) {
      hilog.error(0x0000, 'testTag', 'createSession error: ' + JSON.stringify(error));
    }
    return sessionId;
  }
}
```

### 步骤5：注册事件监听

**示例代码**：
```typescript
registerSessionEvent(sessionId: number): void {
  abilityConnectionManager.on("connect", sessionId, (callbackInfo) => {
    hilog.info(0x0000, 'testTag', 'session connect, sessionId is', callbackInfo.sessionId);
  });
  
  abilityConnectionManager.on("disconnect", sessionId, (callbackInfo) => {
    hilog.info(0x0000, 'testTag', 'session disconnect, sessionId is', callbackInfo.sessionId);
    if (callbackInfo.reason) {
      hilog.info(0x0000, 'testTag', 'disconnect reason:', callbackInfo.reason);
    }
  });
  
  abilityConnectionManager.on("receiveMessage", sessionId, (callbackInfo) => {
    hilog.info(0x0000, 'testTag', 'receiveMessage, sessionId is', callbackInfo.sessionId);
    if (callbackInfo.msg) {
      hilog.info(0x0000, 'testTag', 'received message:', callbackInfo.msg);
    }
  });
  
  abilityConnectionManager.on("receiveData", sessionId, (callbackInfo) => {
    hilog.info(0x0000, 'testTag', 'receiveData, sessionId is', callbackInfo.sessionId);
    if (callbackInfo.data) {
      hilog.info(0x0000, 'testTag', 'received data length:', callbackInfo.data.byteLength);
    }
  });
}
```

### 步骤6：发送数据

**发送文本信息**：
```typescript
sendMessage(sessionId: number, message: string): void {
  if (sessionId == -1) {
    hilog.info(0x0000, 'testTag', 'Invalid session ID.');
    return;
  }
  if (message.length > 1024) {
    hilog.error(0x0000, 'testTag', 'Message exceeds 1KB limit');
    return;
  }
  
  abilityConnectionManager.sendMessage(sessionId, message).then(() => {
    hilog.info(0x0000, 'testTag', 'sendMessage success');
  }).catch((error) => {
    hilog.error(0x0000, 'testTag', 'sendMessage failed: ' + JSON.stringify(error));
  });
}
```

**发送字节流数据**：
```typescript
import { util } from '@kit.ArkTS';

sendByteData(sessionId: number, dataString: string): void {
  if (sessionId == -1) {
    hilog.info(0x0000, 'testTag', 'Invalid session ID.');
    return;
  }
  
  let textEncoder = util.TextEncoder.create("utf-8");
  const arrayBuffer = textEncoder.encodeInto(dataString);
  
  abilityConnectionManager.sendData(sessionId, arrayBuffer.buffer).then(() => {
    hilog.info(0x0000, 'testTag', 'sendData success');
  }).catch((error) => {
    hilog.error(0x0000, 'testTag', 'sendData failed: ' + JSON.stringify(error));
  });
}
```

### 步骤7：结束协同

**断开连接并销毁会话**：
```typescript
endCollaboration(sessionId: number): void {
  if (sessionId == -1) {
    hilog.info(0x0000, 'testTag', 'Invalid session ID.');
    return;
  }
  
  hilog.info(0x0000, 'testTag', 'disconnect begin');
  abilityConnectionManager.disconnect(sessionId);
  
  hilog.info(0x0000, 'testTag', 'destroyAbilityConnectionSession called');
  abilityConnectionManager.destroyAbilityConnectionSession(sessionId);
  
  sessionId = -1;
}
```

### 步骤8：错误处理

**错误处理示例**：
```typescript
try {
  await abilityConnectionManager.connect(sessionId);
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please check permission configuration.');
      break;
    case 401:
      console.error('Parameter error. Check sessionId, peerInfo, and other parameters.');
      break;
    case 801:
      console.error('Capability not supported. Device API version must be 18 or above.');
      break;
    default:
      console.error('Unknown error:', err.message);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝，应用缺少必要权限 | 检查并申请ohos.permission.INTERNET、ohos.permission.GET_NETWORK_INFO、ohos.permission.SET_NETWORK_INFO、ohos.permission.DISTRIBUTED_DATASYNC权限 |
| 401 | 参数错误，必填参数未指定或参数类型错误 | 检查sessionId、peerInfo、serviceName等参数是否正确填写，参数类型是否匹配 |
| 801 | 设备能力不支持，设备API版本不足 | 确认双端设备API版本为18及以上，不支持模拟器环境 |
| CONNECTED_SESSION_EXISTS (0) | 应用之间存在已连接的会话 | 先断开现有会话，再创建新会话 |
| PEER_APP_REJECTED (1) | 对端应用拒绝了协作请求 | 检查对端应用的onCollaborate实现，确认是否正确调用acceptConnect |
| LOCAL_WIFI_NOT_OPEN (2) | 本端WiFi未开启 | 提示用户开启本端设备WiFi |
| PEER_WIFI_NOT_OPEN (3) | 对端WiFi未开启 | 提示用户开启对端设备WiFi |
| PEER_ABILITY_NO_ONCOLLABORATE (4) | 未实现onCollaborate方法 | 在UIAbility中实现onCollaborate生命周期函数 |
| SYSTEM_INTERNAL_ERROR (5) | 系统内部错误 | 重试操作或重启应用，若持续失败联系系统支持 |
| 11600101 | 设备管理功能执行失败 | 检查Device Manager初始化、设备组网状态 |
| 11600104 | 发现不可用 | 检查设备发现参数配置、蓝牙状态 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DistributedServiceKit": "^18.0.0",
    "@kit.AbilityKit": "^18.0.0",
    "@kit.ArkTS": "^18.0.0",
    "@kit.PerformanceAnalysisKit": "^18.0.0"
  }
}
```

### 环境要求
- **DevEco Studio版本**：4.1及以上
- **public-SDK版本**：API 18及以上
- **设备要求**：可登录华为账号的真机设备（不支持模拟器）
- **组网要求**：设备间需组网成功（同账号登录+蓝牙开启，或通过Device Manager绑定）

### 权限配置
在module.json5中添加权限：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.INTERNET"
      },
      {
        "name": "ohos.permission.GET_NETWORK_INFO"
      },
      {
        "name": "ohos.permission.SET_NETWORK_INFO"
      },
      {
        "name": "ohos.permission.DISTRIBUTED_DATASYNC"
      }
    ]
  }
}
```

### 常见编译问题

**问题1：导入模块错误**
```
Cannot find module '@kit.DistributedServiceKit' or its corresponding type declarations.
```
**解决方法**：确保public-SDK更新到API 18及以上，检查DevEco Studio版本是否为4.1+

**问题2：API不存在错误**
```
Property 'createAbilityConnectionSession' does not exist on type 'abilityConnectionManager'.
```
**解决方法**：确认设备API版本为18及以上，该API仅在API 18及以上版本提供

**问题3：权限编译错误**
```
Permission 'ohos.permission.DISTRIBUTED_DATASYNC' is required but not declared.
```
**解决方法**：在module.json5的requestPermissions中添加必要权限声明

**问题4：组网失败错误**
```
getRemoteDeviceId err: list is empty
```
**解决方法**：
1. 确保双端设备登录同一华为账号
2. 开启双端设备蓝牙和WiFi
3. 验证组网状态：`hdc shell; hidumper -s 4700 -a "buscenter -l remote_device_info"`

**问题5：连接失败错误**
```
connect failed, errorCode: PEER_ABILITY_NO_ONCOLLABORATE
```
**解决方法**：在对端UIAbility中实现onCollaborate生命周期函数，并在其中调用acceptConnect

## 常见问题与解决方法

### Q1：设备A应用无法拉起设备B应用
**原因**：
1. 设备间未组网，deviceId配置错误
2. peerInfo中bundleName、moduleName、abilityName配置错误
3. 服务名称serviceName不一致
4. 对端应用未实现onCollaborate方法

**解决方法**：
- 验证组网状态：`hdc shell; hidumper -s 4700 -a "buscenter -l remote_device_info"`
- 检查peerInfo配置是否与对端应用信息一致
- 确认双端serviceName一致（最大长度256字符）
- 在对端UIAbility中实现onCollaborate方法

### Q2：应用锁屏或退后台后协同被断开
**原因**：未申请长时任务的应用，锁屏或退至后台5秒以上会被结束协同状态

**解决方法**：
- 申请长时任务（continuous task）消除此限制
- 在协同过程中避免应用退至后台或锁屏
- 及时保存协同数据，防止意外断连导致数据丢失

### Q3：sendMessage或sendData失败
**原因**：
1. 会话未连接成功
2. 文本信息超过1KB限制
3. sessionId无效

**解决方法**：
- 确认会话连接状态（监听connect事件）
- 检查文本信息大小（最大1KB）
- 验证sessionId是否为有效会话ID

### Q4：设备发现返回空列表
**原因**：
1. 设备未组网（未登录同账号、蓝牙未开启）
2. Device Manager初始化失败
3. 应用未申请DISTRIBUTED_DATASYNC权限

**解决方法**：
- 确保双端登录同一华为账号并开启蓝牙
- 检查Device Manager初始化是否成功
- 申请必要权限（DISTRIBUTED_DATASYNC）

### Q5：多台设备组网时deviceId指向错误设备
**原因**：组网多台设备时，getAvailableDeviceListSync返回多个设备，直接使用list[0]可能指向错误设备

**解决方法**：
- 提供设备选择列表，让用户选择目标设备
- 根据设备名称、设备类型过滤选择目标设备
- 验证deviceId是否指向期望设备

### Q6：对端应用拒绝连接
**原因**：
1. 对端应用在onCollaborate中返回REJECT
2. 对端应用调用reject方法
3. 对端应用未正确处理协同请求

**解决方法**：
- 检查对端应用onCollaborate实现，确保返回0（接受）而非REJECT
- 确认对端应用正确调用acceptConnect
- 检查对端应用的协同参数处理逻辑

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "sessionId": 100,
  "peerDeviceInfo": {
    "deviceId": "xxxxxxxx",
    "bundleName": "com.example.targetapp",
    "moduleName": "entry",
    "abilityName": "EntryAbility"
  },
  "connectionState": "connected",
  "dataTransmitted": {
    "textMessages": 5,
    "byteDataPackages": 3,
    "totalTextSize": "2KB",
    "totalDataSize": "10KB"
  },
  "apiUsed": [
    "abilityConnectionManager.createAbilityConnectionSession",
    "abilityConnectionManager.connect",
    "abilityConnectionManager.acceptConnect",
    "abilityConnectionManager.sendMessage",
    "abilityConnectionManager.sendData",
    "abilityConnectionManager.on",
    "abilityConnectionManager.disconnect",
    "abilityConnectionManager.destroyAbilityConnectionSession",
    "distributedDeviceManager.createDeviceManager",
    "distributedDeviceManager.getAvailableDeviceListSync"
  ]
}
```

## 参考文档

- [跨设备连接UIAbility开发指南](references/abilityconnectmanager-guidelines.md)
- [abilityConnectionManager API参考](references/js-apis-distributed-abilityconnectionmanager.md)
- [distributedDeviceManager API参考](references/js-apis-distributeddevicemanager.md)
- [设备管理开发指南](references/devicemanager-guidelines.md)

## 完整示例代码

- [ArkTS完整示例 - 设备A](assets/ability_connection_device_a.ets)
- [ArkTS完整示例 - 设备B](assets/ability_connection_device_b.ets)
- [权限配置示例](assets/module.json5)
