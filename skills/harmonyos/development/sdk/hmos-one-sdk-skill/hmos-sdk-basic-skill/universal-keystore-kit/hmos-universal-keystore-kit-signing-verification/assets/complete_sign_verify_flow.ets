/*
 * 完整的签名验签流程示例
 * 包含密钥生成、签名、验签、密钥删除的完整生命周期管理
 * 支持多种算法选择和错误处理
 */
import { huks } from '@kit.UniversalKeystoreKit';
import { BusinessError } from '@kit.BasicServicesKit';

enum SignAlgorithm {
  ECC256_SHA256 = 'ECC256_SHA256',
  SM2_SM3 = 'SM2_SM3',
  RSA2048_SHA256_PSS = 'RSA2048_SHA256_PSS',
  RSA2048_SHA256_PKCS1 = 'RSA2048_SHA256_PKCS1'
}

function stringToUint8Array(str: string): Uint8Array {
  let arr: number[] = [];
  for (let i = 0; i < str.length; ++i) {
    arr.push(str.charCodeAt(i));
  }
  return new Uint8Array(arr);
}

function uint8ArrayToString(fileData: Uint8Array): string {
  let dataString = '';
  for (let i = 0; i < fileData.length; i++) {
    dataString += String.fromCharCode(fileData[i]);
  }
  return dataString;
}

function getAlgorithmConfig(algorithm: SignAlgorithm): {
  generate: Array<huks.HuksParam>,
  sign: Array<huks.HuksParam>,
  verify: Array<huks.HuksParam>
} {
  switch (algorithm) {
    case SignAlgorithm.ECC256_SHA256:
      return {
        generate: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_ECC
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        sign: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_ECC
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        verify: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_ECC
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }]
      };
    
    case SignAlgorithm.SM2_SM3:
      return {
        generate: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_SM2
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SM3
        }],
        sign: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_SM2
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SM3
        }],
        verify: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_SM2
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SM3
        }]
      };
    
    case SignAlgorithm.RSA2048_SHA256_PSS:
      return {
        generate: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PSS
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        sign: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PSS
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        verify: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PSS
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }]
      };
    
    case SignAlgorithm.RSA2048_SHA256_PKCS1:
      return {
        generate: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PKCS1_V1_5
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        sign: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PKCS1_V1_5
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }],
        verify: [{
          tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
          value: huks.HuksKeyAlg.HUKS_ALG_RSA
        }, {
          tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
          value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
        }, {
          tag: huks.HuksTag.HUKS_TAG_PURPOSE,
          value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
        }, {
          tag: huks.HuksTag.HUKS_TAG_PADDING,
          value: huks.HuksKeyPadding.HUKS_PADDING_PKCS1_V1_5
        }, {
          tag: huks.HuksTag.HUKS_TAG_DIGEST,
          value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
        }]
      };
    
    default:
      throw new Error(`不支持的算法: ${algorithm}`);
  }
}

