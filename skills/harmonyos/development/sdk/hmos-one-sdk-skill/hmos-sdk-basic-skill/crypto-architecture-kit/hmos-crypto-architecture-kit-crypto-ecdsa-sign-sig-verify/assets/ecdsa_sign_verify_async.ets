import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

// 生成非对称密钥算法为ECC、密钥长度为256位的密钥对（KeyPair）
async function generateKeyPair(): Promise<cryptoFramework.KeyPair> {
  try {
    const keyGenAlg = 'ECC256';
    // 创建非对称密钥生成器（AsyKeyGenerator）
    const generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
    // 随机生成非对称密钥对（KeyPair），包含公钥PubKey和私钥PriKey
    const keyPair = await generator.generateKeyPair();
    console.info('Key pair generated successfully');
    return keyPair;
  } catch (error) {
    console.error('Failed to generate key pair:', JSON.stringify(error));
    throw error;
  }
}

async function signMessagePromise(priKey: cryptoFramework.PriKey): Promise<cryptoFramework.DataBlob> {
  try {
    const signAlg = 'ECC256|SHA256';
    // 创建非对称密钥类型为ECC256、摘要算法为SHA256的Sign实例，用于完成签名操作
    const signer = cryptoFramework.createSign(signAlg);
    
    // 使用私钥（PriKey）初始化Sign实例
    await signer.init(priKey);
    
    // 完整的明文被拆分为input1和input2
    const input1: cryptoFramework.DataBlob = {
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer)
    };
    const input2: cryptoFramework.DataBlob = {
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer)
    };
    
    // 传入待签名的数据。当前单次update长度没有限制，如果明文较短，可以直接调用sign接口一次性传入
    await signer.update(input1);
    // 生成数据签名
    const signData = await signer.sign(input2);
    
    console.info('Message signed successfully');
    console.info('Signature length:', signData.data.length);
    
    return signData;
  } catch (error) {
    console.error('Failed to sign message:', JSON.stringify(error));
    throw error;
  }
}

async function verifyMessagePromise(
  signMessageBlob: cryptoFramework.DataBlob,
  pubKey: cryptoFramework.PubKey
): Promise<boolean> {
  try {
    const verifyAlg = 'ECC256|SHA256';
    // 创建非对称密钥类型为ECC256、摘要算法为SHA256的Verify实例，用于完成验签操作
    const verifier = cryptoFramework.createVerify(verifyAlg);
    
    // 使用公钥（PubKey）初始化Verify实例
    await verifier.init(pubKey);
    
    // 完整的明文被拆分为input1和input2
    const input1: cryptoFramework.DataBlob = {
      data: new Uint8Array(buffer.from('This is Sign test plan1', 'utf-8').buffer)
    };
    const input2: cryptoFramework.DataBlob = {
      data: new Uint8Array(buffer.from('This is Sign test plan2', 'utf-8').buffer)
    };
    
    // 传入待验证的数据。当前单次update长度没有限制，如果明文较短，可以直接调用verify接口一次性传入
    await verifier.update(input1);
    // 对数据进行验签
    const result = await verifier.verify(input2, signMessageBlob);
    
    console.info('Verification result:', result);
    
    return result;
  } catch (error) {
    console.error('Failed to verify message:', JSON.stringify(error));
    throw error;
  }
}

async function main() {
  try {
    console.info('=== ECDSA Sign and Verify Test (Async) ===');
    
    const keyPair = await generateKeyPair();
    console.info('Private key generated');
    console.info('Public key generated');
    
    const signData = await signMessagePromise(keyPair.priKey);
    console.info('Signature created');
    
    const verifyResult = await verifyMessagePromise(signData, keyPair.pubKey);
    
    if (verifyResult === true) {
      console.info('✓ Verification successful: The signature is valid.');
    } else {
      console.error('✗ Verification failed: The signature is invalid.');
    }
    
    console.info('=== Test Completed ===');
  } catch (error) {
    console.error('✗ Error in main flow:', JSON.stringify(error));
    handleError(error);
  }
}

function handleError(error: any): void {
  const errorCode = error.code || 'UNKNOWN';
  const errorMsg = error.message || 'Unknown error occurred';
  
  switch (errorCode) {
    case 401:
      console.error('Error 401 - Invalid parameters:', errorMsg);
      console.error('Possible causes: Missing mandatory parameters, incorrect types, or verification failed');
      break;
    case 801:
      console.error('Error 801 - Operation not supported:', errorMsg);
      break;
    case 17620001:
      console.error('Error 17620001 - Memory operation failed:', errorMsg);
      break;
    case 17620002:
      console.error('Error 17620002 - Parameter conversion failed:', errorMsg);
      break;
    case 17630001:
      console.error('Error 17630001 - Crypto operation error:', errorMsg);
      break;
    default:
      console.error('Unknown error:', errorCode, errorMsg);
  }
}

main();