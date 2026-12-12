---
name: hmos-screen-time-guard-kit-apps-restriction
description: 设置与解除应用访问限制能力，支持禁用清单和许可清单两种模式对指定应用token数组进行管控与对称释放，需声明ohos.permission.MANAGE_SCREEN_TIME_GUARD权限并完成用户授权，仅支持Phone/Tablet设备Stage模型且单次最多100个应用token，适用于家长管控、企业设备管理、临时恢复应用访问等场景
---

# 设置与解除应用访问限制技能

## 功能描述

本技能基于 Screen Time Guard Kit 的 `guardService.setAppsRestriction` 与 `guardService.releaseAppsRestriction` 接口，提供应用访问限制的设置与解除能力。两个接口共享相同的入参（`AppInfo` + `RestrictionType`）与授权前置条件，且必须对称使用，因此合并为一套完整管控闭环。

- **禁用清单模式（BLOCKLIST_TYPE，值=2）**：对 `appInfo` 内的应用做限制（解除时对数组内应用解除）。
- **许可清单模式（TRUSTLIST_TYPE，值=1）**：对 `appInfo` 外的应用做限制（解除时对数组外应用解除）。

核心能力：
- 根据应用 token 数组设置/解除访问限制，两种限制模式互斥且以最新一次调用为准。
- 提供 `requestUserAuth` / `getUserAuthStatus` / `revokeUserAuth` 配套授权闭环。
- 通过 `appPicker.startAppPicker` 获取有效 token（无法硬编码）。
- 自动过滤被其他三方应用或健康使用设备策略管控的应用（解除时仅解除本应用设置的限制）。

## 接口与类型速查

### 核心接口

| 接口 | 签名 | 权限 | 起始版本 |
| --- | --- | --- | --- |
| 设置限制 | `setAppsRestriction(appInfo: AppInfo, restrictionType: RestrictionType): Promise<void>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |
| 解除限制 | `releaseAppsRestriction(appInfo: AppInfo, restrictionType: RestrictionType): Promise<void>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |
| 请求授权 | `requestUserAuth(context: common.UIAbilityContext): Promise<void>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |
| 授权状态 | `getUserAuthStatus(): Promise<AuthStatus>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |
| 取消授权 | `revokeUserAuth(): Promise<void>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |
| 应用选择 | `appPicker.startAppPicker(context: common.Context, appSelection: AppInfo): Promise<string[]>` | `MANAGE_SCREEN_TIME_GUARD` | 6.0.0(20) |

### 类型定义

```typescript
// 应用 token 信息
interface AppInfo {
  appTokens: string[]; // 数组上限 100，可空数组
}

// 限制类型枚举
enum RestrictionType {
  TRUSTLIST_TYPE = 1, // 许可清单：对 appInfo 外应用限制
  BLOCKLIST_TYPE = 2  // 禁用清单：对 appInfo 内应用限制
}

