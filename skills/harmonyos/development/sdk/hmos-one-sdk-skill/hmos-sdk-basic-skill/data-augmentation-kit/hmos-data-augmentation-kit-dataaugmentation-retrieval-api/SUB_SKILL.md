---
name: hmos-data-augmentation-kit-dataaugmentation-retrieval-api
description: 实现智慧化数据检索，支持倒排检索和向量检索的多路召回与重排，查询词最大512字符，适用于文件搜索、语义检索、跨模态检索场景
---

# 智慧化数据检索技能

## 功能描述

本技能提供HarmonyOS Data Augmentation Kit的智慧化数据检索能力，通过多路召回和重排两个阶段实现高效的数据检索。支持倒排检索召回（关键词检索）和向量检索召回（语义检索），以及跨模态检索（文搜图）。

**核心能力**：
- **倒排检索召回**：基于SQLite FTS5倒排引擎，提供bm25算子、精确命中算子、乱序窗口命中算子三种倒排策略
- **向量检索召回**：将用户查询转化为向量，通过向量相似度检索实现语义相近内容的召回
- **重排算法**：支持RRF（Reciprocal Rank Fusion）算法和分数融合排序算法，对多路召回结果进行二次筛选和排序
- **相关性分档**：基于召回特征值对结果进行高中低档位划分，方便业务进行进一步筛选

**技术特点**：
- 多路召回能力，支持倒排和向量两路召回
- 灵活的条件过滤，支持多种过滤算子
- 三种倒排优化算子，保障召回准确性
- 支持检索解释功能，提供未召回文档的详细信息

## 使用场景

### 触发词
- "关键词检索" - 基于关键词的倒排检索
- "语义检索" - 基于语义相似度的向量检索
- "文搜图" - 文本查询图片的跨模态检索
- "文件搜索" - 搜索文档、文件内容
- "数据检索" - 通用的数据检索场景
- "智慧检索" - 智能化的多路召回检索
- "倒排检索" - 使用倒排索引进行检索
- "向量检索" - 使用向量数据库进行检索
- "多路召回" - 同时使用倒排和向量召回
- "检索重排" - 对召回结果进行重排序

### 能做
- 实现基于关键词的倒排检索召回
- 实现基于语义相似度的向量检索召回
- 实现跨模态检索（文搜图）
- 对多路召回结果进行重排和分档
- 提供检索结果的详细评分和特征信息
- 支持多种过滤条件（等于、不等于、范围、LIKE等）
- 提供检索解释功能，分析未召回的文档
- 支持自定义召回策略和权重配置

### 绝不做
- 不创建向量数据库或倒排数据库（需要用户预先准备）
- 不生成嵌入向量（需要用户预先准备向量数据）
- 不处理超过512字符的查询词
- 不执行数据库的初始化和数据插入操作
- 不提供数据库管理功能（创建表、删除表等）
- 不处理非ArkTS语言的检索场景
- 不处理超出HarmonyOS 6.0.0(20)版本范围的场景

### 补充
- **前提条件**：用户需要预先初始化倒排数据库和向量数据库，并插入数据
- **版本要求**：需要HarmonyOS 6.0.0(20)及以上版本
- **系统能力**：需要SystemCapability.DataAugmentation.Retrieval系统能力
- **数据库准备**：需要使用relationalStore创建向量数据库和倒排数据库
- **向量准备**：需要使用嵌入模型生成向量数据
- **分词器配置**：倒排数据库需要配置custom tokenizer

## 调用规范和规则

### 输入约束
- **查询词长度**：最大512字符，超出将无法处理
- **数据库要求**：必须提供已初始化的向量数据库和倒排数据库
- **表名要求**：ftsTableName、fromClause必须为已存在的表名，不能为空字符串
- **主键要求**：primaryKey字段必须存在，所有召回操作的主键字段数量必须相等
- **向量要求**：向量字段必须是FLOATVECTOR类型，向量维度需要匹配
- **权重要求**：所有权重值必须为非负数
- **阈值要求**：similarityThreshold取值范围[0, VectorRerankParameter.thresholds最小值]
- **档位阈值**：thresholds取值范围[0, 1]，最多3个值

### 执行约束
- **最大召回数**：deepSize默认500，必须为正整数
- **最大返回数**：resultCount默认500，必须为正整数
- **数据库安全级别**：建议使用relationalStore.SecurityLevel.S3
- **上下文要求**：必须提供有效的应用Context
- **异步回调**：所有API使用Promise异步回调，需要正确处理异步流程
- **并发限制**：避免同时执行大量检索请求，防止数据库忙碌

### 内容约束
- 禁止生成数据库初始化代码（需要用户自行准备）
- 禁止生成向量嵌入代码（需要用户自行准备向量数据）
- 禁止使用不存在的表名或字段名
- 禁止使用空字符串作为表名、字段名、召回名称
- 禁止使用负数作为权重值
- 禁止使用超出范围的阈值值
- 禁止跳过前置校验直接调用检索API

### 降级约束
- **数据库不存在**：提示用户需要预先初始化数据库，提供初始化示例代码片段
- **向量数据缺失**：提示用户需要预先插入向量数据，提供数据插入示例
- **查询词过长**：提示用户查询词超出512字符限制，建议拆分查询
- **检索失败**：根据错误码提供具体解决方法，参考错误码说明章节
- **召回结果为空**：检查召回条件配置，建议调整阈值或权重
- **向量阈值不匹配**：提示调整VectorQuery.similarityThreshold或VectorRerankParameter.thresholds
- **权限不足**：提示检查数据库访问权限和系统能力配置

## 调用流程和步骤

### 步骤1：准备阶段 - 数据库初始化（用户自行完成）