async function generateKey(keyAlias: string, algorithm: SignAlgorithm): Promise<void> {
  console.info(`[步骤1] 生成密钥: ${keyAlias}, 算法: ${algorithm}`);
  try {
    let config = getAlgorithmConfig(algorithm);
    let options: huks.HuksOptions = {
      properties: config.generate
    };
    await huks.generateKeyItem(keyAlias, options);
    console.info(`密钥生成成功`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`密钥生成失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

// 签名：调用initSession初始化密钥会话获取handle，调用finishSession结束会话获取签名signature
async function sign(keyAlias: string, plaintext: string, algorithm: SignAlgorithm): Promise<Uint8Array> {
  console.info(`[步骤2] 执行签名: ${keyAlias}`);
  let handle: number;
  try {
    let config = getAlgorithmConfig(algorithm);
    let options: huks.HuksOptions = {
      properties: config.sign,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`签名会话初始化成功, handle: ${handle}`);

    let result = await huks.finishSession(handle, options);
    let signature = result.outData as Uint8Array;
    console.info(`签名成功, 签名长度: ${signature.length}字节`);
    
    return signature;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`签名失败: ${err.code}, ${err.message}`);
    if (handle !== undefined) {
      try {
        await huks.abortSession(handle, { properties: [] });
      } catch (abortErr) {
        console.warn(`终止会话失败`);
      }
    }
    throw error;
  }
}

// 验签：调用initSession初始化会话，调用updateSession更新会话，调用finishSession结束会话验证签名
async function verify(
  keyAlias: string, 
  plaintext: string, 
  signature: Uint8Array,
  algorithm: SignAlgorithm
): Promise<boolean> {
  console.info(`[步骤3] 执行验签: ${keyAlias}`);
  let handle: number;
  try {
    let config = getAlgorithmConfig(algorithm);
    let options: huks.HuksOptions = {
      properties: config.verify,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`验签会话初始化成功, handle: ${handle}`);

    await huks.updateSession(handle, options);
    console.info(`验签更新成功`);

    options.inData = signature;
    await huks.finishSession(handle, options);
    console.info(`验签成功`);
    
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`验签失败: ${err.code}, ${err.message}`);
    if (handle !== undefined) {
      try {
        await huks.abortSession(handle, { properties: [] });
      } catch (abortErr) {
        console.warn(`终止会话失败`);
      }
    }
    return false;
  }
}

// 密钥废弃不用时，需要调用deleteKeyItem删除密钥
async function deleteKey(keyAlias: string): Promise<void> {
  console.info(`[步骤4] 删除密钥: ${keyAlias}`);
  try {
    let emptyOptions: huks.HuksOptions = {
      properties: []
    };
    await huks.deleteKeyItem(keyAlias, emptyOptions);
    console.info(`密钥删除成功`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`密钥删除失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

function handleHuksError(error: BusinessError): string {
  switch (error.code) {
    case 401:
      return '参数错误：必填参数缺失或参数类型不正确';
    case 801:
      return 'API不支持：请检查设备API版本';
    case 12000001:
      return '算法模式不支持：请使用支持的算法组合';
    case 12000002:
      return '算法参数缺失：请补充必要的算法参数';
    case 12000003:
      return '算法参数无效：请检查参数值是否正确';
    case 12000011:
      return '密钥不存在：请先生成或导入密钥';
    case 12000012:
      return '设备环境异常：请检查设备安全环境';
    case 12000014:
      return '内存不足：请清理内存或重启应用';
    case 12000017:
      return '密钥别名已存在：请使用不同别名或先删除现有密钥';
    default:
      return `未知错误: ${error.code}, ${error.message}`;
  }
}

async function completeSignVerifyFlow(
  keyAlias: string,
  plaintext: string,
  algorithm: SignAlgorithm
): Promise<{
  success: boolean,
  signature?: Uint8Array,
  verifyResult?: boolean,
  error?: string,
  executionTime: number
}> {
  const startTime = Date.now();
  console.info(`\n===== 开始完整签名验签流程 =====`);
  console.info(`密钥别名: ${keyAlias}`);
  console.info(`算法: ${algorithm}`);
  console.info(`待签名数据: ${plaintext}`);
  
  try {
    await generateKey(keyAlias, algorithm);
    
    let signatureData = await sign(keyAlias, plaintext, algorithm);
    
    let verifyResult = await verify(keyAlias, plaintext, signatureData, algorithm);
    
    await deleteKey(keyAlias);
    
    const endTime = Date.now();
    console.info(`\n===== 流程执行成功 =====`);
    console.info(`执行时间: ${endTime - startTime}ms`);
    
    return {
      success: true,
      signature: signatureData,
      verifyResult: verifyResult,
      executionTime: endTime - startTime
    };
  } catch (error) {
    const err = error as BusinessError;
    const errorMsg = handleHuksError(err);
    console.error(`\n===== 流程执行失败 =====`);
    console.error(`错误: ${errorMsg}`);
    
    try {
      await deleteKey(keyAlias);
    } catch (deleteErr) {
      console.warn('清理密钥失败');
    }
    
    const endTime = Date.now();
    return {
      success: false,
      error: errorMsg,
      executionTime: endTime - startTime
    };
  }
}

async function runAllAlgorithmTests(): Promise<void> {
  console.info('\n\n====== 开始所有算法测试 ======\n');
  
  const testCases = [
    { alias: 'test_ecc256', algorithm: SignAlgorithm.ECC256_SHA256, data: 'ECC256测试数据' },
    { alias: 'test_sm2', algorithm: SignAlgorithm.SM2_SM3, data: 'SM2测试数据' },
    { alias: 'test_rsa_pss', algorithm: SignAlgorithm.RSA2048_SHA256_PSS, data: 'RSA PSS测试数据' },
    { alias: 'test_rsa_pkcs1', algorithm: SignAlgorithm.RSA2048_SHA256_PKCS1, data: 'RSA PKCS1测试数据' }
  ];
  
  let successCount = 0;
  let failCount = 0;
  
  for (const testCase of testCases) {
    console.info(`\n----- 测试算法: ${testCase.algorithm} -----`);
    let result = await completeSignVerifyFlow(
      testCase.alias,
      testCase.data,
      testCase.algorithm
    );
    
    if (result.success) {
      successCount++;
      console.info(`✓ ${testCase.algorithm} 测试成功`);
    } else {
      failCount++;
      console.error(`✗ ${testCase.algorithm} 测试失败: ${result.error}`);
    }
  }
  
  console.info('\n====== 所有测试完成 ======');
  console.info(`成功: ${successCount}个, 失败: ${failCount}个`);
}

export { 
  completeSignVerifyFlow, 
  runAllAlgorithmTests,
  SignAlgorithm 
};
