---
name: hmos-mechanic-kit-camera-tracking-guide
description: 控制机械体设备进行目标拍摄跟踪,支持人脸和物体自动跟踪功能,需API 20及以上版本且设备已连接,适用于智能拍摄、自动化视频录制场景
---

# 目标拍摄跟踪技能

## 功能描述

本技能实现HarmonyOS机械体设备的目标拍摄跟踪功能,通过Mechanic Kit提供的机械体设备控制器API,实现人脸和物体的自动化跟踪拍摄。支持设备连接状态管理、目标跟踪启用/禁用、跟踪状态监听和布局控制,为开发者构建自动化、智能化的拍摄解决方案提供完整实现方案。

**核心能力**:
- 设备连接状态动态管理
- 目标拍摄跟踪启用与控制
- 跟踪状态实时监听
- 摄像头跟踪布局获取

**技术特点**:
- 基于Mechanic Kit的机械体控制模块
- 支持便携式云台设备(GIMBAL_DEVICE)
- 自动识别人脸并进行跟踪拍摄
- 设备跟随目标自动旋转调整拍摄角度

## 使用场景

### 触发词
- "目标拍摄跟踪"
- "机械体设备跟踪"
- "云台自动跟踪"
- "人脸跟踪拍摄"
- "智能拍摄控制"

### 能做
- 实现机械体设备连接状态的监听和管理
- 启用/禁用摄像头目标跟踪功能
- 监听跟踪状态变化事件
- 获取和更新摄像头跟踪布局
- 管理已连接的机械体设备列表
- 处理设备连接/断开事件

### 绝不做
- 不支持API version 20以下版本
- 不处理未连接设备的目标跟踪操作
- 不支持非GIMBAL_DEVICE类型的机械体设备
- 不直接控制相机硬件参数
- 不处理超出Mechanic Kit范围的设备管理

### 补充
- 必须确保机械体设备已通过蓝牙与主设备连接
- 主设备相机驱动必须支持人脸检测功能
- 需将SDK更新到API 20或以上版本
- 支持多设备同时连接和管理

## 调用规范和规则

### 输入约束
- API版本要求: API version 20及以上
- 设备要求: 支持Mechanic Kit协议的机械体设备
- 连接要求: 机械体设备必须已通过蓝牙与主设备配对连接
- 相机要求: 主设备相机驱动必须支持人脸检测功能
- SDK要求: DevEco Studio SDK版本≥API 20

### 执行约束
- 最大设备连接数: 无明确限制(可多设备管理)
- 设备类型限制: 仅支持GIMBAL_DEVICE类型设备
- 调用频率限制: 状态监听回调触发频率由系统控制
- 最大操作耗时: 设备操作通常在毫秒级完成

### 内容约束
- 禁止生成: 不支持设备硬件参数的直接修改代码
- 禁止使用高危函数: 不允许直接调用底层硬件驱动接口
- 禁止操作: 不允许绕过Mechanic Kit API直接控制设备
- 代码规范: 必须使用try-catch捕获所有API调用异常

### 降级约束
- 设备未连接: 提示用户检查蓝牙连接状态并提供连接指南
- 功能不支持: 提示更换支持目标检测的相机驱动或设备
- 服务异常: 建议用户重启设备或重新建立连接
- 多设备冲突: 提供设备筛选逻辑,优先使用GIMBAL_DEVICE类型

## 调用流程和步骤

### 步骤1: 开发准备与导入

**前置校验**:
1. 确认SDK版本已更新到API 20或以上
2. 确认机械体设备支持Mechanic Kit协议
3. 确认主设备相机驱动支持人脸检测
4. 确认机械体设备已通过蓝牙配对连接

**导入模块**:
```typescript
import { mechanicManager } from '@kit.MechanicKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

> `BusinessError` 用于在 `catch` 中将 `unknown` 类型的异常转型为带 `code` 字段的业务错误,便于按 33300001/33300002/33300003 等错误码分支降级处理(见步骤3、步骤6)。

**权限配置**:
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "$string:reason_bluetooth",
        "usedScene": {
          "abilities": [ "EntryAbility" ],
          "when": "inuse"
        }
      }
    ]
  }
}
```

