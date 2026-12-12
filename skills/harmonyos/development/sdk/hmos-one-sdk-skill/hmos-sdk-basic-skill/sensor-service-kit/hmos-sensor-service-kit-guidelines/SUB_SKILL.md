---
name: hmos-sensor-service-kit-guidelines
description: 订阅传感器数据、监听传感器状态、获取传感器信息，支持加速度/方向/计步等传感器，需要配置对应权限，适用于方向感知、计步统计、运动监测场景
---

# 传感器开发指导技能

## 功能描述

本技能提供 HarmonyOS 传感器服务（Sensor Service Kit）的完整开发指导，包括：
- 订阅传感器数据变化（持续监听或单次获取）
- 监听传感器动态上下线状态变化
- 获取设备传感器列表和属性信息
- 地磁场信息获取、海拔高度计算、旋转矩阵计算等数据处理功能

支持多种传感器类型：加速度传感器（ACCELEROMETER）、方向传感器、计步传感器等。

## 使用场景

### 触发词
- "传感器开发"
- "订阅传感器数据"
- "获取加速度数据"
- "监听传感器状态"
- "传感器数据采集"
- "计步器开发"
- "方向传感器"
- "Sensor Service Kit"

### 能做
- 订阅传感器数据并实时获取变化信息
- 监听传感器的动态上下线状态
- 获取设备上所有传感器或指定传感器的信息
- 获取地磁场信息、海拔高度、旋转矩阵等衍生数据
- 提供完整的开发流程和代码示例

### 绝不做
- 不处理与传感器无关的功能请求
- 不提供非 Sensor Service Kit 的 API 调用
- 不生成未经验证的 API 调用代码
- 不绕过权限配置直接调用传感器 API

### 补充
- 使用传感器前必须配置对应权限（如加速度传感器需要 ohos.permission.ACCELEROMETER）
- 不同设备支持的传感器类型可能不同，需先查询设备传感器列表
- 传感器采样周期需设置在支持范围内，设置不当会影响功耗和数据上报频率

## 调用规范和规则

### 输入约束
- 传感器类型：必须使用 sensor.SensorId 枚举值（如 ACCELEROMETER）
- 采样周期：需在传感器支持的最小和最大采样周期之间
- 权限配置：必须在 module.json5 中配置对应权限
- 设备ID：可选参数，默认为本地设备（-1）

### 执行约束
- 最大监听时长：根据业务需求合理设置，避免长期占用资源
- 数据处理及时性：传感器数据回调中避免耗时操作
- 异常处理：必须捕获并处理传感器调用异常
- 取消监听：业务结束后必须调用 off() 取消监听

### 内容约束
- 禁止生成未声明权限的传感器调用代码
- 禁止在回调函数中执行阻塞操作
- 禁止使用已废弃的传感器 API
- 禁止忽略设备传感器不存在的异常情况

### 降级约束
- 传感器不存在：提示用户设备不支持该传感器，提供替代方案
- 权限不足：引导用户配置权限或申请权限
- 数据获取失败：记录错误日志，提供重试机制

## 调用流程和步骤

### 步骤1：权限配置

**前置校验**：
1. 确认需要使用的传感器类型
2. 查找对应的权限名称（如加速度传感器对应 ohos.permission.ACCELEROMETER）
3. 在 module.json5 的 requestPermissions 中添加权限声明

**配置示例**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCELEROMETER"
      }
    ]
  }
}
```

**补充说明（reason 字段与字符串资源）**：
完整示例（见 `assets/module.json5`）中使用了 `reason` 和 `usedScene` 字段向用户说明权限用途：
```json
{
  "name": "ohos.permission.ACCELEROMETER",
  "reason": "$string:permission_reason_accelerometer",
  "usedScene": {
    "abilities": ["EntryAbility"],
    "when": "inuse"
  }
}
```
当 `reason` 通过 `$string:xxx` 引用字符串资源时，**必须**在 `entry/src/main/resources/base/element/string.json` 中定义对应字符串，否则资源编译阶段（CompileResource）会报错 `The resource reference '$string:permission_reason_accelerometer' is not defined` 导致编译失败。需添加的字符串资源示例：
```json
{
  "name": "permission_reason_accelerometer",
  "value": "用于监听加速度传感器数据变化"
}
```
若仅需声明权限、不展示授权理由，使用上面只含 `name` 的最小配置即可避免该问题。

### 步骤2：导入模块

```typescript
import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤3：查询设备传感器

