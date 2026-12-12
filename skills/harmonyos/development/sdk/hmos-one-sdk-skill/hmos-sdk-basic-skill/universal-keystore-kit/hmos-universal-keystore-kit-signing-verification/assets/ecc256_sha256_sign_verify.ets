/*
 * ECC256/SHA256签名验签完整示例
 * 密钥算法：ECC256
 * 摘要算法：SHA256
 * 适用场景：数据完整性验证、身份认证
 */
import { huks } from '@kit.UniversalKeystoreKit';
import { BusinessError } from '@kit.BasicServicesKit';

let keyAlias = 'test_ecc256_key';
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

function getEccGenerateProperties(): Array<huks.HuksParam> {
  return [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_ECC
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_ECC_KEY_SIZE_256
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_SIGN | 
           huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_VERIFY
  }, {
    tag: huks.HuksTag.HUKS_TAG_DIGEST,
    value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256
  }];
}

function getEccSignProperties(): Array<huks.HuksParam> {
  return [{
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
  }];
}

function getEccVerifyProperties(): Array<huks.HuksParam> {
  return [{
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
  }];
}

async function generateEccKey(keyAlias: string): Promise<void> {
  try {
    let genProperties = getEccGenerateProperties();
    let options: huks.HuksOptions = {
      properties: genProperties
    };
    await huks.generateKeyItem(keyAlias, options);
    console.info(`ECC密钥生成成功: ${keyAlias}`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`ECC密钥生成失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

// 签名：调用initSession初始化密钥会话获取handle，调用finishSession结束会话获取签名signature
async function sign(keyAlias: string, plaintext: string): Promise<Uint8Array> {
  try {
    let signProperties = getEccSignProperties();
    let options: huks.HuksOptions = {
      properties: signProperties,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`签名会话初始化成功, handle: ${handle}`);

    let result = await huks.finishSession(handle, options);
    signature = result.outData as Uint8Array;
    console.info(`签名成功, 签名长度: ${signature.length}字节`);
    console.info(`签名数据: ${uint8ArrayToString(signature)}`);
    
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
  signature: Uint8Array
): Promise<boolean> {
  try {
    let verifyProperties = getEccVerifyProperties();
    let options: huks.HuksOptions = {
      properties: verifyProperties,
      inData: stringToUint8Array(plaintext)
    };

    let sessionHandle = await huks.initSession(keyAlias, options);
    handle = sessionHandle.handle;
    console.info(`验签会话初始化成功, handle: ${handle}`);

    await huks.updateSession(handle, options);
    console.info(`验签更新成功`);

    options.inData = signature;
    await huks.finishSession(handle, options);
    console.info(`验签成功: 数据完整性验证通过`);
    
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
async function deleteEccKey(keyAlias: string): Promise<void> {
  try {
    let emptyOptions: huks.HuksOptions = {
      properties: []
    };
    await huks.deleteKeyItem(keyAlias, emptyOptions);
    console.info(`密钥删除成功: ${keyAlias}`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`密钥删除失败: ${err.code}, ${err.message}`);
    throw error;
  }
}

async function ecc256Sha256SignVerifyTest(): Promise<void> {
  console.info('===== ECC256/SHA256 签名验签测试开始 =====');
  
  try {
    let plaintext = '这是待签名的测试数据';
    console.info(`待签名数据: ${plaintext}`);
    
    await generateEccKey(keyAlias);
    
    let signatureData = await sign(keyAlias, plaintext);
    console.info(`签名数据长度: ${signatureData.length}字节`);
    
    let verifyResult = await verify(keyAlias, plaintext, signatureData);
    console.info(`验签结果: ${verifyResult ? '成功' : '失败'}`);
    
    await deleteEccKey(keyAlias);
    
    console.info('===== ECC256/SHA256 签名验签测试完成 =====');
  } catch (error) {
    console.error('测试执行失败:', error);
    try {
      await deleteEccKey(keyAlias);
    } catch (deleteErr) {
      console.warn('清理密钥失败');
    }
  }
}

export { ecc256Sha256SignVerifyTest };
