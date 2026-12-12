---
name: hmos-screen-time-guard-kit-screentimeguard-app-redirection
description: 处理拦截页跳转至管控应用，接收并解析Want参数中的管控规则信息（token、策略名称、应用访问限制标识），支持在onCreate和onNewWant回调中处理，适用于屏幕时间守护场景
---

# 拦截页跳转至管控应用技能

## 功能描述

本技能提供Screen Time Guard Kit（屏幕时间守护服务）中拦截页跳转至管控应用的能力。当被管控应用因管控规则生效而不可用时，健康使用设备会拉起拦截页面，用户点击跳转按钮后，健康使用设备将调用startAbility接口拉起管控应用，并在Want参数中携带当前管控规则相关信息（包括被管控应用token、策略名称、应用访问限制标识）。管控应用可在入口Ability的onCreate和onNewWant回调中接收并解析这些参数，以获取当前管控规则信息并进行相应的业务处理。

**API版本要求**：从API version 26.0.0版本开始支持

**核心能力**：
- 接收拦截页跳转请求
- 解析Want参数中的管控规则信息
- 处理token、strategyNames、isSetAppsRestriction参数
- 支持冷启动（onCreate）和热启动（onNewWant）场景

## 使用场景

### 触发词
- "拦截页跳转"
- "管控应用跳转"
- "接收管控规则信息"
- "解析Want参数"
- "Screen Time Guard Kit跳转"
- "屏幕时间守护跳转"

### 能做
- 接收健康使用设备传递的Want参数
- 解析token参数获取被管控应用标识
- 解析strategyNames参数获取生效的策略名称列表
- 解析isSetAppsRestriction参数判断是否包含应用访问限制规则
- 在onCreate回调中处理冷启动场景的跳转
- 在onNewWant回调中处理热启动场景的跳转
- 根据管控规则信息进行相应的业务逻辑处理

### 绝不做
- 不主动拉起被管控应用
- 不修改或删除管控规则
- 不处理与管控规则无关的其他Want参数
- 不进行权限申请（权限申请应在开发前提阶段完成）

### 补充
- 必须先完成用户授权（参考请求用户授权章节）
- Want参数由健康使用设备自动传递，开发者只需接收和解析
- strategyNames可能包含多个策略名称
- isSetAppsRestriction为true时，表示正在生效的规则包含应用访问限制，但应用访问限制规则名称不会体现在strategyNames参数中

## 调用规范和规则

### 输入约束
- Want参数类型：必须符合ArkTS Want类型定义
- token类型：string
- strategyNames类型：string[]
- isSetAppsRestriction类型：boolean
- 参数来源：由健康使用设备自动传递，开发者无需手动构造

### 执行约束
- 最大处理耗时：建议不超过100ms（避免阻塞UIAbility启动）
- 异常处理：必须包含try-catch捕获异常
- 空值判断：必须判断参数是否存在再进行解析

### 内容约束
- 禁止在onCreate/onNewWant中执行耗时操作
- 禁止同步读取大文件或执行网络请求
- 禁止阻塞主线程

### 降级约束
- 参数缺失：记录日志并使用默认值，不阻塞应用启动
- 参数类型错误：使用类型判断后进行类型转换或忽略
- 解析失败：记录错误日志，降级为空值处理

## 调用流程和步骤

### 步骤1：导入必要模块

**前置准备**：
1. 确保已完成用户授权申请

**代码示例**：
```typescript
import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
```

### 步骤2：定义参数解析和存储工具类

**说明**：创建Utils工具类用于存储和管理管控规则信息

**⚠️ 命名约束**：ArkTS 不允许同一类中存在同名的字段与方法。下例中 `isSetAppsRestriction` 是方法名，因此私有字段必须改名为 `appsRestrictionFlag`（或其他不同名），否则编译报 `Duplicate identifier 'isSetAppsRestriction'`。

