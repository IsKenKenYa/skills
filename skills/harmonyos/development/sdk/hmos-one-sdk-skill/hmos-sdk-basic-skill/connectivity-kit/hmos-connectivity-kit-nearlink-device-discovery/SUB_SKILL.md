---
name: hmos-connectivity-kit-nearlink-device-discovery
description: 发起星闪扫描并发现正在发送星闪广播的外围设备，支持配置扫描过滤器和扫描模式，适用于设备发现和连接场景
---

# 发起星闪扫描技能

## 功能描述

本技能提供了HarmonyOS星闪（NearLink）扫描功能的完整实现方案，包括启动扫描、停止扫描、订阅扫描结果和取消订阅等核心功能。通过本技能，应用可以扫描到正在发送星闪广播的外围设备，并获取设备地址、名称、信号强度等信息。

**核心能力**：
- 启动星闪扫描，支持配置过滤器和扫描模式
- 订阅扫描结果，实时获取设备发现事件
- 解析扫描结果，提取设备信息、服务数据、厂商数据等
- 停止扫描和取消订阅，释放系统资源

**适用范围**：
- HarmonyOS 5.0.1(13) 及以上版本
- 支持星闪功能的设备
- 需要设备发现和连接的应用场景

**限制条件**：
- 必须申请 ohos.permission.ACCESS_NEARLINK 权限
- 星闪功能必须已打开
- 扫描过滤器至少配置一个有效条件

**典型场景**：
- 星闪设备发现和连接
- 星闪外设搜索
- 星闪广播数据解析

## 使用场景

### 触发词
- "发起星闪扫描"
- "扫描星闪设备"
- "NearLink扫描"
- "发现星闪设备"
- "搜索星闪外设"

### 能做
- 启动和停止星闪扫描
- 配置扫描过滤器（设备地址、名称、厂商ID等）
- 配置扫描模式（低功耗、均衡）
- 订阅和取消订阅扫描结果
- 解析广播数据（发现等级、服务数据、UUID、设备名称、厂商数据）
- 处理扫描结果和设备信息

### 绝不做
- 不处理设备连接功能（需要使用其他技能）
- 不处理广播发送功能
- 不处理数据传输功能
- 不支持高功耗扫描模式
- 不支持扫描结果持久化存储

### 补充
- 扫描过滤器必须至少配置一个有效条件，否则返回错误码401
- 可以配置多组过滤器，组间是"或"关系，组内是"与"关系
- 扫描结果中的地址为远端设备随机地址
- 建议在页面或组件销毁时取消订阅，避免内存泄漏

## 调用规范和规则

### 输入约束
- **扫描过滤器**：
  - 必须至少配置一个过滤条件
  - address: 格式为"XX:XX:XX:XX:XX:XX"
  - deviceName: 字符串长度[0, 30]
  - manufacturerId: 取值范围(0, 65535]
  - manufacturerData 和 manufacturerDataMask 长度必须一致
- **扫描选项**：
  - scanMode: 可选值为 SCAN_MODE_LOW_POWER（默认）或 SCAN_MODE_BALANCED
  - duration: 单位秒，取值范围[10, 60]，默认为全时段扫描

### 执行约束
- **权限要求**：必须申请 ohos.permission.ACCESS_NEARLINK 权限
- **系统状态**：星闪功能必须已打开
- **扫描时长**：建议设置合理的duration，避免长时间扫描耗电
- **回调处理**：回调函数中避免执行耗时操作

### 内容约束
- 禁止在回调函数中执行阻塞操作
- 禁止在回调函数中进行UI更新（需使用其他机制）
- 禁止重复订阅相同事件（会收到多次回调）
- 禁止在未停止扫描的情况下直接销毁页面

### 降级约束
- **权限不足**：提示用户授权，或引导用户到设置页面
- **星闪未开启**：提示用户打开星闪功能，或跳转到设置页面
- **扫描失败**：重试扫描或使用替代方案（如蓝牙扫描）
- **无设备发现**：延长扫描时间或调整过滤条件

