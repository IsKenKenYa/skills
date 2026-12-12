import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

async function addSyncAsset(alias: string, secret: string, label: string): Promise<void> {
  try {
    let attr: asset.AssetMap = new Map();
    attr.set(asset.Tag.SECRET, stringToArray(secret));
    attr.set(asset.Tag.ALIAS, stringToArray(alias));
    attr.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray(label));
    // SYNC_TYPE=TRUSTED_DEVICE表示同步到可信设备；设备需解锁且设置锁屏密码
    attr.set(asset.Tag.SYNC_TYPE, asset.SyncType.TRUSTED_DEVICE);
    
    await asset.add(attr);
    console.info('Succeeded in adding Asset with sync.');
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to add Asset with sync. Code is ${err?.code}, message is ${err?.message}`);
    throw error;
  }
}

async function querySyncResult(groupId?: Uint8Array, requireEncrypted?: boolean): Promise<asset.SyncResult> {
  try {
    let query: asset.AssetMap = new Map();
    
    if (requireEncrypted !== undefined) {
      query.set(asset.Tag.REQUIRE_ATTR_ENCRYPTED, requireEncrypted);
    }
    if (groupId !== undefined) {
      query.set(asset.Tag.GROUP_ID, groupId);
    }
    
    // 查询关键资产同步执行结果
    const result = await asset.querySyncResult(query);
    console.info(`Succeeded in querying sync result: ${JSON.stringify(result)}`);
    return result;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to query sync result of Asset. Code is ${err?.code}, message is ${err?.message}`);
    throw error;
  }
}

async function handleSyncError(error: BusinessError): Promise<void> {
  switch (error.code) {
    case 24000001:
      // 关键资产服务不可用：稍后重试
      console.error('Asset服务不可用，请稍后重试');
      break;
    case 24000003:
      // 关键资产已存在（别名重复）：使用不同的别名
      console.error('关键资产已存在，请使用不同的别名');
      break;
    case 24000005:
      // 锁屏状态不匹配：确保设备已解锁并设置密码
      console.error('锁屏状态不匹配，请确保设备已解锁并设置密码');
      break;
    case 24000006:
      // 系统内存不足：清理内存后重试
      console.error('系统内存不足，请清理内存后重试');
      break;
    case 24000007:
      console.error('关键资产损坏，请联系技术支持');
      break;
    case 24000008:
      console.error('数据库操作失败，请重试');
      break;
    case 24000010:
      console.error('进程通信错误，请检查系统状态');
      break;
    default:
      console.error(`未知错误: ${error.message}`);
  }
}

async function fallbackSync(alias: string, secret: string): Promise<void> {
  try {
    let attr: asset.AssetMap = new Map();
    attr.set(asset.Tag.SECRET, stringToArray(secret));
    attr.set(asset.Tag.ALIAS, stringToArray(alias));
    attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
    
    await asset.add(attr);
    console.warn('同步失败，已降级为本地存储');
  } catch (error) {
    console.warn('降级处理失败，请手动同步关键资产');
  }
}

export async function main(): Promise<void> {
  const alias = 'demo_alias';
  const secret = 'demo_pwd';
  const label = 'demo_label';
  
  try {
    await addSyncAsset(alias, secret, label);
    
    const syncResult = await querySyncResult();
    
    if (syncResult.resultCode === 0) {
      console.info('关键资产同步成功');
      console.info(`同步总数: ${syncResult.totalCount}, 失败数量: ${syncResult.failedCount}`);
    } else {
      console.error(`关键资产同步失败，错误码: ${syncResult.resultCode}`);
    }
  } catch (error) {
    let err = error as BusinessError;
    await handleSyncError(err);
    
    await fallbackSync(alias, secret);
  }
}