> `reason` 与 `usedScene` 字段需在 `module.json5` 中显式声明,并在 `resources/base/element/string.json` 中定义对应字符串资源(如 `reason_bluetooth`),否则权限声明校验可能告警。

### 步骤2: 管理设备连接状态

**获取已连接设备列表**:
```typescript
let savedMechanicIds: number[] = [];

try {
  const devices = mechanicManager.getAttachedMechDevices();
  console.info('Connected devices:', devices);
  
  devices.forEach(device => {
    console.info(`Device ID: ${device.mechId}`);
    console.info(`Device Name: ${device.mechName}`);
    console.info(`Device Type: ${device.mechDeviceType}`);
    
    // 筛选并保存GIMBAL_DEVICE类型设备ID
    if (device.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE) {
      savedMechanicIds.push(device.mechId);
      console.info(`GIMBAL_TYPE device saved ID: ${device.mechId}`);
    } else {
      console.info(`Skip non-gimbal devices: ${device.mechId}`);
    }
  });
  
  console.info('List of saved gimbal device IDs:', savedMechanicIds);
} catch (err) {
  console.error('Error getting attached devices:', err);
  // 错误码33300001: 服务异常,建议重启设备或重新连接
}
```

**监听设备连接状态变化**:
```typescript
const attachStateChangeCallback = (info: mechanicManager.AttachStateChangeInfo) => {
  if (info.state === mechanicManager.AttachState.ATTACHED) {
    console.info('Device attached:', info.mechInfo);
    handleDeviceAttached(info.mechInfo);
  } else if (info.state === mechanicManager.AttachState.DETACHED) {
    console.info('Device detached:', info.mechInfo);
    handleDeviceDetached(info.mechInfo);
  }
};

// 注册监听
mechanicManager.on('attachStateChange', attachStateChangeCallback);
```

**处理设备连接/断开事件**:
```typescript
function handleDeviceAttached(mechInfo: mechanicManager.MechInfo) {
  console.info(`New device is connected: ${mechInfo.mechName} (ID: ${mechInfo.mechId})`);
  
  // 仅保存GIMBAL_DEVICE类型设备
  if (mechInfo.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE) {
    savedMechanicIds.push(mechInfo.mechId);
  }
  
  // 执行设备连接后的初始化操作
  initDeviceTracking(mechInfo.mechId);
}

function handleDeviceDetached(mechInfo: mechanicManager.MechInfo) {
  console.info(`Device disconnected: ${mechInfo.mechName} (ID: ${mechInfo.mechId})`);
  
  // 从保存列表中移除设备ID
  savedMechanicIds = savedMechanicIds.filter(id => id !== mechInfo.mechId);
  
  // 执行设备断开后的清理操作
  cleanupDeviceTracking(mechInfo.mechId);
}
```

### 步骤3: 控制目标拍摄跟踪

**启用摄像头目标跟踪**:
```typescript
try {
  // 检查savedMechanicIds不为空,确保有可用设备
  if (savedMechanicIds.length === 0) {
    console.warn('No gimbal devices available');
    return;
  }
  
  // 检查当前跟踪状态
  const isEnabled = mechanicManager.getCameraTrackingEnabled();
  console.info('Current tracking status:', isEnabled);
  
  if (!isEnabled) {
    // 开启摄像头跟踪
    mechanicManager.setCameraTrackingEnabled(true);
    console.info('Camera tracking enabled successfully');
  }
} catch (err) {
  const message = err instanceof Error ? err.message : JSON.stringify(err);
  console.error(`Failed to enable camera tracking: ${message}`);
  
  // 错误处理: catch 的 err 为 unknown,转 BusinessError 取 code
  const code = (err as BusinessError).code;
  if (code === 33300002) {
    console.error('Device not connected. Please check Bluetooth connection.');
  } else if (code === 33300003) {
    console.error('Feature not supported. Camera driver does not support target detection.');
  }
}
```

