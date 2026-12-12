import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

export class AssetBatchRemover {
  async batchRemoveAssets(aliases: string[]): Promise<void> {
    if (aliases.length === 0) {
      throw new Error('Alias list cannot be empty');
    }
    
    if (aliases.length > 100) {
      // 批量操作单次最多100条，超过需分批处理
      throw new Error('Maximum batch remove limit is 100 assets');
    }
    
    try {
      let assetsToBeRemoved: asset.AssetMap[] = [];
      
      for (let alias of aliases) {
        let query: asset.AssetMap = new Map();
        query.set(asset.Tag.ALIAS, stringToArray(alias));
        assetsToBeRemoved.push(query);
      }
      
      // 批量删除（API 26+），batchRemove为原子操作，要么全部成功要么全部失败
      await asset.batchRemove(assetsToBeRemoved);
      console.info('Succeeded in batch removing Asset.');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to batch remove Asset. Code is ${err.code}, message is ${err.message}`);
      throw error;
    }
  }
  
  async batchRemoveAssetsByGroup(aliases: string[], groupId: string): Promise<void> {
    if (aliases.length === 0) {
      throw new Error('Alias list cannot be empty');
    }
    
    if (aliases.length > 100) {
      throw new Error('Maximum batch remove limit is 100 assets');
    }
    
    try {
      let assetsToBeRemoved: asset.AssetMap[] = [];
      
      for (let alias of aliases) {
        let query: asset.AssetMap = new Map();
        query.set(asset.Tag.ALIAS, stringToArray(alias));
        query.set(asset.Tag.GROUP_ID, stringToArray(groupId));
        assetsToBeRemoved.push(query);
      }
      
      await asset.batchRemove(assetsToBeRemoved);
      console.info('Succeeded in batch removing Asset by group.');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to batch remove Asset by group. Code is ${err.code}, message is ${err.message}`);
      throw error;
    }
  }
  
  async batchRemoveLargeAssets(aliases: string[]): Promise<void> {
    const batchSize = 100;
    
    for (let i = 0; i < aliases.length; i += batchSize) {
      const batch = aliases.slice(i, i + batchSize);
      await this.batchRemoveAssets(batch);
      console.info(`Succeeded in batch removing ${batch.length} assets (batch ${Math.floor(i / batchSize) + 1})`);
    }
  }
  
  async batchRemoveAssetsWithFallback(aliases: string[]): Promise<{ success: string[], failed: string[] }> {
    let success: string[] = [];
    let failed: string[] = [];
    
    try {
      await this.batchRemoveAssets(aliases);
      success = aliases;
      console.info('All assets removed successfully.');
    } catch (error) {
      let err = error as BusinessError;
      
      if (err.code === 24000002) {
        // 24000002：删除不存在资产返回NOT_FOUND，降级为逐条删除
        console.warn('Some assets not found. Trying to remove existing assets one by one...');
        
        for (let alias of aliases) {
          try {
            let query: asset.AssetMap = new Map();
            query.set(asset.Tag.ALIAS, stringToArray(alias));
            await asset.remove(query);
            success.push(alias);
            console.info(`Succeeded in removing asset: ${alias}`);
          } catch (singleError) {
            failed.push(alias);
            let singleErr = singleError as BusinessError;
            console.warn(`Failed to remove asset ${alias}: ${singleErr.message}`);
          }
        }
      } else {
        throw error;
      }
    }
    
    return { success, failed };
  }
}

async function main(): Promise<void> {
  let remover = new AssetBatchRemover();
  
  try {
    await remover.batchRemoveAssets(['demo_alias1', 'demo_alias2']);
    console.info('Batch remove completed successfully.');
  } catch (error) {
    console.error('Batch remove failed:', error);
  }
}

main();