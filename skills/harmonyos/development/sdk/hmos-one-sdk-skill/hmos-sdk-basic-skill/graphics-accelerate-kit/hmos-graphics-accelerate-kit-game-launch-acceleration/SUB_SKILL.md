---
name: hmos-graphics-accelerate-kit-game-launch-acceleration
description: 实现游戏秒级启动加速，通过进程资源缓存和内存镜像技术，支持游戏快速恢复启动，最大提升启动速度4s，适用于游戏应用、高频启动场景
---

# 游戏启动加速技能

## 功能描述

本技能提供HarmonyOS游戏启动加速能力，通过进程资源缓存和内存镜像技术实现游戏秒级启动。当用户上划退出游戏时，系统会将游戏进程中的大部分对象换出至磁盘，仅保留少量关键对象驻留在内存中；再次启动时，系统将换出的游戏对象重新换入内存，实现快速恢复启动，可将启动时间缩短至秒级（约4s）。

核心能力包括：
- **进程资源缓存**：通过setSupportedProcessCache接口设置应用支持缓存后快速启动
- **内存镜像查询**：通过isLaunchMirrorEnabled接口查询系统是否为游戏开启内存镜像功能
- **场景智能切换**：根据内存镜像状态自动切换至登录界面，优化启动体验
- **生命周期集成**：在onCreate、onWindowStageWillDestroy、onDestroy等生命周期中集成加速逻辑

## 使用场景

### 触发词
- "游戏启动加速"
- "秒级启动游戏"
- "游戏快速启动"
- "游戏内存镜像"
- "游戏进程缓存"
- "Graphics Accelerate Kit游戏加速"

### 能做
- 实现游戏应用的秒级启动（约4s启动时间）
- 优化游戏用户体验，减少启动等待时间
- 查询系统是否为游戏启用内存镜像功能
- 设置游戏进程支持缓存后快速启动
- 在游戏退出时智能切换场景（建议切换至登录界面）
- 集成游戏生命周期管理加速逻辑

### 绝不做
- 不适用于非游戏类应用（仅支持游戏应用）
- 不保证所有设备都支持启动加速功能（部分机型不支持）
- 不保证每次启动都能实现秒级启动（受系统条件限制）
- 不处理游戏引擎的具体实现（仅提供ArkTS侧调用逻辑）
- 不替代游戏引擎的销毁流程（仅在未使能时执行引擎销毁）

### 补充
- **设备兼容性**：部分机型不支持设置进程资源的缓存，需通过try-catch捕获异常
- **系统条件判断**：系统将结合当前设备的游戏热度、内存镜像数、当日磁盘换出量综合判定是否开启内存镜像功能
- **时间限制**：制作内存镜像需要约4s，若在4s内再次进入游戏则秒级启动不生效；若在10s内上划退出，下一次启动不会加速（DFR保护机制）
- **场景切换建议**：建议将场景切换至游戏登录界面，并设置最大超时时间5s
- **上架审核**：建议游戏秒级启动时增加游戏健康公告闪屏，然后再进入内存镜像界面

## 调用规范和规则

### 输入约束
- **应用类型**：必须是游戏类应用
- **开发模型**：必须使用Stage模型（不支持FA模型）
- **API版本**：setSupportedProcessCache需API version 12+，isLaunchMirrorEnabled需API version 6.0.0(20)+
- **设备类型**：仅在Phone和2in1设备中可正常调用setSupportedProcessCache

### 执行约束
- **最大耗时**：制作内存镜像约4s，场景切换建议超时时间5s
- **调用时机**：setSupportedProcessCache建议在AbilityStage的onCreate()或UIAbility的onCreate()中尽早调用
- **生命周期集成**：必须在onCreate、onWindowStageWillDestroy、onDestroy生命周期中正确调用
- **兼容性校验**：调用前必须通过canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")校验设备是否支持

