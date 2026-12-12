---
name: hmos-screen-time-guard-kit-guard-strategy
description: 管理屏幕时间守护策略完整生命周期，包括添加/查询/修改/删除/启动/停止策略及运行数据查询，需用户授权和MANAGE_SCREEN_TIME_GUARD权限仅支持Phone/Tablet设备Stage模型，适用于家长控制、应用使用时长限制、防沉迷场景
---

# 屏幕时间守护策略管理技能

## 功能描述

本技能提供Screen Time Guard Kit守护策略的完整生命周期管理能力，涵盖以下七项核心功能：

- **添加策略**：调用`addGuardStrategy`创建管控策略，支持起止时间、总时长、共享时长三种策略类型
- **查询策略配置数据**：调用`queryGuardStrategies`获取当前应用下所有已添加的策略配置
- **查询策略运行数据**：调用`queryGuardStrategyData`获取INCLUSIVE_DURATION_TYPE策略的已使用时长
- **修改策略**：调用`updateGuardStrategy`更新已存在策略的时间规则、应用限制或名称
- **启动策略**：调用`startGuardStrategy`立即或定时启动已创建的管控策略
- **停止策略**：调用`stopGuardStrategy`停止正在执行的管控策略
- **删除策略**：调用`removeGuardStrategy`删除指定策略（正在执行时自动停止后删除）

## 使用场景

### 触发词
- "添加屏幕时间策略"、"创建管控策略"、"设置应用使用限制"
- "查询管控策略"、"获取策略列表"、"查看策略配置"
- "查询策略运行数据"、"获取策略使用时长"
- "修改管控策略"、"更新屏幕时间策略"、"调整管控规则"
- "启动管控策略"、"开启屏幕时间限制"、"定时启动策略"
- "停止管控策略"、"解除屏幕管控"
- "删除策略"、"移除策略"、"清理屏幕时间策略"

### 能做
- 创建、查询、修改、删除管控策略
- 启动（立即/定时）和停止管控策略
- 查询INCLUSIVE_DURATION_TYPE策略的已使用时长
- 设置三种时间策略类型和两种限制类型（允许/禁止清单）
- 通过TimeGuardExtensionAbility接收策略启动/停止回调

### 绝不做
- 不在用户未授权时调用任何管控接口
- 不在非Phone/Tablet设备上调用（返回801错误码）
- 不在非Stage模型环境下使用
- 不创建重复名称的策略（上限50条）
- 不重复启动已在执行的策略
- 不停止未启动的策略

### 补充
- 所有接口调用前必须先完成用户授权（requestUserAuth）
- 策略名称仅支持字母、数字和下划线，长度不超过64字符
- 应用token数组上限100个，策略总数上限50条
- 策略启动后系统时间被设置为不可修改
- 定时启动和查询运行数据功能需API 26.0.0及以上，其余功能需API 6.0.0(20)及以上

## 调用规范和规则

### 输入约束
- 策略名称：string类型，长度1-64字符，仅支持字母、数字和下划线
- 时间格式：startTime/endTime使用"HH:mm"格式，范围"00:00"-"23:59"，startTime与endTime不能相同
- 总时长范围：totalDuration为0-1440分钟
- 重复日期：repeat数组填1-7，代表周一到周日，空数组表示只执行一次
- 应用token数量：单个策略最多100个，策略总数上限50条

### 执行约束
- 异步调用模式：所有接口使用Promise异步回调
- 权限要求：ohos.permission.MANAGE_SCREEN_TIME_GUARD
- 模型约束：仅支持Stage模型
- 设备限制：仅支持Phone、Tablet设备，其他设备返回801错误码
- 系统能力：SystemCapability.ScreenTimeGuard.GuardService

### 内容约束
- 禁止使用重复的策略名称
- 禁止startTime与endTime相同（相同返回401错误码）
- INCLUSIVE_DURATION_TYPE类型仅支持TRUSTLIST_TYPE限制
- 禁止在未授权状态下调用任何接口
- 禁止修改不存在的策略或改为已存在的名称

### 降级约束
- 用户未授权：引导先调用requestUserAuth获取授权
- 权限不足：提示在module.json5中声明MANAGE_SCREEN_TIME_GUARD权限
- 设备不支持（801）：提示仅支持Phone/Tablet设备
- 策略不存在（1019000006）：提示先调用addGuardStrategy创建策略
- 策略未启动（1019000008）：提示先调用startGuardStrategy启动策略

