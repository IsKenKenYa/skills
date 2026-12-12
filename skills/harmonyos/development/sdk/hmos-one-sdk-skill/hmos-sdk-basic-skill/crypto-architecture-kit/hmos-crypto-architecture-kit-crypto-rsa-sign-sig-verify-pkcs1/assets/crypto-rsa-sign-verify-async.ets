import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

class RSASignVerifyAsync {
  private keyPair: cryptoFramework.KeyPair | null = null;
  private signatureData: cryptoFramework.DataBlob | null = null;

  async generateKeyPair(): Promise<void> {
    try {
      let keyGenAlg = 'RSA1024';
      // 创建非对称密钥生成器（AsyKeyGenerator）
      let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
      // 生成密钥算法为RSA、密钥长度为1024位、素数个数为2的非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
      this.keyPair = await generator.generateKeyPair();
      console.info('[Async] RSA密钥对生成成功');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Async] 密钥生成失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async signData(inputData1: string, inputData2: string): Promise<void> {
    if (!this.keyPair) {
      console.error('[Async] 密钥对未生成,请先调用generateKeyPair');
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
      await signer.init(this.keyPair.priKey);
      // 传入待签名的数据，如果明文较短，可以直接调用sign接口一次性传入
      await signer.update(input1);
      // 生成数据签名
      this.signatureData = await signer.sign(input2);

      console.info('[Async] 签名生成成功');
      console.info(`[Async] 签名数据长度: ${this.signatureData.data.length}字节`);
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Async] 签名失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async verifyData(inputData1: string, inputData2: string): Promise<boolean> {
    if (!this.keyPair || !this.signatureData) {
      console.error('[Async] 密钥对或签名数据未准备好');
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
      await verifier.init(this.keyPair.pubKey);
      // 传入待验证的数据，如果明文较短，可以直接调用verify接口一次性传入
      await verifier.update(input1);
      // 对数据进行验签
      let verifyResult = await verifier.verify(input2, this.signatureData);

      if (verifyResult) {
        console.info('[Async] 验签成功: 签名数据真实有效');
      } else {
        console.error('[Async] 验签失败: 签名数据不匹配');
      }

      return verifyResult;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Async] 验签失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async signLargeData(dataSegments: string[]): Promise<void> {
    if (!this.keyPair) {
      console.error('[Async] 密钥对未生成');
      return;
    }

    try {
      let signAlg = 'RSA1024|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA1024、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      // 使用私钥（PriKey）初始化Sign实例
      await signer.init(this.keyPair.priKey);

      // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
      for (let segment of dataSegments) {
        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };
        await signer.update(dataBlob);
      }

      // 已通过分段传入所有明文，故此处sign传入null
      this.signatureData = await signer.sign(null);
      console.info('[Async] 分段签名完成');
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Async] 分段签名失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async verifyLargeData(dataSegments: string[]): Promise<boolean> {
    if (!this.keyPair || !this.signatureData) {
      console.error('[Async] 数据未准备好');
      return false;
    }

    try {
      let verifyAlg = 'RSA1024|PKCS1|SHA256';
      // 指定字符串参数'RSA1024|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      // 使用公钥（PubKey）初始化Verify实例
      await verifier.init(this.keyPair.pubKey);

      // 分段update传入数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
      for (let segment of dataSegments) {
        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };
        await verifier.update(dataBlob);
      }

      // 已通过分段传入所有明文，故此处verify第一个参数传入null
      let verifyResult = await verifier.verify(null, this.signatureData);
      console.info(`[Async] 分段验签结果: ${verifyResult}`);
      return verifyResult;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Async] 分段验签失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  getSignatureData(): Uint8Array | null {
    return this.signatureData ? this.signatureData.data : null;
  }

  getKeyPair(): cryptoFramework.KeyPair | null {
    return this.keyPair;
  }
}

async function main() {
  let rsaSignVerify = new RSASignVerifyAsync();

  console.info('========== 测试1: 基本签名验签 ==========');
  await rsaSignVerify.generateKeyPair();
  await rsaSignVerify.signData('This is Sign test plan1', 'This is Sign test plan2');
  let result1 = await rsaSignVerify.verifyData('This is Sign test plan1', 'This is Sign test plan2');
  console.info(`测试1结果: ${result1 ? '成功' : '失败'}`);

  console.info('\n========== 测试2: 分段签名验签 ==========');
  let rsaSignVerify2 = new RSASignVerifyAsync();
  await rsaSignVerify2.generateKeyPair();
  let dataSegments = ['Segment1数据', 'Segment2数据', 'Segment3数据'];
  await rsaSignVerify2.signLargeData(dataSegments);
  let result2 = await rsaSignVerify2.verifyLargeData(dataSegments);
  console.info(`测试2结果: ${result2 ? '成功' : '失败'}`);

  console.info('\n========== 测试3: 错误处理 ==========');
  try {
    let rsaSignVerify3 = new RSASignVerifyAsync();
    await rsaSignVerify3.signData('test', 'test');
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.info(`测试3错误捕获成功: code=${e.code}`);
  }
}

export { RSASignVerifyAsync, main };