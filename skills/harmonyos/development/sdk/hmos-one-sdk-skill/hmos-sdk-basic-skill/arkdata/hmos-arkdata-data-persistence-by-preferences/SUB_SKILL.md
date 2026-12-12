---
name: hmos-arkdata-data-persistence-by-preferences
description: 通过用户首选项(Preferences)实现应用轻量级键值数据持久化,支持配置信息存储与数据变更订阅,Key长度≤1024字节,Value(string)≤16MB,适用于应用配置、个性化设置等轻量级数据存储场景
---

# 通过用户首选项实现数据持久化技能

## 功能描述

用户首选项(Preferences)为应用提供 Key-Value 键值型的数据处理能力,支持应用持久化轻量级数据,并对其修改和查询。数据全量加载到内存,访问速度快、效率高,适合保存应用的配置信息(如字体大小、夜间模式开关等个性化设置)。

**核心能力**:
- 创建和管理 Preferences 实例(静态容器缓存)
- 数据的写入、读取、检查、删除(同步内存操作)
- 数据持久化到 XML 文件(flush 异步落盘)
- 订阅/取消订阅数据变更(on/off)
- 删除指定 Preferences 实例及持久化文件
- Uint8Array 二进制数据存储(非 UTF-8 字符串)
- 存储模式判断(XML 默认 / GSKV 多进程)

**适用场景**:
- 应用配置存储(字体大小、语言、主题)
- 用户个性化设置(夜间模式、通知开关)
- 轻量级键值数据缓存(<50MB)
- 需要快速访问的频繁读取数据

**不适用场景**(应改用其他持久化方案):
- 大数据量存储(>50MB)→ 关系型数据库
- 复杂关系数据(多表关联)→ 关系型数据库
- 跨设备分布式同步 → 键值型数据库
- XML 模式下的多进程并发 → GSKV 模式或关系型数据库

## 使用场景

### 触发词
- "用户首选项"
- "Preferences"
- "应用配置"
- "个性化设置"
- "夜间模式"
- "字体大小"
- "轻量级键值存储"
- "数据持久化"

### 能做
- 创建并获取 Preferences 实例
- 写入、读取、检查、删除 Key-Value 数据
- 将内存数据持久化到 XML 文件
- 订阅数据变更回调(flush 后触发)
- 删除 Preferences 实例及对应持久化文件
- 存储 Uint8Array 类型二进制数据
- 判断平台是否支持 GSKV 存储模式

### 绝不做
- 不存储超过 50MB 的数据(全量内存加载,内存占用高)
- 不在 XML 模式下进行多进程并发读写(有文件损坏风险)
- 不直接存储加密数据(不支持加密,需应用层加密后存为 Uint8Array)
- 不在主线程对大数据量使用同步接口创建/持久化(可能 appfreeze)
- 不在 deletePreferences 后继续使用原 Preferences 实例

### 补充
- 默认 XML 模式:通用性强、跨平台,需主动调用 flush 持久化
- GSKV 模式(API 18+):支持多进程并发,实时落盘,不支持跨平台
- Key 为 string 类型,非空且长度 ≤1024 字节
- Value 为 string 时需 UTF-8 编码,长度 ≤16MB
- 非 UTF-8 字符串需转 Uint8Array 存储,避免文件损坏
- deletePreferences 不允许与其他接口多线程/多进程并发调用

## 调用规范和规则

### 输入约束
- Key: string 类型,非空,长度 ≤1024 字节
- Value: 支持 number、string、boolean、Uint8Array;string 需 UTF-8 编码且 ≤16MB
- 存储文件名(name): 合法文件名,不含特殊字符
- 总数据量: 建议 ≤50MB(全量加载到内存)

### 执行约束
- 同步接口(putSync/getSync 等): 内存操作,适合轻量数据
- 异步接口(flush/deletePreferences): Promise 风格,避免阻塞主线程
- 数据变更订阅: XML 模式下仅在 flush 后触发回调
- deletePreferences: 调用后不可再使用原实例,且不可与其他接口并发

### 内容约束
- 禁止在 XML 模式下多进程并发读写
- 禁止存储非 UTF-8 字符串(需先转 Uint8Array)
- 禁止存储加密数据(需应用层加密)
- 禁止大数据量在主线程使用同步接口

### 降级约束
- GSKV 模式不支持: 调用 isStorageTypeSupported 判断,降级使用 XML 模式
- 数据量超 50MB: 拆分数据或改用关系型数据库
- 需要多进程并发(XML 模式不支持): 升级到 GSKV 模式或改用关系型数据库

## 调用流程和步骤

