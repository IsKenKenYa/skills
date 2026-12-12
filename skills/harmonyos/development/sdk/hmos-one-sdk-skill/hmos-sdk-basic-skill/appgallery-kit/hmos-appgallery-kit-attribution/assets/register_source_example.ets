import { attributionManager } from '@kit.AppGalleryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError, deviceInfo } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { SignUtil } from './sign_util';

const TAG: string = 'AttributionSource';
const DOMAIN: number = 0;

export class AttributionSourceExample {
  // 分发平台归因角色ID，长度固定8字符，在应用归因云侧注册应用生态伙伴角色时由应用归因服务分配
  private adTechId: string = '20****e8';
  private privateKey: string = 'your_private_key_here';
  
  // 登记曝光归因来源，媒体/分发平台调用 registerSource 登记广告曝光事件
  async registerImpressionSource(): Promise<void> {
    try {
      const osApiVersion: number = deviceInfo.sdkApiVersion;
      let campaignId: string = '';
      
      // 营销任务ID，API 6.0.2(22)前≤6字符，后≤9字符
      if (osApiVersion >= 22) {
        campaignId = '1*******9';
      } else {
        campaignId = '1****6';
      }
      
      // 用于计算签名的随机数，不带'-'，固定32字符
      const nonce: string = util.generateRandomUUID().replace(/-/g, '');
      // 请求广告时间戳（毫秒），偏差≤10分钟
      const timestamp: number = Date.now();
      
      const adSourceInfo: attributionManager.AdSourceInfo = {
        // 分发平台归因角色ID，长度固定8字符
        adTechId: this.adTechId,
        // 营销任务ID
        campaignId: campaignId,
        // 开发者应用上架华为应用市场的appId，不带C，≤64字符
        destinationId: '691****4',
        // sourceType: 0表示曝光，1表示点击
        sourceType: attributionManager.SourceType.IMPRESSION,
        // 归因监测平台ID，最多2个，每个固定8字符
        mmpIds: ['2f****5'],
        // 分发平台关注的业务信息，≤32字符
        serviceTag: 'testServiceTag',
        // 用于计算签名的随机数，不带'-'
        nonce: nonce,
        // 请求广告时间戳（毫秒）
        timestamp: timestamp,
        // 签名值，≤800字符
        signature: await SignUtil.getSign(
          SignUtil.genSignContent(
            this.adTechId,
            campaignId,
            '691****4',
            ['2f****5'],
            'testServiceTag',
            nonce,
            timestamp
          ),
          this.privateKey
        )
      };
      
      // 登记归因来源信息接口
      await attributionManager.registerSource(adSourceInfo);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering impression source.');
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to register impression source. Code: ${err.code}, Message: ${err.message}`);
      this.handleError(err);
    }
  }
  
  // 登记点击归因来源，媒体/分发平台调用 registerSource 登记广告点击事件
  async registerClickSource(): Promise<void> {
    try {
      const osApiVersion: number = deviceInfo.sdkApiVersion;
      let campaignId: string = '';
      
      // 营销任务ID，API 6.0.2(22)前≤6字符，后≤9字符
      if (osApiVersion >= 22) {
        campaignId = '1*******9';
      } else {
        campaignId = '1****6';
      }
      
      // 用于计算签名的随机数，不带'-'，固定32字符
      const nonce: string = util.generateRandomUUID().replace(/-/g, '');
      // 请求广告时间戳（毫秒），偏差≤10分钟
      const timestamp: number = Date.now();
      
      const adSourceInfo: attributionManager.AdSourceInfo = {
        // 分发平台归因角色ID，长度固定8字符
        adTechId: this.adTechId,
        // 营销任务ID
        campaignId: campaignId,
        // 开发者应用上架华为应用市场的appId，不带C，≤64字符
        destinationId: '691****4',
        // sourceType: 0表示曝光，1表示点击
        sourceType: attributionManager.SourceType.CLICK,
        // 归因监测平台ID，最多2个，每个固定8字符
        mmpIds: ['2f****5', '2f7***5'],
        // 分发平台关注的业务信息，≤32字符
        serviceTag: 'clickServiceTag',
        // 用于计算签名的随机数，不带'-'
        nonce: nonce,
        // 请求广告时间戳（毫秒）
        timestamp: timestamp,
        // 签名值，≤800字符
        signature: await SignUtil.getSign(
          SignUtil.genSignContent(
            this.adTechId,
            campaignId,
            '691****4',
            ['2f****5', '2f7***5'],
            'clickServiceTag',
            nonce,
            timestamp
          ),
          this.privateKey
        )
      };
      
      // 登记归因来源信息接口
      await attributionManager.registerSource(adSourceInfo);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering click source.');
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to register click source. Code: ${err.code}, Message: ${err.message}`);
      this.handleError(err);
    }
  }
  
  private handleError(error: BusinessError): void {
    switch (error.code) {
      // 参数错误
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter error. Check parameter format and value range.');
        break;
      // 服务扩展连接失败
      case 1009300001:
        hilog.error(DOMAIN, TAG, 'Service extension connection failed. Install AppGallery client.');
        break;
      // 身份检查错误
      case 1009300003:
        hilog.error(DOMAIN, TAG, 'Identity check error. Check app publication and partner registration.');
        break;
      // 签名验证失败
      case 1009300004:
        hilog.error(DOMAIN, TAG, 'Signature verification failed. Check signature generation and key pair.');
        break;
      // 网络错误
      case 1009300119:
        hilog.error(DOMAIN, TAG, 'Network error. Check network connection.');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error. Code: ${error.code}, Message: ${error.message}`);
    }
  }
}