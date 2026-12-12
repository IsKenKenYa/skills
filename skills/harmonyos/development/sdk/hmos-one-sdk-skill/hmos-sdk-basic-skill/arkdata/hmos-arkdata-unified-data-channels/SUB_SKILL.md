---
name: hmos-arkdata-unified-data-channels
description: 通过UDMF标准化数据通路实现多对多跨应用数据共享,支持文本/HTML/PixelMap等多种数据类型的写入、查询、更新、删除操作,适用于应用间数据交换、剪贴板数据共享、拖拽数据传递等场景
---

# 通过标准化数据通路实现数据共享技能

## 功能描述

本技能用于通过HarmonyOS统一数据管理框架(UDMF)提供的标准化数据通路实现多对多跨应用数据共享。UDMF针对多对多跨应用数据共享的不同业务场景提供了标准化的数据通路,提供了标准化的数据写入与读取接口。

**核心能力**:
- 向公共数据通路写入多种类型数据(PlainText、HTML、PixelMap等)
- 查询公共数据通路中的全量数据
- 更新已写入的数据
- 删除公共数据通路中的数据

**数据通路类型**:
- 公共数据通路(DATA_HUB): 所有应用均可向通路中写入数据,适用于传输应用间的过程数据
- 数据生命周期: UDMF每小时定期清理存入时长超过一小时的数据

**标准化数据类型支持**:
- PlainText: 纯文本数据
- HTML: 超文本标记语言数据
- PixelMap: 像素图数据
- Hyperlink: 超链接数据
- File/Image/Video/Audio: 文件类型数据

## 使用场景

### 触发词
- "跨应用数据共享"
- "UDMF数据共享"
- "公共数据通路"
- "标准化数据通路"
- "多对多数据共享"
- "统一数据管理框架"

### 能做
- 向UDMF公共数据通路插入标准化数据对象
- 查询UDMF公共数据通路中的全量数据或指定数据
- 更新已插入UDMF公共数据通路的数据
- 删除UDMF公共数据通路中的数据
- 创建包含多种数据类型的统一数据对象(PlainText、HTML、PixelMap等)
- 为数据记录添加多种表达样式(同一内容的不同表现形式)

### 绝不做
- 不用于传输沙箱目录下文件等有权限管控的数据
- 不用于传输个人敏感数据和隐私数据
- 不在多线程环境下调用UDMF接口(接口不推荐多线程调用)
- 不处理超出公共数据通路限制的数据(仅用于传输过程数据)

### 补充
- 公共数据通路仅用于传输应用间的过程数据,无法用于传输沙箱目录下文件等有权限管控的数据
- UDMF会统一对数据的生命周期进行管理,每小时定期清理存入时长超过一小时的数据
- 统一数据对象UnifiedData在UDMF数据通路中具有全局唯一URI标识,格式为udmf://intention/bundleName/groupId

## 调用规范和规则

