---
name: hmos-app-linking-kit-applinking-direct-to-ag-guide
description: 通过App Linking直达应用市场能力跳转至应用市场下载详情页，当应用已安装时直接跳转应用，未安装时跳转应用市场下载详情页引导用户下载，需要目标方应用已配置App Linking应用链接且已上架，适用于应用推广和分发场景
---

# 通过直达应用市场能力跳转至应用市场下载详情页技能

## 功能描述

本技能实现通过App Linking直达应用市场能力跳转至应用市场下载详情页。从5.0.3(15)版本开始，新增支持直达应用市场能力。当成功配置App Linking应用链接后，可以构建App Linking直达应用市场下载详情页链接：

- **应用已安装场景**：点击链接直接跳转应用
- **应用未安装场景**：点击链接跳转应用市场下载详情页，引导用户下载应用

**链接生效机制**：直达应用市场链接配置后不是即时生效的，一般要24小时生效，也有可能出现48小时生效的情况。

## 使用场景

### 触发词
- "直达应用市场"
- "跳转应用市场下载详情页"
- "App Linking直达应用市场"
- "应用未安装跳转应用市场"
- "引导用户下载应用"

### 能做
- 配置直达应用市场能力（需要在AGC平台配置）
- 通过openLink接口拉起目标应用
- 当目标应用未安装时自动跳转应用市场下载详情页
- 当目标应用已安装时直接拉起目标应用
- 支持华为分享、碰一碰分享、短信、畅联以及其他支持openLink API的场景

### 绝不做
- 不能直接生成直达应用市场链接（需要在AGC平台手动配置）
- 不能处理浏览器或ArkWeb拉起目标应用时的跳转应用市场（需要自行实现）
- 不能保证链接即时生效（需要等待24-48小时）
- 不支持扫码场景（规划中）

### 补充
- 目标方应用必须已配置App Linking应用链接
- 目标方HarmonyOS应用必须已上架
- 只能获取通过App Linking域名校验的应用链接
- 直达链接的路径（path、pathStartWith或pathRegex）每个应用支持配置1条
- API版本要求：openLink接口从API version 12开始支持

## 调用规范和规则

### 输入约束
- link参数：必须是标准格式的URL（如https://www.example.com/product?pageName=productDetail）
- appLinkingOnly参数：必须设置为false或不传，以App Linking优先的方式打开应用
- 目标应用：必须已配置App Linking应用链接且已上架应用市场

### 执行约束
- 最大耗时：openLink接口调用耗时取决于目标应用的响应速度
- 仅支持在主线程调用
- 链接生效时间：配置后需要等待24-48小时

### 内容约束
- 禁止生成虚假的直达应用市场链接
- 禁止跳过AGC平台配置直接使用
- 禁止使用未通过域名校验的应用链接

### 降级约束
- 应用未安装且有App Linking匹配：自动跳转应用市场下载详情页
- 应用未安装且无App Linking匹配：继续尝试以浏览器打开链接的方式打开应用
- 链接未生效：提示用户等待链接生效或使用其他方式
- API调用失败：根据错误码进行相应的错误处理

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 验证目标方应用是否已配置App Linking应用链接
2. 验证目标方HarmonyOS应用是否已上架应用市场
3. 验证直达应用市场链接是否已配置并生效（24-48小时）
4. 验证当前API版本是否支持openLink接口（API version 12+）

**参数准备**：
```typescript
import { common, OpenLinkOptions } from '@kit.AbilityKit';

// 获取UIAbilityContext
let context: common.UIAbilityContext = GlobalContext.getContext();

// 准备链接URL
let link: string = "https://www.example.com/product?pageName=productDetail";

// 准备OpenLinkOptions参数
let openLinkOptions: OpenLinkOptions = {
  appLinkingOnly: false  // 设置为false或不传，以App Linking优先的方式打开应用
};
```