**监听跟踪状态变化**:
```typescript
const trackingStateCallback = (eventInfo: mechanicManager.TrackingEventInfo) => {
  switch (eventInfo.event) {
    case mechanicManager.TrackingEvent.CAMERA_TRACKING_USER_ENABLED:
      console.info('The user has enabled camera tracking');
      handleTrackingEnabled();
      break;
      
    case mechanicManager.TrackingEvent.CAMERA_TRACKING_USER_DISABLED:
      console.info('The user has disabled camera tracking');
      handleTrackingDisabled();
      break;
      
    case mechanicManager.TrackingEvent.CAMERA_TRACKING_LAYOUT_CHANGED:
      console.info('Tracking layout has changed');
      handleLayoutChanged();
      break;
  }
};

// 注册跟踪状态监听
mechanicManager.on('trackingStateChange', trackingStateCallback);
```

**处理跟踪状态事件**:
```typescript
function handleTrackingEnabled() {
  console.info('Handling camera tracking enable events');
  // 更新UI状态显示跟踪已启用
  updateTrackingUI(true);
}

function handleTrackingDisabled() {
  console.info('Handling camera tracking disabled events');
  // 更新UI状态显示跟踪已禁用
  updateTrackingUI(false);
}

function handleLayoutChanged() {
  try {
    // 获取新的跟踪布局
    const newLayout = mechanicManager.getCameraTrackingLayout();
    console.info('New Tracking Layout:', newLayout);
    
    // 根据新布局更新UI显示
    updateLayoutUI(newLayout);
  } catch (err) {
    console.error('Failed to get new layout:', err);
  }
}

function updateTrackingUI(enabled: boolean) {
  // 更新UI显示跟踪状态
  console.info('Update tracking UI status:', enabled);
}

function updateLayoutUI(layout: mechanicManager.CameraTrackingLayout) {
  // 更新UI显示布局状态
  console.info('Update layout UI:', layout);
}
```

### 步骤4: 获取跟踪布局信息

**获取当前跟踪布局**:
```typescript
try {
  const layout = mechanicManager.getCameraTrackingLayout();
  console.info('Current tracking layout:', layout);
  
  // 根据布局类型处理
  switch (layout) {
    case mechanicManager.CameraTrackingLayout.DEFAULT:
      console.info('Using system default tracking layout');
      break;
    case mechanicManager.CameraTrackingLayout.LEFT:
      console.info('Using left-aligned layout');
      break;
    case mechanicManager.CameraTrackingLayout.MIDDLE:
      console.info('Using center-aligned layout');
      break;
    case mechanicManager.CameraTrackingLayout.RIGHT:
      console.info('Using right-aligned layout');
      break;
  }
} catch (err) {
  const message = err instanceof Error ? err.message : JSON.stringify(err);
  console.error(`Failed to get tracking layout: ${message}`);
  
  if ((err as BusinessError).code === 33300002) {
    console.error('Device not connected');
  }
}
```

### 步骤5: 取消监听与清理

**取消设备连接状态监听**:
```typescript
// 取消特定回调的监听
mechanicManager.off('attachStateChange', attachStateChangeCallback);

// 或取消所有attachStateChange监听
mechanicManager.off('attachStateChange');
```

**取消跟踪状态监听**:
```typescript
// 取消特定回调的监听
mechanicManager.off('trackingStateChange', trackingStateCallback);

// 或取消所有trackingStateChange监听
mechanicManager.off('trackingStateChange');
```

**禁用目标跟踪**:
```typescript
try {
  const isEnabled = mechanicManager.getCameraTrackingEnabled();
  
  if (isEnabled) {
    mechanicManager.setCameraTrackingEnabled(false);
    console.info('Camera tracking disabled successfully');
  }
} catch (err) {
  console.error('Failed to disable camera tracking:', err);
}
```

### 步骤6: 错误处理与降级方案

