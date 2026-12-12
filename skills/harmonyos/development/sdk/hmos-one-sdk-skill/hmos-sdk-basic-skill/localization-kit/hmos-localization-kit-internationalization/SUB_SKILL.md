---
name: hmos-localization-kit-internationalization
description: 获取语言/地区名称翻译、系统语言区域信息、用户偏好、日历历法、数字度量衡、电话号码、时区和字符处理的国际化能力，支持200+语言地区翻译、12种历法、5种电话号码格式和多时区管理，需传入合法语言ID/国家码/时区ID/历法类型，适用于应用国际化展示、多语言适配、日期转换和双时钟场景
---

# 应用国际化技能

## 功能描述

本技能提供 HarmonyOS Localization Kit 的 i18n 模块国际化能力，涵盖语言地区名称显示、系统语言区域、用户偏好、应用偏好语言、日历历法、数字度量衡、电话号码格式化、时区、夏令时跳变和字符处理九大子功能，确保应用界面符合用户所在地区的文化和习惯。

### 子功能对比表

| 子功能 | 核心API | 关键能力 | API版本 |
|-------|--------|---------|---------|
| 语言地区名称显示 | i18n.System.getDisplayLanguage/getDisplayCountry | 获取语言/国家名称在指定语言环境下的翻译 | 9+ |
| 系统语言与区域 | i18n.System.getSystemLanguage/getSystemRegion/getSystemLocaleInstance | 获取并监听系统语言/地区/区域 | 9+ |
| 用户偏好 | i18n.System.getUsingLocalDigit/is24HourClock | 判断本地数字/时制状态，监听时制变化 | 9+ |
| 应用偏好语言 | i18n.System.getAppPreferredLanguage/setAppPreferredLanguage | 获取/设置/清除应用偏好语言 | 11+ |
| 日历和历法 | i18n.getCalendar | 12种历法、日期设置、时区、周末判断、日期计算 | 8+ |
| 数字与度量衡 | i18n.I18NUtil.unitConvert | 度量衡单位转换与格式化(long/short/narrow) | 9+ |
| 电话号码格式化 | i18n.PhoneNumberFormat | 5种格式(E164/INTERNATIONAL/NATIONAL/RFC3966/TYPING)、验证、归属地 | 8+ |
| 时区 | i18n.getTimeZone/TimeZone | 时区对象、列表遍历、偏移量、跳变查询 | 7+ |
| 夏令时跳变 | i18n.Calendar.setTimeZone/getTimeInMillis | 计算夏令时跳变前后小时差 | 8+ |
| 字符处理 | i18n.Unicode/Transliterator/Normalizer/BreakIterator | 字符属性判断、音译、标准化、换行点、路径镜像 | 7+ |

## 使用场景

### 触发词
- 语言/地区名称翻译：获取语言名称翻译、获取国家名称翻译、本地化语言名称、本地化地区名称
- 系统语言区域：获取系统语言、获取系统地区、监听语言地区切换、国际化语言获取
- 用户偏好：判断本地数字、判断24小时制、监听时制变化、用户偏好设置
- 应用偏好：获取/设置应用偏好语言、清除应用偏好语言
- 日历历法：设置日历、设置历法、获取农历日期、判断周末、日期计算
- 数字度量衡：数字格式化、货币格式化、单位转换、度量衡转换、单位格式化
- 电话号码：电话号码格式化、格式化手机号、拨号格式化、号码归属地、验证电话号码
- 时区：获取时区、遍历时区列表、获取时区偏移量、时区跳变、双时钟应用、时区选择器
- 夏令时：夏令时跳变、计算夏令时小时数、DST时间计算、夏令时时间差
- 字符处理：字符属性、字符处理、音译、文本标准化、换行点、路径镜像、Unicode字符

