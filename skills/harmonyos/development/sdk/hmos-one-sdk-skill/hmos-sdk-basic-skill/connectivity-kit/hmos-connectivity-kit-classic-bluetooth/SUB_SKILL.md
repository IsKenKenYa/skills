---
name: hmos-connectivity-kit-classic-bluetooth
description: 扫描发现蓝牙设备、主动配对传统蓝牙设备并连接A2DP/HFP/HID Profile、基于SPP协议实现设备间数据传输+覆盖传统蓝牙BR/EDR设备发现配对连接与串口通信全流程+需申请ACCESS_BLUETOOTH权限且配对需用户授权确认不支持BLE+适用于蓝牙耳机音箱连接设备间数据同步蓝牙外设控制等场景
---

# 传统蓝牙设备发现、配对与连接、数据传输技能

## 功能描述

本技能提供传统蓝牙(BR/EDR)设备的完整通信链路能力，涵盖三个核心子功能：

1. **设备发现**：扫描周边蓝牙设备、设置本机扫描模式、查找已配对设备信息
2. **配对与连接Profile**：主动发起配对、监听配对状态、配对成功后连接A2DP/HFP/HID Profile
3. **SPP数据传输**：基于串口通信协议创建客户端/服务端socket、双向数据传输

**核心能力**：
- 扫描周边设备并获取地址/信号强度/名称/类型信息
- 主动配对设备并连接设备支持的Profile能力
- 创建SPP socket实现客户端与服务端双向通信

**适用范围**：
- HarmonyOS 4.0及以上版本，API version 10及以上
- 需申请ohos.permission.ACCESS_BLUETOOTH权限
- 支持ArkTS语言开发

**限制条件**：
- 仅支持传统蓝牙(BR/EDR)，不支持低功耗蓝牙(BLE)
- 配对过程中系统弹出授权对话框，需用户手动确认
- 配对完成后30秒内可发起Profile连接
- SPP数据通道空闲5-7秒后进入休眠，首次发送需500ms唤醒
- 获取的设备地址为虚拟MAC地址，未配对设备地址可能变更

## 使用场景

### 触发词
- "扫描蓝牙设备" / "发现蓝牙设备" / "蓝牙设备发现"
- "配对蓝牙设备" / "连接蓝牙耳机" / "连接A2DP/HFP/HID"
- "蓝牙SPP连接" / "蓝牙数据传输" / "蓝牙socket通信"

### 能做
- 扫描周边蓝牙设备并获取设备信息（地址、RSSI、名称、类型）
- 设置本机蓝牙扫描模式（可被发现、可被连接）
- 查找已配对设备列表和查询特定设备配对状态
- 主动发起蓝牙配对（支持API version 10-20字符串地址和API version 21+ BluetoothAddress结构）
- 监听配对状态变化，配对成功后连接设备支持的Profile
- 查询设备支持的Profile UUID列表（A2DP/HFP/HID）
- 创建SPP服务端socket监听连接，创建客户端socket发起连接
- 向已连接设备发送数据(ArrayBuffer)和订阅接收数据
- 主动断开连接并清理socket资源

### 绝不做
- 不执行低功耗蓝牙(BLE)的扫描、配对或连接（需使用BLE专用技能）
- 不自动处理配对授权对话框（需用户手动确认）
- 不处理设备发现与配对流程之外的底层协议栈操作
- 不在配对失败时自动重试（需开发者实现重试逻辑）
- 不提供数据加密和压缩功能
- 不支持未配对设备的Profile连接

### 补充
- 设备发现流程获取的地址通常为虚拟MAC，配对成功后地址不再变更
- 推荐使用API version 18的discoveryResult上报方式（可获取更多设备信息）
- 扫描消耗蓝牙硬件资源，扫描到目标设备后应立即停止扫描
- 发起连接前必须停止扫描
- SPP客户端和服务端UUID必须完全一致才能建立连接
- 断开SPP连接时需先取消数据订阅再关闭socket

## 调用规范和规则

### 输入约束
- **权限要求**：必须申请ohos.permission.ACCESS_BLUETOOTH权限
- **设备地址格式**：字符串格式"XX:XX:XX:XX:XX:XX"（API version 10-20）或BluetoothAddress结构（API version 21+，需指定VIRTUAL或REAL地址类型）
- **地址来源**：必须通过设备发现流程获取，禁止使用伪造地址
- **UUID格式**：标准UUID格式如"00001101-0000-1000-8000-00805F9B34FB"，客户端和服务端必须一致
- **扫描模式**：仅支持ScanMode枚举值(0-5)，0表示持续可发现
- **服务名称**：字符串长度范围[0, 256]字符
- **Profile UUID**：使用constant.ProfileUuids枚举或小写字符串格式