### 内容约束
- **禁止场景**：禁止在非游戏应用中使用此加速功能
- **禁止调用时机**：禁止在进程退出后才调用setSupportedProcessCache
- **禁止多次设置冲突**：当存在多个AbilityStage时，必须在各个AbilityStage中分别调用setSupportedProcessCache并配置相同的取值
- **禁止高危操作**：禁止在内存镜像制作过程中强制退出进程

### 降级约束
- **设备不支持**：部分机型不支持进程资源缓存，需通过try-catch捕获异常并降级为正常启动流程
- **内存镜像未开启**：若isLaunchMirrorEnabled返回false，需执行游戏引擎的正常销毁流程
- **场景切换失败**：若场景切换失败或超时，需调用setSupportedProcessCache(false)取消支持并执行正常退出流程
- **系统条件不满足**：若系统判定不满足开启条件，自动降级为正常冷启动

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用为游戏类应用
2. 确认使用Stage模型开发
3. 确认设备支持启动加速服务：通过canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")校验
4. 确认API版本满足要求（setSupportedProcessCache需API 12+，isLaunchMirrorEnabled需API 6.0.0(20)+）

**参数准备**：
```typescript
import { launchAcceleration } from '@kit.GraphicsAccelerateKit';
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        this.context.getApplicationContext().setSupportedProcessCache(true);
        console.info('setSupportedProcessCache success');
      } catch (error) {
        let code = (error as BusinessError).code;
        let message = (error as BusinessError).message;
        console.error(`setSupportedProcessCache fail, code: ${code}, msg: ${message}`);
      }
    }
  }
}
```

### 步骤2：游戏启动时设置进程缓存支持

**调用API**：在onCreate生命周期中调用setSupportedProcessCache接口

**示例代码**：
```typescript
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class GameAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('GameAbility onCreate');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        this.context.getApplicationContext().setSupportedProcessCache(true);
        console.info('Game supports process cache for fast launch');
      } catch (error) {
        let code = (error as BusinessError).code;
        let message = (error as BusinessError).message;
        console.error(`setSupportedProcessCache failed, code: ${code}, message: ${message}`);
      }
    } else {
      console.warn('Device does not support launch acceleration');
    }
  }
}
```

**注意事项**：
- 部分机型不支持设置进程资源的缓存，必须使用try-catch捕获异常
- 建议在AbilityStage的onCreate()中调用，确保在进程退出前生效
- 调用时机应尽量提前，确保进程退出前生效

### 步骤3：游戏退出时查询内存镜像状态并切换场景

**调用API**：在onWindowStageWillDestroy生命周期中调用isLaunchMirrorEnabled接口

**示例代码**：
```typescript
import { launchAcceleration } from '@kit.GraphicsAccelerateKit';

export default class GameAbility extends UIAbility {
  onWindowStageWillDestroy(): void {
    console.info('GameAbility onWindowStageWillDestroy');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      let enable = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`isLaunchMirrorEnabled: ${enable}`);
      
      if (enable) {
        console.info('Memory mirror enabled, switching scene to login page');
        this.switchToLoginPage();
      } else {
        console.info('Memory mirror not enabled, will execute normal destroy process');
      }
    }
  }
  
  private switchToLoginPage(): void {
    console.info('Switching game scene to login page...');
    const maxTimeout = 5000;
    const startTime = Date.now();
    
    try {
      this.gameEngine.switchScene('login');
      const elapsed = Date.now() - startTime;
      console.info(`Scene switch completed in ${elapsed}ms`);
      
      if (elapsed > maxTimeout) {
        console.warn('Scene switch timeout, canceling process cache support');
        this.context.getApplicationContext().setSupportedProcessCache(false);
      }
    } catch (error) {
      console.error('Scene switch failed, canceling process cache support');
      this.context.getApplicationContext().setSupportedProcessCache(false);
    }
  }
}
```

**注意事项**：
- 建议将场景切换至游戏登录界面
- 设置最大超时时间5s，超时后需取消进程缓存支持
- 场景切换失败需调用setSupportedProcessCache(false)取消支持

### 步骤4：确认内存镜像状态并执行退出流程