**前置校验**：
1. 检查是否已创建向量数据库和倒排数据库
2. 检查数据库是否已插入数据
3. 检查应用Context是否有效
4. 检查系统能力SystemCapability.DataAugmentation.Retrieval是否可用

**数据库初始化示例**（仅供参考，用户需要自行完成）：
```typescript
import { relationalStore } from '@kit.ArkData';

let rdbStoreVector: relationalStore.RdbStore;
let rdbStoreInvIdx: relationalStore.RdbStore;

// 向量数据库配置
let storeConfigVector: relationalStore.StoreConfig = {
  name: "vector_test.db",
  securityLevel: relationalStore.SecurityLevel.S3,
  vector: true,
};

// 倒排数据库配置
let storeConfigInvIdx: relationalStore.StoreConfig = {
  name: "files_test.db",
  securityLevel: relationalStore.SecurityLevel.S3,
  tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
};

// 初始化数据库（用户需要自行完成）
async function initDatabase(context: Context) {
  rdbStoreVector = await relationalStore.getRdbStore(context, storeConfigVector);
  rdbStoreInvIdx = await relationalStore.getRdbStore(context, storeConfigInvIdx);
  
  // 创建向量表
  let createVectorTable = 'CREATE TABLE IF NOT EXISTS vector (fileid TEXT PRIMARY KEY, filename_text TEXT, filename FLOATVECTOR(128), keywords FLOATVECTOR(128))';
  await rdbStoreVector.execute(createVectorTable);
  
  // 创建倒排表
  let createFtsTable = 'CREATE VIRTUAL TABLE IF NOT EXISTS files USING fts5(fileid, filename, keywords, tokenize = "customtokenizer")';
  await rdbStoreInvIdx.execute(createFtsTable);
}
```

### 步骤2：创建检索器

**功能描述**：配置数据库连接信息，创建检索器对象

**示例代码**：
```typescript
import { retrieval } from '@kit.DataAugmentationKit';
import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

async function createRetriever(context: Context): Promise<retrieval.Retriever | undefined> {
  // 配置向量数据库连接信息
  let vectorDBConfig: retrieval.DbConfig = {
    name: "vector_test.db",
    securityLevel: relationalStore.SecurityLevel.S3
  };
  
  // 配置倒排数据库连接信息
  let invidxDBConfig: retrieval.DbConfig = {
    name: "files_test.db",
    securityLevel: relationalStore.SecurityLevel.S3
  };
  
  // 配置向量召回回路
  let channelConfigVector: retrieval.ChannelConfig = {
    channelType: retrieval.ChannelType.VECTOR_DATABASE,
    context: context,
    dbConfig: vectorDBConfig
  };
  
  // 配置倒排召回回路
  let channelConfigInvIdx: retrieval.ChannelConfig = {
    channelType: retrieval.ChannelType.INVERTED_INDEX_DATABASE,
    context: context,
    dbConfig: invidxDBConfig
  };
  
  // 封装检索配置
  let retrievalConfig: retrieval.RetrievalConfig = {
    channelConfigs: [channelConfigInvIdx, channelConfigVector]
  };
  
  let globalRetriever: retrieval.Retriever | undefined;
  
  // 获取检索器
  await retrieval.getRetriever(retrievalConfig)
    .then((retriever: retrieval.Retriever) => {
      globalRetriever = retriever;
      console.info("Retriever created successfully");
    })
    .catch((err: BusinessError) => {
      globalRetriever = undefined;
      console.error("Failed to create Retriever, error code: " + err.code);
    });
  
  return globalRetriever;
}
```

### 步骤3：配置召回条件

**功能描述**：配置倒排召回条件和向量召回条件，包括召回策略、权重、过滤条件等

**示例代码 - 倒排召回条件**：
```typescript
// 配置字段权重（Record 类型必须用「空对象+索引赋值」，不能用对象字面量）
let fieldWeight: Record<string, number> = {};
fieldWeight['filename'] = 4.0;

let fieldSlops: Record<string, number> = {};
fieldSlops['filename'] = 5;

// 配置bm25算子
let bm25Strategy: retrieval.Bm25Strategy = {
  bm25Weight: 1.5,
  columnWeight: fieldWeight
};

// 配置精确命中算子
let exactStrategy: retrieval.ExactMatchingStrategy = {
  exactMatchingWeight: 1.2,
  columnWeight: fieldWeight
};

// 配置乱序窗口命中算子
let outOfOrderStrategy: retrieval.ProximityStrategy = {
  proximityWeight: 1.0,
  columnWeight: fieldWeight,
  columnSlops: fieldSlops
};

// 封装倒排策略数组
let invertedIndexStrategies: Array<retrieval.InvertedIndexStrategy> = [
  bm25Strategy, 
  exactStrategy, 
  outOfOrderStrategy
];

// 配置过滤条件
let filters: Array<retrieval.FilterInfo> = [
  {
    columns: ["filename"],
    operator: retrieval.Operator.OP_NE,
    filterValue: "'大模型时代'"
  }
];

// 定义倒排召回条件
let recallConditionInvIdx: retrieval.InvertedIndexRecallCondition = {
  ftsTableName: "files",
  primaryKey: ["fileid"],
  fromClause: "files",
  responseColumns: ["fileid", "filename", "keywords"],
  deepSize: 2,
  invertedIndexStrategies: invertedIndexStrategies,
  recallName: "invIdxRecall"
};
```