// 用户授权状态枚举
enum AuthStatus {
  AUTH_INIT = -1,    // 初始状态
  AUTH_GRANTED = 0,  // 已授权
  AUTH_DENIED = 1    // 已拒绝
}
```

### 错误码枚举

| 名称 | 值 | 说明 |
| --- | --- | --- |
| INTERNAL_ERROR | 1019000001 | 内部错误 |
| USER_NOT_AUTHORIZED | 1019000002 | 用户未授权 |
| USER_CANCELED | 1019000003 | 用户取消 |
| INVALID_PARAM | 1019000009 | 无效参数（6.0.2(22) 起） |

## 使用场景

### 触发词
- "设置应用访问限制" / "解除应用访问限制"
- "限制应用访问" / "恢复应用访问权限"
- "应用禁用清单" / "应用许可清单"
- "禁止应用运行" / "解除禁用清单"
- "家长管控应用" / "企业设备管理"

### 能做
- 设置禁用清单：对指定应用数组中的应用进行访问限制。
- 设置许可清单：仅允许指定应用数组中的应用访问，限制其他应用。
- 解除禁用/许可清单：传入与设置时对称的限制类型和 token 数组，解除本应用设置的限制。
- 处理边界场景：空数组、最大 token 数量、重复调用覆盖、类型对称匹配。
- 自动权限与授权校验：检查 `MANAGE_SCREEN_TIME_GUARD` 权限声明与用户授权状态。

### 绝不做
- 不直接获取应用 token（必须先调用 `appPicker.startAppPicker` 让用户选择）。
- 不解除被其他三方应用或健康使用设备策略管控的应用限制。
- 不处理与本应用限制类型不匹配的解除请求（返回参数错误）。
- 不处理设备不支持的场景（非 Phone/Tablet 设备返回 801）。
- 不修改应用列表（仅设置/解除访问限制，不增删应用）。
- 不在未授权或未声明权限状态下调用接口。

### 补充
- **前置条件**：必须先调用 `requestUserAuth(context)` 获取用户授权（`AuthStatus.AUTH_GRANTED`）。
- **权限要求**：`module.json5` 中声明 `ohos.permission.MANAGE_SCREEN_TIME_GUARD`。
- **设备限制**：仅支持 Phone、Tablet 设备，其他设备返回 801。
- **模型约束**：仅支持 Stage 模型。
- **系统能力**：`SystemCapability.ScreenTimeGuard.GuardService`。
- **对称约束**：解除限制必须与设置时的限制类型一致，否则返回参数错误；若之前未做过 `setAppsRestriction` 管控，解除亦为参数错误。
- **空数组语义**：
  - 禁用清单 + 空数组：不对任何应用做限制/解除（相当于无管控）。
  - 许可清单 + 空数组：对除系统内置许可清单应用（电话、联系人、设置、未成年人模式）、管控发起应用本身、已授权管控应用之外的所有应用做限制/解除。
- **重复调用**：同一管控应用多次调用 `setAppsRestriction`，以最新一次限制为准。

## 调用规范和规则

### 输入约束
- **应用 token 数量**：`AppInfo.appTokens` 数组上限 100 个。
- **token 有效性**：必须为 `startAppPicker` 返回的有效 token；含无效 token 时取其中正常 token 处理，全部无效或类型不匹配则返回 1019000009（6.0.2(22) 起）。
- **限制类型**：必须为 `RestrictionType` 枚举值（`BLOCKLIST_TYPE`=2 或 `TRUSTLIST_TYPE`=1）。
- **参数必填**：`appInfo` 与 `restrictionType` 均为必填。
- **context 类型**：`requestUserAuth` 与 `startAppPicker` 需要 `common.UIAbilityContext`（通过 `getUIContext().getHostContext()` 获取）。

### 执行约束
- **异步模式**：使用 Promise 异步回调，建议 `async/await`。
- **超时建议**：设置 10 秒超时，避免长时间阻塞。
- **授权状态**：调用前必须确认 `getUserAuthStatus()` 返回 `AUTH_GRANTED`。
- **对称调用**：解除限制的类型必须与设置时一致。
- **跨 await 状态传递**：不要在 `await` 之后回读枚举型 `@State` 成员（如 `this.authStatus`）做相等性判断，ArkTS 控制流分析会保留 await 前的收窄，触发"类型无重叠"编译错误；应让被调方法返回 `boolean`/枚举局部变量供调用方判断（详见"常见编译问题-问题6"）。

### 内容约束
- 禁止在未授权状态下调用。
- 禁止使用硬编码或无效的应用 token。
- 禁止在非 Phone/Tablet 设备上调用（返回 801）。
- 禁止传入超过 100 个 token。
- 禁止忽略错误处理直接吞异常。

### 降级约束
- **用户未授权（1019000002）**：先调用 `requestUserAuth` 重新获取授权；用户拒绝则提示手动授权。
- **权限缺失（201）**：提示在 `module.json5` 声明 `MANAGE_SCREEN_TIME_GUARD` 权限。
- **设备不支持（801）**：提示仅支持 Phone/Tablet 设备。
- **参数错误（401 / 1019000009）**：检查 token 有效性、数组上限、限制类型对称性。
- **内部错误（1019000001）**：稍后重试。

## 调用流程和步骤

### 步骤1：准备阶段 - 前置校验

1. 检查 `module.json5` 是否声明 `ohos.permission.MANAGE_SCREEN_TIME_GUARD`。
2. 装备 `UIAbilityContext`（`getUIContext().getHostContext()`）。
3. 检查设备类型（仅 Phone/Tablet 支持）。
4. 调用 `getUserAuthStatus()` 验证授权状态，未授权则先 `requestUserAuth`。

```typescript
import { guardService, appPicker } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'AppsRestriction';
const DOMAIN = 0x0000;

const context: common.UIAbilityContext =
  this.getUIContext().getHostContext() as common.UIAbilityContext;
// appTokens 需通过 appPicker.startAppPicker 获取
const appTokens: string[] = [];
const appInfo: guardService.AppInfo = { appTokens };
const restrictionType: guardService.RestrictionType =
  guardService.RestrictionType.BLOCKLIST_TYPE;
