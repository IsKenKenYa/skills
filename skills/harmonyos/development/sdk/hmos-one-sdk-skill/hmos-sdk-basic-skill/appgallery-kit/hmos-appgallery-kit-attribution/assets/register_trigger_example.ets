import { attributionManager } from '@kit.AppGalleryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError, deviceInfo } from '@kit.BasicServicesKit';

const TAG: string = 'AttributionTrigger';
const DOMAIN: number = 0;

export class AttributionTriggerExample {
  // 登记标准转化事件，triggerData 范围 [1,200]
  async registerStandardTrigger(): Promise<void> {
    try {
      const adTriggerInfo: attributionManager.AdTriggerInfo = {
        // 业务场景值，范围[0,99]
        businessScene: 5,
        // 转化事件编码，从应用归因云端管理平台获取
        triggerData: 100
      };
      
      const osApiVersion: number = deviceInfo.sdkApiVersion;
      // API 6.0.2(22) 新增 timestamp 和 serviceTag 参数
      if (osApiVersion >= 22) {
        // 转化事件发生时间（毫秒）
        adTriggerInfo.timestamp = Date.now();
        // 开发者业务信息，≤32字符
        adTriggerInfo.serviceTag = 'standardTriggerServiceTag';
      }
      
      // 登记归因转化信息接口
      await attributionManager.registerTrigger(adTriggerInfo);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering standard trigger.');
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to register standard trigger. Code: ${err.code}, Message: ${err.message}`);
      this.handleError(err);
    }
  }
  
  // 登记自定义转化事件，triggerData 范围 [501,600]
  async registerCustomTrigger(): Promise<void> {
    try {
      const adTriggerInfo: attributionManager.AdTriggerInfo = {
        // 业务场景值，范围[0,99]
        businessScene: 10,
        // 转化事件编码，从应用归因云端管理平台获取
        triggerData: 505
      };
      
      const osApiVersion: number = deviceInfo.sdkApiVersion;
      // API 6.0.2(22) 新增 timestamp 和 serviceTag 参数
      if (osApiVersion >= 22) {
        // 转化事件发生时间（毫秒）
        adTriggerInfo.timestamp = Date.now();
        // 开发者业务信息，≤32字符
        adTriggerInfo.serviceTag = 'customTriggerServiceTag';
      }
      
      // 登记归因转化信息接口
      await attributionManager.registerTrigger(adTriggerInfo);
      hilog.info(DOMAIN, TAG, 'Succeeded in registering custom trigger.');
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to register custom trigger. Code: ${err.code}, Message: ${err.message}`);
      this.handleError(err);
    }
  }
  
  // 登记转化事件，支持自定义业务场景和转化事件编码
  async registerTriggerWithScene(scene: number, triggerData: number): Promise<void> {
    try {
      // 业务场景值，范围[0,99]
      if (scene < 0 || scene > 99) {
        hilog.error(DOMAIN, TAG, `Invalid businessScene value: ${scene}. Range: [0, 99]`);
        return;
      }
      
      // 标准转化事件[1,200]，自定义[501,600]
      const isStandardTrigger = triggerData >= 1 && triggerData <= 200;
      const isCustomTrigger = triggerData >= 501 && triggerData <= 600;
      
      if (!isStandardTrigger && !isCustomTrigger) {
        hilog.error(DOMAIN, TAG, `Invalid triggerData value: ${triggerData}. Standard: [1, 200], Custom: [501, 600]`);
        return;
      }
      
      const adTriggerInfo: attributionManager.AdTriggerInfo = {
        // 业务场景值，范围[0,99]
        businessScene: scene,
        // 转化事件编码，从应用归因云端管理平台获取
        triggerData: triggerData
      };
      
      const osApiVersion: number = deviceInfo.sdkApiVersion;
      // API 6.0.2(22) 新增 timestamp 和 serviceTag 参数
      if (osApiVersion >= 22) {
        // 转化事件发生时间（毫秒）
        adTriggerInfo.timestamp = Date.now();
        // 开发者业务信息，≤32字符
        adTriggerInfo.serviceTag = `scene_${scene}_trigger_${triggerData}`;
      }
      
      // 登记归因转化信息接口
      await attributionManager.registerTrigger(adTriggerInfo);
      hilog.info(DOMAIN, TAG, `Succeeded in registering trigger. Scene: ${scene}, TriggerData: ${triggerData}`);
      
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to register trigger. Code: ${err.code}, Message: ${err.message}`);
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
      // 缺失triggerData参数
      case 1009300109:
        hilog.error(DOMAIN, TAG, 'Missing triggerData parameter.');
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