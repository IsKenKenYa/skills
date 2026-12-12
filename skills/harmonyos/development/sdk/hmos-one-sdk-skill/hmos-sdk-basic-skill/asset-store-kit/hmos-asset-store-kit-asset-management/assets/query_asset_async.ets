import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

function arrayToString(arr: Uint8Array): string {
  let textDecoder = util.TextDecoder.create('utf-8', { ignoreBOM: true });
  let str = textDecoder.decodeToString(arr, { stream: false });
  return str;
}

async function queryAssetSecret(alias: string): Promise<string | null> {
  let query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(alias));
  // RETURN_TYPE为ALL表示查询明文，需解密，耗时较长
  query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);

  try {
    let res: Array<asset.AssetMap> = await asset.query(query);
    if (res.length > 0) {
      let secret: Uint8Array = res[0].get(asset.Tag.SECRET) as Uint8Array;
      return arrayToString(secret);
    }
    return null;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to query asset secret. Code: ${err.code}, Message: ${err.message}`);
    throw error;
  }
}

async function queryAssetAttributes(alias: string): Promise<asset.AssetMap | null> {
  let query: asset.AssetMap = new Map();
  query.set(asset.Tag.ALIAS, stringToArray(alias));
  // RETURN_TYPE为ATTRIBUTES表示仅查询属性，无需解密，耗时短
  query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ATTRIBUTES);

  try {
    let res: Array<asset.AssetMap> = await asset.query(query);
    if (res.length > 0) {
      return res[0];
    }
    return null;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to query asset attributes. Code: ${err.code}, Message: ${err.message}`);
    throw error;
  }
}

async function main(): Promise<void> {
  try {
    let secret: string | null = await queryAssetSecret('demo_alias');
    if (secret) {
      console.info(`Secret: ${secret}`);
    }

    let attributes: asset.AssetMap | null = await queryAssetAttributes('demo_alias');
    if (attributes) {
      let accessibility: number = attributes.get(asset.Tag.ACCESSIBILITY) as number;
      console.info(`Accessibility: ${accessibility}`);
    }
  } catch (error) {
    console.error('Query failed');
  }
}

main();