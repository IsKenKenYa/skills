/*
 * AES/CCM/NoPadding 加解密示例（ArkTS，Promise 异步）
 * 算法规格：AES-128、分组模式 CCM、填充模式 NoPadding。
 * 加密：NONCE、AAD 可选，可通过 HUKS_TAG_AE_TAG_LEN 指定 AEAD 长度（支持 4/6/8/10/12/14/16）。
 * 解密：AAD 可选，NONCE、AEAD 必选。
 * API 版本：22+
 * 依赖：import { huks } from '@kit.UniversalKeystoreKit';
 *       import { cryptoFramework } from '@kit.CryptoArchitectureKit';
 *       import { BusinessError } from '@kit.BasicServicesKit';
 */

import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';

let aesKeyAlias = 'test_aesCcmKeyAlias';
let handle: number;
let plainText = '123456';
let cipherData: Uint8Array;
let AAD = '1234567890123456';  // AAD（加密可选，解密可选）
let NONCE = cryptoFramework.createRandom().generateRandomSync(12).data;  // NONCE（7-13 字节，加密可选，解密必选）
let aeadTagLen = 14;  // AEAD TAG 长度（支持 4/6/8/10/12/14/16）

// 转换函数
function stringToUint8Array(str: string): Uint8Array {
  let arr: number[] = new Array();
  for (let i = 0, j = str.length; i < j; ++i) {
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

// 密钥生成参数配置
function getAesGenerateProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT |
      huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }];
  return properties;
}

// 加密参数配置(AES/CCM/NoPadding)
function getAesCcmEncryptProperties(): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_NONE
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_CCM
  }, {
    tag: huks.HuksTag.HUKS_TAG_NONCE,
    value: NONCE  // 可选参数
  }, {
    tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA,
    value: stringToUint8Array(AAD)  // 可选参数
  }, {
    tag: huks.HuksTag.HUKS_TAG_AE_TAG_LEN,
    value: aeadTagLen  // AEAD 长度（支持 4/6/8/10/12/14/16）
  }];
  return properties;
}

// 解密参数配置
function getAesCcmDecryptProperties(cipherData: Uint8Array): huks.HuksParam[] {
  let properties: huks.HuksParam[] = [{
    tag: huks.HuksTag.HUKS_TAG_ALGORITHM,
    value: huks.HuksKeyAlg.HUKS_ALG_AES
  }, {
    tag: huks.HuksTag.HUKS_TAG_KEY_SIZE,
    value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
  }, {
    tag: huks.HuksTag.HUKS_TAG_PURPOSE,
    value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
  }, {
    tag: huks.HuksTag.HUKS_TAG_PADDING,
    value: huks.HuksKeyPadding.HUKS_PADDING_NONE
  }, {
    tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE,
    value: huks.HuksCipherMode.HUKS_MODE_CCM
  }, {
    tag: huks.HuksTag.HUKS_TAG_NONCE,
    value: NONCE  // 必须与加密时一致
  }, {
    tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA,
    value: stringToUint8Array(AAD)  // 必须与加密时一致
  }, {
    tag: huks.HuksTag.HUKS_TAG_AE_TAG,
    value: cipherData.slice(cipherData.length - aeadTagLen)  // 必选:从密文末尾提取
  }, {
    tag: huks.HuksTag.HUKS_TAG_AE_TAG_LEN,
    value: aeadTagLen  // AEAD 长度（支持 4/6/8/10/12/14/16）
  }];
  return properties;
}

// 生成密钥
async function generateAesKey(): Promise<void> {
  let genProperties = getAesGenerateProperties();
  let options: huks.HuksOptions = {
    properties: genProperties
  }
  await huks.generateKeyItem(aesKeyAlias, options)
    .then(() => {
      console.info(`promise: generate AES Key success`);
    }).catch((error: BusinessError) => {
      console.error(`promise: generate AES Key failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
}

// 加密数据
async function encryptData(): Promise<void> {
  let encryptProperties = getAesCcmEncryptProperties();
  let options: huks.HuksOptions = {
    properties: encryptProperties,
    inData: stringToUint8Array(plainText)
  }
  // 步骤3.1: 初始化会话,获取handle
  await huks.initSession(aesKeyAlias, options)
    .then((data) => {
      handle = data.handle;
    }).catch((error: BusinessError) => {
      console.error(`promise: init EncryptDataCcm failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
  // 步骤3.2: 结束会话,获取加密密文
  await huks.finishSession(handle, options)
    .then((data) => {
      console.info(`promise: encrypt data success, data is ` + uint8ArrayToString(data.outData as Uint8Array));
      cipherData = data.outData as Uint8Array;
    }).catch((error: BusinessError) => {
      console.error(`promise: encrypt data failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
}

// 解密数据
async function decryptData(): Promise<void> {
  let decryptOptions = getAesCcmDecryptProperties(cipherData)
  let options: huks.HuksOptions = {
    properties: decryptOptions,
    inData: cipherData.slice(0, cipherData.length - aeadTagLen)  // 去掉末尾 AEAD TAG 后的密文主体
  }
  // 步骤4.1: 初始化会话
  await huks.initSession(aesKeyAlias, options)
    .then((data) => {
      handle = data.handle;
    }).catch((error: BusinessError) => {
      console.error(`promise: init DecryptDataCcm failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
  // 步骤4.2: 结束会话,获取解密结果
  await huks.finishSession(handle, options)
    .then((data) => {
      console.info(`promise: decrypt data success, data is ` + uint8ArrayToString(data.outData as Uint8Array));
    }).catch((error: BusinessError) => {
      console.error(`promise: decrypt data failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
}

// 删除密钥
async function deleteKey(): Promise<void> {
  let emptyOptions: huks.HuksOptions = {
    properties: []
  }
  // huks.deleteKeyItem: 删除指定密钥
  await huks.deleteKeyItem(aesKeyAlias, emptyOptions)
    .then(() => {
      console.info(`promise: delete data success`);
    }).catch((error: BusinessError) => {
      console.error(`promise: delete data failed, errCode : ${error.code}, errMsg : ${error.message}`);
      throw error;
    })
}

// 完整流程示例
async function testAesCcmCipher(): Promise<void> {
  try {
    // 1. 生成密钥
    await generateAesKey();
    // 2. 加密数据
    await encryptData();
    // 3. 解密数据
    await decryptData();
    // 4. 删除密钥(可选,根据需求)
    await deleteKey();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`testAesCcmCipher failed, errCode : ${err.code}, errMsg : ${err.message}`);
  }
}