### 能做
- 获取语言/国家地区名称在 200+ 种语言环境下的翻译，控制首字母大小写格式
- 获取系统当前语言、地区、区域对象，监听 COMMON_EVENT_LOCALE_CHANGED 事件响应切换
- 判断本地数字使用状态和 24 小时制，监听 COMMON_EVENT_TIME_CHANGED 区分时制变化
- 获取/设置/清除应用偏好语言，仅影响应用本身不影响系统设置
- 创建 12 种历法类型的日历对象，设置日期/时区/周起始日，判断周末，加减日期，计算相差天数
- 度量衡单位转换与格式化，支持 SI/US/UK 三种度量体系和 long/short/narrow 三种风格
- 电话号码 5 种格式化、有效性验证、归属地查询，支持拨号实时格式化(TYPING)
- 通过时区ID/城市ID/地理坐标获取时区对象，遍历列表，获取偏移量和跳变信息(API 20+)
- 计算夏令时跳变前后挂钟时间相差小时数（夏令时开始当天为23小时，结束当天为25小时）
- 字符 Unicode 属性判断、文本音译（中文转拼音）、NFC/NFD/NFKC/NFKD 标准化、换行点获取、RTL 路径镜像

### 绝不做
- 不修改系统语言地区设置（仅读取和监听）
- 不翻译普通文本内容（音译不等于翻译）
- 不执行数学计算（仅单位转换和格式化）
- 不直接修改系统时区或夏令时规则
- 不处理超出支持历法类型（12种）的请求
- 不处理超出 32 位整数范围的数值
- 不生成或创建新的电话号码
- 不处理历史夏令时规则变更查询（仅支持未来跳变点）

### 补充
- 所有 API 基于 @kit.LocalizationKit 的 i18n 模块，系统能力要求 SystemCapability.Global.I18n
- 月份参数从 0 开始计数（0=一月，11=十二月），与 JavaScript Date 一致
- 时区偏移量单位为毫秒，转小时需除以 3600000
- 建议使用 UTC 时间存储传输时间数据，避免夏令时跳变导致信息丢失
- 基于 CLDR 国际化数据库，版本迭代可能调整结果，返回值仅适用于界面展示
- 时区跳变功能需 API version 20+，地理坐标获取时区需 API 10+
- getDisplayLanguage 从 API 11 开始支持元服务，getDisplayCountry 从 API 12 开始支持元服务

## 调用规范

### 输入约束
- 语言ID：合法的 ISO 639-1 语言代码（如'zh'、'en'、'de'），长度不超过10字符
- 国家地区码：合法的 ISO 3166-1 两位字母代码（如'CN'、'US'、'SA'）
- 区域ID：合法字符串，由语言/脚本/国家地区组成（如'zh-Hans-CN'、'en-GB'）
- 历法类型：12种之一（buddhist/chinese/coptic/ethiopic/hebrew/gregory/indian/islamic_civil/islamic_tbla/islamic_umalqura/japanese/persian）
- 时区ID：系统支持的合法时区ID（如'Asia/Shanghai'、'Europe/London'）
- 城市ID：系统支持的时区城市ID（如'Shanghai'、'Auckland'）
- 地理坐标：经度范围[-180, 179.9)，纬度范围[-90, 89.9)
- 度量体系：'SI'（公制）、'US'（美制）、'UK'（英制）之一
- 格式化风格：'long'、'short'、'narrow'，默认'short'
- 电话号码格式化类型：E164/INTERNATIONAL/NATIONAL/RFC3966/TYPING
- 时间戳：从1970年1月1日开始的毫秒数

### 执行约束
- 同步 API 为主，立即返回结果，无耗时限制
- 事件监听需在应用启动时订阅，退出时取消订阅，避免内存泄漏
- 监听回调中禁止执行耗时超过5秒的操作，禁止阻塞主线程
- 单位转换单次调用不超过 100ms，API 调用频次无限制

