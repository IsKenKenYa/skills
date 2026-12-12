---
name: hmos-connectivity-kit-ble
description: 实现BLE设备扫描、广播、GATT连接和数据传输，支持客户端和服务端双角色，需申请ACCESS_BLUETOOTH权限，适用于智能硬件配对、健康数据同步、IoT设备通信等场景
---

# 低功耗蓝牙(BLE)开发技能

## 功能描述

本技能提供低功耗蓝牙(BLE)的完整开发能力，涵盖设备发现(BLE扫描与广播)和GATT连接数据传输两大核心功能：

**BLE设备发现**：扫描周边BLE广播报文发现目标设备，或发送广播报文让其他设备发现本机。支持API version 15+多路扫描(ble.createBleScanner)和API version 11+多路广播(ble.startAdvertising)，可同时管理多个扫描/广播流程。

**GATT连接与数据传输**：基于通用属性协议(GATT)实现设备间连接和双向数据通信。GATT是BLE的核心协议，定义了基于服务(Service)、特征值(Characteristic)和描述符(Descriptor)的通信机制。支持客户端(主动发起连接、读写特征值、接收通知)和服务端(注册服务、响应读写、发送通知)两种角色。

## 使用场景

### 触发词
- "BLE扫描" / "蓝牙扫描" - 扫描周边BLE设备
- "BLE广播" / "蓝牙广播" - 发送BLE广播报文
- "GATT连接" / "BLE连接" - 建立GATT连接
- "特征值读写" - 读写BLE特征值数据
- "BLE客户端" / "BLE服务端" - GATT角色
- "低功耗蓝牙通信" - BLE数据传输
- "查找设备" / "设备发现" - BLE设备发现

### 能做
- 扫描周边BLE设备并获取设备地址、广播数据、RSSI信号强度
- 发送BLE广播报文实现设备被发现(支持多路广播启停)
- 管理多路BLE扫描(API 15+)和多路广播(API 11+)
- 创建GATT客户端发起连接、服务发现、读写特征值和描述符
- 创建GATT服务端注册服务、响应读写请求、发送特征值通知
- 监听连接状态变化和特征值变化通知
- 断开连接并释放资源

### 绝不做
- 不处理经典蓝牙连接(仅限BLE)
- 不处理非BLE类型的蓝牙设备
- 不生成超出31字节长度的广播报文
- 不在未连接状态下进行GATT读写操作
- 不操作未包含在服务发现结果中的特征值或描述符
- 不替代权限申请流程(需用户自行申请ACCESS_BLUETOOTH)
- 不硬编码敏感数据(设备地址、密钥)

### 补充
- BLE扫描推荐API version 15+(createBleScanner)，广播推荐API version 11+(startAdvertising)
- 客户端需先扫描获取服务端设备地址，服务端需先发送可连接广播才能被发现
- GATT读写操作必须在连接成功和服务发现完成后进行
- 特征值变化通知需使能Client Characteristic Configuration描述符(UUID: 00002902-0000-1000-8000-00805F9B34FB)
- 同时最多支持7个BLE设备GATT连接，连接超时30秒需主动断开
- 扫描和广播消耗蓝牙硬件资源，需及时停止

## 调用规范和规则

### 输入约束
- 权限要求：必须申请ohos.permission.ACCESS_BLUETOOTH权限
- 设备地址格式：XX:XX:XX:XX:XX:XX(如"11:22:33:44:55:66")
- UUID格式：标准UUID(如"00001888-0000-1000-8000-00805f9b34fb")
- 广播报文长度：advertisingData和advertisingResponse均不超过31字节
- 特征值数据：ArrayBuffer类型，最大512字节
- 描述符数据：ArrayBuffer类型，最大512字节
- 扫描过滤器数量：建议单个应用不超过3个