**代码示例**：
```typescript
// utils/Utils.ets
import { hilog } from '@kit.PerformanceAnalysisKit';

interface ControlSummary {
  callerBundleName: string;
  token: string;
  strategyCount: number;
  strategies: string[];
  isSetAppsRestriction: boolean;
}

export default class Utils {
  private static callerBundleName: string = '';
  private static token: string = '';
  private static strategyNames: string[] = [];
  // 注意：私有字段不能与方法 isSetAppsRestriction() 同名，否则触发 Duplicate identifier
  private static appsRestrictionFlag: boolean = false;

  static setCallerBundleName(bundleName: string): void {
    Utils.callerBundleName = bundleName;
    hilog.info(0x0000, 'Utils', `Caller bundle name: ${bundleName}`);
  }

  static getCallerBundleName(): string {
    return Utils.callerBundleName;
  }

  static setControlDetails(token: string, strategyNames: string[], isSetAppsRestriction: boolean): void {
    Utils.token = token;
    Utils.strategyNames = strategyNames;
    Utils.appsRestrictionFlag = isSetAppsRestriction;
    
    hilog.info(0x0000, 'Utils', `Token: ${token}`);
    hilog.info(0x0000, 'Utils', `Strategy names: ${JSON.stringify(strategyNames)}`);
    hilog.info(0x0000, 'Utils', `Is set apps restriction: ${isSetAppsRestriction}`);
  }

  static getToken(): string {
    return Utils.token;
  }

  static getStrategyNames(): string[] {
    return Utils.strategyNames;
  }

  static isSetAppsRestriction(): boolean {
    return Utils.appsRestrictionFlag;
  }

  static isFromInterceptionPage(): boolean {
    return Utils.token !== '';
  }

  static clearControlDetails(): void {
    Utils.callerBundleName = '';
    Utils.token = '';
    Utils.strategyNames = [];
    Utils.appsRestrictionFlag = false;
    hilog.info(0x0000, 'Utils', 'Control details cleared');
  }
}
```

**提示**：如需序列化输出管控规则摘要，应先定义 `interface ControlSummary` 再 `JSON.stringify(summary)`，避免使用未声明类型的对象字面量（ArkTS 严格模式禁止未类型化的对象字面量）。

### 步骤3：在onCreate回调中接收和解析Want参数

**说明**：UIAbility冷启动时会触发onCreate回调

**⚠️ 启动模式约束**：为使 `onNewWant` 在热启动时被触发，需在 `module.json5` 中将 `EntryAbility` 的 `launchType` 设为 `"singleton"`（默认 `standard` 会每次新建实例，仅触发 `onCreate`）。示例片段：
```json
{
  "name": "EntryAbility",
  "launchType": "singleton",
  "exported": true,
  "skills": [ { "entities": ["entity.system.home"], "actions": ["ohos.want.action.home"] } ]
}
```

**⚠️ 类型安全**：`want.parameters['token'] as string` 在参数缺失时会得到 `undefined`，建议使用 `safeGetString` 等辅助方法做 null/undefined 判断与类型转换（参考步骤6）。