### 内容约束
- 禁止使用已废弃 API（i18n.getDisplayLanguage/i18n.getDisplayCountry 已废弃，改用 i18n.System.getDisplayLanguage/getDisplayCountry）
- 禁止硬编码时区偏移量、格式化结果、夏令时规则
- 禁止传入空字符串或 null 值
- 禁止跨历法类型进行日期比较
- 禁止使用 eval/exec 等高危函数，禁止硬编码事件名称（须用官方常量）

### 降级约束
- 参数错误（401）：检查参数类型和必填项
- 参数验证失败（890001）：使用合法的语言ID/国家码/时区ID/历法类型/度量体系
- 事件订阅失败：提供定时轮询方案（间隔30秒），或使用默认值（语言 zh-Hans、地区 CN）
- 时区/历法无效：降级使用系统默认时区或公历（gregory）
- 单位转换失败：降级使用默认区域ID 'en-US'，最终返回原始数值
- 音译/标准化失败：返回原文本

## 调用流程

### 通用准备

```typescript
import { i18n } from '@kit.LocalizationKit';
import { BusinessError, commonEventManager } from '@kit.BasicServicesKit';
```

### 1. 语言与地区名称显示

```typescript
// 获取语言名称在指定语言环境下的翻译
let displayLanguage: string = i18n.System.getDisplayLanguage('de', 'zh-Hans-CN'); // '德文'
// 获取国家/地区名称在指定语言环境下的翻译
let displayCountry: string = i18n.System.getDisplayCountry('SA', 'en-GB'); // 'Saudi Arabia'
// sentenceCase 参数控制首字母大小写，默认 true
let name = i18n.System.getDisplayLanguage('de', 'en-GB', false);
```

### 2. 系统语言与区域

```typescript
let systemLanguage: string = i18n.System.getSystemLanguage(); // 如 'zh-Hans'
let systemRegion: string = i18n.System.getSystemRegion(); // 如 'CN'
let systemLocale: Intl.Locale = i18n.System.getSystemLocaleInstance(); // 如 'zh-Hans-CN'

// 监听系统语言地区变化
let subscriber: commonEventManager.CommonEventSubscriber | null = null;
let subscribeInfo: commonEventManager.CommonEventSubscribeInfo = {
  events: [commonEventManager.Support.COMMON_EVENT_LOCALE_CHANGED]
};
commonEventManager.createSubscriber(subscribeInfo).then((sub) => {
  subscriber = sub;
  commonEventManager.subscribe(subscriber, (err, data) => {
    if (err) { return; }
    // 重新获取系统语言地区信息，执行应用语言切换逻辑
    let newLang = i18n.System.getSystemLanguage();
  });
});
// 应用退出时取消订阅
if (subscriber) { commonEventManager.unsubscribe(subscriber); }
```

### 3. 用户偏好与应用偏好语言

```typescript
// 用户偏好：本地数字和时制
let usingLocalDigit: boolean = i18n.System.getUsingLocalDigit();
let is24Hour: boolean = i18n.System.is24HourClock();

// 监听时制变化（通过 data.data 区分时制变化与时间变化）
let timeSubInfo: commonEventManager.CommonEventSubscribeInfo = {
  events: [commonEventManager.Support.COMMON_EVENT_TIME_CHANGED]
};
commonEventManager.createSubscriber(timeSubInfo).then((sub) => {
  commonEventManager.subscribe(sub, (err, data) => {
    if (data.data != undefined && data.data == '24HourChange') {
      let newIs24 = i18n.System.is24HourClock(); // 时制变化，重新获取
    }
  });
});

// 应用偏好语言
let appLang = i18n.System.getAppPreferredLanguage(); // 获取
i18n.System.setAppPreferredLanguage('zh-Hans'); // 设置为目标语言
i18n.System.setAppPreferredLanguage('default'); // 清除，跟随系统语言
```

### 4. 日历和历法

