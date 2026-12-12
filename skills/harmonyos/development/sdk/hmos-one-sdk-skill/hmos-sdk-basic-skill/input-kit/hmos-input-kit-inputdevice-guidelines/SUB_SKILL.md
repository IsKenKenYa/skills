---
name: hmos-input-kit-inputdevice-guidelines
description: 管理输入设备连接状态、查询设备信息和键盘类型、监听设备热插拔事件，支持设备ID查询、键盘类型判断、热插拔监听，适用于虚拟键盘弹出检测、输入设备管理等场景
---

# 输入设备管理技能

## 功能描述

提供输入设备管理能力，包括监听输入设备的连接和断开状态、查询设备名称等输入设备信息、获取设备列表、查询键盘类型等。通过监听设备热插拔事件，可以实时判断物理键盘的插入和拔出状态，从而决定是否需要弹出虚拟键盘。

**核心功能**：
- 获取所有输入设备ID列表
- 查询指定输入设备的详细信息
- 查询输入设备的键盘类型（全键盘、小键盘、手写笔等）
- 监听输入设备的热插拔事件
- 查询设备支持的按键
- 检查功能键状态（如CapsLock）

## 使用场景

### 触发词
- "输入设备管理"
- "设备热插拔监听"
- "键盘类型检测"
- "虚拟键盘弹出"
- "物理键盘检测"
- "设备连接状态"
- "输入设备信息查询"

### 能做
- 监听输入设备的插入和拔出事件
- 查询所有已连接的输入设备列表
- 获取指定输入设备的详细信息（名称、厂商、版本等）
- 判断输入设备的键盘类型（全键盘、小键盘、手写笔、遥控器等）
- 查询设备支持的按键组合
- 检查功能键（如CapsLock）的使能状态

### 绝不做
- 不直接控制虚拟键盘的弹出和隐藏（需要应用层根据设备状态自行判断）
- 不处理输入事件（如按键事件、触摸事件等）
- 不修改设备的硬件设置
- 不支持蓝牙设备配对（仅监听已连接的输入设备）

### 补充
- 需要在UI组件中使用（@Entry、@Component装饰器）
- 同一个物理设备反复插拔或重启，设备ID可能会发生变化
- 监听设备热插拔事件时，建议先查询当前设备列表以获取初始状态
- 使用前需导入模块：`import { inputDevice } from '@kit.InputKit'`

## 调用规范和规则

### 输入约束
- **设备ID**：必须是有效的数字类型（通过getDeviceList获取）
- **监听器数量**：建议不超过10个并发监听器
- **查询按键数量**：supportKeys方法最多查询5个按键
- **功能键类型**：仅支持已定义的FunctionKey枚举值

### 执行约束
- **异步调用**：大部分API为异步调用（Promise或Callback）
- **同步API**：getDeviceInfoSync、supportKeysSync、getKeyboardTypeSync为同步调用
- **设备响应**：API调用耗时取决于设备响应速度，通常<100ms
- **生命周期**：监听器需要在应用退出前取消注册

### 内容约束
- 禁止在非UI线程调用API
- 禁止在监听器回调中执行耗时操作（>50ms）
- 禁止重复注册同一个监听器而不取消
- 禁止使用已销毁的设备ID

### 降级约束
- **设备不存在**：getDeviceList返回空数组
- **设备ID无效**：API调用返回错误码401
- **无键盘设备**：isFunctionKeyEnabled返回错误码3900002
- **权限不足**：setFunctionKeyEnabled返回错误码201或3900003
- **监听失败**：捕获异常并提供友好提示

## 调用流程和步骤

### 步骤1：导入模块和准备环境

**导入必要模块**：
```typescript
import { inputDevice } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000; // 日志域
```

**初始化状态变量**：
```typescript
@State isPhysicalKeyboardExist: boolean = false; // 物理键盘存在标志
@State deviceIdList: Array<number> = []; // 设备ID列表
keyboards: Map<number, inputDevice.KeyboardType> = new Map(); // 键盘设备映射表
```

### 步骤2：获取设备列表并判断键盘类型

