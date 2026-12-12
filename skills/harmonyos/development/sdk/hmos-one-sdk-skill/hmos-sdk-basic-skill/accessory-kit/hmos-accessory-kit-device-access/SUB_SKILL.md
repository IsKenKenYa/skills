---
name: hmos-accessory-kit-device-access
description: 配件接入能力+支持华为分享生态合作设备关联唤醒、系统服务关联、按需调度和安全授信管理+需申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限+适用于配件设备接入、配件管理、设备连接场景
---

# 配件接入开发技能

## 功能描述

本技能提供华为分享生态合作设备的接入管理能力，支持配件设备的关联唤醒、系统服务关联、按需调度和安全授信管理。通过Accessory Kit实现配件设备的发现、接入、连接、断开等全生命周期管理，支持蓝牙低功耗（BLE）和Wi-Fi连接方式，适用于智能配件、IoT设备等场景的快速接入和管理。

**核心能力**：
- 配件设备发现与接入
- 配件设备重命名
- 配件服务查询与管理
- 配件连接状态监听
- 配件主动连接与断开

## 使用场景

### 触发词
- "配件接入"
- "设备关联"
- "配件连接"
- "配件管理"
- "配件重命名"
- "查询配件"
- "移除配件"
- "Accessory Kit"

### 能做
- 接入华为分享生态合作设备
- 重命名已接入的配件设备
- 查询已关联的配件和服务信息
- 移除已关联的配件或服务
- 注册和取消配件连接状态监听器
- 主动建立或断开与配件的连接

### 绝不做
- 不支持非华为分享生态合作设备的接入
- 不支持未申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限的应用
- 不支持超出生态合作企业范围的配件接入
- 不直接处理配件设备间的数据通信（需配合其他Kit使用）

### 补充
- 需申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限（受限开放，仅支持部分生态合作企业应用）
- 依赖蓝牙低功耗（BLE）广播、BLE连接和Wi-Fi连接能力
- 配件接入状态变化通过回调函数通知应用
- 建议配合Share Kit实现更高级的无感回传等功能

## 调用规范和规则

### 输入约束
- 配件设备必须是华为分享生态合作设备
- 应用必须已申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限
- BLE地址格式：有效的MAC地址格式
- 设备展示名称：最大长度不超过64字符
- 图片资源：PixelMap格式，建议尺寸不超过512x512像素

### 执行约束
- 配件接入操作最大耗时：30秒
- 回调函数执行时间：不超过5秒
- 连接监听器注册后，回调函数生命周期与应用一致
- BLE连接MTU大小：1-512字节
- 同时连接的配件数量：建议不超过10个

### 内容约束
- 禁止硬编码敏感信息（如accessoryId、bleAddress等）
- 禁止在回调函数中执行耗时操作
- 禁止阻塞主线程进行配件连接操作
- 禁止使用同步方式调用异步API

### 降级约束
- 权限不足：提示用户申请权限，提供申请流程指引
- 设备未发现：提示用户检查设备状态和连接方式
- 连接失败：自动重试3次，间隔5秒，仍失败则提示用户手动重连
- 超时处理：配件接入操作超过30秒自动取消，提示用户重试

## 调用流程和步骤

### 步骤1：权限申请与环境准备

**前置校验**：
1. 验证应用是否已申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限
2. 检查蓝牙和Wi-Fi功能是否可用
3. 确认配件设备已开启并处于可发现状态

**权限配置**：
```json
// 在module.json5中配置权限
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ALLOW_ACCESSORY_ACCESS",
        "reason": "$string:accessory_permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**参数准备**：
```typescript
import { accessoryAccessManager } from '@kit.AccessoryKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 步骤2：配件设备接入

