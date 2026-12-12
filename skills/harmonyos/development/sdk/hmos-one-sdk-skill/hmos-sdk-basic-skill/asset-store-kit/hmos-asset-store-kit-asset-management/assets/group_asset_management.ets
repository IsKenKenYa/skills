import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

export class GroupAssetManager {
  private groupId: string;
  
  constructor(groupId: string) {
    this.groupId = groupId;
  }
  
  private stringToArray(str: string): Uint8Array {
    let textEncoder = new util.TextEncoder();
    return textEncoder.encodeInto(str);
  }
  
  private arrayToString(arr: Uint8Array): string {
    let textDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
    let str = textDecoder.decodeToString(arr, { stream: false });
    return str;
  }
  
  async addGroupAsset(secret: string, alias: string, label?: string): Promise<void> {
    let attr: asset.AssetMap = new Map();
    attr.set(asset.Tag.SECRET, this.stringToArray(secret));
    attr.set(asset.Tag.ALIAS, this.stringToArray(alias));
    // GROUP_ID：关键资产所属群组（API 18+），需在app.json5中配置assetAccessGroups
    attr.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    if (label) {
      attr.set(asset.Tag.DATA_LABEL_NORMAL_1, this.stringToArray(label));
    }
    
    try {
      await asset.add(attr);
      console.info('Succeeded in adding Asset to the group.');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to add Asset to the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
  
  async removeGroupAsset(alias?: string): Promise<void> {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    // 不指定ALIAS可删除群组内所有资产
    if (alias) {
      query.set(asset.Tag.ALIAS, this.stringToArray(alias));
    }
    
    try {
      await asset.remove(query);
      console.info('Succeeded in removing Asset from the group.');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to remove Asset from the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
  
  async updateGroupAsset(alias: string, newSecret: string, newLabel?: string): Promise<void> {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, this.stringToArray(alias));
    query.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    let attrsToUpdate: asset.AssetMap = new Map();
    attrsToUpdate.set(asset.Tag.SECRET, this.stringToArray(newSecret));
    
    if (newLabel) {
      attrsToUpdate.set(asset.Tag.DATA_LABEL_NORMAL_1, this.stringToArray(newLabel));
    }
    
    try {
      await asset.update(query, attrsToUpdate);
      console.info('Succeeded in updating Asset in the group.');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to update Asset in the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
  
  async queryGroupAssetPlaintext(alias: string): Promise<string> {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, this.stringToArray(alias));
    // 查询群组关键资产明文，RETURN_TYPE为ALL
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    query.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    try {
      let res: Array<asset.AssetMap> = await asset.query(query);
      if (res.length > 0) {
        let secret: Uint8Array = res[0].get(asset.Tag.SECRET) as Uint8Array;
        let secretStr: string = this.arrayToString(secret);
        console.info('Succeeded in querying Asset plaintext from the group.');
        return secretStr;
      }
      throw new Error('Asset not found');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to query Asset plaintext from the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
  
  async queryGroupAssetAttributes(alias: string): Promise<Map<string, any>> {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, this.stringToArray(alias));
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ATTRIBUTES);
    query.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    try {
      let res: Array<asset.AssetMap> = await asset.query(query);
      if (res.length > 0) {
        let attributes = new Map<string, any>();
        let accessibility: number = res[0].get(asset.Tag.ACCESSIBILITY) as number;
        attributes.set('accessibility', accessibility);
        
        if (res[0].has(asset.Tag.DATA_LABEL_NORMAL_1)) {
          let label: Uint8Array = res[0].get(asset.Tag.DATA_LABEL_NORMAL_1) as Uint8Array;
          attributes.set('label', this.arrayToString(label));
        }
        
        console.info('Succeeded in querying Asset attributes from the group.');
        return attributes;
      }
      throw new Error('Asset not found');
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to query Asset attributes from the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
  
  async queryAllGroupAssets(): Promise<Array<string>> {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ATTRIBUTES);
    query.set(asset.Tag.GROUP_ID, this.stringToArray(this.groupId));
    
    try {
      let res: Array<asset.AssetMap> = await asset.query(query);
      let aliases: Array<string> = [];
      
      for (let assetMap of res) {
        if (assetMap.has(asset.Tag.ALIAS)) {
          let alias: Uint8Array = assetMap.get(asset.Tag.ALIAS) as Uint8Array;
          aliases.push(this.arrayToString(alias));
        }
      }
      
      console.info(`Succeeded in querying all Assets from the group. Total: ${aliases.length}`);
      return aliases;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to query all Assets from the group. Code is ${err.code}, message is ${err.message}`);
      throw err;
    }
  }
}

export async function groupAssetManagementExample(): Promise<void> {
  const groupId = 'demo_group_id';
  const manager = new GroupAssetManager(groupId);
  
  try {
    await manager.addGroupAsset('demo_pwd', 'demo_alias', 'demo_label');
    console.info('Asset added successfully');
    
    let plaintext = await manager.queryGroupAssetPlaintext('demo_alias');
    console.info(`Plaintext: ${plaintext}`);
    
    let attributes = await manager.queryGroupAssetAttributes('demo_alias');
    console.info(`Attributes: accessibility=${attributes.get('accessibility')}, label=${attributes.get('label')}`);
    
    await manager.updateGroupAsset('demo_alias', 'demo_pwd_new', 'demo_label_new');
    console.info('Asset updated successfully');
    
    let updatedPlaintext = await manager.queryGroupAssetPlaintext('demo_alias');
    console.info(`Updated plaintext: ${updatedPlaintext}`);
    
    await manager.removeGroupAsset('demo_alias');
    console.info('Asset removed successfully');
    
  } catch (error) {
    console.error('Group asset management example failed:', error);
  }
}
