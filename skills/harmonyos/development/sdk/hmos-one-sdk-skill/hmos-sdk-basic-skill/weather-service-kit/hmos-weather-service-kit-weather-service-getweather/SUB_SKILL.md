---
name: hmos-weather-service-kit-weather-service-getweather
description: 通过经纬度获取天气数据（实况、预警、预报等），支持Phone/Tablet/PC/Wearable设备，适用于天气应用、出行规划、气象预警场景
---

# 获取天气数据技能

## 功能描述

本技能通过开发者提供的经纬度数据，获取格点天气数据，包括实况数据、预警数据、多日预报、逐小时预报、分钟级降水预报、天气指数、潮汐数据等。支持Phone、Tablet、PC/2in1、Wearable、TV设备，从API 5.1.0(18)版本开始支持Wearable，从6.1.0(23)版本开始支持TV。

## 使用场景

### 触发词
- "获取天气"
- "查询天气数据"
- "获取实况天气"
- "天气预警"
- "天气预报"
- "当前位置天气"
- "获取温度湿度"

### 能做
- 根据经纬度获取实况天气数据（温度、湿度、气压、风速等）
- 获取天气预警信息（台风、暴雨、高温等）
- 获取多日天气预报（最高/低温、天气现象等）
- 获取逐小时天气预报
- 获取分钟级降水预报
- 获取天气指数（穿衣、运动、防晒等）
- 获取潮汐数据
- 支持有限数据集请求，降低接口时延

### 绝不做
- 不主动获取位置信息（需依赖位置服务API）
- 不处理超出Weather Service Kit范围的气象数据请求
- 不修改或存储天气数据到本地数据库
- 不在无网络环境下强制请求天气数据

### 补充
- limitedDatasets参数可选，不传值默认返回全量数据，建议根据实际需求设置以降低时延
- 纬度取值范围[-90, 90]，经度取值范围[-180, 180]
- 在worker或taskpool子线程场景需使用getWeatherWithContext并提供Context

## 调用规范和规则

### 输入约束
- 纬度范围：[-90, 90]，超出范围返回错误码401
- 经度范围：[-180, 180]，超出范围返回错误码401
- limitedDatasets数组元素：Dataset枚举值（CURRENT/DAILY/HOURLY/MINUTE/ALERTS/INDICES/TIDES）
- 请求方式：Promise异步回调

### 执行约束
- API调用频次：建议合理控制，避免频繁请求同一位置
- 网络要求：必须联网，网络异常返回错误码1011900003
- 设备支持：API 17及之前仅支持Phone/Tablet/PC/2in1，API 18+支持Wearable

### 内容约束
- 禁止生成：非Weather Service Kit的API调用代码
- 禁止使用：未经验证的第三方气象数据API
- 禁止操作：在无权限情况下调用天气服务

### 降级约束
- 网络失败：提示用户检查网络连接，返回错误码1011900003
- 数据缺失：该区域无数据返回错误码1011900002，建议提示用户更换位置
- 权限不足：返回错误码1011900001，需申请SystemCapability.Weather.Core
- 系统错误：返回错误码1011900004，记录日志并提示用户稍后重试

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认设备支持Weather Service Kit（SystemCapability.Weather.Core）
2. 检查网络连接状态
3. 准备经纬度数据（可从位置服务获取或用户输入）

**权限申请**（可选）：
如需获取当前位置，需申请位置权限：
```typescript
// 申请位置权限（参考Location Kit）
import { geoLocationManager } from '@kit.LocationKit';
// 需申请权限：ohos.permission.APPROXIMATELY_LOCATION 和 ohos.permission.LOCATION
```

**参数准备**：
```typescript
// 准备天气请求参数
import { weatherService } from '@kit.WeatherServiceKit';

let request: weatherService.WeatherRequest = {
  location: {
    latitude: 22.62,  // 纬度，取值范围[-90, 90]
    longitude: 114.07 // 经度，取值范围[-180, 180]
  },
  // 可选：只请求需要的数据，降低时延
  limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]
};
```

### 步骤2：获取当前位置（可选）