## 调用流程和步骤

### 通用前置准备

所有策略管理操作前均需完成以下准备：

1. 确认已申请ohos.permission.MANAGE_SCREEN_TIME_GUARD权限
2. 确认已调用requestUserAuth获取用户授权
3. 确认设备类型为Phone或Tablet

**权限配置**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.MANAGE_SCREEN_TIME_GUARD",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**通用导入模块**：
```typescript
import { guardService } from '@kit.ScreenTimeGuardKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
```

**检查授权状态**：
```typescript
async function checkAuthStatus(): Promise<boolean> {
  try {
    const status = await guardService.getUserAuthStatus();
    if (status === guardService.AuthStatus.AUTH_GRANTED) {
      return true;
    }
    hilog.warn(0x0000, 'GuardService', `User not authorized, status: ${status}`);
    return false;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Auth check failed: ${err.code}, ${err.message}`);
    return false;
  }
}
```

> ⚠️ **ArkTS 注意**：不要在调用 `requestUserAuth` 前后对同一 `authStatus` 成员属性做"先 `!== AUTH_GRANTED` 再 `=== AUTH_GRANTED`"的二次比较。ArkTS 流分析在第一次判断后会收窄类型，且跨 `await`/方法调用不会重置，导致第二次比较触发 10505001 编译错误。推荐让 `requestUserAuth` 封装返回 `Promise<boolean>`，调用方直接用返回值判断，避免重复读取字段（详见"常见编译问题-问题5"）。

### 功能一：添加策略

**核心步骤**：
1. 检查授权状态并确认策略数量未超过50条上限
2. 定义GuardStrategy对象（选择时间策略类型和限制类型）
3. 调用addGuardStrategy接口创建策略
4. 通过queryGuardStrategies验证添加成功

**三种时间策略类型说明**：
- `START_END_TIME_TYPE`（起止时间）：必填startTime和endTime，可选repeat和totalDuration
- `TOTAL_DURATION_TYPE`（总时长）：必填totalDuration，startTime/endTime非必填
- `INCLUSIVE_DURATION_TYPE`（共享时长）：必填totalDuration，RestrictionType仅支持TRUSTLIST_TYPE

**示例代码**：
```typescript
async function addGuardStrategyExample(): Promise<void> {
  try {
    const guardStrategy: guardService.GuardStrategy = {
      name: 'WorkHoursLimit',
      timeStrategy: {
        type: guardService.TimeStrategyType.START_END_TIME_TYPE,
        startTime: '09:00',
        endTime: '18:00',
        repeat: [1, 2, 3, 4, 5]
      },
      appInfo: { appTokens: [] },
      appRestrictionType: guardService.RestrictionType.BLOCKLIST_TYPE
    };
    await guardService.addGuardStrategy(guardStrategy);
    hilog.info(0x0000, 'GuardService', 'Strategy added successfully');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `addGuardStrategy failed: ${err.code}, ${err.message}`);
  }
}
```

### 功能二：查询策略配置数据

**核心步骤**：
1. 检查授权状态
2. 调用queryGuardStrategies获取所有策略配置
3. 遍历解析每个策略的名称、时间策略、应用信息和限制类型

**示例代码**：
```typescript
async function queryAllStrategies(): Promise<guardService.GuardStrategy[]> {
  try {
    const strategies = await guardService.queryGuardStrategies();
    hilog.info(0x0000, 'GuardService', `Found ${strategies.length} strategies`);
    for (const strategy of strategies) {
      hilog.info(0x0000, 'GuardService',
        `Name: ${strategy.name}, Type: ${strategy.timeStrategy.type}, Restriction: ${strategy.appRestrictionType}`);
    }
    return strategies;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Query failed: ${err.code}, ${err.message}`);
    throw err;
  }
}
```

### 功能三：查询策略运行数据

**核心步骤**：
1. 验证策略名称格式（长度1-64字符，仅字母数字下划线）
2. 检查授权状态
3. 通过queryGuardStrategies验证策略存在且为INCLUSIVE_DURATION_TYPE类型
4. 调用queryGuardStrategyData获取已使用时长（需API 26.0.0+）

**示例代码**：
```typescript
async function queryStrategyRunData(strategyName: string): Promise<number> {
  if (!strategyName || strategyName.length > 64 || !/^[a-zA-Z0-9_]+$/.test(strategyName)) {
    hilog.error(0x0000, 'GuardService', 'Invalid strategy name');
    return -1;
  }
  try {
    const strategies = await guardService.queryGuardStrategies();
    const strategy = strategies.find(s => s.name === strategyName);
    if (!strategy) {
      hilog.error(0x0000, 'GuardService', `Strategy ${strategyName} not found`);
      return -1;
    }
    if (strategy.timeStrategy.type !== guardService.TimeStrategyType.INCLUSIVE_DURATION_TYPE) {
      hilog.error(0x0000, 'GuardService', 'Only INCLUSIVE_DURATION_TYPE supported');
      return -1;
    }
    const usageData = await guardService.queryGuardStrategyData(strategyName);
    hilog.info(0x0000, 'GuardService', `Usage duration: ${usageData.usageDuration} minutes`);
    return usageData.usageDuration;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Query failed: ${err.code}, ${err.message}`);
    return -1;
  }
}
```

### 功能四：修改策略

**核心步骤**：
1. 检查授权状态
2. 通过queryGuardStrategies确认待修改策略存在
3. 构建新的GuardStrategy对象（新名称不能与现有其他策略重复）
4. 调用updateGuardStrategy(oldName, newStrategy)更新策略
5. 注意：修改策略不会自动启动，需手动调用startGuardStrategy

**示例代码**：
```typescript
async function updateStrategy(oldName: string, newStrategy: guardService.GuardStrategy): Promise<void> {
  try {
    await guardService.updateGuardStrategy(oldName, newStrategy);
    hilog.info(0x0000, 'GuardService', `Strategy '${oldName}' updated successfully`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Update failed: ${err.code}, ${err.message}`);
    throw err;
  }
}
```

### 功能五：启动策略

**核心步骤**：
1. 确认策略已通过addGuardStrategy创建且未处于执行状态
2. 选择启动模式：立即启动或定时启动
3. 调用startGuardStrategy（立即：传strategyName；定时：传strategyName和startDate）
4. 可选：实现TimeGuardExtensionAbility.onStart接收回调
5. 策略启动后系统时间被设置为不可修改

**示例代码**：
```typescript
// 立即启动（API 6.0.0+）
async function startStrategy(name: string): Promise<void> {
  const nameRegex = /^[a-zA-Z0-9_]{1,64}$/;
  if (!nameRegex.test(name)) {
    hilog.error(0x0000, 'GuardService', 'Invalid strategy name');
    return;
  }
  try {
    await guardService.startGuardStrategy(name);
    hilog.info(0x0000, 'GuardService', `Strategy ${name} started immediately`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Start failed: ${err.code}, ${err.message}`);
  }
}

