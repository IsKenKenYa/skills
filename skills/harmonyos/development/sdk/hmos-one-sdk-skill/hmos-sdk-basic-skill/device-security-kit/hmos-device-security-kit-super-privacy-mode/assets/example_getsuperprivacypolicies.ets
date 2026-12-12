// 查询超级隐私模式管控策略示例（API 26.0.0+）。
// 调用 superPrivacyMode.getSuperPrivacyPolicies() 获取超级隐私模式状态及各类隐私传感器（位置/相机/麦克风）管控策略。
// 返回 SuperPrivacyPolicyInfo：superPrivacyMode 为状态枚举，superPrivacyPolicies 为各器件管控策略对象。
import { superPrivacyMode } from '@kit.DeviceSecurityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = "SuperPrivacyPolicyExample";

// 查询超级隐私模式管控策略。superPrivacyMode 为状态枚举(OFF/ON_WHEN_FOLDED/ALWAYS_ON)，superPrivacyPolicies 为各器件管控策略。
// 错误码：1006200005 设备不支持超级隐私模式；1006200002 内部错误（建议重试）；1006200001 通用错误。
export async function getSuperPrivacyPoliciesExample(): Promise<void> {
  try {
    hilog.info(DOMAIN, TAG, 'Starting to query super privacy policies');
    
    // 调用 getSuperPrivacyPolicies() 查询管控策略信息
    const policyInfo = await superPrivacyMode.getSuperPrivacyPolicies();
    
    hilog.info(DOMAIN, TAG, `Super privacy mode status: ${policyInfo.superPrivacyMode}`);
    hilog.info(DOMAIN, TAG, `Super privacy policies: ${JSON.stringify(policyInfo.superPrivacyPolicies)}`);
    
    // 根据超级隐私模式状态执行业务逻辑
    switch (policyInfo.superPrivacyMode) {
      case superPrivacyMode.SuperPrivacyMode.OFF:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is OFF, all features available');
        break;
      case superPrivacyMode.SuperPrivacyMode.ON_WHEN_FOLDED:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ON_WHEN_FOLLED, protection when device is folded');
        break;
      case superPrivacyMode.SuperPrivacyMode.ALWAYS_ON:
        hilog.info(DOMAIN, TAG, 'Super privacy mode is ALWAYS_ON, protection always active');
        break;
      default:
        hilog.warn(DOMAIN, TAG, `Unknown super privacy mode: ${policyInfo.superPrivacyMode}`);
    }
    
    // 解析各器件管控策略：disabled 表示被超级隐私模式管控限制
    const policies = policyInfo.superPrivacyPolicies;
    
    if (policies['camera'] === 'disabled') {
      hilog.warn(DOMAIN, TAG, 'Camera is disabled by super privacy mode');
    } else {
      hilog.info(DOMAIN, TAG, 'Camera is available');
    }
    
    if (policies['microphone'] === 'disabled') {
      hilog.warn(DOMAIN, TAG, 'Microphone is disabled by super privacy mode');
    } else {
      hilog.info(DOMAIN, TAG, 'Microphone is available');
    }
    
    if (policies['location'] === 'disabled') {
      hilog.warn(DOMAIN, TAG, 'Location is disabled by super privacy mode');
    } else {
      hilog.info(DOMAIN, TAG, 'Location is available');
    }
    
    hilog.info(DOMAIN, TAG, 'Successfully retrieved super privacy policies');
    
  } catch (err) {
    const errorCode = err?.code;
    const errorMessage = err?.message;
    
    hilog.error(DOMAIN, TAG, `Failed to get super privacy policies, error code: ${errorCode}, message: ${errorMessage}`);
    
    switch (errorCode) {
      case 1006200005:
        hilog.error(DOMAIN, TAG, 'This device does not support Super Privacy mode');
        break;
      case 1006200002:
        hilog.error(DOMAIN, TAG, 'Internal error occurred, attempting retry...');
        await retryGetPolicies();
        break;
      case 1006200001:
        hilog.error(DOMAIN, TAG, 'General error occurred during query');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: ${errorMessage}`);
    }
  }
}

async function retryGetPolicies(): Promise<void> {
  try {
    hilog.info(DOMAIN, TAG, 'Retrying to get super privacy policies...');
    const policyInfo = await superPrivacyMode.getSuperPrivacyPolicies();
    hilog.info(DOMAIN, TAG, `Retry successful, mode: ${policyInfo.superPrivacyMode}`);
  } catch (retryErr) {
    hilog.error(DOMAIN, TAG, `Retry failed: ${retryErr?.message}`);
  }
}

// 检查设备是否支持超级隐私模式，错误码 1006200005 表示设备不支持
export async function checkDeviceSupport(): Promise<boolean> {
  try {
    await superPrivacyMode.getSuperPrivacyPolicies();
    hilog.info(DOMAIN, TAG, 'Device supports super privacy mode');
    return true;
  } catch (err) {
    if (err?.code === 1006200005) {
      hilog.warn(DOMAIN, TAG, 'Device does NOT support super privacy mode');
      return false;
    }
    hilog.error(DOMAIN, TAG, `Error checking device support: ${err?.message}`);
    return false;
  }
}

// 带降级的查询：设备不支持(1006200005)返回null，内部错误(1006200002)重试一次
export async function getPrivacyPoliciesWithFallback(): Promise<any | null> {
  try {
    const policyInfo = await superPrivacyMode.getSuperPrivacyPolicies();
    return policyInfo;
  } catch (err) {
    const errorCode = err?.code;
    
    if (errorCode === 1006200005) {
      hilog.warn(DOMAIN, TAG, 'Device not supported, returning null');
      return null;
    }
    
    if (errorCode === 1006200002) {
      hilog.warn(DOMAIN, TAG, 'Internal error, retrying once...');
      try {
        const policyInfo = await superPrivacyMode.getSuperPrivacyPolicies();
        return policyInfo;
      } catch (retryErr) {
        hilog.error(DOMAIN, TAG, 'Retry failed');
        return null;
      }
    }
    
    hilog.error(DOMAIN, TAG, 'Unknown error, returning null');
    return null;
  }
}

export class SuperPrivacyPolicyManager {
  private lastKnownPolicy: any | null = null;
  
  async updatePolicy(): Promise<void> {
    try {
      this.lastKnownPolicy = await superPrivacyMode.getSuperPrivacyPolicies();
      hilog.info(DOMAIN, TAG, 'Policy updated successfully');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to update policy: ${err?.message}`);
      this.lastKnownPolicy = null;
    }
  }
  
  getLastKnownPolicy(): any | null {
    return this.lastKnownPolicy;
  }
  
  isFeatureAvailable(featureName: string): boolean {
    if (!this.lastKnownPolicy) {
      hilog.warn(DOMAIN, TAG, 'No policy information available');
      return true;
    }
    
    const policies = this.lastKnownPolicy.superPrivacyPolicies;
    const featureStatus = policies[featureName];
    
    if (featureStatus === 'disabled') {
      hilog.info(DOMAIN, TAG, `Feature ${featureName} is disabled by super privacy mode`);
      return false;
    }
    
    return true;
  }
  
  isSuperPrivacyActive(): boolean {
    if (!this.lastKnownPolicy) {
      return false;
    }
    
    const mode = this.lastKnownPolicy.superPrivacyMode;
    return mode !== superPrivacyMode.SuperPrivacyMode.OFF;
  }
}
