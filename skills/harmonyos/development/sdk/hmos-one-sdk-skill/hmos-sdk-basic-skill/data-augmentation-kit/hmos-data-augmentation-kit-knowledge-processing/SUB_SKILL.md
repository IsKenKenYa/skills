---
name: hmos-data-augmentation-kit-knowledge-processing
description: 通过配置schema和开库参数触发知识加工，生成倒排表、向量库、向量表等知识库产物，支持文本/图片/办公文件类型，适用于RAG知识问答前的数据预处理场景
---

# 知识加工技能

## 功能描述

本技能通过配置knowledge_schema.json和relationalStore开库参数，触发知识加工任务，根据实际业务数据生成知识库。知识加工产物包括倒排表、向量库、向量表、关键字表、时间特征表，这些产物最终用于知识问答过程中的检索。知识加工和检索对中文处理进行了优化，中文问答效果优于英文。

**核心能力**：
- **倒排索引**：基于文本内容生成倒排表，用于关键词检索
- **向量表征**：将文本切分为chunk和segment后进行向量表征，用于语义检索
- **文件解析**：支持txt、html、doc、docx、ppt、pptx、xls、xlsx、pdf、png、jpg、jpeg格式的文件解析
- **图片OCR**：图片文件通过OCR提取可识别文本
- **关键字提取**：从6.1.0(23)版本开始支持关键字表生成
- **时间特征提取**：从6.1.0(23)版本开始支持时间特征表生成

**加工Handler流水线**：
- FileParserHandler → SplitTextHandler → TextEmbeddingHandler → ImageEmbeddingHandler

## 使用场景

### 触发词
- "知识加工"
- "生成知识库"
- "知识库构建"
- "知识加工状态"
- "启动知识加工"
- "停止知识加工"
- "清理知识库"

### 能做
- 配置knowledge_schema.json定义知识加工规则
- 通过relationalStore开库参数enableSemanticIndex: true触发知识加工
- 查询知识加工状态（DATA_REMAINING_TO_PROCESS / DATA_PROCESSED等）
- 启动知识加工（INVERTED_INDEX / INVERTED_INDEX_VECTORIZATION模式）
- 停止正在进行的知识加工
- 清理知识库数据（用于schema升级场景）
- 支持自定义关键字提取和时间特征提取

### 绝不做
- 不直接执行知识问答（问答请使用retrieval或RAG技能）
- 不处理超出Data Augmentation Kit范围的数据加工请求
- 不在知识加工表上同时进行端端同步、端云同步或搜索
- 不修改schema配置文件格式（必须为合法JSON）

### 补充
- 知识加工schema配置文件路径：src/main/resources/rawfile/arkdata/knowledge/knowledge_schema.json
- 倒排库与数据源库是同一个数据库，倒排表名增加"_inverted"后缀
- 向量库名相比数据源库名增加"_vector"后缀
- 向量表名相比数据源表名增加"_vector"后缀
- 知识加工使用的表不支持同时进行端端同步、端云同步以及搜索
- schema升级时需先调用cleanKnowledgeData接口清理旧知识库

## 调用规范和规则

### 输入约束
- schema配置文件必须是合法的JSON字符串
- version字段为正整数，最大值2147483647
- dbName最小长度1，最大长度120，支持数字、大小写字母、下划线和"."
- tableName最小长度1，最大长度120，支持数字、大小写字母和下划线
- referenceFields仅支持一个字段，且字段为整数类型
- chunkSize取值范围[100, 5000]，默认值3072
- segmentSize取值范围[128, 512]，默认值300
- overlapRatio取值范围(0.0, 0.3]，默认值0.1
- parseFileMaxCnt取值范围[0, 200]，默认值10
- textEmbeddingMaxCnt取值范围[0, 200]，默认值50
- imageEmbeddingMaxCnt取值范围[0, 200]，默认值10

### 执行约束
- API调用方式：Promise异步回调
- 触发时机：开库时自动触发 或 数据源表数据变更时自动触发
- Handler之间不能出现循环依赖，否则系统在加载schema时报错
- 表征模型版本需与推理版本一致，当前默认值为"default"
- Json字段最多定义5个parser，最多提取5个不同的本地文件路径

### 内容约束
- 禁止生成：非Data Augmentation Kit的API调用代码
- 禁止使用：未经验证的第三方知识加工方案
- 禁止操作：在无权限情况下调用知识加工接口

### 降级约束
- 知识加工失败：记录日志并提示用户检查schema配置
- 文件解析失败：跳过当前文件继续处理其他文件
- 向量表征失败：记录错误日志，跳过当前segment
- schema加载失败：检查JSON格式合法性，提示具体错误位置

## 调用流程和步骤

### 步骤1：配置知识加工schema文件

**前置校验**：
1. 确认schema配置文件路径：src/main/resources/rawfile/arkdata/knowledge/knowledge_schema.json
2. 确认数据源库名称和表结构
3. 确认知识字段类型（Text/Scalar/Json/Markdown）

