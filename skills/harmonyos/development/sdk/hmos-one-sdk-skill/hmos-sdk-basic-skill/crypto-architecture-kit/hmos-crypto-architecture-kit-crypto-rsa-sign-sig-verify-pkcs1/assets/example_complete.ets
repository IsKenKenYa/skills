import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

class RSASignVerifyExample {
  private keyPair: cryptoFramework.KeyPair | null = null;
  private signData: cryptoFramework.DataBlob | null = null;

  async generateKeyPair(): Promise<void> {
    try {
      let keyGenAlg = 'RSA1024';
      // 创建非对称密钥生成器（AsyKeyGenerator）
      let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
      // 生成密钥算法为RSA、密钥长度为1024位、素数个数为2的非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
      this.keyPair = await generator.generateKeyPair();

      console.info('=== Key Pair Generated ===');
      console.info('Public Key Algorithm: ' + this.keyPair.pubKey.algName);
      console.info('Private Key Algorithm: ' + this.keyPair.priKey.algName);
      console.info('Public Key Format: ' + this.keyPair.pubKey.format);
      console.info('Private Key Format: ' + this.keyPair.priKey.format);

      let pubKeyEncoded = this.keyPair.pubKey.getEncoded();
      console.info('Public Key Length: ' + pubKeyEncoded.data.length + ' bytes');
    } catch (error) {
      console.error('Key pair generation failed:', error.message);
      throw error;
    }
  }

  async signData(data1: string, data2: string): Promise<cryptoFramework.DataBlob> {
    if (!this.keyPair) {
      throw new Error('Key pair not generated');
    }

    try {
      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data2, 'utf-8').buffer)
      };

      let signAlg = 'RSA1024|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      console.info('=== Signing Data ===');
      console.info('Algorithm: ' + signAlg);
      console.info('Data Part 1: ' + data1);
      console.info('Data Part 2: ' + data2);

      // 使用私钥（PriKey）初始化Sign实例
      await signer.init(this.keyPair.priKey);
      console.info('Signer initialized with private key');

      // 传入待签名的数据，如果明文较短，可以直接调用sign接口一次性传入
      await signer.update(input1);
      console.info('First data segment processed');

      // 生成数据签名
      this.signData = await signer.sign(input2);
      console.info('Signature generated');
      console.info('Signature Length: ' + this.signData.data.length + ' bytes');

      return this.signData;
    } catch (error) {
      console.error('Signing failed:', error.message);
      throw error;
    }
  }

  async verifySignature(data1: string, data2: string): Promise<boolean> {
    if (!this.keyPair) {
      throw new Error('Key pair not generated');
    }
    if (!this.signData) {
      throw new Error('Signature not generated');
    }

    try {
      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data2, 'utf-8').buffer)
      };

      let verifyAlg = 'RSA1024|PKCS1|SHA256';
      // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      console.info('=== Verifying Signature ===');
      console.info('Algorithm: ' + verifyAlg);

      // 使用公钥（PubKey）初始化Verify实例
      await verifier.init(this.keyPair.pubKey);
      console.info('Verifier initialized with public key');

      // 传入待验证的数据，如果明文较短，可以直接调用verify接口一次性传入
      await verifier.update(input1);
      console.info('First data segment processed');

      // 对数据进行验签
      let result = await verifier.verify(input2, this.signData);
      console.info('Verification result: ' + (result ? 'VALID' : 'INVALID'));

      return result;
    } catch (error) {
      console.error('Verification failed:', error.message);
      throw error;
    }
  }

  generateKeyPairSync(): void {
    try {
      let keyGenAlg = 'RSA1024';
      // 创建非对称密钥生成器（AsyKeyGenerator）
      let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
      // 生成密钥算法为RSA、密钥长度为1024位、素数个数为2的非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
      this.keyPair = generator.generateKeyPairSync();

      console.info('=== Key Pair Generated (Sync) ===');
      console.info('Public Key Algorithm: ' + this.keyPair.pubKey.algName);
      console.info('Private Key Algorithm: ' + this.keyPair.priKey.algName);
    } catch (error) {
      console.error('Key pair generation failed (sync):', error.message);
      throw error;
    }
  }

  signDataSync(data1: string, data2: string): cryptoFramework.DataBlob {
    if (!this.keyPair) {
      throw new Error('Key pair not generated');
    }

    try {
      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data2, 'utf-8').buffer)
      };

      let signAlg = 'RSA1024|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      console.info('=== Signing Data (Sync) ===');

      // 使用私钥（PriKey）初始化Sign实例
      signer.initSync(this.keyPair.priKey);
      // 传入待签名的数据，如果明文较短，可以直接调用sign接口一次性传入
      signer.updateSync(input1);
      // 生成数据签名
      this.signData = signer.signSync(input2);

      console.info('Signature generated (sync)');
      return this.signData;
    } catch (error) {
      console.error('Signing failed (sync):', error.message);
      throw error;
    }
  }

  verifySignatureSync(data1: string, data2: string): boolean {
    if (!this.keyPair) {
      throw new Error('Key pair not generated');
    }
    if (!this.signData) {
      throw new Error('Signature not generated');
    }

    try {
      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(data2, 'utf-8').buffer)
      };

      let verifyAlg = 'RSA1024|PKCS1|SHA256';
      // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      console.info('=== Verifying Signature (Sync) ===');

      // 使用公钥（PubKey）初始化Verify实例
      verifier.initSync(this.keyPair.pubKey);
      // 传入待验证的数据，如果明文较短，可以直接调用verify接口一次性传入
      verifier.updateSync(input1);
      // 对数据进行验签
      let result = verifier.verifySync(input2, this.signData);

      console.info('Verification result (sync): ' + (result ? 'VALID' : 'INVALID'));
      return result;
    } catch (error) {
      console.error('Verification failed (sync):', error.message);
      throw error;
    }
  }
}

async function testAsyncMethod() {
  console.info('\n========== Testing Async Method ==========\n');

  let example = new RSASignVerifyExample();

  try {
    await example.generateKeyPair();

    let signature = await example.signData(
      'This is Sign test plan1',
      'This is Sign test plan2'
    );

    let isValid = await example.verifySignature(
      'This is Sign test plan1',
      'This is Sign test plan2'
    );

    console.info('\n=== Final Result (Async) ===');
    console.info('Signature Length: ' + signature.data.length + ' bytes');
    console.info('Verification: ' + (isValid ? 'SUCCESS' : 'FAILED'));
  } catch (error) {
    console.error('Async test failed:', error.message);
  }
}

function testSyncMethod() {
  console.info('\n========== Testing Sync Method ==========\n');

  let example = new RSASignVerifyExample();

  try {
    example.generateKeyPairSync();

    let signature = example.signDataSync(
      'This is Sign test plan1',
      'This is Sign test plan2'
    );

    let isValid = example.verifySignatureSync(
      'This is Sign test plan1',
      'This is Sign test plan2'
    );

    console.info('\n=== Final Result (Sync) ===');
    console.info('Signature Length: ' + signature.data.length + ' bytes');
    console.info('Verification: ' + (isValid ? 'SUCCESS' : 'FAILED'));
  } catch (error) {
    console.error('Sync test failed:', error.message);
  }
}

async function main() {
  console.info('========================================');
  console.info('RSA PKCS1 Sign and Verify Complete Test');
  console.info('========================================\n');

  await testAsyncMethod();

  console.info('\n');

  testSyncMethod();

  console.info('\n========================================');
  console.info('Test Complete');
  console.info('========================================');
}

main();