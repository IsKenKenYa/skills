// Config.ets
// 职责：组装 RagSession 创建时所需的 rag.Config（llm + retrievalConfig + retrievalCondition）。
// 详细配置方法及含义可参见 references/dataaugmentation-retrieval-api.md。
// 依赖：@kit.DataAugmentationKit（rag、retrieval）、@kit.ArkData（relationalStore）、@kit.AbilityKit（common）
import { common, UIAbility } from '@kit.AbilityKit';
import { rag, retrieval } from '@kit.DataAugmentationKit';
import { relationalStore } from '@kit.ArkData';
import MyChatLlm from './MyChatLlm';

export default class Config extends UIAbility {
  // RetrievalConfig主要配置知识库的数据库配置，知识加工将会生成向量及倒排两种知识库表
  getRetrievalConfig(): retrieval.RetrievalConfig {
    // 向量数据库配置，需设置vector: true
    let storeConfigVector: relationalStore.StoreConfig = {
      name: 'testmail_store_vector.db',
      securityLevel: relationalStore.SecurityLevel.S3,
      vector: true
    };
    // 倒排索引数据库配置（原始数据库即为倒排索引数据库），需配置custom tokenizer
    let storeConfigInvIdx: relationalStore.StoreConfig = {
      name: 'testmail_store.db',
      securityLevel: relationalStore.SecurityLevel.S3,
      tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
    };
    let context = AppStorage.get<common.UIAbilityContext>('Context') as common.UIAbilityContext;
    // 配置向量召回回路
    let channelConfigVector: retrieval.ChannelConfig = {
      channelType: retrieval.ChannelType.VECTOR_DATABASE,
      context: context,
      dbConfig: storeConfigVector
    };
    // 配置倒排召回回路
    let channelConfigInvIdx: retrieval.ChannelConfig = {
      channelType: retrieval.ChannelType.INVERTED_INDEX_DATABASE,
      context: context,
      dbConfig: storeConfigInvIdx
    };
    // 封装检索配置，将倒排和向量的召回回路配置封装成数组
    let retrievalConfig: retrieval.RetrievalConfig = {
      channelConfigs: [channelConfigInvIdx, channelConfigVector]
    };
    return retrievalConfig;
  }

  // RetrievalCondition主要配置检索条件及多路召回之后的排序配置
  getRetrivalCondition(): retrieval.RetrievalCondition {
    // 定义倒排召回条件，fromClause为查询目标索引名，responseColumns为召回的字段集合
    let recallConditionInvIdx: retrieval.InvertedIndexRecallCondition = {
      ftsTableName: 'email_inverted',
      fromClause: 'email_inverted',
      primaryKey: ['chunk_id'],
      responseColumns: ['reference_id', 'chunk_id', 'chunk_source', 'chunk_text'],
      deepSize: 500,
      recallName: 'invertedvectorRecall',
    };
    // 准备查询向量（用户需要预先准备或使用嵌入模型生成）
    let floatArray = new Float32Array(128).fill(0.1);
    // 配置向量查询
    let vectorQuery: retrieval.VectorQuery = {
      column: 'repr',
      value: floatArray,
      similarityThreshold: 0.1
    };
    // 定义向量召回条件
    let recallConditionVector: retrieval.VectorRecallCondition = {
      vectorQuery: vectorQuery,
      fromClause: 'email_vector',
      primaryKey: ['id'],
      responseColumns: ['reference_id', 'chunk_id', 'chunk_source', 'repr'],
      recallName: 'vectorRecall',
      deepSize: 500
    };
    // 配置重排方法，使用RRF算法
    let rerankMethod: retrieval.RerankMethod = {
      rerankType: retrieval.RerankType.RRF,
      isSoftmaxNormalized: true,
    };
    // 封装检索条件
    let retrievalCondition: retrieval.RetrievalCondition = {
      rerankMethod: rerankMethod,
      recallConditions: [recallConditionInvIdx, recallConditionVector],
      resultCount: 5
    };
    return retrievalCondition;
  }

  // 完成Config数据的构造，llm参数使用继承ChatLLM实现的自定义类的实例
  getRAGConfig(): rag.Config {
    let retrievalConfig: retrieval.RetrievalConfig = this.getRetrievalConfig();
    let retrievalCondition: retrieval.RetrievalCondition = this.getRetrivalCondition();
    let config: rag.Config = {
      llm: new MyChatLlm(),
      retrievalConfig: retrievalConfig,
      retrievalCondition: retrievalCondition
    };
    return config;
  }
}
