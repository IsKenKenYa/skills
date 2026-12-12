---
name: hmos-scenario-fusion-kit-scenario-fusion-api-system-setup
description: 获取HarmonyOS系统设置属性，支持蓝牙、定位、Wi-Fi开关和设备方向信息查询，仅支持Stage模型，适用于系统状态监测场景
---

# 通过API获取系统设置属性技能

## 功能描述

本技能用于获取HarmonyOS系统设置属性，包括蓝牙开关状态、定位开关状态、Wi-Fi开关状态和设备方向信息。通过调用Scenario Fusion Kit提供的atomicService.getSystemSetting()接口，开发者可以同步获取系统的关键设置属性，适用于需要检测系统状态的场景。

**核心功能**：
- 获取蓝牙开关状态（bluetoothEnabled）
- 获取定位开关状态（locationEnabled）
- 获取Wi-Fi开关状态（wifiEnabled）
- 获取设备方向信息（deviceOrientation）

## 使用场景

### 触发词
- "获取系统设置"
- "获取蓝牙状态"
- "获取WiFi状态"
- "获取定位开关"
- "获取设备方向"
- "查询系统开关"
- "获取系统属性"

### 能做
- 同步获取蓝牙开关状态（开启/关闭）
- 同步获取定位服务开关状态
- 同步获取Wi-Fi开关状态
- 同步获取设备当前显示方向（横屏/竖屏）
- 一次性获取多个系统设置属性
- 在元服务中使用该接口

### 绝不做
- 不用于修改系统设置属性（只读操作）
- 不用于监听系统设置变化（需使用其他API）
- 不用于获取除蓝牙、定位、Wi-Fi、设备方向外的其他系统信息
- 不在非Stage模型下使用
- 不在多线程环境下获取可能导致崩溃的属性

### 补充
- 仅支持Stage模型，不支持FA模型
- 设备支持：Phone、Tablet、PC/2in1（5.0.0(12)起）、Wearable、TV（5.1.0(18)起）、Car（API 26.0.0起）
- 获取Wi-Fi信息需要配置权限：ohos.permission.GET_WIFI_INFO
- 获取蓝牙信息需要配置权限：ohos.permission.ACCESS_BLUETOOTH
- 5.0.1(13)及以上版本部分权限可免配置

## 调用规范和规则

### 输入约束
- 参数类型：Array<SystemSettingType> 或 undefined
- 可选属性：'bluetoothEnabled' | 'locationEnabled' | 'wifiEnabled' | 'deviceOrientation'
- 数组长度：无明确限制，建议不超过10个属性
- 调用环境：仅限Stage模型
- 设备要求：Phone、Tablet、PC/2in1、Wearable、TV、Car（视版本而定）

### 执行约束
- 调用方式：同步调用，立即返回结果
- 最大耗时：< 100ms（本地系统调用）
- 权限要求：
  - ohos.permission.GET_WIFI_INFO（获取Wi-Fi状态）
  - ohos.permission.ACCESS_BLUETOOTH（获取蓝牙状态）
- 线程安全：可在主线程或工作线程调用

### 内容约束
- 禁止生成修改系统设置的代码
- 禁止在非Stage模型环境中使用
- 禁止假设所有属性都有值（可能为undefined）
- 必须进行错误处理和异常捕获
- 必须检查返回值是否为undefined

### 降级约束
- 设备不支持：捕获错误码801，提示用户设备不支持此功能
- 权限不足：捕获权限错误，提示用户授予相应权限
- 属性值为undefined：提供默认值或跳过该属性处理

## 调用流程和步骤

### 步骤1：导入模块和权限配置

**导入必要模块**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

