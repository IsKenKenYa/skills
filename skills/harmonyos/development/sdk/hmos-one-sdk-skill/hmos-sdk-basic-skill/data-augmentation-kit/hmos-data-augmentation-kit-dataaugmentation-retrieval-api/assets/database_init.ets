import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

let rdbStoreVector: relationalStore.RdbStore | undefined = undefined;
let rdbStoreInvIdx: relationalStore.RdbStore | undefined = undefined;

// 初始化向量数据库
async function initVectorDatabase(context: Context): Promise<void> {
  // 向量数据库配置，需设置vector: true
  let storeConfigVector: relationalStore.StoreConfig = {
    name: "vector_test.db",
    securityLevel: relationalStore.SecurityLevel.S3,
    vector: true,
  };

  try {
    rdbStoreVector = await relationalStore.getRdbStore(context, storeConfigVector);

    if (rdbStoreVector) {
      // 创建向量表，向量字段需定义为FLOATVECTOR类型
      let createSql = 'CREATE TABLE IF NOT EXISTS vector (fileid TEXT PRIMARY KEY, filename_text TEXT, filename FLOATVECTOR(128), keywords FLOATVECTOR(128))';
      await rdbStoreVector.execute(createSql);

      console.info("Vector database initialized");
    }
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error("initVectorDatabase failed: " + err.code + ", " + err.message);
    throw err as Error;
  }
}

// 初始化倒排数据库
async function initInvertedIndexDatabase(context: Context): Promise<void> {
  // 倒排数据库配置，需配置custom tokenizer
  let storeConfigInvIdx: relationalStore.StoreConfig = {
    name: "files_test.db",
    securityLevel: relationalStore.SecurityLevel.S3,
    tokenizer: relationalStore.Tokenizer.CUSTOM_TOKENIZER
  };

  try {
    rdbStoreInvIdx = await relationalStore.getRdbStore(context, storeConfigInvIdx);

    if (rdbStoreInvIdx) {
      // 创建倒排表，使用CREATE VIRTUAL TABLE和fts5语法，配置customtokenizer
      let createSql = 'CREATE VIRTUAL TABLE IF NOT EXISTS files USING fts5(fileid, filename, keywords, tokenize = "customtokenizer")';
      await rdbStoreInvIdx.execute(createSql);

      console.info("Inverted index database initialized");
    }
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error("initInvertedIndexDatabase failed: " + err.code + ", " + err.message);
    throw err as Error;
  }
}