### 输入约束
- 数据类型: 必须使用标准化数据类型(UniformDataType),如PLAIN_TEXT、HTML、OPENHARMONY_PIXEL_MAP等
- 数据对象: 必须使用标准化数据结构(uniformDataStruct),如PlainText、HTML、PixelMap等
- Intention类型: 必须指定数据通路类型,公共数据通路使用DATA_HUB
- URI标识: 更新数据时必须提供正确的URI标识(格式为udmf://DataHub/bundleName/groupId)

### 执行约束
- 最大数据量: 建议单个UnifiedData对象不超过15MB
- 数据生命周期: 存入时长超过一小时的数据会被定期清理
- API调用模式: 使用callback异步回调模式
- 调用频率: 建议控制API调用频率,避免频繁操作

### 内容约束
- 禁止传输内容: 个人敏感数据、隐私数据、沙箱目录下有权限管控的文件
- 禁止数据类型: 非标准化数据类型必须先转换为标准化类型
- 禁止操作: 不支持多线程并发调用同一UDMF接口

### 降级约束
- 数据写入失败: 检查数据类型是否正确,检查Intention参数是否正确,使用日志记录错误信息
- 数据查询失败: 空数据通路时返回空数组,不影响应用正常运行
- 数据更新失败: 检查URI标识是否正确,检查数据对象是否属于当前应用
- 数据删除失败: 记录错误日志,不影响应用正常运行

## 调用流程和步骤

### 步骤1: 准备阶段

**导入必要模块**:
```typescript
import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';
```

**前置校验**:
1. 检查数据类型是否为标准化数据类型
2. 检查数据对象是否符合标准化数据结构规范
3. 检查Intention参数是否正确

### 步骤2: 创建统一数据对象

**创建PlainText数据**:
```typescript
// 准备PlainText文本数据内容
let plainTextDetails: Record<string, string> = {
  'attr1': 'value1',
  'attr2': 'value2'
}

let plainText: uniformDataStruct.PlainText = {
  uniformDataType: 'general.plain-text',
  textContent: 'Hello world',
  abstract: 'This is abstract',
  details: plainTextDetails
}

let record = new unifiedDataChannel.UnifiedRecord(
  uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, 
  plainText
);
```

**创建HTML数据并添加到记录**:
```typescript
// 准备HTML数据内容
let htmlDetails: Record<string, string> = {
  'title': '标题',
  'content': '内容'
}

let html: uniformDataStruct.HTML = {
  uniformDataType: 'general.html',
  htmlContent: '<div><p>Hello world</p></div>',
  plainContent: 'Hello world',
  details: htmlDetails
}

// 为该记录增加一种样式,两种样式存储的是同一个数据,为不同表达形式
record.addEntry(uniformTypeDescriptor.UniformDataType.HTML, html);

let unifiedData = new unifiedDataChannel.UnifiedData(record);
```

**创建PixelMap数据并添加到统一数据对象**:
```typescript
// 准备PixelMap数据内容
let pixelMapDetails: Record<string, number | string | Uint8Array> = {
  'width': 200,
  'height': 200
}

let arrayBuffer = new ArrayBuffer(4 * 200 * 200);
let opt: image.InitializationOptions = {
  editable: true,
  pixelFormat: 3,
  size: { height: 200, width: 200 },
  alphaType: 3
};

let pixelMap: uniformDataStruct.PixelMap = {
  uniformDataType: 'openharmony.pixel-map',
  pixelMap: image.createPixelMapSync(arrayBuffer, opt),
  details: pixelMapDetails
}

unifiedData.addRecord(new unifiedDataChannel.UnifiedRecord(
  uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP, 
  pixelMap
));
```

### 步骤3: 插入数据到公共数据通路

**示例代码**:
```typescript
// 指定要插入数据的数据通路枚举类型
let options: unifiedDataChannel.Options = {
  intention: unifiedDataChannel.Intention.DATA_HUB
}

try {
  unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
    if (err === undefined) {
      hilog.info(0xFF00, '[UDMF]', `Succeeded in inserting data. key = ${key}`);
      // 保存key值用于后续更新和删除操作
      // key格式: udmf://DataHub/com.ohos.test/0123456789
    } else {
      hilog.error(0xFF00, '[UDMF]', 
        `Failed to insert data. code is ${err.code}, message is ${err.message}`);
    }
  });
} catch (e) {
  let error: BusinessError = e as BusinessError;
  hilog.error(0xFF00, '[UDMF]',
    `Insert data throws an exception. code is ${error.code}, message is ${error.message}`);
}
```

### 步骤4: 查询公共数据通路数据

**示例代码**:
```typescript
// 指定要查询数据的数据通路枚举类型
let options: unifiedDataChannel.Options = {
  intention: unifiedDataChannel.Intention.DATA_HUB
}

try {
  unifiedDataChannel.queryData(options, (err, data) => {
    if (err === undefined) {
      hilog.info(0xFF00, '[UDMF]', `Succeeded in querying data. size = ${data.length}`);
      
      for (let i = 0; i < data.length; i++) {
        let records = data[i].getRecords();
        
        for (let j = 0; j < records.length; j++) {
          let types = records[j].getTypes();
          
          // 根据业务需要从记录中获取样式数据
          if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
            let text = records[j].getEntry(
              uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
            ) as uniformDataStruct.PlainText;
            hilog.info(0xFF00, '[UDMF]', `${i + 1}.${text.textContent}`);
          }
          
          if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
            let html = records[j].getEntry(
              uniformTypeDescriptor.UniformDataType.HTML
            ) as uniformDataStruct.HTML;
            hilog.info(0xFF00, '[UDMF]', `${i + 1}.${html.htmlContent}`);
          }
          
          if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
            let pixelMap = records[j].getEntry(
              uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP
            ) as uniformDataStruct.PixelMap;
            hilog.info(0xFF00, '[UDMF]', `${i + 1}.PixelMap data`);
          }
        }
      }
    } else {
      hilog.error(0xFF00, '[UDMF]', 
        `Failed to query data. code is ${err.code}, message is ${err.message}`);
    }
  });
} catch (e) {
  let error: BusinessError = e as BusinessError;
  hilog.error(0xFF00, '[UDMF]',
    `Query data throws an exception. code is ${error.code}, message is ${error.message}`);
}
```

### 步骤5: 更新公共数据通路数据

**示例代码**:
```typescript
// 创建更新的数据对象
let plainTextUpdate: uniformDataStruct.PlainText = {
  uniformDataType: 'general.plain-text',
  textContent: 'How are you',
  abstract: 'This is abstract'
}

let recordUpdate = new unifiedDataChannel.UnifiedRecord(
  uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, 
  plainTextUpdate
);

let htmlUpdate: uniformDataStruct.HTML = {
  uniformDataType: 'general.html',
  htmlContent: '<div><p>How are you</p></div>',
  plainContent: 'How are you'
}

recordUpdate.addEntry(uniformTypeDescriptor.UniformDataType.HTML, htmlUpdate);

let unifiedDataUpdate = new unifiedDataChannel.UnifiedData(recordUpdate);

// 指定要更新的统一数据对象的URI
let optionsUpdate: unifiedDataChannel.Options = {
  // 此处的key值仅为示例,不可直接使用,其值与insertData接口回调函数中key保持一致
  key: 'udmf://DataHub/com.ohos.test/0123456789'
};

try {
  unifiedDataChannel.updateData(optionsUpdate, unifiedDataUpdate, (err) => {
    if (err === undefined) {
      hilog.info(0xFF00, '[UDMF]', `Succeeded in updating data.`);
    } else {
      hilog.error(0xFF00, '[UDMF]', 
        `Failed to update data. code is ${err.code}, message is ${err.message}`);
    }
  });
} catch (e) {
  let error: BusinessError = e as BusinessError;
  hilog.error(0xFF00, '[UDMF]',
    `Update data throws an exception. code is ${error.code}, message is ${error.message}`);
}
```

### 步骤6: 删除公共数据通路数据

**示例代码**:
```typescript
// 指定要删除数据的数据通路枚举类型
let optionsDelete: unifiedDataChannel.Options = {
  intention: unifiedDataChannel.Intention.DATA_HUB
};

try {
  unifiedDataChannel.deleteData(optionsDelete, (err, data) => {
    if (err === undefined) {
      hilog.info(0xFF00, '[UDMF]', `Succeeded in deleting data. size = ${data.length}`);
      
      for (let i = 0; i < data.length; i++) {
        let records = data[i].getRecords();
        
        for (let j = 0; j < records.length; j++) {
          let types = records[j].getTypes();
          
          // 根据业务需要从记录中获取样式数据
          if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
            let text = records[j].getEntry(
              uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
            ) as uniformDataStruct.PlainText;
            hilog.info(0xFF00, '[UDMF]', `${i + 1}.${text.textContent}`);
          }
          
          if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
            let html = records[j].getEntry(
              uniformTypeDescriptor.UniformDataType.HTML
            ) as uniformDataStruct.HTML;
            hilog.info(0xFF00, '[UDMF]', `${i + 1}.${html.htmlContent}`);
          }
        }
      }
    } else {
      hilog.error(0xFF00, '[UDMF]', 
        `Failed to delete data. code is ${err.code}, message is ${err.message}`);
    }
  });
} catch (e) {
  let error: BusinessError = e as BusinessError;
  hilog.error(0xFF00, '[UDMF]',
    `Delete data throws an exception. code is ${error.code}, message is ${error.message}`);
}
```

### 步骤7: 错误处理

**通用错误处理模式**:
```typescript
try {
  // UDMF API调用
  unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
    if (err === undefined) {
      // 成功处理逻辑
      hilog.info(0xFF00, '[UDMF]', 'Operation succeeded');
    } else {
      // 错误处理逻辑
      hilog.error(0xFF00, '[UDMF]', 
        `Operation failed. code: ${err.code}, message: ${err.message}`);
      
      // 根据错误码进行特定处理
      if (err.code === 401) {
        hilog.error(0xFF00, '[UDMF]', 'Parameter error. Check input parameters.');
      }
    }
  });
} catch (e) {
  let error: BusinessError = e as BusinessError;
  hilog.error(0xFF00, '[UDMF]',
    `Exception caught. code: ${error.code}, message: ${error.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | Parameter error. Possible causes: 1. Mandatory parameters are left unspecified; 2. Incorrect parameters types. | 检查必填参数是否填写,检查参数类型是否正确,检查数据对象是否符合标准化数据结构规范 |
| 15000001 | Internal error. Possible causes: 1. Invalid input parameter; 2. System internal exception. | 检查输入参数是否有效,检查系统状态,记录日志并重试 |
| 15000002 | Not supported. | 检查当前API版本是否支持该功能,检查设备类型是否支持 |

## 编译和修复问题

### 依赖声明
**重要**: `@kit.ArkData`、`@kit.PerformanceAnalysisKit`、`@kit.ImageKit`、`@kit.BasicServicesKit` 均为 HarmonyOS 系统 Kit,通过 `import { ... } from '@kit.xxx'` 直接引用即可,**无需在 `oh-package.json5` 的 dependencies 中声明**。系统 Kit 由 SDK 提供,在编译期自动解析。

### 权限与上下文说明
- **无需权限**: UDMF 公共数据通路(DATA_HUB)的 `insertData`/`queryData`/`updateData`/`deleteData` 操作**无需在 `module.json5` 的 `requestPermissions` 中声明任何权限**。
- **无需 Context**: UDMF 接口为模块级静态函数,调用时**无需传入 Ability/UIAbility 上下文**,与 `relationalStore.getRdbStore` 等需要 Context 的 API 不同。
- **调用位置**: 可在普通工具类(非 Ability)中直接调用,适合封装为独立 Manager 类。

### 环境要求
- HarmonyOS API version: 10及以上(本文 API 23 / HarmonyOS 6.1.1)
- 开发环境: DevEco Studio最新版本
- 运行环境: HarmonyOS设备或模拟器

### 常见编译问题

**问题1: 模块导入错误**
```
Error: Cannot find module '@kit.ArkData'
```
**解决方法**: 检查项目依赖配置,确保已正确配置HarmonyOS Kit依赖

**问题2: 数据类型错误**
```
Error: Type 'string' is not assignable to type 'UniformDataType'
```
**解决方法**: 使用uniformTypeDescriptor.UniformDataType枚举值,不要直接使用字符串

**问题3: PixelMap创建失败**
```
Error: Failed to create PixelMap
```
**解决方法**: 检查ArrayBuffer大小和InitializationOptions参数是否正确

**问题4: URI标识格式错误**
```
Error: Invalid key format
```
**解决方法**: 确保key格式为udmf://DataHub/bundleName/groupId,使用insertData返回的真实key值

**问题5: 对象字面量类型不匹配**
```
Error: Object literal can only be specified by known type annotation
```
**解决方法**: 将对象字面量赋值给带显式类型注解的变量,例如:
```typescript
// ✅ 正确: 显式类型注解
let plainText: uniformDataStruct.PlainText = {
  uniformDataType: 'general.plain-text',
  textContent: 'Hello world',
  abstract: 'This is abstract'
};
// ❌ 错误: 直接内联字面量传入函数可能触发类型推断失败
```

**问题6: getEntry 返回值类型需收窄**
```
Error: Type 'ValueType' is not assignable to type 'PlainText'
```
**解决方法**: `getEntry()` 返回 `ValueType` 联合类型,必须用 `as` 断言为目标类型:
```typescript
let text = records[j].getEntry(
  uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
) as uniformDataStruct.PlainText;
```

**问题7: PixelMap details 字段联合类型**
```
Error: Type 'number' is not assignable to type 'string'
```
**解决方法**: PixelMap 的 `details` 为 `Record<string, number | string | Uint8Array>`,声明变量时必须使用完整联合类型:
```typescript
let pixelMapDetails: Record<string, number | string | Uint8Array> = {
  'width': 200,    // number
  'height': 200,   // number
  'format': 'RGBA' // string
};
```

### ArkTS 严格模式注意事项
1. **对象字面量必须带类型注解**: 赋值给 `uniformDataStruct.xxx` 接口变量时,在变量声明处标注类型,避免内联字面量触发严格模式报错。
2. **类型断言收窄**: `getEntry()` 返回 `ValueType`,读取后必须 `as` 为具体结构(如 `PlainText`/`HTML`/`PixelMap`)。
3. **索引式循环**: 推荐使用 `for (let i = 0; i < arr.length; i++)` 索引循环,部分 `for...of` 场景在严格模式下可能触发类型问题。
4. **联合类型 Record**: `details` 字段含 `number | string | Uint8Array` 时,变量类型注解必须完整写出联合类型。
5. **回调参数命名**: callback 函数参数 `(err, key)` / `(err, data)` 中 `err` 判空使用 `err === undefined`(非 `!err`)。
6. **import 路径**: 统一使用 `@kit.ArkData` / `@kit.ImageKit` 等 Kit 路径,不要用旧版 `@ohos.data.unifiedDataChannel`。
7. **异常捕获**: `insertData`/`queryData` 等接口可能抛同步异常,需 `try { ... } catch (e) { let error = e as BusinessError; ... }` 包裹。

### Promise 封装模式(便于 UI 集成)
SUB_SKILL.md 示例使用 callback 异步回调。在实际 UI 页面中为便于 `async/await` 与顺序流程编排,可将 callback 封装为 Promise:
```typescript
insertData(): Promise<string> {
  return new Promise<string>((resolve) => {
    let options: unifiedDataChannel.Options = {
      intention: unifiedDataChannel.Intention.DATA_HUB
    };
    try {
      unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
        if (err === undefined) {
          resolve(`插入成功, key = ${key}`);
        } else {
          resolve(`插入失败 [${err.code}]: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      resolve(`插入异常 [${error.code}]: ${error.message}`);
    }
  });
}
```
这样在 UI 按钮事件中可 `await manager.insertData()`,并链式编排 插入→查询→更新→删除 完整流程。

### key 持久化模式
- `insertData` 成功回调返回的 `key`(格式 `udmf://DataHub/bundleName/groupId`)是数据的唯一标识符。
- **必须保存该 key** 用于后续 `updateData`(需 `{ key: this.dataKey }`)和定向查询。
- `deleteData` 以 `intention: DATA_HUB` 调用会清空通路内本应用全部数据,删除后应清空保存的 key。

