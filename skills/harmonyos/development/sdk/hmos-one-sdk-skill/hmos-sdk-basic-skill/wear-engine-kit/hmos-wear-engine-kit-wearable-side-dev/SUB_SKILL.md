---
name: hmos-wear-engine-kit-wearable-side-dev
description: 穿戴侧应用开发技能，整合已连接对端设备查询（获取设备标识、名称、型号、操作系统类型等信息）和穿戴设备应用间P2P消息与文件传输（支持消息发送、文件传输、应用拉起，消息长度最大4096字节，文件大小最大100MB），适用于穿戴设备应用开发的设备发现、选择和通信场景
---

# 已连接对端设备查询技能

## 功能描述

本技能提供查询用户在穿戴侧已连接的对端设备列表的能力，支持获取设备的详细信息，包括设备随机唯一标识符、设备类型、设备名称、软件版本号、设备型号、是否为智能表以及操作系统类型。建议开发者在使用Wear Engine其他API接口前先实现该接口功能，从已连接的对端设备列表中选定设备进行后续通信。

## 使用场景

### 触发词
- "查询已连接设备"
- "获取穿戴设备列表"
- "获取对端设备"
- "设备发现"
- "选择穿戴设备"

### 能做
- 查询当前已连接且支持wearEngine能力集的穿戴设备列表
- 获取设备的基本信息（设备ID、名称、型号、软件版本等）
- 查询设备的操作系统类型（HarmonyOS/iOS/其他）
- 查询设备是否为智能手表
- 为后续的设备通信、传感器数据获取等功能提供目标设备选择

### 绝不做
- 不处理设备连接/断开连接事件（需要使用其他Monitor API）
- 不获取设备的实时传感器数据
- 不进行设备间的消息通信或文件传输
- 不查询设备的详细硬件能力（需使用isWearEngineCapabilitySupported等接口）

### 补充
- 仅支持Stage模型
- 仅支持Phone和Tablet设备，在其他设备类型中会返回801错误码
- 需要先申请Wear Engine服务并授权
- 需要用户使用HUAWEI ID登录
- 需要用户同意隐私协议

## 调用规范和规则

### 输入约束
- 应用上下文：必须提供有效的Context对象（支持connectServiceExtensionAbility方法）
- 权限要求：需要申请Wear Engine服务权限
- 账户要求：用户必须使用HUAWEI ID登录
- 隐私要求：用户必须同意隐私协议

### 执行约束
- 最大耗时：网络请求超时时间通常为30秒
- API调用频次：无明确限制，但建议避免频繁调用
- 异步模式：使用Promise异步回调

### 内容约束
- 禁止生成：不生成设备连接/断开监听代码
- 禁止使用高危函数：无特殊限制
- 禁止操作：不修改设备系统设置

### 降级约束
- 网络失败：提示用户检查网络连接并重试
- 无设备连接：提示用户先连接穿戴设备
- 权限不足：引导用户授予相应权限
- 未登录：引导用户使用HUAWEI ID登录

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用已申请 Wear Engine 服务
2. 确认用户已使用 HUAWEI ID 登录
3. 确认用户已同意隐私协议
4. 确认运行设备为 Phone 或 Tablet
5. 确认 `module.json5` 中 `deviceTypes` 包含 `["phone", "tablet"]`，并在 `EntryAbility` 下配置 `client_id` metadata（否则可能触发 1008509999 内部错误）：
```json5
// module.json5
"abilities": [
  {
    "name": "EntryAbility",
    // ...
    "metadata": [
      { "name": "client_id", "value": "YOUR_CLIENT_ID" }  // 替换为 AGC 申请的真实 client_id
    ]
  }
]
```

**参数准备**：
```typescript
// 导入必要模块
import { wearEngine } from '@kit.WearEngine';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

// 声明目标设备变量
let targetDevice: wearEngine.Device | undefined = undefined;
```

### 步骤2：获取DeviceClient对象

