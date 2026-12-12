import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

async function removeAssetAsync(alias: string): Promise<void> {
  // 按别名删除单条，操作不可逆
  let query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(alias));

  try {
    await asset.remove(query);
    console.info(`Succeeded in removing Asset with alias: ${alias}`);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to remove Asset. Code is ${err.code}, message is ${err.message}`);
    throw err;
  }
}

async function main(): Promise<void> {
  try {
    await removeAssetAsync('demo_alias');
    console.info('Asset removal completed successfully');
  } catch (error) {
    console.error('Asset removal failed:', error);
  }
}