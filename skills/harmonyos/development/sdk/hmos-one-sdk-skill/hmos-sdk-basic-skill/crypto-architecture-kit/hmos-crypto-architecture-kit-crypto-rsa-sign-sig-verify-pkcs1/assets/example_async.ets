import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

// 完整的明文被拆分为input1和input2
let input1: cryptoFramework.DataBlob = {
  data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer)
};
let input2: cryptoFramework.DataBlob = {
  data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer)
};

async function signMessagePromise(priKey: cryptoFramework.PriKey): Promise<cryptoFramework.DataBlob> {
  try {
    let signAlg = 'RSA1024|PKCS1|SHA256';
    // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
    let signer = cryptoFramework.createSign(signAlg);
    // 使用私钥（PriKey）初始化Sign实例
    await signer.init(priKey);
    // 传入待签名的数据，如果明文较短，可以直接调用sign接口一次性传入
    await signer.update(input1);
    // 生成数据签名
    let signData = await signer.sign(input2);
    console.info('Sign operation successful');
    return signData;
  } catch (error) {
    console.error('Sign operation failed:', error.message);
    throw error;
  }
}

async function verifyMessagePromise(
  signMessageBlob: cryptoFramework.DataBlob,
  pubKey: cryptoFramework.PubKey
): Promise<boolean> {
  try {
    let verifyAlg = 'RSA1024|PKCS1|SHA256';
    // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
    let verifier = cryptoFramework.createVerify(verifyAlg);
    // 使用公钥（PubKey）初始化Verify实例
    await verifier.init(pubKey);
    // 传入待验证的数据，如果明文较短，可以直接调用verify接口一次性传入
    await verifier.update(input1);
    // 对数据进行验签
    let res = await verifier.verify(input2, signMessageBlob);
    console.info('Verify result: ' + res);
    return res;
  } catch (error) {
    console.error('Verify operation failed:', error.message);
    throw error;
  }
}

async function main() {
  try {
    let keyGenAlg = 'RSA1024';
    // 创建非对称密钥生成器（AsyKeyGenerator）
    let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
    // 生成密钥算法为RSA、密钥长度为1024位、素数个数为2的非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
    let keyPair = await generator.generateKeyPair();

    console.info('Key pair generated successfully');
    console.info('Public key algorithm: ' + keyPair.pubKey.algName);
    console.info('Private key algorithm: ' + keyPair.priKey.algName);

    let signData = await signMessagePromise(keyPair.priKey);
    console.info('Signature generated successfully');

    let verifyResult = await verifyMessagePromise(signData, keyPair.pubKey);

    if (verifyResult === true) {
      console.info('Verification successful: signature is valid');
    } else {
      console.error('Verification failed: signature is invalid');
    }
  } catch (error) {
    console.error('Main operation failed:', error.message);
    if (error.code) {
      switch (error.code) {
        case 401:
          console.error('Error: Invalid parameters');
          break;
        case 17620001:
          console.error('Error: Memory operation failed');
          break;
        case 17630001:
          console.error('Error: Crypto operation error');
          break;
        default:
          console.error('Error: Unknown error code ' + error.code);
      }
    }
  }
}

main();