**示例代码**：
```typescript
// 获取DeviceClient对象
// this.getUIContext().getHostContext() 表示应用上下文Context对象
let deviceClient: wearEngine.DeviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext());
console.info('Succeeded in getting device client.');
```

**说明**：
- 参数：context为应用上下文，必须是包含connectServiceExtensionAbility方法的Context
- 返回值：DeviceClient对象，用于调用设备相关API
- 错误码：
  - 401：参数错误（必填参数未指定或参数类型错误）
  - 801：能力不支持（非Phone/Tablet设备）
  - 1008509999：内部错误

### 步骤3：查询已连接设备列表

**示例代码**：
```typescript
// 调用getConnectedDevices方法，查询用户已连接的穿戴设备列表
deviceClient.getConnectedDevices().then((devices: wearEngine.Device[]) => {
  console.info(`Succeeded in getting deviceList, deviceList number is ${devices.length}`);
  
  // 检查设备列表是否为空
  if (devices.length === 0) {
    console.warn('No connected devices found.');
    return;
  }
  
  // 从已连接设备列表中选定需要通信的对端设备
  targetDevice = devices[0];
  console.info(`Succeeded in getting target device: ${targetDevice.name}`);
  
  // 查询对端设备的操作系统类型
  let osCategory: wearEngine.OsCategory | undefined = targetDevice.osCategory;
  console.info(`The osCategory of target device is ${osCategory}`);
  
}).catch((error: BusinessError) => {
  // 处理调用失败时捕获到的异常
  console.error(`Failed to get deviceList. Code is ${error.code}, message is ${error.message}`);
});
```

**说明**：
- 返回值：Promise<Device[]>，返回已连接设备数组
- Device对象包含的属性：
  - randomId: string - 设备随机唯一标识符（每次绑定自动生成）
  - category: DeviceCategory - 设备类型（DEFAULT/WATCH/BAND/OTHER_DEVICES）
  - name: string - 设备名称
  - softwareVersion: string - 设备软件版本号
  - model: string - 设备型号
  - isSmartWatch: boolean - 是否为智能表
  - osCategory: OsCategory - 操作系统类型（HARMONYOS/IOS/OTHER_OS，API版本5.1.0+）

### 步骤4：错误处理

```typescript
// 完整的错误处理代码
async function queryConnectedDevices(): Promise<void> {
  try {
    // 获取DeviceClient
    let deviceClient: wearEngine.DeviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext());
    
    // 查询设备列表
    const devices: wearEngine.Device[] = await deviceClient.getConnectedDevices();
    
    if (devices.length === 0) {
      console.warn('No connected devices found. Please connect a wearable device first.');
      return;
    }
    
    // 选择目标设备
    const targetDevice = devices[0];
    console.info(`Target device found: ${targetDevice.name}, OS: ${targetDevice.osCategory}`);
    
  } catch (error) {
    const businessError = error as BusinessError;
    
    switch (businessError.code) {
      case 1008500001:
        console.error('Network error. Please check network connection.');
        break;
      case 1008500004:
        console.error('App has not applied for the Wear Engine service.');
        break;
      case 1008500006:
        console.error('User privacy is not agreed.');
        break;
      case 1008500008:
        console.error('Account error. Please login with HUAWEI ID.');
        break;
      case 1008500009:
        console.error('Account error. Failed to obtain account information.');
        break;
      case 1008509999:
        console.error('Internal error. Please try again later.');
        break;
      default:
        console.error(`Unknown error. Code: ${businessError.code}, Message: ${businessError.message}`);
    }
  }
}
```

### 步骤5：降级处理