**示例代码 - 向量召回条件**：
```typescript
// 准备查询向量（用户需要预先准备或使用嵌入模型生成）
let floatArray = new Float32Array([0.006954, -0.079041, 0.046173, ...]); // 实际向量数据

// 配置向量查询
let vectorQuery: retrieval.VectorQuery = {
  column: "keywords",
  value: floatArray,
  similarityThreshold: 0.35
};

// 定义向量召回条件
let recallConditionVector: retrieval.VectorRecallCondition = {
  vectorQuery: vectorQuery,
  fromClause: "vector",
  primaryKey: ["fileid"],
  responseColumns: ["filename_text", "filename"],
  recallName: "vectorRecall",
  deepSize: 2
};
```

### 步骤4：配置重排参数

**功能描述**：配置重排算法和每路召回的权重

**示例代码 - RRF重排**：
```typescript
// 配置向量召回权重（Record 类型必须用「空对象+索引赋值」）
let vectorWeights: Record<string, number> = {};
vectorWeights['vectorRecall'] = 0.5;

// 配置倒排召回权重
let invidxWeights: Record<string, number> = {};
invidxWeights['invIdxRecall'] = 0.5;

// 配置向量重排参数
let vectorRerankParameter: retrieval.VectorRerankParameter = {
  vectorWeights: vectorWeights,
  thresholds: [0.55, 0.45] // 高档和中档阈值
};

// 配置倒排重排参数
let invidxRerankParameter: retrieval.InvertedIndexRerankParameter = {
  invertedIndexWeights: invidxWeights
};

// 封装重排参数（枚举键 Record 必须用 as 断言初始化空对象，再索引赋值）
let parameters: Record<retrieval.ChannelType, retrieval.RerankParameter> =
  {} as Record<retrieval.ChannelType, retrieval.RerankParameter>;
parameters[retrieval.ChannelType.VECTOR_DATABASE] = vectorRerankParameter;
parameters[retrieval.ChannelType.INVERTED_INDEX_DATABASE] = invidxRerankParameter;

// 配置重排方法
let rerankMethod: retrieval.RerankMethod = {
  rerankType: retrieval.RerankType.RRF, // 使用RRF算法
  parameters: parameters,
  isSoftmaxNormalized: true
};
```

### 步骤5：执行检索

**功能描述**：使用检索器执行检索操作，获取检索结果

**示例代码**：
```typescript
async function performRetrieval(
  retriever: retrieval.Retriever, 
  query: string
): Promise<retrieval.RdbRecords | undefined> {
  // 配置检索解释（可选）
  let groundTruthIds: Array<string> = ['1', '2', '3'];
  let explain: retrieval.ExplanationConfig = {
    groundTruths: groundTruthIds
  };
  
  // 封装检索条件
  let retrievalCondition: retrieval.RetrievalCondition = {
    rerankMethod: rerankMethod,
    recallConditions: [recallConditionInvIdx, recallConditionVector],
    resultCount: 2,
    explanation: explain
  };
  
  let rdbRecords: retrieval.RdbRecords | undefined;
  
  // 执行检索
  await retriever.retrieveRdb(query, retrievalCondition)
    .then((rdbdata: retrieval.RdbRecords) => {
      rdbRecords = rdbdata;
      console.info("Retrieval successful");
      
      // 输出检索结果（ArkTS 严格模式：所有变量需显式类型，避免 Object.keys 隐式 any）
      for (let i = 0; i < rdbdata.records.length; i++) {
        const record: retrieval.ItemInfo = rdbdata.records[i];
        console.info(`Result ${i}:`);
        console.info(`  PrimaryKey: ${record.primaryKey}`);
        console.info(`  Score: ${record.score}`);
        console.info(`  SimilarityLevel: ${record.similarityLevel}`);
        
        // 输出召回字段 — Record<string, ValueType> 用索引读取（安全）
        const columns: Record<string, relationalStore.ValueType> = record.columns;
        const filename: string = String(columns['filename']);
        console.info(`  Column filename: ${filename}`);
        
        // 输出每路召回得分 — 用枚举索引访问 Record<ChannelType, ...>
        const recallScores: Record<retrieval.ChannelType, Record<string, retrieval.RecallScore>> =
          record.recallScores;
        const vecScores: Record<string, retrieval.RecallScore> =
          recallScores[retrieval.ChannelType.VECTOR_DATABASE];
        const vecScore: retrieval.RecallScore | undefined = vecScores['vectorRecall'];
        if (vecScore) {
          console.info(`  RecallScore VECTOR/vectorRecall: ${vecScore.score}`);
        }
      }
      
      // 输出未召回的文档（如果配置了explanation）
      if (rdbdata.missedGroundTruths && rdbdata.missedGroundTruths.length > 0) {
        console.info("Missed GroundTruths:");
        for (let i = 0; i < rdbdata.missedGroundTruths.length; i++) {
          console.info(`  PrimaryKey: ${rdbdata.missedGroundTruths[i].primaryKey}`);
          console.info(`  Score: ${rdbdata.missedGroundTruths[i].score}`);
        }
      }
    })
    .catch((err: BusinessError) => {
      console.error("Retrieval failed, error code: " + err.code);
    });
  
  return rdbRecords;
}
```

### 步骤6：错误处理

**功能描述**：处理检索过程中可能出现的错误

**示例代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

