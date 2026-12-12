---
name: hmos-scenario-fusion-kit-scenario-fusion-api-system-info
description: 获取设备、网络状态、屏幕、语言、主题等系统信息属性，支持同步和异步两种方式，适用于设备信息获取、系统状态检测场景
---

# 通过API获取系统信息属性技能

## 功能描述

本技能提供获取HarmonyOS设备系统信息属性的能力，通过Scenario Fusion Kit的atomicService模块，可以同步或异步获取包括设备品牌、型号、屏幕尺寸、系统语言、API版本、蓝牙/WiFi/位置开关状态、设备方向、主题模式等17种系统信息属性。支持在Phone、Tablet、PC/2in1、Wearable、TV、Car等多种设备类型上使用。

**核心能力**：
- 同步获取系统信息（getSystemInfoSync）
- 异步获取系统信息（getSystemInfo）
- 获取系统设置属性（getSystemSetting）
- 支持按需选择属性参数

**适用范围**：
- API版本：5.0.0(12)及以上
- 设备类型：Phone、Tablet、PC/2in1（5.0.0+）、Wearable、TV（5.1.0+）、Car（26.0.0+）
- 模型：仅支持Stage模型

**限制条件**：
- 获取WiFi信息需配置ohos.permission.GET_WIFI_INFO权限
- 获取蓝牙状态需配置ohos.permission.ACCESS_BLUETOOTH权限
- 多线程环境下不应获取theme、windowWidth、windowHeight、statusBarHeight、screenSafeArea
- getSystemInfoSync不支持获取windowWidth、windowHeight、statusBarHeight、screenSafeArea

**典型场景**：
- 设备信息展示
- 应用适配检测
- 系统状态监控
- 主题切换响应

## 使用场景

### 触发词
- "获取系统信息"
- "获取设备信息"
- "获取屏幕尺寸"
- "获取系统语言"
- "获取主题模式"
- "检查蓝牙状态"
- "检查WiFi状态"
- "检查定位开关"
- "获取设备方向"
- "系统信息属性"

### 能做
- 同步获取设备品牌、型号、屏幕尺寸等基础信息
- 异步获取完整的系统信息（包含窗口尺寸、安全区域）
- 获取系统开关状态（蓝牙、WiFi、定位）
- 获取设备显示方向和主题模式
- 获取系统语言和API版本
- 按需选择特定属性参数，减少不必要的系统调用

### 绝不做
- 不提供修改系统信息的功能（只读）
- 不处理需要root权限的系统属性
- 不支持获取隐私敏感信息（如IMEI、MAC地址等）
- 不提供实时监听系统信息变化的能力

### 补充
- 建议优先使用同步API（getSystemInfoSync）以获得更好的性能
- 如需获取窗口相关属性（windowWidth、windowHeight、statusBarHeight、screenSafeArea），必须使用异步API（getSystemInfo）
- 多线程环境下请避免获取可能导致崩溃的属性

## 调用规范和规则

### 输入约束
- 属性参数数组：元素类型为SystemInfoType或SystemSettingType字符串字面量
- 属性参数数量：建议不超过17个系统信息属性
- 属性参数可选：不传参数时返回所有可用属性
- 参数格式：必须是预定义的字符串字面量，不能使用变量拼接

### 执行约束
- 同步API（getSystemInfoSync）：执行时间<10ms
- 异步API（getSystemInfo）：Promise回调，执行时间<50ms
- 多线程限制：避免在多线程中获取特定属性
- API调用频次：无明确限制，建议合理使用

### 内容约束
- 禁止在多线程环境下获取：theme、windowWidth、windowHeight、statusBarHeight、screenSafeArea
- 禁止使用未声明的权限获取受保护信息
- 禁止假设返回值必然存在（使用可选类型处理）
- 必须使用try-catch捕获异常

### 降级约束
- API调用失败：记录错误日志，返回默认值或提示用户
- 权限不足：明确告知用户需要配置的权限
- 设备不支持：返回801错误码，需在代码中处理
- 属性获取失败：返回undefined，需进行空值检查

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用使用Stage模型
2. 检查是否需要配置权限（WiFi信息、蓝牙状态）
3. 确认运行设备类型（Phone、Tablet、PC/2in1、Wearable、TV、Car）
4. 确认HarmonyOS API版本（>=5.0.0(12)）