```typescript
// 降级处理代码
async function queryDevicesWithFallback(): Promise<void> {
  try {
    // 尝试获取设备列表
    const deviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext());
    const devices = await deviceClient.getConnectedDevices();
    
    if (devices.length > 0) {
      // 成功获取设备列表
      console.info(`Found ${devices.length} connected device(s).`);
      return;
    }
    
    // 设备列表为空的降级处理
    console.warn('No devices connected. Available actions:');
    console.warn('1. Check if Bluetooth is enabled');
    console.warn('2. Pair and connect a wearable device');
    console.warn('3. Ensure the device supports Wear Engine capabilities');
    
  } catch (error) {
    const businessError = error as BusinessError;
    
    // 根据错误类型提供降级方案
    if (businessError.code === 1008500001) {
      // 网络错误降级
      console.warn('Network unavailable. Please check your network connection and retry.');
    } else if (businessError.code === 1008500008 || businessError.code === 1008500009) {
      // 账户错误降级
      console.warn('Please login with HUAWEI ID to use this feature.');
    } else {
      // 其他错误降级
      console.warn('Failed to query devices. Please try again later.');
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。可能原因：1. 必填参数未指定；2. 参数类型错误 | 检查参数类型和必填参数是否正确 |
| 801 | 能力不支持 | 确认设备类型为Phone或Tablet |
| 1008500001 | 网络错误，网络不可用 | 检查网络连接状态，提示用户检查网络设置 |
| 1008500004 | 应用未申请Wear Engine服务 | 引导开发者申请Wear Engine服务 |
| 1008500006 | 用户隐私未同意 | 引导用户同意隐私协议 |
| 1008500008 | 账户错误，用户未使用HUAWEI ID登录 | 引导用户使用HUAWEI ID登录 |
| 1008500009 | 账户错误，获取HUAWEI ID账户信息失败 | 提示用户检查账户状态并重试 |
| 1008509999 | 内部错误 | 记录日志并提示用户稍后重试 |

## 编译和修复问题

### 依赖声明

`@kit.WearEngine`、`@kit.BasicServicesKit`、`@kit.AbilityKit`、`@kit.PerformanceAnalysisKit` 均为 HarmonyOS 系统 Kit，随 SDK 提供并通过 `import { wearEngine } from '@kit.WearEngine'` 语法直接引用，**无需在 `oh-package.json5` 的 dependencies 中声明**。模块级 `entry/oh-package.json5` 只需保留业务/测试依赖（如 `@ohos/hypium`）：

```json5
// entry/oh-package.json5
{
  "name": "entry",
  "version": "1.0.0",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12) 及以上；`Device.osCategory` 属性需 5.1.0(18) 及以上
- 开发环境：DevEco Studio 5.0.0 及以上（实测 DevEco Studio 6.1.1 / API 24 可用）
- 目标设备：Phone、Tablet（`module.json5` 的 `deviceTypes` 需配置 `["phone", "tablet"]`，其他设备类型调用返回 801）
- API 版本：基础接口 API 12 及以上；`osCategory` 属性 API 18 及以上
- 模型约束：仅支持 Stage 模型

### 构建与验证命令

避免在 IDE 外手动调用 hvigor：

构建产物路径：
- HAP：`entry/build/default/outputs/default/entry-default-unsigned.hap`（未配置签名时为 unsigned）
- App：`build/outputs/default/<appName>-default-unsigned.app`