**完整示例代码**：
```typescript
// 1. 配置被唤醒应用的简要描述信息
let briefDesc: accessoryAccessManager.StringResourceInfo = {
  'bundleName': 'com.huawei.accessoryDemo',
  'moduleName': 'EntryAbility',
  'stringResourceId': $r('app.string.EntryAbility_desc').id
};

// 2. 定义唤醒方式的类型和被唤醒应用的信息
let wakeupInfo: accessoryAccessManager.WakeupInfo = {
  'wakeupType': accessoryAccessManager.WakeupType.START_ABILITY_BY_CALL,
  'bundleName': 'com.huawei.accessoryDemo',
  'abilityName': 'EntryAbility',
  'briefDesc': briefDesc
};

// 3. 定义关联的服务类型和参数
let serviceInfo: Array<accessoryAccessManager.ServiceInfo> = [
  {
    serviceName: accessoryAccessManager.ServiceName.PARTNER_APP_ACCESSORY_COLLABORATION,
    parameters: {
      serviceName: wakeupInfo
    }
  }
];

// 4. 创建配件设备展示图片
async function createPixelMap(): Promise<image.PixelMap> {
  const color: ArrayBuffer = new ArrayBuffer(96);
  let bufferArr: Uint8Array = new Uint8Array(color);
  for (let i = 0; i < bufferArr.length; i++) {
    bufferArr[i] = 0x80;
  }
  let opts: image.InitializationOptions = {
    editable: true,
    pixelFormat: image.PixelMapFormat.BGRA_8888,
    size: { height: 4, width: 6 },
    alphaType: image.AlphaType.UNPREMUL
  };
  return await image.createPixelMap(color, opts);
}

// 5. 定义配件信息并接入
async function showAccessoryPicker(): Promise<number> {
  try {
    const pixelMap = await createPixelMap();
    let items: Array<accessoryAccessManager.PickerItemInfo> = [
      {
        discoveryType: accessoryAccessManager.DiscoveryType.PARTNER_BLE_CONNECT,
        hasScreen: true,
        bleAddress: 'XX:XX:XX:XX:XX:XX',
        bleMtuSize: 512,
        productId: 'productId1',
        subProductId: 'subProductId',
        displayName: '智能配件设备',
        displayImage: pixelMap,
        requestAttachServiceInfo: serviceInfo
      }
    ];

    let accessoryManager = new accessoryAccessManager.AccessManager();
    let result: number = accessoryManager.showAccessPicker(items, 
      (event: accessoryAccessManager.AccessEventInfo) => {
        if (!event) {
          console.error('Accessory access event is null');
          return;
        }
        console.info('Accessory access event:', JSON.stringify(event));
        // 处理配件接入状态变化
        handleAccessEvent(event);
      }
    );
    
    console.info('showAccessPicker result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('showAccessoryPicker failed:', err.message);
    throw err as Error;
  }
}

// 处理配件接入状态事件
function handleAccessEvent(event: accessoryAccessManager.AccessEventInfo): void {
  // 根据event中的状态码处理不同的接入状态
  console.info('Accessory access status changed');
}
```

### 步骤3：配件设备管理

**重命名配件**：
```typescript
function renameAccessory(accessoryId: string, displayName: string): number {
  try {
    if (!accessoryId || !displayName) {
      throw new Error('Invalid accessoryId or displayName');
    }
    if (displayName.length > 64) {
      throw new Error('DisplayName length exceeds 64 characters');
    }
    
    let accessoryManager = new accessoryAccessManager.AccessManager();
    let result: number = accessoryManager.modifyDisplayName(accessoryId, displayName);
    console.info('renameAccessory result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('renameAccessory failed:', err.message);
    throw err as Error;
  }
}
```

**查询已关联配件**：
```typescript
function queryAttachedServices(): Array<accessoryAccessManager.AttachServiceInfo> {
  try {
    let accessoryManager = new accessoryAccessManager.AccessManager();
    let resultArr: Array<accessoryAccessManager.AttachServiceInfo> = 
      accessoryManager.queryAttachedService();
    console.info('Query attached services:', resultArr.length);
    return resultArr;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('queryAttachedServices failed:', err.message);
    throw err as Error;
  }
}
```

**移除配件关联**：
```typescript
function detachAccessory(attachId: number): number {
  try {
    if (attachId < 0) {
      throw new Error('Invalid attachId');
    }
    
    let accessoryManager = new accessoryAccessManager.AccessManager();
    let result: number = accessoryManager.detachService(attachId, 
      (event: accessoryAccessManager.DetachServiceEvent) => {
        if (!event) {
          console.error('Detach service event is null');
          return;
        }
        console.info('Detach service event:', JSON.stringify(event));
      }
    );
    console.info('detachAccessory result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('detachAccessory failed:', err.message);
    throw err as Error;
  }
}
```

### 步骤4：配件连接管理