**权限配置**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_WIFI_INFO",
        "reason": "用于获取Wi-Fi开关状态"
      },
      {
        "name": "ohos.permission.ACCESS_BLUETOOTH",
        "reason": "用于获取蓝牙开关状态"
      }
    ]
  }
}
```

**前置校验**：
1. 确认应用运行在Stage模型下
2. 确认设备类型在支持列表中（Phone、Tablet、PC/2in1、Wearable、TV、Car）
3. 确认已配置必要的权限

### 步骤2：调用getSystemSetting接口

**基本调用示例**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

async function getSystemSettings(): Promise<void> {
  try {
    const stateArray: Array<atomicService.SystemSettingType> = [
      'bluetoothEnabled',
      'locationEnabled',
      'deviceOrientation',
      'wifiEnabled'
    ];
    
    const data: atomicService.SystemSettingInfo = atomicService.getSystemSetting(stateArray);
    
    hilog.info(0x0000, 'SystemSetting', '成功获取系统设置信息');
    
    const bluetoothEnabled: boolean | undefined = data.bluetoothEnabled;
    const locationEnabled: boolean | undefined = data.locationEnabled;
    const deviceOrientation: string | undefined = data.deviceOrientation;
    const wifiEnabled: boolean | undefined = data.wifiEnabled;
    
    hilog.info(0x0000, 'SystemSetting', 
      '蓝牙状态: %{public}s, 定位状态: %{public}s, WiFi状态: %{public}s, 设备方向: %{public}s',
      String(bluetoothEnabled), 
      String(locationEnabled), 
      String(wifiEnabled), 
      String(deviceOrientation)
    );
    
  } catch (error) {
    hilog.error(0x0001, 'SystemSetting', 
      '获取系统设置失败，错误码: %{public}d，错误信息: %{public}s',
      error.code, error.message
    );
  }
}
```

### 步骤3：错误处理和异常捕获

**完整错误处理示例**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

function getSystemSettingWithFullErrorHandling(): atomicService.SystemSettingInfo | null {
  try {
    const properties: Array<atomicService.SystemSettingType> = [
      'bluetoothEnabled',
      'locationEnabled',
      'wifiEnabled',
      'deviceOrientation'
    ];
    
    const result = atomicService.getSystemSetting(properties);
    
    if (result === null || result === undefined) {
      hilog.warn(0x0000, 'SystemSetting', '返回结果为空');
      return null;
    }
    
    return result;
    
  } catch (error) {
    const err = error as BusinessError;
    
    switch (err.code) {
      case 801:
        hilog.error(0x0001, 'SystemSetting', '设备不支持此功能');
        break;
      default:
        hilog.error(0x0001, 'SystemSetting', 
          '未知错误: %{public}d, %{public}s', 
          err.code, err.message
        );
    }
    
    return null;
  }
}
```

### 步骤4：降级处理和默认值

**降级处理示例**：
```typescript
import { atomicService } from '@kit.ScenarioFusionKit';

interface SystemSettingFallback {
  bluetoothEnabled: boolean;
  locationEnabled: boolean;
  wifiEnabled: boolean;
  deviceOrientation: string;
}

