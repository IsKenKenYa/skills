import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

async function signMessageSegment(priKey: cryptoFramework.PriKey): Promise<cryptoFramework.DataBlob> {
  try {
    const signAlg = 'ECC256|SHA256';
    // 创建非对称密钥类型为ECC256、摘要算法为SHA256的Sign实例，用于完成签名操作
    const signer = cryptoFramework.createSign(signAlg);
    
    // 使用私钥（PriKey）初始化Sign实例
    await signer.init(priKey);
    
    const segmentSize = 1024;
    const totalData = 'This is a long message for testing segment sign operation. ' +
      'This message contains multiple segments to test the update functionality. ' +
      'Each segment will be processed individually using update method.';
    
    const dataBuffer = buffer.from(totalData, 'utf-8');
    const totalLength = dataBuffer.length;
    
    // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
    for (let offset = 0; offset < totalLength; offset += segmentSize) {
      const segmentLength = Math.min(segmentSize, totalLength - offset);
      const segmentData = new Uint8Array(dataBuffer.buffer, offset, segmentLength);
      const segmentBlob: cryptoFramework.DataBlob = { data: segmentData };
      
      await signer.update(segmentBlob);
      console.info(`Segment processed: offset ${offset}, length ${segmentLength}`);
    }
    
    // 所有数据已通过update传入，sign传入null生成数据签名
    const signData = await signer.sign(null);
    console.info('Message signed successfully with segments');
    console.info('Total data length:', totalLength);
    console.info('Signature length:', signData.data.length);
    
    return signData;
  } catch (error) {
    console.error('Failed to sign message:', JSON.stringify(error));
    throw error;
  }
}

async function verifyMessageSegment(
  signMessageBlob: cryptoFramework.DataBlob,
  pubKey: cryptoFramework.PubKey
): Promise<boolean> {
  try {
    const verifyAlg = 'ECC256|SHA256';
    // 创建非对称密钥类型为ECC256、摘要算法为SHA256的Verify实例，用于完成验签操作
    const verifier = cryptoFramework.createVerify(verifyAlg);
    
    // 使用公钥（PubKey）初始化Verify实例
    await verifier.init(pubKey);
    
    const segmentSize = 1024;
    const totalData = 'This is a long message for testing segment sign operation. ' +
      'This message contains multiple segments to test the update functionality. ' +
      'Each segment will be processed individually using update method.';
    
    const dataBuffer = buffer.from(totalData, 'utf-8');
    const totalLength = dataBuffer.length;
    
    // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
    for (let offset = 0; offset < totalLength; offset += segmentSize) {
      const segmentLength = Math.min(segmentSize, totalLength - offset);
      const segmentData = new Uint8Array(dataBuffer.buffer, offset, segmentLength);
      const segmentBlob: cryptoFramework.DataBlob = { data: segmentData };
      
      await verifier.update(segmentBlob);
      console.info(`Segment processed: offset ${offset}, length ${segmentLength}`);
    }
    
    // 所有数据已通过update传入，verify传入null对数据进行验签
    const result = await verifier.verify(null, signMessageBlob);
    console.info('Verification result:', result);
    
    return result;
  } catch (error) {
    console.error('Failed to verify message:', JSON.stringify(error));
    throw error;
  }
}

async function main() {
  try {
    console.info('=== ECDSA Sign and Verify Test (Segment) ===');
    
    const keyGenAlg = 'ECC256';
    const generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
    const keyPair = await generator.generateKeyPair();
    console.info('Key pair generated');
    
    const signData = await signMessageSegment(keyPair.priKey);
    console.info('Signature created');
    
    const verifyResult = await verifyMessageSegment(signData, keyPair.pubKey);
    
    if (verifyResult === true) {
      console.info('✓ Verification successful: The signature is valid.');
    } else {
      console.error('✗ Verification failed: The signature is invalid.');
    }
    
    console.info('=== Test Completed ===');
  } catch (error) {
    console.error('✗ Error in main flow:', JSON.stringify(error));
  }
}

main();