**权限配置（如需要）**：
```json
// module.json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_WIFI_INFO",
        "reason": "$string:wifi_info_reason"
      },
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "$string:bluetooth_access_reason"
      }
    ]
  }
}
```

**参数准备**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

// 定义需要获取的系统信息属性数组
let systemInfoArray: atomicService.SystemInfoType[] = [
  'brand',           // 设备品牌
  'deviceModel',     // 设备型号
  'screenWidth',     // 屏幕宽度
  'screenHeight',    // 屏幕高度
  'language',        // 系统语言
  'osFullName',      // 系统版本
  'fontSizeSetting', // 字体大小设置
  'sdkApiVersion',   // SDK API版本
  'bluetoothEnabled', // 蓝牙开关状态
  'wifiEnabled',     // WiFi开关状态
  'locationEnabled', // 定位开关状态
  'deviceOrientation', // 设备方向
  'theme'            // 主题模式
];
```

### 步骤2：调用同步API获取系统信息

**示例代码**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

/**
 * 同步获取系统信息
 * @param properties 需要获取的系统信息属性数组
 * @returns 系统信息对象
 */
function getSystemInfoSynchronously(properties?: atomicService.SystemInfoType[]): atomicService.SystemInfo | null {
  try {
    // 调用同步API获取系统信息
    const systemInfo = atomicService.getSystemInfoSync(properties);
    
    hilog.info(0x0000, 'SystemInfo', 'Succeeded in getting system info');
    
    // 处理获取到的系统信息
    if (systemInfo) {
      // 设备信息
      const brand: string | undefined = systemInfo.brand;
      const deviceModel: string | undefined = systemInfo.deviceModel;
      
      // 屏幕信息
      const screenWidth: number | undefined = systemInfo.screenWidth;
      const screenHeight: number | undefined = systemInfo.screenHeight;
      
      // 系统信息
      const language: string | undefined = systemInfo.language;
      const osFullName: string | undefined = systemInfo.osFullName;
      const sdkApiVersion: number | undefined = systemInfo.sdkApiVersion;
      
      // 系统开关状态
      const bluetoothEnabled: boolean | undefined = systemInfo.bluetoothEnabled;
      const wifiEnabled: boolean | undefined = systemInfo.wifiEnabled;
      const locationEnabled: boolean | undefined = systemInfo.locationEnabled;
      
      // 显示信息
      const deviceOrientation: string | undefined = systemInfo.deviceOrientation;
      const theme: string | undefined = systemInfo.theme;
      
      hilog.info(0x0000, 'SystemInfo', 
        'Brand: %{public}s, Model: %{public}s, Screen: %{public}d x %{public}d',
        brand, deviceModel, screenWidth, screenHeight);
    }
    
    return systemInfo;
  } catch (error) {
    hilog.error(0x0000, 'SystemInfo', 
      'Failed to get system info. Error code: %{public}d, Message: %{public}s',
      error.code, error.message);
    return null;
  }
}

// 使用示例
const info = getSystemInfoSynchronously(['brand', 'deviceModel', 'screenWidth', 'screenHeight']);
```

### 步骤3：调用异步API获取完整系统信息

**示例代码**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

/**
 * 异步获取系统信息（包含窗口相关属性）
 * @param properties 需要获取的系统信息属性数组
 * @returns Promise<系统信息对象>
 */
