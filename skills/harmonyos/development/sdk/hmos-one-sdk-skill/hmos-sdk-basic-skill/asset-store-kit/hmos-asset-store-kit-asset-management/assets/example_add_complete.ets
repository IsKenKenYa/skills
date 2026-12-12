import { asset } from '@kit.AssetStoreKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';

function stringToArray(str: string): Uint8Array {
  let textEncoder = new util.TextEncoder();
  return textEncoder.encodeInto(str);
}

async function addAssetWithFullErrorHandling(): Promise<void> {
  let attr: asset.AssetMap = new Map();
  // SECRET：关键资产明文，1-1024字节，必选
  attr.set(asset.Tag.SECRET, stringToArray('demo_pwd'));
  // ALIAS：关键资产别名，唯一索引，1-256字节，必选
  attr.set(asset.Tag.ALIAS, stringToArray('demo_alias'));
  // ACCESSIBILITY：锁屏状态访问控制，DEVICE_FIRST_UNLOCKED为首次解锁后可访问（默认值）
  attr.set(asset.Tag.ACCESSIBILITY, asset.Accessibility.DEVICE_FIRST_UNLOCKED);
  // DATA_LABEL_NORMAL_1：无完整性保护，可更新；注意该属性不会被加密，禁止存储敏感个人数据
  attr.set(asset.Tag.DATA_LABEL_NORMAL_1, stringToArray('demo_label'));
  
  try {
    await asset.add(attr).then(() => {
      console.info('Succeeded in adding Asset.');
    }).catch((err: BusinessError) => {
      switch (err.code) {
        case 201:
          // 调用方无权限：需申请ohos.permission.STORE_PERSISTENT_DATA权限
          console.error('Permission denied. Need ohos.permission.STORE_PERSISTENT_DATA permission.');
          break;
        case 401:
          // 参数错误：检查参数类型和取值范围
          console.error('Parameter error. Check parameter types and values.');
          break;
        case 24000001:
          // 关键资产服务不可用：稍后重试
          console.error('ASSET service is unavailable.');
          break;
        case 24000003:
          // 关键资产已存在（别名重复）：使用OVERWRITE策略或更换别名
          console.error('Asset already exists with the same ALIAS.');
          break;
        case 24000005:
          // 锁屏状态不匹配：设置锁屏密码或解锁设备后再访问
          console.error('Screen lock status does not match.');
          break;
        case 24000006:
          // 系统内存不足：关闭其他应用释放内存
          console.error('Insufficient memory.');
          break;
        case 24000007:
          console.error('Asset is corrupted.');
          break;
        case 24000008:
          console.error('Database operation failed.');
          break;
        case 24000009:
          console.error('Cryptography operation failed.');
          break;
        default:
          console.error(`Unknown error: ${err.code}, ${err.message}`);
          break;
      }
    });
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Exception caught: ${err.code}, ${err.message}`);
  }
}

addAssetWithFullErrorHandling();