> 未配置 `signingConfigs` 时构建仍可成功并产出 unsigned 产物，仅出现 WARN：`Will skip sign 'hos_hap'`，不影响编译验证。

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.WearEngine'
```
**解决方法**：
1. 确认 HarmonyOS SDK 版本不低于 5.0.0(12)（`build-profile.json5` 中 `compatibleSdkVersion`）
2. 确认 `@kit.WearEngine` 为系统 Kit，**不要**写入 `oh-package.json5` 的 dependencies
3. 同步项目依赖：会自动执行 `ohpm install`

**问题2：getUIContext 方法未定义 / 字段初始化引用 this**
```
Error: 'this' cannot be referenced in a field initializer.
```
**解决方法**：ArkTS 严格模式禁止在成员字段初始化器中直接调用依赖 `this` 的方法。不要写 `private deviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext())`，改为在 `aboutToAppear()` 中初始化：
```typescript
private deviceClient: wearEngine.DeviceClient | null = null;
aboutToAppear(): void {
  this.deviceClient = wearEngine.getDeviceClient(this.getUIContext().getHostContext());
}
```

**问题3：await 后可空类型收窄丢失**
```
Error: Object is possibly 'null' / 'undefined'.
```
**解决方法**：ArkTS 中对可空字段做 `if (x === null) return;` 判空后，**跨 `await` 后类型会重新放宽为可空**。应在进入异步逻辑前将字段赋给局部 `const`：
```typescript
private async queryConnectedDevices(): Promise<void> {
  const client = this.deviceClient;            // 局部非空快照
  if (client === null) { return; }
  const devices = await client.getConnectedDevices();  // 跨 await 仍为非空
}
```

**问题4：Device 可选属性直接插值报错**
```
Error: Type 'string | undefined' is not assignable to type 'string'.
```
**解决方法**：`Device.name/model/softwareVersion/category/osCategory` 在接口中为可选属性，模板字符串插值或赋值给 `string` 类型时需用 `??` 兜底：`device.name ?? 'Unknown'`、`this.getOsCategoryText(device.osCategory)`。

**问题5：类型定义错误**
```
Error: Type 'Device' is not defined
```
**解决方法**：
1. 确保正确导入类型：`import { wearEngine } from '@kit.WearEngine'`
2. 使用完整类型名称：`wearEngine.Device`、`wearEngine.DeviceCategory`、`wearEngine.OsCategory`

**问题6：枚举可选参数比较**
**解决方法**：`category`/`osCategory` 为可选枚举，`switch` 前需同时判 `undefined` 与 `null`：`if (category === undefined || category === null) { return 'Unknown'; }`

## 常见问题与解决方法

### Q1：查询设备列表返回为空
**原因**：
- 没有设备连接
- 设备不支持Wear Engine能力集
- 蓝牙未开启

**解决方法**：
- 确认设备已通过蓝牙配对并连接
- 确认设备支持Wear Engine能力
- 检查设备蓝牙开关状态

### Q2：调用API时返回1008500008错误
**原因**：用户未使用HUAWEI ID登录

**解决方法**：
- 引导用户使用HUAWEI ID登录华为账号
- 确认账号状态正常

### Q3：调用API时返回1008500006错误
**原因**：用户未同意隐私协议

**解决方法**：
- 调用AuthClient.requestAuthorization申请权限
- 引导用户同意隐私协议

### Q4：如何选择目标设备
**原因**：设备列表可能包含多个设备，需要选择合适的设备

**解决方法**：
- 根据设备名称、型号筛选
- 根据设备类型（isSmartWatch）筛选
- 根据操作系统类型（osCategory）筛选
- 记录用户选择，下次优先使用

### Q5：如何判断设备是否支持特定能力
**原因**：不同设备支持的能力可能不同

**解决方法**：
- 使用device.isWearEngineCapabilitySupported查询WearEngine能力
- 使用device.isDeviceCapabilitySupported查询设备能力
- 在调用其他API前先查询能力支持情况

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "deviceCount": 1,
  "devices": [
    {
      "randomId": "xxxxx",
      "name": "HUAWEI WATCH",
      "category": "WATCH",
      "model": "WATCH-xxx",
      "softwareVersion": "5.0.0",
      "isSmartWatch": true,
      "osCategory": "HARMONYOS"
    }
  ],
  "apiUsed": [
    "wearEngine.getDeviceClient",
    "DeviceClient.getConnectedDevices"
  ]
}
```

## 参考文档

- [API开发指南](references/watch_query_connected_devices.md)
- [API参考说明](references/wearengine_api.md)

## 完整示例代码

- [ArkTS示例](assets/query_connected_devices.ets)
- [配置文件示例](assets/module.json5)