## 调用流程和步骤

### 步骤1：权限申请和导入模块

**前置校验**：
1. 检查是否已申请 ohos.permission.ACCESS_NEARLINK 权限
2. 检查设备是否支持星闪功能
3. 检查星闪功能是否已开启

**导入模块**：
```typescript
import { scan } from '@kit.NearLinkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { abilityAccessCtrl, bundleManager, common } from '@kit.AbilityKit';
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
> 注意：获取 UIAbilityContext 时不要使用已废弃的 `getContext(this)`，请使用 `this.getUIContext().getHostContext() as common.UIAbilityContext`。

### 步骤2：定义扫描结果回调和解析函数

**完整代码**：
```typescript
// 广播数据类型常量定义
const SLE_ADV_DATA_TYPE_DISCOVERY_LEVEL = 0x01;
const SLE_ADV_DATA_TYPE_SERVICE_DATA_16BIT_UUID = 0x03;
const SLE_ADV_DATA_TYPE_SERVICE_DATA_128BIT_UUID = 0x04;
const SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_16BIT_SERVICE_UUIDS = 0x05;
const SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_128BIT_SERVICE_UUIDS = 0x06;
const SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_16BIT_SERVICE_UUIDS = 0x07;
const SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_128BIT_SERVICE_UUIDS = 0x08;
const SLE_ADV_DATA_TYPE_SHORTENED_LOCAL_NAME = 0x0A;
const SLE_ADV_DATA_TYPE_COMPLETE_LOCAL_NAME = 0x0B;
const SLE_ADV_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA = 0xFF;
const NEARLINK_UUID_16_BIT_LENGTH = 2;
const NEARLINK_UUID_128_BIT_LENGTH = 16;
const NEARLINK_MANUFACTURE_ID_LENGTH = 2;

// 定义扫描结果回调
let onReceiveEvent:(data: Array<scan.ScanResults>) => void = (data: Array<scan.ScanResults>) => {
  console.info('scan result addr:' + data[0].address + 'name:' + data[0].deviceName);
  parseScanResult(data[0].data);
};

// 按照数据类型解析扫描结果
function parseScanResult(data: ArrayBuffer) {
  let advData = new Uint8Array(data);
  if (advData.byteLength == 0) {
    console.info('nothing, adv data length is 0');
    return;
  }
  console.info('advData: ' + JSON.stringify(advData));
  
  let discoveryLevel: number = -1;
  let serviceData: Record<string, Uint8Array> = {};
  let standardUuids: string[] = [];
  let specificUuids: string[] = [];
  let localName: string = '';
  let manufactureSpecificData: Record<number, Uint8Array> = {};
  let curPos: number = 0;
  
  while (curPos < advData.byteLength) {
    let advDataType: number = advData[curPos++];
    let advDataLength: number = advData[curPos++];
    if (advDataLength == 0) {
      break;
    }
    switch (advDataType) {
      case SLE_ADV_DATA_TYPE_DISCOVERY_LEVEL:
        discoveryLevel = advData[curPos];
        console.info('Discovery Level: ' + discoveryLevel);
        break;
      case SLE_ADV_DATA_TYPE_SERVICE_DATA_16BIT_UUID:
        parseServiceData(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, serviceData);
        break;
      case SLE_ADV_DATA_TYPE_SERVICE_DATA_128BIT_UUID:
        parseServiceData(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, serviceData);
        break;
      case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
      case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
        parseServiceUuid(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, standardUuids);
        break;
      case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
      case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
        parseServiceUuid(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, specificUuids);
        break;
      case SLE_ADV_DATA_TYPE_SHORTENED_LOCAL_NAME:
      case SLE_ADV_DATA_TYPE_COMPLETE_LOCAL_NAME:
        let tmpName: Uint8Array = advData.slice(curPos, curPos + advDataLength);
        let decoder = util.TextDecoder.create('utf-8');
        localName = decoder.decodeToString(new Uint8Array(tmpName));
        console.info('Local Name: ' + localName);
        break;
      case SLE_ADV_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA:
        parseManufactureData(curPos, advDataLength, advData, manufactureSpecificData);
        break;
      default:
        break;
    }
    curPos += advDataLength;
  }
  
  console.info('Standard UUIDs: ' + JSON.stringify(standardUuids));
  console.info('Specific UUIDs: ' + JSON.stringify(specificUuids));
  console.info('Service Data: ' + JSON.stringify(serviceData));
  console.info('Manufacturer Data: ' + JSON.stringify(manufactureSpecificData));
}