### 步骤1:导入模块并创建 Preferences 实例

**导入模块**:
```typescript
import { preferences } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';

const DOMAIN = 0x0000;
const TAG = 'PreferencesDataPersistence';

let pref: preferences.Preferences | null = null;
```

**(可选)判断存储模式支持**:
```typescript
const isGskvSupported: boolean = preferences.isStorageTypeSupported(preferences.StorageType.GSKV);
hilog.info(DOMAIN, TAG, `Is GSKV supported: ${isGskvSupported}`);
```

**获取 Preferences 实例(XML 默认模式)**:
```typescript
const options: preferences.Options = { name: 'myStore' };
pref = preferences.getPreferencesSync(context, options);
```

> **ArkTS 严格模式提示**: `Options` 对象字面量建议显式声明类型 `const options: preferences.Options = {...}`,避免严格模式下类型推断为匿名对象。Context 在 UI 组件中通过 `this.getUIContext().getHostContext() as common.Context` 获取,在 UIAbility 中通过 `this.context` 获取。

### 步骤2:检查与写入数据

**检查 Key 是否存在**:
```typescript
if (pref !== null && pref.hasSync('startup')) {
  hilog.info(DOMAIN, TAG, 'The key startup is contained.');
} else {
  hilog.info(DOMAIN, TAG, 'The key startup does not contain.');
}
```

**写入数据(同步内存操作)**:
```typescript
if (pref !== null) {
  pref.putSync('startup', 'auto');
  pref.putSync('fontSize', 18);
  pref.putSync('nightMode', true);
}
```

**写入 Uint8Array(非 UTF-8 字符串必须用此方式)**:
```typescript
if (pref !== null) {
  const bytes: Uint8Array = new util.TextEncoder().encodeInto('~！@#￥%……&*（）——+？');
  pref.putSync('uInt8', bytes);
}
```

> **ArkTS 严格模式提示**: `putSync` 的 `value` 参数类型为 `ValueType`(联合类型 `number | string | boolean | Uint8Array | Array`)。传入字面量时编译器可自动推断;若通过变量传入,需确保变量类型为 `ValueType` 的某一分支,否则需类型断言。

### 步骤3:读取数据

**读取基本类型数据**:
```typescript
if (pref !== null) {
  const val: preferences.ValueType = pref.getSync('startup', 'default');
  hilog.info(DOMAIN, TAG, `The startup value is ${val}`);
}
```

**读取 Uint8Array 并解码为字符串**:
```typescript
if (pref !== null) {
  const uInt8Array: preferences.ValueType = pref.getSync('uInt8', new Uint8Array(0));
  if (uInt8Array instanceof Uint8Array) {
    const textDecoder = util.TextDecoder.create('utf-8');
    const text: string = textDecoder.decodeToString(uInt8Array as Uint8Array);
    hilog.info(DOMAIN, TAG, `The uInt8 value is ${text}`);
  }
}
```

> **ArkTS 严格模式提示**: `getSync` 返回联合类型 `ValueType`。读取 Uint8Array 时需用 `instanceof` 收窄类型后再使用,或用 `as Uint8Array` 断言。`util.TextEncoder`/`util.TextDecoder` 来自 `@kit.ArkTS`,需单独 import。

**读取全部数据**:
```typescript
if (pref !== null) {
  const all: Record<string, preferences.ValueType> =
    pref.getAllSync() as Record<string, preferences.ValueType>;
  const keys: string[] = Object.keys(all);
  hilog.info(DOMAIN, TAG, `Total keys: ${keys.length}`);
}
```

> **ArkTS 严格模式提示**: `getAllSync()` 返回 `Object` 类型,不能直接赋值给 `Record<string, ValueType>`。必须使用 `as Record<string, preferences.ValueType>` 进行类型断言,否则严格模式报 `Type 'Object' is not assignable to type 'Record<string, ValueType>'` 错误。

### 步骤4:删除数据

```typescript
if (pref !== null) {
  pref.deleteSync('startup');
  hilog.info(DOMAIN, TAG, 'Succeeded in deleting key startup.');
}
```

### 步骤5:数据持久化(XML 模式)

XML 模式下,putSync/deleteSync 仅修改内存数据,需调用 flush 将数据写入持久化文件。推荐 Promise 风格:

```typescript
if (pref !== null) {
  pref.flush().then(() => {
    hilog.info(DOMAIN, TAG, 'Succeeded in flushing.');
  }).catch((err: BusinessError) => {
    hilog.error(DOMAIN, TAG, `Failed to flush. Code:${err.code}, message:${err.message}`);
  });
}
```