**schema示例**：
```json
{
  "knowledgeSource": [{
    "version": 1,
    "dbName": "testmail_store.db",
    "tables": [{
      "tableName": "email",
      "referenceFields": ["id"],
      "processSequence": {
        "columnName": "id",
        "sortType": "DESC"
      },
      "knowledgeFields": [{
        "columnName": "subject",
        "type": ["Text"]
      }, {
        "columnName": "content",
        "type": ["Text"]
      }, {
        "columnName": "sender",
        "type": ["Scalar"],
        "description": "sender"
      }],
      "pipelineHandlers": {
        "FileParserHandler": ["SplitTextHandler"],
        "SplitTextHandler": ["TextEmbeddingHandler"],
        "TextEmbeddingHandler": ["ImageEmbeddingHandler"],
        "ImageEmbeddingHandler": []
      }
    }],
    "knowledgeProcess": {
      "embeddingModelCfg": {
        "modelVersion": "default"
      },
      "chunkSplitter": {
        "chunkSize": 3072,
        "segmentSize": 300,
        "overlapRatio": 0.1
      },
      "perRecordLimit": {
        "parseFileMaxCnt": 10,
        "textEmbeddingMaxCnt": 50,
        "imageEmbeddingMaxCnt": 10
      }
    }
  }]
}
```

### 步骤2：配置数据源库并触发知识加工

```typescript
import { relationalStore } from '@kit.ArkData';

const storeConfig: relationalStore.StoreConfig = {
  name: 'testmail_store.db',
  securityLevel: relationalStore.SecurityLevel.S3,
  enableSemanticIndex: true,
  tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
};

const createTableSql = "CREATE TABLE IF NOT EXISTS email(id integer primary key, subject text, content text, sender text);";
```

### 步骤3：查询知识加工状态

```typescript
import { relationalStore } from '@kit.ArkData';
import { knowledgeProcessor } from '@kit.DataAugmentationKit';
import { common } from '@kit.AbilityKit';

const storeConfig: relationalStore.StoreConfig = {
  name: 'testmail_store.db',
  securityLevel: relationalStore.SecurityLevel.S3,
  enableSemanticIndex: true,
  tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
};

let knowledgeSourceConfig: knowledgeProcessor.KnowledgeSourceConfig = {
  rdbSource: storeConfig,
}
let knowledgeProcessorConfig: knowledgeProcessor.KnowledgeProcessorConfig = {
  sourceConfig: knowledgeSourceConfig,
}

async function getStatus(context: common.UIAbilityContext) {
  try {
    const processor = await knowledgeProcessor.getKnowledgeProcessor(context, knowledgeProcessorConfig);
    const status: knowledgeProcessor.ProcessorStatus = await processor.getStatus();
    return status;
  } catch (err) {
    console.error("Error: " + err.message + " code: " + err.code);
    return undefined;
  }
}
```

### 步骤4：启动/停止知识加工

```typescript
async function startProcess(context: common.UIAbilityContext) {
  try {
    const processor = await knowledgeProcessor.getKnowledgeProcessor(context, knowledgeProcessorConfig);
    let processMode: knowledgeProcessor.KnowledgeProcessMode = knowledgeProcessor.KnowledgeProcessMode.INVERTED_INDEX;
    let config: knowledgeProcessor.KnowledgeProcessConfig = {
      mode: processMode,
    }
    await processor.startProcess(config);
  } catch (err) {
    console.error("Error: " + err.message + " code: " + err.code);
  }
}

async function stopProcess(context: common.UIAbilityContext) {
  try {
    const processor = await knowledgeProcessor.getKnowledgeProcessor(context, knowledgeProcessorConfig);
    await processor.stopProcess();
  } catch (err) {
    console.error("Error: " + err.message + " code: " + err.code);
  }
}
```

### 步骤5：清理知识库（schema升级场景）

```typescript
async function cleanKnowledgeData(context: common.UIAbilityContext) {
  try {
    await knowledgeProcessor.cleanKnowledgeData(context, knowledgeProcessorConfig);
  } catch (err) {
    console.error("Error: " + err.message + " code: " + err.code);
  }
}
```

## 关键接口

| 接口名 | 描述 |
|--------|------|
| getKnowledgeProcessor(context, config) | 获取知识加工对象 |
| getStatus() | 获取知识加工状态 |
| startProcess(option) | 启动知识加工 |
| stopProcess() | 停止知识加工 |
| cleanKnowledgeData(context, config) | 清理知识库 |

## 错误码

| 错误码 | 说明 |
|--------|------|
| 1021000001 | 参数校验失败 |
| 1021000012 | 知识库不可用，请等待知识加工完成 |
| 1021400005 | 重复启动知识加工 |
| 1021400006 | 未配置知识加工schema |