### 执行约束
- 扫描建议设置持续时间，避免无限扫描消耗资源
- 广播duration>0时自动停止，=0时持续发送
- GATT连接超时30秒需主动断开
- 服务发现必须在连接成功后进行，读写必须在服务发现后进行
- 特征值通知使能前必须先订阅BLECharacteristicChange事件
- 断开连接后必须调用close方法释放资源
- 扫描模式：SCAN_MODE_LOW_POWER(低功耗)或SCAN_MODE_BALANCED(平衡)
- 匹配模式：MATCH_MODE_AGGRESSIVE(激进)或MATCH_MODE_STICKY(粘性)
- 回调函数中禁止执行耗时超过100ms的操作

### 内容约束
- 禁止携带设备名(includeDeviceName=true)导致广播报文超31字节
- 禁止使用无效的广播标识ID(advertisingId)
- 禁止在未停止扫描的情况下再次发起扫描(API 14及以前)
- 禁止混用不同API版本的扫描/广播接口
- 禁止在未连接状态下调用GATT读写API
- 禁止操作不存在的特征值或描述符
- 禁止使用未注册的服务UUID
- 必须校验服务发现结果包含所需的服务和特征值

### 降级约束
- 扫描失败：检查蓝牙开关、权限申请、过滤条件是否过严
- 广播失败：检查报文长度是否超31字节、广播资源是否达上限
- 连接失败：检查设备状态和权限，提供重试机制
- 服务发现失败：断开连接，提示服务端不支持所需服务
- 读写超时：取消操作并提供重试选项
- 特征值通知使能失败：使用轮询读取作为替代方案
- 权限不足：引导用户到设置页面申请ACCESS_BLUETOOTH权限

## 调用流程和步骤

### 步骤1：申请权限和导入模块

**前置校验**：检查ACCESS_BLUETOOTH权限是否已申请、蓝牙是否已开启、设备是否支持BLE功能。

**权限声明**(module.json5)：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "$string:bluetooth_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```

**导入模块**：
```typescript
import { ble, constant } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 步骤2：BLE扫描流程(API 15+)

**核心步骤**：创建扫描实例 → 订阅BLEDeviceFind → 构造过滤器和参数 → startScan → 处理结果 → stopScan。

```typescript
// 1.创建扫描实例并订阅结果
let bleScanner: ble.BleScanner = ble.createBleScanner();

function onReceiveEvent(scanReport: ble.ScanReport) {
  if (scanReport.scanResult.length > 0) {
    console.info('Device found: ' + scanReport.scanResult[0].deviceId);
    // 可解析广播数据: scanReport.scanResult[0].data, rssi等
  }
}
bleScanner.on('BLEDeviceFind', onReceiveEvent);

// 2.构造过滤条件和扫描参数
let scanFilter: ble.ScanFilter = {
  manufactureId: 4567,
  manufactureData: new Uint8Array([1, 2, 3, 4]).buffer,
  manufactureDataMask: new Uint8Array([0xFF, 0xFF, 0xFF, 0xFF]).buffer
};
let scanOptions: ble.ScanOptions = {
  interval: 0,
  dutyMode: ble.ScanDuty.SCAN_MODE_LOW_POWER,
  matchMode: ble.MatchMode.MATCH_MODE_AGGRESSIVE
};

// 3.发起扫描
try {
  bleScanner.startScan([scanFilter], scanOptions);
  console.info('startScan success');
} catch (err) {
  console.error('errCode: ' + (err as BusinessError).code);
}

// 4.停止扫描并释放
bleScanner.off('BLEDeviceFind', onReceiveEvent);
bleScanner.stopScan();
```

### 步骤3：BLE广播流程(API 11+)

**核心步骤**：订阅advertisingStateChange → 构造AdvertisingParams → startAdvertising获取advHandle → enable/disableAdvertising管理 → stopAdvertising释放。

```typescript
// 1.订阅广播状态变化
function onAdvStateChange(data: ble.AdvertisingStateChangeInfo) {
  console.info('Advertising state: ' + JSON.stringify(data));
}
ble.on('advertisingStateChange', onAdvStateChange);