async function retrievalWithErrorHandling(
  retriever: retrieval.Retriever,
  query: string
): Promise<void> {
  try {
    // 检查查询词长度
    if (query.length > 512) {
      console.error("Query string exceeds 512 characters limit");
      return;
    }
    
    // 检查检索器是否有效
    if (!retriever) {
      console.error("Retriever is undefined, please create retriever first");
      return;
    }
    
    // 执行检索
    const result = await performRetrieval(retriever, query);
    
    if (!result || result.records.length === 0) {
      console.warn("No results found, consider adjusting retrieval conditions");
    }
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    
    // 根据错误码处理
    switch (err.code) {
      case 1021200001:
        console.error("Database is corrupted, please reinitialize database");
        break;
      case 1021200002:
        console.error("Database is closed, please reopen database");
        break;
      case 1021200003:
        console.error("Database is busy, please retry later");
        break;
      case 1021200004:
        console.error("Database out of memory, please optimize database size");
        break;
      case 1021201000:
        console.error("Recall phase error, check recall conditions configuration");
        break;
      case 1021201001:
        console.error("Re-ranking phase error, check rerank parameters");
        break;
      case 1021201002:
        console.error("Parameter value out of range, check thresholds and weights");
        break;
      case 1021201003:
        console.error("Invalid primary keys, check primaryKey configuration");
        break;
      case 1021201005:
        console.error("Empty string fields, check field names in conditions");
        break;
      case 1021201006:
        console.error("Invalid filter input, check filter conditions");
        break;
      case 1021201007:
        console.error("Invalid recall names in RecallCondition");
        break;
      case 1021201008:
        console.error("Vector similarity threshold exceeds rerank threshold");
        break;
      case 1021201009:
        console.error("RerankMethod parameters don't match channel type");
        break;
      case 1021201010:
        console.error("Empty parameter value detected");
        break;
      case 1021200012:
        console.error("Unable to generate embeddings");
        break;
      default:
        console.error("Unknown error: " + err.code + ", message: " + err.message);
    }
  }
}
```

### 步骤7：降级处理

**功能描述**：当检索失败或无结果时，提供降级方案

**示例代码**：
```typescript
async function retrievalWithFallback(
  retriever: retrieval.Retriever | undefined,
  query: string,
  context: Context
): Promise<retrieval.RdbRecords | undefined> {
  try {
    // 检查检索器是否存在
    if (!retriever) {
      console.warn("Retriever not available, creating new retriever...");
      retriever = await createRetriever(context);
      
      if (!retriever) {
        console.error("Failed to create retriever, cannot perform retrieval");
        return undefined;
      }
    }
    
    // 尝试标准检索
    let result = await performRetrieval(retriever, query);
    
    if (!result || result.records.length === 0) {
      console.warn("No results with standard retrieval, trying fallback...");
      
      // 降级方案1：降低阈值
      let vectorQueryFallback: retrieval.VectorQuery = {
        column: "keywords",
        value: floatArray,
        similarityThreshold: 0.2 // 降低阈值
      };
      
      recallConditionVector.vectorQuery = vectorQueryFallback;
      result = await performRetrieval(retriever, query);
      
      if (!result || result.records.length === 0) {
        // 降级方案2：调整召回权重（Record 用索引赋值）
        let vectorWeightsFallback: Record<string, number> = {};
        vectorWeightsFallback['vectorRecall'] = 0.3;
        let invidxWeightsFallback: Record<string, number> = {};
        invidxWeightsFallback['invIdxRecall'] = 0.7;
        
        vectorRerankParameter.vectorWeights = vectorWeightsFallback;
        invidxRerankParameter.invertedIndexWeights = invidxWeightsFallback;
        
        result = await performRetrieval(retriever, query);
        
        if (!result || result.records.length === 0) {
          console.warn("All fallback strategies failed, no results available");
          return undefined;
        }
      }
    }
    
    return result;
  } catch (error) {
    console.error("Retrieval failed with error: " + (error as BusinessError).code);
    return undefined;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1021200001 | 数据库损坏 | 重新初始化数据库，检查数据库文件完整性 |
| 1021200002 | 数据库关闭 | 重新打开数据库连接，确保数据库处于可用状态 |
| 1021200003 | 数据库忙碌 | 等待一段时间后重试，避免并发访问数据库 |
| 1021200004 | 数据库内存不足 | 优化数据库大小，减少数据量或增加系统内存 |
| 1021200100 | SQLite通用错误 | 检查SQL语句语法，确保表名和字段名正确 |
| 1021200101 | SQLite访问权限拒绝 | 检查数据库文件权限，确保应用有访问权限 |
| 1021200102 | SQLite数据库文件锁定 | 关闭其他数据库连接，避免多个进程同时访问 |
| 1021200103 | SQLite磁盘I/O错误 | 检查磁盘空间和文件系统状态 |
| 1021200104 | SQLite WAL文件超出限制 | 清理WAL文件，优化数据库事务 |
| 1021200105 | SQLite无法打开数据库文件 | 检查数据库文件路径，确保文件存在 |
| 1021201000 | 召回阶段错误 | 检查recallConditions配置，确保表名、字段名正确 |
| 1021201001 | 重排阶段错误 | 检查rerankMethod参数配置，确保权重和阈值正确 |
| 1021201002 | 数值参数超出范围 | 检查thresholds、weights等数值参数，确保在有效范围内 |
| 1021201003 | 无效的主键 | 检查primaryKey配置，确保主键字段存在且数量相等 |
| 1021201004 | 重排算法不支持复合主键 | 使用简单主键，或切换到支持复合主键的重排算法 |
| 1021201005 | 存在空字符串字段 | 检查所有字段名，确保不为空字符串 |
| 1021201006 | 过滤器输入无效 | 检查filterInfo配置，确保operator和filterValue匹配 |
| 1021201007 | RecallCondition中存在无效召回名称 | 检查recallName配置，确保与重排参数中的名称匹配 |
| 1021201008 | 向量相似度阈值高于重排阈值 | 调整VectorQuery.similarityThreshold，使其小于VectorRerankParameter.thresholds最小值 |
| 1021201009 | RerankMethod参数不匹配channel类型 | 检查parameters配置，确保channelType与RerankParameter类型匹配 |
| 1021201010 | 存在不应为空的参数值 | 检查所有必填参数，确保不为空或undefined |
| 1021200012 | 无法生成嵌入向量 | 检查嵌入模型配置，确保嵌入模型可用，或手动提供向量数据 |

## 编译和修复问题

### 依赖声明

`@kit.DataAugmentationKit`、`@kit.ArkData`、`@kit.BasicServicesKit`、`@kit.AbilityKit` 等以 `@kit.` 为前缀的模块由 HarmonyOS SDK 提供，**不需要也不能**在 `oh-package.json5` 的 `dependencies` 中声明。这些 Kit 的类型声明位于：
- `OpenHarmony SDK`：`{DEVECO_SDK_HOME}/sdk/default/openharmony/ets/kits/@kit.*.d.ts`
- `HMS SDK`：`{DEVECO_SDK_HOME}/sdk/default/hms/ets/kits/@kit.*.d.ts`

其中 `@kit.DataAugmentationKit` 在 HMS SDK 中，其 Kit 配置映射文件为 `{DEVECO_SDK_HOME}/sdk/default/hms/ets/build-tools/ets-loader/kit_configs/@kit.DataAugmentationKit.json`，对应的 API 声明文件为 `{DEVECO_SDK_HOME}/sdk/default/hms/ets/api/@hms.data.retrieval.d.ts`。

`oh-package.json5` 只需保留 ArkTS 项目自身的依赖：
```json
{
  "modelVersion": "6.1.1",
  "dependencies": {
  },
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- **HarmonyOS版本**：6.0.0(20)及以上（实测使用 6.1.1(24)）
- **DevEco Studio**：6.1.1 或更高版本
- **API版本**：24（HarmonyOS 6.1.1）或更高
- **系统能力**：SystemCapability.DataAugmentation.Retrieval
- **ArkTS版本**：符合HarmonyOS ArkTS严格模式语法规范
- **编译命令**：`hvigorw --no-daemon assembleHap --mode module -p product=default`

### 工程路径长度限制

⚠️ **重要**：`hvigorw` 编译产生的缓存文件路径（如 `entry/build/default/cache/default/default@CompileArkTS/esmodule/debug/filesInfo.txt`）受 Windows 默认 260 字符路径长度限制。当工程位于深层嵌套目录时，缓存路径会达到 270+ 字符，导致编译报错：

```
ERROR: 10311009 ArkTS: ERROR
Error Message: Failed to execute es2abc.
00000000 Unknown Error
Error Message: 1 ERROR: Error Message: Failed to find file '...\filesInfo.txt' during input file resolution.
* Try the following:
  > Check whether the file path length is within OS limits.
```

**解决方案**（推荐顺序）：
1. **复制工程到短路径编译**：将工程源码复制到如 `D:\dak_demo` 的短路径下执行 `hvigorw`，编译成功后产物 HAP 文件可复制回原工程目录。这是最可靠的方案。
2. **启用 Windows 长路径**：以管理员身份执行 `New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name "LongPathsEnabled" -Value 1 -PropertyType DWORD -Force`（需重启）。
3. **创建工程时使用短路径**：先在短路径下用 `copy-template.mjs` 脚本创建工程，开发完成后再移动到目标目录。

> ⚠️ **junction / subst 无效**：Windows 目录联接（`mklink /J`）和虚拟盘符（`subst`）均无法被 `hvigorw` 正确识别，会报 `00303149 Configuration Error: Path not found. At file: <junction>\entry`。必须使用**真实短路径**。

### 创建工程

```powershell
# 1. 创建 junction 指向目标目录
$target = "XXproject"
$junction = "C:\xxx"
cmd /c mklink /J "$junction" "$target"

# 3. 编译时复制到短真实路径（不能用 junction/subst）
robocopy "<junction>\DataRetrievalDemo" "D:\xx" /E /XD build .hvigor
Set-Location "D:\xx"
hvigorw --no-daemon assembleHap --mode module -p product=default
```

### 常见编译问题

**问题1：Record 类型空对象字面量缺少必需键**
```
ERROR: 10505001 ArkTS Compiler Error
Error Message: Type '{}' is missing the following properties from type
'Record<ChannelType, RerankParameter>': 0, 1
```
**原因**：`Record<ChannelType, V>` 中 `ChannelType` 是有限枚举（值为 0、1），TypeScript/ArkTS 要求 Record 必须包含所有枚举键。`{}` 空字面量缺少键 0 和 1。
**解决方法**：用 `as` 类型断言初始化空对象，再通过索引赋值填充：
```typescript
const parameters: Record<retrieval.ChannelType, retrieval.RerankParameter> =
  {} as Record<retrieval.ChannelType, retrieval.RerankParameter>;
parameters[retrieval.ChannelType.VECTOR_DATABASE] = vectorRerankParameter;
parameters[retrieval.ChannelType.INVERTED_INDEX_DATABASE] = invidxRerankParameter;
```

**问题2：Record 类型对象字面量未匹配显式接口（arkts-no-untyped-obj-literals）**
```
ERROR: 10605038 ArkTS Compiler Error
Error Message: Object literal must correspond to some explicitly declared class or interface
(arkts-no-untyped-obj-literals)
```
**原因**：ArkTS 严格模式要求对象字面量必须对应一个已声明的 `class` 或 `interface`。`Record<string, number>`、`Record<ColumnName, number>` 等 **索引签名类型（mapped type）不被视为已声明接口**，因此 `let w: Record<string, number> = { "filename": 4.0 }` 会报错。
**解决方法**：对所有 `Record<K, V>` 类型的赋值，改用「空对象 + 索引赋值」模式：
```typescript
// ❌ 对象字面量赋值给 Record 类型会报错
let fieldWeight: Record<string, number> = { "filename": 4.0 };

// ✅ 空对象初始化 + 索引赋值
let fieldWeight: Record<string, number> = {};
fieldWeight['filename'] = 4.0;

// ✅ 同样适用于 RecallName 权重、columnSlops 等
let vectorWeights: Record<string, number> = {};
vectorWeights['vectorRecall'] = 0.5;

let invidxWeights: Record<string, number> = {};
invidxWeights['invIdxRecall'] = 0.5;
```

**问题3：throw 语句类型受限（arkts-limited-throw）**
```
ERROR: 10605087 ArkTS Compiler Error
Error Message: "throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
```
**原因**：`BusinessError` 是 `interface BusinessError<T = void> extends Error`，属于接口类型。ArkTS 严格模式只允许 `throw` 抛出 `Error` 类（含子类）的实例值，接口类型即便继承 `Error` 也不被认可。
**解决方法**：将 `throw err;` 改为显式转 `Error` 类型再抛出：
```typescript
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`failed: ${err.code} ${err.message}`);
  throw err as Error;   // ✅ 显式转 Error
}
```

**问题4：异步函数可能抛异常未处理（ArkTS 警告）**
```
WARN: ArkTS:WARN File: .../RetrievalManager.ets:92:11
 Function may throw exceptions. Special handling is required.