async function getSystemInfoAsynchronously(
  properties?: atomicService.SystemInfoType[]
): Promise<atomicService.SystemInfo | null> {
  try {
    // 调用异步API获取系统信息
    const systemInfo = await atomicService.getSystemInfo(properties);
    
    hilog.info(0x0000, 'SystemInfo', 'Succeeded in getting system info asynchronously');
    
    // 处理获取到的系统信息（包含窗口相关属性）
    if (systemInfo) {
      // 基础设备信息
      const brand: string | undefined = systemInfo.brand;
      const deviceModel: string | undefined = systemInfo.deviceModel;
      
      // 屏幕信息
      const screenWidth: number | undefined = systemInfo.screenWidth;
      const screenHeight: number | undefined = systemInfo.screenHeight;
      
      // 窗口信息（仅异步API支持）
      const windowWidth: number | undefined = systemInfo.windowWidth;
      const windowHeight: number | undefined = systemInfo.windowHeight;
      const statusBarHeight: number | undefined = systemInfo.statusBarHeight;
      const screenSafeArea: window.AvoidArea | undefined = systemInfo.screenSafeArea;
      
      // 系统信息
      const language: string | undefined = systemInfo.language;
      const osFullName: string | undefined = systemInfo.osFullName;
      const fontSizeSetting: number | undefined = systemInfo.fontSizeSetting;
      const sdkApiVersion: number | undefined = systemInfo.sdkApiVersion;
      
      // 系统开关状态
      const bluetoothEnabled: boolean | undefined = systemInfo.bluetoothEnabled;
      const wifiEnabled: boolean | undefined = systemInfo.wifiEnabled;
      const locationEnabled: boolean | undefined = systemInfo.locationEnabled;
      
      // 显示信息
      const deviceOrientation: string | undefined = systemInfo.deviceOrientation;
      const theme: string | undefined = systemInfo.theme;
      
      hilog.info(0x0000, 'SystemInfo', 
        'Window size: %{public}d x %{public}d, Status bar height: %{public}d',
        windowWidth, windowHeight, statusBarHeight);
    }
    
    return systemInfo;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'SystemInfo', 
      'Failed to get system info. Error code: %{public}d, Message: %{public}s',
      err.code, err.message);
    return null;
  }
}

// 使用示例
getSystemInfoAsynchronously(['brand', 'windowWidth', 'windowHeight', 'statusBarHeight'])
  .then(info => {
    if (info) {
      console.log('Window size:', info.windowWidth, 'x', info.windowHeight);
    }
  });
```

### 步骤4：获取系统设置属性

**示例代码**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

/**
 * 获取系统设置属性（蓝牙、WiFi、定位、设备方向）
 * @param properties 需要获取的系统设置属性数组
 * @returns 系统设置信息对象
 */
function getSystemSettingInfo(
  properties?: atomicService.SystemSettingType[]
): atomicService.SystemSettingInfo | null {
  try {
    // 调用API获取系统设置
    const settingInfo = atomicService.getSystemSetting(properties);
    
    hilog.info(0x0000, 'SystemSetting', 'Succeeded in getting system setting info');
    
    if (settingInfo) {
      // 蓝牙状态
      const bluetoothEnabled: boolean | undefined = settingInfo.bluetoothEnabled;
      
      // WiFi状态
      const wifiEnabled: boolean | undefined = settingInfo.wifiEnabled;
      
      // 定位状态
      const locationEnabled: boolean | undefined = settingInfo.locationEnabled;
      
      // 设备方向
      const deviceOrientation: string | undefined = settingInfo.deviceOrientation;
      
      hilog.info(0x0000, 'SystemSetting', 
        'Bluetooth: %{public}s, WiFi: %{public}s, Location: %{public}s, Orientation: %{public}s',
        String(bluetoothEnabled), String(wifiEnabled), String(locationEnabled), deviceOrientation);
    }
    
    return settingInfo;
  } catch (error) {
    hilog.error(0x0000, 'SystemSetting', 
      'Failed to get system setting. Error code: %{public}d, Message: %{public}s',
      error.code, error.message);
    return null;
  }
}

// 使用示例
const settings = getSystemSettingInfo(['bluetoothEnabled', 'wifiEnabled', 'locationEnabled']);
```

### 步骤5：错误处理

```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 完整的错误处理示例
 */
async function getSystemInfoWithErrorHandling(): Promise<void> {
  try {
    const systemInfo = await atomicService.getSystemInfo(['brand', 'deviceModel']);
    
    // 空值检查
    if (!systemInfo) {
      hilog.warn(0x0000, 'SystemInfo', 'System info is null');
      return;
    }
    
    // 属性空值检查
    if (systemInfo.brand === undefined) {
      hilog.warn(0x0000, 'SystemInfo', 'Brand is undefined');
    } else {
      hilog.info(0x0000, 'SystemInfo', 'Brand: %{public}s', systemInfo.brand);
    }
    
  } catch (error) {
    const err = error as BusinessError;
    
    // 根据错误码进行不同处理
    switch (err.code) {
      case 801:
        hilog.error(0x0000, 'SystemInfo', 'Capability not supported on this device');
        // 降级处理：使用默认值或提示用户设备不支持
        break;
        
      case 401:
        hilog.error(0x0000, 'SystemInfo', 'Invalid parameter: %{public}s', err.message);
        // 降级处理：检查参数格式
        break;
        
      default:
        hilog.error(0x0000, 'SystemInfo', 
          'Unknown error: code=%{public}d, message=%{public}s', 
          err.code, err.message);
        // 降级处理：记录日志，返回默认值
        break;
    }
  }
}
```