// 2.构造广播参数(注意:数据和响应均不超过31字节)
let advertisingParams: ble.AdvertisingParams = {
  advertisingSettings: { interval: 160, txPower: 0, connectable: true },
  advertisingData: {
    serviceUuids: ["00001888-0000-1000-8000-00805f9b34fb"],
    manufactureData: [{
      manufactureId: 4567,
      manufactureValue: new Uint8Array([1, 2, 3, 4]).buffer
    }],
    serviceData: [],
    includeDeviceName: false // 设备名易导致超31字节
  },
  advertisingResponse: { serviceUuids: [], manufactureData: [], serviceData: [] },
  duration: 0 // >0则定时自动停止
};

// 3.启动广播并获取标识
let advHandle = 0xFF;
ble.startAdvertising(advertisingParams, (err, outAdvHandle) => {
  if (err) { console.error('startAdvertising failed: ' + err.code); return; }
  advHandle = outAdvHandle;
  console.info('advHandle: ' + advHandle);
});

// 4.停止并释放资源
ble.stopAdvertising(advHandle, (err) => {
  if (err) { console.error('stopAdvertising failed: ' + err.code); return; }
  console.info('stopAdvertising success');
});
ble.off('advertisingStateChange', onAdvStateChange);
```

### 步骤4：GATT客户端流程

**核心步骤**：创建实例 → 订阅连接状态 → connect → 服务发现getServices → 读写特征值 → 使能通知 → disconnect+close。

```typescript
let device = 'XX:XX:XX:XX:XX:XX';
let gattClient: ble.GattClientDevice = ble.createGattClientDevice(device);
let connectState: constant.ProfileConnectionState = constant.ProfileConnectionState.STATE_DISCONNECTED;

// 1.订阅连接状态，连接成功后触发服务发现
gattClient.on('BLEConnectionStateChange', (state: ble.BLEConnectionChangeState) => {
  connectState = state.state;
  if (state.state === constant.ProfileConnectionState.STATE_CONNECTED) {
    discoverServices();
  }
});

// 2.发起连接
gattClient.connect();

// 3.服务发现并校验所需服务
async function discoverServices() {
  let services = await gattClient.getServices();
  for (let service of services) {
    console.info('Service UUID: ' + service.serviceUuid);
    // 校验是否包含所需服务和特征值
  }
}

// 4.读取特征值
let charToRead: ble.BLECharacteristic = {
  serviceUuid: '00001810-0000-1000-8000-00805F9B34FB',
  characteristicUuid: '00001820-0000-1000-8000-00805F9B34FB',
  characteristicValue: new ArrayBuffer(0),
  descriptors: []
};
gattClient.readCharacteristicValue(charToRead).then((result: ble.BLECharacteristic) => {
  let value = new Uint8Array(result.characteristicValue);
  console.info('Read value: ' + Array.from(value).join(','));
}).catch((err: BusinessError) => {
  console.error('Read failed: ' + err.code);
});

// 5.写入特征值
let charToWrite: ble.BLECharacteristic = {
  serviceUuid: '00001810-0000-1000-8000-00805F9B34FB',
  characteristicUuid: '00001820-0000-1000-8000-00805F9B34FB',
  characteristicValue: new Uint8Array([1, 2, 3]).buffer,
  descriptors: []
};
gattClient.writeCharacteristicValue(charToWrite, ble.GattWriteType.WRITE, (err) => {
  if (err) { console.error('Write failed: ' + err.code); }
});

// 6.使能特征值变化通知(需先订阅再使能)
gattClient.on('BLECharacteristicChange', (char: ble.BLECharacteristic) => {
  let value = new Uint8Array(char.characteristicValue);
  console.info('Characteristic changed: ' + Array.from(value).join(','));
});
let notifyChar: ble.BLECharacteristic = {
  serviceUuid: '00001810-0000-1000-8000-00805F9B34FB',
  characteristicUuid: '00001820-0000-1000-8000-00805F9B34FB',
  characteristicValue: new ArrayBuffer(0),
  descriptors: [{
    serviceUuid: '00001810-0000-1000-8000-00805F9B34FB',
    characteristicUuid: '00001820-0000-1000-8000-00805F9B34FB',
    descriptorUuid: '00002902-0000-1000-8000-00805F9B34FB',
    descriptorValue: new ArrayBuffer(2)
  }]
};
gattClient.setCharacteristicChangeNotification(notifyChar, true, (err: BusinessError) => {
  if (err) { console.error('Enable notification failed: ' + err.code); }
});