async function insertVectorData(): Promise<void> {
  if (!rdbStoreVector) {
    console.error("Vector database not initialized");
    return;
  }

  try {
    await rdbStoreVector.execute('DELETE FROM vector');

    let sqlInsert1 = "INSERT INTO vector (fileid, filename_text, filename, keywords) VALUES ('0', '运动直播场景', '[0.006954,-0.079041,0.046173,0.157959,-0.017212,0.037018,-0.072083,-0.028488,-0.099854,0.044037,-0.008911,-0.063049,0.035950,-0.105835,0.057739,0.060364,-0.062042,0.044159,0.143188,0.123901,-0.069641,-0.061920,-0.086731,-0.092468,0.092957,-0.027649,-0.005497,-0.039276,0.017502,-0.046570,-0.115906,0.081177,-0.153931,-0.040588,0.123474,-0.099060,0.062042,0.026352,-0.041382,-0.099548,0.071167,-0.120850,0.082642,0.026398,-0.035614,-0.008545,-0.076660,-0.031067,0.192017,-0.052582,0.005310,0.052734,0.199463,0.075195,-0.070740,-0.035950,0.073120,0.089172,0.075989,0.003582,0.050201,-0.012787,0.016647,-0.053619,0.001906,-0.060181,-0.068359,-0.114502,-0.045013,0.004547,-0.004673,-0.148071,0.126343,0.019394,-0.063110,-0.055908,0.071228,0.002369,0.041412,0.126709,-0.053467,0.127808,0.055420,0.206177,0.002169,-0.001452,0.095520,-0.042511,0.099243,-0.164185,0.093384,-0.014618,-0.129150,-0.238770,-0.085327,0.051300,-0.020004,0.010063,-0.084351,-0.003567,0.064941,-0.205322,-0.158936,-0.074768,0.104370,0.197021,-0.080688,-0.066772,-0.036346,0.034912,-0.019760,0.110474,0.128662,0.094727,0.024948,-0.033356,-0.081848,0.054474,-0.065857,-0.156494,0.002527,0.097595,-0.027420,0.039185,0.063965,0.220093,0.029556,-0.115417]', '[0.017029,0.008209,-0.037292,0.218262,0.066895,0.142944,-0.032501,-0.015961,-0.097229,-0.095398,-0.065186,-0.048401,0.000182,-0.118896,-0.036743,0.041534,-0.122742,0.118591,0.140869,0.009567,-0.059875,0.007156,-0.098999,-0.044861,0.000140,0.096985,-0.149658,0.002346,0.018112,0.052338,-0.046265,0.119690,-0.048737,0.001713,0.072937,-0.079346,-0.012535,0.032623,0.026627,0.034973,0.053528,-0.022110,0.026733,0.060089,-0.116516,-0.043518,-0.043488,-0.044159,0.157715,-0.030762,-0.019791,-0.052338,0.197876,-0.002966,-0.009422,-0.065125,0.061096,-0.001552,0.113220,-0.085083,0.112976,-0.037415,-0.020096,-0.104492,-0.078430,0.051971,-0.040314,0.006413,0.120361,-0.072876,-0.048584,-0.091797,0.079041,0.094971,0.072144,0.093323,-0.007469,-0.046417,0.023453,0.113220,-0.029449,0.015457,0.018341,0.076111,-0.041443,-0.023071,0.064941,-0.119324,0.003418,-0.183472,0.017746,0.037506,-0.092468,-0.247925,0.035217,0.042206,-0.043060,0.049866,-0.071533,0.055115,0.087463,-0.107849,-0.105774,-0.088013,0.138794,0.133667,-0.105591,0.080017,-0.291260,0.065918,-0.010307,0.137695,0.077942,0.031372,-0.031494,-0.066772,-0.184082,0.121826,0.027359,-0.025604,-0.125244,0.035828,0.082153,0.065979,0.053650,0.204834,0.141479,-0.093140]')";
    await rdbStoreVector.execute(sqlInsert1);

    let sqlInsert2 = "INSERT INTO vector (fileid, filename_text, filename, keywords) VALUES ('1', '运动直播场景 (003)', '[-0.003141,-0.063965,0.010849,0.195190,-0.035919,0.008873,-0.073975,-0.051788,-0.065979,0.023376,0.004238,-0.077698,0.015045,-0.103027,0.076721,0.048279,-0.010628,0.049225,0.097290,0.110535,-0.062927,-0.033447,-0.081116,-0.075378,0.129883,-0.050323,-0.068604,-0.053894,0.007980,-0.032928,-0.126587,0.077515,-0.164429,-0.035339,0.124451,-0.038025,0.070129,0.049622,-0.016220,-0.088257,0.062744,-0.087097,0.068909,0.020096,0.003986,-0.050323,-0.062622,0.013992,0.213867,-0.041626,0.049622,0.052887,0.203613,0.114624,-0.074097,-0.079468,0.065613,0.131348,0.092529,-0.015388,0.030746,-0.002514,0.006256,-0.049622,0.008621,-0.047821,-0.050812,-0.119690,-0.014870,-0.007214,-0.033417,-0.141357,0.152954,0.018585,-0.082397,-0.047943,0.085571,0.030441,0.066162,0.094727,-0.047882,0.110535,0.047363,0.182983,-0.009979,-0.005951,0.063721,-0.027802,0.057617,-0.182739,0.082153,0.031738,-0.141968,-0.257568,-0.087891,0.040833,-0.032959,-0.003309,-0.085022,-0.030136,0.058167,-0.210693,-0.127441,-0.097961,0.133301,0.144897,-0.106506,-0.057770,-0.069336,0.049774,0.012436,0.123352,0.086914,0.090576,0.051117,-0.052094,-0.049744,0.042450,-0.074707,-0.174072,0.016159,0.088928,-0.064331,0.046722,0.072205,0.222412,0.021011,-0.087830]', '[0.017029,0.008209,-0.037292,0.218262,0.066895,0.142944,-0.032501,-0.015961,-0.097229,-0.095398,-0.065186,-0.048401,0.000182,-0.118896,-0.036743,0.041534,-0.122742,0.118591,0.140869,0.009567,-0.059875,0.007156,-0.098999,-0.044861,0.000140,0.096985,-0.149658,0.002346,0.018112,0.052338,-0.046265,0.119690,-0.048737,0.001713,0.072937,-0.079346,-0.012535,0.032623,0.026627,0.034973,0.053528,-0.022110,0.026733,0.060089,-0.116516,-0.043518,-0.043488,-0.044159,0.157715,-0.030762,-0.019791,-0.052338,0.197876,-0.002966,-0.009422,-0.065125,0.061096,-0.001552,0.113220,-0.085083,0.112976,-0.037415,-0.020096,-0.104492,-0.078430,0.051971,-0.040314,0.006413,0.120361,-0.072876,-0.048584,-0.091797,0.079041,0.094971,0.072144,0.093323,-0.007469,-0.046417,0.023453,0.113220,-0.029449,0.015457,0.018341,0.076111,-0.041443,-0.023071,0.064941,-0.119324,0.003418,-0.183472,0.017746,0.037506,-0.092468,-0.247925,0.035217,0.042206,-0.043060,0.049866,-0.071533,0.055115,0.087463,-0.107849,-0.105774,-0.088013,0.138794,0.133667,-0.105591,0.080017,-0.291260,0.065918,-0.010307,0.137695,0.077942,0.031372,-0.031494,-0.066772,-0.184082,0.121826,0.027359,-0.025604,-0.125244,0.035828,0.082153,0.065979,0.053650,0.204834,0.141479,-0.093140]')";
    await rdbStoreVector.execute(sqlInsert2);

    console.info("Vector data inserted");
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error("insertVectorData failed: " + err.code + ", " + err.message);
    throw err as Error;
  }
}

async function insertInvertedIndexData(): Promise<void> {
  if (!rdbStoreInvIdx) {
    console.error("Inverted index database not initialized");
    return;
  }

  try {
    await rdbStoreInvIdx.execute('DELETE FROM files');

    let sqlInsert1 = "INSERT INTO files (fileid, filename, keywords) VALUES ('0', '运动直播场景', '运动,相机,直播')";
    await rdbStoreInvIdx.execute(sqlInsert1);

    let sqlInsert2 = "INSERT INTO files (fileid, filename, keywords) VALUES ('1', '运动直播场景 (003)', '运动,相机,直播')";
    await rdbStoreInvIdx.execute(sqlInsert2);

    console.info("Inverted index data inserted");
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error("insertInvertedIndexData failed: " + err.code + ", " + err.message);
    throw err as Error;
  }
}

export async function initAllDatabases(context: Context): Promise<void> {
  try {
    await initVectorDatabase(context);
    await initInvertedIndexDatabase(context);
    await insertVectorData();
    await insertInvertedIndexData();
    
    console.info("All databases initialized successfully");
  } catch (error) {
    let err: BusinessError = error as BusinessError;
    console.error("initAllDatabases failed: " + err.code + ", " + err.message);
    throw err as Error;
  }
}