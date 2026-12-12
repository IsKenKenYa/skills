---
name: hmos-localization-kit-localization
description: 实现HarmonyOS应用多语言适配，覆盖系统区域信息获取、语言识别匹配、国际化接口调用及多语言资源配置，基于CLDR标准不硬编码返回值仅使用系统i18n/intl接口，适用于面向不同国家和地区用户的本地化定制场景
---

# 多语言适配技能

## 功能描述

本技能提供HarmonyOS应用多语言适配的完整解决方案，通过i18n和intl模块的系统区域管理、语言识别能力，结合多语言资源目录配置，实现应用加载和显示符合所在地域使用习惯的内容。

**核心能力**：
- 获取系统区域信息和语言识别
- 国际化接口调用（时间日期、数字单位等格式化）
- 多语言资源目录配置和匹配
- 应用偏好语言设置

**适用范围**：
- 语言和地区名称适配
- 时间日期、数字单位格式化
- 文本字符、图片、音频、视频等多语言资源管理
- 应用内语言切换与偏好设置

**限制条件**：
- 需遵循HarmonyOS资源分类与访问规范
- 国际化接口返回值仅适用于界面展示，不建议硬编码或假设性判断
- 资源文件配置需符合系统匹配规则
- 应用偏好语言设置后需冷启动生效

**典型场景**：
- 为不同国家和地区的用户提供本地化内容
- 实现多语言应用界面切换
- 根据系统语言自动加载匹配资源
- 时间日期和数字按区域习惯格式化显示

## 使用场景

### 触发词
- "多语言适配"
- "本地化定制"
- "国际化接口"
- "多语言资源配置"
- "语言区域适配"
- "i18n模块"
- "intl模块"
- "获取系统语言"
- "设置应用偏好语言"

### 能做
- 获取系统区域对象和系统区域ID（getSystemLocaleInstance）
- 获取系统语言、系统地区、偏好语言列表
- 识别系统语言并进行语言匹配（getBestMatchLocale）
- 调用国际化接口进行时间日期、数字格式化
- 配置多语言资源目录实现资源自动匹配
- 设置和获取应用偏好语言（setAppPreferredLanguage）
- 实现应用多语言自动切换

### 绝不做
- 不对国际化接口返回值进行硬编码处理
- 不直接比较语言码进行语言识别（应使用getBestMatchLocale）
- 不处理超出Localization Kit范围的请求
- 不实现自定义的国际化逻辑（应使用系统提供的i18n/intl接口）
- 不直接修改系统语言设置（应通过系统设置界面）

### 补充
- 国际化接口基于CLDR标准，返回值可能随标准迭代调整
- 区域使用习惯可能发生变化，建议使用国际化接口而非自定义处理
- 资源匹配规则遵循系统默认策略，应用偏好语言优先级高于系统语言
- getSystemLocale已废弃（API 20+），应使用getSystemLocaleInstance替代

## 调用规范和规则

### 输入约束
- 区域ID格式：必须符合合法的区域ID规范（如zh-Hans-CN）
- 语言ID格式：必须符合合法的语言ID规范（如zh-Hans）
- 资源文件路径：必须符合HarmonyOS资源目录结构规范
- 代码文件格式：必须使用ArkTS语言编写
- 模块导入：统一使用 `import { i18n } from '@kit.LocalizationKit'`

### 执行约束
- 最大耗时：国际化接口调用应在100ms内完成
- 最大迭代次数：语言匹配循环不超过10次
- API调用频次：避免频繁调用系统区域获取接口
- 应用偏好语言设置后需冷启动生效，不支持热切换

### 内容约束
- 禁止生成：硬编码的语言码比较逻辑、自定义国际化处理函数
- 禁止使用高危函数：eval、exec等动态执行函数
- 禁止操作：直接修改系统语言设置（应通过系统设置界面）
- 禁止对DateTimeFormat/NumberFormat返回值做格式假设

### 降级约束
- 区域ID无效：使用默认区域或提示用户设置正确的区域
- 语言匹配失败：返回默认语言或提示用户选择支持的语言
- 资源文件缺失：加载默认资源或显示占位内容
- 系统服务异常：使用预存的降级值，最多重试3次

## 调用流程和步骤

### 步骤1：获取系统区域信息

**前置校验**：
1. 检查系统区域是否已设置
2. 验证应用是否已导入LocalizationKit模块
3. 确认应用是否有获取系统信息的权限