**代码示例**：
```typescript
import { UIAbility, Want, AbilityConstant } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import Utils from '../utils/Utils';

const DOMAIN = 0x0000;
const TAG = 'GuardService';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onCreate');
    
    try {
      // 1. 获取调用方Bundle名称（可选）
      if (want.parameters && want.parameters['ohos.aafwk.param.callerBundleName']) {
        const callerBundleName = String(want.parameters['ohos.aafwk.param.callerBundleName']);
        Utils.setCallerBundleName(callerBundleName);
      }

      // 2. 解析管控规则相关参数（使用安全类型转换）
      if (want.parameters) {
        const parameters: Record<string, Object> = want.parameters;
        const token = this.safeGetString(parameters, 'token', '');
        const strategyNames = this.safeGetStringArray(parameters, 'strategyNames', []);
        const isSetAppsRestriction = this.safeGetBoolean(parameters, 'isSetAppsRestriction', false);
        
        // 3. 存储管控规则信息
        Utils.setControlDetails(token, strategyNames, isSetAppsRestriction);
        
        hilog.info(DOMAIN, TAG, 'Control details received successfully');
      } else {
        hilog.warn(DOMAIN, TAG, 'No parameters in Want');
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to parse Want parameters: ${JSON.stringify(error)}`);
    }
  }

  // safeGetString / safeGetStringArray / safeGetBoolean 见步骤6
  // ... 其他生命周期方法
}
```

### 步骤4：在onNewWant回调中接收和解析Want参数

**说明**：UIAbility热启动（已在后台）时会触发onNewWant回调。需 `launchType: singleton` 配置（见步骤3）。

**代码示例**：
```typescript
export default class EntryAbility extends UIAbility {
  // ... onCreate方法

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'onNewWant');
    
    try {
      // 1. 获取调用方Bundle名称（可选）
      if (want.parameters && want.parameters['ohos.aafwk.param.callerBundleName']) {
        const callerBundleName = String(want.parameters['ohos.aafwk.param.callerBundleName']);
        Utils.setCallerBundleName(callerBundleName);
      }

      // 2. 解析管控规则相关参数
      if (want.parameters) {
        const parameters: Record<string, Object> = want.parameters;
        const token = this.safeGetString(parameters, 'token', '');
        const strategyNames = this.safeGetStringArray(parameters, 'strategyNames', []);
        const isSetAppsRestriction = this.safeGetBoolean(parameters, 'isSetAppsRestriction', false);
        
        // 3. 更新管控规则信息
        Utils.setControlDetails(token, strategyNames, isSetAppsRestriction);
        
        hilog.info(DOMAIN, TAG, 'Control details updated successfully');
      } else {
        hilog.warn(DOMAIN, TAG, 'No parameters in Want');
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, `Failed to parse Want parameters: ${JSON.stringify(error)}`);
    }
  }

  // ... 其他生命周期方法
}
```

### 步骤5：使用管控规则信息进行业务处理

**说明**：在UI或其他业务逻辑中使用解析后的管控规则信息

**代码示例**：
```typescript
// pages/Index.ets
import Utils from '../utils/Utils';