```
**原因**：调用 `rdbStore.execute()` 等「@throws」标注的异步函数时，若调用处没有 `try-catch` 包裹，ArkTS 会发出警告。
**解决方法**：在调用 `execute()`、`getRdbStore()`、`getRetriever()`、`retrieveRdb()` 等可抛异常的 API 处显式包裹 `try-catch`：
```typescript
private async insertVectorData(): Promise<void> {
  if (!this.rdbStoreVector) { return; }
  try {
    await this.rdbStoreVector.execute(sql1);
    await this.rdbStoreVector.execute(sql2);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`insertVectorData failed: ${err.code} ${err.message}`);
    throw err as Error;
  }
}
```

**问题5：自定义组件方法名与基类冲突**
```
ERROR: 10505001 ArkTS Compiler Error
Error Message: Property 'onRetrieve' in type 'RetrievalPage' is not assignable to the same
property in base type 'CustomComponent'.
```
**原因**：ArkUI `CustomComponent`/`CommonAttribute` 已定义 `onAttach`、`onDetach`、`onAppear`、`onDisAppear`、`onSizeChange`、`onAreaChange`、`onVisibleChange` 等生命周期/链式方法，自定义组件方法不能与之同名。
**解决方法**：在 `@Component struct` 中避免使用 `on*` 前缀命名业务方法，改用 `handle*`/`do*` 或具体业务名：
```typescript
// ❌ onRetrieve() { ... }  /  onInit() { ... }
// ✅
handlePerformRetrieval(): void { /* ... */ }
doRetrieve(): void { /* ... */ }
performRetrievalAction(): void { /* ... */ }
```

**问题6：promptAction.showToast 已废弃**
```
WARN: ArkTS:WARN ... 'showToast' has been deprecated.
```
**原因**：`@ohos.promptAction.showToast` 自 API 18 起废弃，推荐使用 `UIContext.PromptAction#showToast`。
**解决方法**：在自定义组件中使用 `getUIContext()` 获取上下文：
```typescript
// ❌ import { promptAction } from '@kit.ArkUI';
// ❌ promptAction.showToast({ message: '...' });

// ✅
this.getUIContext().getPromptAction().showToast({ message: message, duration: 2000 });
```