### 执行约束
- **扫描约束**：扫描过程持续约12秒，扫描期间禁止重复调用startBluetoothDiscovery，停止扫描后才能开始下一次扫描
- **配对约束**：发起配对前必须订阅bondStateChange事件，同一设备同时只能发起一次配对请求
- **Profile连接窗口**：配对成功后30秒内必须发起connectAllowedProfiles连接
- **Profile状态订阅**：发起connectAllowedProfiles前必须订阅对应Profile的connectionStateChange事件
- **SPP连接约束**：发送/接收数据前必须确认连接已建立，同一socket ID不支持并发读写
- **SPP数据接收**：需先订阅sppRead事件，断开连接需先取消订阅
- **重试限制**：配对建议最多重试3次，配对失败后需等待至少1秒

### 内容约束
- 禁止生成伪造设备MAC地址或绕过用户授权对话框的代码
- 禁止生成自动处理配对密钥的代码（密钥必须由用户确认）
- 禁止使用eval、exec等高危函数
- 禁止使用已关闭或无效的socket ID进行数据传输
- 禁止在未订阅状态变化事件时直接调用配对/连接API
- 所有API调用必须包含try-catch错误处理

### 降级约束
- **权限不足**：提示用户申请ACCESS_BLUETOOTH权限，引导到设置页面授权
- **蓝牙未开启**：提示用户开启蓝牙，监听蓝牙状态变化自动重试
- **扫描失败**：使用getPairedDevices()查询已配对设备作为降级方案
- **配对失败**：提示用户检查蓝牙开关和设备范围，提供手动重试，超限后引导系统设置手动配对
- **Profile连接失败**：先查询设备支持Profile列表，仅连接支持的Profile，提供部分功能可用提示
- **SPP连接失败**：检查设备配对状态和UUID一致性，建议重试或切换设备
- **设备地址变更**：提示虚拟MAC机制，建议使用access.addPersistentDeviceId持久化

## 调用流程和步骤

### 子功能1：设备发现

#### 步骤1：订阅扫描结果并发起扫描

**前置校验**：申请ACCESS_BLUETOOTH权限，导入connection和BusinessError模块，检查蓝牙是否开启。

```typescript
import { connection } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 订阅扫描结果（API version 18+推荐）
function onReceiveEvent(data: Array<connection.DiscoveryResult>) {
  for (let device of data) {
    console.info('Device: ' + device.deviceId + ', Name: ' + device.deviceName +
      ', RSSI: ' + device.rssi + ', Class: ' + JSON.stringify(device.deviceClass));
  }
}

try {
  connection.on('discoveryResult', onReceiveEvent);
} catch (err) {
  console.error('Subscribe failed: ' + (err as BusinessError).code);
}

// 发起扫描（需检查扫描状态，避免重复调用）
try {
  if (!connection.isBluetoothDiscovering()) {
    connection.startBluetoothDiscovery();
    console.info('Discovery started');
  }
} catch (err) {
  console.error('Start failed: ' + (err as BusinessError).code);
}
```

> API version 10-17使用`connection.on('bluetoothDeviceFind', callback)`，回调仅返回设备地址数组。

#### 步骤2：停止扫描并查找已配对设备

```typescript
// 停止扫描（扫描到目标设备后应立即停止）
try {
  if (connection.isBluetoothDiscovering()) {
    connection.stopBluetoothDiscovery();
    connection.off('discoveryResult', onReceiveEvent);
  }
} catch (err) {
  console.error('Stop failed: ' + (err as BusinessError).code);
}

// 查找已配对设备
try {
  let devices: Array<string> = connection.getPairedDevices();
  console.info('Paired devices: ' + JSON.stringify(devices));
  if (devices.length > 0) {
    let state: connection.BondState = connection.getPairState(devices[0]);
    // BOND_STATE_INVALID(0):未配对 BOND_STATE_BONDING(1):配对中 BOND_STATE_BONDED(2):已配对
    console.info('Pair state: ' + state);
  }
} catch (err) {
  console.error('Get paired failed: ' + (err as BusinessError).code);
}
```

### 子功能2：配对与连接Profile

#### 步骤3：订阅配对状态并发起配对