function getSystemSettingWithFallback(): SystemSettingFallback {
  const defaultValues: SystemSettingFallback = {
    bluetoothEnabled: false,
    locationEnabled: false,
    wifiEnabled: false,
    deviceOrientation: 'portrait'
  };
  
  try {
    const properties: Array<atomicService.SystemSettingType> = [
      'bluetoothEnabled',
      'locationEnabled',
      'wifiEnabled',
      'deviceOrientation'
    ];
    
    const result = atomicService.getSystemSetting(properties);
    
    return {
      bluetoothEnabled: result.bluetoothEnabled ?? defaultValues.bluetoothEnabled,
      locationEnabled: result.locationEnabled ?? defaultValues.locationEnabled,
      wifiEnabled: result.wifiEnabled ?? defaultValues.wifiEnabled,
      deviceOrientation: result.deviceOrientation ?? defaultValues.deviceOrientation
    };
    
  } catch (error) {
    console.warn('获取系统设置失败，使用默认值');
    return defaultValues;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 801 | Capability not supported | 当前设备不支持此功能，建议检查设备类型或升级系统版本 |
| 其他错误 | 系统或框架错误 | 查看错误日志，根据错误信息进行相应处理 |

**设备兼容性错误处理**：
- Phone、Tablet、PC/2in1：API 5.0.0(12)起支持
- Wearable、TV：API 5.1.0(18)起支持
- Car：API 26.0.0起支持
- 其他设备：返回801错误码

## 编译和修复问题

### 依赖声明

**oh-package.json5**：
```json
{
  "dependencies": {
    "@kit.ScenarioFusionKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0",
    "@kit.BasicServicesKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12)及以上
- DevEco Studio：推荐使用最新版本
- 模型约束：仅支持Stage模型
- 设备要求：Phone、Tablet、PC/2in1、Wearable、TV、Car

### 常见编译问题

**问题1：找不到@kit.ScenarioFusionKit模块**
```
Error: Cannot find module '@kit.ScenarioFusionKit'
```
**解决方法**：
- 检查HarmonyOS SDK版本是否≥5.0.0(12)
- 在DevEco Studio中更新SDK到最新版本
- 确认项目配置的compileSdkVersion正确

**问题2：权限配置错误**
```
Error: Permission denied
```
**解决方法**：
- 在module.json5中添加必要权限声明
- 确认权限名称拼写正确
- 运行时动态申请敏感权限

**问题3：Stage模型约束错误**
```
Error: This API can only be used in Stage model
```
**解决方法**：
- 确认项目使用Stage模型
- 检查module.json5中的配置
- 不要在FA模型中调用此API

## 常见问题与解决方法

### Q1：返回值为undefined怎么办？
**原因**：系统无法获取该属性值，可能是权限不足或设备不支持。
**解决方法**：
- 使用空值合并运算符(??)提供默认值
- 检查权限配置是否正确
- 确认设备类型和系统版本支持该属性

### Q2：如何区分不同设备的支持情况？
**原因**：不同设备类型和API版本支持情况不同。
**解决方法**：
- Phone、Tablet、PC/2in1：API 5.0.0(12)起支持
- Wearable、TV：API 5.1.0(18)起支持
- Car：API 26.0.0起支持
- 使用try-catch捕获801错误码进行降级处理

### Q3：5.0.1(13)版本后权限配置有什么变化？
**原因**：API版本更新后权限要求有调整。
**解决方法**：
- 5.0.1(13)及以上版本：部分权限可免配置
- 获取Wi-Fi信息仍需：ohos.permission.GET_WIFI_INFO
- 获取蓝牙状态仍需：ohos.permission.ACCESS_BLUETOOTH
- 建议统一配置所有必要权限以保证兼容性

### Q4：能否在多线程环境下使用？
**原因**：某些属性在多线程环境下可能导致问题。
**解决方法**：
- getSystemSetting本身是同步调用，可在主线程或工作线程调用
- 但getSystemInfoSync和getSystemInfo接口在多线程环境下不应获取theme、windowWidth、windowHeight、statusBarHeight和screenSafeArea属性
- 建议在主线程中调用getSystemSetting

### Q5：如何获取更多系统信息？
**原因**：getSystemSetting仅支持蓝牙、定位、Wi-Fi、设备方向。
**解决方法**：
- 使用getSystemInfoSync同步获取更多系统信息
- 使用getSystemInfo异步获取更多系统信息
- getSystemInfo支持：brand、deviceModel、screenWidth、screenHeight、statusBarHeight、screenSafeArea、language、osFullName、fontSizeSetting、sdkApiVersion、theme、windowWidth、windowHeight等

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "bluetoothEnabled": true,
  "locationEnabled": false,
  "wifiEnabled": true,
  "deviceOrientation": "portrait",
  "apiUsed": [
    "atomicService.getSystemSetting"
  ],
  "timestamp": "2026-07-02T15:30:00Z"
}
```

**字段说明**：
- `status`: 执行状态，"success"或"failed"
- `bluetoothEnabled`: 蓝牙开关状态，boolean或undefined
- `locationEnabled`: 定位开关状态，boolean或undefined
- `wifiEnabled`: Wi-Fi开关状态，boolean或undefined
- `deviceOrientation`: 设备方向，"portrait"或"landscape"或undefined
- `apiUsed`: 使用的API列表
- `timestamp`: 调用时间戳

## 参考文档

- [API开发指南 - 通过API获取系统设置属性](references/scenario-fusion-api-system-setup.md)
- [API参考说明 - atomicService（融合场景化API）](references/scenario-fusion-atomicservice.md)

## 完整示例代码

- [ArkTS完整示例 - 获取系统设置属性](assets/get_system_setting_example.ets)
- [权限配置示例 - module.json5](assets/module.json5)
