---
name: hmos-arkdata-data-persistence-by-rdb-store
description: 通过关系型数据库(RDB)实现应用数据持久化,支持增删改查、事务管理、全文检索等功能,基于SQLite引擎,单条数据不超过2MB,适用于存储复杂关系数据场景
---

# 通过关系型数据库实现数据持久化技能

## 功能描述

关系型数据库基于SQLite组件,适用于存储包含复杂关系数据的场景。提供完整的数据库管理机制,包括建库建表、数据增删改查、事务管理、全文检索、备份恢复等功能。支持谓词查询、结果集处理、数据库版本升降级等高级特性。

**核心能力**:
- 创建和管理关系型数据库(RdbStore)
- 数据的增删改查操作(CRUD)
- 事务管理(Transaction)
- 全文检索(FTS)
- 数据库备份与恢复
- 数据库版本升降级

**适用场景**:
- 存储复杂关系数据(如学生信息、雇员信息等)
- 需要事务支持的数据操作
- 大数据量查询(配合TaskPool使用)
- 文本检索场景

## 使用场景

### 触发词
- "关系型数据库"
- "RDB数据库"
- "SQLite数据库"
- "数据持久化"
- "数据库增删改查"
- "数据库事务"
- "全文检索"

### 能做
- 创建和管理SQLite数据库
- 执行数据库增删改查操作
- 使用事务保证数据操作原子性
- 实现全文检索功能
- 备份和恢复数据库
- 管理数据库版本升降级
- 执行自定义SQL语句

### 绝不做
- 不处理超过2MB的单条数据(插入成功但读取失败)
- 不直接处理数据库异常重建(需调用专门的重建技能)
- 不在主线程执行大数据量查询(>5000条)
- 不处理跨应用数据共享(需使用DataShare)

### 补充
- 大数据量查询必须在TaskPool中执行,单次查询不超过5000条
- 数据库文件会在应用卸载时自动清除
- 系统默认使用WAL模式和FULL落盘方式
- 数据库同一时间只能支持一个写操作
- 读取完ResultSet后必须及时调用close()释放内存

## 调用规范和规则

### 输入约束
- 数据库文件名:合法文件名,不含特殊字符
- 单条数据大小:最大2MB
- 单次查询数据量:不超过5000条
- 数据类型支持:number、string、二进制数据、boolean、bigint
- SQL语句长度:合理简洁,避免复杂嵌套

### 执行约束
- 大数据量查询耗时:必须使用TaskPool异步执行
- 写操作并发:同一时间只允许一个写操作
- 事务最大执行时间:根据具体业务场景合理设置
- ResultSet处理:查询完成后必须调用close()

### 内容约束
- 禁止在主线程执行大数据量查询
- 禁止使用危险SQL操作(如DROP TABLE未备份)
- 禁止忘记关闭ResultSet
- 禁止硬编码数据库密码(如需加密使用安全机制)

### 降级约束
- 数据库异常(14800011):调用数据库重建技能
- 大数据量查询超时:分批次查询或使用TaskPool
- 分词器不支持:降级使用NONE_TOKENIZER
- 网络或文件操作失败:记录日志并提示用户

## 调用流程和步骤

### 步骤1:创建数据库(RdbStore)

**前置校验**:
1. 检查数据库文件名是否合法
2. 检查分词器是否支持
3. 确定数据库安全级别
4. 准备数据库配置参数

**参数准备**:
```typescript
import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
let store: relationalStore.RdbStore | undefined = undefined;

// 检查分词器支持
let tokenType = relationalStore.Tokenizer.ICU_TOKENIZER;
let tokenTypeSupported = relationalStore.isTokenizerSupported(tokenType);
if (!tokenTypeSupported) {
  tokenType = relationalStore.Tokenizer.NONE_TOKENIZER;
  hilog.error(DOMAIN, 'rdbDataPersistence', 'ICU_TOKENIZER is not supported');
}

// 数据库配置
const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'RdbTest.db', // 数据库文件名
  securityLevel: relationalStore.SecurityLevel.S3, // 安全级别
  encrypt: false, // 是否加密
  customDir: 'customDir/subCustomDir', // 自定义路径(可选)
  isReadOnly: false, // 是否只读
  tokenizer: tokenType // 分词器
};
```