或使用 async/await:
```typescript
async function persistData(): Promise<void> {
  if (pref !== null) {
    try {
      await pref.flush();
      hilog.info(DOMAIN, TAG, 'Succeeded in flushing.');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to flush. Code:${err.code}, message:${err.message}`);
    }
  }
}
```

> **ArkTS 严格模式提示**: 推荐使用 Promise(async/await)风格而非回调函数(callback)风格,代码更简洁且类型推断更准确。GSKV 模式下数据实时落盘,无需调用 flush。

### 步骤6:订阅数据变更

```typescript
if (pref !== null) {
  const observer = (key: string): void => {
    hilog.info(DOMAIN, TAG, `The key ${key} changed.`);
  };
  pref.on('change', observer);

  pref.putSync('startup', 'manual');
  pref.flush();
}
```

> XML 模式下,订阅的 Key 发生变更后,在执行 flush 时才触发 observer 回调。GSKV 模式下,Key 变更后(无需 flush)即触发回调。调用 removePreferencesFromCache 或 deletePreferences 后,订阅自动取消。

### 步骤7:删除 Preferences 实例及文件

```typescript
const options: preferences.Options = { name: 'myStore' };
preferences.deletePreferences(context, options).then(() => {
  hilog.info(DOMAIN, TAG, 'Succeeded in deleting preferences.');
  pref = null;
}).catch((err: BusinessError) => {
  hilog.error(DOMAIN, TAG, `Failed to delete preferences. Code:${err.code}, message:${err.message}`);
});
```

> 调用后,内存中的实例及持久化文件(含备份、损坏文件)一并删除。调用后不允许再使用原 Preferences 实例,否则出现数据一致性问题。deletePreferences 不支持与其他接口多线程/多进程并发调用。

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数类型错误 | 检查 key/value 类型是否符合规范 |
| 15500000 | 内部错误 | 检查 Preferences 实例状态 |
| 15500010 | 已从内存中移除,需要重新 getPreferences | 重新获取实例后再操作 |
| 15500011 | 数据库损坏 | 调用 deletePreferences 删除后重建 |
| 通用错误码 | 其他错误 | 参考通用错误码 |

更多错误码请参考:
- [首选项错误码](references/errorcode-data-preferences.md)

## 编译和修复问题

### 依赖声明

`@kit.ArkData`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit`、`@kit.ArkTS`、`@kit.AbilityKit` 均为系统 Kit,通过 `import` 直接引入即可,**无需**在 `oh-package.json5` 的 `dependencies` 中声明。项目模板默认的 `oh-package.json5` 如下:

```json5
{
  "modelVersion": "6.1.1",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API version 9 及以上(本技能已在 API 24 / 6.1.1 验证通过)
- DevEco Studio 3.1 及以上(推荐 6.1.1+)
- ArkTS 语言支持(建议开启 strictMode 严格模式)

### 常见编译问题

**问题1:getAllSync 返回值类型错误(严格模式)**
```
error: Type 'Object' is not assignable to type 'Record<string, ValueType>'.
```
**解决方法**: `getAllSync()` 返回 `Object` 类型,赋值给 `Record<string, preferences.ValueType>` 变量时需使用 `as Record<string, preferences.ValueType>` 进行类型断言。

**问题2:getContext 已废弃(API 24+)**
```
'getContext' has been deprecated.
```
**解决方法**: 在 UI 组件(@Entry/@Component)中获取 Context 改用 `this.getUIContext().getHostContext() as common.Context`,而非 `getContext(this)`。在 UIAbility 中使用 `this.context`。

**问题3:Options 对象字面量类型不匹配(严格模式)**
```
Object literal must correspond to a known type
```
**解决方法**: 声明 Options 变量时显式指定类型 `const options: preferences.Options = { name: 'myStore' }`。

**问题4:ValueType 联合类型赋值错误**
```
Type 'ValueType' is not assignable to type 'string'.
```
**解决方法**: `getSync` 返回联合类型 `ValueType`,赋值给具体类型变量前需用 `instanceof` 收窄或 `as` 断言。读取 Uint8Array 时先用 `instanceof Uint8Array` 判断,再用 `as Uint8Array` 断言。

**问题5:util 模块未导入**
```
Cannot find name 'TextEncoder'.
```
**解决方法**: `TextEncoder`/`TextDecoder` 来自 `@kit.ArkTS`,需 `import { util } from '@kit.ArkTS'`,并通过 `new util.TextEncoder()` / `util.TextDecoder.create('utf-8')` 调用。

**问题6:flush 回调风格类型推断不准**
**解决方法**: 推荐使用 Promise 风格 `pref.flush().then().catch()` 或 `await pref.flush()`,替代回调函数风格 `pref.flush((err) => {})`,类型推断更准确。

## ArkTS 严格模式注意事项

在 HarmonyOS API 24(6.1.1)及以上版本的严格模式(strictMode)下,需注意以下规范:

1. **禁止使用 `any` 类型**: 所有变量和参数必须有明确类型,错误用 `as BusinessError` 断言。
2. **对象字面量需类型标注**: `Options` 等接口的对象字面量建议声明为对应类型变量。
3. **联合类型需收窄**: `getSync` 返回 `ValueType`、`getAllSync` 返回 `Object`,赋值给具体类型变量前需用 `instanceof`/`as` 收窄。
4. **Context 获取**: UI 组件中 `getContext(this)` 已废弃,改用 `this.getUIContext().getHostContext() as common.Context`;UIAbility 中用 `this.context`。
5. **Promise 优先**: `flush`/`deletePreferences` 推荐使用 Promise(async/await)风格而非回调风格。
6. **可空对象判空**: Preferences 实例可能为 null,使用前需 `if (pref !== null)` 判空,或声明为 `preferences.Preferences | null`。

## 编译验证

本技能示例代码已在以下环境验证通过:

| 验证项 | 结果 |
|--------|------|
| HarmonyOS API 版本 | 6.1.1(API 24) |
| DevEco Studio | 6.1.1 |
| ArkTS 严格模式(strictMode) | 通过,0 error 0 warning |
| 构建产物 | entry-default-unsigned.hap 生成成功(172.7KB) |
| 验证覆盖步骤 | 创建实例/检查Key/写入数据/写入Uint8Array/读取数据/读取Uint8Array/读取全部/删除Key/持久化/订阅变更/删除实例 |

## 常见问题与解决方法

### Q1:存储数据后应用重启数据丢失
**原因**: XML 模式下未调用 flush 持久化
**解决方法**:
- 写入数据后调用 `pref.flush()` 将内存数据写入文件
- GSKV 模式下数据实时落盘,无需 flush

### Q2:存储非 UTF-8 字符串导致文件损坏
**原因**: 直接存储非 UTF-8 字符串造成持久化文件格式错误
**解决方法**:
- 非 UTF-8 字符串需先转为 Uint8Array 再存储
- 使用 `new util.TextEncoder().encodeInto(text)` 转换

### Q3:多进程并发读写数据异常
**原因**: XML 模式不支持多进程并发,有文件损坏和数据丢失风险
**解决方法**:
- 使用 `isStorageTypeSupported` 判断是否支持 GSKV
- 多进程场景使用 GSKV 模式(API 18+)
- 或改用关系型数据库

### Q4:大数据量存储导致 appfreeze
**原因**: 数据量较大时,同步接口创建 Preferences 对象和持久化成为耗时操作,主线程阻塞
**解决方法**:
- 控制总数据量 ≤50MB
- 大数据量持久化使用异步接口(flush)而非同步接口
- 避免在主线程执行大数据同步操作

### Q5:deletePreferences 后数据操作异常
**原因**: 调用 deletePreferences 后继续使用原 Preferences 实例
**解决方法**:
- deletePreferences 后将实例置为 null
- 重新使用需调用 getPreferencesSync 获取新实例
- deletePreferences 不与其他接口并发调用

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "storeName": "myStore",
  "storageMode": "XML",
  "gskvSupported": false,
  "keysWritten": ["startup", "fontSize", "nightMode", "uInt8"],
  "flushed": true,
  "observerRegistered": true,
  "apiUsed": [
    "preferences.isStorageTypeSupported",
    "preferences.getPreferencesSync",
    "preferences.hasSync",
    "preferences.putSync",
    "preferences.getSync",
    "preferences.getAllSync",
    "preferences.deleteSync",
    "preferences.flush",
    "preferences.on",
    "preferences.deletePreferences",
    "util.TextEncoder",
    "util.TextDecoder"
  ]
}
```

## 参考文档

- [通过用户首选项实现数据持久化开发指南](references/data-persistence-by-preferences.md)
- [应用数据持久化概述](references/app-data-persistence-overview.md)
- [功能场景对比分析](references/scenario_analysis.md)
- [原子技能链接汇总](references/skill_links.md)
- [用户首选项API参考](references/js-apis-data-preferences.md)
- [应用数据持久化概述](references/app-data-persistence-overview.md)
- [用户首选项开发指南](references/data-persistence-by-preferences.md)

## 完整示例代码

- [ArkTS完整示例](assets/preferences-data-persistence-example.ets)