**核心代码**：
```typescript
import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function getSystemLocaleInfo(): Promise<void> {
  try {
    const locale = i18n.System.getSystemLocaleInstance();
    const localeId = locale.toString();
    console.info(`System locale: ${localeId}`);

    const language = i18n.System.getSystemLanguage();
    console.info(`System language: ${language}`);

    const region = i18n.System.getSystemRegion();
    console.info(`System region: ${region}`);

    const isRTL = i18n.isRTL(localeId);
    console.info(`Is RTL language: ${isRTL}`);

    const is24HourClock = i18n.System.is24HourClock();
    console.info(`Is 24 hour clock: ${is24HourClock}`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to get system locale, error code: ${err.code}, message: ${err.message}`);
  }
}
```

**关键API说明**：
- `getSystemLocaleInstance()`：返回Intl.Locale对象，通过toString()获取区域ID字符串（API 20+）
- `getSystemLanguage()`：返回系统语言ID（如zh-Hans）
- `getSystemRegion()`：返回系统国家地区ID（如CN）
- `isRTL(locale)`：判断是否为镜像语言（如ar-EG返回true）
- `is24HourClock()`：判断系统是否使用24小时制

### 步骤2：识别系统语言

**核心代码**：
```typescript
import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

function matchSystemLanguage(): string {
  try {
    const systemLanguage = i18n.System.getSimplifiedLanguage();
    const languagesList = ['zh-Hans', 'zh-Hant-HK', 'zh-Hant-TW', 'en'];

    const matchedLanguage = i18n.I18NUtil.getBestMatchLocale(systemLanguage, languagesList);
    console.info(`Matched language: ${matchedLanguage}`);

    return matchedLanguage;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to match language, error code: ${err.code}, message: ${err.message}`);
    return 'default';
  }
}
```

**关键API说明**：
- `getSimplifiedLanguage()`：获取系统语言的简化表示（如zh-Hans-CN简化为zh）
- `getBestMatchLocale(language, list)`：从应用支持的语言列表中匹配最佳语言，避免硬编码比较语言码
- `languagesList`：根据应用实际支持的语言配置，不需要区分繁体中文变体时可合并

**注意事项**：
- 不要通过硬编码方式直接比较语言码（如 `if (lang === 'zh')`）
- getBestMatchLocale会根据语言、脚本、地区进行智能匹配
- 匹配失败时返回list中的最后一项或触发default逻辑

### 步骤3：调用国际化接口

**日期时间格式化**：
```typescript
import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function formatDateWithLocale(): Promise<void> {
  try {
    const locale = i18n.System.getSystemLocaleInstance();

    const dateTimeFormat = new Intl.DateTimeFormat(locale.toString());
    const now = new Date();
    const formattedDate = dateTimeFormat.format(now);
    console.info(`Formatted date: ${formattedDate}`);

    const simpleFormatter = i18n.getSimpleDateTimeFormatBySkeleton('yMd', locale);
    const simpleFormattedDate = simpleFormatter.format(now);
    console.info(`Simple formatted date: ${simpleFormattedDate}`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to format date, error code: ${err.code}, message: ${err.message}`);
  }
}
```

**数字格式化**：
```typescript
import { i18n } from '@kit.LocalizationKit';

async function formatNumberWithLocale(): Promise<void> {
  const locale = i18n.System.getSystemLocaleInstance();
  const localeId = locale.toString();

  const numberFormat = new Intl.NumberFormat(localeId);
  console.info(`Number: ${numberFormat.format(1234567.89)}`);

  const currencyFormat = new Intl.NumberFormat(localeId, { style: 'currency', currency: 'CNY' });
  console.info(`Currency: ${currencyFormat.format(1234567.89)}`);

  const percentFormat = new Intl.NumberFormat(localeId, { style: 'percent' });
  console.info(`Percent: ${percentFormat.format(0.1234)}`);
}
```

**关键API说明**：
- `Intl.DateTimeFormat(localeId, options?)`：创建日期时间格式化对象，支持dateStyle/timeStyle配置
- `Intl.NumberFormat(localeId, options?)`：创建数字格式化对象，支持decimal/currency/percent/unit样式
- `i18n.getSimpleDateTimeFormatBySkeleton(skeleton, locale)`：按Unicode日期字段符号格式化
- 区域ID传字符串时用 `locale.toString()`，区域对象传Intl.Locale类型时直接传入

### 步骤4：设置应用偏好语言

**核心代码**：
```typescript
import { i18n } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function setAppPreferredLanguage(language: string): Promise<void> {
  try {
    i18n.System.setAppPreferredLanguage(language);
    console.info(`App preferred language set to: ${language}`);

    const appLanguage = i18n.System.getAppPreferredLanguage();
    console.info(`Current app preferred language: ${appLanguage}`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to set app language, error code: ${err.code}, message: ${err.message}`);
  }
}

async function resetAppPreferredLanguage(): Promise<void> {
  try {
    i18n.System.setAppPreferredLanguage('default');
    console.info(`App language reset to follow system`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to reset, error code: ${err.code}, message: ${err.message}`);
  }
}
```

**关键API说明**：
- `setAppPreferredLanguage(language)`：设置应用偏好语言，设置后优先加载对应资源
- `getAppPreferredLanguage()`：获取当前应用偏好语言
- 传入'default'可重置为跟随系统语言
- 设置后需冷启动生效，不支持热切换

### 步骤5：错误处理与降级

**错误处理代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

function handleI18nError(error: BusinessError): void {
  switch (error.code) {
    case 401:
      console.error('Parameter error. Check mandatory parameters and types.');
      break;
    case 890001:
      console.error('Invalid parameter. Verify locale/language ID format.');
      break;
    case 3300100:
      console.error('System service exception. Check service status.');
      break;
    case 3301100:
      console.error('System service death. Restart device.');
      break;
    default:
      console.error(`Unknown error: ${error.message}`);
  }
}
```