```typescript
// 创建农历日历对象，公历转农历
let chineseCal: i18n.Calendar = i18n.getCalendar('zh-Hans', 'chinese');
chineseCal.setTime(new Date(2023, 6, 25, 8, 0, 0)); // 2023年7月25日（月份从0开始）
let lunarYear = chineseCal.get('year'); // 农历年（干支纪年1-60）
let lunarMonth = chineseCal.get('month'); // 月份从0开始
let isLeap = chineseCal.get('is_leap_month'); // 是否闰月

// 公历操作：时区、周末判断、日期计算
let gCal: i18n.Calendar = i18n.getCalendar('zh-Hans', 'gregory');
gCal.set(2023, 9, 15, 8, 0, 0); // 2023年10月15日（月份从0开始）
gCal.setTimeZone('Asia/Shanghai');
let isWeekend: boolean = gCal.isWeekend(); // 判断当前日期是否为周末
gCal.add('date', 2); // 增加2天
let diff: number = gCal.compareDays(new Date(2023, 9, 18)); // 相差天数
let calName: string = gCal.getDisplayName('zh-Hans'); // 历法本地化名称
```

### 5. 数字与度量衡

```typescript
let fromUnit: i18n.UnitInfo = { unit: 'cup', measureSystem: 'US' };
let toUnit: i18n.UnitInfo = { unit: 'liter', measureSystem: 'SI' };
// short 风格(默认)：'236.588 L'
let shortResult = i18n.I18NUtil.unitConvert(fromUnit, toUnit, 1000, 'en-US');
// long 风格：'236.588 liters'
let longResult = i18n.I18NUtil.unitConvert(fromUnit, toUnit, 1000, 'en-US', 'long');
// narrow 风格：'236.588L'
let narrowResult = i18n.I18NUtil.unitConvert(fromUnit, toUnit, 1000, 'en-US', 'narrow');
```

### 6. 电话号码格式化

```typescript
// 创建格式化对象（指定国家代码和格式类型）
let fmt = new i18n.PhoneNumberFormat('CN', { type: 'E164' });
let formatted = fmt.format('158****2312'); // '+86 158****2312'
let isValid = fmt.isValidNumber('158****2312'); // true
let location = fmt.getLocationName('158****2312', 'zh-CN'); // '陕西省西安市'

// 拨号实时格式化（TYPING 类型，逐字符调用）
let typingFmt = new i18n.PhoneNumberFormat('CN', { type: 'TYPING' });
let result = '';
let phone = '0755453';
for (let i = 0; i < phone.length; i++) {
  result += phone.charAt(i);
  result = typingFmt.format(result);
}
// 五种格式输出：E164='+86 158****2316' / INTERNATIONAL='+86 158 **** 2316'
//              NATIONAL='158 **** 2316' / RFC3966='tel:+86-158-****-2316' / TYPING='158 ***'
```

### 7. 时区

```typescript
let tz: i18n.TimeZone = i18n.getTimeZone('America/Sao_Paulo');
let tzId = tz.getID(); // 'America/Sao_Paulo'
let displayName = tz.getDisplayName('zh-Hans', false); // 本地化名称
let rawOffset = tz.getRawOffset(); // 固定偏移量(毫秒)
let offset = tz.getOffset(new Date().getTime()); // 实际偏移量(含夏令时)

// 通过城市ID/坐标获取
let tzByCity = i18n.TimeZone.getTimezoneFromCity('Auckland');
let tzArray = i18n.TimeZone.getTimezonesByLocation(-43.1, -22.5);

// 遍历时区城市列表
let cityIDs = i18n.TimeZone.getAvailableZoneCityIDs();
let cityName = i18n.TimeZone.getCityDisplayName('Shanghai', 'zh-CN');

// 时区跳变查询（API 20+，compatibleSdkVersion >= 20 可直接调用；低版本用 try/catch 降级）
let zoneRules = tz.getZoneRules();
let transition = zoneRules.nextTransition(new Date().getTime());
let transitionTime = transition.getMilliseconds(); // 0表示无夏令时
let offsetBefore = transition.getOffsetBefore();
let offsetAfter = transition.getOffsetAfter();
```

### 8. 夏令时跳变计算