**查询所有输入设备**：
```typescript
// 获取设备列表并判断是否有物理键盘连接
async function checkPhysicalKeyboard(): Promise<boolean> {
  try {
    const deviceIds: Array<number> = await inputDevice.getDeviceList();
    console.info(`Device ID list: ${JSON.stringify(deviceIds)}`);
    
    for (const deviceId of deviceIds) {
      const keyboardType: number = await inputDevice.getKeyboardType(deviceId);
      console.info(`Device ${deviceId} keyboard type: ${keyboardType}`);
      
      // 判断是否为物理键盘
      if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
        console.info(`Physical keyboard detected, device ID: ${deviceId}`);
        return true;
      }
    }
    
    return false;
  } catch (error) {
    console.error(`Failed to check physical keyboard: ${JSON.stringify(error)}`);
    throw error;
  }
}
```

**同步方式查询设备信息**：
```typescript
// 使用同步API快速查询设备信息
function getDeviceQuickInfo(deviceId: number): inputDevice.InputDeviceData | null {
  try {
    const deviceData = inputDevice.getDeviceInfoSync(deviceId);
    console.info(`Device info: ${JSON.stringify(deviceData)}`);
    return deviceData;
  } catch (error) {
    console.error(`Failed to get device info: ${JSON.stringify(error)}`);
    return null;
  }
}
```

### 步骤3：监听设备热插拔事件

**注册监听器**：
```typescript
// 监听输入设备热插拔事件
function registerDeviceListener(): void {
  try {
    inputDevice.on("change", (data: inputDevice.DeviceListener) => {
      hilog.info(DOMAIN, 'InputDevice', 
        `Device event: type=${data.type}, deviceId=${data.deviceId}`);
      
      // 处理设备插入事件
      if (data.type === 'add') {
        handleDeviceAdded(data.deviceId);
      }
      // 处理设备拔出事件
      else if (data.type === 'remove') {
        handleDeviceRemoved(data.deviceId);
      }
    });
    
    console.info('Device listener registered successfully');
  } catch (error) {
    console.error(`Failed to register device listener: ${JSON.stringify(error)}`);
  }
}
```

**处理设备插入事件**：
```typescript
async function handleDeviceAdded(deviceId: number): Promise<void> {
  try {
    const keyboardType = await inputDevice.getKeyboardType(deviceId);
    
    if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
      console.info(`Physical keyboard inserted, device ID: ${deviceId}`);
      // 标记物理键盘存在
      this.isPhysicalKeyboardExist = true;
      this.keyboards.set(deviceId, keyboardType);
    }
  } catch (error) {
    console.error(`Failed to handle device added: ${JSON.stringify(error)}`);
  }
}
```

**处理设备拔出事件**：
```typescript
function handleDeviceRemoved(deviceId: number): void {
  // 检查是否为物理键盘
  const keyboardType = this.keyboards.get(deviceId);
  
  if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
    console.info(`Physical keyboard removed, device ID: ${deviceId}`);
    // 标记物理键盘不存在
    this.isPhysicalKeyboardExist = false;
    this.keyboards.delete(deviceId);
  }
}
```

### 步骤4：错误处理

**通用错误处理模式**：
```typescript
try {
  // API调用
  await inputDevice.getDeviceList();
} catch (error) {
  const businessError = error as BusinessError;
  
  switch (businessError.code) {
    case 401:
      console.error('Parameter error: mandatory parameters missing or invalid type');
      break;
    case 3900002:
      console.error('No keyboard device connected');
      break;
    case 3900003:
      console.error('Operation prohibited for non-input applications');
      break;
    default:
      console.error(`Unknown error: ${businessError.message}`);
  }
  
  // 降级处理
  performFallbackOperation();
}
```

### 步骤5：取消监听