```typescript
import { connection, common } from '@kit.ConnectivityKit';

// 订阅配对状态（必须在pairDevice之前订阅）
function onBondStateChange(data: connection.BondStateParam) {
  if (data.state === connection.BondState.BOND_STATE_BONDED) {
    console.info('Paired: ' + data.deviceId);
    connectProfiles(data.deviceId); // 配对成功后立即连接Profile
  } else if (data.state === connection.BondState.BOND_STATE_INVALID) {
    console.error('Pairing failed/cancelled: ' + data.deviceId);
  }
}

try {
  connection.on('bondStateChange', onBondStateChange);
} catch (err) {
  console.error('Subscribe bondState failed: ' + (err as BusinessError).code);
}

// 分支A：API version 10-20（字符串地址，推荐用于未知地址类型）
connection.pairDevice('11:22:33:44:55:66').then(() => {
  console.info('Pair request sent');
}).catch((error: BusinessError) => {
  console.error('Pair failed: ' + error.code);
});

// 分支B：API version 21+（BluetoothAddress结构，已知地址类型时使用）
let btAddr: common.BluetoothAddress = {
  "address": '11:22:33:44:55:66',
  "addressType": common.BluetoothAddressType.VIRTUAL, // VIRTUAL(1)或REAL(2)
};
connection.pairDevice(btAddr).then(() => {
  console.info('Pair request sent');
}).catch((error: BusinessError) => {
  console.error('Pair failed: ' + error.code);
});
```

#### 步骤4：查询Profile并连接

```typescript
import { a2dp, hfp, hid, baseProfile, constant } from '@kit.ConnectivityKit';

// 创建Profile实例并订阅状态
let a2dpSrc = a2dp.createA2dpSrcProfile();
let hfpAg = hfp.createHfpAgProfile();
let hidHost = hid.createHidHostProfile();

function onProfileStateChange(data: baseProfile.StateChangeParam) {
  // PROFILE_STATE_DISCONNECTED(0) CONNECTING(1) CONNECTED(2) DISCONNECTING(3)
  console.info('Profile state: ' + data.state + ', device: ' + data.deviceId);
}

try {
  a2dpSrc.on('connectionStateChange', onProfileStateChange);
  hfpAg.on('connectionStateChange', onProfileStateChange);
  hidHost.on('connectionStateChange', onProfileStateChange);
} catch (err) {
  console.error('Subscribe profile state failed: ' + (err as BusinessError).code);
}

// 查询设备支持的Profile并发起连接（必须在配对成功后30秒内）
async function connectProfiles(deviceId: string) {
  try {
    const uuids = await connection.getRemoteProfileUuids(deviceId);
    let hasA2dp = uuids.some(uuid =>
      uuid === constant.ProfileUuids.PROFILE_UUID_A2DP_SINK.toLowerCase());
    let hasHfp = uuids.some(uuid =>
      uuid === constant.ProfileUuids.PROFILE_UUID_HFP_HF.toLowerCase());
    if (!hasA2dp && !hasHfp) {
      console.warn('Device does not support A2DP/HFP');
      return;
    }
    connection.connectAllowedProfiles(deviceId).then(() => {
      console.info('Connect request sent');
    }).catch((error: BusinessError) => {
      console.error('Connect failed: ' + error.code);
    });
  } catch (err) {
    console.error('Get profiles failed: ' + (err as BusinessError).code);
  }
}
```

### 子功能3：SPP连接与数据传输

#### 步骤5：服务端创建socket监听，客户端发起连接

```typescript
import { socket } from '@kit.ConnectivityKit';

let clientNumber: number = -1;
let serverNumber: number = -1;
let sppOption: socket.SppOptions = {
  uuid: '00009999-0000-1000-8000-00805F9B34FB', // 客户端和服务端必须一致
  secure: false,
  type: socket.SppType.SPP_RFCOMM
};

// 服务端：创建socket并监听连接
socket.sppListen('MySppService', sppOption, (err: BusinessError, num: number) => {
  if (err) {
    console.error('Listen failed: ' + err.code);
    return;
  }
  serverNumber = num;
  socket.sppAccept(serverNumber, (acceptErr: BusinessError, clientId: number) => {
    if (!acceptErr) {
      console.info('Client connected: ' + clientId);
      subscribeDataReceive(clientId);
    }
  });
});

// 客户端：发起连接（设备需已配对）
let peerDevice = '11:22:33:44:55:66';
socket.sppConnect(peerDevice, sppOption, (err: BusinessError, num: number) => {
  if (err) {
    console.error('Connect failed: ' + err.code);
    return;
  }
  clientNumber = num;
  console.info('Connected: ' + clientNumber);
  subscribeDataReceive(clientNumber);
});
```