**降级处理代码**：
```typescript
import { i18n } from '@kit.LocalizationKit';

function fallbackLanguageHandling(): string {
  try {
    const systemLanguage = i18n.System.getSimplifiedLanguage();
    const matchedLanguage = i18n.I18NUtil.getBestMatchLocale(systemLanguage, ['zh-Hans', 'en']);
    return matchedLanguage;
  } catch (error) {
    console.warn('Failed to get system language, using default');
    return 'zh-Hans';
  }
}
```

**降级策略**：
- 接口调用失败时使用预存默认值（如zh-Hans）
- 系统服务异常时最多重试3次，间隔递增
- 格式化失败时显示原始数据而非空字符串

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。可能原因：必填参数未指定、参数类型错误 | 检查参数是否正确传入，确保类型匹配 |
| 890001 | 无效参数。可能原因：参数验证失败 | 确保区域ID、语言ID符合规范格式（如zh-Hans-CN） |
| 3300100 | 系统服务异常 | 检查系统服务是否正常运行，重启应用 |
| 3301100 | 系统服务死亡 | 检查系统服务状态，重新启动设备 |

## 编译和修复问题

### 依赖声明
LocalizationKit通过HarmonyOS SDK提供，无需额外ohpm依赖，确保build-profile.json5中已配置正确的SDK版本即可。