**在组件销毁时取消监听**：
```typescript
// 取消指定的监听
function unregisterSpecificListener(callback: (data: inputDevice.DeviceListener) => void): void {
  try {
    inputDevice.off("change", callback);
    console.info('Specific device listener unregistered');
  } catch (error) {
    console.error(`Failed to unregister listener: ${JSON.stringify(error)}`);
  }
}

// 取消所有监听
function unregisterAllListeners(): void {
  try {
    inputDevice.off("change");
    console.info('All device listeners unregistered');
  } catch (error) {
    console.error(`Failed to unregister all listeners: ${JSON.stringify(error)}`);
  }
}

// 在组件aboutToDisappear生命周期中调用
aboutToDisappear(): void {
  unregisterAllListeners();
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。可能原因：1. 必选参数未指定；2. 参数类型错误；3. 参数验证失败 | 检查参数类型和取值范围，确保设备ID有效 |
| 201 | 权限被拒绝 | 需要申请 ohos.permission.INPUT_KEYBOARD_CONTROLLER 权限 |
| 3900002 | 当前无键盘设备连接 | 检查是否有键盘设备插入，提示用户连接键盘 |
| 3900003 | 非输入应用禁止操作 | 确认应用类型，此操作仅限输入法应用 |

## 编译和修复问题

### 依赖声明
```json
{
  "module": {
    "dependencies": {
      "@kit.InputKit": "latest",
      "@kit.PerformanceAnalysisKit": "latest",
      "@kit.BasicServicesKit": "latest"
    }
  }
}
```

### 环境要求
- **API版本**：最低API version 8，部分接口需要API version 9+或10+
- **系统能力**：SystemCapability.MultimodalInput.Input.InputDevice
- **开发环境**：DevEco Studio 3.0+
- **运行环境**：HarmonyOS 3.0+

### 常见编译问题

**问题1：找不到模块'@kit.InputKit'**
```
Error: Cannot find module '@kit.InputKit'
```
**解决方法**：
- 确认API version >= 8
- 检查module.json5中是否配置了系统能力
- 更新DevEco Studio到最新版本

**问题2：类型'inputDevice'不存在**
```
Error: Cannot find namespace 'inputDevice'
```
**解决方法**：
- 确保正确导入模块：`import { inputDevice } from '@kit.InputKit'`
- 检查TypeScript版本是否符合要求

**问题3：权限被拒绝错误**
```
Error: Permission denied
```
**解决方法**：
- 在module.json5中申请权限：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.INPUT_KEYBOARD_CONTROLLER"
    }
  ]
}
```

## 常见问题与解决方法