### 步骤6：降级处理

```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

/**
 * 带降级处理的系统信息获取
 */
function getSystemInfoWithFallback(): atomicService.SystemInfo {
  // 默认值
  const defaultInfo: atomicService.SystemInfo = {
    brand: 'Unknown',
    deviceModel: 'Unknown',
    screenWidth: 1080,
    screenHeight: 1920,
    language: 'zh-CN',
    osFullName: 'HarmonyOS',
    fontSizeSetting: 1.0,
    sdkApiVersion: 12,
    bluetoothEnabled: false,
    wifiEnabled: false,
    locationEnabled: false,
    deviceOrientation: 'portrait',
    theme: 'LIGHT'
  };
  
  try {
    const systemInfo = atomicService.getSystemInfoSync();
    return systemInfo || defaultInfo;
  } catch (error) {
    hilog.warn(0x0000, 'SystemInfo', 
      'Failed to get system info, using default values. Error: %{public}s',
      error.message);
    return defaultInfo;
  }
}

/**
 * 多次重试获取系统信息
 */
async function getSystemInfoWithRetry(
  maxRetries: number = 3
): Promise<atomicService.SystemInfo | null> {
  let retryCount = 0;
  
  while (retryCount < maxRetries) {
    try {
      const systemInfo = await atomicService.getSystemInfo();
      hilog.info(0x0000, 'SystemInfo', 'Succeeded on attempt %{public}d', retryCount + 1);
      return systemInfo;
    } catch (error) {
      retryCount++;
      hilog.warn(0x0000, 'SystemInfo', 
        'Attempt %{public}d failed: %{public}s', 
        retryCount, error.message);
      
      if (retryCount >= maxRetries) {
        hilog.error(0x0000, 'SystemInfo', 'All retries failed');
        return null;
      }
      
      // 延迟重试
      await new Promise(resolve => setTimeout(resolve, 100));
    }
  }
  
  return null;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 801 | 设备不支持该能力 | 检查设备类型，仅在支持的设备上调用 |
| 401 | 参数错误 | 检查参数格式，确保使用正确的SystemInfoType字面量 |
| 201 | 权限不足 | 在module.json5中配置ohos.permission.GET_WIFI_INFO或ohos.permission.ACCESS_BLUETOOTH权限 |
| 1009601001 | 无效的服务账号ID | 不适用于getSystemInfo，属于showFollowComponent的错误 |
| 1009601002 | 用户未登录华为账号 | 不适用于getSystemInfo，属于showFollowComponent的错误 |

## 编译和修复问题

### 依赖声明

**module.json5配置**：
```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": [
      "phone",
      "tablet",
      "2in1"
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_WIFI_INFO",
        "reason": "$string:wifi_info_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "$string:bluetooth_access_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**oh-package.json5依赖**：
