import { retrieval } from '@kit.DataAugmentationKit';

// bm25算子：根据查询词在各字段中的命中情况，以bm25评分的加权和作为最终得分
function createBm25Strategy(): retrieval.Bm25Strategy {
  let fieldWeight: Record<string, number> = {
    "filename": 4.0,
    "keywords": 2.0
  };

  return {
    bm25Weight: 1.5,
    columnWeight: fieldWeight
  };
}

// 精确命中算子：要求检索目标和查询词完全匹配才能被召回
function createExactMatchingStrategy(): retrieval.ExactMatchingStrategy {
  let fieldWeight: Record<string, number> = {
    "filename": 4.0
  };

  return {
    exactMatchingWeight: 1.2,
    columnWeight: fieldWeight
  };
}

// 乱序窗口命中算子：查询词的分词结果在指定间隔内都出现即可召回
function createProximityStrategy(): retrieval.ProximityStrategy {
  let fieldWeight: Record<string, number> = {
    "filename": 4.0
  };

  let fieldSlops: Record<string, number> = {
    "filename": 5
  };

  return {
    proximityWeight: 1.0,
    columnWeight: fieldWeight,
    columnSlops: fieldSlops
  };
}

// 定义倒排召回条件
export function createInvertedIndexRecallCondition(): retrieval.InvertedIndexRecallCondition {
  let strategies: Array<retrieval.InvertedIndexStrategy> = [
    createBm25Strategy(),
    createExactMatchingStrategy(),
    createProximityStrategy()
  ];

  let filters: Array<retrieval.FilterInfo> = [
    {
      columns: ["filename"],
      operator: retrieval.Operator.OP_NE,
      filterValue: "'大模型时代'"
    }
  ];

  return {
    ftsTableName: "files",
    primaryKey: ["fileid"],
    fromClause: "files",
    responseColumns: ["fileid", "filename", "keywords"],
    deepSize: 500,
    invertedIndexStrategies: strategies,
    recallName: "invIdxRecall",
    filters: filters
  };
}

// 定义向量召回条件
export function createVectorRecallCondition(): retrieval.VectorRecallCondition {
  // 准备查询向量（用户需要预先准备或使用嵌入模型生成）
  let floatArray = new Float32Array([0.006954, -0.079041, 0.046173, 0.157959]);

  // 配置向量查询，similarityThreshold为向量阈值，用于过滤不相似向量
  let vectorQuery: retrieval.VectorQuery = {
    column: "keywords",
    value: floatArray,
    similarityThreshold: 0.35
  };

  return {
    vectorQuery: vectorQuery,
    fromClause: "vector",
    primaryKey: ["fileid"],
    responseColumns: ["filename_text", "filename"],
    recallName: "vectorRecall",
    deepSize: 500
  };
}

// 配置重排方法，使用RRF算法
export function createRerankMethod(): retrieval.RerankMethod {
  // 配置向量召回权重
  let vectorWeights: Record<string, number> = {
    "vectorRecall": 0.5
  };

  // 配置倒排召回权重
  let invidxWeights: Record<string, number> = {
    "invIdxRecall": 0.5
  };

  // 配置向量重排参数，thresholds为向量召回的分档阈值，从[0,1]范围内取值
  let vectorRerankParameter: retrieval.VectorRerankParameter = {
    vectorWeights: vectorWeights,
    thresholds: [0.55, 0.45]
  };

  // 配置倒排重排参数
  let invidxRerankParameter: retrieval.InvertedIndexRerankParameter = {
    invertedIndexWeights: invidxWeights
  };

  // 封装重排参数
  let parameters: Record<retrieval.ChannelType, retrieval.RerankParameter> = {
    0: vectorRerankParameter,
    1: invidxRerankParameter
  };

  return {
    rerankType: retrieval.RerankType.RRF,
    parameters: parameters,
    isSoftmaxNormalized: true
  };
}

// 封装检索条件，resultCount为重排后允许返回结果的最大数量
export function createRetrievalCondition(): retrieval.RetrievalCondition {
  return {
    rerankMethod: createRerankMethod(),
    recallConditions: [
      createInvertedIndexRecallCondition(),
      createVectorRecallCondition()
    ],
    resultCount: 500
  };
}

// 检索解释配置，groundTruths为待解释的文档id
export function createExplanationConfig(): retrieval.ExplanationConfig {
  return {
    groundTruths: ['1', '2', '3']
  };
}