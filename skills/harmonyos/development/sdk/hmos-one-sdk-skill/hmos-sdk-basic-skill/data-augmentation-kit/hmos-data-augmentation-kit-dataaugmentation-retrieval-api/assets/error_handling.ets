import { BusinessError } from '@kit.BasicServicesKit';
import { retrieval } from '@kit.DataAugmentationKit';

// 处理检索过程中可能出现的错误，根据错误码提供具体解决方法
export function handleRetrievalError(err: BusinessError): void {
  console.error("Retrieval error occurred: " + err.code);

  switch (err.code) {
    case 1021200001:
      // 数据库损坏
      console.error("Database is corrupted - please reinitialize database");
      console.error("Solution: Delete database files and recreate tables");
      break;

    case 1021200002:
      // 数据库关闭
      console.error("Database is closed - please reopen database");
      console.error("Solution: Call relationalStore.getRdbStore to reopen");
      break;

    case 1021200003:
      // 数据库忙碌
      console.error("Database is busy - please retry later");
      console.error("Solution: Wait 1-2 seconds and retry retrieval");
      break;

    case 1021200004:
      // 数据库内存不足
      console.error("Database out of memory - please optimize database size");
      console.error("Solution: Reduce data volume or increase system memory");
      break;

    case 1021200100:
      // SQLite通用错误
      console.error("SQLite generic error");
      console.error("Solution: Check SQL syntax and table/column names");
      break;

    case 1021200101:
      // SQLite访问权限拒绝
      console.error("SQLite access permission denied");
      console.error("Solution: Check database file permissions");
      break;

    case 1021200102:
      // SQLite数据库文件锁定
      console.error("SQLite database file is locked");
      console.error("Solution: Close other database connections");
      break;

    case 1021200103:
      // SQLite磁盘I/O错误
      console.error("SQLite disk I/O error");
      console.error("Solution: Check disk space and file system");
      break;

    case 1021200105:
      // SQLite无法打开数据库文件
      console.error("SQLite unable to open database file");
      console.error("Solution: Verify database file path and existence");
      break;

    case 1021201000:
      // 召回阶段错误
      console.error("Recall phase error - check recall conditions");
      console.error("Solution: Verify ftsTableName, fromClause, primaryKey, responseColumns");
      break;

    case 1021201001:
      // 重排阶段错误
      console.error("Re-ranking phase error - check rerank parameters");
      console.error("Solution: Verify rerankType, parameters, weights");
      break;

    case 1021201002:
      // 数值参数超出范围
      console.error("Parameter value out of range");
      console.error("Solution: Check thresholds (0-1) and weights (>=0)");
      break;

    case 1021201003:
      // 无效的主键
      console.error("Invalid primary keys");
      console.error("Solution: Ensure primaryKey fields exist and count matches");
      break;

    case 1021201005:
      // 存在空字符串字段
      console.error("Empty string fields detected");
      console.error("Solution: Check all field names are non-empty strings");
      break;

    case 1021201006:
      // 过滤器输入无效
      console.error("Invalid filter input");
      console.error("Solution: Verify operator and filterValue/filterRange match");
      break;

    case 1021201007:
      // RecallCondition中存在无效召回名称
      console.error("Invalid recall names in RecallCondition");
      console.error("Solution: Ensure recallName matches in rerank parameters");
      break;

    case 1021201008:
      // 向量相似度阈值高于重排阈值
      console.error("Vector similarity threshold exceeds rerank threshold");
      console.error("Solution: Lower VectorQuery.similarityThreshold below rerank thresholds.min");
      break;

    case 1021201009:
      // RerankMethod参数不匹配channel类型
      console.error("RerankMethod parameters don't match channel type");
      console.error("Solution: Use VectorRerankParameter for VECTOR_DATABASE, InvertedIndexRerankParameter for INVERTED_INDEX_DATABASE");
      break;

    case 1021201010:
      // 存在不应为空的参数值
      console.error("Empty parameter value detected");
      console.error("Solution: Check all required parameters are filled");
      break;

    case 1021200012:
      // 无法生成嵌入向量
      console.error("Unable to generate embeddings");
      console.error("Solution: Provide vector data manually or check embedding model");
      break;

    default:
      console.error("Unknown error: " + err.code);
      console.error("Message: " + err.message);
      console.error("Solution: Contact support or check documentation");
  }
}

