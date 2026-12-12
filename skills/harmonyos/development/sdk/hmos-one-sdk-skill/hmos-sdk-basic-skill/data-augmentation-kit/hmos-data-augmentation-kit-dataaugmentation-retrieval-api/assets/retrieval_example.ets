import { retrieval } from '@kit.DataAugmentationKit';
import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct RetrievalExamplePage {
  private globalRetriever: retrieval.Retriever | undefined = undefined;
  private rdbStoreVector: relationalStore.RdbStore | undefined = undefined;
  private rdbStoreInvIdx: relationalStore.RdbStore | undefined = undefined;

  async aboutToAppear() {
    let context: Context | undefined = this.getUIContext().getHostContext();
    if (context == undefined) {
      console.error("getHostContext failed.");
      return;
    }
    
    try {
      await this.initDatabase(context);
      await this.createRetriever(context);
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error("aboutToAppear failed: " + err.code + ", " + err.message);
    }
  }

  async initDatabase(context: Context) {
    // 向量数据库配置，需设置vector: true
    let storeConfigVector: relationalStore.StoreConfig = {
      name: "vector_test.db",
      securityLevel: relationalStore.SecurityLevel.S3,
      vector: true,
    };
    
    // 倒排数据库配置，需配置custom tokenizer
    let storeConfigInvIdx: relationalStore.StoreConfig = {
      name: "files_test.db",
      securityLevel: relationalStore.SecurityLevel.S3,
      tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
    };
    
    try {
      this.rdbStoreVector = await relationalStore.getRdbStore(context, storeConfigVector);
      if (this.rdbStoreVector) {
        let createSql = 'CREATE TABLE IF NOT EXISTS vector (fileid TEXT PRIMARY KEY, filename_text TEXT, filename FLOATVECTOR(128), keywords_text TEXT, keywords FLOATVECTOR(128))';
        await this.rdbStoreVector.execute(createSql);
        
        await this.insertVectorData();
      }
      
      this.rdbStoreInvIdx = await relationalStore.getRdbStore(context, storeConfigInvIdx);
      if (this.rdbStoreInvIdx) {
        let createSql = 'CREATE VIRTUAL TABLE IF NOT EXISTS files USING fts5(fileid, filename, keywords, tokenize = "customtokenizer")';
        await this.rdbStoreInvIdx.execute(createSql);
        
        await this.insertInvertedIndexData();
      }
      
      console.info("Database initialized successfully");
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error("initDatabase failed: " + err.code + ", " + err.message);
      throw err as Error;
    }
  }

  async insertVectorData() {
    if (!this.rdbStoreVector) return;
    
    try {
      await this.rdbStoreVector.execute('DELETE FROM vector');
      
      let sqlInsert1 = `INSERT INTO vector (fileid, filename_text, filename, keywords_text, keywords) VALUES ('0', '运动直播场景', '[0.006954,-0.079041,0.046173,0.157959,-0.017212,0.037018,-0.072083,-0.028488,-0.099854,0.044037,-0.008911,-0.063049,0.035950,-0.105835,0.057739,0.060364,-0.062042,0.044159,0.143188,0.123901,-0.069641,-0.061920,-0.086731,-0.092468,0.092957,-0.027649,-0.005497,-0.039276,0.017502,-0.046570,-0.115906,0.081177,-0.153931,-0.040588,0.123474,-0.099060,0.062042,0.026352,-0.041382,-0.099548,0.071167,-0.120850,0.082642,0.026398,-0.035614,-0.008545,-0.076660,-0.031067,0.192017,-0.052582,0.005310,0.052734,0.199463,0.075195,-0.070740,-0.035950,0.073120,0.089172,0.075989,0.003582,0.050201,-0.012787,0.016647,-0.053619,0.001906,-0.060181,-0.068359,-0.114502,-0.045013,0.004547,-0.004673,-0.148071,0.126343,0.019394,-0.063110,-0.055908,0.071228,0.002369,0.041412,0.126709,-0.053467,0.127808,0.055420,0.206177,0.002169,-0.001452,0.095520,-0.042511,0.099243,-0.164185,0.093384,-0.014618,-0.129150,-0.238770,-0.085327,0.051300,-0.020004,0.010063,-0.084351,-0.003567,0.064941,-0.205322,-0.158936,-0.074768,0.104370,0.197021,-0.080688,-0.066772,-0.036346,0.034912,-0.019760,0.110474,0.128662,0.094727,0.024948,-0.033356,-0.081848,0.054474,-0.065857,-0.156494,0.002527,0.097595,-0.027420,0.039185,0.063965,0.220093,0.029556,-0.115417]', '运动,相机,直播', '[0.017029,0.008209,-0.037292,0.218262,0.066895,0.142944,-0.032501,-0.015961,-0.097229,-0.095398,-0.065186,-0.048401,0.000182,-0.118896,-0.036743,0.041534,-0.122742,0.118591,0.140869,0.009567,-0.059875,0.007156,-0.098999,-0.044861,0.000140,0.096985,-0.149658,0.002346,0.018112,0.052338,-0.046265,0.119690,-0.048737,0.001713,0.072937,-0.079346,-0.012535,0.032623,0.026627,0.034973,0.053528,-0.022110,0.026733,0.060089,-0.116516,-0.043518,-0.043488,-0.044159,0.157715,-0.030762,-0.019791,-0.052338,0.197876,-0.002966,-0.009422,-0.065125,0.061096,-0.001552,0.113220,-0.085083,0.112976,-0.037415,-0.020096,-0.104492,-0.078430,0.051971,-0.040314,0.006413,0.120361,-0.072876,-0.048584,-0.091797,0.079041,0.094971,0.072144,0.093323,-0.007469,-0.046417,0.023453,0.113220,-0.029449,0.015457,0.018341,0.076111,-0.041443,-0.023071,0.064941,-0.119324,0.003418,-0.183472,0.017746,0.037506,-0.092468,-0.247925,0.035217,0.042206,-0.043060,0.049866,-0.071533,0.055115,0.087463,-0.107849,-0.105774,-0.088013,0.138794,0.133667,-0.105591,0.080017,-0.291260,0.065918,-0.010307,0.137695,0.077942,0.031372,-0.031494,-0.066772,-0.184082,0.121826,0.027359,-0.025604,-0.125244,0.035828,0.082153,0.065979,0.053650,0.204834,0.141479,-0.093140]')`;
      await this.rdbStoreVector.execute(sqlInsert1);
      
      let sqlInsert2 = `INSERT INTO vector (fileid, filename_text, filename, keywords_text, keywords) VALUES ('1', '运动直播场景 (003)', '[-0.003141,-0.063965,0.010849,0.195190,-0.035919,0.008873,-0.073975,-0.051788,-0.065979,0.023376,0.004238,-0.077698,0.015045,-0.103027,0.076721,0.048279,-0.010628,0.049225,0.097290,0.110535,-0.062927,-0.033447,-0.081116,-0.075378,0.129883,-0.050323,-0.068604,-0.053894,0.007980,-0.032928,-0.126587,0.077515,-0.164429,-0.035339,0.124451,-0.038025,0.070129,0.049622,-0.016220,-0.088257,0.062744,-0.087097,0.068909,0.020096,0.003986,-0.050323,-0.062622,0.013992,0.213867,-0.041626,0.049622,0.052887,0.203613,0.114624,-0.074097,-0.079468,0.065613,0.131348,0.092529,-0.015388,0.030746,-0.002514,0.006256,-0.049622,0.008621,-0.047821,-0.050812,-0.119690,-0.014870,-0.007214,-0.033417,-0.141357,0.152954,0.018585,-0.082397,-0.047943,0.085571,0.030441,0.066162,0.094727,-0.047882,0.110535,0.047363,0.182983,-0.009979,-0.005951,0.063721,-0.027802,0.057617,-0.182739,0.082153,0.031738,-0.141968,-0.257568,-0.087891,0.040833,-0.032959,-0.003309,-0.085022,-0.030136,0.058167,-0.210693,-0.127441,-0.097961,0.133301,0.144897,-0.106506,-0.057770,-0.069336,0.049774,0.012436,0.123352,0.086914,0.090576,0.051117,-0.052094,-0.049744,0.042450,-0.074707,-0.174072,0.016159,0.088928,-0.064331,0.046722,0.072205,0.222412,0.021011,-0.087830]', '运动,相机,直播', '[0.017029,0.008209,-0.037292,0.218262,0.066895,0.142944,-0.032501,-0.015961,-0.097229,-0.095398,-0.065186,-0.048401,0.000182,-0.118896,-0.036743,0.041534,-0.122742,0.118591,0.140869,0.009567,-0.059875,0.007156,-0.098999,-0.044861,0.000140,0.096985,-0.149658,0.002346,0.018112,0.052338,-0.046265,0.119690,-0.048737,0.001713,0.072937,-0.079346,-0.012535,0.032623,0.026627,0.034973,0.053528,-0.022110,0.026733,0.060089,-0.116516,-0.043518,-0.043488,-0.044159,0.157715,-0.030762,-0.019791,-0.052338,0.197876,-0.002966,-0.009422,-0.065125,0.061096,-0.001552,0.113220,-0.085083,0.112976,-0.037415,-0.020096,-0.104492,-0.078430,0.051971,-0.040314,0.006413,0.120361,-0.072876,-0.048584,-0.091797,0.079041,0.094971,0.072144,0.093323,-0.007469,-0.046417,0.023453,0.113220,-0.029449,0.015457,0.018341,0.076111,-0.041443,-0.023071,0.064941,-0.119324,0.003418,-0.183472,0.017746,0.037506,-0.092468,-0.247925,0.035217,0.042206,-0.043060,0.049866,-0.071533,0.055115,0.087463,-0.107849,-0.105774,-0.088013,0.138794,0.133667,-0.105591,0.080017,-0.291260,0.065918,-0.010307,0.137695,0.077942,0.031372,-0.031494,-0.066772,-0.184082,0.121826,0.027359,-0.025604,-0.125244,0.035828,0.082153,0.065979,0.053650,0.204834,0.141479,-0.093140]')`;
      await this.rdbStoreVector.execute(sqlInsert2);
      
      console.info("Vector data inserted");
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error("insertVectorData failed: " + err.code + ", " + err.message);
      throw err as Error;
    }
  }

  async insertInvertedIndexData() {
    if (!this.rdbStoreInvIdx) return;
    
    try {
      await this.rdbStoreInvIdx.execute('DELETE FROM files');
      
      let sqlInsert1 = `INSERT INTO files (fileid, filename, keywords) VALUES ('0', '运动直播场景', '运动,相机,直播,华为,外设')`;
      await this.rdbStoreInvIdx.execute(sqlInsert1);
      
      let sqlInsert2 = `INSERT INTO files (fileid, filename, keywords) VALUES ('1', '运动直播场景 (003)', '运动,相机,直播,华为,外设')`;
      await this.rdbStoreInvIdx.execute(sqlInsert2);
      
      console.info("Inverted index data inserted");
    } catch (error) {
      let err: BusinessError = error as BusinessError;
      console.error("insertInvertedIndexData failed: " + err.code + ", " + err.message);
      throw err as Error;
    }
  }

  async createRetriever(context: Context) {
    // 向量数据库连接配置
    let vectorDBConfig: retrieval.DbConfig = {
      name: "vector_test.db",
      securityLevel: relationalStore.SecurityLevel.S3
    };
    
    // 倒排数据库连接配置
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
    
    // 封装检索配置，将倒排和向量的召回回路配置封装成数组
    let retrievalConfig: retrieval.RetrievalConfig = {
      channelConfigs: [channelConfigInvIdx, channelConfigVector]
    };
    
    // 获取检索器，进行多路检索召回
    await retrieval.getRetriever(retrievalConfig)
      .then((retriever: retrieval.Retriever) => {
        this.globalRetriever = retriever;
        console.info("Retriever created successfully");
      })
      .catch((err: BusinessError) => {
        this.globalRetriever = undefined;
        console.error("Failed to create Retriever: " + err.code);
      });
  }

  async performRetrieval(query: string) {
    if (!this.globalRetriever) {
      console.error("Retriever not available");
      return;
    }

    // 查询词长度不超过512字符
    if (query.length > 512) {
      console.error("Query exceeds 512 characters");
      return;
    }

    // 配置字段权重
    let fieldWeight: Record<string, number> = {
      "filename": 4.0
    };
    
    let fieldSlops: Record<string, number> = {
      "filename": 5
    };
    
    // bm25算子：根据查询词在各字段中的命中情况，以bm25评分的加权和作为最终得分
    let bm25Strategy: retrieval.Bm25Strategy = {
      bm25Weight: 1.5,
      columnWeight: fieldWeight
    };
    
    // 精确命中算子：要求检索目标和查询词完全匹配才能被召回
    let exactStrategy: retrieval.ExactMatchingStrategy = {
      exactMatchingWeight: 1.2,
      columnWeight: fieldWeight
    };
    
    // 乱序窗口命中算子：查询词的分词结果在指定间隔内都出现即可召回
    let outOfOrderStrategy: retrieval.ProximityStrategy = {
      proximityWeight: 1.0,
      columnWeight: fieldWeight,
      columnSlops: fieldSlops
    };
    
    let invertedIndexStrategies: Array<retrieval.InvertedIndexStrategy> = [
      bm25Strategy,
      exactStrategy,
      outOfOrderStrategy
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
    
    // 准备查询向量（用户需要预先准备或使用嵌入模型生成）
    let floatArray = new Float32Array([0.006954, -0.079041, 0.046173, 0.157959, -0.017212, 0.037018, -0.072083, -0.028488, -0.099854, 0.044037, -0.008911, -0.063049, 0.035950, -0.105835, 0.057739, 0.060364, -0.062042, 0.044159, 0.143188, 0.123901, -0.069641, -0.061920, -0.086731, -0.092468, 0.092957, -0.027649, -0.005497, -0.039276, 0.017502, -0.046570, -0.115906, 0.081177, -0.153931, -0.040588, 0.123474, -0.099060, 0.062042, 0.026352, -0.041382, -0.099548, 0.071167, -0.120850, 0.082642, 0.026398, -0.035614, -0.008545, -0.076660, -0.031067, 0.192017, -0.052582, 0.005310, 0.052734, 0.199463, 0.075195, -0.070740, -0.035950, 0.073120, 0.089172, 0.075989, 0.003582, 0.050201, -0.012787, 0.016647, -0.053619, 0.001906, -0.060181, -0.068359, -0.114502, -0.045013, 0.004547, -0.004673, -0.148071, 0.126343, 0.019394, -0.063110, -0.055908, 0.071228, 0.002369, 0.041412, 0.126709, -0.053467, 0.127808, 0.055420, 0.206177, 0.002169, -0.001452, 0.095520, -0.042511, 0.099243, -0.164185, 0.093384, -0.014618, -0.129150, -0.238770, -0.085327, 0.051300, -0.020004, 0.010063, -0.084351, -0.003567, 0.064941, -0.205322, -0.158936, -0.074768, 0.104370, 0.197021, -0.080688, -0.066772, -0.036346, 0.034912, -0.019760, 0.110474, 0.128662, 0.094727, 0.024948, -0.033356, -0.081848, 0.054474, -0.065857, -0.156494, 0.002527, 0.097595, -0.027420, 0.039185, 0.063965, 0.220093, 0.029556, -0.115417]);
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
    
    // 配置向量召回权重
    let vectorWeights: Record<string, number> = {
      "vectorRecall": 0.5
    };
    
    // 配置倒排召回权重
    let invidxWeights: Record<string, number> = {
      "invIdxRecall": 0.5
    };
    
    // 配置向量重排参数，thresholds为向量召回的分档阈值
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
    
    // 配置重排方法，使用RRF算法
    let rerankMethod: retrieval.RerankMethod = {
      rerankType: retrieval.RerankType.RRF,
      parameters: parameters,
      isSoftmaxNormalized: true
    };
    
    // 封装检索条件
    let retrievalCondition: retrieval.RetrievalCondition = {
      rerankMethod: rerankMethod,
      recallConditions: [recallConditionInvIdx, recallConditionVector],
      resultCount: 2
    };
    
    // 执行检索，给定检索条件检索召回满足条件的数据
    await this.globalRetriever.retrieveRdb(query, retrievalCondition)
      .then((rdbdata: retrieval.RdbRecords) => {
        console.info("Retrieval successful");
        
        for (let i = 0; i < rdbdata.records.length; i++) {
          console.info(`Result ${i}:`);
          // 检索结果的主键
          console.info(`  PrimaryKey: ${rdbdata.records[i].primaryKey}`);
          // 检索重排后的最终得分，反映重排记录与查询词之间的相似度
          console.info(`  Score: ${rdbdata.records[i].score}`);
          // 相关性档位（HIGH/MEDIUM/LOW/NONE）
          console.info(`  SimilarityLevel: ${rdbdata.records[i].similarityLevel}`);
          
          // 召回列及其内容
          Object.keys(rdbdata.records[i].columns).forEach((key) => {
            console.info(`  Column ${key}: ${rdbdata.records[i].columns[key]}`);
          });
          
          // 每路召回的得分，反映每路召回对该结果的相关性评估
          Object.keys(rdbdata.records[i].recallScores).forEach((channelType) => {
            let scores = rdbdata.records[i].recallScores[channelType];
            Object.keys(scores).forEach((key) => {
              console.info(`  RecallScore ${channelType}/${key}: ${scores[key].score}`);
            });
          });
        }
      })
      .catch((err: BusinessError) => {
        console.error("Retrieval failed: " + err.code);
        this.handleRetrievalError(err);
      });
  }

  handleRetrievalError(err: BusinessError) {
    switch (err.code) {
      case 1021200001:
        console.error("Database corrupted - please reinitialize");
        break;
      case 1021200002:
        console.error("Database closed - please reopen");
        break;
      case 1021200003:
        console.error("Database busy - retry later");
        break;
      case 1021201000:
        console.error("Recall phase error - check conditions");
        break;
      case 1021201001:
        console.error("Re-ranking error - check parameters");
        break;
      case 1021201002:
        console.error("Parameter out of range - check thresholds");
        break;
      default:
        console.error("Unknown error: " + err.code);
    }
  }

  build() {
    Column() {
      Button("Execute Retrieval")
        .onClick(() => {
          this.performRetrieval("运动直播场景");
        })
        .width('80%')
        .height(50)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}