**注册连接监听器**：
```typescript
let connectionCallbacks: Map<number, (event: accessoryAccessManager.ChannelEventInfo) => void> = 
  new Map();

function registerConnection(attachId: number): number {
  try {
    if (attachId < 0) {
      throw new Error('Invalid attachId');
    }
    
    let connectManager = new accessoryAccessManager.ConnectManager();
    let callback = (event: accessoryAccessManager.ChannelEventInfo) => {
      if (!event) {
        console.error('Connection event is null');
        return;
      }
      console.info('Connection event:', JSON.stringify(event));
      handleConnectionEvent(event);
    };
    
    connectionCallbacks.set(attachId, callback);
    let result: number = connectManager.registerConnectListener(attachId, callback);
    console.info('registerConnection result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('registerConnection failed:', err.message);
    throw err as Error;
  }
}

// 处理连接状态事件
function handleConnectionEvent(event: accessoryAccessManager.ChannelEventInfo): void {
  // 根据event中的状态码处理不同的连接状态
  console.info('Connection status changed');
}
```

**主动连接配件**：
```typescript
function connectToAccessory(attachId: number): number {
  try {
    if (attachId < 0) {
      throw new Error('Invalid attachId');
    }
    
    let connectManager = new accessoryAccessManager.ConnectManager();
    let shareDesc: accessoryAccessManager.StringResourceInfo = {
      bundleName: "com.huawei.accessoryDemo",
      moduleName: "EntryAbility",
      stringResourceId: $r('app.string.EntryAbility_desc').id
    };
    
    let info: accessoryAccessManager.ConnectRequestInfo = {
      attachId: attachId,
      channelType: accessoryAccessManager.ChannelType.PARTNER_WIFI_CHANNEL,
      serviceDesc: shareDesc
    };
    
    let result: number = connectManager.connect(info);
    console.info('connectToAccessory result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('connectToAccessory failed:', err.message);
    throw err as Error;
  }
}
```

**断开配件连接**：
```typescript
function disconnectAccessory(attachId: number): number {
  try {
    if (attachId < 0) {
      throw new Error('Invalid attachId');
    }
    
    let connectManager = new accessoryAccessManager.ConnectManager();
    let result: number = connectManager.disconnect(attachId);
    
    // 取消监听器
    connectionCallbacks.delete(attachId);
    
    console.info('disconnectAccessory result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('disconnectAccessory failed:', err.message);
    throw err as Error;
  }
}
```

**取消连接监听器**：
```typescript
function unregisterConnection(attachId: number): number {
  try {
    if (attachId < 0) {
      throw new Error('Invalid attachId');
    }
    
    let connectManager = new accessoryAccessManager.ConnectManager();
    let result: number = connectManager.unregisterConnectListener(attachId);
    
    connectionCallbacks.delete(attachId);
    
    console.info('unregisterConnection result:', result);
    return result;
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error('unregisterConnection failed:', err.message);
    throw err as Error;
  }
}
```

### 步骤5：错误处理

**统一错误处理**：
```typescript
function handleAccessoryError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      console.error('Permission denied:', error.message);
      // 提示用户申请权限
      showPermissionDialog();
      break;
    case 401:
      console.error('Invalid parameter:', error.message);
      // 检查参数有效性
      validateParameters();
      break;
    case 801:
      console.error('Capability not supported:', error.message);
      // 提示设备不支持此功能
      showToast('设备不支持配件接入功能');
      break;
    case 17700001:
      console.error('Accessory not found:', error.message);
      // 提示用户检查设备状态
      showToast('未找到配件设备，请检查设备是否开启');
      break;
    case 17700002:
      console.error('Accessory connection failed:', error.message);
      // 自动重试或提示用户手动重连
      retryConnection();
      break;
    default:
      console.error('Unknown error:', error.message);
      showToast('操作失败，请重试');
  }
}
```

### 步骤6：降级处理

**权限不足降级方案**：
```typescript
async function checkAndRequestPermission(): Promise<boolean> {
  try {
    // 检查权限状态
    let hasPermission = await checkPermission('ohos.permission.ALLOW_ACCESSORY_ACCESS');
    if (hasPermission) {
      return true;
    }
    
    // 引导用户申请权限
    showPermissionApplyGuide();
    return false;
  } catch (error) {
    console.error('Permission check failed');
    return false;
  }
}

// 显示权限申请指引
function showPermissionApplyGuide(): void {
  // 跳转到权限申请页面或显示申请流程
  console.info('Please apply for ohos.permission.ALLOW_ACCESSORY_ACCESS permission');
}
```

