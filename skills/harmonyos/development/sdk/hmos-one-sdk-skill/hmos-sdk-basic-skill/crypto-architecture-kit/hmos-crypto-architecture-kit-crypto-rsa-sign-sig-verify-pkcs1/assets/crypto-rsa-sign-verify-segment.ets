import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { buffer } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

class RSASignVerifySegment {
  private keyPair: cryptoFramework.KeyPair | null = null;
  private signatureData: cryptoFramework.DataBlob | null = null;
  private readonly SEGMENT_SIZE = 1024 * 1024; // 1MB per segment

  async generateKeyPair(keyLength: number = 2048): Promise<void> {
    try {
      let keyGenAlg = `RSA${keyLength}`;
      // 创建非对称密钥生成器（AsyKeyGenerator）
      let generator = cryptoFramework.createAsyKeyGenerator(keyGenAlg);
      // 生成非对称密钥对象（KeyPair），包括公钥（PubKey）和私钥（PriKey）
      this.keyPair = await generator.generateKeyPair();
      console.info(`[Segment] RSA${keyLength}密钥对生成成功`);
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Segment] 密钥生成失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async signSegmentData(largeData: string): Promise<void> {
    if (!this.keyPair) {
      console.error('[Segment] 密钥对未生成');
      return;
    }

    try {
      let signAlg = 'RSA2048|PKCS1|SHA256';
      // 创建非对称密钥类型为RSA2048、填充模式为PKCS1、摘要算法为SHA256的Sign实例，用于完成签名操作
      let signer = cryptoFramework.createSign(signAlg);

      // 使用私钥（PriKey）初始化Sign实例
      await signer.init(this.keyPair.priKey);

      // 分段处理数据，将一次传入数据量设置为自定义长度，多次调用update传入待签名的数据。当前单次update长度没有限制
      let totalLength = largeData.length;
      let segmentCount = Math.ceil(totalLength / this.SEGMENT_SIZE);

      console.info(`[Segment] 数据总长度: ${totalLength}字节`);
      console.info(`[Segment] 分段数量: ${segmentCount}`);

      for (let i = 0; i < segmentCount; i++) {
        let start = i * this.SEGMENT_SIZE;
        let end = Math.min(start + this.SEGMENT_SIZE, totalLength);
        let segment = largeData.substring(start, end);

        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };

        // 分段update
        await signer.update(dataBlob);
        console.info(`[Segment] 已处理第${i + 1}/${segmentCount}段`);
      }

      // 已通过分段传入所有明文，故此处sign传入null
      this.signatureData = await signer.sign(null);
      console.info('[Segment] 分段签名完成');
      console.info(`[Segment] 签名数据长度: ${this.signatureData.data.length}字节`);
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Segment] 签名失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async verifySegmentData(largeData: string): Promise<boolean> {
    if (!this.keyPair || !this.signatureData) {
      console.error('[Segment] 数据未准备好');
      return false;
    }

    try {
      let verifyAlg = 'RSA2048|PKCS1|SHA256';
      // 指定字符串参数'RSA2048|PKCS1|SHA256'，与签名的Sign实例保持一致，创建Verify实例，用于完成验签操作
      let verifier = cryptoFramework.createVerify(verifyAlg);

      // 使用公钥（PubKey）初始化Verify实例
      await verifier.init(this.keyPair.pubKey);

      // 分段验证数据，当前单次update长度没有限制，开发者可以根据数据量判断如何调用update
      let totalLength = largeData.length;
      let segmentCount = Math.ceil(totalLength / this.SEGMENT_SIZE);

      for (let i = 0; i < segmentCount; i++) {
        let start = i * this.SEGMENT_SIZE;
        let end = Math.min(start + this.SEGMENT_SIZE, totalLength);
        let segment = largeData.substring(start, end);

        let dataBlob: cryptoFramework.DataBlob = {
          data: new Uint8Array(buffer.from(segment, 'utf-8').buffer)
        };

        // 分段update
        await verifier.update(dataBlob);
        console.info(`[Segment] 验证第${i + 1}/${segmentCount}段`);
      }

      // 已通过分段传入所有明文，故此处verify第一个参数传入null
      let verifyResult = await verifier.verify(null, this.signatureData);

      if (verifyResult) {
        console.info('[Segment] 分段验签成功: 数据完整有效');
      } else {
        console.error('[Segment] 分段验签失败: 数据可能被篡改');
      }

      return verifyResult;
    } catch (error) {
      let e: BusinessError = error as BusinessError;
      console.error(`[Segment] 验签失败: code=${e.code}, message=${e.message}`);
      throw e;
    }
  }

  async testWithMockData(): Promise<void> {
    console.info('\n========== 分段签名验签测试 ==========');

    // 生成大数据模拟(5MB)
    let largeData = '';
    let targetSize = 5 * 1024 * 1024;
    while (largeData.length < targetSize) {
      largeData += '分段签名验签测试数据-' + Math.random().toString(36).substring(7) + '\n';
    }
    largeData = largeData.substring(0, targetSize);

    console.info(`生成了${largeData.length}字节的测试数据`);

    await this.generateKeyPair(2048);
    await this.signSegmentData(largeData);
    let result = await this.verifySegmentData(largeData);

    console.info(`\n最终测试结果: ${result ? '成功' : '失败'}`);

    // 测试数据篡改场景
    console.info('\n========== 数据篡改测试 ==========');
    let tamperedData = largeData + '被篡改的额外数据';
    let tamperResult = await this.verifySegmentData(tamperedData);
    console.info(`篡改数据验签结果(预期false): ${tamperResult}`);
  }
}

async function main() {
  let segmentSignVerify = new RSASignVerifySegment();

  await segmentSignVerify.testWithMockData();

  console.info('\n========== 不同密钥长度测试 ==========');
  let keyLengths = [1024, 2048, 3072];
  for (let length of keyLengths) {
    try {
      let testObj = new RSASignVerifySegment();
      await testObj.generateKeyPair(length);
      let testData = '测试数据-' + length;
      await testObj.signSegmentData(testData);
      let result = await testObj.verifySegmentData(testData);
      console.info(`RSA${length}测试: ${result ? '成功' : '失败'}`);
    } catch (error) {
      console.error(`RSA${length}测试失败`);
    }
  }
}

export { RSASignVerifySegment, main };