**创建数据库并建表**:
```typescript
// 建表SQL语句
const SQL_CREATE_TABLE = 
  'CREATE TABLE IF NOT EXISTS EMPLOYEE (ID INTEGER PRIMARY KEY AUTOINCREMENT, NAME TEXT NOT NULL, AGE INTEGER, SALARY REAL, CODES BLOB, IDENTITY UNLIMITED INT)';

try {
  store = await relationalStore.getRdbStore(context, STORE_CONFIG);
  hilog.info(DOMAIN, 'rdbDataPersistence', 'Succeeded in getting RdbStore');
  
  // 使用事务管理数据库版本升级
  if (store !== undefined) {
    let transaction = await store.createTransaction({});
    // execute 返回联合类型 ValueType,需做类型收窄
    const versionResult: relationalStore.ValueType = await transaction.execute('PRAGMA user_version');
    let storeVersion: number = typeof versionResult === 'number' ? versionResult : 0;
    
    // 版本升级逻辑
    if (storeVersion === 0) {
      await transaction.execute(SQL_CREATE_TABLE);
      await transaction.execute('PRAGMA user_version = 1');
      storeVersion = 1;
    }
    
    await transaction.commit();
  }
} catch (e) {
  const err = e as BusinessError;
  hilog.error(DOMAIN, 'rdbDataPersistence', 
    `Failed to get RdbStore. Code:${err.code}, message:${err.message}`);
}
```

> **ArkTS 严格模式提示**: `transaction.execute()` 返回 `Promise<ValueType>`(联合类型 `number | string | boolean | Uint8Array | null`)。对 `PRAGMA user_version` 的返回值,需用 `typeof` 进行类型收窄后再赋值给 `number` 变量,避免严格模式类型错误。

### 步骤2:插入数据

**示例代码**:
```typescript
// 准备数据
const valueBucket: relationalStore.ValuesBucket = {
  NAME: 'Lisa',
  AGE: 18,
  SALARY: 100.5,
  CODES: new Uint8Array([1, 2, 3, 4, 5]),
  IDENTITY: BigInt('15822401018187971961171')
};

if (store !== undefined) {
  try {
    const rowId = await store.insert('EMPLOYEE', valueBucket);
    hilog.info(DOMAIN, 'rdbDataPersistence', 
      `Succeeded in inserting data. rowId:${rowId}`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', 
      `Failed to insert data. Code:${err.code}, message:${err.message}`);
  }
}
```

### 步骤3:查询数据

**示例代码**(推荐 Promise 风格,配合 async/await 使用):
```typescript
let predicates = new relationalStore.RdbPredicates('EMPLOYEE');
predicates.equalTo('NAME', 'Rose');

if (store !== undefined) {
  try {
    const resultSet = await store.query(predicates, ['ID', 'NAME', 'AGE', 'SALARY', 'CODES', 'IDENTITY']);
    while (resultSet.goToNextRow()) {
      const id = resultSet.getLong(resultSet.getColumnIndex('ID'));
      const name = resultSet.getString(resultSet.getColumnIndex('NAME'));
      const age = resultSet.getLong(resultSet.getColumnIndex('AGE'));
      const salary = resultSet.getDouble(resultSet.getColumnIndex('SALARY'));
      hilog.info(DOMAIN, 'rdbDataPersistence', `id=${id}, name=${name}, age=${age}, salary=${salary}`);
    }
    // 查询完成后必须关闭结果集,防止内存泄漏
    resultSet.close();
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to query. Code:${err.code}, message:${err.message}`);
  }
}
```

> **ArkTS 严格模式提示**: 使用 `getLong`/`getString`/`getDouble` 等类型明确的 getter,而非统一使用 `getValue`(返回联合类型 `ValueType`),可避免严格模式下的类型断言问题。

### 步骤4:修改和删除数据

**修改数据**:
```typescript
const valueBucket2: relationalStore.ValuesBucket = {
  NAME: 'Rose',
  AGE: 22,
  SALARY: 200.5
};

let predicates1 = new relationalStore.RdbPredicates('EMPLOYEE');
predicates1.equalTo('NAME', 'Lisa');