## 常见问题与解决方法

### Q1: 插入数据后如何获取数据标识?
**原因**: insertData接口返回的key值是数据的唯一标识符
**解决方法**:
- 在insertData回调函数中保存返回的key值
- key值格式为udmf://DataHub/bundleName/groupId
- 该key值用于后续的updateData和deleteData操作

### Q2: 如何处理多种数据类型?
**原因**: UnifiedData对象可以包含多条不同类型的数据记录
**解决方法**:
- 使用addRecord方法添加多条数据记录
- 使用addEntry方法为同一记录添加多种表达样式
- 查询时使用getTypes获取数据类型集合,使用getEntry获取指定类型数据

### Q3: 查询返回空数据怎么办?
**原因**: 公共数据通路可能没有数据或数据已被清理
**解决方法**:
- 检查数据是否已成功插入
- 注意数据生命周期(超过一小时会被清理)
- 空数据不影响应用正常运行,正常处理空数组即可

### Q4: 如何确保数据安全?
**原因**: UDMF不建议传输个人敏感数据和隐私数据
**解决方法**:
- 仅用于传输应用间的过程数据
- 不传输个人敏感数据和隐私数据
- 不传输沙箱目录下有权限管控的文件
- 对重要数据进行加密处理

### Q5: 多线程调用会出错吗?
**原因**: UDMF标准化数据通路相关接口不推荐多线程调用
**解决方法**:
- 在单线程环境下调用UDMF接口
- 如需多线程访问,使用线程同步机制
- 避免并发调用同一UDMF接口

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "operation": "insert/query/update/delete",
  "dataKey": "udmf://DataHub/com.example.app/groupId",
  "dataSize": "数据大小(字节)",
  "recordCount": "数据记录数量",
  "dataTypes": ["PLAIN_TEXT", "HTML", "OPENHARMONY_PIXEL_MAP"],
  "timestamp": "操作时间戳",
  "apiUsed": [
    "unifiedDataChannel.insertData",
    "unifiedDataChannel.queryData",
    "unifiedDataChannel.updateData",
    "unifiedDataChannel.deleteData",
    "unifiedDataChannel.UnifiedRecord",
    "unifiedDataChannel.UnifiedData"
  ]
}
```

## 编译验证
本技能文档中的代码示例已在以下环境通过编译验证:
- **验证环境**: HarmonyOS API 23 / HarmonyOS 6.1.1 / DevEco Studio
- **验证结果**: ArkTS 检查 0 错误,BUILD SUCCESSFUL,产物 `entry-default-unsigned.hap` 生成成功
- **验证项目**: `UdmfDataChannel`(bundleName: com.example.udmfdatachannel)
- **覆盖步骤**: 步骤 2(创建数据对象)→ 步骤 3(插入)→ 步骤 4(查询)→ 步骤 5(更新)→ 步骤 6(删除)→ 一键完整流程
- **验证结论**: 示例代码遵循 ArkTS 严格模式规范,可直接用于生产项目

## 参考文档

- [API开发指南](references/unified-data-channels.md)
- [标准化数据通路API参考](references/js-apis-data-unifieddatachannel.md)
- [标准化数据定义与描述API参考](references/js-apis-data-uniformtypedescriptor.md)
- [标准化数据结构API参考](references/js-apis-data-uniformdatastruct.md)
- [UTD预置列表](references/uniform-data-type-list.md)

## 完整示例代码

- [数据提供方完整示例](assets/data_provider_example.ets)
- [数据访问方完整示例](assets/data_consumer_example.ets)
- [多类型数据示例](assets/multi_type_data_example.ets)