#### 步骤6：收发数据与断开清理

```typescript
// 订阅接收数据
function subscribeDataReceive(socketId: number) {
  try {
    socket.on('sppRead', socketId, (dataBuffer: ArrayBuffer) => {
      let data = new Uint8Array(dataBuffer);
      console.info('Received: ' + data.byteLength + ' bytes');
    });
  } catch (err) {
    console.error('Subscribe read failed: ' + (err as BusinessError).code);
  }
}

// 发送数据
function sendData(socketId: number, content: Uint8Array) {
  let buffer = new ArrayBuffer(content.length);
  new Uint8Array(buffer).set(content);
  try {
    socket.sppWrite(socketId, buffer);
    console.info('Sent: ' + content.length + ' bytes');
  } catch (err) {
    console.error('Write failed: ' + (err as BusinessError).code);
  }
}

// 断开连接（先取消订阅再关闭socket）
function disconnect(socketId: number, isClient: boolean) {
  try {
    socket.off('sppRead', socketId);
    if (isClient) {
      socket.sppCloseClientSocket(socketId);
    } else {
      socket.sppCloseServerSocket(socketId);
    }
    console.info('Disconnected: ' + socketId);
  } catch (err) {
    console.error('Disconnect failed: ' + (err as BusinessError).code);
  }
}
```

### 错误处理

```typescript
function handleBluetoothError(error: BusinessError) {
  switch (error.code) {
    case 201:
      console.error('Permission denied. Grant ACCESS_BLUETOOTH permission');
      break;
    case 401:
      console.error('Invalid parameter. Check address/UUID format');
      break;
    case 801:
      console.error('Capability not supported');
      break;
    case 2900001:
      console.error('Service stopped. Restart Bluetooth or device');
      break;
    case 2900003:
      console.error('Bluetooth disabled. Enable Bluetooth');
      break;
    case 2900004:
      console.error('Profile not supported. Check device compatibility');
      break;
    case 2900099:
      console.error('Operation failed. Check pairing/UUID/connection state');
      break;
    case 2901054:
      console.error('IO error. Connection may be disconnected, try reconnect');
      break;
    default:
      console.error('Unknown error: ' + error.code + ', ' + error.message);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 触发场景 | 解决方法 |
|-------|------|---------|---------|
| 201 | 权限不足 | 未申请ACCESS_BLUETOOTH权限 | 在module.json5中声明权限并动态申请用户授权 |
| 401 | 参数错误 | 地址格式错误、UUID不合规、socket ID无效 | 检查参数格式和有效性 |
| 801 | 能力不支持 | 设备不支持蓝牙或特定Profile | 检查设备兼容性，更换设备 |
| 2900001 | 服务停止 | 蓝牙服务异常 | 重启蓝牙服务或重启设备 |
| 2900003 | 蓝牙未开启 | 蓝牙开关关闭 | 提示用户开启蓝牙，监听状态自动重试 |
| 2900004 | Profile不支持 | 设备不支持SPP/A2DP等Profile | 查询设备支持Profile列表，仅连接支持的 |
| 2900099 | 操作失败 | UUID不匹配、设备未配对、连接超时 | 检查UUID一致性、确认设备已配对 |
| 2901054 | IO错误 | SPP连接已断开或socket已关闭 | 检查连接状态，尝试重新建立连接 |

**错误处理优先级**：
- P0级：201(权限不足)、2900003(蓝牙未开启) - 需立即处理并提示用户
- P1级：401(参数错误)、2900001(服务停止) - 检查配置并重试
- P2级：801(不支持)、2900099(操作失败)、2901054(IO错误) - 提供降级方案

## 编译和修复问题

### 依赖声明

**oh-package.json5配置**：
```json
{
  "dependencies": {
    "@kit.ConnectivityKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0",
    "@kit.AbilityKit": "^1.0.0"
  }
}
```

**module.json5权限配置**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "$string:bluetooth_permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS SDK: API version 10及以上（discoveryResult需API version 18+，BluetoothAddress需API version 21+）
- DevEco Studio: 3.1及以上
- 设备需支持传统蓝牙(BR/EDR)

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.ConnectivityKit'
```
解决方法：检查oh-package.json5配置，执行ohpm install，确认SDK版本API 10+。

**问题2：权限未声明（201）**
解决方法：在module.json5的requestPermissions中添加ohos.permission.ACCESS_BLUETOOTH，配置reason和usedScene字段。

**问题3：discoveryResult不存在**
解决方法：discoveryResult从API version 18开始支持，检查compileSdkVersion>=18，否则改用bluetoothDeviceFind。

