/**
 * 更新安全管控策略示例 - Promise方式
 * 
 * 功能说明:
 * - 使用Promise异步回调方式更新企业安全管控策略
 * - 设置网络拦截、USB管控、蓝牙/星闪管控等策略
 * - 需要ohos.permission.SET_FILE_GUARD_POLICY权限
 * 
 * API版本: 4.0.0(10)
 * 系统能力: SystemCapability.PCService.FileGuard
 */

import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 更新安全管控策略 - Promise方式
 * 包含网络拦截、USB管控、蓝牙管控、文件审计等完整策略配置
 */
async function updatePolicyPromise(): Promise<void> {
  // 初始化FileGuard对象
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  
  // 构建策略JSON字符串
  let policy: string = '{' +
    '"net_intercept_toggle":1,' +
    '"default_policy":1,' +
    '"net_reject_cache_time":30,' +
    '"boundary":["10.0.0.0-10.255.255.255","172.16.0.0-172.31.255.255"],' +
    '"netsegment_trustlist":["10.0.0.0-10.255.255.255"],' +
    '"netsegment_blocklist":["172.16.0.0-172.31.255.255","192.168.0.0-192.168.255.255"],' +
    '"netsegment_update_type":0,' +
    '"usb_intercept_toggle":1,' +
    '"smb_client_intercept_toggle":1,' +
    '"smb_server_intercept_toggle":1,' +
    '"new_file_audit_toggle":1,' +
    '"kia_variant_toggle":1,' +
    '"audit_filter_toggle":1,' +
    '"bluetooth_intercept_toggle":["bt_socket","bt_ble","bt_opp"],' +
    '"bluetooth_intercept_time":30,' +
    '"nearlink_intercept_toggle":["nearlink_ssap","nearlink_dataTransfer"],' +
    '"nearlink_intercept_time":30,' +
    '"trust_app_list":["ohos.app.hap.myapplication_BPch04bPYBrkJX8RAsmiGDbHFaG+BYvhkg4TK4fHQzJOL4VnoBCZU3boBBXGVEB+M/j0X2nnd7KVeyWuEORVxI2g="],' +
    '"kia_file_access_toggle":0' +
  '}';
  
  try {
    // 调用updatePolicy接口
    await guard.updatePolicy(policy);
    
    // 更新成功
    console.info(`Succeeded in updating policy.`);
    console.info(`Policy has been distributed to system for execution.`);
  } catch (err) {
    // 更新失败,处理错误
    let error: BusinessError = err as BusinessError;
    console.error(`Failed to update policy. Code: ${error.code}, message: ${error.message}.`);
    
    // 根据错误码进行针对性处理
    switch (error.code) {
      case 201:
        console.error('Permission denied. Please apply for ohos.permission.SET_FILE_GUARD_POLICY permission.');
        break;
      case 401:
        console.error('The parameter check failed. Please check policy JSON format and field names.');
        break;
      default:
        console.error('Unknown error occurred.');
        break;
    }
  }
}

/**
 * 更新带标签的分级管控策略 - Promise方式
 * 为不同标签的文件设置不同的管控策略
 */