**问题7：数据库初始化失败**
```
Error: Failed to getRdbStore
```
**解决方法**：
- 检查Context是否有效（在自定义组件中通过 `this.getUIContext().getHostContext()` 获取）
- 检查 `StoreConfig` 的 `securityLevel`、`vector`、`tokenizer` 字段配置正确
- 向量数据库需设置 `vector: true`
- 倒排数据库需设置 `tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER`

**问题8：向量字段类型错误**
```
Error: Invalid vector column type
```
**解决方法**：
- 确保向量字段定义为 `FLOATVECTOR` 类型
- 检查向量维度是否匹配（建表维度与查询向量维度一致）
- 使用正确的SQL语句创建表：
```sql
CREATE TABLE vector (fileid TEXT PRIMARY KEY, filename FLOATVECTOR(128))
```

**问题9：倒排表创建失败**
```
Error: Failed to create FTS5 table
```
**解决方法**：
- 确保使用 `CREATE VIRTUAL TABLE` 语句
- 配置 custom tokenizer
- 使用正确的FTS5语法：
```sql
CREATE VIRTUAL TABLE files USING fts5(fileid, filename, tokenize = "customtokenizer")
```

**问题10：检索返回空结果**
```
Warning: No results found
```
**解决方法**：
- 检查数据库是否已插入数据
- 检查召回条件配置是否正确
- 降低 `similarityThreshold` 阈值
- 调整召回权重配置

## ArkTS 严格模式适配要点

本技能所有代码必须通过 ArkTS 严格模式编译。除上文已列出的典型问题外，以下规则需在编写时一并遵守：