```typescript
function calculateDSTHours(locale: string, timezone: string, startDate: Date, endDate: Date): number {
  let calendar = i18n.getCalendar(locale);
  calendar.setTimeZone(timezone);
  calendar.set(startDate.getFullYear(), startDate.getMonth(), startDate.getDate(),
    startDate.getHours(), 0, 0);
  let startTime = calendar.getTimeInMillis();
  calendar.set(endDate.getFullYear(), endDate.getMonth(), endDate.getDate(),
    endDate.getHours(), 0, 0);
  let endTime = calendar.getTimeInMillis();
  return (endTime - startTime) / 3600000; // 相差小时数
}
// 伦敦夏令时开始当天(2021年3月28日)为23小时而非24小时
let hours = calculateDSTHours('zh-Hans', 'Europe/London',
  new Date(2021, 2, 27, 16, 0, 0), new Date(2021, 2, 28, 16, 0, 0)); // 23
```

### 9. 字符处理

```typescript
// 字符属性判断
let isDigit = i18n.Unicode.isDigit('1'); // true
let isRTL = i18n.Unicode.isRTL('ا'); // true（阿拉伯语字符）
let isIdeograph = i18n.Unicode.isIdeograph('华'); // true（表意文字）
let type = i18n.Unicode.getType('a'); // 'U_LOWERCASE_LETTER'

// 文本音译（中文转拼音）
let pinyin = i18n.Transliterator.getInstance('Any-Latn').transform('中国'); // 'zhōng guó'
let noTone = i18n.Transliterator.getInstance('Any-Latn;Latin-Ascii').transform('中国'); // 'zhong guo'
let nameReading = i18n.Transliterator.getInstance('Han-Latin/Names').transform('单老师'); // 'shàn lǎo shī'

// 文本标准化（NFC/NFD/NFKC/NFKD）
let normalized = i18n.Normalizer.getInstance(i18n.NormalizerMode.NFC).normalize('\u1E9B\u0323');

// 换行点获取
let iterator = i18n.getLineInstance('zh-CN');
iterator.setLineBreakText('这是一个中文文本换行示例。');
let pos = iterator.first(); // 0
let next = iterator.next(); // 下一个换行点，-1表示结束

// 文件路径镜像（RTL语言如阿拉伯语）
// 注意：API 20+ 版本入参为 Intl.Locale（全局对象）；API 18 已废弃版本入参为 intl.Locale（小写模块）
let localeAr = new Intl.Locale('ar');
let mirrorPath = i18n.I18NUtil.getUnicodeWrappedFilePath('data/out/tmp', '/', localeAr); // 'tmp/out/data/'
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误：必填参数未指定或参数类型错误 | 检查必填参数是否传入，参数类型是否正确(string/boolean/number) |
| 890001 | 无效参数：参数验证失败 | 检查语言ID/国家码/区域ID/时区ID/历法类型/度量体系/音译ID是否符合规范 |
| 3301100 | 系统内部错误 | 重试操作，检查系统日志 |
| 1500004 | 公共事件创建订阅者失败 | 检查订阅信息配置是否正确 |
| 1500007 | 公共事件订阅失败 | 检查事件名称是否使用官方常量，确认权限配置 |
| 1500008 | 公共事件发布失败 | 检查事件类型是否在支持列表中 |
| 1500010 | 公共事件取消订阅失败 | 确保订阅者对象有效，先订阅后取消 |
| -1 | 换行迭代器移动超出文本范围 | 检查移动步数是否超出文本长度 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.LocalizationKit": "API version 7+",
    "@kit.BasicServicesKit": "API version 9+"
  }
}
```