async function updatePolicyWithTagPromise(): Promise<void> {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  
  // 构建带标签的策略
  let policyWithTag: string = '{' +
    '"net_intercept_toggle":1,' +
    '"default_policy":1,' +
    '"net_reject_cache_time":30,' +
    '"boundary":["10.0.0.0-10.255.255.255","172.16.0.0-172.31.255.255"],' +
    '"netsegment_trustlist":["10.0.0.0-10.255.255.255"],' +
    '"netsegment_blocklist":["172.16.0.0-172.31.255.255","192.168.0.0-192.168.255.255"],' +
    '"netsegment_update_type":0,' +
    '"usb_intercept_toggle":1,' +
    '"smb_client_intercept_toggle":1,' +
    '"smb_server_intercept_toggle":1,' +
    '"new_file_audit_toggle":1,' +
    '"kia_variant_toggle":1,' +
    '"audit_filter_toggle":1,' +
    '"bluetooth_intercept_toggle":["bt_socket","bt_ble","bt_opp"],' +
    '"bluetooth_intercept_time":30,' +
    '"nearlink_intercept_toggle":["nearlink_ssap","nearlink_dataTransfer"],' +
    '"nearlink_intercept_time":30,' +
    '"trust_app_list":["ohos.app.hap.myapplication_BPch04bPYBrkJX8RAsmiGDbHFaG+BYvhkg4TK4fHQzJOL4VnoBCZU3boBBXGVEB+M/j0X2nnd7KVeyWuEORVxI2g="],' +
    '"kia_file_access_toggle":0,' +
    '"Tag1":{' +
    '  "tag":"sensitive",' +
    '  "usb_intercept_toggle":1,' +
    '  "net_intercept_toggle":1,' +
    '  "boundary":["10.0.0.0-10.255.255.255"],' +
    '  "netsegment_trustlist":["10.0.0.0-10.255.255.255"],' +
    '  "netsegment_blocklist":["192.168.0.0-192.168.255.255"]' +
    '}' +
  '}';
  
  try {
    await guard.updatePolicy(policyWithTag);
    console.info(`Succeeded in updating policy with tag.`);
    console.info(`Tag-based policy has been applied.`);
  } catch (err) {
    let error: BusinessError = err as BusinessError;
    console.error(`Failed to update policy with tag. Code: ${error.code}, message: ${error.message}.`);
  }
}

/**
 * 更新策略并验证 - Promise方式
 * 更新策略后立即获取验证是否生效
 */
async function updateAndVerifyPolicy(): Promise<void> {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let policy: string = '{"net_intercept_toggle":1,"default_policy":0}';
  
  try {
    // 更新策略
    await guard.updatePolicy(policy);
    console.info(`Policy updated successfully.`);
    
    // 获取策略验证
    let currentPolicy: string | null = await guard.getPolicy();
    if (currentPolicy !== null) {
      console.info(`Current policy verified. Length: ${currentPolicy.length}`);
    } else {
      console.warn(`Policy is null after update.`);
    }
  } catch (err) {
    let error: BusinessError = err as BusinessError;
    console.error(`Update and verify failed. Code: ${error.code}, message: ${error.message}.`);
  }
}

/**
 * 重试机制 - Promise方式
 * 网络失败时自动重试
 */
async function updatePolicyWithRetry(maxRetries: number = 3): Promise<void> {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let policy: string = '{"net_intercept_toggle":1}';
  
  for (let retry: number = 0; retry < maxRetries; retry++) {
    try {
      await guard.updatePolicy(policy);
      console.info(`Succeeded in updating policy.`);
      return;
    } catch (err) {
      let error: BusinessError = err as BusinessError;
      
      // 权限或参数错误不需要重试
      if (error.code === 201 || error.code === 401) {
        console.error(`Permanent error. Code: ${error.code}`);
        return;
      }
      
      console.warn(`Retry ${retry + 1}/${maxRetries}. Error: ${error.message}`);
      
      if (retry < maxRetries - 1) {
        // 等待1秒后重试
        await new Promise<void>((resolve) => setTimeout(resolve, 1000));
      } else {
        console.error('Max retries reached. Failed to update policy.');
      }
    }
  }
}

/**
 * 主函数 - 执行策略更新
 */
async function main(): Promise<void> {
  console.info('=== Enterprise Data Guard Kit - Update Policy Demo (Promise) ===');
  
  // 更新基础策略
  await updatePolicyPromise();
  
  // 更新带标签策略
  await updatePolicyWithTagPromise();
  
  // 更新并验证
  await updateAndVerifyPolicy();
  
  console.info('All policy update operations completed.');
}

// 导出函数供外部调用
export { updatePolicyPromise, updatePolicyWithTagPromise, updateAndVerifyPolicy, updatePolicyWithRetry, main };