> **关键提示**：GlobalContext类中存储上下文的静态字段必须声明为 `common.UIAbilityContext | undefined`，否则在 `clearContext()` 中赋值 `undefined` 时会触发ArkTS Error 145（Type 'undefined' is not assignable to type 'UIAbilityContext'）。详见 [完整示例代码](#完整示例代码)。

### 步骤2：配置直达应用市场能力（AGC平台）

**前置操作**（需要在AppGallery Connect平台手动配置）：
1. 登录AppGallery Connect，点击"开发与服务"
2. 在项目列表中点击目标方应用所在的项目
3. 在左侧导航栏中选择"增长 > App Linking > 应用链接"，点击"操作"列的"直达应用市场"
4. 在配置页面，下拉选择与该域名关联的在架应用，为应用配置直达应用市场链接
5. 配置路径匹配规则（path/pathStartWith/pathRegex）
6. 点击页面顶部的"发布"

**路径匹配规则**：
- path：精确匹配
- pathStartWith：前缀匹配
- pathRegex：正则表达式匹配

**配置要求**：
- 不允许以"/"开头
- 不允许出现双斜杠"//"和".."
- 允许包含字母（a-z、A-Z）、数字（0-9）、正斜杠"/"、点"."、下划线"_"和连字符"-"

### 步骤3：调用openLink接口拉起应用

**示例代码**：
```typescript
import { common, OpenLinkOptions } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { GlobalContext } from '../common/GlobalContext';

const DOMAIN = 0xeeee;
const TAG: string = '[AppLinkingDemo]';

// 获取应用上下文
let context: common.UIAbilityContext = GlobalContext.getContext();

// 配置链接URL
let link: string = "https://www.example.com/product?pageName=productDetail";

// 配置OpenLinkOptions参数
let openLinkOptions: OpenLinkOptions = {
  appLinkingOnly: false,  // 以App Linking优先的方式打开应用
  parameters: {
    'source': 'direct-to-appgallery',
    'timestamp': Date.now()
  }
};

try {
  // 调用openLink接口
  context.openLink(link, openLinkOptions)
    .then(() => {
      hilog.info(DOMAIN, TAG, 'Succeeded in opening link.');
    })
    .catch((error: BusinessError) => {
      hilog.error(DOMAIN, TAG, `Failed to open link, code: ${error.code}, message: ${error.message}`);
    });
} catch (error) {
  // 处理参数校验异常
  let code = (error as BusinessError).code;
  let message = (error as BusinessError).message;
  hilog.error(DOMAIN, TAG, `Parameter validation failed, code: ${code}, message: ${message}`);
}
```

### 步骤4：错误处理

**错误码处理**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  await context.openLink(link, openLinkOptions);
} catch (error) {
  let err = error as BusinessError;
  
  switch (err.code) {
    case 201:
      hilog.error(DOMAIN, TAG, 'The application does not have permission to call the interface.');
      break;
    case 401:
      hilog.error(DOMAIN, TAG, 'Parameter error. Possible causes: 1.Mandatory parameters are left unspecified. 2.Incorrect parameter types.');
      break;
    case 16000001:
      hilog.error(DOMAIN, TAG, 'The specified ability does not exist.');
      break;
    case 16000019:
      hilog.error(DOMAIN, TAG, 'No matching ability is found.');
      // 无匹配应用，尝试以浏览器方式打开
      break;
    case 16000053:
      hilog.error(DOMAIN, TAG, 'The ability is not on the top of the UI.');
      break;
    case 16200001:
      hilog.error(DOMAIN, TAG, 'The caller has been released.');
      break;
    default:
      hilog.error(DOMAIN, TAG, `Unknown error: code ${err.code}, message ${err.message}`);
  }
}
```

### 步骤5：降级处理

**应用未安装场景处理**：
```typescript
// 当应用未安装时：
// - 如果有App Linking相匹配的应用：自动跳转应用市场下载详情页
// - 如果无App Linking相匹配的应用：继续尝试以浏览器打开链接的方式打开应用