// 7.断开连接并释放资源
gattClient.disconnect();
gattClient.off('BLEConnectionStateChange');
gattClient.off('BLECharacteristicChange');
gattClient.close();
```

### 步骤5：GATT服务端流程

**核心步骤**：createGattServer → addService添加服务 → 订阅characteristicRead/Write → sendResponse → notifyCharacteristicChanged → close。

```typescript
let gattServer: ble.GattServer = ble.createGattServer();
let connectedDevice = '';

// 1.添加服务(包含特征值和CCC描述符)
let serviceUuid = '00001810-0000-1000-8000-00805F9B34FB';
let characteristicUuid = '00001820-0000-1000-8000-00805F9B34FB';
let characteristicValue = new ArrayBuffer(2);

let gattService: ble.GattService = {
  serviceUuid: serviceUuid,
  isPrimary: true,
  characteristics: [{
    serviceUuid: serviceUuid,
    characteristicUuid: characteristicUuid,
    characteristicValue: characteristicValue,
    descriptors: [{
      serviceUuid: serviceUuid,
      characteristicUuid: characteristicUuid,
      descriptorUuid: '00002902-0000-1000-8000-00805F9B34FB',
      descriptorValue: new ArrayBuffer(2)
    }]
  }],
  includeServices: []
};
gattServer.addService(gattService);

// 2.订阅连接状态和读写请求
gattServer.on('connectionStateChange', (state: ble.BLEConnectionChangeState) => {
  if (state.state === constant.ProfileConnectionState.STATE_CONNECTED) {
    connectedDevice = state.deviceId;
  } else if (state.state === constant.ProfileConnectionState.STATE_DISCONNECTED) {
    connectedDevice = '';
  }
});

gattServer.on('characteristicRead', (request: ble.CharacteristicReadRequest) => {
  let response: ble.ServerResponse = {
    deviceId: request.deviceId, transId: request.transId,
    status: 0, offset: request.offset, value: characteristicValue
  };
  gattServer.sendResponse(response);
});

gattServer.on('characteristicWrite', (request: ble.CharacteristicWriteRequest) => {
  characteristicValue = request.value;
  if (request.needRsp) {
    gattServer.sendResponse({
      deviceId: request.deviceId, transId: request.transId,
      status: 0, offset: request.offset, value: new ArrayBuffer(0)
    });
  }
  // 特征值变化，发送通知
  let notifyChar: ble.NotifyCharacteristic = {
    serviceUuid: serviceUuid,
    characteristicUuid: characteristicUuid,
    characteristicValue: characteristicValue,
    confirm: false
  };
  gattServer.notifyCharacteristicChanged(connectedDevice, notifyChar);
});