**调用API**：在onDestroy生命周期中再次调用isLaunchMirrorEnabled接口确认状态

**示例代码**：
```typescript
import { launchAcceleration } from '@kit.GraphicsAccelerateKit';

export default class GameAbility extends UIAbility {
  onDestroy(): void {
    console.info('GameAbility onDestroy');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      let enable = launchAcceleration.isLaunchMirrorEnabled();
      console.info(`Final isLaunchMirrorEnabled check: ${enable}`);
      
      if (!enable) {
        console.info('Memory mirror not enabled, executing engine destruction');
        this.destroyGameEngine();
      } else {
        console.info('Memory mirror enabled, skipping engine destruction');
      }
    } else {
      this.destroyGameEngine();
    }
  }
  
  private destroyGameEngine(): void {
    console.info('Destroying game engine...');
    try {
      this.gameEngine.destroy();
      console.info('Game engine destroyed successfully');
    } catch (error) {
      console.error('Failed to destroy game engine');
    }
  }
}
```

**注意事项**：
- 若未使能内存镜像，必须执行游戏引擎的销毁步骤
- 若已使能内存镜像，取消游戏引擎的销毁步骤，系统会自动制作内存镜像
- 制作内存镜像大概需要4s，在此期间不应强制退出

### 步骤5：再次启动时实现秒级启动

**启动流程**：
- 若存在内存镜像，系统会将此前换出至磁盘的游戏对象重新换入到内存，实现秒级启动
- 若不存在内存镜像，则按正常流程启动游戏（冷启动）

**示例代码**：
```typescript
import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class GameAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('GameAbility onCreate');
    
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        this.context.getApplicationContext().setSupportedProcessCache(true);
        console.info('Fast launch enabled');
      } catch (error) {
        let code = (error as BusinessError).code;
        let message = (error as BusinessError).message;
        console.error(`setSupportedProcessCache failed, code: ${code}, message: ${message}`);
      }
    }
  }
}
```

### 步骤6：错误处理

**错误处理代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

export default class GameAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      try {
        this.context.getApplicationContext().setSupportedProcessCache(true);
      } catch (error) {
        const businessError = error as BusinessError;
        switch (businessError.code) {
          case 801:
            console.error('Capability not supported on this device');
            break;
          case 16000011:
            console.error('The context does not exist');
            break;
          case 16000050:
            console.error('Internal system error');
            break;
          default:
            console.error(`Unknown error: code ${businessError.code}, message ${businessError.message}`);
        }
      }
    }
  }
}
```

### 步骤7：降级处理

**降级处理代码**：
```typescript
export default class GameAbility extends UIAbility {
  onWindowStageWillDestroy(): void {
    if (canIUse("SystemCapability.GraphicsGame.LaunchAcceleration")) {
      let enable = launchAcceleration.isLaunchMirrorEnabled();
      
      if (enable) {
        try {
          this.switchToLoginPage();
        } catch (error) {
          console.error('Scene switch failed, falling back to normal exit');
          this.fallbackToNormalExit();
        }
      } else {
        this.fallbackToNormalExit();
      }
    } else {
      this.fallbackToNormalExit();
    }
  }
  
