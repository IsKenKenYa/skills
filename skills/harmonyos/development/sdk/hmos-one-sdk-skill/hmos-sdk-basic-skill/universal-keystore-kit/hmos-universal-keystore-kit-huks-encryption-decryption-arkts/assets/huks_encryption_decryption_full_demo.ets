/*
 * HUKS 加解密综合示例（ArkTS）—— 最小可运行 Demo
 * 演示 AES/CBC/PKCS7、AES/GCM、AES/CCM、RSA/PKCS1_V1_5、RSA/OAEP/SHA256、SM2 六种算法规格的加解密流程。
 * 统一封装：生成密钥 -> 加密 -> 解密 -> 删除密钥，并对错误码集中处理。
 * 运行环境：HarmonyOS，API 22+（CCM 需要 22+，其余 8+/11+）。
 * 依赖 Kit：@kit.UniversalKeystoreKit、@kit.CryptoArchitectureKit、@kit.BasicServicesKit
 *
 * 各算法规格完整实现见同目录下单独文件：
 * - aes_cbc_pkcs7_encryption_decryption.ets
 * - aes_gcm_nopadding_encryption_decryption.ets
 * - aes_ccm_nopadding_encryption_decryption.ets
 * - rsa_ecb_pkcs1_v1_5_encryption_decryption.ets
 * - rsa_ecb_oaep_sha256_encryption_decryption.ets
 * - sm2_encryption_decryption.ets
 */

import { huks } from '@kit.UniversalKeystoreKit';
import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { BusinessError } from '@kit.BasicServicesKit';

type AlgSpec = 'AES_CBC_PKCS7' | 'AES_GCM' | 'AES_CCM' | 'RSA_PKCS1' | 'RSA_OAEP' | 'SM2';

// 转换函数
function stringToUint8Array(str: string): Uint8Array {
  let arr: number[] = [];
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
function buildGenerateProperties(spec: AlgSpec, iv: Uint8Array, nonce: Uint8Array, aad: Uint8Array,
  aeadTagLen: number): huks.HuksParam[] {
  switch (spec) {
    case 'AES_CBC_PKCS7':
    case 'AES_GCM':
    case 'AES_CCM':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE,
        value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
      }];
    case 'RSA_PKCS1':
    case 'RSA_OAEP':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_RSA
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE,
        value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
      }];
    case 'SM2':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_SM2
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE,
        value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT | huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT
      }];
    default:
      return [];
  }
}

// 加密参数配置
function buildEncryptProperties(spec: AlgSpec, iv: Uint8Array, nonce: Uint8Array, aad: Uint8Array,
  aeadTagLen: number): huks.HuksParam[] {
  switch (spec) {
    case 'AES_CBC_PKCS7':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_PKCS7
      }, {
        tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_CBC
      }, {
        tag: huks.HuksTag.HUKS_TAG_IV, value: iv
      }];
    case 'AES_GCM':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE
      }, {
        tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_GCM
      }, {
        tag: huks.HuksTag.HUKS_TAG_NONCE, value: nonce
      }, {
        tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA, value: aad
      }];
    case 'AES_CCM':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_AES
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_AES_KEY_SIZE_128
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_NONE
      }, {
        tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_CCM
      }, {
        tag: huks.HuksTag.HUKS_TAG_NONCE, value: nonce
      }, {
        tag: huks.HuksTag.HUKS_TAG_ASSOCIATED_DATA, value: aad
      }, {
        tag: huks.HuksTag.HUKS_TAG_AE_TAG_LEN, value: aeadTagLen
      }];
    case 'RSA_PKCS1':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_RSA
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_PKCS1_V1_5
      }, {
        tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_ECB
      }, {
        tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_NONE
      }];
    case 'RSA_OAEP':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_RSA
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_RSA_KEY_SIZE_2048
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_PADDING, value: huks.HuksKeyPadding.HUKS_PADDING_OAEP
      }, {
        tag: huks.HuksTag.HUKS_TAG_BLOCK_MODE, value: huks.HuksCipherMode.HUKS_MODE_ECB
      }, {
        tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SHA256  // OAEP 摘要（支持 SHA256/SHA384/SHA512）
      }];
    case 'SM2':
      return [{
        tag: huks.HuksTag.HUKS_TAG_ALGORITHM, value: huks.HuksKeyAlg.HUKS_ALG_SM2
      }, {
        tag: huks.HuksTag.HUKS_TAG_KEY_SIZE, value: huks.HuksKeySize.HUKS_SM2_KEY_SIZE_256
      }, {
        tag: huks.HuksTag.HUKS_TAG_PURPOSE, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_ENCRYPT
      }, {
        tag: huks.HuksTag.HUKS_TAG_DIGEST, value: huks.HuksKeyDigest.HUKS_DIGEST_SM3  // SM2 必须使用 SM3 摘要
      }];
    default:
      return [];
  }
}