| 规则 | 触发条件 | 修复方式 |
|------|---------|---------|
| `arkts-limited-throw` | `throw` 非 `Error` 类实例 | `throw value as Error;` 或 `throw new Error(msg);` |
| `arkts-no-untyped-obj-literals` | 对象字面量未匹配显式 `interface`/`class`（含 `Record<K,V>` 索引签名） | 用「空对象 + 索引赋值」；或为字面量声明 `interface` |
| Record 空对象缺少键 | `Record<有限枚举, V>` 用 `{}` 初始化缺少必需键 | `{} as Record<K, V>` 类型断言 + 索引赋值 |
| `arkts-strict-typing` | 任何隐式 `any` | 所有变量、参数、返回值显式标注类型 |
| `arkts-no-any` | 使用 `any` | 改用 `unknown` + 类型守卫，或具体业务类型 |
| `Function may throw` 警告 | 调用 `@throws` 标注函数无 `try-catch` | 在调用处显式包裹 `try-catch` |
| 自定义组件命名冲突 | `@Component struct` 内方法名以 `on` 开头且与基类同名 | 改用 `handle`/`do` 前缀或业务名 |

**Record 类型构造模式**：本技能涉及大量 `Record<K, V>` 类型（`columnWeight`、`columnSlops`、`vectorWeights`、`invertedIndexWeights`、`parameters`、`numberInspector`）。统一采用以下模式构造，避免对象字面量触发严格模式错误：

```typescript
// 1. 字符串键 Record（如 Record<ColumnName, number>、Record<RecallName, number>）
let fieldWeight: Record<string, number> = {};
fieldWeight['filename'] = 4.0;

// 2. 枚举键 Record（如 Record<ChannelType, RerankParameter>）— 需 as 断言
let parameters: Record<retrieval.ChannelType, retrieval.RerankParameter> =
  {} as Record<retrieval.ChannelType, retrieval.RerankParameter>;
parameters[retrieval.ChannelType.VECTOR_DATABASE] = vectorRerankParameter;
parameters[retrieval.ChannelType.INVERTED_INDEX_DATABASE] = invidxRerankParameter;
```

> ⚠️ 上述「空对象 + 索引赋值」模式是 ArkTS 严格模式下构造 Record 类型值的**唯一可靠方式**。直接用对象字面量（如 `{ "filename": 4.0 }`）赋值给 Record 变量会触发 `arkts-no-untyped-obj-literals` 错误。

**检索结果读取模式**：`RdbRecords.records[i]` 的 `columns`、`recallScores`、`features` 均为 Record 类型。**读取**时可直接用索引访问（不会触发严格模式错误），但需要处理 `undefined` 返回值：

```typescript
const record: retrieval.ItemInfo = rdbRecords.records[i];

// columns: Record<string, relationalStore.ValueType> — 读取用索引
const columns: Record<string, relationalStore.ValueType> = record.columns;
const filename: string = String(columns['filename']);  // ValueType 是联合类型，用 String() 转换

// recallScores: Record<ChannelType, Record<string, RecallScore>> — 用枚举索引
const recallScores: Record<retrieval.ChannelType, Record<string, retrieval.RecallScore>> =
  record.recallScores;
const vecScores: Record<string, retrieval.RecallScore> =
  recallScores[retrieval.ChannelType.VECTOR_DATABASE];
const score: retrieval.RecallScore | undefined = vecScores['vectorRecall'];
const vecScoreValue: number = score ? score.score : 0;  // 处理 undefined

// features: Record<string, number> — 读取用索引
const features: Record<string, number> = record.features;
const exactPhase: number | undefined = features['exact_phase'];
const exactPhaseValue: number = exactPhase !== undefined ? exactPhase : 0;
```

**SimilarityLevel 枚举转字符串**：检索结果的 `similarityLevel` 是数值枚举，需用 switch 映射为可读字符串：
```typescript
private similarityLevelName(level: retrieval.SimilarityLevel): string {
  switch (level) {
    case retrieval.SimilarityLevel.HIGH: return 'HIGH';
    case retrieval.SimilarityLevel.MEDIUM: return 'MEDIUM';
    case retrieval.SimilarityLevel.LOW: return 'LOW';
    case retrieval.SimilarityLevel.NONE: return 'NONE';
    default: return 'UNKNOWN';
  }
}
```

**Context 获取与传递**：在自定义组件中获取应用 Context 传给 `ChannelConfig.context`（类型为 `common.BaseContext`）：
```typescript
import { common } from '@kit.AbilityKit';

const context: common.Context | undefined = this.getUIContext().getHostContext();
if (!context) {
  throw new Error('Failed to get host context');
}
// context 可直接传给 retrieval.ChannelConfig.context（common.BaseContext 兼容）
```

**错误码处理模式**：`retrieveRdb` 抛出的 `BusinessError` 包含 `code` 和 `message`，用 switch-case 映射为用户可读消息：
```typescript
} catch (error) {
  const err: BusinessError = error as BusinessError;
  switch (err.code) {
    case 1021200001: message = 'Database is corrupted'; break;
    case 1021201000: message = 'Recall phase error'; break;
    // ... 完整错误码见「错误码说明」章节
    default: message = 'Unknown error: ' + err.code; break;
  }
}
```

## 常见问题与解决方法

### Q1：如何准备向量数据？
**原因**：向量检索需要预先准备向量数据，系统不自动生成向量
**解决方法**：
- 使用嵌入模型（Embedding Model）生成向量数据
- 将向量数据插入到向量数据库的FLOATVECTOR字段
- 示例插入语句：
```sql
INSERT INTO vector (fileid, filename, keywords) 
VALUES ('1', '运动直播场景', '[0.006954,-0.079041,...]')
```

### Q2：如何配置custom tokenizer？
**原因**：倒排数据库需要配置分词器才能进行倒排检索
**解决方法**：
- 在数据库配置中设置tokenizer参数
- 使用relationalStore.Tokenizer.CUSTOM_TOKENIZER
- 示例配置：
```typescript
let storeConfig: relationalStore.StoreConfig = {
  name: "files_test.db",
  securityLevel: relationalStore.SecurityLevel.S3,
  tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
};
```