if (store !== undefined) {
  try {
    const rows: number = await store.update(valueBucket2, predicates1);
    hilog.info(DOMAIN, 'rdbDataPersistence', `Succeeded in updating. row count: ${rows}`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to update. Code:${err.code}, message:${err.message}`);
  }
}
```

**删除数据**:
```typescript
let predicates2 = new relationalStore.RdbPredicates('EMPLOYEE');
predicates2.equalTo('NAME', 'Lisa');

if (store !== undefined) {
  try {
    const rows: number = await store.delete(predicates2);
    hilog.info(DOMAIN, 'rdbDataPersistence', `Delete rows: ${rows}`);
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to delete. Code:${err.code}, message:${err.message}`);
  }
}
```

### 步骤5:使用事务

**示例代码**:
```typescript
if (store !== undefined) {
  try {
    const transaction = await store.createTransaction({});
    try {
      // 插入数据
      const rowId = await transaction.insert('EMPLOYEE', 
        { NAME: 'Lisa', AGE: 18, SALARY: 100.5 } as relationalStore.ValuesBucket,
        relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
      );
      
      // 更新数据
      const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
      predicates.equalTo('NAME', 'Lisa');
      const rows = await transaction.update(
        { NAME: 'Rose', AGE: 22 } as relationalStore.ValuesBucket, predicates
      );
      
      // 删除数据
      await transaction.execute('DELETE FROM EMPLOYEE WHERE age = ?', [21]);
      
      // 提交事务
      await transaction.commit();
      hilog.info(DOMAIN, 'rdbDataPersistence', 'Transaction commit success');
    } catch (error) {
      // 回滚事务
      await transaction.rollback();
      hilog.error(DOMAIN, 'rdbDataPersistence', 'Transaction failed');
    }
  } catch (error) {
    hilog.error(DOMAIN, 'rdbDataPersistence', 'createTransaction failed');
  }
}
```

> **ArkTS 严格模式提示**: 向 `transaction.insert` / `transaction.update` 传入对象字面量时,需使用 `as relationalStore.ValuesBucket` 进行类型断言,否则严格模式下可能报类型不匹配错误。

### 步骤6:全文检索

**创建全文检索表**:
```typescript
if (store !== undefined && tokenTypeSupported) {
  const SQL_CREATE_FTS_TABLE = 
    'CREATE VIRTUAL TABLE IF NOT EXISTS example USING fts4(name, content, tokenize=icu zh_CN)';
  await store.execute(SQL_CREATE_FTS_TABLE);
  // 插入数据时建议显式指定列名,避免列顺序不匹配
  await store.execute('INSERT INTO example(name, content) VALUES(?, ?)', ['测试', '测试内容']);
}
```

**执行全文检索**:
```typescript
if (store !== undefined) {
  try {
    const resultSet = await store.querySql(
      'SELECT name FROM example WHERE example MATCH ?', ['测试']
    );
    while (resultSet.goToNextRow()) {
      const name = resultSet.getValue(resultSet.getColumnIndex('name'));
      hilog.info(DOMAIN, 'rdbDataPersistence', `name=${name}`);
    }
    resultSet.close();
  } catch (error) {
    hilog.error(DOMAIN, 'rdbDataPersistence', 'Query failed');
  }
}
```

### 步骤7:数据库备份

**示例代码**:
```typescript
if (store !== undefined) {
  try {
    await store.backup('Backup.db');
    hilog.info(DOMAIN, 'rdbDataPersistence', 'Succeeded in backing up');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to backup. Code:${err.code}, message:${err.message}`);
  }
}
```

### 步骤8:数据库恢复

**示例代码**:
```typescript
if (store !== undefined) {
  try {
    await store.restore('Backup.db');
    hilog.info(DOMAIN, 'rdbDataPersistence', 'Succeeded in restoring');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to restore. Code:${err.code}, message:${err.message}`);
  }
}
```

### 步骤9:删除数据库

**示例代码**:
```typescript
try {
  await relationalStore.deleteRdbStore(context, 'RdbTest.db');
  hilog.info(DOMAIN, 'rdbDataPersistence', 'Succeeded in deleting RdbStore');
} catch (error) {
  const err = error as BusinessError;
  hilog.error(DOMAIN, 'rdbDataPersistence', `Failed to delete. Code:${err.code}, message:${err.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 14800011 | 数据库异常,需要重建 | 调用数据库异常重建技能处理 |
| 801 | 以只读方式打开数据库后尝试写操作 | 将isReadOnly设置为false |
| 14800000 | 数据库内部错误 | 检查SQL语句和数据库状态 |
| 14800001 | 数据库文件损坏 | 使用备份恢复数据库 |
| 通用错误码 | 其他错误 | 参考通用错误码 |

更多错误码请参考:
- [关系型数据库错误码](references/errorcode-data-rdb.md)

## 编译和修复问题

### 依赖声明

`@kit.ArkData`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit`、`@kit.AbilityKit` 均为系统 Kit,通过 `import` 直接引入即可,**无需**在 `oh-package.json5` 的 `dependencies` 中声明。项目模板默认的 `oh-package.json5` 如下:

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

**问题1:导入模块失败**
```
Cannot find module '@kit.ArkData'
```
**解决方法**: 确保在oh-package.json5中添加正确的依赖声明

**问题2:BigInt类型不支持**
```
Type 'BigInt' is not supported
```
**解决方法**: 使用UNLIMITED INT类型定义BigInt字段

**问题3:ResultSet未关闭**
```
Memory leak detected
```
**解决方法**: 在查询完成后必须调用resultSet.close()

**问题4:getContext 已废弃(API 24+)**
```
'getContext' has been deprecated.
```
**解决方法**: 在 UI 组件中获取 Context 改用 `this.getUIContext().getHostContext() as common.Context`,而非 `getContext(this)`

**问题5:对象字面量类型不匹配(严格模式)**
```
Object literal must correspond to a known type
```
**解决方法**: 向 `insert`/`update`/`transaction.insert` 传入对象字面量时,使用 `as relationalStore.ValuesBucket` 进行类型断言

**问题6:execute 返回值类型错误(严格模式)**
```
Type 'ValueType' is not assignable to type 'number'
```
**解决方法**: `transaction.execute()` 返回 `Promise<ValueType>`(联合类型),赋值给 `number` 变量前需用 `typeof` 收窄类型

## ArkTS 严格模式注意事项

在 HarmonyOS API 24(6.1.1)及以上版本的严格模式(strictMode)下,需注意以下规范:

1. **禁止使用 `any` 类型**: 所有变量和参数必须有明确类型
2. **对象字面量需类型断言**: 传入 `ValuesBucket`、`StoreConfig` 等接口的对象字面量,建议声明为对应类型变量或使用 `as` 断言
3. **联合类型需收窄**: `execute()` 返回 `ValueType`、`getValue()` 返回 `ValueType`,赋值给具体类型变量前需用 `typeof` 或 `as` 收窄
4. **Context 获取**: UI 组件中 `getContext(this)` 已废弃,改用 `this.getUIContext().getHostContext() as common.Context`
5. **Promise 优先**: 推荐使用 Promise(async/await)风格而非回调函数风格,代码更简洁且类型推断更准确
6. **ResultSet getter 选择**: 优先使用 `getLong`/`getString`/`getDouble` 等类型明确的 getter,减少 `getValue`(返回联合类型)的使用

## 编译验证

本技能示例代码已在以下环境验证通过:

| 验证项 | 结果 |
|--------|------|
| HarmonyOS API 版本 | 6.1.1(API 24) |
| DevEco Studio | 6.1.1 |
| ArkTS 严格模式(strictMode) | 通过,0 error 0 warning |
| 构建产物 | entry-default-unsigned.hap 生成成功 |
| 验证覆盖步骤 | 创建数据库/插入/查询/更新/删除/事务/全文检索/备份/恢复/删除数据库 |

> 验证项目路径中的 `RdbDataManager.ets` 封装了全部 10 个步骤的完整实现,`Index.ets` 提供 UI 按钮触发各步骤并展示操作日志。

## 常见问题与解决方法

### Q1:大数据量查询导致应用卡死
**原因**: 在主线程执行大数据量查询操作
**解决方法**:
- 使用TaskPool异步执行查询
- 单次查询不超过5000条
- 合理分批次查询

### Q2:插入数据成功但读取失败
**原因**: 单条数据超过2MB
**解决方法**:
- 确保单条数据不超过2MB
- 对于大数据考虑分片存储或使用文件系统

### Q3:数据库异常错误(14800011)
**原因**: 数据库文件损坏或内部错误
**解决方法**:
- 调用数据库异常重建技能
- 参考[数据库备份与恢复](references/data-backup-and-restore.md)
- 使用备份数据恢复

### Q4:全文检索不支持中文分词
**原因**: 平台不支持ICU分词器
**解决方法**:
- 使用isTokenizerSupported检查分词器支持
- 降级使用NONE_TOKENIZER(仅支持英文)
- 避免使用中文全文检索功能

### Q5:ResultSet内存泄漏
**原因**: 查询完成后未关闭ResultSet
**解决方法**:
- 在查询处理完成后立即调用resultSet.close()
- 使用try-finally确保ResultSet一定被关闭

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "databaseName": "RdbTest.db",
  "tableCreated": "EMPLOYEE",
  "rowsInserted": 1,
  "rowsUpdated": 1,
  "rowsDeleted": 0,
  "backupCreated": "Backup.db",
  "apiUsed": [
    "relationalStore.getRdbStore",
    "relationalStore.createTransaction",
    "store.insert",
    "store.query",
    "store.update",
    "store.delete",
    "store.backup",
    "store.restore",
    "relationalStore.deleteRdbStore"
  ]
}
```

## 参考文档
- [关系型数据库API参考](references/arkts-apis-data-relationalstore.md)
- [RdbStore API](references/arkts-apis-data-relationalstore-rdbstore.md)
- [RdbPredicates API](references/arkts-apis-data-relationalstore-rdbpredicates.md)
- [ResultSet API](references/arkts-apis-data-relationalstore-resultset.md)
- [Transaction API](references/arkts-apis-data-relationalstore-transaction.md)
- [数据库备份与恢复](references/data-backup-and-restore.md)
- [关系型数据库错误码](references/errorcode-data-rdb.md)

## 完整示例代码

- [ArkTS完整示例](assets/rdb-data-persistence-example.ets)
- [数据库配置示例](assets/store-config-example.json)