// 解析服务数据信息
function parseServiceData(uuidLength: number, curPos: number, advDataLength: number,
  advData: Uint8Array, serviceData: Record<string, Uint8Array>) {
  let tmpUuid: Uint8Array = advData.slice(curPos, curPos + uuidLength);
  let uuid = getUuidFromUint8Array(uuidLength, tmpUuid);
  let tmpValue: Uint8Array = advData.slice(curPos + uuidLength, curPos + advDataLength);
  serviceData[uuid] = tmpValue;
  console.info('Service UUID: ' + uuid + ', Data length: ' + tmpValue.length);
}

// 解析服务标识列表
function parseServiceUuid(uuidLength: number, curPos: number, advDataLength: number,
  advData: Uint8Array, serviceUuids: string[]) {
  while (advDataLength > 0) {
    let tmpData: Uint8Array = advData.slice(curPos, curPos + uuidLength);
    serviceUuids.push(getUuidFromUint8Array(uuidLength, tmpData));
    advDataLength -= uuidLength;
    curPos += uuidLength;
  }
}

// 解析厂商自定义信息
function parseManufactureData(curPos: number, advDataLength: number,
  advData: Uint8Array, manufactureSpecificData: Record<number, Uint8Array>) {
  let manufactureId: number = (advData[curPos + 1] << 8) + advData[curPos];
  let tmpValue: Uint8Array = advData.slice(curPos + NEARLINK_MANUFACTURE_ID_LENGTH, curPos + advDataLength);
  manufactureSpecificData[manufactureId] = tmpValue;
  console.info('Manufacturer ID: ' + manufactureId + ', Data length: ' + tmpValue.length);
}

// 解析UUID
function getUuidFromUint8Array(uuidLength: number, uuidData: Uint8Array): string {
  let uuid: string = '';
  let temp: string = '';
  for (let i = uuidLength - 1; i > -1; i--) {
    temp += uuidData[i].toString(16).padStart(2, '0');
  }
  switch (uuidLength) {
    case NEARLINK_UUID_16_BIT_LENGTH:
      uuid = `37BEA880-FC70-11EA-B720-00000000${temp}`;
      break;
    case NEARLINK_UUID_128_BIT_LENGTH:
      uuid = `${temp.substring(0, 8)}-${temp.substring(8, 12)}-${temp.substring(12, 16)}-${temp.substring(16, 20)}-${temp.substring(20, 32)}`;
      break;
    default:
      break;
  }
  return uuid;
}
```

### 步骤3：订阅扫描结果

**示例代码**：
```typescript
try {
  scan.on('deviceFound', onReceiveEvent);
  console.info('Subscribe scan result success');
} catch (err) {
  let error = err as BusinessError;
  console.error('Subscribe failed, errCode: ' + error.code + ', errMessage: ' + error.message);
  // 错误处理
  handleScanError(error);
}
```

### 步骤4：配置扫描参数

**参数说明**：
```typescript
// 配置扫描过滤器1：按设备地址和名称过滤
let scanFilter1: scan.ScanFilters = {
  address: '11:22:33:44:AA:BB', // 期望扫描到的外围设备1的地址
  deviceName: 'deviceName1' // 期望扫描到的外围设备1的名称
};