**使用位置服务获取经纬度**：
```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherService';

async function getCurrentLocation(): Promise<{latitude: number, longitude: number}> {
  try {
    const result = await geoLocationManager.getCurrentLocation();
    hilog.info(DOMAIN, TAG, `current location latitude: ${result.latitude}, longitude: ${result.longitude}`);
    return {
      latitude: result.latitude,
      longitude: result.longitude
    };
  } catch (err) {
    const error = err as BusinessError;
    hilog.error(DOMAIN, TAG, `getCurrentLocation failed. Code: ${error.code}, message: ${error.message}`);
    throw error;
  }
}
```

### 步骤3：调用天气数据API

**常规场景调用（主线程）**：
```typescript
import { weatherService } from '@kit.WeatherServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherService';

async function getWeatherData(latitude: number, longitude: number): Promise<weatherService.Weather> {
  // 创建请求对象
  let request: weatherService.WeatherRequest = {
    location: {
      latitude: latitude,
      longitude: longitude
    },
    // 可选：请求有限数据集
    limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]
  };
  
  try {
    // 调用getWeather接口
    let weather = await weatherService.getWeather(request);
    
    // 处理实况天气数据
    if (weather.current) {
      hilog.info(DOMAIN, TAG, `getWeather current temperature: ${weather.current.temperature}`);
      hilog.info(DOMAIN, TAG, `getWeather current humidity: ${weather.current.humidity}`);
      hilog.info(DOMAIN, TAG, `getWeather current condition: ${weather.current.condition.description}`);
    }
    
    // 处理预警数据
    if (weather.alerts && weather.alerts.length > 0) {
      hilog.info(DOMAIN, TAG, `getWeather alert: ${weather.alerts[0].title}`);
      hilog.info(DOMAIN, TAG, `getWeather alert level: ${weather.alerts[0].levelDescription}`);
    }
    
    // 处理多日预报数据
    if (weather.daily) {
      hilog.info(DOMAIN, TAG, `getWeather daily forecast count: ${weather.daily.forecast.length}`);
    }
    
    return weather;
  } catch (err) {
    const error = err as BusinessError;
    hilog.error(DOMAIN, TAG, `getWeather failed. Code: ${error.code}, message: ${error.message}`);
    throw error;
  }
}
```

**子线程场景调用（worker/taskpool）**：
```typescript
import { weatherService } from '@kit.WeatherServiceKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { taskpool } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherService';

@Concurrent
async function getWeatherDataInTaskPool(context: common.Context, latitude: number, longitude: number): Promise<weatherService.Weather> {
  let request: weatherService.WeatherRequest = {
    location: {
      latitude: latitude,
      longitude: longitude
    },
    limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]
  };
  
  try {
    // 使用getWeatherWithContext接口，提供Context
    let weather = await weatherService.getWeatherWithContext(context, request);
    
    if (weather.current) {
      hilog.info(DOMAIN, TAG, `getWeatherWithContext current temperature: ${weather.current.temperature}`);
    }
    
    if (weather.alerts && weather.alerts.length > 0) {
      hilog.info(DOMAIN, TAG, `getWeatherWithContext alert: ${weather.alerts[0].title}`);
    }
    
    return weather;
  } catch (err) {
    const error = err as BusinessError;
    hilog.error(DOMAIN, TAG, `getWeatherWithContext failed. Code: ${error.code}, message: ${error.message}`);
    throw error;
  }
}

// 在UIAbility中调用
import { UIAbility } from '@kit.AbilityKit';

export default class EntryAbility extends UIAbility {
  onCreate(): void {
    // 在taskpool中执行
    taskpool.execute(getWeatherDataInTaskPool, this.context, 22.62, 114.07);
  }
}
```

### 步骤4：错误处理

**完整错误处理代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0xFF00;
const TAG = 'WeatherService';

