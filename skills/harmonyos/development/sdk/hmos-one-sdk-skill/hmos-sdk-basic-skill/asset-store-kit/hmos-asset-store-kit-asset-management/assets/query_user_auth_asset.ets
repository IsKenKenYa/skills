import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { userAuth } from '@kit.UserAuthenticationKit';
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

async function userAuthenticate(challenge: Uint8Array): Promise<Uint8Array> {
  return new Promise((resolve, reject) => {
    const authParam: userAuth.AuthParam = {
      challenge: challenge,
      authType: [userAuth.UserAuthType.PIN],
      authTrustLevel: userAuth.AuthTrustLevel.ATL1,
    };
    const widgetParam: userAuth.WidgetParam = { title: '请输入锁屏密码' };
    try {
      let userAuthInstance = userAuth.getUserAuthInstance(authParam, widgetParam);
      userAuthInstance.on('result', {
        onResult(result) {
          if (result.result == userAuth.UserAuthResultCode.SUCCESS) {
            console.info('User identity authentication succeeded.');
            resolve(result.token);
          } else {
            console.error('User identity authentication failed.');
            reject(new Error('User authentication failed'));
          }
        }
      });
      userAuthInstance.start();
    } catch (error) {
      let err = error as BusinessError;
      console.error(`User identity authentication failed. Code is ${err.code}, message is ${err.message}`);
      reject(err);
    }
  })
}

function preQueryAsset(alias: string): Promise<Uint8Array> {
  return new Promise((resolve, reject) => {
    try {
      let query: asset.AssetMap = new Map();
      query.set(asset.Tag.ALIAS, stringToArray(alias));
      // step1：preQuery获取挑战值（32字节）
      asset.preQuery(query).then((challenge: Uint8Array) => {
        console.info('Succeeded in pre-querying Asset.');
        resolve(challenge);
      }).catch((err: BusinessError) => {
        console.error(`Failed to pre-query Asset. Code is ${err.code}, message is ${err.message}`);
        reject(err);
      })
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to pre-query Asset. Code is ${err.code}, message is ${err.message}`);
      reject(err);
    }
  });
}

async function queryUserAuthAssetWithChallenge(alias: string, challenge: Uint8Array, authToken: Uint8Array): Promise<string> {
  try {
    let query: asset.AssetMap = new Map();
    query.set(asset.Tag.ALIAS, stringToArray(alias));
    query.set(asset.Tag.RETURN_TYPE, asset.ReturnType.ALL);
    // step3：query查询明文，传入挑战值和授权令牌
    query.set(asset.Tag.AUTH_CHALLENGE, challenge);
    query.set(asset.Tag.AUTH_TOKEN, authToken);
    
    let res: asset.AssetMap[] = await asset.query(query);
    let secretStr: string = '';
    for (let i = 0; i < res.length; i++) {
      let secret: Uint8Array = res[i].get(asset.Tag.SECRET) as Uint8Array;
      secretStr = arrayToString(secret);
      console.info('Succeeded in getting asset secret.');
    }
    return secretStr;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to query Asset. Code is ${err.code}, message is ${err.message}`);
    throw error;
  }
}

async function postQueryAsset(challenge: Uint8Array) {
  let handle: asset.AssetMap = new Map();
  handle.set(asset.Tag.AUTH_CHALLENGE, challenge);
  try {
    // step4：postQuery释放资源，必须调用；否则触发24000016缓存超限错误
    await asset.postQuery(handle);
    console.info('Succeeded in post-querying Asset.');
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to post-query Asset. Code is ${err.code}, message is ${err.message}`);
  }
}

export async function queryUserAuthAsset(alias: string = 'user_auth_asset'): Promise<string> {
  let result: string = '';
  let challenge: Uint8Array | null = null;
  
  try {
    challenge = await preQueryAsset(alias);
    let authToken: Uint8Array = await userAuthenticate(challenge);
    result = await queryUserAuthAssetWithChallenge(alias, challenge, authToken);
    console.info('Succeeded in querying user-auth Asset.');
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to query user-auth Asset. Code is ${err.code}, message is ${err.message}`);
    result = '';
  } finally {
    if (challenge !== null) {
      await postQueryAsset(challenge);
    }
  }
  
  return result;
}

export async function queryUserAuthAssetBatch(aliases: string[]): Promise<Map<string, string>> {
  let results: Map<string, string> = new Map();
  
  for (let alias of aliases) {
    try {
      let secret: string = await queryUserAuthAsset(alias);
      results.set(alias, secret);
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to query asset ${alias}. Code: ${err.code}, Message: ${err.message}`);
      results.set(alias, '');
    }
  }
  
  return results;
}