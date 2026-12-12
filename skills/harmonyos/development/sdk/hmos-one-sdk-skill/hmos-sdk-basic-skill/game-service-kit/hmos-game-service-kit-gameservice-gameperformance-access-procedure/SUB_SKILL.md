---
name: hmos-game-service-kit-gameservice-gameperformance-access-procedure
description: 游戏场景感知能力，用于优化系统资源调度和获取设备状态信息，支持游戏信息上报和设备状态订阅查询，适用于游戏性能优化场景
---

# 游戏场景感知技能

## 功能描述

本技能提供Game Service Kit的游戏场景感知能力，通过上报游戏信息和订阅设备状态，实现系统资源调度的优化。主要功能包括：

- 游戏信息上报（包信息、配置信息、场景信息、网络信息、玩家信息）
- 设备状态订阅（温控档位、GPU性能信息、温度变化趋势）
- 设备状态查询
- 游戏自定义数据上报

**系统能力**：SystemCapability.GameService.GamePerformance  
**起始版本**：5.0.0(12)

## 使用场景

### 触发词
- "游戏场景感知"
- "游戏性能优化"
- "设备状态订阅"
- "游戏信息上报"
- "温控档位查询"
- "GPU性能监控"
- "游戏性能调度"

### 能做
- 初始化游戏场景感知模块
- 上报游戏包信息、配置信息、场景信息、网络信息、玩家信息
- 订阅和取消订阅设备状态变化（温控档位、GPU性能、温度趋势）
- 主动查询设备状态信息
- 上报游戏自定义数据

### 绝不做
- 不支持非游戏应用的性能优化
- 不支持Mali系列GPU的GPU性能信息采集
- 不支持未初始化时调用其他接口
- 不支持在游戏未启动时调用接口

### 补充
- Mali系列GPU不支持采集GPU性能信息
- 查询温度变化趋势需要设备已启动至少一分钟
- init接口是调用其他接口的前提

## 调用规范和规则

### 输入约束
- 游戏包名：字符长度范围[1, 128]
- 游戏版本号：字符长度范围[1, 64]
- 游戏场景描述：字符长度范围[0, 128]
- 自定义数据键：字符长度范围[0, 128]
- 自定义数据值：字符长度范围[0, 1024]
- 单次上报自定义数据Record数量范围：[1, 100]
- 已上报数据的键与值长度总和不能超过128000个字符

### 执行约束
- 必须先调用init接口初始化
- 订阅和查询GPU信息需非Mali系列GPU
- 查询温度趋势需设备启动至少一分钟
- 取消订阅时可传入callback取消指定订阅，不传则取消所有订阅

### 内容约束
- 禁止上报虚假游戏信息
- 禁止在未初始化时调用其他接口
- 禁止恶意频繁调用接口

### 降级约束
- GPU信息获取失败：仅使用温度信息进行优化
- 初始化失败：提示用户检查权限和网络
- 查询温度趋势失败（设备启动不足一分钟）：返回错误码1010300003

## 调用流程和步骤

### 步骤1：导入模块和初始化

**前置校验**：
1. 检查是否已导入所需模块
2. 准备游戏包信息（bundleName、appVersion）
3. 确认游戏已启动

**参数准备**：
```typescript
import { gamePerformance } from '@kit.GameServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

let gamePackageInfo: gamePerformance.GamePackageInfo = {
  messageType: 0,
  bundleName: 'com.example.demo',
  appVersion: '1.0'
};
```

**初始化代码**：
```typescript
try {
  gamePerformance.init(gamePackageInfo).then(() => {
    hilog.info(0x0001, 'demo', 'Succeeded in initializing.');
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to initialize. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤2：订阅设备状态变化

**订阅所有设备状态**：
```typescript
function onDeviceStateChange(data: gamePerformance.DeviceInfo) {
  hilog.info(0x0001, 'demo', `device state changed. tempLevel is ${data.tempLevel}`);
  if (data.gpuInfo) {
    hilog.info(0x0001, 'demo', `GPU load level: ${data.gpuInfo.gpuLoadLevel}`);
  }
  if (data.thermalInfo) {
    hilog.info(0x0001, 'demo', `Thermal trend: ${data.thermalInfo.thermalTrend}`);
  }
}