### Q3：如何选择合适的召回策略？
**原因**：不同召回策略适用于不同场景
**解决方法**：
- **bm25Strategy**：适用于对检索目标匹配要求较宽松的场景
- **ExactMatchingStrategy**：适用于对检索目标匹配要求较严格的场景
- **ProximityStrategy**：适用于对检索目标匹配要求中等的场景
- 建议同时使用三种策略，通过权重控制影响程度

### Q4：如何理解检索结果的评分？
**原因**：检索结果包含多种评分信息，需要正确理解
**解决方法**：
- **score**：重排后的最终得分，反映与查询词的整体相似度
- **recallScores**：每路召回的得分，反映各路召回的相关性评估
- **features**：不同倒排策略的得分，包括exact_phase、out_of_order_phase、token_bm25等
- **similarityLevel**：相关性档位（HIGH、MEDIUM、LOW）

### Q5：如何处理查询词长度超限？
**原因**：查询词最大512字符，超出将无法处理
**解决方法**：
- 检查查询词长度，确保不超过512字符
- 如果查询词过长，可以拆分为多个查询分别执行
- 示例拆分代码：
```typescript
if (query.length > 512) {
  let queries = splitQuery(query, 512); // 自定义拆分函数
  for (let q of queries) {
    await performRetrieval(retriever, q);
  }
}
```

### Q6：如何优化检索性能？
**原因**：检索性能受多种因素影响
**解决方法**：
- 合理设置deepSize和resultCount，避免召回过多数据
- 使用过滤条件（filters）减少召回数据量
- 优化向量维度，避免使用过高维度
- 使用合适的重排算法（RRF比FUSION_SCORE性能更好）
- 避免并发执行大量检索请求

### Q7：如何实现跨模态检索（文搜图）？
**原因**：跨模态检索需要特殊的配置
**解决方法**：
- 在向量数据库中存储图片的向量表征
- 使用嵌入模型将查询文本转换为向量
- 使用向量检索召回条件进行检索
- 配置向量召回的column为图片向量字段
- 示例配置：
```typescript
let vectorQuery: retrieval.VectorQuery = {
  column: "image_vector", // 图片向量字段
  value: textEmbeddingVector, // 文本嵌入向量
  similarityThreshold: 0.35
};
```

### Q8：如何调试检索结果？
**原因**：检索结果可能不符合预期，需要调试分析
**解决方法**：
- 使用explanation功能，分析未召回的文档
- 检查recallScores和features，了解每路召回的详细评分
- 输出所有召回字段和评分信息：
```typescript
console.info("PrimaryKey:", record.primaryKey);
console.info("Score:", record.score);
console.info("Columns:", JSON.stringify(record.columns));
console.info("RecallScores:", JSON.stringify(record.recallScores));
console.info("Features:", JSON.stringify(record.features));
console.info("SimilarityLevel:", record.similarityLevel);
```

## 输出结果报告

执行检索后，将输出以下结构化信息：

```json
{
  "status": "success",
  "query": "运动直播场景",
  "totalResults": 2,
  "records": [
    {
      "primaryKey": "1",
      "score": 0.85,
      "similarityLevel": "HIGH",
      "columns": {
        "filename": "运动直播场景",
        "keywords": "运动,相机,直播"
      },
      "recallScores": {
        "VECTOR_DATABASE": {
          "vectorRecall": {
            "score": 0.92,
            "isReverseQuery": false
          }
        },
        "INVERTED_INDEX_DATABASE": {
          "invIdxRecall": {
            "score": 0.78,
            "isReverseQuery": false
          }
        }
      },
      "features": {
        "exact_phase": 1.0,
        "out_of_order_phase": 0.8,
        "token_bm25": 0.75,
        "core_count": 3
      }
    }
  ],
  "missedGroundTruths": [
    {
      "primaryKey": "3",
      "score": 0.25,
      "similarityLevel": "LOW"
    }
  ],
  "apiUsed": [
    "retrieval.getRetriever",
    "Retriever.retrieveRdb"
  ],
  "parameters": {
    "channelConfigs": ["INVERTED_INDEX_DATABASE", "VECTOR_DATABASE"],
    "rerankType": "RRF",
    "resultCount": 2,
    "deepSize": 2
  }
}
```

**输出字段说明**：
- **status**：检索状态（success/failed）
- **query**：查询词
- **totalResults**：召回结果总数
- **records**：召回结果列表
  - **primaryKey**：文档主键
  - **score**：重排最终得分
  - **similarityLevel**：相关性档位（HIGH/MEDIUM/LOW/NONE）
  - **columns**：召回字段及其内容
  - **recallScores**：每路召回得分（包含score和isReverseQuery）
  - **features**：倒排策略得分（exact_phase、out_of_order_phase、token_bm25、core_count）
- **missedGroundTruths**：未召回的文档（如果配置了explanation）
- **apiUsed**：使用的API列表
- **parameters**：检索参数配置摘要

## 参考文档

- [智慧化数据检索开发指南](references/dataaugmentation-retrieval.md)
- [retrieval API参考说明](references/dataaugmentation-retrieval-api.md)
- [Data Augmentation Kit错误码](references/dataaugmentation-error-code.md)

## 完整示例代码

- [完整ArkTS示例](assets/retrieval_example.ets) - 包含数据库初始化、检索器创建、召回配置、重排配置、检索执行、错误处理的完整流程
- [数据库初始化示例](assets/database_init.ets) - 向量数据库和倒排数据库的初始化代码
- [检索配置示例](assets/retrieval_config.ets) - 各种召回条件和重排参数的配置示例
- [错误处理示例](assets/error_handling.ets) - 完整的错误处理和降级方案代码