**连接失败重试机制**：
```typescript
async function connectWithRetry(
  attachId: number, 
  maxRetries: number = 3, 
  retryDelay: number = 5000
): Promise<number> {
  let lastError: BusinessError = new Error('All connection attempts failed') as BusinessError;
  
  for (let i = 0; i < maxRetries; i++) {
    try {
      let result = connectToAccessory(attachId);
      console.info(`Connection succeeded on attempt ${i + 1}`);
      return result;
    } catch (error) {
      lastError = error as BusinessError;
      console.warn(`Connection attempt ${i + 1} failed:`, lastError.message);
      
      if (i < maxRetries - 1) {
        await new Promise<void>((resolve: () => void) => setTimeout(resolve, retryDelay));
      }
    }
  }
  
  // 重试失败，提示用户手动操作
  showManualConnectDialog();
  throw lastError as Error;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 检查是否已申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限，引导用户申请权限 |
| 401 | 参数无效 | 检查参数类型和取值范围，确保参数符合API规范 |
| 801 | 能力不支持 | 检查设备是否支持配件接入功能，提示用户更换设备 |
| 17700001 | 配件未找到 | 检查配件设备是否开启并处于可发现状态，确认BLE地址是否正确 |
| 17700002 | 配件连接失败 | 检查网络和蓝牙状态，自动重试或提示用户手动重连 |
| 17700003 | 配件接入超时 | 检查网络状态，优化接入流程，减少数据传输量 |
| 17700004 | 服务关联失败 | 检查服务配置是否正确，确认服务名称和参数 |
| 17700005 | 监听器注册失败 | 检查attachId是否有效，确认监听器未重复注册 |
| 17700006 | 监听器取消失败 | 检查attachId是否存在，确认监听器已注册 |

## 编译和修复问题

### 依赖声明

`@kit.AccessoryKit`、`@kit.ImageKit`、`@kit.BasicServicesKit` 等以 `@kit.` 为前缀的模块由 HarmonyOS SDK 提供，**不需要也不能**在 `oh-package.json5` 的 `dependencies` 中声明。这些 Kit 的类型声明位于：
- `OpenHarmony SDK`：`{DEVECO_SDK_HOME}/sdk/default/openharmony/ets/kits/@kit.*.d.ts`
- `HMS SDK`：`{DEVECO_SDK_HOME}/sdk/default/hms/ets/kits/@kit.*.d.ts`

`oh-package.json5` 只需保留 ArkTS 项目自身的依赖：
```json
{
  "modelVersion": "6.1.1",
  "dependencies": {
  },
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：6.1.1（API 24）或更高版本
- DevEco Studio：6.1.1 或更高版本
- API版本：24（HarmonyOS 6.1.1）或更高
- 设备要求：支持BLE和Wi-Fi功能
- 编译命令：`hvigorw --no-daemon assembleHap --mode module -p product=default`


### 常见编译问题

**问题1：权限未在 SDK 中预定义**
```
ERROR: 00303221 Configuration Error
Error Message: The ohos.permission.ALLOW_ACCESSORY_ACCESS permission under requestPermissions
must be a value that is predefined within the SDK or a custom one that you have included under definePermissions.
```
**原因**：受限权限 `ohos.permission.ALLOW_ACCESSORY_ACCESS` 未在当前 SDK 的权限清单中预定义，PreBuild 阶段会校验失败。
**解决方法**：在 `module.json5` 中通过 `definePermissions` 字段本地声明该权限，再在 `requestPermissions` 中请求：
```json5
{
  "module": {
    "definePermissions": [
      {
        "name": "ohos.permission.ALLOW_ACCESSORY_ACCESS",
        "grantMode": "user_grant",
        "availableLevel": "normal",
        "provisionEnable": true,
        "distributedSceneEnable": false,
        "description": "$string:accessory_permission_reason",
        "label": "$string:EntryAbility_label"
      }
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.ALLOW_ACCESSORY_ACCESS",
        "reason": "$string:accessory_permission_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```
> 生产环境应通过 ACL（Access Control List）申请该受限权限。

**问题2：throw 语句类型受限（arkts-limited-throw）**
```
ERROR: 10605087 ArkTS Compiler Error
Error Message: "throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
**原因**：`BusinessError` 是 `interface BusinessError<T = void> extends Error`，属于接口类型。ArkTS 严格模式只允许 `throw` 抛出 `Error` 类（含子类）的实例值，接口类型即便继承 `Error` 也不被认可。
**解决方法**：将 `throw err as Error;` 改为显式转 `Error` 类型再抛出：
```typescript
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`failed: ${err.message}`);
  throw err as Error;   // ✅ 显式转 Error
}
```
带重试的 `lastError` 同理：声明时初始化为非 null，抛出时也用 `as Error`。

**问题3：对象字面量无显式接口（arkts-no-untyped-obj-literals）**
```
ERROR: 10605038 ArkTS Compiler Error
Error Message: Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)
```
**原因**：`ServiceInfo.parameters` 字段如果用 `Record<string, WakeupInfo>`，对象字面量 `{ serviceName: wakeupInfo }` 无法匹配任何已声明接口。
**解决方法**：为 `parameters` 声明显式接口：
```typescript
export interface ServiceInfoParameters {
  serviceName: WakeupInfo;
}
export interface ServiceInfo {
  serviceName: ServiceName;
  parameters: ServiceInfoParameters;  // ✅ 显式接口
}
```

**问题4：自定义组件方法名与基类冲突**
```
ERROR: 10505001 ArkTS Compiler Error
Error Message: Property 'onDetach' in type 'AccessoryPage' is not assignable to the same property in base type 'CustomComponent'.
  Type '() => void' is not assignable to type '(callback: Callback<void, void>) => CommonAttribute'.