### Q1：如何判断是否有物理键盘连接？
**原因**：需要区分物理键盘和虚拟键盘
**解决方法**：
- 使用`getKeyboardType()`查询设备类型
- 判断返回值是否为`inputDevice.KeyboardType.ALPHABETIC_KEYBOARD`（值=2）
- 参考[完整示例](#完整示例代码)

### Q2：设备ID为什么会变化？
**原因**：设备ID是系统动态分配的
**解决方法**：
- 每次应用启动时重新查询设备列表
- 不要持久化存储设备ID
- 使用设备信息（厂商、产品ID）来识别特定设备

### Q3：监听器回调没有触发？
**原因**：可能未正确注册或已注销
**解决方法**：
- 确认在合适的生命周期注册监听器（如aboutToAppear）
- 检查是否在组件销毁前取消了监听
- 使用try-catch捕获注册异常

### Q4：如何查询设备支持的按键？
**原因**：需要确认设备是否支持特定功能键
**解决方法**：
```typescript
const supportedKeys = inputDevice.supportKeysSync(deviceId, [17, 22, 2055]);
console.info(`Supported keys: ${JSON.stringify(supportedKeys)}`);
// 返回: [true, false, true] 表示第1、3个按键支持，第2个不支持
```

### Q5：如何获取设备详细信息？
**原因**：需要了解设备的厂商、产品信息等
**解决方法**：
```typescript
const deviceData = inputDevice.getDeviceInfoSync(deviceId);
console.info(`Device name: ${deviceData.name}`);
console.info(`Vendor: ${deviceData.vendor}`);
console.info(`Product: ${deviceData.product}`);
console.info(`Sources: ${JSON.stringify(deviceData.sources)}`);
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "deviceIdList": [1, 2, 3],
  "physicalKeyboardExists": true,
  "keyboardDeviceCount": 1,
  "apiUsed": [
    "inputDevice.getDeviceList",
    "inputDevice.getKeyboardType",
    "inputDevice.on",
    "inputDevice.off"
  ],
  "message": "输入设备管理功能已启用，正在监听设备热插拔事件"
}
```

## 参考文档

- [输入设备开发指导](references/inputdevice-guidelines.md)
- [输入设备API参考](references/js-apis-inputdevice.md)

## 完整示例代码

### ArkTS示例：虚拟键盘弹出检测

**文件位置**：[assets/virtual-keyboard-detection.ets](assets/virtual-keyboard-detection.ets)

**功能说明**：
- 检测是否有物理键盘连接
- 监听键盘热插拔事件
- 根据物理键盘状态决定是否显示虚拟键盘

**核心代码**：
```typescript
import { inputDevice } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;
const TAG = 'VirtualKeyboardDetection';

@Entry
@Component
struct VirtualKeyboardDetection {
  @State isPhysicalKeyboardExist: boolean = false;
  @State message: string = "点击开始检测物理键盘";
  keyboards: Map<number, inputDevice.KeyboardType> = new Map();
  private deviceListener?: (data: inputDevice.DeviceListener) => void;

  aboutToAppear(): void {
    this.initDeviceListener();
  }

  aboutToDisappear(): void {
    this.cleanup();
  }

  // 初始化设备监听器
  private initDeviceListener(): void {
    this.deviceListener = (data: inputDevice.DeviceListener) => {
      hilog.info(DOMAIN, TAG, 
        `Device event: type=${data.type}, deviceId=${data.deviceId}`);
      
      if (data.type === 'add') {
        this.handleDeviceAdded(data.deviceId);
      } else if (data.type === 'remove') {
        this.handleDeviceRemoved(data.deviceId);
      }
    };
  }

  // 处理设备插入
  private async handleDeviceAdded(deviceId: number): Promise<void> {
    try {
      const keyboardType = await inputDevice.getKeyboardType(deviceId);
      hilog.info(DOMAIN, TAG, `Device ${deviceId} keyboard type: ${keyboardType}`);
      
      if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
        this.isPhysicalKeyboardExist = true;
        this.keyboards.set(deviceId, keyboardType);
        this.message = "检测到物理键盘插入";
        hilog.info(DOMAIN, TAG, 'Physical keyboard inserted');
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, 
        `Failed to handle device added: ${JSON.stringify(error)}`);
    }
  }

  // 处理设备拔出
  private handleDeviceRemoved(deviceId: number): void {
    const keyboardType = this.keyboards.get(deviceId);
    
    if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
      this.isPhysicalKeyboardExist = false;
      this.keyboards.delete(deviceId);
      this.message = "物理键盘已拔出";
      hilog.info(DOMAIN, TAG, 'Physical keyboard removed');
    }
  }

  // 开始检测
  private async startDetection(): Promise<void> {
    try {
      // 1. 查询当前设备列表
      const deviceIds = await inputDevice.getDeviceList();
      hilog.info(DOMAIN, TAG, `Device list: ${JSON.stringify(deviceIds)}`);
      
      // 2. 检查是否有物理键盘
      for (const deviceId of deviceIds) {
        const keyboardType = await inputDevice.getKeyboardType(deviceId);
        if (keyboardType === inputDevice.KeyboardType.ALPHABETIC_KEYBOARD) {
          this.isPhysicalKeyboardExist = true;
          this.keyboards.set(deviceId, keyboardType);
          hilog.info(DOMAIN, TAG, 
            `Physical keyboard found, deviceId: ${deviceId}`);
        }
      }
      
      // 3. 注册监听器
      if (this.deviceListener) {
        inputDevice.on("change", this.deviceListener);
      }
      
      this.message = this.isPhysicalKeyboardExist 
        ? "物理键盘已连接，无需显示虚拟键盘" 
        : "无物理键盘，可显示虚拟键盘";
      
      hilog.info(DOMAIN, TAG, 'Detection started successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 
        `Failed to start detection: code=${err.code}, message=${err.message}`);
      this.message = `检测失败: ${err.message}`;
    }
  }

  // 清理资源
  private cleanup(): void {
    try {
      inputDevice.off("change");
      hilog.info(DOMAIN, TAG, 'Device listeners unregistered');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 
        `Failed to cleanup: ${JSON.stringify(error)}`);
    }
  }

  build() {
    RelativeContainer() {
      Column({ space: 20 }) {
        Text(this.message)
          .fontSize(16)
          .textAlign(TextAlign.Center)
          .padding(20)
        
        Text(`物理键盘状态: ${this.isPhysicalKeyboardExist ? '已连接' : '未连接'}`)
          .fontSize(14)
          .fontColor(this.isPhysicalKeyboardExist ? '#00AA00' : '#AA0000')
        
        Button('开始检测')
          .width('60%')
          .onClick(() => this.startDetection())
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
  }
}
```