@Entry
@Component
struct Index {
  build() {
    Column() {
      Text('管控规则信息')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
      
      // 显示被管控应用Token
      Text(`被管控应用Token: ${Utils.getToken() || '无'}`)
        .fontSize(16)
        .margin({ top: 10 })
      
      // 显示策略名称列表
      Text(`生效策略: ${Utils.getStrategyNames().join(', ') || '无'}`)
        .fontSize(16)
        .margin({ top: 10 })
      
      // 显示是否包含应用访问限制
      Text(`包含应用访问限制: ${Utils.isSetAppsRestriction() ? '是' : '否'}`)
        .fontSize(16)
        .margin({ top: 10 })
      
      // 根据管控规则显示相应的UI或执行业务逻辑
      if (Utils.isSetAppsRestriction()) {
        Text('当前规则包含应用访问限制')
          .fontSize(14)
          .fontColor(Color.Red)
          .margin({ top: 10 })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
```

### 步骤6：错误处理和降级方案

**说明**：完善的错误处理机制

**代码示例**：
```typescript
export default class EntryAbility extends UIAbility {
  private parseControlParameters(want: Want): void {
    try {
      if (!want.parameters) {
        hilog.warn(0x0000, 'GuardService', 'No parameters in Want, using default values');
        Utils.setControlDetails('', [], false);
        return;
      }

      // 安全的类型转换和空值判断
      const parameters: Record<string, Object> = want.parameters;
      const token = this.safeGetString(parameters, 'token', '');
      const strategyNames = this.safeGetStringArray(parameters, 'strategyNames', []);
      const isSetAppsRestriction = this.safeGetBoolean(parameters, 'isSetAppsRestriction', false);
      
      Utils.setControlDetails(token, strategyNames, isSetAppsRestriction);
      
    } catch (error) {
      hilog.error(0x0000, 'GuardService', `Parse error: ${JSON.stringify(error)}`);
      // 降级方案：使用默认值
      Utils.setControlDetails('', [], false);
    }
  }

  private safeGetString(parameters: Record<string, Object>, key: string, defaultValue: string): string {
    const value: Object | undefined = parameters[key];
    if (value !== undefined && value !== null) {
      return String(value);
    }
    return defaultValue;
  }

  private safeGetStringArray(parameters: Record<string, Object>, key: string, defaultValue: string[]): string[] {
    const value: Object | undefined = parameters[key];
    if (value !== undefined && value !== null && Array.isArray(value)) {
      const arr: Object[] = value;
      const result: string[] = [];
      for (const item of arr) {
        result.push(String(item));
      }
      return result;
    }
    return defaultValue;
  }

  private safeGetBoolean(parameters: Record<string, Object>, key: string, defaultValue: boolean): boolean {
    const value: Object | undefined = parameters[key];
    if (value !== undefined && value !== null) {
      if (typeof value === 'boolean') {
        return value as boolean;
      }
      return Boolean(value);
    }
    return defaultValue;
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'GuardService', 'onCreate');
    this.parseControlParameters(want);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(0x0000, 'GuardService', 'onNewWant');
    this.parseControlParameters(want);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 应用没有权限调用接口 | 检查是否已申请用户授权，参考请求用户授权章节 |
| 401 | 参数错误，可能是参数类型不正确 | 检查Want参数类型，确保参数类型符合预期 |
| 16000001 | 指定的Ability不存在 | 检查module.json5配置，确保Ability正确注册 |
| 16000002 | Ability类型错误 | 确认Ability类型是否为UIAbility |
| 16000004 | 无法启动不可见组件 | 检查Ability的visible属性配置 |
| 16000011 | Context不存在 | 确认UIAbility已正确初始化 |
| 参数类型错误 | Want参数类型转换失败 | 使用安全的类型转换方法，添加类型判断 |
| 参数缺失 | Want中不包含期望的参数 | 检查调用方是否正确传递参数，使用默认值降级处理 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.AbilityKit": "^1.0.0",
    "@kit.PerformanceAnalysisKit": "^1.0.0",
    "@kit.ArkUI": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK：API version 26及以上
- DevEco Studio：4.0及以上
- Node.js：14.19.1及以上

### 常见编译问题

**问题1：找不到@kit.AbilityKit模块**
```
Error: Cannot find module '@kit.AbilityKit'
```
**解决方法**：确保在module.json5中正确声明依赖，并同步项目

**问题2：Want参数类型错误**
```
Error: Type 'string' is not assignable to type 'string[]'
```
**解决方法**：使用类型判断和安全转换，参考步骤6的错误处理代码

**问题3：onCreate回调未被触发**
```
Warning: onCreate not triggered
```
**解决方法**：检查UIAbility是否在module.json5中正确注册，确认启动模式配置

**问题4：onNewWant回调未被触发**
```
热启动拦截页跳转时，onNewWant未执行，仅onCreate被调用
```
**解决方法**：在 `module.json5` 的 `EntryAbility` 中显式声明 `"launchType": "singleton"`。默认 `standard` 模式每次启动都新建实例，只触发 `onCreate`；改为 `singleton` 后，已存在的实例会被复用并触发 `onNewWant`。

**问题5：ArkTS 报 `Duplicate identifier`**
```
error: Duplicate identifier 'isSetAppsRestriction'
```
**原因**：ArkTS 不允许同一类中存在同名的字段与方法。若 `private static isSetAppsRestriction` 字段与 `static isSetAppsRestriction()` 方法同名，编译器会报重复标识符。
**解决方法**：将私有字段重命名（如 `appsRestrictionFlag`），保留方法名不变。

**问题6：编译报 `Failed to find file 'filesInfo.txt' during input file resolution`**
```
ERROR: ArkTS: Failed to execute es2abc.
Error Message: Failed to find file '.../default@CompileArkTS/esmodule/debug/filesInfo.txt' during input file resolution.
```
**原因**：工程根目录所在路径过长，导致构建产物路径（如 `…/entry/build/default/cache/default/default@CompileArkTS/esmodule/debug/filesInfo.txt`）超过 Windows `MAX_PATH`（260 字符）限制。`es2abc` 无法读取已生成的中间文件，即使该文件实际存在。注意：通过 `mklink /J` 创建的 junction 会被 hvigor 解析为真实长路径，junction 不能规避此问题。
**解决方法**：将工程创建在物理短路径上（如 `C:\xxx`），确保 `…/default@CompileArkTS/esmodule/debug/filesInfo.txt` 全路径长度 < 260 字符。可通过短路径创建工程后，在 `module.json5` 中完成场景代码，再执行构建。

**问题7：ArkTS 报对象字面量未类型化（严格模式）**
```
error: Object literal must specify a type.
```
**原因**：开启了 `useNormalizedOHMUrl` 等严格模式选项后，ArkTS 禁止未声明类型的对象字面量。
**解决方法**：先定义 `interface`（如 `ControlSummary`），再用 `const summary: ControlSummary = {...}` 进行序列化输出。

## 常见问题与解决方法

### Q1：如何判断是否是从拦截页跳转过来的？
**原因**：需要区分普通启动和拦截页跳转启动
**解决方法**：
- 检查Want.parameters中是否包含'token'、'strategyNames'、'isSetAppsRestriction'参数
- 如果包含这些参数，则表示是从拦截页跳转
- 示例代码：
```typescript
if (want.parameters && want.parameters['token']) {
  // 从拦截页跳转
  this.parseControlParameters(want);
} else {
  // 普通启动
  hilog.info(0x0000, 'GuardService', 'Normal launch');
}
```

### Q2：strategyNames参数为什么可能为空数组？
**原因**：如果没有时间守护策略对该应用进行管控，或者只有应用访问限制规则
**解决方法**：
- 检查isSetAppsRestriction参数，如果为true，表示包含应用访问限制规则
- 应用访问限制规则名称不会体现在strategyNames参数中
- 示例代码：
```typescript
if (Utils.getStrategyNames().length === 0) {
  if (Utils.isSetAppsRestriction()) {
    // 只有应用访问限制规则
    hilog.info(0x0000, 'GuardService', 'Only app restriction is set');
  } else {
    // 没有生效的规则
    hilog.info(0x0000, 'GuardService', 'No active rules');
  }
}
```

### Q3：onCreate和onNewWant的区别是什么？
**原因**：需要理解UIAbility的启动模式
**解决方法**：
- onCreate：UIAbility冷启动时触发（应用未在运行）
- onNewWant：UIAbility热启动时触发（应用已在后台运行）
- 两者都需要处理Want参数解析，确保完整覆盖所有启动场景

### Q4：参数解析失败如何处理？
**原因**：参数可能不存在、类型不匹配或值为空
**解决方法**：
- 使用try-catch捕获异常
- 提供默认值进行降级处理
- 记录错误日志便于排查
- 参考步骤6的错误处理代码

### Q5：如何测试拦截页跳转功能？
**原因**：需要模拟健康使用设备传递Want参数
**解决方法**：
- 使用DevEco Studio的调试功能，在启动配置中添加Want参数
- 示例启动参数（launch.json）：
```json
{
  "parameters": {
    "token": "test_token_123",
    "strategyNames": ["策略1", "策略2"],
    "isSetAppsRestriction": true
  }
}
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "token": "被管控应用的token",
  "strategyNames": ["策略名称1", "策略名称2"],
  "isSetAppsRestriction": false,
  "callerBundleName": "调用方Bundle名称",
  "apiUsed": [
    "UIAbility.onCreate",
    "UIAbility.onNewWant",
    "Want.parameters"
  ],
  "message": "成功接收并解析管控规则信息"
}
```

## 参考文档

- [API开发指南：拦截页跳转至管控应用](references/screentimeguard-app-redirection.md)
- [开发指南：请求用户授权](references/screentimeguard-request-user-auth.md)
- [开发指南：设置应用访问限制](references/screentimeguard-set-apps-restriction.md)

## 完整示例代码

- [ArkTS示例：拦截页跳转处理](assets/app-redirection-example.ets)
- [工具类：参数解析和存储](assets/utils.ets)
- [UI示例：管控规则显示](assets/control-info-page.ets)
