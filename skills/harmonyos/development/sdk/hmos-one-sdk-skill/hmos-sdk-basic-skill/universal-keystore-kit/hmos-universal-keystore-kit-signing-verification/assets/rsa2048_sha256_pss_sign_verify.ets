/*
 * RSA2048/SHA256/PSS签名验签完整示例
 * 密钥算法：RSA2048
 * 摘要算法：SHA256
 * 填充模式：PSS
 * 适用场景：高安全性签名、数字证书
 */
import { huks } from '@kit.UniversalKeystoreKit';
import { BusinessError } from '@kit.BasicServicesKit';

let keyAlias = 'test_rsa2048_pss_key';
let handle: number;
let signature: Uint8Array;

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

function getRsaGenerateProperties(): Array<huks.HuksParam> {
  return [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_RSA
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | 
           huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_PSS
  }, {
    tag: huks.HuksTag.HUKS_TAG_DIGEST,
    value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
  }];
}

function getRsaSignProperties(): Array<huks.HuksParam> {
  return [{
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
  }];
}

function getRsaVerifyProperties(): Array<huks.HuksParam> {
  return [{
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
  }];
}

async function generateRsaKey(keyAlias: string): Promise<void> {
  console.info(`开始生成RSA2048密钥: ${keyAlias}`);
  try {
    let genProperties = getRsaGenerateProperties();
    let options: huks.HuksOptions = {
      properties: genProperties
    };
    await huks.generateKeyItem(keyAlias, options);
    console.info(`RSA2048密钥生成成功`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`RSA密钥生成失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

// 签名：调用initSession初始化密钥会话获取handle，调用finishSession结束会话获取签名signature
async function sign(keyAlias: string, plaintext: string): Promise<Uint8Array> {
  try {
    let signProperties = getRsaSignProperties();
    let options: huks.HuksOptions = {
      properties: signProperties,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`RSA签名会话初始化成功, handle: ${handle}`);

    let result = await huks.finishSession(handle, options);
    signature = result.outData as Uint8Array;
    console.info(`RSA签名成功, 签名长度: ${signature.length}字节（预期256字节）`);
    
    return signature;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`RSA签名失败: ${err.code}, ${err.message}`);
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
  signature: Uint8Array
): Promise<boolean> {
  try {
    let verifyProperties = getRsaVerifyProperties();
    let options: huks.HuksOptions = {
      properties: verifyProperties,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`RSA验签会话初始化成功, handle: ${handle}`);

    await huks.updateSession(handle, options);
    console.info(`RSA验签更新成功`);

    options.inData = signature;
    await huks.finishSession(handle, options);
    console.info(`RSA验签成功`);
    
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`RSA验签失败: ${err.code}, ${err.message}`);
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
async function deleteRsaKey(keyAlias: string): Promise<void> {
  console.info(`开始删除RSA密钥: ${keyAlias}`);
  try {
    let emptyOptions: huks.HuksOptions = {
      properties: []
    };
    await huks.deleteKeyItem(keyAlias, emptyOptions);
    console.info(`RSA密钥删除成功`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`RSA密钥删除失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

async function rsa2048Sha256PssSignVerifyTest(): Promise<void> {
  console.info('===== RSA2048/SHA256/PSS 签名验签测试开始 =====');
  
  try {
    let plaintext = 'RSA签名验签测试数据';
    console.info(`待签名数据: ${plaintext}`);
    
    await generateRsaKey(keyAlias);
    
    let signatureData = await sign(keyAlias, plaintext);
    console.info(`签名数据长度: ${signatureData.length}字节`);
    
    if (signatureData.length !== 256) {
      console.warn(`签名长度异常: 预期256字节，实际${signatureData.length}字节`);
    }
    
    let verifyResult = await verify(keyAlias, plaintext, signatureData);
    console.info(`验签结果: ${verifyResult ? '成功' : '失败'}`);
    
    if (!verifyResult) {
      throw new Error('验签失败，数据完整性验证未通过');
    }
    
    await deleteRsaKey(keyAlias);
    
    console.info('===== RSA2048/SHA256/PSS 签名验签测试完成 =====');
  } catch (error) {
    console.error('测试执行失败:', error);
    try {
      await deleteRsaKey(keyAlias);
    } catch (deleteErr) {
      console.warn('清理密钥失败');
    }
  }
}

export { rsa2048Sha256PssSignVerifyTest };