// openLink接口会自动处理这两种场景，无需额外代码
// 但需要确保appLinkingOnly设置为false
```

**链接未生效处理**：
```typescript
// 如果链接配置后未等待足够时间（24-48小时）
// 可能导致跳转失败，建议：
// 1. 提示用户链接正在生效中，请稍后再试
// 2. 提供其他方式（如直接打开应用市场搜索应用）
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | The application does not have permission to call the interface. | 检查应用是否具有调用openLink接口的权限 |
| 401 | Parameter error. Possible causes: 1.Mandatory parameters are left unspecified. 2.Incorrect parameter types. | 检查link参数是否为标准格式的URL，检查OpenLinkOptions参数类型 |
| 16000001 | The specified ability does not exist. | 检查目标应用是否已安装或已上架应用市场 |
| 16000002 | Incorrect ability type. | 检查目标Ability的类型是否正确 |
| 16000004 | Cannot start an invisible component. | 目标组件不可见，无法启动 |
| 16000005 | The specified process does not have the permission. | 检查进程权限 |
| 16000006 | Cross-user operations are not allowed. | 不允许跨用户操作 |
| 16000019 | No matching ability is found. | 无匹配的Ability，尝试以浏览器方式打开 |
| 16000053 | The ability is not on the top of the UI. | Ability不在UI顶层 |
| 16200001 | The caller has been released. | 调用方已释放 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.AbilityKit": "系统Kit，无需额外安装",
    "@kit.PerformanceAnalysisKit": "系统Kit，无需额外安装",
    "@kit.BasicServicesKit": "系统Kit，无需额外安装"
  }
}
```

### 环境要求
- HarmonyOS API version：12+（openLink接口）
- 开发环境：DevEco Studio
- 目标设备：支持HarmonyOS的设备

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.AbilityKit' or its corresponding type declarations.
```
**解决方法**：确保使用DevEco Studio开发，系统Kit无需额外安装，直接导入即可。`@kit.AbilityKit`、`@kit.PerformanceAnalysisKit`、`@kit.BasicServicesKit` 均为系统Kit。

**问题2：API版本不支持**
```
Property 'openLink' does not exist on type 'UIAbilityContext'.
```
**解决方法**：确保项目配置的 `compatibleSdkVersion` 大于等于API 12。在 `build-profile.json5` 中配置（以API 24 / SDK 6.1.1为例）：
```json5
{
  "app": {
    "products": [
      {
        "name": "default",
        "targetSdkVersion": "6.1.1(24)",
        "compatibleSdkVersion": "6.1.1(24)",
        "runtimeOS": "HarmonyOS"
      }
    ]
  }
}
```
> 注意：新版本SDK使用 `targetSdkVersion` 和 `compatibleSdkVersion` 替代旧的 `compileSdkVersion`，版本号格式为 `"主版本.次版本.修订(API level)"`，如 `"6.1.1(24)"` 对应API 24。

**问题3：GlobalContext类型错误（ArkTS Error 145）**
```
Type 'undefined' is not assignable to type 'UIAbilityContext'.
```
**原因**：GlobalContext的静态字段声明为 `common.UIAbilityContext`（非可空类型），但 `clearContext()` 方法中需要赋值 `undefined`。
**解决方法**：将静态字段声明为可空类型：
```typescript
// 错误写法：会导致类型错误
private static context: common.UIAbilityContext;

// 正确写法：使用联合类型支持undefined
private static context: common.UIAbilityContext | undefined;
```

**问题4：EntryAbility未使用参数警告（ArkTS Warning 6133）**
```
'want' is declared but its value is never read.
'launchParam' is declared but its value is never read.
```
**原因**：`onCreate` 生命周期方法的参数声明后未使用。
**解决方法**：将未使用的参数名前加下划线前缀：
```typescript
// 触发警告的写法
onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void { ... }

// 正确写法：下划线前缀表示故意未使用
onCreate(_want: Want, _launchParam: AbilityConstant.LaunchParam): void { ... }
```

**问题5：EntryAbility缺少必要的import**
**原因**：EntryAbility需要导入 `AbilityConstant`、`ConfigurationConstant`、`UIAbility`、`Want` 和 `window` 等类型。
**解决方法**：确保import语句完整：
```typescript
import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { GlobalContext } from '../common/GlobalContext';
```