async function getWeatherWithErrorHandling(latitude: number, longitude: number): Promise<void> {
  try {
    let request: weatherService.WeatherRequest = {
      location: {
        latitude: latitude,
        longitude: longitude
      },
      limitedDatasets: [weatherService.Dataset.CURRENT]
    };
    
    let weather = await weatherService.getWeather(request);
    hilog.info(DOMAIN, TAG, 'Weather data retrieved successfully');
    
  } catch (err) {
    const error = err as BusinessError;
    
    switch (error.code) {
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter error: latitude or longitude out of range');
        break;
      case 1011900001:
        hilog.error(DOMAIN, TAG, 'Capability not configured. Please check SystemCapability.Weather.Core');
        break;
      case 1011900002:
        hilog.error(DOMAIN, TAG, 'The requested longitude and latitude grid point lacks data');
        break;
      case 1011900003:
        hilog.error(DOMAIN, TAG, 'Network error. Please check network connection');
        break;
      case 1011900004:
        hilog.error(DOMAIN, TAG, 'System error. Please try again later');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: Code ${error.code}, message ${error.message}`);
    }
  }
}
```

### 步骤5：降级处理

**降级处理代码**：
```typescript
async function getWeatherWithFallback(latitude: number, longitude: number): Promise<weatherService.Weather | null> {
  try {
    // 主方案：尝试获取天气数据
    let request: weatherService.WeatherRequest = {
      location: {
        latitude: latitude,
        longitude: longitude
      },
      limitedDatasets: [weatherService.Dataset.CURRENT]
    };
    
    return await weatherService.getWeather(request);
    
  } catch (err) {
    const error = err as BusinessError;
    
    // 网络错误降级：提示用户检查网络
    if (error.code === 1011900003) {
      hilog.warn(DOMAIN, TAG, 'Network unavailable. Please check your network connection');
      return null;
    }
    
    // 数据缺失降级：尝试请求其他数据集
    if (error.code === 1011900002) {
      hilog.warn(DOMAIN, TAG, 'Grid point data unavailable. Trying alternative datasets');
      try {
        let fallbackRequest: weatherService.WeatherRequest = {
          location: {
            latitude: latitude,
            longitude: longitude
          },
          // 尝试请求最少数据集
          limitedDatasets: [weatherService.Dataset.CURRENT]
        };
        return await weatherService.getWeather(fallbackRequest);
      } catch (fallbackErr) {
        hilog.error(DOMAIN, TAG, 'Fallback failed. No weather data available for this location');
        return null;
      }
    }
    
    // 其他错误：记录日志并返回null
    hilog.error(DOMAIN, TAG, `Weather request failed: ${error.message}`);
    return null;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误，纬度或经度超出取值范围 | 检查latitude在[-90,90]，longitude在[-180,180]范围内 |
| 1011900001 | 能力未配置，缺少SystemCapability.Weather.Core | 在module.json5中配置syscap，确保设备支持Weather Service Kit |
| 1011900002 | 请求的经纬度格点缺少数据 | 该区域暂无天气数据，建议提示用户更换位置或稍后重试 |
| 1011900003 | 网络错误 | 检查网络连接状态，确保设备联网，提供离线提示或降级方案 |
| 1011900004 | 系统错误 | 天气服务内部错误，记录日志并提示用户稍后重试 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.WeatherServiceKit": "^5.0.0",
    "@kit.LocationKit": "^9.0.0",
    "@kit.BasicServicesKit": "^9.0.0",
    "@kit.PerformanceAnalysisKit": "^9.0.0",
    "@kit.AbilityKit": "^9.0.0",
    "@kit.ArkTS": "^12.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12)及以上
- API版本：12及以上（支持Wearable需API 18+）
- 设备类型：Phone/Tablet/PC/2in1/Wearable/TV
- DevEco Studio：3.1及以上

### 常见编译问题

**问题1：找不到@kit.WeatherServiceKit**
```
Error: Cannot find module '@kit.WeatherServiceKit'
```
**解决方法**：确保HarmonyOS SDK版本不低于5.0.0(12)，在DevEco Studio中更新SDK

**问题2：getWeatherWithContext接口报错**
```
Error: getWeatherWithContext is not a function
```
**解决方法**：该接口从API 5.0.2(14)开始支持，检查SDK版本并确保不低于5.0.2(14)

**问题3：taskpool中调用报错**
```
Error: Cannot access UIAbility context in taskpool
```
**解决方法**：使用getWeatherWithContext接口并传入正确的Context对象，确保Context通过参数传递而非直接访问

**问题4：signingConfigs 警告（非错误）**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
**解决方法**：该警告属于预期行为，不影响编译和产物生成（仍会产出 `*-unsigned.hap`）。仅当需要在真机安装运行时，才需通过 DevEco Studio 配置签名。可忽略此警告。

**问题5：module.json5 中 syscap 字段非编译必需**
**说明**：assets/module.json5 示例中给出了 `"syscap": ["SystemCapability.Weather.Core", ...]`，但实测在 `module.json5` 中不声明 `syscap` 字段，工程仍可正常编译通过（API 5.0.0(12)+ 的 SDK 已包含 Weather Service Kit 类型声明）。
**建议**：syscap 主要用于设备运行时能力校验（通过 `isSystemCapabilitySupported()` 判断），不强制写入 `module.json5`；若需精确声明模块依赖的系统能力，可在 `build-profile.json5` 中配置。

**实现验证记录**：
- 在 API 24 (6.1.1) SDK 下，使用 `weatherService.getWeather(request)` 接口、`weatherService.Dataset` 枚举、`weather.current.temperature/humidity`、`weather.alerts[0].title` 等字段均可正常通过 ArkTS 编译；
- `geoLocationManager.getCurrentLocation()` 需在 `module.json5` 的 `requestPermissions` 中声明 `ohos.permission.APPROXIMATELY_LOCATION` 和 `ohos.permission.LOCATION`，否则 ArkTS 检查会给出 warning；

## 常见问题与解决方法

### Q1：如何获取当前位置的天气数据？
**原因**：天气服务API依赖经纬度参数，不主动获取位置
**解决方法**：
- 使用Location Kit的geoLocationManager.getCurrentLocation()获取当前位置
- 需申请ohos.permission.APPROXIMATELY_LOCATION和ohos.permission.LOCATION权限

### Q2：limitedDatasets参数如何选择？
**原因**：不传limitedDatasets默认返回全量数据，时延较长
**解决方法**：
- 根据实际需求选择数据集：
  - 实况天气：Dataset.CURRENT
  - 天气预警：Dataset.ALERTS
  - 多日预报：Dataset.DAILY
  - 逐小时预报：Dataset.HOURLY
  - 分钟级降水：Dataset.MINUTE
  - 天气指数：Dataset.INDICES
  - 潮汐数据：Dataset.TIDES
- 示例：`limitedDatasets: [weatherService.Dataset.CURRENT, weatherService.Dataset.ALERTS]`

### Q3：在worker或taskpool中如何调用天气API？
**原因**：getWeather接口依赖当前Ability的Context，子线程无法通过getHostContext()获取
**解决方法**：
- 使用weatherService.getWeatherWithContext(context, request)接口
- 通过参数将Context传递到子线程
- 示例代码参考步骤3的子线程场景调用

### Q4：设备不支持Weather Service Kit怎么办？
**原因**：部分设备类型或API版本不支持天气服务
**解决方法**：
- API 17及之前：仅支持Phone/Tablet/PC/2in1
- API 18及以上：支持Phone/Tablet/PC/2in1/Wearable
- API 23及以上：支持TV设备
- 检查设备syscap配置，使用isSystemCapabilitySupported()判断能力

### Q5：如何处理天气预警数据？
**原因**：预警数据可能不存在（该区域无预警）
**解决方法**：
- 检查weather.alerts是否存在：`if (weather.alerts && weather.alerts.length > 0)`
- 预警等级：AlertLevel枚举（BLUE/YELLOW/ORANGE/RED/WHITE/BLACK）
- 预警类型：AlertType枚举（台风/暴雨/暴雪/高温等）
- 参考[天气预警数据类](references/weather-service-weatherservice.md)

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "location": {
    "latitude": 22.62,
    "longitude": 114.07
  },
  "weatherData": {
    "current": {
      "temperature": 28,
      "humidity": 75,
      "condition": "多云",
      "updateTime": "2026-07-02T10:00:00Z"
    },
    "alerts": [
      {
        "title": "高温预警",
        "level": "橙色",
        "type": "高温"
      }
    ]
  },
  "apiUsed": [
    "weatherService.getWeather",
    "geoLocationManager.getCurrentLocation"
  ]
}
```

## 参考文档

- [API开发指南](references/weather-service-getweather.md)
- [天气服务API参考](references/weather-service-weatherservice.md)
- [天气服务错误码](references/weather-service-error-code.md)

## 完整示例代码

- [ArkTS示例-主线程调用](assets/example_main_thread.ets)
- [ArkTS示例-子线程调用](assets/example_taskpool.ets)
- [完整UI应用示例](assets/weather_app_example.ets)
- [配置文件示例](assets/module.json5)