// 降级处理：当检索失败或无结果时，提供降级方案
export async function retrievalWithFallback(
  retriever: retrieval.Retriever | undefined,
  query: string,
  context: Context
): Promise<retrieval.RdbRecords | undefined> {
  try {
    if (!retriever) {
      console.warn("Retriever not available");
      return undefined;
    }

    // 查询词长度不超过512字符
    if (query.length > 512) {
      console.error("Query exceeds 512 characters");
      return undefined;
    }

    // 执行检索，给定检索条件检索召回满足条件的数据
    let result = await retriever.retrieveRdb(query, createRetrievalCondition());

    if (!result || result.records.length === 0) {
      console.warn("No results with standard retrieval, trying fallback strategies...");

      // 降级方案1：降低阈值
      result = await tryFallbackStrategy1(retriever, query);

      if (!result || result.records.length === 0) {
        // 降级方案2：调整召回权重
        result = await tryFallbackStrategy2(retriever, query);

        if (!result || result.records.length === 0) {
          console.warn("All fallback strategies failed");
          return undefined;
        }
      }
    }

    return result;
  } catch (error) {
    handleRetrievalError(error as BusinessError);
    return undefined;
  }
}

// 降级方案1：降低向量相似度阈值
async function tryFallbackStrategy1(
  retriever: retrieval.Retriever,
  query: string
): Promise<retrieval.RdbRecords | undefined> {
  console.info("Fallback strategy 1: Lower thresholds");

  let vectorCondition = createVectorRecallCondition();
  // 降低similarityThreshold阈值
  vectorCondition.vectorQuery.similarityThreshold = 0.2;

  let condition: retrieval.RetrievalCondition = {
    rerankMethod: createRerankMethod(),
    recallConditions: [createInvertedIndexRecallCondition(), vectorCondition],
    resultCount: 500
  };

  return await retriever.retrieveRdb(query, condition);
}

// 降级方案2：调整召回权重，增加倒排召回权重
async function tryFallbackStrategy2(
  retriever: retrieval.Retriever,
  query: string
): Promise<retrieval.RdbRecords | undefined> {
  console.info("Fallback strategy 2: Adjust weights");

  // 调整向量召回权重
  let vectorWeights: Record<string, number> = { "vectorRecall": 0.3 };
  // 调整倒排召回权重
  let invidxWeights: Record<string, number> = { "invIdxRecall": 0.7 };

  let vectorRerankParameter: retrieval.VectorRerankParameter = {
    vectorWeights: vectorWeights,
    thresholds: [0.55, 0.45]
  };

  let invidxRerankParameter: retrieval.InvertedIndexRerankParameter = {
    invertedIndexWeights: invidxWeights
  };

  let parameters: Record<retrieval.ChannelType, retrieval.RerankParameter> = {
    0: vectorRerankParameter,
    1: invidxRerankParameter
  };

  // 配置重排方法，使用RRF算法
  let rerankMethod: retrieval.RerankMethod = {
    rerankType: retrieval.RerankType.RRF,
    parameters: parameters,
    isSoftmaxNormalized: true
  };

  let condition: retrieval.RetrievalCondition = {
    rerankMethod: rerankMethod,
    recallConditions: [createInvertedIndexRecallCondition(), createVectorRecallCondition()],
    resultCount: 500
  };

  return await retriever.retrieveRdb(query, condition);
}

function createRetrievalCondition(): retrieval.RetrievalCondition {
  return {
    rerankMethod: createRerankMethod(),
    recallConditions: [createInvertedIndexRecallCondition(), createVectorRecallCondition()],
    resultCount: 500
  };
}

function createRerankMethod(): retrieval.RerankMethod {
  return {
    rerankType: retrieval.RerankType.RRF,
    parameters: {
      0: { vectorWeights: { "vectorRecall": 0.5 }, thresholds: [0.55, 0.45] },
      1: { invertedIndexWeights: { "invIdxRecall": 0.5 } }
    },
    isSoftmaxNormalized: true
  };
}

function createInvertedIndexRecallCondition(): retrieval.InvertedIndexRecallCondition {
  return {
    ftsTableName: "files",
    primaryKey: ["fileid"],
    fromClause: "files",
    responseColumns: ["filename"],
    deepSize: 500,
    recallName: "invIdxRecall"
  };
}

function createVectorRecallCondition(): retrieval.VectorRecallCondition {
  return {
    vectorQuery: { column: "keywords", value: new Float32Array([0.006954]), similarityThreshold: 0.35 },
    fromClause: "vector",
    primaryKey: ["fileid"],
    responseColumns: ["filename"],
    recallName: "vectorRecall",
    deepSize: 500
  };
}