// 配置扫描过滤器2：按设备地址和名称过滤
let scanFilter2: scan.ScanFilters = {
  address: '22:33:44:AB:CD:EF', // 期望扫描到的外围设备2的地址
  deviceName: 'deviceName2' // 期望扫描到的外围设备2的名称
};

// 配置扫描选项
let scanOptions: scan.ScanOptions = {
  scanMode: scan.ScanMode.SCAN_MODE_LOW_POWER, // 低功耗模式
  duration: 30 // 扫描持续30秒
};
```

**注意事项**：
- 扫描过滤器至少携带一个过滤条件，否则扫描过滤器无效
- 过滤器可以配置多组，组之间是"或"的关系
- 一组过滤器内的条件是"与"的关系
- address 和 deviceName 同时满足才会上报

### 步骤5：启动星闪扫描

**示例代码**：
```typescript
async function startNearLinkScan(): Promise<void> {
  try {
    await scan.startScan([scanFilter1, scanFilter2], scanOptions);
    console.info('Start scan success');
  } catch (err) {
    let error = err as BusinessError;
    console.error('Start scan failed, errCode: ' + error.code + ', errMessage: ' + error.message);
    // 错误处理
    handleScanError(error);
  }
}

// 调用扫描
startNearLinkScan();
```

### 步骤6：停止星闪扫描

**示例代码**：
```typescript
async function stopNearLinkScan(): Promise<void> {
  try {
    await scan.stopScan();
    console.info('Stop scan success');
  } catch (err) {
    let error = err as BusinessError;
    console.error('Stop scan failed, errCode: ' + error.code + ', errMessage: ' + error.message);
    // 错误处理
    handleScanError(error);
  }
}

// 停止扫描
stopNearLinkScan();
```

### 步骤7：取消订阅扫描结果

**示例代码**：
```typescript
function unsubscribeScanResult(): void {
  try {
    scan.off('deviceFound', onReceiveEvent);
    console.info('Unsubscribe scan result success');
  } catch (err) {
    let error = err as BusinessError;
    console.error('Unsubscribe failed, errCode: ' + error.code + ', errMessage: ' + error.message);
    // 错误处理
    handleScanError(error);
  }
}