```
**原因**：ArkUI `CustomComponent`/`CommonAttribute` 已定义 `onAttach`、`onDetach`、`onAppear`、`onDisAppear`、`onSizeChange`、`onAreaChange`、`onVisibleChange` 等生命周期/链式方法，自定义组件方法不能与之同名。
**解决方法**：在自定义组件（`@Component struct`）中避免使用 `on*` 前缀命名业务方法，改用 `handle*`/`do*` 或具体业务名：
```typescript
// ❌ onDetach() { ... }
// ✅
handleDetach(): void { /* ... */ }
doDetach(): void { /* ... */ }
detachAccessory(): void { /* ... */ }
```

**问题5：promptAction.showToast 已废弃**
```
WARN: ArkTS:WARN ... 'showToast' has been deprecated.
```
**原因**：`@ohos.promptAction.showToast` 自 API 18 起废弃，推荐使用 `UIContext.PromptAction#showToast`。
**解决方法**：在自定义组件中使用 `getUIContext()` 获取上下文：
```typescript
// ❌ import { promptAction } from '@kit.ArkUI';
// ❌ promptAction.showToast({ message: '...' });

// ✅
this.getUIContext().getPromptAction().showToast({ message: '...', duration: 2000 });
```

**问题6：图片资源创建失败**
```
Error: Failed to create PixelMap
```
**解决方法**：
- 检查图片资源配置和权限
- 确认图片格式和大小符合规范
- 使用正确的image.createPixelMap API
- 确保 `InitializationOptions` 的 `pixelFormat`、`alphaType` 取合法枚举值

## ArkTS 严格模式适配要点

本技能所有代码必须通过 ArkTS 严格模式编译。除上文已列出的典型问题外，以下规则需在编写时一并遵守：

| 规则 | 触发条件 | 修复方式 |
|------|---------|---------|
| `arkts-limited-throw` | `throw` 非 `Error` 类实例 | `throw value as Error;` 或 `throw new Error(msg);` |
| `arkts-no-untyped-obj-literals` | 对象字面量未匹配显式接口 | 为该字面量声明 `interface`，字段类型显式化 |
| `arkts-no-noninferrable-arr-literals` | 数组元素类型无法推断（多由嵌套未定型对象引起） | 先为元素声明 interface，再用 `Array<T>` 显式标注 |
| `arkts-strict-typing` | 任何隐式 `any` | 所有变量、参数、返回值显式标注类型 |
| `arkts-no-any` | 使用 `any` | 改用 `unknown` + 类型守卫，或具体业务类型 |
| `arkts-no-union-boolean` | `string \| boolean` 等混合联合 | 拆分为多个变量或使用枚举 |
| 自定义组件命名冲突 | `@Component struct` 内方法名以 `on` 开头且与基类同名 | 改用 `handle`/`do` 前缀或业务名 |