```

### 步骤2：获取应用 token

调用应用选择页让用户勾选应用，返回的 token 数组作为后续设置/解除限制的入参。

```typescript
async function pickApps(
  context: common.UIAbilityContext,
  selected: string[]
): Promise<string[]> {
  try {
    const tokens = await appPicker.startAppPicker(
      context, { appTokens: selected });
    hilog.info(DOMAIN, TAG, `picked ${tokens.length} apps`);
    return tokens;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG, `startAppPicker failed: ${err.code}`);
    return selected;
  }
}
```

### 步骤3：调用 API - 设置应用访问限制

```typescript
async function setAppsRestriction(
  appInfo: guardService.AppInfo,
  restrictionType: guardService.RestrictionType
): Promise<void> {
  try {
    await guardService.setAppsRestriction(appInfo, restrictionType);
    hilog.info(DOMAIN, TAG, 'setAppsRestriction success');
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG,
      `setAppsRestriction failed, code: ${err.code}, message: ${err.message}`);
    throw error;
  }
}
```

### 步骤4：调用 API - 解除应用访问限制

解除时传入的 `restrictionType` 与 `appTokens` 必须与设置时对称；传入数组需包含设置时的全部 token 才能完全解除。

```typescript
async function releaseAppsRestriction(
  appInfo: guardService.AppInfo,
  restrictionType: guardService.RestrictionType
): Promise<void> {
  try {
    await guardService.releaseAppsRestriction(appInfo, restrictionType);
    hilog.info(DOMAIN, TAG, 'releaseAppsRestriction success');
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    hilog.error(DOMAIN, TAG,
      `releaseAppsRestriction failed, code: ${err.code}, message: ${err.message}`);
    throw error;
  }
}
```

### 步骤5：错误处理与降级

未授权时自动尝试重新授权后再调用；其余错误按错误码分发处理。

```typescript
function handleRestrictionError(err: BusinessError): string {
  switch (err.code) {
    case 201:
      return '权限验证失败，请声明 MANAGE_SCREEN_TIME_GUARD 权限';
    case 401:
      return '参数错误，请检查 appInfo 与 restrictionType';
    case 801:
      return '设备不支持，仅支持 Phone/Tablet 设备';
    case 1019000001:
      return '内部错误，请稍后重试';
    case 1019000002:
      return '用户未授权，请先调用 requestUserAuth';
    case 1019000003:
      return '用户取消操作';
    case 1019000009:
      return '无效参数，检查 token 有效性或解除类型对称性';
    default:
      return `未知错误: ${err.code}, ${err.message}`;
  }
}