// 3.关闭服务端并释放资源
gattServer.removeService(serviceUuid);
gattServer.off('connectionStateChange');
gattServer.off('characteristicRead');
gattServer.off('characteristicWrite');
gattServer.close();
```

### 步骤6：错误处理

```typescript
try {
  // BLE操作代码
} catch (err) {
  let error = err as BusinessError;
  switch (error.code) {
    case 201:
      console.error('权限被拒绝，请申请ACCESS_BLUETOOTH权限');
      break;
    case 401:
      console.error('参数无效，检查设备地址格式和UUID格式');
      break;
    case 801:
      console.error('设备不支持BLE功能');
      break;
    case 2900003:
      console.error('蓝牙未开启，请开启蓝牙开关');
      break;
    case 2900010:
      console.error('广播资源达上限，停止不必要的广播');
      break;
    case 2902054:
      console.error('广播数据超过31字节上限');
      break;
    default:
      console.error('操作失败: ' + error.code + ', ' + error.message);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | Permission denied | 申请ohos.permission.ACCESS_BLUETOOTH权限 |
| 401 | Invalid parameter | 检查参数类型、设备地址格式、UUID格式 |
| 801 | Capability not supported | 检查设备是否支持BLE功能 |
| 2900001 | Service stopped | 等待蓝牙服务恢复或重启蓝牙 |
| 2900003 | Bluetooth disabled | 开启蓝牙开关 |
| 2900009 | Operation failed | 检查操作流程和参数是否正确 |
| 2900010 | 广播资源达上限 | 停止不必要的广播释放资源 |
| 2900100 | Invalid UUID | 检查UUID格式是否符合标准 |
| 2900101 | Invalid adapter state | 睡眠蓝牙适配器状态后再操作 |
| 2900104 | GATT operation not permitted | 检查服务端是否支持该操作 |
| 2900105 | GATT operation not supported | 特征值不支持该操作类型 |
| 2902054 | 广播数据超长 | 减少广播报文数据，确保不超过31字节 |
| 2902055 | Invalid advertising id | 使用正确的广播标识ID |

## 编译和修复问题

### 环境要求
- HarmonyOS API version：10+(基础功能)，11+(广播)，15+(扫描)
- DevEco Studio：3.1+
- 权限要求：ohos.permission.ACCESS_BLUETOOTH
- 蓝牙状态：蓝牙必须开启

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.ConnectivityKit'
```
解决方法：确保SDK版本支持ConnectivityKit，检查build-profile.json5中compileApiVersion配置。

**问题2：API不存在**
```
Error: Property 'createBleScanner' does not exist on type 'ble'
```
解决方法：检查API版本，createBleScanner需API 15+，startAdvertising需API 11+。

**问题3：权限编译错误**
```
Error: Permission ohos.permission.ACCESS_BLUETOOTH not declared
```
解决方法：在module.json5中声明ACCESS_BLUETOOTH权限。

## 常见问题与解决方法

### Q1：扫描不到BLE设备
检查蓝牙开关是否开启、ACCESS_BLUETOOTH权限是否已申请、扫描过滤条件是否过严、目标设备是否正在发送BLE广播。可调整过滤器或延长扫描时间。

### Q2：广播启动失败
检查广播报文长度是否超过31字节(将includeDeviceName设为false)、广播资源是否达上限(停止不必要的广播)、权限是否已申请。

### Q3：GATT连接失败
校验设备地址格式是否正确、检查蓝牙开关和权限、确认服务端已发送可连接广播、提供重试机制。

### Q4：服务发现失败
确保连接状态为STATE_CONNECTED、等待连接成功后再调用getServices、检查服务端是否已添加所需服务。若服务端不支持所需服务，断开连接并提示。

### Q5：特征值读写失败
确认特征值在服务发现结果中、检查服务端是否订阅了读写事件、设置合理超时时间(建议5秒)、提供取消和重试选项。

### Q6：特征值通知不生效
先订阅BLECharacteristicChange事件再调用setCharacteristicChangeNotification使能、检查特征值包含CCC描述符(UUID 00002902)、特征值需支持notify属性。降级方案：使用轮询读取。

### Q7：断开连接后资源未释放
断开连接后必须调用close方法、取消所有已订阅事件、将GattClientDevice/GattServer实例设为undefined、检查是否有未清理的定时器。

## 参考文档

- [BLE设备查找开发指南](references/ble-development-guide.md) - BLE扫描和广播官方开发指南
- [蓝牙BLE API参考](references/js-apis-bluetooth-ble.md) - BLE模块完整API参考(扫描、广播、GATT)
- [GATT连接开发指南](references/api-guide.md) - GATT客户端和服务端开发指南

## 完整示例代码

- [BLE扫描管理器](assets/BleScanManager.ets) - 完整BLE扫描流程和广播数据解析
- [BLE广播管理器](assets/BleAdvertisingManager.ets) - 完整BLE广播流程管理
- [GATT客户端示例](assets/gatt-client-example.ets) - 客户端连接、服务发现、读写、通知
- [GATT服务端示例](assets/gatt-server-example.ets) - 服务端注册服务、读写响应、通知发送
- [配置文件示例](assets/module.json5) - 权限声明配置