```json
{
  "dependencies": {
    "@kit.ScenarioFusionKit": ">=5.0.0",
    "@kit.PerformanceAnalysisKit": ">=5.0.0",
    "@kit.BasicServicesKit": ">=5.0.0",
    "@kit.ArkUI": ">=5.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：>=5.0.0(12)
- DevEco Studio：>=4.0
- 设备类型：Phone、Tablet、PC/2in1、Wearable、TV、Car
- API版本：支持API 12及以上

### 常见编译问题

**问题1：找不到@kit.ScenarioFusionKit模块**
```
Error: Cannot find module '@kit.ScenarioFusionKit'
```
**解决方法**：
1. 检查HarmonyOS SDK版本是否>=5.0.0(12)
2. 在DevEco Studio中：File > Settings > SDK > HarmonyOS > 确保SDK版本正确
3. 清理项目：Build > Clean Project
4. 重新构建：Build > Rebuild Project

**问题2：权限未配置导致获取失败**
```
Error: Permission denied: ohos.permission.GET_WIFI_INFO
```
**解决方法**：
1. 在module.json5中添加requestPermissions字段
2. 声明需要的权限：ohos.permission.GET_WIFI_INFO、ohos.permission.ACCESS_BLUETOOTH
3. 添加权限使用说明（reason字段）
4. 重新安装应用

**问题3：多线程环境下程序崩溃**
```
Error: Application crashed when getting theme in worker thread
```
**解决方法**：
1. 避免在Worker线程中调用getSystemInfo获取theme、windowWidth、windowHeight、statusBarHeight、screenSafeArea
2. 在主线程中获取这些属性，然后通过消息传递给Worker线程
3. 或者在Worker线程中仅获取其他不受影响的属性

**问题4：返回值为undefined**
```
Warning: systemInfo.brand is undefined
```
**解决方法**：
1. 所有返回值都可能为undefined，需要进行空值检查
2. 使用可选链操作符：`systemInfo?.brand`
3. 提供默认值：`systemInfo.brand ?? 'Unknown'`

**问题5：LoadingProgress 组件 size 参数类型错误**
```
Error: Type '40' has no properties in common with type 'SizeOptions'.
```
**原因**：LoadingProgress 的 `size()` 方法参数为 `SizeOptions` 对象（`{ width: Length, height: Length }`），不能直接传 number。
**解决方法**：
- 错误写法：`.size(40)`
- 正确写法：`.size({ width: 40, height: 40 })`
- 同类组件（如进度条、指示器）的尺寸类方法均需对象参数，避免直接传数值字面量

**问题6：Windows 路径长度超限导致编译失败**
```
Error: Failed to find file '...\entry\build\default\cache\default\default@CompileArkTS\esmodule\debug\filesInfo.txt' during input file resolution.
> Check whether the file path length is within OS limits.
```
**原因**：Windows 默认路径长度上限为 260 字符。当工程位于深层目录时，hvigor 编译缓存路径（含多级 build 子目录）会超限，导致 `filesInfo.txt` 等中间文件无法创建/读取。
**解决方法**：
1. 将工程置于短路径下编译（如 `C:\xxx`）
2. 用 `mklink /J` 创建目录联接（junction）将短路径映射到长路径目标目录，便于编辑访问源码
3. 用 `robocopy`（支持长路径）在短路径与长路径之间同步工程
4. 注意：junction 不能解决 hvigor 编译问题——hvigor 会将 junction 解析为真实长路径，必须在真实短路径下构建

**问题7：getSystemInfoSync 不返回窗口属性**
```
syncInfo.windowWidth 为 undefined
```
**原因**：`getSystemInfoSync` 接口不支持获取 `windowWidth`、`windowHeight`、`statusBarHeight`、`screenSafeArea` 属性。
**解决方法**：如需窗口相关属性，必须使用异步接口 `getSystemInfo`（Promise 回调）。

## 常见问题与解决方法

### Q1：如何判断设备是否支持某个系统信息属性？
**原因**：不同设备可能支持不同的系统信息属性
**解决方法**：
- 使用try-catch捕获异常
- 检查返回值是否为undefined
- 查询设备类型和API版本，参考设备行为差异说明

```typescript
function safeGetSystemInfo(): void {
  try {
    const info = atomicService.getSystemInfoSync(['brand']);
    if (info.brand === undefined) {
      console.log('Brand not available on this device');
    }
  } catch (error) {
    if (error.code === 801) {
      console.log('Device does not support this API');
    }
  }
}
```

### Q2：获取WiFi和蓝牙状态时返回undefined？
**原因**：需要配置相应权限
**解决方法**：
1. 在module.json5中配置权限
2. 添加权限使用说明
3. 重新安装应用

```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.GET_WIFI_INFO",
      "reason": "$string:wifi_info_reason"
    }
  ]
}
```

### Q3：getSystemInfoSync和getSystemInfo有什么区别？
**原因**：两个API的能力范围不同
**解决方法**：
- getSystemInfoSync：同步API，性能更好，但不支持获取windowWidth、windowHeight、statusBarHeight、screenSafeArea
- getSystemInfo：异步API，支持获取所有属性，包括窗口相关属性

**建议**：
- 如果只需要设备基础信息，使用getSystemInfoSync
- 如果需要窗口尺寸或安全区域，使用getSystemInfo

### Q4：如何处理多线程环境下的系统信息获取？
**原因**：在多线程中获取特定属性可能导致崩溃
**解决方法**：
- 在主线程获取所有信息
- 通过消息机制传递给Worker线程
- 或者在Worker线程中仅获取不受影响的属性

```typescript
// 主线程
const systemInfo = atomicService.getSystemInfoSync(['brand', 'deviceModel']);
worker.postMessage(systemInfo);