// 定时启动（API 26.0.0+）
async function startStrategyAtTime(name: string, startDate: Date): Promise<void> {
  try {
    await guardService.startGuardStrategy(name, startDate);
    hilog.info(0x0000, 'GuardService', `Strategy ${name} scheduled at ${startDate.toLocaleString()}`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Scheduled start failed: ${err.code}, ${err.message}`);
  }
}
```

**接收启动/停止回调**（可选）：
```typescript
import { TimeGuardExtensionAbility } from '@kit.ScreenTimeGuardKit';

export default class TimeGuardExtAbility extends TimeGuardExtensionAbility {
  async onStart(strategyName: string): Promise<void> {
    hilog.info(0x0000, 'TimeGuardExt', `Strategy ${strategyName} started`);
  }
  async onStop(strategyName: string): Promise<void> {
    hilog.info(0x0000, 'TimeGuardExt', `Strategy ${strategyName} stopped`);
  }
}
```

module.json5中配置ExtensionAbility：
```json
{
  "extensionAbilities": [
    {
      "name": "TimeGuardExtAbility",
      "type": "screenTimeGuard",
      "srcEntry": "./ets/timeguardextability/TimeGuardExtAbility.ets",
      "exported": false,
      "skills": [
        { "actions": ["action.ohos.timeGuard.listener"] }
      ]
    }
  ]
}
```

### 功能六：停止策略

**核心步骤**：
1. 验证策略名称格式
2. 调用stopGuardStrategy接口停止正在执行的策略
3. 停止后触发TimeGuardExtensionAbility.onStop回调
4. 若应用无启动状态策略，应用被设置为可卸载；若设备无启动状态策略，系统时间可修改

**示例代码**：
```typescript
async function stopStrategy(strategyName: string): Promise<void> {
  try {
    await guardService.stopGuardStrategy(strategyName);
    hilog.info(0x0000, 'GuardService', `Strategy ${strategyName} stopped successfully`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Stop failed: ${err.code}, ${err.message}`);
  }
}
```

### 功能七：删除策略

**核心步骤**：
1. 验证策略名称格式（长度1-64字符，仅字母数字下划线）
2. 可选：通过queryGuardStrategies确认策略存在
3. 调用removeGuardStrategy接口删除策略
4. 正在执行的策略会自动停止后删除，无需手动调用stopGuardStrategy

**示例代码**：
```typescript
async function removeStrategy(strategyName: string): Promise<void> {
  if (!strategyName || strategyName.length > 64 || !/^[a-zA-Z0-9_]+$/.test(strategyName)) {
    hilog.error(0x0000, 'GuardService', 'Invalid strategy name');
    throw new Error('Invalid strategy name');
  }
  try {
    await guardService.removeGuardStrategy(strategyName);
    hilog.info(0x0000, 'GuardService', `Strategy ${strategyName} removed successfully`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'GuardService', `Remove failed: ${err.code}, ${err.message}`);
    throw err;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败，应用缺少ohos.permission.MANAGE_SCREEN_TIME_GUARD | 在module.json5中声明该权限 |
| 401 | 参数错误：必填参数未指定、类型错误或校验失败 | 检查策略名称格式和策略对象参数 |
| 801 | 设备能力不支持，非Phone/Tablet设备 | 提示仅支持手机和平板设备 |
| 1019000001 | 内部错误，系统服务异常 | 记录日志，稍后重试 |
| 1019000002 | 用户未授权 | 先调用requestUserAuth获取用户授权 |
| 1019000003 | 用户取消授权 | 引导用户重新授权 |
| 1019000004 | 策略数量超限（上限50条） | 删除现有策略后重新添加 |
| 1019000005 | 策略名称重复 | 使用不同的策略名称 |
| 1019000006 | 策略不存在 | 检查策略名称或先调用addGuardStrategy创建 |
| 1019000007 | 策略已在执行中 | 先调用stopGuardStrategy停止策略 |
| 1019000008 | 策略未启动 | 先调用startGuardStrategy启动策略 |

## 编译和修复问题

### 环境要求
- HarmonyOS SDK：6.0.0(20)及以上（定时启动和查询运行数据需26.0.0+）
- 设备类型：Phone、Tablet
- 应用模型：Stage模型
- 开发语言：ArkTS

### 常见编译问题

**问题1：找不到guardService模块**
```
Error: Cannot find module '@kit.ScreenTimeGuardKit'
```
解决方法：确保HarmonyOS SDK版本不低于6.0.0(20)，在DevEco Studio中更新SDK并检查compileSdkVersion配置。

**问题2：权限未声明**
```
Error: Permission verification failed
```
解决方法：在module.json5的requestPermissions中添加ohos.permission.MANAGE_SCREEN_TIME_GUARD权限声明。

**问题3：定时启动接口不可用**
```
Error: Property 'startGuardStrategy' does not exist with 2 arguments
```
解决方法：定时启动功能需API 26.0.0+，检查compileSdkVersion或使用立即启动接口（仅传strategyName）。

**问题4：查询运行数据接口不存在**
```
Error: Property 'queryGuardStrategyData' does not exist
```
解决方法：该接口从API 26.0.0开始支持，更新HarmonyOS SDK到26.0.0+。

**问题5：AuthStatus二次比较报"comparison appears to be unintentional"（ArkTS 10505001）**
```
Error: This comparison appears to be unintentional because the types
'AuthStatus.AUTH_INIT | AuthStatus.AUTH_DENIED' and 'AuthStatus.AUTH_GRANTED'
have no overlap.
```
原因：先做 `if (this.authStatus !== AUTH_GRANTED)` 判空后，ArkTS 流分析会将
`this.authStatus` 类型收窄为 `AUTH_INIT | AUTH_DENIED`；随后 `await requestUserAuth()`
虽会改写该字段，但编译器不会跨方法调用/await 重置成员属性的收窄，导致紧接着的
`this.authStatus === AUTH_GRANTED` 被判定为永假、无类型重叠，编译报错。
解决方法：不要对同一成员属性做"先收窄再比较"的二次判断，推荐二选一：
1. 让 `requestUserAuth` 的封装函数直接返回 `Promise<boolean>`（成功 true / 失败 false），
   调用方 `return await this.requestAuth();` 即可，无需再读 `this.authStatus`；
2. 或在请求授权后调用 `guardService.getUserAuthStatus()` 重新获取一个未收窄的局部变量再比较。

**问题6：TimeStrategy对象用 `as` 强转缺字段被拒**
```
Error: Conversion of type ... to 'TimeStrategy' may be a mistake
```
原因：`{ type } as guardService.TimeStrategy` 在 strict 模式下对必填字段缺失会被拒绝。
解决方法：按 `TimeStrategyType` 分支构造完整对象字面量，不要用 `as` 强转补字段：
`START_END_TIME_TYPE` 必填 `startTime/endTime`（可选 `repeat`），
`TOTAL_DURATION_TYPE`/`INCLUSIVE_DURATION_TYPE` 必填 `totalDuration`。

## 常见问题与解决方法

### Q1：调用接口时返回1019000002错误
原因：用户未授权应用访问Screen Time Guard Kit。
解决方法：先调用guardService.requestUserAuth(context)请求用户授权，可通过getUserAuthStatus()检查授权状态。

### Q2：添加策略时返回1019000004错误
原因：策略数量超过50条上限。
解决方法：调用queryGuardStrategies查询现有策略，删除不需要的策略后再添加新策略。

### Q3：添加策略时返回1019000005错误
原因：策略名称已存在。
解决方法：调用queryGuardStrategies查询现有策略名称，使用不同的名称。

### Q4：启动策略时返回1019000006错误
原因：策略不存在，未通过addGuardStrategy创建。
解决方法：先调用addGuardStrategy创建策略，再调用startGuardStrategy启动。

### Q5：启动策略时返回1019000007错误
原因：策略已在执行中，不能重复启动。
解决方法：先调用stopGuardStrategy停止策略，或将其视为策略已启动的正常状态。

### Q6：停止策略时返回1019000008错误
原因：策略未启动，无法停止未执行的策略。
解决方法：确认策略已通过startGuardStrategy启动后再调用停止接口。

### Q7：查询策略运行数据时提示类型不支持
原因：queryGuardStrategyData仅支持INCLUSIVE_DURATION_TYPE类型的策略。
解决方法：创建策略时设置TimeStrategyType为INCLUSIVE_DURATION_TYPE，且RestrictionType为TRUSTLIST_TYPE。

### Q8：非Phone/Tablet设备返回801错误
原因：Screen Time Guard Kit仅支持Phone和Tablet设备。
解决方法：在调用前检查设备类型，非支持设备上提供替代方案或友好提示。

### Q9：策略修改后未立即生效
原因：修改策略不会自动启动策略。
解决方法：修改策略后需手动调用startGuardStrategy启动；若策略已在执行中，修改会立即生效。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "add|query|update|start|stop|remove|queryData",
  "strategyName": "WorkHoursLimit",
  "strategyCount": 5,
  "usageDuration": 120,
  "apiUsed": [
    "guardService.getUserAuthStatus",
    "guardService.addGuardStrategy",
    "guardService.queryGuardStrategies"
  ],
  "timestamp": "2026-10-22T10:30:00.000Z"
}
```

## 参考文档

- [API开发指南 - 添加策略](references/screentimeguard-add-guard-strategy.md)
- [API开发指南 - 启动策略](references/screentimeguard-start-guard-strategy.md)
- [API开发指南 - 查询策略运行数据](references/screentimeguard-query-guard-strategy-data.md)
- [API参考 - GuardService](references/screentimeguard-guardservice.md)
- [API参考 - TimeGuardExtensionAbility](references/screentimeguard-timeguardextensionability.md)

## 完整示例代码

- [添加策略示例 - 含三种策略类型](assets/add_guard_strategy_example.ets)
- [查询策略配置数据示例](assets/query_strategies_example.ets)
- [查询策略运行数据示例](assets/example.ets)
- [启动策略完整工作流示例](assets/example_complete_workflow.ets)
- [停止策略示例](assets/stop_strategy_example.ets)
- [删除策略示例](assets/remove_strategy_example.ets)
- [修改策略示例](assets/update-strategy-example.ets)