  private fallbackToNormalExit(): void {
    console.warn('Using normal exit process without fast launch');
    try {
      this.context.getApplicationContext().setSupportedProcessCache(false);
    } catch (error) {
      console.error('Failed to disable process cache');
    }
    this.destroyGameEngine();
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 801 | Capability not supported | 设备不支持启动加速能力，降级为正常启动流程 |
| 16000011 | The context does not exist | ApplicationContext不存在，检查UIAbility生命周期状态 |
| 16000050 | Internal error | 系统内部错误，降级为正常启动流程并重试 |
| 401 | Parameter error | 参数错误，检查setSupportedProcessCache参数类型是否为boolean |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.GraphicsAccelerateKit": "latest",
    "@kit.AbilityKit": "latest",
    "@kit.BasicServicesKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS API version：6.0.0(20)+（isLaunchMirrorEnabled），12+（setSupportedProcessCache）
- 开发模型：Stage模型
- 设备类型：Phone、2in1（其他设备可能不支持）
- 系统能力：SystemCapability.GraphicsGame.LaunchAcceleration

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.GraphicsAccelerateKit'
```
**解决方法**：确保项目配置中已添加GraphicsAccelerateKit依赖，检查oh-package.json5配置

**问题2：canIUse函数未定义**
```
Error: 'canIUse' is not defined
```
**解决方法**：canIUse为全局函数，确保在ArkTS环境中使用，无需额外导入

**问题3：ApplicationContext方法不存在**
```
Error: Property 'setSupportedProcessCache' does not exist on type 'ApplicationContext'
```
**解决方法**：确保API版本>=12，检查设备是否支持该接口（仅Phone和2in1设备支持）

**问题4：生命周期回调未触发**
```
Warning: onWindowStageWillDestroy not called
```
**解决方法**：确保正确实现UIAbility生命周期回调，检查窗口销毁流程

## 常见问题与解决方法

### Q1：游戏秒级启动不生效
**原因**：
- 设备不支持启动加速能力
- 系统判定不满足开启内存镜像条件（游戏热度、内存镜像数、磁盘换出量）
- 制作内存镜像期间（4s内）再次进入游戏
- 上划退出后10s内再次启动（DFR保护机制）

**解决方法**：
- 通过canIUse校验设备支持性
- 等待足够时间后再重新启动游戏（>10s）
- 检查系统日志确认内存镜像状态
- 优化游戏热度指标

### Q2：setSupportedProcessCache调用抛出异常
**原因**：
- 部分机型不支持设置进程资源的缓存
- ApplicationContext不存在
- 参数类型错误

**解决方法**：
- 使用try-catch捕获异常
- 检查UIAbility生命周期状态
- 确保参数为boolean类型
- 降级为正常启动流程

### Q3：游戏场景切换失败或超时
**原因**：
- 游戏引擎切换场景耗时过长
- 场景切换逻辑存在bug
- 网络或资源加载延迟

**解决方法**：
- 设置最大超时时间5s
- 优化场景切换逻辑，提前加载必要资源
- 超时后调用setSupportedProcessCache(false)取消支持
- 实现降级处理流程

### Q4：游戏启动时出现闪屏问题
**原因**：
- 缺少游戏健康公告闪屏
- 内存镜像界面加载延迟

**解决方法**：
- 根据上架审核规则增加游戏健康公告闪屏
- 优化闪屏加载速度
- 在闪屏后进入内存镜像界面

### Q5：多次AbilityStage调用冲突
**原因**：
- 存在多个AbilityStage实例
- 各AbilityStage调用setSupportedProcessCache参数不一致
- 进程退出后状态未保留

**解决方法**：
- 在各个AbilityStage中分别调用setSupportedProcessCache
- 配置相同的参数取值（true或false）
- 确保每次进程启动时重新设置

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "fastLaunchEnabled": true,
  "memoryMirrorEnabled": true,
  "sceneSwitchTime": 1200,
  "memoryMirrorCreateTime": 4000,
  "apiUsed": [
    "setSupportedProcessCache",
    "isLaunchMirrorEnabled"
  ],
  "lifecycleCallbacks": [
    "onCreate",
    "onWindowStageWillDestroy",
    "onDestroy"
  ],
  "deviceSupport": true,
  "apiVersion": "12+"
}
```

## 参考文档

- [API开发指南](references/graphics-accelerate-launch-development.md)
- [API参考说明-启动加速](references/graphics-accelerate-launchacceleration.md)
- [API参考说明-应用上下文](references/js-apis-inner-application-applicationcontext.md)

## 完整示例代码

- [ArkTS完整示例](assets/game_launch_acceleration_example.ets)
- [生命周期集成示例](assets/game_ability_lifecycle.ets)
- [错误处理示例](assets/error_handling_example.ets)