### 环境要求
- HarmonyOS API version 7+（基础 i18n 接口：getTimeZone、getCalendar、PhoneNumberFormat、BreakIterator）
- API 8+（Calendar、PhoneNumberFormat、BreakIterator）
- API 9+（Unicode 类、System 类、I18NUtil.unitConvert、Transliterator）
- API 10+（Normalizer 类、地理坐标获取时区 getTimezonesByLocation）
- API 11+（Calendar.add/getTimeInMillis/compareDays、setAppPreferredLanguage）
- API 12+（元服务支持 getDisplayCountry 等）
- API 20+（时区跳变规则 getZoneRules/nextTransition）
- DevEco Studio 3.1+，系统能力：SystemCapability.Global.I18n

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.LocalizationKit'
```
解决：确保项目 API version 满足要求，在 build-profile.json5 中配置正确的 compileSdkVersion，运行 ohpm install 安装依赖。

**问题2：API 不存在**
```
Error: Property 'getZoneRules' does not exist on type 'TimeZone'
Error: Property 'add' does not exist on type 'Calendar'
```
解决：检查 API version 是否满足要求（时区跳变需 20+，Calendar.add/getTimeInMillis 需 11+），使用 canIUse 做条件编译。

**问题3：使用了已废弃 API**
```
Error: i18n.getDisplayLanguage is not a function
```
解决：使用 i18n.System.getDisplayLanguage 替代 i18n.getDisplayLanguage（后者已废弃），注意 System 首字母大写。

**问题4：月份参数错误**
```
设置日期为2023年12月，但实际显示为2023年11月。
```
解决：月份参数从 0 开始计数，12月应传入 11，显示月份时返回值需加1。

**问题5：getUnicodeWrappedFilePath 入参类型 Intl.Locale 与 intl.Locale 混淆**
```
Error: Type 'Intl.Locale' is not assignable to parameter of type 'intl.Locale'.
```
解决：getUnicodeWrappedFilePath 存在两个版本——API 18 版本（已废弃）入参为 `intl.Locale`（小写 intl 模块，`new intl.Locale('ar')`）；API 20+ 版本入参为 `Intl.Locale`（全局 Intl 对象，`new Intl.Locale('ar')`）。当 compatibleSdkVersion >= 20 时应使用 `new Intl.Locale(...)` 构造并传入，避免引入已废弃的 `intl.Locale`。

**问题6：时区跳变 API（getZoneRules/nextTransition 等）在低版本不可用**
```
Error: Property 'getZoneRules' does not exist on type 'TimeZone'
```
解决：getZoneRules、nextTransition、getOffsetBefore、getOffsetAfter、getMilliseconds 为 API 20+ 接口。当 compatibleSdkVersion >= 20（如 6.1.1(24)）时可直接调用并编译通过，无需 canIUse 条件编译；低于 API 20 的项目会编译报错，须将跳变查询逻辑放在 try/catch 内或用 `canIUse` 做运行时判断，不支持时降级返回默认值（getMilliseconds()===0 表示该时区无夏令时）。

## 常见问题与解决方法

### Q1：获取的语言/国家名称显示不正确
检查语言ID是否为标准 ISO 639-1 代码（'zh'/'en'/'de'），国家码是否为 ISO 3166-1 代码（'CN'/'US'/'SA'），区域ID格式是否正确（'zh-Hans-CN'/'en-GB'）。空字符串或 null 会触发 401 错误。

### Q2：如何区分系统时间变化和时制变化
COMMON_EVENT_TIME_CHANGED 事件会同时触发两者，通过 data.data 判断：值为 '24HourChange' 表示时制变化，其他值或未定义表示系统时间变化。

### Q3：如何判断时区是否支持夏令时
比较固定偏移量和实际偏移量：getOffset() !== getRawOffset() 则当前处于夏令时；或查询时区跳变，getMilliseconds()===0 则该时区无夏令时。使用 'Asia/Shanghai' 返回0（无夏令时），'America/Tijuana' 返回跳变时间。

### Q4：多音字音译结果不正确
使用 'Han-Latin/Names' 音译ID处理姓氏读音（如 '单老师' → 'shàn lǎo shī'），结合上下文判断多音字。可用 getAvailableIDs() 查询支持的音译ID列表。

### Q5：夏令时计算结果为23小时而非24小时
夏令时开始当天时钟向前调1小时（如2:00跳到3:00），当天时间缩短为23小时；夏令时结束当天为25小时。建议使用 UTC 时间存储传输关键时间点，显示时通过 Calendar 对象自动转换为本地时间，避免跳变导致信息丢失。

## 输出结果报告

```json
{
  "status": "success",
  "operation": "具体功能名称",
  "result": "处理结果",
  "apiUsed": ["调用的API列表"],
  "apiVersion": { "minimum": 7, "recommended": 20 }
}
```

## 参考文档

- [i18n API参考说明](references/js-apis-i18n.md)
- [语言与地区名称显示开发指南](references/i18n-language-region-display.md)
- [系统语言与区域开发指南](references/i18n-system-language-region-guide.md)
- [用户偏好开发指南](references/i18n-user-preferences.md)
- [应用偏好语言开发指南](references/i18n-preferred-language.md)
- [日历和历法开发指南](references/i18n-calendar-guide.md)
- [数字与度量衡国际化开发指南](references/i18n-numbers-weights-measures.md)
- [电话号码格式化开发指南](references/i18n-phone-numbers.md)
- [时区开发指南](references/i18n-time-zone.md)
- [夏令时跳变开发指南](references/i18n-dst-transition.md)
- [字符处理开发指南](references/i18n-character-processing-guide.md)
- [公共事件定义](references/commoneventmanager-definitions.md)

## 完整示例代码

- [语言与地区名称显示示例](assets/i18n_language_region_display_example.ets)
- [系统语言与区域示例](assets/system-language-region-example.ets)
- [用户偏好示例](assets/user_preferences_complete.ets)
- [农历转换示例](assets/chinese-calendar-example.ets)
- [度量衡转换示例](assets/i18n_unit_convert_example.ets)
- [电话号码格式化示例](assets/phone_number_format_example.ets)
- [时区基础示例](assets/timezone_basic_example.ets)
- [夏令时跳变示例](assets/dst_transition_example.ets)
- [字符处理示例](assets/character_processing_example.ets)

## 支持的历法类型

| 历法类型 | 中文名称 | 适用地区 | 年份特点 |
|---------|---------|---------|---------|
| buddhist | 佛历 | 泰国、柬埔寨 | 比公历多543年 |
| chinese | 农历 | 中国、新加坡 | 干支纪年(1-60循环) |
| coptic | 科普特历 | 埃及 | 比公历少约284年 |
| ethiopic | 埃塞俄比亚历 | 埃塞俄比亚 | 比公历少约8年 |
| hebrew | 希伯来历 | 以色列 | 从公元前3761年起算 |
| gregory | 公历 | 全球通用 | 标准公元纪年 |
| indian | 印度历 | 印度 | 比公历少约78年 |
| islamic_civil | 伊斯兰希吉来历 | 伊斯兰国家 | 比公历少约580年 |
| islamic_tbla | 伊斯兰天文历 | 伊斯兰国家 | 天文算法计算 |
| islamic_umalqura | 伊斯兰历(乌姆库拉) | 沙特阿拉伯 | 官方历法 |
| japanese | 日本历 | 日本 | 基于年号纪年 |
| persian | 波斯历 | 伊朗、阿富汗 | 比公历少约621年 |

## 日历字段属性说明

| 属性名称 | 说明 | 取值范围 |
|---------|------|---------|
| era | 纪元 | 0或1(公元前/后) |
| year | 年 | 根据历法类型 |
| month | 月 | 0-11(从0开始) |
| date | 日 | 1-31 |
| hour_of_day | 一天中的小时 | 0-23 |
| minute | 分 | 0-59 |
| second | 秒 | 0-59 |
| week_of_year | 一年中的周 | 1-53 |
| day_of_week | 一周中的天 | 1-7 |
| is_leap_month | 是否闰月 | 0或1 |
| extended_year | 扩展年份 | 支持负数 |