try {
  gamePerformance.on('deviceStateChanged', onDeviceStateChange);
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to subscribe. Code: ${err.code}, message: ${err.message}`);
}
```

**按需订阅特定设备状态**：
```typescript
function onDeviceStateChange(data: gamePerformance.DeviceInfo) {
  hilog.info(0x0001, 'demo', `device state changed. tempLevel is ${data.tempLevel}`);
}

try {
  let types: Array<gamePerformance.DeviceInfoType> = [gamePerformance.DeviceInfoType.GPU];
  gamePerformance.on('deviceStateChanged', onDeviceStateChange, types);
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to subscribe. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤3：上报游戏信息

**上报游戏场景信息**：
```typescript
let gameSceneInfo: gamePerformance.GameSceneInfo = {
  messageType: 2,
  sceneID: 7,
  importanceLevel: 4
};

try {
  gamePerformance.updateGameInfo(gameSceneInfo).then(() => {
    hilog.info(0x0001, 'demo', 'Succeeded in updating game scene info.');
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to update. Code: ${err.code}, message: ${err.message}`);
}
```

**上报游戏配置信息**：
```typescript
let gameConfigInfo: gamePerformance.GameConfigInfo = {
  messageType: 1,
  maxPictureQualityLevel: 5,
  currentPictureQualityLevel: 3,
  maxFrameRate: 60,
  currentFrameRate: 30,
  maxResolution: '1920x1080',
  currentResolution: '1280x720',
  antiAliasing: true,
  shadow: false,
  multithreading: true,
  particle: true,
  hdMode: false
};

try {
  gamePerformance.updateGameInfo(gameConfigInfo).then(() => {
    hilog.info(0x0001, 'demo', 'Succeeded in updating game config info.');
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to update. Code: ${err.code}, message: ${err.message}`);
}
```

**上报游戏网络信息**：
```typescript
let gameNetInfo: gamePerformance.GameNetInfo = {
  messageType: 3,
  netLatency: '10,20,30,40',
  netLoad: 2
};

try {
  gamePerformance.updateGameInfo(gameNetInfo).then(() => {
    hilog.info(0x0001, 'demo', 'Succeeded in updating game network info.');
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to update. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤4：查询设备状态信息

**查询所有支持的设备状态**：
```typescript
try {
  let gpuParam: gamePerformance.DeviceInfoParameter = {
    deviceInfoType: gamePerformance.DeviceInfoType.GPU
  };
  let thermalParam: gamePerformance.DeviceInfoParameter = {
    deviceInfoType: gamePerformance.DeviceInfoType.THERMAL
  };
  let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [gpuParam, thermalParam];
  
  gamePerformance.getDeviceInfoByScope(gameInfos).then((deviceInfo: gamePerformance.DeviceInfo) => {
    hilog.info(0x0001, 'demo', `Succeeded in querying device info. tempLevel is ${deviceInfo.tempLevel}`);
    if (deviceInfo.gpuInfo) {
      hilog.info(0x0001, 'demo', `GPU load level: ${deviceInfo.gpuInfo.gpuLoadLevel}`);
    }
    if (deviceInfo.thermalInfo) {
      hilog.info(0x0001, 'demo', `Thermal margin: ${deviceInfo.thermalInfo.thermalMargin}`);
    }
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to query. Code: ${err.code}, message: ${err.message}`);
}
```

**查询特定设备状态（仅温度）**：
```typescript
try {
  let thermalParam: gamePerformance.DeviceInfoParameter = {
    deviceInfoType: gamePerformance.DeviceInfoType.THERMAL
  };
  let gameInfos: Array<gamePerformance.DeviceInfoParameter> = [thermalParam];
  
  gamePerformance.getDeviceInfoByScope(gameInfos).then((deviceInfo: gamePerformance.DeviceInfo) => {
    hilog.info(0x0001, 'demo', `Succeeded in querying device info. tempLevel is ${deviceInfo.tempLevel}`);
    if (deviceInfo.thermalInfo) {
      hilog.info(0x0001, 'demo', `Thermal trend: ${deviceInfo.thermalInfo.thermalTrend}`);
    }
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to query. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤5：取消订阅设备状态

**取消指定订阅**：
```typescript
function onDeviceStateChange(data: gamePerformance.DeviceInfo) {
  hilog.info(0x0001, 'demo', `device state changed. tempLevel is ${data.tempLevel}`);
}

try {
  gamePerformance.off('deviceStateChanged', onDeviceStateChange);
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to unsubscribe. Code: ${err.code}, message: ${err.message}`);
}
```

**取消所有订阅**：
```typescript
try {
  gamePerformance.off('deviceStateChanged');
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to unsubscribe. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤6：上报自定义数据

```typescript
try {
  let data: Record<string, string> = {'custom': 'gaming'};
  gamePerformance.addGameCustomData(data, gamePerformance.GameCustomTag.CRASH);
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0001, 'demo', `Failed to add custom data. Code: ${err.code}, message: ${err.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数检查失败 | 检查参数类型和取值范围是否正确 |
| 1010300001 | 系统内部错误 | 重试或联系技术支持 |
| 1010300002 | 鉴权失败 | 检查游戏是否有权限使用Game Service Kit |
| 1010300003 | 非法请求 | 检查参数是否符合要求，如查询温度趋势需设备启动至少一分钟 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.GameServiceKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0",
    "@kit.BasicServicesKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：最低版本5.0.0(12)
- DevEco Studio：最低版本5.0
- 系统能力：SystemCapability.GameService.GamePerformance

### 常见编译问题

**问题1：找不到@kit.GameServiceKit模块**
```
Error: Cannot find module '@kit.GameServiceKit'
```
**解决方法**：确保HarmonyOS SDK版本不低于5.0.0(12)，并在module.json5中添加系统能力声明

**问题2：init接口调用失败**
```
Error: 1010300002 - Auth failed
```
**解决方法**：检查游戏是否有权限使用Game Service Kit，确认已在AppGallery Connect中配置相关服务

**问题3：GPU信息获取为空**
```
gpuInfo is undefined
```
**解决方法**：Mali系列GPU不支持GPU性能信息采集，需检查设备GPU型号

## 常见问题与解决方法

### Q1：初始化失败怎么办？
**原因**：权限不足或网络异常
**解决方法**：
- 检查游戏是否有权限使用Game Service Kit
- 确认设备网络连接正常
- 查看错误码，根据具体错误进行处理

### Q2：订阅设备状态后没有回调？
**原因**：设备状态未发生变化或GPU不支持
**解决方法**：
- 确认订阅成功，未抛出异常
- 检查设备GPU型号，Mali系列GPU无法获取GPU信息
- 可主动查询设备状态确认功能正常

### Q3：查询温度趋势返回1010300003错误？
**原因**：设备启动不足一分钟
**解决方法**：
- 等待设备启动至少一分钟后再查询
- 温度趋势计算需要历史数据作为依据

### Q4：如何选择订阅还是查询？
**原因**：两种方式的使用场景不同
**解决方法**：
- 订阅：适用于需要实时监听设备状态变化的场景
- 查询：适用于按需获取设备状态的场景
- 可结合使用：订阅获取实时变化，查询获取初始状态

### Q5：上报游戏信息后系统如何优化？
**原因**：系统根据游戏信息调整资源调度
**解决方法**：
- 及时上报游戏场景变化
- 准确设置场景重要等级(importanceLevel)
- 上报准确的游戏配置和性能指标
- 系统会自动根据温控档位建议调整游戏设置

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "initialized": true,
  "subscribed": ["deviceStateChanged"],
  "reportedInfo": ["GamePackageInfo", "GameSceneInfo"],
  "deviceInfoQueried": {
    "tempLevel": 2,
    "gpuInfo": {
      "gpuLoadLevel": 5,
      "vertexLoadLevel": 3,
      "fragmentLoadLevel": 4
    },
    "thermalInfo": {
      "thermalMargin": 30,
      "thermalTrend": 10
    }
  },
  "apiUsed": [
    "gamePerformance.init",
    "gamePerformance.on",
    "gamePerformance.updateGameInfo",
    "gamePerformance.getDeviceInfoByScope",
    "gamePerformance.off"
  ]
}
```

## 参考文档

- [API开发指南](references/gameservice-gameperformance-access-procedure.md)
- [API参考说明](references/gameservice-gameperformance.md)

## 完整示例代码

- [ArkTS示例 - 初始化](assets/game_performance_init.ets)
- [ArkTS示例 - 订阅设备状态](assets/game_performance_subscribe.ets)
- [ArkTS示例 - 上报游戏信息](assets/game_performance_report.ets)
- [ArkTS示例 - 查询设备状态](assets/game_performance_query.ets)
- [ArkTS示例 - 完整流程](assets/game_performance_complete.ets)
