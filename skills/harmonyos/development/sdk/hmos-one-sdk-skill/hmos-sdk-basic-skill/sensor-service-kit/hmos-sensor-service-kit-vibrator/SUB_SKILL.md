---
name: hmos-sensor-service-kit-vibrator
description: 控制设备振动马达，支持固定时长/预置/自定义/Pattern四种振动效果，需VIBRATE权限，适用于按键反馈、闹钟提醒、游戏交互场景
---

# 振动开发技能

## 功能描述

本技能提供HarmonyOS设备振动马达的完整控制能力，包括启动和停止振动、查询振动效果支持情况、监听马达状态变化等功能。支持四种振动模式：固定时长振动、预置振动效果、自定义振动文件、Pattern振动。通过本技能可实现按键反馈、闹钟提醒、游戏交互等场景的触觉反馈效果。

## 使用场景

### 触发词
- "振动马达控制"
- "触觉反馈"
- "按键振动"
- "闹钟振动"
- "游戏振动效果"
- "自定义振动"
- "停止振动"

### 能做
- 启动固定时长振动（指定振动持续时间）
- 启动预置振动效果（使用系统预设效果ID）
- 启动自定义振动（通过JSON配置文件定义振动波形）
- 启动Pattern振动（通过VibratorPatternBuilder构建振动序列）
- 停止指定模式的振动或所有振动
- 查询马达设备信息和振动效果支持情况
- 监听马达设备上下线状态变化
- 查询是否支持高清振动

### 绝不做
- 不支持在没有VIBRATE权限的情况下启动振动
- 不支持超过1800秒的振动时长
- 不支持超过128个振动事件的配置文件
- 不支持超过64KB的振动配置文件
- 不支持在Capability不支持的设备上调用振动接口

### 补充
- 需要在module.json5中配置ohos.permission.VIBRATE权限
- 自定义振动配置文件需遵循JSON格式规范
- 支持多马达设备（最大双马达通道）
- Pattern振动从API version 18开始支持
- `VibrateAttribute.usage` 为字面量联合类型 `Usage`，必须使用 `'unknown'`/`'alarm'`/`'ring'`/`'notification'`/`'communication'`/`'touch'`/`'media'`/`'physicalFeedback'`/`'simulateReality'` 之一，不可用通用 `string` 变量直接传入（详见"常见编译问题-问题5"）
- 自定义振动文件示例中获取资源描述符需在组件内调用 `this.getUIContext().getHostContext()?.resourceManager.getRawFdSync(fileName)`，`rawfile/vibrator.json` 须放置在 `entry/src/main/resources/rawfile/` 目录下
- `VibratorStatusEvent` 的上下线状态字段为 `isVibratorOnline`（boolean），非 `status`

## 调用规范和规则

### 输入约束
- 振动时长：固定时长振动最大1800秒
- 振动强度：有效范围[0, 100]
- 振动频率：有效范围[0, 100]，55为谐振频率
- 配置文件大小：最大64KB
- 振动事件数量：最大128个
- Pattern调节点数量：最少4个，最大16个

### 执行约束
- 最大振动持续时间：1800秒
- 自定义振动文件解析最大耗时：5秒
- API调用频次：建议不超过每秒10次
- 必须先查询效果支持情况再启动预置振动

### 内容约束
- 禁止生成：超过1800秒的振动配置、超过128个事件的振动文件
- 禁止使用高危函数：无特殊限制
- 禁止操作：禁止在无权限情况下调用振动接口、禁止使用不存在的EffectId

### 降级约束
- 权限不足：提示用户申请VIBRATE权限并提供权限配置示例
- EffectId不支持：查询支持的EffectId列表或使用固定时长振动替代
- 设备不支持高清振动：降级使用普通振动模式
- 多马达设备不存在：使用默认马达ID 0

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查module.json5是否配置ohos.permission.VIBRATE权限
2. 检查设备是否支持振动能力（SystemCapability.Sensors.MiscDevice）
3. 确定振动场景类型（按键反馈/闹钟/游戏等）

**参数准备**：
```typescript
// ArkTS示例
import { vibrator } from '@kit.SensorServiceKit';
import { resourceManager } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 固定时长振动参数
const timeVibrateParam = {
  type: 'time',
  duration: 1000  // 1秒振动
};

// 预置振动参数
const presetVibrateParam = {
  type: 'preset',
  effectId: 'haptic.clock.timer',
  count: 1,
  intensity: 50
};

// 振动属性
const vibrateAttribute = {
  id: 0,          // 马达ID，0表示默认马达
  usage: 'alarm'  // 使用场景：alarm/notification/notification/rss/etc.
};
```