// Worker线程
worker.onmessage = (event) => {
  const info = event.data;
  console.log('Brand:', info.brand);
};
```

### Q5：如何在应用启动时获取系统信息并全局使用？
**原因**：需要避免重复获取，提高性能
**解决方法**：
- 在应用启动时获取一次系统信息
- 存储在全局状态管理中
- 在需要的地方直接读取

```typescript
// EntryAbility.ets
import { atomicService } from '@kit.ScenarioFusionKit';
import hilog from '@ohos.hilog';

export default class EntryAbility extends UIAbility {
  onCreate(want, launchParam) {
    // 获取系统信息并存储
    try {
      const systemInfo = atomicService.getSystemInfoSync();
      AppStorage.setOrCreate('systemInfo', systemInfo);
      hilog.info(0x0000, 'EntryAbility', 'System info cached');
    } catch (error) {
      hilog.error(0x0000, 'EntryAbility', 'Failed to get system info');
    }
  }
}

// 在页面中使用
@StorageLink('systemInfo') systemInfo: atomicService.SystemInfo | null = null;

build() {
  Text(this.systemInfo?.brand ?? 'Unknown')
}
```

## 输出结果报告

执行完成后输出以下信息：

```typescript
interface SystemInfoReport {
  status: 'success' | 'failed';
  brand?: string;              // 设备品牌
  deviceModel?: string;        // 设备型号
  screenWidth?: number;        // 屏幕宽度
  screenHeight?: number;       // 屏幕高度
  windowWidth?: number;        // 窗口宽度（仅异步API）
  windowHeight?: number;       // 窗口高度（仅异步API）
  language?: string;           // 系统语言
  osFullName?: string;         // 系统版本
  sdkApiVersion?: number;      // SDK API版本
  bluetoothEnabled?: boolean;  // 蓝牙状态
  wifiEnabled?: boolean;       // WiFi状态
  locationEnabled?: boolean;   // 定位状态
  deviceOrientation?: string;  // 设备方向
  theme?: string;              // 主题模式
  errorMessage?: string;       // 错误信息
  apiUsed: string[];           // 使用的API列表
}

// 示例输出
{
  "status": "success",
  "brand": "HUAWEI",
  "deviceModel": "Mate 60 Pro",
  "screenWidth": 1260,
  "screenHeight": 2720,
  "windowWidth": 1260,
  "windowHeight": 2600,
  "language": "zh-CN",
  "osFullName": "HarmonyOS 5.0.0",
  "sdkApiVersion": 12,
  "bluetoothEnabled": true,
  "wifiEnabled": true,
  "locationEnabled": false,
  "deviceOrientation": "portrait",
  "theme": "LIGHT",
  "apiUsed": [
    "atomicService.getSystemInfoSync",
    "atomicService.getSystemInfo"
  ]
}
```

## 参考文档

- [API开发指南：通过API获取系统信息属性](references/scenario-fusion-api-system-info.md)
- [API参考：atomicService（融合场景化API）](references/scenario-fusion-atomicservice.md)

## 完整示例代码

- [ArkTS同步获取系统信息示例](assets/get_system_info_sync.ets)
- [ArkTS异步获取系统信息示例](assets/get_system_info_async.ets)
- [ArkTS获取系统设置示例](assets/get_system_setting.ets)
- [完整应用示例](assets/system_info_demo.ets)
- [权限配置示例](assets/module.json5)