// 解密参数配置
function buildDecryptProperties(spec: AlgSpec, iv: Uint8Array, nonce: Uint8Array, aad: Uint8Array,
  cipherData: Uint8Array, aeadTagLen: number): huks.HuksParam[] {
  let encProps = buildEncryptProperties(spec, iv, nonce, aad, aeadTagLen);
  return encProps.map((p: huks.HuksParam): huks.HuksParam => {
    if (p.tag === huks.HuksTag.HUKS_TAG_PURPOSE) {
      return { tag: p.tag, value: huks.HuksKeyPurpose.HUKS_KEY_PURPOSE_DECRYPT };
    }
    return p;
  }).concat(spec === 'AES_GCM' ? [{
    tag: huks.HuksTag.HUKS_TAG_AE_TAG,
    value: cipherData.slice(cipherData.length - 16)
  }] : spec === 'AES_CCM' ? [{
    tag: huks.HuksTag.HUKS_TAG_AE_TAG,
    value: cipherData.slice(cipherData.length - aeadTagLen)
  }, {
    tag: huks.HuksTag.HUKS_TAG_AE_TAG_LEN,
    value: aeadTagLen
  }] : []);
}

// 错误码集中映射（参考 SUB_SKILL.md 错误码表）
function describeError(error: BusinessError): string {
  switch (error.code) {
    case 12000001: return '不支持的功能/特性';
    case 12000002: return '缺少密钥算法参数';
    case 12000003: return '无效密钥算法参数';
    case 12000006: return '算法库操作失败';
    case 12000011: return '目标对象不存在（密钥未生成或已删除）';
    case 12000017: return '同名密钥已存在';
    default: return error.message;
  }
}

async function runCipherDemo(spec: AlgSpec, keyAlias: string, plain: string): Promise<void> {
  let iv = cryptoFramework.createRandom().generateRandomSync(12).data;
  let nonce = cryptoFramework.createRandom().generateRandomSync(12).data;
  let aad = stringToUint8Array('1234567890123456');
  let aeadTagLen = 14;
  let handle: number;
  let cipherData: Uint8Array;

  console.info(`===== [${spec}] 开始 =====`);
  try {
    // 生成密钥
    let genProps = buildGenerateProperties(spec, iv, nonce, aad, aeadTagLen);
    await huks.generateKeyItem(keyAlias, { properties: genProps });
    console.info(`[${spec}] 生成密钥成功`);

    let encProps = buildEncryptProperties(spec, iv, nonce, aad, aeadTagLen);
    let encOpts: huks.HuksOptions = { properties: encProps, inData: stringToUint8Array(plain) };
    // 步骤3.1: 初始化会话,获取handle
    let initRes = await huks.initSession(keyAlias, encOpts);
    handle = initRes.handle;
    // 步骤3.2: 结束会话,获取加密密文
    let finRes = await huks.finishSession(handle, encOpts);
    cipherData = finRes.outData as Uint8Array;
    console.info(`[${spec}] 加密成功，密文: ${uint8ArrayToString(cipherData)}`);

    // inData: 去掉末尾 AEAD TAG 后的密文主体（GCM 16 字节 / CCM aeadTagLen）
    let cipherInput = (spec === 'AES_GCM') ? cipherData.slice(0, cipherData.length - 16) :
      (spec === 'AES_CCM') ? cipherData.slice(0, cipherData.length - aeadTagLen) : cipherData;
    let decProps = buildDecryptProperties(spec, iv, nonce, aad, cipherData, aeadTagLen);
    let decOpts: huks.HuksOptions = { properties: decProps, inData: cipherInput };
    // 步骤4.1: 初始化会话
    let initRes2 = await huks.initSession(keyAlias, decOpts);
    handle = initRes2.handle;
    // 步骤4.2: 结束会话,获取解密结果
    let finRes2 = await huks.finishSession(handle, decOpts);
    console.info(`[${spec}] 解密成功，明文: ${uint8ArrayToString(finRes2.outData as Uint8Array)}`);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`[${spec}] 失败 errCode=${err.code} (${describeError(err)})`);
    throw err;
  } finally {
    try {
      // huks.deleteKeyItem: 删除指定密钥
      await huks.deleteKeyItem(keyAlias, { properties: [] });
      console.info(`[${spec}] 删除密钥成功`);
    } catch (e) {
      console.warn(`[${spec}] 删除密钥失败`);
    }
  }
}

// 完整流程示例
async function main(): Promise<void> {
  const cases: Array<[AlgSpec, string, string]> = [
    ['AES_CBC_PKCS7', 'demo_aes_cbc', 'HelloHUKS'],
    ['AES_GCM', 'demo_aes_gcm', 'HelloHUKS'],
    ['AES_CCM', 'demo_aes_ccm', 'HelloHUKS'],
    ['RSA_PKCS1', 'demo_rsa_pkcs1', 'HelloHUKS'],
    ['RSA_OAEP', 'demo_rsa_oaep', 'HelloHUKS'],
    ['SM2', 'demo_sm2', 'HelloHUKS']
  ];
  for (const [spec, alias, plain] of cases) {
    try {
      await runCipherDemo(spec, alias, plain);
    } catch (error) {
      let err = error as BusinessError;
      console.error(`main: ${spec} 异常 errCode=${err.code}`);
    }
  }
}