**查询所有传感器**：
```typescript
try {
  sensor.getSensorList((error: BusinessError, data: Array<sensor.Sensor>) => {
    if (error) {
      console.error('getSensorList failed');
    } else {
      console.info('getSensorList success');
      for (let i = 0; i < data.length; i++) {
        console.info(JSON.stringify(data[i]));
      }
    }
  });
} catch (error) {
  console.error('get list exception, code:' + error.code + 'msg:' + error.message);
}
```

**查询指定类型传感器**：
```typescript
try {
  const deviceId = -1;
  const sensorList: sensor.Sensor[] = sensor.getSingleSensorByDeviceSync(
    sensor.SensorId.ACCELEROMETER, 
    deviceId
  );
  console.info(`sensorList: ${JSON.stringify(sensorList)}`);
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to get sensorList. Code: ${e.code}, message: ${e.message}`);
}
```

### 步骤4：订阅传感器数据

**持续监听（on方式）**：
```typescript
try {
  sensor.on(sensor.SensorId.ACCELEROMETER, (data: sensor.AccelerometerResponse) => {
    console.info("Succeeded in obtaining data. x: " + data.x + " y: " + data.y + " z: " + data.z);
  }, { interval: 100000000 });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to invoke on. Code: ${e.code}, message: ${e.message}`);
}
```

**单次获取（once方式）**：
```typescript
try {
  sensor.once(sensor.SensorId.ACCELEROMETER, (data: sensor.AccelerometerResponse) => {
    console.info("Succeeded in obtaining data. x: " + data.x + " y: " + data.y + " z: " + data.z);
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to invoke once. Code: ${e.code}, message: ${e.message}`);
}
```

### 步骤5：监听传感器状态变化

```typescript
try {
  sensor.on('sensorStatusChange', (data: sensor.SensorStatusEvent) => {
    console.info(`timestamp: ${data.timestamp},
    deviceId: ${data.deviceId} deviceName: ${data.deviceName}
    sensorId: ${data.sensorId} sensorIndex:${data.sensorIndex} 
    isSensorOnline: ${data.isSensorOnline}`);
    
    if (!data.isSensorOnline) {
      sensor.off(data.sensorId);
    }
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to invoke on. Code: ${e.code}, message: ${e.message}`);
}
```

### 步骤6：取消监听

```typescript
try {
  sensor.off(sensor.SensorId.ACCELEROMETER);
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to invoke off. Code: ${e.code}, message: ${e.message}`);
}
```

### 步骤7：数据处理功能

**获取地磁场信息**：
```typescript
try {
  sensor.getGeomagneticInfo(
    { latitude: 80, longitude: 0, altitude: 0 }, 
    1580486400000,
    (err: BusinessError, data: sensor.GeomagneticResponse) => {
      if (err) {
        console.error(`Failed to get geomagneticInfo. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info("x: " + data.x + " y: " + data.y + " z: " + data.z);
    }
  );
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to get geomagneticInfo. Code: ${e.code}, message: ${e.message}`);
}
```

**根据气压计算海拔高度**：
```typescript
try {
  let seaPressure = 1013.2;
  let currentPressure = 1500.0;
  sensor.getDeviceAltitude(seaPressure, currentPressure, (err: BusinessError, data: number) => {
    if (err) {
      console.error(`Failed to get altitude. Code: ${err.code}, message: ${err.message}`);
      return;
    }
    console.info('Succeeded in getting altitude: ' + data);
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`Failed to get altitude. Code: ${e.code}, message: ${e.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 14500101 | 传感器服务异常 | 检查设备是否支持该传感器，重启应用或设备 |
| 14500102 | 传感器不存在 | 查询设备传感器列表确认传感器可用性 |
| 14500103 | 传感器权限未配置 | 在 module.json5 中添加对应权限声明 |
| 14500104 | 参数错误 | 检查传感器ID、采样周期等参数是否正确 |
| 14500105 | 传感器已订阅 | 先取消之前的订阅再重新订阅 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.SensorServiceKit": "HarmonyOS SDK",
    "@kit.BasicServicesKit": "HarmonyOS SDK",
    "@kit.PerformanceAnalysisKit": "HarmonyOS SDK"
  }
}
```

### 环境要求
- HarmonyOS SDK：API 10+ （传感器服务从 API 10 开始支持）
- DevEco Studio：3.1+ 版本

### 常见编译问题

**问题1：权限未配置导致编译失败**
```
Error: Missing required permission 'ohos.permission.ACCELEROMETER'
```
**解决方法**：在 module.json5 的 requestPermissions 中添加权限

**问题2：传感器模块导入失败**
```
Error: Cannot find module '@kit.SensorServiceKit'
```
**解决方法**：确认 HarmonyOS SDK 版本支持 SensorServiceKit，检查 SDK 配置

**问题3：传感器类型不存在**
```
Error: 'SensorId.ACCELEROMETER' is not defined
```
**解决方法**：使用正确的 sensor.SensorId 枚举值

**问题4：权限 reason 引用的字符串资源未定义**
```
ERROR: Failed :entry:default@CompileResource...
Error Code: 11211120
Error Message: The resource reference '$string:permission_reason_accelerometer' is not defined.
```
**解决方法**：`module.json5` 中 `requestPermissions` 的 `reason` 字段通过 `$string:xxx` 引用字符串资源时，必须在 `entry/src/main/resources/base/element/string.json` 中定义对应 `name` 的字符串；或在不需要授权理由时移除 `reason`/`usedScene`，仅保留 `name` 字段。

## 常见问题与解决方法

### Q1：如何确认设备支持哪些传感器？
**解决方法**：
- 使用 `sensor.getSensorList()` 获取设备上所有传感器列表
- 使用 `sensor.getSingleSensor()` 查询指定类型传感器是否存在

### Q2：传感器数据上报频率如何控制？
**解决方法**：
- 通过 interval 参数设置采样周期（纳秒）
- interval 需设置在传感器支持的最小和最大采样周期之间
- 数值越小上报越频繁，功耗越大

### Q3：传感器监听后如何正确释放资源？
**解决方法**：
- 业务结束时调用 `sensor.off()` 取消监听
- 监听 sensorStatusChange，在传感器下线时主动调用 off()
- 避免重复订阅和未取消监听导致的资源泄漏

### Q4：多设备场景如何指定传感器设备？
**解决方法**：
- 在 SensorInfoParam 中传入 deviceId 参数
- deviceId 默认为 -1（本地设备）
- 使用 `sensor.getSensorListByDeviceSync()` 查询指定设备的传感器

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "sensorType": "ACCELEROMETER",
  "deviceId": -1,
  "samplingInterval": 100000000,
  "dataReceived": {
    "x": 0.5,
    "y": 0.3,
    "z": 9.8
  },
  "apiUsed": [
    "sensor.on",
    "sensor.getSensorList",
    "sensor.off"
  ]
}
```

## 参考文档

- [传感器开发指导](references/sensor-guidelines.md)
- [传感器 API 参考](references/js-apis-sensor.md)

## 完整示例代码

- [ArkTS 传感器监听示例](assets/sensor-example.ets)
- [传感器配置示例](assets/module.json5)
- [字符串资源配置示例](assets/string.json)
