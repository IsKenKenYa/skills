import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

async function batchUpdateAssets(): Promise<void> {
  let srcAttrs: asset.AssetMap[] = [];
  
  let srcAttr1: asset.AssetMap = new Map();
  srcAttr1.set(asset.Tag.ALIAS, stringToArray('demo_alias1'));
  srcAttrs.push(srcAttr1);
  
  let srcAttr2: asset.AssetMap = new Map();
  srcAttr2.set(asset.Tag.ALIAS, stringToArray('demo_alias2'));
  srcAttrs.push(srcAttr2);
  
  let destAttrs: asset.AssetMap[] = [];
  
  let destAttr1: asset.AssetMap = new Map();
  destAttr1.set(asset.Tag.SECRET, stringToArray('demo_pwd_new1'));
  destAttrs.push(destAttr1);
  
  let destAttr2: asset.AssetMap = new Map();
  destAttr2.set(asset.Tag.SECRET, stringToArray('demo_pwd_new2'));
  destAttrs.push(destAttr2);
  
  try {
    // 批量更新（API 26+）：sourceAttributes与destAttributes等长，1-100条
    const result: asset.BatchResult = await asset.batchUpdate(srcAttrs, destAttrs);
    
    // 批量操作返回BatchResult对象，包含failedCount和failedErrorInfos
    console.info(`Succeeded in batch updating Asset, failedCount: ${result.failedCount}`);
    
    if (result.failedCount > 0) {
      console.warn(`Batch update completed with ${result.failedCount} failures`);
      for (let i = 0; i < result.failedErrorInfos.length; i++) {
        const errorInfo = result.failedErrorInfos[i];
        console.error(`Failed to update Asset at index ${errorInfo.index},
          errCode: ${errorInfo.errCode}, message: ${errorInfo.message}`);
      }
    } else {
      console.info('All assets updated successfully');
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to batch update Asset. Code is ${err.code}, message is ${err.message}`);
  }
}

async function batchUpdateWithLabels(): Promise<void> {
  let srcAttrs: asset.AssetMap[] = [];
  
  let srcAttr1: asset.AssetMap = new Map();
  srcAttr1.set(asset.Tag.ALIAS, stringToArray('alias_with_label1'));
  srcAttrs.push(srcAttr1);
  
  let srcAttr2: asset.AssetMap = new Map();
  srcAttr2.set(asset.Tag.ALIAS, stringToArray('alias_with_label2'));
  srcAttrs.push(srcAttr2);
  
  let destAttrs: asset.AssetMap[] = [];
  
  let destAttr1: asset.AssetMap = new Map();
  destAttr1.set(asset.Tag.SECRET, stringToArray('new_secret1'));
  destAttr1.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('new_label1'));
  destAttrs.push(destAttr1);
  
  let destAttr2: asset.AssetMap = new Map();
  destAttr2.set(asset.Tag.SECRET, stringToArray('new_secret2'));
  destAttr2.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('new_label2'));
  destAttrs.push(destAttr2);
  
  try {
    const result = await asset.batchUpdate(srcAttrs, destAttrs);
    console.info(`Batch update completed, failures: ${result.failedCount}`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Batch update failed: ${err.code}, ${err.message}`);
  }
}

async function batchUpdateInGroup(groupId: string): Promise<void> {
  let srcAttrs: asset.AssetMap[] = [];
  
  for (let i = 1; i <= 10; i++) {
    let srcAttr: asset.AssetMap = new Map();
    srcAttr.set(asset.Tag.ALIAS, stringToArray(`group_alias_${i}`));
    srcAttr.set(asset.Tag.GROUP_ID, stringToArray(groupId));
    srcAttrs.push(srcAttr);
  }
  
  let destAttrs: asset.AssetMap[] = [];
  
  for (let i = 1; i <= 10; i++) {
    let destAttr: asset.AssetMap = new Map();
    destAttr.set(asset.Tag.SECRET, stringToArray(`group_secret_${i}_new`));
    destAttrs.push(destAttr);
  }
  
  try {
    const result = await asset.batchUpdate(srcAttrs, destAttrs);
    console.info(`Group batch update completed, failures: ${result.failedCount}`);
    
    if (result.failedCount > 0) {
      result.failedErrorInfos.forEach((errorInfo) => {
        console.error(`Failed at index ${errorInfo.index}: ${errorInfo.message}`);
      });
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Group batch update failed: ${err.code}, ${err.message}`);
  }
}

async function batchUpdateLargeDataset(
  aliases: string[],
  newSecrets: string[],
  batchSize: number = 100
): Promise<void> {
  if (aliases.length !== newSecrets.length) {
    throw new Error('Aliases and secrets arrays must have the same length');
  }
  
  const totalCount = aliases.length;
  console.info(`Starting batch update for ${totalCount} assets with batch size ${batchSize}`);
  
  for (let batchStart = 0; batchStart < totalCount; batchStart += batchSize) {
    const batchEnd = Math.min(batchStart + batchSize, totalCount);
    const currentBatchSize = batchEnd - batchStart;
    
    let srcAttrs: asset.AssetMap[] = [];
    let destAttrs: asset.AssetMap[] = [];
    
    for (let i = batchStart; i < batchEnd; i++) {
      let srcAttr: asset.AssetMap = new Map();
      srcAttr.set(asset.Tag.ALIAS, stringToArray(aliases[i]));
      srcAttrs.push(srcAttr);
      
      let destAttr: asset.AssetMap = new Map();
      destAttr.set(asset.Tag.SECRET, stringToArray(newSecrets[i]));
      destAttrs.push(destAttr);
    }
    
    try {
      const result = await asset.batchUpdate(srcAttrs, destAttrs);
      const batchNum = Math.floor(batchStart / batchSize) + 1;
      console.info(`Batch ${batchNum} (${currentBatchSize} assets) completed, failures: ${result.failedCount}`);
      
      if (result.failedCount > 0) {
        result.failedErrorInfos.forEach((errorInfo) => {
          const globalIndex = batchStart + errorInfo.index;
          console.error(`Asset at global index ${globalIndex} failed: ${errorInfo.errCode}`);
        });
      }
      
      await new Promise(resolve => setTimeout(resolve, 100));
    } catch (error) {
      const err = error as BusinessError;
      const batchNum = Math.floor(batchStart / batchSize) + 1;
      console.error(`Batch ${batchNum} failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }
  
  console.info('All batches completed successfully');
}

async function verifyAssetsBeforeUpdate(aliases: string[]): Promise<boolean> {
  for (const alias of aliases) {
    try {
      let query: asset.AssetMap = new Map();
      query.set(asset.Tag.ALIAS, stringToArray(alias));
      query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ATTRIBUTES);
      
      const result = await asset.query(query);
      if (result.length === 0) {
        console.error(`Asset with alias '${alias}' not found`);
        return false;
      }
    } catch (error) {
      const err = error as BusinessError;
      // 24000002：资产不存在
      if (err.code === 24000002) {
        console.error(`Asset with alias '${alias}' does not exist`);
        return false;
      }
      console.error(`Error querying asset '${alias}': ${err.message}`);
      return false;
    }
  }
  console.info('All assets verified successfully');
  return true;
}

export {
  batchUpdateAssets,
  batchUpdateWithLabels,
  batchUpdateInGroup,
  batchUpdateLargeDataset,
  verifyAssetsBeforeUpdate
};