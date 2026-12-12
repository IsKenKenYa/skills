import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';

class RSASignVerifySync {
  private keyPair: cryptoFramework.KeyPair | null = null;
  private signatureData: cryptoFramework.DataBlob | null = null;

  generateKeyPair(): void {
    try {
      let keyGenAlg = 'RSA1024';
      // 创建非对称密钥生成器（AsyKeyGenerator）
      let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
      // 生成密钥算法为RSA、密钥长度为1024位、素数个数为2的非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
      this.keyPair = generator.generateKeyPairSync();
      console.info('[Sync] RSA密钥对生成成功');
    } catch (error) {
      console.error(`[Sync] 密钥生成失败: ${error.message}`);
      throw error;
    }
  }

  signData(inputData1: string, inputData2: string): void {
    if (!this.keyPair) {
      console.error('[Sync] 密钥对未生成');
      return;
    }

    try {
      let signAlg = 'RSA1024|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(inputData1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(inputData2, 'utf-8').buffer)
      };

      // 使用私钥（PriKey）初始化Sign实例
      signer.initSync(this.keyPair.priKey);
      // 传入待签名的数据，如果明文较短，可以直接调用sign接口一次性传入
      signer.updateSync(input1);
      // 生成数据签名
      this.signatureData = signer.signSync(input2);

      console.info('[Sync] 签名生成成功');
      console.info(`[Sync] 签名数据长度: ${this.signatureData.data.length}字节`);
    } catch (error) {
      console.error(`[Sync] 签名失败: code=${error.code}, message=${error.message}`);
      throw error;
    }
  }

  verifyData(inputData1: string, inputData2: string): boolean {
    if (!this.keyPair || !this.signatureData) {
      console.error('[Sync] 数据未准备好');
      return false;
    }

    try {
      let verifyAlg = 'RSA1024|PKCS1|SHA256';
      // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      let input1: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(inputData1, 'utf-8').buffer)
      };
      let input2: cryptoFramework.DataBlob = {
        data: new Uint8Array(buffer.from(inputData2, 'utf-8').buffer)
      };

      // 使用公钥（PubKey）初始化Verify实例
      verifier.initSync(this.keyPair.pubKey);
      // 传入待验证的数据，如果明文较短，可以直接调用verify接口一次性传入
      verifier.updateSync(input1);
      // 对数据进行验签
      let verifyResult = verifier.verifySync(input2, this.signatureData);

      if (verifyResult) {
        console.info('[Sync] 验签成功');
      } else {
        console.error('[Sync] 验签失败');
      }

      return verifyResult;
    } catch (error) {
      console.error(`[Sync] 验签失败: code=${error.code}, message=${error.message}`);
      throw error;
    }
  }

  signLargeData(dataSegments: string[]): void {
    if (!this.keyPair) {
      console.error('[Sync] 密钥对未生成');
      return;
    }

    try {
      let signAlg = 'RSA1024|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      // 使用私钥（PriKey）初始化Sign实例
      signer.initSync(this.keyPair.priKey);

      // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
      for (let segment of dataSegments) {
        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };
        signer.updateSync(dataBlob);
      }

      // 已通过分段传入所有明文，故此处sign传入null
      this.signatureData = signer.signSync(null);
      console.info('[Sync] 分段签名完成');
    } catch (error) {
      console.error(`[Sync] 分段签名失败: ${error.message}`);
      throw error;
    }
  }

  verifyLargeData(dataSegments: string[]): boolean {
    if (!this.keyPair || !this.signatureData) {
      console.error('[Sync] 数据未准备好');
      return false;
    }

    try {
      let verifyAlg = 'RSA1024|PKCS1|SHA256';
      // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      // 使用公钥（PubKey）初始化Verify实例
      verifier.initSync(this.keyPair.pubKey);

      // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
      for (let segment of dataSegments) {
        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };
        verifier.updateSync(dataBlob);
      }

      // 已通过分段传入所有明文，故此处verify第一个参数传入null
      let verifyResult = verifier.verifySync(null, this.signatureData);
      console.info(`[Sync] 分段验签结果: ${verifyResult}`);
      return verifyResult;
    } catch (error) {
      console.error(`[Sync] 分段验签失败: ${error.message}`);
      throw error;
    }
  }

  getSignatureData(): Uint8Array | null {
    return this.signatureData ? this.signatureData.data : null;
  }

  getKeyPair(): cryptoFramework.KeyPair | null {
    return this.keyPair;
  }
}

function main() {
  let rsaSignVerify = new RSASignVerifySync();

  console.info('========== 测试1: 同步签名验签 ==========');
  rsaSignVerify.generateKeyPair();
  rsaSignVerify.signData('This is Sign test plan1', 'This is Sign test plan2');
  let result1 = rsaSignVerify.verifyData('This is Sign test plan1', 'This is Sign test plan2');
  console.info(`测试1结果: ${result1 ? '成功' : '失败'}`);

  console.info('\n========== 测试2: 分段处理 ==========');
  let rsaSignVerify2 = new RSASignVerifySync();
  rsaSignVerify2.generateKeyPair();
  let segments = ['数据段1', '数据段2', '数据段3'];
  rsaSignVerify2.signLargeData(segments);
  let result2 = rsaSignVerify2.verifyLargeData(segments);
  console.info(`测试2结果: ${result2 ? '成功' : '失败'}`);

  console.info('\n========== 测试3: 错误处理 ==========');
  try {
    let rsaSignVerify3 = new RSASignVerifySync();
    rsaSignVerify3.signData('test', 'test');
  } catch (error) {
    console.info(`测试3错误捕获: code=${error.code}`);
  }
}

export { RSASignVerifySync, main };