**对象字面量字段键**：ArkTS 严格模式下，接口对象字面量的字段键**不需要**用引号包裹。下列两种写法等价，推荐无引号写法：
```typescript
// ✅ 推荐
const briefDesc: accessoryAccessManager.StringResourceInfo = {
  bundleName: 'com.huawei.accessoryDemo',
  moduleName: 'EntryAbility',
  stringResourceId: $r('app.string.EntryAbility_desc').id
};

// ⚠️ 兼容写法（带引号），仅在字段名为关键字时必须
const briefDesc2: accessoryAccessManager.StringResourceInfo = {
  'bundleName': 'com.huawei.accessoryDemo',
  'moduleName': 'EntryAbility',
  'stringResourceId': $r('app.string.EntryAbility_desc').id
};
```

**字段命名一致性**：业务类内部的私有字段必须与调用处统一命名。下面示例中字段名为 `accessManager`，调用处需用 `this.accessManager`，避免使用 `this.accessoryManager`（否则会触发 `Property 'accessoryManager' does not exist`）：
```typescript
export class AccessoryManager {
  private accessManager: accessoryAccessManager.AccessManager = new accessoryAccessManager.AccessManager();
  //                              ^^^^^^^^^^^^^^^^ 与下方一致
  showAccessoryPicker(/* ... */) {
    return this.accessManager.showAccessPicker(/* ... */);  // ✅ 字段名一致
  }
}
```

**带重试的连接抛错模式**：避免 `lastError: BusinessError | null`，初始化为非 null 的兜底 `Error`，循环结束后直接 `throw lastError as Error;`：
```typescript
async connectWithRetry(attachId: number, maxRetries: number = 3, retryDelay: number = 5000): Promise<number> {
  let lastError: BusinessError = new Error('All connection attempts failed') as BusinessError;
  for (let i = 0; i < maxRetries; i++) {
    try {
      return this.connectToAccessory(attachId);
    } catch (error) {
      lastError = error as BusinessError;
      if (i < maxRetries - 1) {
        await new Promise<void>((resolve: () => void) => setTimeout(resolve, retryDelay));
      }
    }
  }
  throw lastError as Error;
}
```

## 常见问题与解决方法

### Q1：配件接入失败，提示权限不足
**原因**：应用未申请ohos.permission.ALLOW_ACCESSORY_ACCESS权限或权限被拒绝
**解决方法**：
- 在module.json5中声明权限
- 检查应用是否为生态合作企业应用
- 引导用户手动授权
- 联系华为申请权限开放

### Q2：无法发现配件设备
**原因**：配件设备未开启、BLE未开启或设备不在范围内
**解决方法**：
- 检查配件设备是否开启并处于可发现状态
- 确认设备蓝牙功能已开启
- 检查BLE地址是否正确
- 确认设备距离在有效范围内

### Q3：配件连接频繁断开
**原因**：网络不稳定、BLE信号弱或设备电量不足
**解决方法**：
- 检查Wi-Fi和BLE连接状态
- 优化连接参数，减少数据传输频率
- 确认设备电量充足
- 实现自动重连机制

### Q4：回调函数未触发
**原因**：监听器未正确注册、attachId无效或应用已退出
**解决方法**：
- 确认监听器注册成功
- 检查attachId是否正确
- 确保应用在前台运行
- 检查是否有异常导致监听器被移除

### Q5：图片显示异常
**原因**：PixelMap资源未正确创建或图片格式不支持
**解决方法**：
- 检查图片资源路径和格式
- 确认图片大小不超过512x512像素
- 使用标准的图片格式（PNG、JPG等）
- 正确使用image.createPixelMap创建资源

## 输出结果报告

执行配件接入操作后输出以下信息：

```json
{
  "status": "success",
  "operation": "accessory_access",
  "accessoryInfo": {
    "accessoryId": "string",
    "displayName": "string",
    "attachId": "number",
    "connectionStatus": "connected | disconnected"
  },
  "attachedServices": [
    {
      "serviceName": "string",
      "attachId": "number",
      "status": "attached | detached"
    }
  ],
  "apiUsed": [
    "showAccessPicker",
    "modifyDisplayName",
    "queryAttachedService",
    "registerConnectListener",
    "connect"
  ],
  "timestamp": "2024-01-01T00:00:00Z"
}
```

## 参考文档

- [配件接入开发指导](references/accessory-dev-guides.md)
- [API参考文档](references/accessory-accessoryaccessmanager.md)

## 完整示例代码

- [ArkTS示例代码-配件接入](assets/accessory_access_example.ets)
- [ArkTS示例代码-配件连接](assets/accessory_connection_example.ets)
- [配置文件示例](assets/module.json5)
