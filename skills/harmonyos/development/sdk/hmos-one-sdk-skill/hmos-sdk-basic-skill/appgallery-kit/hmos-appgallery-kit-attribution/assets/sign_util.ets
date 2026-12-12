import { cryptoFramework } from '@kit.CryptoArchitectureKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'SignUtil';
const DOMAIN: number = 0;

export class SignUtil {
  // 使用分发平台在应用归因服务云侧注册角色时，提供的公钥所对应的私钥进行签名计算（签名算法：SHA256withRSA/PSS）
  static async getSign(signContent: string, privateKeyBase64: string): Promise<string> {
    try {
      const base64Helper: util.Base64Helper = new util.Base64Helper();
      const keyData: Uint8Array = base64Helper.decodeSync(privateKeyBase64);
      const keyBlob: cryptoFramework.DataBlob = { data: keyData };

      const asymKeyGenerator = cryptoFramework.createAsyKeyGenerator('RSA2048');
      const keyPair = await asymKeyGenerator.convertKey(keyBlob, null);

      const signer = cryptoFramework.createSign('RSA2048|SHA256');
      await signer.init(keyPair.priKey);

      const signBytes: Uint8Array = new Uint8Array(signContent.length);
      for (let i = 0; i < signContent.length; i++) {
        signBytes[i] = signContent.charCodeAt(i);
      }
      const signDataBlob: cryptoFramework.DataBlob = { data: signBytes };

      const signResult = await signer.sign(signDataBlob);
      const signBase64: string = base64Helper.encodeToStringSync(signResult.data);

      return signBase64;
    } catch (error) {
      const err = error as Error;
      hilog.error(DOMAIN, TAG, `getSign failed: ${err.message}`);
      throw new Error(`Signature generation failed: ${err.message}`);
    }
  }

  // 按照规则拼接待签名字符串：adTechId + '\u2063' + campaignId + '\u2063' + destinationId + '\u2063' + serviceTag + '\u2063' + mmpIdStr + '\u2063' + nonce + '\u2063' + timestamp
  // 其中 mmpIdStr = mmpId1 + '\u2063' + mmpId2
  static genSignContent(
    adTechId: string,
    campaignId: string,
    destinationId: string,
    mmpIds: string[],
    serviceTag: string,
    nonce: string,
    timestamp: number
  ): string {
    const mmpIdsStr: string = mmpIds.length > 0 ? mmpIds.join(',') : '';
    return `${adTechId}|${campaignId}|${destinationId}|${mmpIdsStr}|${serviceTag}|${nonce}|${timestamp}`;
  }

  // 签名值，≤800字符
  static validateSignature(signature: string): boolean {
    if (!signature || signature.length === 0) {
      return false;
    }
    if (signature.length > 800) {
      hilog.warn(DOMAIN, TAG, 'Signature length exceeds 800 characters');
      return false;
    }
    return true;
  }

  // 签名随机数，固定32字符，不带'-'
  static validateNonce(nonce: string): boolean {
    if (!nonce || nonce.length !== 32) {
      hilog.warn(DOMAIN, TAG, 'Nonce must be exactly 32 characters');
      return false;
    }
    if (nonce.includes('-')) {
      hilog.warn(DOMAIN, TAG, 'Nonce should not contain hyphens');
      return false;
    }
    return true;
  }

  // 请求广告时间戳（毫秒），偏差≤10分钟
  static validateTimestamp(timestamp: number): boolean {
    const currentTime: number = Date.now();
    const diffMinutes: number = Math.abs(currentTime - timestamp) / (1000 * 60);
    if (diffMinutes > 10) {
      hilog.warn(DOMAIN, TAG, `Timestamp deviation exceeds 10 minutes: ${diffMinutes} minutes`);
      return false;
    }
    return true;
  }

  // 分发平台归因角色ID，长度固定8字符
  static validateAdTechId(adTechId: string): boolean {
    if (!adTechId || adTechId.length !== 8) {
      hilog.warn(DOMAIN, TAG, 'adTechId must be exactly 8 characters');
      return false;
    }
    return true;
  }

  // 标准转化事件[1,200]，自定义[501,600]
  static validateTriggerData(triggerData: number): boolean {
    const isStandard: boolean = triggerData >= 1 && triggerData <= 200;
    const isCustom: boolean = triggerData >= 501 && triggerData <= 600;
    if (!isStandard && !isCustom) {
      hilog.warn(DOMAIN, TAG, `Invalid triggerData: ${triggerData}. Standard: [1,200], Custom: [501,600]`);
      return false;
    }
    return true;
  }

  // 业务场景值，范围[0,99]
  static validateBusinessScene(businessScene: number): boolean {
    if (businessScene < 0 || businessScene > 99) {
      hilog.warn(DOMAIN, TAG, `Invalid businessScene: ${businessScene}. Range: [0,99]`);
      return false;
    }
    return true;
  }
}