// 取消订阅
unsubscribeScanResult();
```

### 步骤8：错误处理

**错误处理函数**：
```typescript
function handleScanError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      console.error('Permission denied. Please grant ACCESS_NEARLINK permission.');
      // 提示用户授权或引导到设置页面
      break;
    case 401:
      console.error('Invalid parameter. Please check scan filters and options.');
      // 检查过滤器配置是否正确
      break;
    case 801:
      console.error('Capability not supported. This device does not support NearLink.');
      // 提示设备不支持星闪功能
      break;
    case 1009700003:
      console.error('NearLink is off. Please turn on NearLink in Settings.');
      // 引导用户打开星闪功能
      break;
    case 1009700099:
      console.error('Operation failed. Please retry or check device status.');
      // 重试或检查设备状态
      break;
    default:
      console.error('Unknown error: ' + error.code + ', message: ' + error.message);
      break;
  }
}
```

### 步骤9：降级处理

**降级方案代码**：
```typescript
async function startScanWithFallback(): Promise<void> {
  try {
    // 首先尝试星闪扫描
    await scan.startScan([scanFilter1, scanFilter2], scanOptions);
    console.info('NearLink scan started successfully');
  } catch (nearLinkError) {
    let error = nearLinkError as BusinessError;
    console.warn('NearLink scan failed, trying fallback options');
    
    // 如果星闪不支持或未开启，可以尝试蓝牙扫描作为降级方案
    if (error.code === 801 || error.code === 1009700003) {
      console.info('Falling back to Bluetooth LE scan');
      // tryBluetoothScan(); // 调用蓝牙扫描函数
    } else {
      // 其他错误直接上报
      handleScanError(error);
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 可能原因 | 解决方法 |
|-------|------|---------|---------|
| 201 | Permission denied | 未申请 ACCESS_NEARLINK 权限 | 在module.json5中申请权限，并引导用户授权 |
| 401 | Invalid parameter | 扫描过滤器所有字段都未配置或参数格式错误 | 至少配置一个有效的过滤条件，检查参数格式 |
| 801 | Capability not supported | 设备不支持星闪功能 | 提示用户设备不支持，考虑使用蓝牙等替代方案 |
| 1009700003 | NearLink is off | 星闪开关未打开 | 引导用户到设置页面打开星闪功能 |
| 1009700099 | Operation failed | 系统内部处理出错或其他未知错误 | 重试操作或提交问题反馈 |

## 编译和修复问题

### 依赖声明

**module.json5**：
```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": [
      "default",
      "tablet"
    ],
    "abilities": [
      {
        "name": "EntryAbility",
        "srcEntry": "./ets/entryability/EntryAbility.ts",
        "description": "$string:EntryAbility_desc",
        "icon": "$media:icon",
        "label": "$string:EntryAbility_label",
        "startWindowIcon": "$media:startIcon",
        "startWindowBackground": "$color:start_window_background"
      }
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_NEARLINK",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": [
            "EntryAbility"
          ],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**oh-package.json5**：
> `@kit.NearLinkKit`、`@kit.BasicServicesKit`、`@kit.ArkTS` 均为系统 Kit，通过 `import { ... } from '@kit.xxx'` 直接导入即可，**不要**在 `oh-package.json5` 的 `dependencies` 中声明它们（它们不是 npm 包，声明会导致 `ohpm install` 解析失败）。模块级 `oh-package.json5` 的 `dependencies` 保持为空对象即可。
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
- **HarmonyOS SDK**：5.0.1(13) 及以上版本
- **DevEco Studio**：最新版本
- **设备要求**：支持星闪功能的设备

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.NearLinkKit'
```
**解决方法**：
- 检查HarmonyOS SDK版本是否为5.0.1(13)及以上
- 在DevEco Studio中更新SDK到最新版本
- 确保module.json5中正确配置了设备类型

**问题2：权限未生效**
```
Error: Permission denied (code: 201)
```
**解决方法**：
- 确保在module.json5中声明了 ohos.permission.ACCESS_NEARLINK 权限
- 对于系统应用，需要签名时包含该权限
- 对于普通应用，需要用户显式授权

**问题3：API不存在**
```
Error: Property 'startScan' does not exist on type 'typeof scan'
```
**解决方法**：
- 检查compileSdkVersion是否为API 13及以上
- 在build-profile.json5中配置正确的compileSdkVersion

### ArkTS 编译约束（实测 HarmonyOS 6.1.1 / API 24）

以下约束在 `CompileArkTS` 阶段会直接报错，开发时务必遵守：

**约束1：禁止 throw 接口类型对象（arkts-limited-throw）**
```
ERROR: 10605087 ArkTS Compiler Error
"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
`BusinessError` 是接口类型，`const error = err as BusinessError; throw error;` 会被拒绝。ArkTS 只允许抛出 `Error` 及其子类（class）的实例。
- 正确做法：在 catch 中处理错误后**不要 re-throw BusinessError**；如需把错误传递给调用方，推荐让方法返回 `Promise<boolean>` 并通过 `getLastError(): BusinessError | null` 暴露最近一次错误；或抛出 `new Error(...)` 的自定义子类。

**约束2：checkAccessToken 返回 Promise**
```
ERROR: 10505001 ArkTS Compiler Error
This comparison appears to be unintentional because the types 'Promise<GrantStatus>' and 'GrantStatus.PERMISSION_GRANTED' have no overlap.
```
- `atManager.checkAccessToken(tokenId, permission)` 在 API 24 返回 `Promise<GrantStatus>`，必须 `await`，不能当同步返回值比较。

**约束3：废弃 API 警告（arkts-no-deprecated）**
- `getContext(this)` 已废弃 → 改用 `this.getUIContext().getHostContext() as common.UIAbilityContext`
- 模块级 `promptAction.showToast(...)` 已废弃 → 改用 `this.getUIContext().getPromptAction().showToast(...)`
- 调用可能抛异常的函数（如 `showToast`、`requestPermissionsFromUser`）需用 `try-catch` 包裹，否则触发 `addTryCatch` 警告。

**约束4：扫描过滤器不得为空**
- `scan.startScan` 不允许所有 `ScanFilters` 都为空过滤器（字段全未配置），否则返回错误码 401。示例中的 `[{ address: '', deviceName: '' }]` 在运行时会被视为无效过滤器，必须至少配置一个真实过滤条件。

**约束5：oh-package.json5 不要声明系统 Kit**
- `@kit.NearLinkKit`、`@kit.BasicServicesKit`、`@kit.ArkTS`、`@kit.AbilityKit` 均为系统 Kit，通过 `import` 直接引入即可，写入 `dependencies` 会导致 `ohpm install` 失败。

## 常见问题与解决方法

### Q1：扫描不到任何设备
**原因**：
- 星闪功能未开启
- 附近没有正在发送星闪广播的设备
- 扫描过滤器配置过于严格

**解决方法**：
- 引导用户到设置页面打开星闪功能
- 确认附近有星闪设备正在发送广播
- 放宽扫描过滤条件，或尝试不使用过滤器

### Q2：收到重复的扫描结果
**原因**：
- 多次订阅了deviceFound事件
- 回调函数注册了多次

**解决方法**：
- 确保只订阅一次deviceFound事件
- 在重新订阅前，先调用off取消之前的订阅
- 使用标志位控制订阅状态

### Q3：扫描结果解析错误
**原因**：
- 广播数据格式不符合预期
- 解析逻辑存在问题

**解决方法**：
- 检查广播数据长度是否为0
- 使用try-catch包裹解析代码
- 参考示例代码中的解析逻辑进行修正

### Q4：扫描一段时间后停止
**原因**：
- 设置了duration参数，扫描时间到期
- 系统为节省电量自动停止扫描

**解决方法**：
- 如果需要持续扫描，可以不设置duration参数（默认全时段扫描）
- 监听扫描停止事件，在回调中重新启动扫描
- 考虑使用SCAN_MODE_LOW_POWER模式减少耗电

### Q5：应用切换到后台后扫描停止
**原因**：
- 系统限制后台扫描时长
- 后台功耗管控机制

**解决方法**：
- 在应用回到前台时重新启动扫描
- 考虑使用后台任务保持扫描
- 合理设置扫描时长，避免长时间后台扫描

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "nearlink_scan",
  "devices_found": [
    {
      "address": "11:22:33:44:AA:BB",
      "deviceName": "Device1",
      "rssi": -45,
      "isConnectable": true
    },
    {
      "address": "22:33:44:AB:CD:EF",
      "deviceName": "Device2",
      "rssi": -60,
      "isConnectable": false
    }
  ],
  "scan_duration": "30s",
  "scan_mode": "SCAN_MODE_LOW_POWER",
  "apiUsed": [
    "scan.startScan",
    "scan.stopScan",
    "scan.on('deviceFound')",
    "scan.off('deviceFound')"
  ],
  "permissions_required": [
    "ohos.permission.ACCESS_NEARLINK"
  ]
}
```

## 参考文档

- [API错误码](references/nearlink-error-code.md)

## 完整示例代码

- [ArkTS示例：完整的星闪扫描实现](assets/nearlink_scan_example.ets)（已适配 ArkTS 编译约束：不再 `throw` BusinessError，改用返回 `Promise<boolean>` + `getLastError()`；UI 使用 `getUIContext().getPromptAction()` 非废弃 API）
- [配置文件示例：权限声明](assets/module.json5)