**问题6：CompileArkTS阶段es2abc失败（工程路径过长）**
```
ERROR: Failed :entry:default@CompileArkTS...
Error Message: Failed to execute es2abc.
Error Message: Failed to find file '...\entry\build\default\cache\default\default@CompileArkTS\esmodule\debug\filesInfo.txt' during input file resolution.
* Check whether the file path length is within OS limits.
```
**原因**：Windows 默认路径长度上限为 260 字符（MAX_PATH）。工程根路径若超过 176 字符，叠加编译缓存子路径 `\entry\build\default\cache\default\default@CompileArkTS\esmodule\debug\filesInfo.txt`（约 84 字符）后总长度超过 260，es2abc 无法读写 `filesInfo.txt` 等缓存文件，导致 `CompileArkTS` 任务失败。
**解决方法**：将工程源码复制到短路径后编译（注意：junction /J 符号链接**无效**，hvigor 会解析 junction 指向的真实路径，缓存路径仍是长路径）：
```powershell
# 1. 复制源码到短路径（排除 build/.hvigor/oh_modules，这些会被重新生成）
$src = "<长工程路径>"
$dst = "C:\XXX"  # 路径≤72字符
robocopy $src $dst /E /XD build .hvigor oh_modules node_modules

# 2. 在短路径下编译

# 3. 编译产物在短路径下生成，按需取用
```
**判断方法**：若编译报错路径包含 `\entry\build\default\cache\...\filesInfo.txt` 且提示 "path length is within OS limits"，即为路径过长问题。

## 常见问题与解决方法

### Q1：如何验证直达应用市场链接是否生效？
**原因**：直达应用市场链接配置后需要24-48小时才能生效。
**解决方法**：
- 配置完成后等待24-48小时
- 使用备忘录或其他应用测试链接是否可以拉起应用或跳转应用市场
- 在AGC平台查看配置状态，确保显示"是否配置直达应用市场"为"是"

### Q2：目标应用未安装时，是否会自动跳转应用市场？
**原因**：当appLinkingOnly设置为false时，如果目标应用未安装且有App Linking匹配，会自动跳转应用市场。
**解决方法**：
- 确保openLink接口的appLinkingOnly参数设置为false或不传
- 确保目标方应用已配置App Linking应用链接
- 确保目标方应用已上架应用市场

### Q3：通过浏览器或ArkWeb拉起目标应用时，是否会自动跳转应用市场？
**原因**：通过系统浏览器或ArkWeb拉起目标应用时，如果目标应用未安装，不会直接跳转应用市场。
**解决方法**：
- 需要根据自身业务自行实现跳转应用市场的能力
- 参考ArkWeb页面指定应用跳转的最佳实践

### Q4：如何配置多条直达链接？
**原因**：每个应用支持配置1条直达链接路径。
**解决方法**：
- 如果需要多个路径，可以在一条路径中使用pathRegex正则表达式匹配多个路径
- 或者配置多个应用，每个应用配置不同的直达链接

### Q5：哪些服务支持接入直达应用市场能力？
**原因**：不同服务对App Linking Kit的支持程度不同。
**解决方法**：
- **支持的服务**：华为分享、碰一碰分享、短信、畅联以及其他支持openLink API的场景
- **不支持的服务**：浏览器、扫码（规划中，上线后自动生效，无需适配）

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "action": "直达应用市场",
  "link": "https://www.example.com/product?pageName=productDetail",
  "appLinkingOnly": false,
  "result": {
    "installed": "应用已安装，直接拉起应用",
    "notInstalled": "应用未安装，跳转应用市场下载详情页"
  },
  "apiUsed": [
    "UIAbilityContext.openLink",
    "OpenLinkOptions"
  ],
  "apiVersion": "12+",
  "configurationRequired": "需要在AGC平台配置直达应用市场能力"
}
```

## 参考文档

- [API开发指南：通过直达应用市场能力跳转至应用市场下载详情页](references/applinking-direct-to-ag-guide.md)
- [配置App Linking应用链接](references/app-linking-startupapp.md)

## 完整示例代码

- [ArkTS示例：通过openLink接口实现直达应用市场](assets/applinking-direct-to-ag-example.ets)
- [GlobalContext工具类](assets/global-context.ets)
- [EntryAbility配置示例](assets/entry-ability.ets)