async function setWithFallback(
  context: common.UIAbilityContext,
  appInfo: guardService.AppInfo,
  restrictionType: guardService.RestrictionType
): Promise<boolean> {
  try {
    await guardService.requestUserAuth(context);
    await guardService.setAppsRestriction(appInfo, restrictionType);
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    if (err.code === 1019000002) {
      hilog.warn(DOMAIN, TAG, 'User not authorized, retrying...');
      try {
        await guardService.requestUserAuth(context);
        await guardService.setAppsRestriction(appInfo, restrictionType);
        return true;
      } catch (retryErr) {
        hilog.error(DOMAIN, TAG, 'Authorization failed or denied');
        return false;
      }
    }
    hilog.error(DOMAIN, TAG, handleRestrictionError(err));
    return false;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败 | 在 `module.json5` 中声明 `ohos.permission.MANAGE_SCREEN_TIME_GUARD`，填写 `reason` 与 `usedScene` |
| 401 | 参数错误 | 检查 `appInfo`、`restrictionType` 是否正确，必填参数是否齐全 |
| 801 | 设备能力不支持 | 仅在 Phone/Tablet 设备调用，其他设备不支持 |
| 1019000001 | 内部错误 | 稍后重试，检查系统状态 |
| 1019000002 | 用户未授权 | 先调用 `requestUserAuth` 获取授权 |
| 1019000003 | 用户取消 | 用户在授权/选择页取消，无需重试 |
| 1019000009 | 无效参数（6.0.2(22) 起） | 检查 token 有效性、解除限制类型与设置类型是否对称匹配 |

## 编译和修复问题

### 依赖声明

`oh-package.json5`：
```json
{
  "dependencies": {
    "@kit.ScreenTimeGuardKit": "^6.0.0",
    "@kit.AbilityKit": "^6.0.0",
    "@kit.PerformanceAnalysisKit": "^6.0.0",
    "@kit.BasicServicesKit": "^6.0.0"
  }
}
```

`module.json5` 权限声明：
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

### 环境要求
- HarmonyOS API 版本：6.0.0(20) 及以上（`1019000009` 错误码需 6.0.2(22)）。
- 设备类型：Phone、Tablet。
- 应用模型：Stage 模型。
- 系统能力：`SystemCapability.ScreenTimeGuard.GuardService`。
- 开发工具：DevEco Studio。

### 常见编译问题

**问题1：找不到 guardService 模块**
```
Error: Cannot find module '@kit.ScreenTimeGuardKit'
```
**解决方法**：确保 SDK 版本 6.0.0(20) 及以上，在 `oh-package.json5` 添加依赖。

**问题2：权限未声明**
```
Error: Permission verification failed. code: 201
```
**解决方法**：在 `module.json5` 声明 `MANAGE_SCREEN_TIME_GUARD` 权限，填写 `reason` 与 `usedScene`。

**问题3：用户未授权**
```
Error: The user has not authorized. code: 1019000002
```
**解决方法**：先调用 `guardService.requestUserAuth(context)` 获取用户授权。

**问题4：设备不支持**
```
Error: Capability not supported. code: 801
```
**解决方法**：仅在 Phone/Tablet 设备调用此接口。

**问题5：appPicker 未导入**
```
Error: Cannot find name 'appPicker'
```
**解决方法**：使用 `import { guardService, appPicker } from '@kit.ScreenTimeGuardKit';` 同时导入两个命名空间。仅写 `import { guardService } ...` 而在代码中调用 `appPicker.startAppPicker` 会触发此错误。

**问题6：await 后再次读取枚举 @State 成员触发"类型无重叠"编译错误**
```
Error: 10505001 ArkTS Compiler Error
This comparison appears to be unintentional because the types
'AuthStatus.AUTH_INIT | AuthStatus.AUTH_DENIED' and 'AuthStatus.AUTH_GRANTED'
have no overlap.
```
**原因**：ArkTS 控制流分析会对枚举字面量类型做收窄。当先写 `if (this.authStatus !== AuthStatus.AUTH_GRANTED)` 进入分支后，分支内 `this.authStatus` 被收窄为 `AUTH_INIT | AUTH_DENIED`；随后 `await this.requestAuth()` 虽然会在方法体内改写 `this.authStatus`，但 ArkTS 不会因为一次不透明的方法调用+await 而撤销对成员属性的收窄，于是紧接其后的第二次 `if (this.authStatus !== AuthStatus.AUTH_GRANTED)` 被判定为"两类型无交集"而报错。

**解决方法**：不要在 `await` 之后再二次读取枚举型 `@State` 成员做相等性判断，改为让被调方法返回布尔值并用该返回值控制流程：
```typescript
private async requestAuth(): Promise<boolean> {
  try {
    const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
    await guardService.requestUserAuth(ctx);
    this.authStatus = guardService.AuthStatus.AUTH_GRANTED;
    return true;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    if (err.code === 1019000003) {
      this.authStatus = guardService.AuthStatus.AUTH_DENIED;
    }
    return false;
  }
}

private async setRestriction(): Promise<void> {
  if (this.authStatus !== guardService.AuthStatus.AUTH_GRANTED) {
    const granted: boolean = await this.requestAuth();
    if (!granted) {
      this.message = '用户未授权，无法设置限制';
      return;
    }
  }
  // ... 调用 setAppsRestriction
}
```
**规避要点**：跨 `await` 边界传递状态时，优先用方法返回值（`boolean`/`AuthStatus` 局部变量）而非回读 `@State` 成员；若必须回读，可在 `await` 前将 `this.authStatus` 拷贝到局部变量并在 `await` 后重新从 `getUserAuthStatus()` 拉取最新值。

## 常见问题与解决方法

### Q1：如何获取应用 token？

**原因**：`setAppsRestriction` 需要 token 数组但无法直接获取。

**解决方法**：调用 `appPicker.startAppPicker(context, { appTokens: [] })` 启动应用选择页，用户勾选后返回 token 数组，再传入 `appInfo.appTokens`。

### Q2：设置限制后如何解除？

**原因**：需要释放应用访问限制。

**解决方法**：调用 `releaseAppsRestriction`，传入与设置时对称的 `appInfo` 与 `restrictionType`；或调用 `revokeUserAuth` 取消所有授权（将清除本应用设置的限制）。

### Q3：解除后发现部分应用仍被限制？

**原因**：这些应用被其他三方应用或健康使用设备策略管控。

**解决方法**：`releaseAppsRestriction` 仅解除本应用设置的限制；被其他策略管控的应用需联系相应管控应用处理。

### Q4：空数组场景如何处理？

**解决方法**：
- 禁用清单 + 空数组：不对任何应用做限制/解除（无管控效果）。
- 许可清单 + 空数组：对除系统内置许可清单应用、管控发起应用本身、已授权管控应用外的所有应用做限制/解除。
- 根据实际需求选择合适的模式与数组组合。

### Q5：重复调用会发生什么？

**解决方法**：同一管控应用多次调用 `setAppsRestriction`，每次覆盖之前设置，以最新一次为准。如需调整限制，重新调用传入新参数即可。

### Q6：解除限制类型与设置类型不匹配？

**原因**：解除限制必须与 `setAppsRestriction` 的限制类型对称。

**解决方法**：设置用禁用清单则解除也用禁用清单；设置用许可清单则解除也用许可清单。类型不匹配或之前未设置过限制均返回参数错误（401 / 1019000009）。

### Q7：无效 token 如何处理？

**解决方法**：返回 1019000009 错误码；检查 token 是否来自 `startAppPicker`，确保解除限制的 `appTokens` 包含在设置时的数组中，过滤无效 token 后再调用。

### Q8：禁用清单与许可清单如何选择？

**解决方法**：
- 需限制少量特定应用：用禁用清单，传入需限制的应用数组。
- 需仅允许少量应用、限制其余：用许可清单，传入允许的应用数组。
- 许可清单 + 空数组会限制绝大多数应用，慎用，仅适合严格管控场景。

## 业务流程

1. 管控应用调用 `requestUserAuth` 拉起健康使用设备，校验开发者是否申请权限、用户是否授权。
2. 若无权限或未授权，抛出 201 / 1019000002；若权限与授权均通过，继续下一步。
3. 调用 `appPicker.startAppPicker` 拉起应用选择页，用户勾选后返回 token 数组。
4. 调用 `setAppsRestriction`，系统解析限制类型与 token 数组，对相应应用做限制并返回结果。
5. 需解除时调用 `releaseAppsRestriction`，系统先判断传入应用是否被其他三方或健康使用设备策略管控，被管控的不解除，对剩余应用解除限制。
6. 同一管控应用重复调用 `setAppsRestriction`，以最新一次限制覆盖历史设置。

## 端到端集成示例

以下组件串联授权检查、应用选择、设置限制、解除限制完整闭环，可作为页面级集成参考。

```typescript
import { guardService, appPicker } from '@kit.ScreenTimeGuardKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'AppsRestrictionPage';
const DOMAIN = 0x0000;

@Entry
@Component
struct AppsRestrictionPage {
  @State selectedTokens: string[] = [];
  @State restrictionType: guardService.RestrictionType =
    guardService.RestrictionType.BLOCKLIST_TYPE;
  @State authStatus: guardService.AuthStatus =
    guardService.AuthStatus.AUTH_INIT;
  @State message: string = '';

  build() {
    Column({ space: 12 }) {
      Text('应用访问限制管控').fontSize(22).fontWeight(FontWeight.Bold)
      Text(`授权: ${this.authStatusText()} | 已选应用: ${this.selectedTokens.length}`)
        .fontSize(14)
      Text(`模式: ${this.restrictionType === guardService.RestrictionType.BLOCKLIST_TYPE ? '禁用清单' : '许可清单'}`)
        .fontSize(14)
      if (this.message) {
        Text(this.message).fontSize(13).fontColor(Color.Red)
      }
      Button('检查授权').onClick(() => this.checkAuth())
      Button('请求授权').onClick(() => this.requestAuth())
      Button('选择应用').onClick(() => this.pickApps())
      Row({ space: 10 }) {
        Button('禁用清单').onClick(() => {
          this.restrictionType = guardService.RestrictionType.BLOCKLIST_TYPE;
        })
        Button('许可清单').onClick(() => {
          this.restrictionType = guardService.RestrictionType.TRUSTLIST_TYPE;
        })
      }
      Button('设置限制').onClick(() => this.setRestriction())
      Button('解除限制').onClick(() => this.releaseRestriction())
    }
    .width('100%').padding(20)
  }

  private authStatusText(): string {
    switch (this.authStatus) {
      case guardService.AuthStatus.AUTH_INIT: return '初始';
      case guardService.AuthStatus.AUTH_GRANTED: return '已授权';
      case guardService.AuthStatus.AUTH_DENIED: return '已拒绝';
      default: return '未知';
    }
  }

  private async checkAuth(): Promise<void> {
    try {
      this.authStatus = await guardService.getUserAuthStatus();
      this.message = `授权状态: ${this.authStatusText()}`;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.message = `检查授权失败: ${err.code}`;
    }
  }

  private async requestAuth(): Promise<boolean> {
    try {
      const ctx = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await guardService.requestUserAuth(ctx);
      this.authStatus = guardService.AuthStatus.AUTH_GRANTED;
      this.message = '用户授权成功';
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      if (err.code === 1019000003) {
        this.authStatus = guardService.AuthStatus.AUTH_DENIED;
      }
      this.message = `授权失败: ${err.code} - ${err.message}`;
      return false;
    }
  }

  private async pickApps(): Promise<void> {
    try {
      const ctx = this.getUIContext().getHostContext();
      const tokens = await appPicker.startAppPicker(
        ctx, { appTokens: this.selectedTokens });
      this.selectedTokens = tokens;
      this.message = `已选择 ${tokens.length} 个应用`;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.message = `选择失败: ${err.code}`;
    }
  }

  private async setRestriction(): Promise<void> {
    if (this.authStatus !== guardService.AuthStatus.AUTH_GRANTED) {
      const granted: boolean = await this.requestAuth();
      if (!granted) {
        this.message = '用户未授权，无法设置限制';
        return;
      }
    }
    try {
      const appInfo: guardService.AppInfo = { appTokens: this.selectedTokens };
      await guardService.setAppsRestriction(appInfo, this.restrictionType);
      this.message = '应用访问限制设置成功';
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.message = `设置失败: ${err.code} - ${err.message}`;
    }
  }

  private async releaseRestriction(): Promise<void> {
    try {
      const appInfo: guardService.AppInfo = { appTokens: this.selectedTokens };
      await guardService.releaseAppsRestriction(appInfo, this.restrictionType);
      this.message = '应用访问限制已解除';
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.message = `解除失败: ${err.code} - ${err.message}`;
    }
  }
}
```

## 最佳实践

- **先授权后调用**：每次设置/解除前用 `getUserAuthStatus` 确认 `AUTH_GRANTED`，避免 1019000002。
- **token 来源单一**：token 必须来自 `startAppPicker`，禁止硬编码或跨设备复用。
- **对称记录**：本地记录设置时的限制类型与 token 数组，解除时原样传入，避免类型不匹配。
- **部分错误容错**：含少量无效 token 时系统自动取正常 token 处理，不必预先逐一校验，但应捕获 1019000009 并提示用户重新选择。
- **取消授权清理**：不再需要管控时调用 `revokeUserAuth`，清除本应用所有授权与限制，避免残留策略。
- **设备能力前置判断**：在支持能力检测后调用，非 Phone/Tablet 设备直接提示不支持，避免 801。

## 输出结果报告

成功时输出：
```json
{
  "status": "success",
  "operation": "setAppsRestriction",
  "restrictionType": "BLOCKLIST_TYPE",
  "appCount": 5,
  "message": "应用访问限制设置成功",
  "apiUsed": [
    "guardService.requestUserAuth",
    "guardService.setAppsRestriction"
  ]
}
```

失败时输出：
```json
{
  "status": "failed",
  "errorCode": 1019000002,
  "errorMessage": "用户未授权",
  "suggestion": "请先调用requestUserAuth接口获取用户授权"
}
```

解除成功时可附带 `warnings` 字段，提示被其他策略管控而未解除的应用数量。

## 参考文档

- [API 开发指南 - 设置应用访问限制](references/api-guide.md)
- [API 开发指南 - 解除应用访问限制](references/screentimeguard-release-apps-restriction.md)
- [API 参考说明 - GuardService（含 set/release 接口、AppInfo、RestrictionType、AuthStatus）](references/screentimeguard-guardservice.md)
- [应用选择页 - AppPicker（获取应用 token）](references/screentimeguard-app-picker.md)
- [请求用户授权指南](references/screentimeguard-request-user-auth.md)

## 完整示例代码

- [设置应用访问限制完整示例](assets/set_apps_restriction_example.ets) - 包含授权检查、限制设置、解除、错误处理与降级流程。
- [解除应用访问限制完整示例](assets/example_release_apps_restriction.ets) - 展示禁用/许可清单解除、应用选择器集成与错误码分发。