> **ArkTS 规范提示**: ArkTS 禁止使用对象字面量作为类型声明(`arkts-no-obj-literals-as-types`),也禁止未关联到已声明 class/interface 的对象字面量(`arkts-no-untyped-obj-literals`)。返回多字段结果时,必须先定义 `interface`,再把对象字面量显式标注为该接口类型。

**定义返回结果接口**(与步骤3/步骤5的回调结构遵循同样的 ArkTS 类型规范):
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

interface SetupResult {
  success: boolean;
  reason?: string;
  suggestion?: string;
  deviceCount?: number;
}
```

**完整错误处理示例**:
```typescript
async function setupCameraTracking(): Promise<SetupResult> {
  try {
    // 步骤1: 检查设备连接
    const devices = mechanicManager.getAttachedMechDevices();
    if (devices.length === 0) {
      console.warn('No devices connected');
      const noDevice: SetupResult = { success: false, reason: 'no_device' };
      return noDevice;
    }

    // 步骤2: 筛选GIMBAL设备
    const gimbalDevices = devices.filter(
      d => d.mechDeviceType === mechanicManager.MechDeviceType.GIMBAL_DEVICE
    );
    if (gimbalDevices.length === 0) {
      console.warn('No gimbal devices available');
      const noGimbal: SetupResult = { success: false, reason: 'no_gimbal' };
      return noGimbal;
    }

    // 步骤3: 启用跟踪
    mechanicManager.setCameraTrackingEnabled(true);
    console.info('Tracking enabled');

    const ok: SetupResult = { success: true, deviceCount: gimbalDevices.length };
    return ok;

  } catch (err) {
    const message = err instanceof Error ? err.message : JSON.stringify(err);
    console.error(`Setup failed: ${message}`);

    // 降级方案: 根据错误类型提供建议(BusinessError 转型后取 code)
    const code = (err as BusinessError).code;
    let result: SetupResult;
    if (code === 33300001) {
      console.error('Service exception. Try restarting the device.');
      result = { success: false, reason: 'service_error', suggestion: 'restart' };
    } else if (code === 33300002) {
      console.error('Device not connected. Check Bluetooth connection.');
      result = { success: false, reason: 'not_connected', suggestion: 'check_bluetooth' };
    } else if (code === 33300003) {
      console.error('Feature not supported. Upgrade camera driver or change device.');
      result = { success: false, reason: 'not_supported', suggestion: 'upgrade_driver' };
    } else {
      result = { success: false, reason: 'unknown_error' };
    }
    return result;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 可能原因 | 解决方法 |
|-------|------|---------|---------|
| 33300001 | 服务异常 | 服务侧业务逻辑处理发生不可恢复的错误 | 系统错误不可恢复,建议重启设备或重新建立连接 |
| 33300002 | 设备未连接 | 没有可用的已连接设备 | 确保开发设备与机械体通过蓝牙连接正常,检查配对状态 |
| 33300003 | 功能不支持 | 当前开发设备不支持该功能 | 为相机驱动增加目标检测功能或更换支持目标检测功能的设备 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.MechanicKit": "^20.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK: API version 20及以上
- DevEco Studio: 最新版本
- 机械体设备: 支持Mechanic Kit协议的便携式云台设备
- 主设备相机: 支持人脸检测功能的相机驱动

### 常见编译问题

**问题1: API导入失败**
```
Cannot find module '@kit.MechanicKit' or its corresponding type declarations.
```
**解决方法**: 确保SDK已更新到API 20或以上版本,在DevEco Studio中检查SDK Manager设置

**问题2: 权限未配置**
```
Permission denied: ohos.permission.ACCESS_BLUETOOTH
```
**解决方法**: 在module.json5中添加蓝牙访问权限配置

**问题3: 类型定义错误**
```
Property 'MechDeviceType' does not exist on type 'typeof mechanicManager'.
```
**解决方法**: 检查API version是否≥20,确保使用正确的类型定义

**问题4: 设备连接失败**
```
Error: 33300002 - Device not connected
```
**解决方法**: 检查蓝牙配对状态,确保机械体设备已正确连接到主设备

**问题5: throw 语句不能接收任意类型 (arkts-limited-throw, 错误码 10605087)**
```
Error: "throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
At File: xxx.ets:NN:7  (定位到 `catch (err) { ... throw err; }`)
```
**原因**: ArkTS 中 `catch (err)` 的 `err` 为 `unknown` 类型,不允许直接 `throw err`。
**解决方法**: 包装为 `Error` 实例后再抛出:
```typescript
} catch (err) {
  const message = err instanceof Error ? err.message : JSON.stringify(err);
  console.error(`Failed: ${message}`);
  throw new Error(`Failed to initialize: ${message}`);
}
```

**问题6: 类成员未在构造函数中初始化 (错误码 10605999)**
```
Error: Property 'trackingStateCallback' has no initializer and is not definitely assigned in the constructor.
```
**原因**: 声明为 `private trackingStateCallback: (x) => void;` 但未在构造函数中赋值,ArkTS 严格模式不允许。
**解决方法**: 显式声明可选类型并初始化为 `undefined`,后续在方法中赋值,`cleanup` 中用 `if` 守卫:
```typescript
private trackingStateCallback: ((eventInfo: mechanicManager.TrackingEventInfo) => void) | undefined;
```

**问题7: 类成员方法内引用类成员必须使用 this (错误码 10505001)**
```
Error: Cannot find name 'trackingStateCallback'. Did you mean the instance member 'this.trackingStateCallback'?
```
**原因**: 在类的方法内直接写 `trackingStateCallback = ...` 或 `mechanicManager.on('trackingStateChange', trackingStateCallback)`,ArkTS 不会将其解析为类成员。
**解决方法**: 所有类成员引用都必须加 `this.` 前缀:
```typescript
this.trackingStateCallback = (eventInfo) => { ... };
mechanicManager.on('trackingStateChange', this.trackingStateCallback);
```

**问题8: 禁止用对象字面量作类型声明 (arkts-no-obj-literals-as-types, 错误码 10605040)**
```
Error: Object literals cannot be used as type declarations (arkts-no-obj-literals-as-types)
At File: xxx.ets:NN:54  (定位到 `Promise<{ success: boolean; ... }>`)
```
**原因**: `async function f(): Promise<{ success: boolean; reason?: string }>` 这种内联对象字面量类型在 ArkTS 中禁止使用。
**解决方法**: 先定义 `interface`,再作为返回类型:
```typescript
interface SetupResult { success: boolean; reason?: string; suggestion?: string; deviceCount?: number; }
async function setupCameraTracking(): Promise<SetupResult> { ... }
```

**问题9: 对象字面量必须对应已声明的 class/interface (arkts-no-untyped-obj-literals, 错误码 10605038)**
```
Error: Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)
At File: xxx.ets:NN:14  (定位到 `return { success: false, reason: 'no_device' };`)
```
**原因**: 直接 `return { success: false, reason: 'no_device' }` 在 ArkTS 中视为未类型化的对象字面量。
**解决方法**: 用已声明的 interface 显式标注局部变量后返回:
```typescript
const result: SetupResult = { success: false, reason: 'no_device' };
return result;
```

**问题10: 禁止使用 Function.bind (arkts-no-func-bind)**
```
WARN: 'Function.bind' is not supported (arkts-no-func-bind)
```
**原因**: 在 ArkUI 的 `onClick(this.handler.bind(this))` 中使用了 `bind`。
**解决方法**: 改用箭头函数捕获 `this`:
```typescript
.onClick(() => { this.handler(); })
```

**问题11: 系统能力提示(非错误,可忽略)**
```
WARN: The system capacity of this api 'mechanicManager' is not supported on all devices
WARN: Function may throw exceptions. Special handling is required.
```
**说明**: Mechanic Kit 的 `mechanicManager`、`getAttachedMechDevices`、`setCameraTrackingEnabled`、`on/off` 等接口依赖机械体设备(便携式云台)的系统能力,仅在支持该能力的设备上可用,编译期会输出 `system capacity` 类告警;`on/off` 与可抛异常接口会输出"需要异常处理"告警。这些是 **WARN 而非 ERROR**,不影响编译产物生成。运行期在非支持设备上调用会抛 33300002/33300003,需在 try-catch 中按错误码降级处理(见步骤6)。

## 常见问题与解决方法

### Q1: 如何验证设备是否正确连接?
**原因**: 设备连接状态可能因蓝牙断开或设备休眠而变化
**解决方法**:
- 调用`getAttachedMechDevices()`查询设备列表
- 监听`attachStateChange`事件实时跟踪连接状态
- 检查返回的`MechInfo`对象确认设备类型和ID
- 确保设备在配对状态且蓝牙功能已开启

### Q2: 目标跟踪功能无法启用?
**原因**: 可能是设备未连接、相机驱动不支持或功能未授权
**解决方法**:
- 检查错误码: 33300002表示设备未连接,需检查蓝牙
- 检查错误码: 33300003表示功能不支持,需升级相机驱动或更换设备
- 确认主设备相机驱动支持人脸检测功能
- 确保设备类型为GIMBAL_DEVICE

### Q3: 如何处理多个机械体设备同时连接?
**原因**: 系统支持多设备连接,需要筛选和管理
**解决方法**:
- 通过`MechDeviceType`筛选目标类型设备
- 使用数组保存多个设备ID进行管理
- 为不同设备注册独立的连接状态监听
- 根据业务需求选择合适的主控制设备

### Q4: 跟踪布局如何动态更新?
**原因**: 系统可能根据拍摄场景自动调整跟踪布局
**解决方法**:
- 监听`CAMERA_TRACKING_LAYOUT_CHANGED`事件
- 调用`getCameraTrackingLayout()`获取当前布局
- 根据布局类型(DEFAULT/LEFT/MIDDLE/RIGHT)调整UI显示
- 提供用户界面让用户选择偏好布局

### Q5: 如何确保目标检测功能正常工作?
**原因**: 目标跟踪依赖相机驱动的人脸检测能力
**解决方法**:
- 验证相机驱动是否支持人脸检测功能
- 在实际场景中测试人脸识别效果
- 监听跟踪状态变化确认设备响应
- 检查错误码33300003确认功能支持状态

## 输出结果报告

执行目标拍摄跟踪功能后的输出结果格式:

```json
{
  "status": "success",
  "trackingEnabled": true,
  "connectedDevices": 2,
  "activeGimbalDevice": {
    "mechId": 12345,
    "mechName": "Portable Gimbal",
    "mechDeviceType": "GIMBAL_DEVICE"
  },
  "trackingLayout": "MIDDLE",
  "apiUsed": [
    "mechanicManager.getAttachedMechDevices",
    "mechanicManager.setCameraTrackingEnabled",
    "mechanicManager.getCameraTrackingEnabled",
    "mechanicManager.on('attachStateChange')",
    "mechanicManager.on('trackingStateChange')",
    "mechanicManager.getCameraTrackingLayout"
  ],
  "errors": []
}
```

**失败情况输出**:
```json
{
  "status": "failed",
  "errorCode": 33300002,
  "errorMessage": "Device not connected",
  "suggestion": "Check Bluetooth connection and ensure device is paired",
  "apiUsed": [
    "mechanicManager.getAttachedMechDevices"
  ],
  "errors": [
    {
      "code": 33300002,
      "message": "Device not connected"
    }
  ]
}
```

## 参考文档

- [API开发指南 - 目标拍摄跟踪](references/camera-tracking-guide.md)
- [API参考说明 - mechanicManager](references/js-apis-mechanicmanager.md)
- [错误码说明](references/errorcode-mechanic.md)

## 完整示例代码

- [ArkTS完整示例 - 设备管理](assets/mechanic-device-management.ets)
- [ArkTS完整示例 - 跟踪控制](assets/camera-tracking-control.ets)
- [配置文件示例](assets/module-config.json)