### 步骤2：查询马达信息

**示例代码**：
```typescript
// 查询所有马达信息
try {
  const vibratorInfoList: vibrator.VibratorInfo[] = vibrator.getVibratorInfoSync();
  console.info(`vibratorInfoList: ${JSON.stringify(vibratorInfoList)}`);
  // 处理马达信息列表
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`查询马达信息失败。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

### 步骤3：启动振动

**情形一：固定时长振动**
```typescript
try {
  vibrator.startVibration({
    type: 'time',
    duration: 1000,  // 振动1秒
  }, {
    id: 0,
    usage: 'alarm'
  }, (error: BusinessError) => {
    if (error) {
      console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
      return;
    }
    console.info('振动启动成功');
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**情形二：预置振动效果**
```typescript
// 先查询效果是否支持
try {
  vibrator.isSupportEffect('haptic.clock.timer', (err: BusinessError, state: boolean) => {
    if (err) {
      console.error(`查询效果支持失败。错误码: ${err.code}, 错误信息: ${err.message}`);
      return;
    }
    if (state) {
      // 效果支持，启动振动
      try {
        vibrator.startVibration({
          type: 'preset',
          effectId: 'haptic.clock.timer',
          count: 1,
          intensity: 50,
        }, {
          usage: 'unknown'
        }, (error: BusinessError) => {
          if (error) {
            console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
          } else {
            console.info('振动启动成功');
          }
        });
      } catch (error) {
        let e: BusinessError = error as BusinessError;
        console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
      }
    } else {
      console.warn('该效果不被支持，使用默认振动');
      // 降级方案：使用固定时长振动
    }
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**情形三：自定义振动文件**
```typescript
const fileName: string = 'vibrator.json';

// 获取文件资源描述符
let rawFd: resourceManager.RawFileDescriptor | undefined = 
  this.uiContext.getHostContext()?.resourceManager.getRawFdSync(fileName);

if (rawFd != undefined) {
  try {
    vibrator.startVibration({
      type: "file",
      hapticFd: { 
        fd: rawFd.fd, 
        offset: rawFd.offset, 
        length: rawFd.length 
      }
    }, {
      id: 0,
      usage: 'alarm'
    }, (error: BusinessError) => {
      if (error) {
        console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
        return;
      }
      console.info('振动启动成功');
    });
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
  } finally {
    // 停止振动并关闭文件
    vibrator.stopVibration();
    this.uiContext.getHostContext()?.resourceManager.closeRawFdSync(fileName);
  }
}
```

**情形四：Pattern振动**
```typescript
// 使用短振事件构建Pattern
let builder: vibrator.VibratorPatternBuilder = new vibrator.VibratorPatternBuilder();

try {
  let param: vibrator.TransientParam = {
    intensity: 80,
    frequency: 70,
    index: 0  // 0表示全通道
  }
  builder.addTransientEvent(0, param);  // 在0ms时刻添加瞬态振动
  
  // 启动Pattern振动
  vibrator.startVibration({
    type: "pattern",
    pattern: builder.build()
  }, {
    id: 1,
    deviceId: -1,
    usage: "alarm"
  }, (error: BusinessError) => {
    if (error) {
      console.error(`启动振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
    } else {
      console.info('振动启动成功');
    }
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

### 步骤4：停止振动

**方式一：停止指定模式振动**
```typescript
// 停止固定时长振动
try {
  vibrator.stopVibration(vibrator.VibratorStopMode.VIBRATOR_STOP_MODE_TIME, (error: BusinessError) => {
    if (error) {
      console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
      return;
    }
    console.info('振动停止成功');
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}

// 停止预置振动
try {
  vibrator.stopVibration(vibrator.VibratorStopMode.VIBRATOR_STOP_MODE_PRESET, (error: BusinessError) => {
    if (error) {
      console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
      return;
    }
    console.info('振动停止成功');
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**方式二：停止所有振动**
```typescript
try {
  vibrator.stopVibration((error: BusinessError) => {
    if (error) {
      console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
      return;
    }
    console.info('所有振动已停止');
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**方式三：停止指定设备振动**
```typescript
const vibratorInfoParam: vibrator.VibratorInfoParam = {
  deviceId: -1  // -1表示本地设备
};

try {
  vibrator.stopVibration(vibratorInfoParam).then(() => {
    console.info('振动停止成功');
  }, (error: BusinessError) => {
    console.error(`停止振动失败。错误码: ${error.code}, 错误信息: ${error.message}`);
  });
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`发生异常。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

### 步骤5：监听马达状态变化

**注册监听**：
```typescript
// 定义回调函数
const vibratorStateChangeCallback = (data: vibrator.VibratorStatusEvent) => {
  console.info('马达状态变化:', JSON.stringify(data));
  // 处理状态变化事件
  // data包含：timestamp(时间戳)、deviceId(设备ID)、vibratorCount(马达数量)、isVibratorOnline(上线/下线，true表示上线)
};

try {
  // 注册监听
  vibrator.on('vibratorStateChange', vibratorStateChangeCallback);
  console.info('马达状态监听已注册');
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`注册监听失败。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**取消监听**：
```typescript
try {
  // 取消特定回调的监听
  vibrator.off('vibratorStateChange', vibratorStateChangeCallback);
  console.info('马达状态监听已取消');
  
  // 或取消所有监听
  // vibrator.off('vibratorStateChange');
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`取消监听失败。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

### 步骤6：查询振动效果信息

**查询效果支持情况**：
```typescript
try {
  const effectInfo: vibrator.EffectInfo = vibrator.getEffectInfoSync('haptic.clock.timer', {
    deviceId: -1,    // 本地设备
    vibratorId: 1    // 马达ID
  });
  
  if (effectInfo.isEffectSupported) {
    console.info('该效果支持，可以启动振动');
    // 获取效果详细信息
    console.info(`效果支持信息: ${JSON.stringify(effectInfo)}`);
  } else {
    console.warn('该效果不支持，请使用其他效果');
  }
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`查询效果信息失败。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

**查询是否支持高清振动**：
```typescript
try {
  let ret = vibrator.isHdHapticSupported();
  console.info(`高清振动支持情况: ${ret}`);
  
  if (ret) {
    console.info('设备支持高清振动，可使用更精细的振动效果');
  } else {
    console.warn('设备不支持高清振动，使用普通振动模式');
  }
} catch (error) {
  let e: BusinessError = error as BusinessError;
  console.error(`查询高清振动支持失败。错误码: ${e.code}, 错误信息: ${e.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限不足，缺少ohos.permission.VIBRATE权限 | 在module.json5的requestPermissions中添加VIBRATE权限 |
| 401 | 参数错误：必填参数缺失、参数类型错误、参数验证失败 | 检查参数是否正确传递、参数类型是否匹配、参数值是否在有效范围内 |
| 801 | 设备不支持该能力（SystemCapability.Sensors.MiscDevice） | 检查设备是否支持振动能力，在不支持设备上禁用振动功能 |
| 14600101 | 设备操作失败 | 检查设备马达是否正常工作，重启设备或重试操作 |

**错误处理最佳实践**：
```typescript
try {
  // 振动操作
  vibrator.startVibration(/* params */);
} catch (error) {
  let e: BusinessError = error as BusinessError;
  
  switch (e.code) {
    case 201:
      console.error('权限不足，请申请VIBRATE权限');
      // 提示用户配置权限
      break;
    case 401:
      console.error('参数错误，请检查参数设置');
      // 检查并修正参数
      break;
    case 801:
      console.error('设备不支持振动能力');
      // 提示用户设备限制
      break;
    case 14600101:
      console.error('设备操作失败，请重试');
      // 重试或降级处理
      break;
    default:
      console.error(`未知错误: ${e.code}, ${e.message}`);
  }
}
```

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.SensorServiceKit": ">=API 8",
    "@kit.LocalizationKit": ">=API 8",
    "@kit.BasicServicesKit": ">=API 8"
  }
}
```

### 环境要求
- HarmonyOS API version：最低API 8（基础接口），部分接口需要更高版本
- Device Capability：SystemCapability.Sensors.MiscDevice
- 权限要求：ohos.permission.VIBRATE

### 常见编译问题

**问题1：权限未声明**
```
Error: Permission denied. Code: 201
```
**解决方法**：在module.json5中添加权限配置：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.VIBRATE"
      }
    ]
  }
}
```

**问题2：导入模块失败**
```
Error: Cannot find module '@kit.SensorServiceKit'
```
**解决方法**：确保HarmonyOS SDK版本>=API 8，并在oh-package.json5中正确配置依赖。

**问题3：API版本不匹配**
```
Error: Capability not supported. Code: 801
```
**解决方法**：检查设备是否支持振动能力，使用getVibratorInfoSync()查询设备信息。

**问题4：自定义振动文件格式错误**
```
Error: Invalid vibration file format
```
**解决方法**：确保JSON文件遵循振动配置文件规范，包括MetaData、Channels、Pattern等必要字段。

**问题5：usage参数类型不匹配（ArkTS严格类型检查）**
```
Error: Type 'string' is not assignable to type 'Usage' / Object literal can only specify known properties
```
**原因**：`VibrateAttribute.usage` 的类型是字面量联合类型 `Usage`（`'unknown' | 'alarm' | 'ring' | 'notification' | 'communication' | 'touch' | 'media' | 'physicalFeedback' | 'simulateReality'`），而非通用 `string`。若将 `usage` 声明为 `string` 类型的变量再传入 `startVibration`，ArkTS 严格类型检查会报错。
**解决方法**：
- 直接使用字面量：`{ usage: 'alarm' }`（推荐，字面量可直接赋值给联合类型）。
- 若需通过变量传递，将参数类型声明为 `vibrator.Usage`：
```typescript
startPresetVibration(effectId: string, usage: vibrator.Usage): void {
  vibrator.startVibration({ type: 'preset', effectId, count: 1, intensity: 50 },
    { usage: usage }, (error: BusinessError) => { /* ... */ });
}
```
- 切勿将 `usage` 参数声明为 `string` 后直接传入，否则编译失败。

## 常见问题与解决方法

### Q1：如何选择合适的振动效果？
**原因**：不同场景需要不同的振动反馈强度和时长
**解决方法**：
- 按键反馈：使用预置短振效果如'haptic.clock.timer'
- 闹钟提醒：使用固定时长长振（1-3秒）或预置效果'haptic.notice.success'
- 游戏交互：使用自定义振动文件实现复杂波形
- 通知提醒：使用预置效果'haptic.notification'

### Q2：预置振动效果不被支持怎么办？
**原因**：不同设备支持的预置效果不同
**解决方法**：
- 使用isSupportEffect()或getEffectInfoSync()查询效果支持情况
- 如果不支持，降级使用固定时长振动
- 或查询设备支持的其他预置效果列表

### Q3：如何实现多马达设备的振动控制？
**原因**：部分设备支持双马达，需要分别控制
**解决方法**：
- 使用getVibratorInfoSync()查询马达信息
- 在VibrateAttribute中指定马达id（0=全通道，1/2=左右马达）
- 自定义振动文件中设置Channels的Index参数

### Q4：振动时出现设备操作失败错误？
**原因**：马达硬件异常或设备资源被占用
**解决方法**：
- 先停止所有振动：vibrator.stopVibration()
- 等待1-2秒后重试
- 如果持续失败，提示用户检查设备硬件

### Q5：如何优化振动体验？
**原因**：振动强度和频率需要根据场景调整
**解决方法**：
- 按键反馈：强度30-50，频率55（谐振频率）
- 闹钟提醒：强度80-100，频率55
- 自定义振动：使用Curve调节点实现渐变效果
- Pattern振动：组合瞬态和稳态事件实现复杂波形

## 输出结果报告

执行完成后输出以下信息：
```json
{
  "status": "success",
  "vibrationStarted": true,
  "vibrationMode": "preset|time|file|pattern",
  "effectId": "haptic.clock.timer",
  "duration": 1000,
  "deviceId": -1,
  "vibratorId": 0,
  "apiUsed": [
    "vibrator.startVibration",
    "vibrator.stopVibration",
    "vibrator.isSupportEffect",
    "vibrator.getVibratorInfoSync"
  ]
}
```

## 参考文档

- [振动开发指导(ArkTS)](references/vibrator-guidelines.md)
- [@ohos.vibrator API参考](references/js-apis-vibrator.md)
- [振动错误码](references/errorcode-vibrator.md)

## 完整示例代码

- [固定时长振动示例](assets/vibrator_time_example.ets)
- [预置振动效果示例](assets/vibrator_preset_example.ets)
- [自定义振动文件示例](assets/vibrator_file_example.ets)
- [Pattern振动示例](assets/vibrator_pattern_example.ets)
- [振动配置文件示例](assets/vibrator.json)
- [权限配置示例](assets/module.json5)