**问题4：BluetoothAddress类型未定义**
解决方法：API version 21+才支持，添加`import { common } from '@kit.ConnectivityKit'`，使用common.BluetoothAddress。

**问题5：Profile实例创建失败**
解决方法：确保导入a2dp/hfp/hid模块，确认设备配对成功后才创建Profile实例。

## 常见问题与解决方法

### Q1：扫描不到任何设备
**原因**：蓝牙未开启、周边设备不可被发现、权限未授权、硬件故障
**解决方法**：检查并开启蓝牙，确认周边设备处于可被发现状态，申请权限，重启蓝牙或设备。

### Q2：设备地址与实际地址不符
**原因**：系统返回虚拟MAC地址保护隐私，未配对设备地址可能变更
**解决方法**：已配对设备地址不会变更可直接使用；未配对设备建议先配对再保存地址，使用access.addPersistentDeviceId持久化。

### Q3：配对过程中用户取消授权对话框
**原因**：用户点击取消拒绝配对
**解决方法**：在bondStateChange回调检查BOND_STATE_INVALID状态，提示用户配对已取消并提供重新配对按钮，超过3次后引导系统设置手动配对。

### Q4：Profile连接失败提示不支持
**原因**：设备不支持A2DP/HFP/HID Profile或UUID不匹配
**解决方法**：先调用getRemoteProfileUuids查询设备支持列表，仅连接支持的Profile，提供部分功能可用提示。

### Q5：配对成功后多久可以连接Profile
**原因**：配对成功后有30秒时间窗口
**解决方法**：在bondStateChange检测到BOND_STATE_BONDED后立即发起connectAllowedProfiles，超时需重新配对。

### Q6：SPP客户端连接失败提示Profile不支持
**原因**：设备不支持传统蓝牙SPP或UUID不匹配
**解决方法**：确认设备支持BR/EDR，确保客户端和服务端UUID完全一致，建议使用自定义UUID。

### Q7：SPP数据接收不完整或延迟
**原因**：未正确订阅sppRead、RFCOMM超1024字节自动分包、通道空闲进入休眠
**解决方法**：连接成功后订阅sppRead，回调中正确处理ArrayBuffer，实现心跳保活（每3秒发送），避免回调中执行耗时操作。

### Q8：断开连接后socket ID仍有效
**原因**：socket未正确关闭或资源未清理
**解决方法**：断开前先socket.off('sppRead')取消订阅，再调用sppCloseClientSocket或sppCloseServerSocket，关闭后重置ID为-1。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "discoveredDevices": [
    { "deviceId": "XX:XX:XX:XX:XX:XX", "deviceName": "DeviceName", "rssi": -50 }
  ],
  "pairedDevices": ["XX:XX:XX:XX:XX:XX"],
  "pairState": "BOND_STATE_BONDED",
  "connectedProfiles": [
    { "profile": "A2DP", "state": "PROFILE_STATE_CONNECTED" }
  ],
  "sppConnection": {
    "clientSocket": 0,
    "serverSocket": 1,
    "sendBytes": 128,
    "receiveBytes": 256
  },
  "apiUsed": [
    "connection.on('discoveryResult')",
    "connection.startBluetoothDiscovery()",
    "connection.stopBluetoothDiscovery()",
    "connection.getPairedDevices()",
    "connection.pairDevice()",
    "connection.on('bondStateChange')",
    "connection.getRemoteProfileUuids()",
    "connection.connectAllowedProfiles()",
    "socket.sppListen()",
    "socket.sppConnect()",
    "socket.sppWrite()",
    "socket.on('sppRead')"
  ]
}
```

## 参考文档

- [配对与连接设备开发指南](references/br-pair-device-development-guide.md)
- [查找设备开发指南](references/br-discovery-development-guide.md)
- [连接和传输数据(SPP)开发指南](references/spp-development-guide.md)
- [蓝牙connection模块API参考](references/js-apis-bluetooth-connection.md)
- [蓝牙socket模块API参考](references/js-apis-bluetooth-socket.md)

## 完整示例代码

- [设备发现管理示例](assets/DiscoveryDeviceManager.ets) - 扫描设备与查找已配对设备完整实现
- [配对与连接示例](assets/pair-device-example.ets) - 配对流程与Profile连接完整实现
- [SPP管理类示例](assets/spp_manager_example.ets) - 客户端服务端双向通信封装
- [权限配置示例](assets/module.json5) - module.json5权限配置
- [依赖配置示例](assets/oh-package.json5) - oh-package.json5依赖配置