### 环境要求
- HarmonyOS SDK：最低版本 API 7（部分接口需API 11+/15+/20+）
- DevEco Studio：最低版本 3.0
- ArkTS语言支持：必需

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.LocalizationKit'
```
解决方法：确保项目已正确配置HarmonyOS SDK，检查build-profile.json5中的compatibleSdkVersion和targetSdkVersion配置。

**问题2：API接口未找到**
```
Error: Property 'getSystemLocaleInstance' does not exist on type 'System'
```
解决方法：确认使用的API版本是否符合要求。getSystemLocaleInstance需API version 20+，getSimplifiedLanguage需API version 15+。低版本可使用已废弃的getSystemLocale()。

**问题3：类型错误**
```
Error: Type 'string' is not assignable to type 'Intl.Locale'
```
解决方法：注意区分接口入参类型。部分接口接受string类型区域ID（如Intl.DateTimeFormat），部分接口接受Intl.Locale对象（如i18n.getSimpleDateTimeFormatBySkeleton）。使用 `locale.toString()` 获取字符串。

**问题4：废弃接口警告**
```
Warning: 'getSystemLocale' is deprecated. Use 'getSystemLocaleInstance' instead.
```
解决方法：从API version 20起getSystemLocale已废弃，替换为getSystemLocaleInstance()。同样intl.Locale构造函数也已废弃，使用Intl.Locale替代。

**问题5：Resource 类型不能赋值给 string 参数（ArkTS 严格模式类型错误）**
```
error: Argument of type 'Resource' is not assignable to parameter of type 'string'.
```
解决方法：在使用 `$r('app.string.xxx')` 资源引用作为 `@Builder` 函数或自定义函数的入参时，参数类型必须声明为 `ResourceStr`（即 `Resource | string` 联合类型），不能声明为 `string`。`$r(...)` 返回的是 `Resource` 类型而非 `string`，ArkTS 严格模式（strictMode.useNormalizedOHMUrl）下会直接报错阻止编译。

错误示例：
```typescript
@Builder
SectionHeader(title: string) {   // 入参类型错误
  Text(title)
}
this.SectionHeader($r('app.string.section_locale'))   // 报错：Resource 不可赋值给 string
```
正确示例：
```typescript
@Builder
SectionHeader(title: ResourceStr) {   // 使用 ResourceStr 联合类型
  Text(title)
}
this.SectionHeader($r('app.string.section_locale'))   // 编译通过
```
说明：`Text`、`Button` 等内置组件的文本入参本身就是 `ResourceStr` 类型，自定义 Builder 若需透传 `$r(...)` 资源应统一使用 `ResourceStr`。若需在逻辑中拼接，可调用 `.toString()` 转为字符串。

**问题6：调试构建缺少签名配置（警告，非错误）**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
解决方法：调试阶段可忽略该警告，构建仍会生成未签名的 `entry-default-unsigned.hap` 与 `*-unsigned.app` 产物。若需在真机安装运行，自动生成本地签名材料并写入 `build-profile.json5` 的 `signingConfigs`。

## 常见问题与解决方法

### Q1：国际化接口返回值格式不符合预期
**原因**：CLDR标准迭代导致格式调整，不同API版本对应不同CLDR版本
**解决方法**：
- 不对返回值进行硬编码处理
- 仅用于界面展示，不用于逻辑判断
- 使用resolvedOptions()获取实际配置信息
- 如需特定格式，使用getSimpleDateTimeFormatBySkeleton按skeleton指定

### Q2：语言匹配失败或匹配到错误的语言
**原因**：languagesList配置不完整或语言ID格式不正确
**解决方法**：
- 确保languagesList包含所有支持的语言变体
- 使用合法的语言ID格式（如zh-Hans而非zh-Hans-CN）
- 不需要区分繁体中文变体时可合并为zh-Hant
- 添加默认语言处理逻辑，匹配失败时返回fallback

### Q3：应用偏好语言设置后未生效
**原因**：应用偏好语言设置需冷启动才能生效，不支持热切换
**解决方法**：
- 设置偏好语言为'default'可跟随系统语言
- 重启应用以使设置生效（退出后重新进入）
- 确保设置了正确的语言ID（如zh-Hans、en）
- 设置后应用会优先加载偏好语言对应的资源

### Q4：资源文件匹配不正确
**原因**：资源目录结构不符合HarmonyOS资源分类与访问规范
**解决方法**：
- 遵循HarmonyOS资源分类与访问规范配置资源目录
- 确保资源文件放置在正确的语言区域目录下（如zh_CN、en_US）
- 检查资源文件命名是否符合要求
- 应用偏好语言优先级高于系统语言

### Q5：RTL语言界面未镜像显示
**原因**：未检测RTL语言或未配置镜像布局
**解决方法**：
- 使用i18n.isRTL(locale)判断是否为镜像语言
- 阿拉伯语（ar）、希伯来语（he）等为RTL语言
- 根据isRTL返回值动态调整布局方向

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "systemLocale": "zh-Hans-CN",
  "systemLanguage": "zh-Hans",
  "systemRegion": "CN",
  "matchedLanguage": "zh-Hans",
  "appPreferredLanguage": "zh-Hans",
  "isRTL": false,
  "is24HourClock": true,
  "formattedDate": "2026/07/03",
  "formattedNumber": "1,234,567.89",
  "apiUsed": [
    "i18n.System.getSystemLocaleInstance",
    "i18n.System.getSystemLanguage",
    "i18n.System.getSystemRegion",
    "i18n.isRTL",
    "i18n.System.is24HourClock",
    "i18n.System.getPreferredLanguageList",
    "i18n.System.getFirstPreferredLanguage",
    "i18n.System.getSimplifiedLanguage",
    "i18n.I18NUtil.getBestMatchLocale",
    "Intl.DateTimeFormat",
    "Intl.NumberFormat",
    "i18n.getSimpleDateTimeFormatBySkeleton",
    "i18n.System.setAppPreferredLanguage",
    "i18n.System.getAppPreferredLanguage"
  ]
}
```

## 参考文档

- [多语言适配开发指南](references/l10n-multilingual-resources.md)
- [i18n模块API参考](references/js-apis-i18n.md)
- [intl模块API参考](references/js-apis-intl.md)

## 完整示例代码

- [ArkTS示例：系统区域信息获取](assets/get_system_locale.ets) - 演示getSystemLocaleInstance、getSystemLanguage、getSystemRegion、isRTL、is24HourClock等系统区域信息获取接口
- [ArkTS示例：语言匹配](assets/match_language.ets) - 演示getSimplifiedLanguage和getBestMatchLocale的语言识别与匹配流程
- [ArkTS示例：国际化接口调用](assets/internationalization_example.ets) - 演示Intl.DateTimeFormat、Intl.NumberFormat、getSimpleDateTimeFormatBySkeleton的格式化能力
- [ArkTS示例：应用偏好语言设置](assets/app_preferred_language.ets) - 演示setAppPreferredLanguage、getAppPreferredLanguage的偏好语言管理
