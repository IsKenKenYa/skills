import { tag, nfcController } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want, bundleManager } from '@kit.AbilityKit';

const TAG_DOMAIN = 0x0000;
const TAG_TAG = 'NfcForegroundRead';

let nfcTagElementName: bundleManager.ElementName;
let foregroundRegister: boolean;

async function readerModeCb(error: BusinessError, tagInfo: tag.TagInfo) {
  if (!error) {
    hilog.info(TAG_DOMAIN, TAG_TAG, 'readerModeCb: tag found');
    
    // 获取特定技术类型的NFC标签对象
    if (tagInfo == null) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb tagInfo is invalid');
      return;
    }
    
    if (tagInfo.uid == null) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb uid is invalid');
      return;
    }
    
    if (tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb technology is invalid');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'Tag UID: %{public}s', JSON.stringify(tagInfo.uid));
    hilog.info(TAG_DOMAIN, TAG_TAG, 'Tag technologies: %{public}s', JSON.stringify(tagInfo.technology));
    
    // 标签里面可能支持多种技术类型，选择特定的技术类型接口，完成标签数据的读取或写入
    // 下面示例代码，使用IsoDep完成标签数据的读取或写入
    let isoDep: tag.IsoDepTag | null = null;
    for (let i = 0; i < tagInfo.technology.length; i++) {
      if (tagInfo.technology[i] == tag.ISO_DEP) {
        try {
          isoDep = tag.getIsoDep(tagInfo);
          hilog.info(TAG_DOMAIN, TAG_TAG, 'getIsoDep succeeded');
        } catch (error) {
          hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb getIsoDep error = %{public}s', JSON.stringify(error));
          return;
        }
      }
      // 也可以按需选择其它类型的技术读写标签
    }
    
    if (isoDep == null) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb getIsoDep is invalid');
      fallbackReadTag(tagInfo);
      return;
    }
    
    // 使用IsoDep技术连接到NFC标签
    try {
      isoDep.connect();
      hilog.info(TAG_DOMAIN, TAG_TAG, 'isoDep.connect succeeded');
    } catch (error) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb isoDep.connect() error = %{public}s', JSON.stringify(error));
      return;
    }
    
    if (!isoDep.isConnected()) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb isoDep.isConnected() false.');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'Tag connected successfully');
    
    // 发送指令到已连接的标签，获取标签的响应数据
    let cmdData = [0x00, 0xA4, 0x04, 0x00, 0x0A, 0xA0, 0x00, 0x00, 0x00, 0x62, 0x03, 0x01, 0x0C, 0x01, 0x01]; // 修改为正确的访问标签的指令数据
    try {
      isoDep.transmit(cmdData).then((response: number[]) => {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() response = %{public}s.', JSON.stringify(response));
      }).catch((err: BusinessError) => {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() err = %{public}s.', JSON.stringify(err));
        handleTransmitError(err);
        return;
      });
    } catch (businessError) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() businessError = %{public}s.', JSON.stringify(businessError));
      return;
    }
  } else {
    hilog.error(TAG_DOMAIN, TAG_TAG, 'readerModeCb error %{public}s', JSON.stringify(error));
    handleReaderModeError(error);
  }
}

async function fallbackReadTag(tagInfo: tag.TagInfo): Promise<void> {
  hilog.info(TAG_DOMAIN, TAG_TAG, 'Attempting fallback read...');
  
  let techList = tagInfo.technology;
  
  if (techList.includes(tag.NFC_A)) {
    try {
      let nfcA = tag.getNfcA(tagInfo);
      nfcA.connect();
      if (nfcA.isConnected()) {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'NfcA fallback succeeded');
        let response = nfcA.transmit([0x30, 0x00]);
        hilog.info(TAG_DOMAIN, TAG_TAG, 'NfcA response: %{public}s', JSON.stringify(response));
        return;
      }
    } catch (error) {
      hilog.warn(TAG_DOMAIN, TAG_TAG, 'NfcA fallback failed: %{public}s', JSON.stringify(error));
    }
  }
  
  if (techList.includes(tag.NDEF)) {
    try {
      let ndef = tag.getNdef(tagInfo);
      let ndefMessage = ndef.getNdefMessage();
      if (ndefMessage != null) {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'NDEF fallback succeeded');
        let records = ndefMessage.getNdefRecords();
        hilog.info(TAG_DOMAIN, TAG_TAG, 'NDEF records count: %{public}d', records.length);
        return;
      }
    } catch (error) {
      hilog.warn(TAG_DOMAIN, TAG_TAG, 'NDEF fallback failed: %{public}s', JSON.stringify(error));
    }
  }
  
  hilog.error(TAG_DOMAIN, TAG_TAG, 'All fallback attempts failed, please re-touch the tag');
}

function handleTransmitError(error: BusinessError): void {
  switch (error.code) {
    case 401:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Parameter check failed: %{public}s', error.message);
      break;
    case 801:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Capability not supported: %{public}s', error.message);
      break;
    case 3100201:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Tag running state abnormal: %{public}s', error.message);
      break;
    default:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Unknown error: %{public}s', error.message);
  }
}

function handleReaderModeError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Permission denied: %{public}s', error.message);
      break;
    case 401:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Parameter check failed: %{public}s', error.message);
      break;
    case 801:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Capability not supported: %{public}s', error.message);
      break;
    case 3100201:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Tag running state abnormal: %{public}s', error.message);
      break;
    case 3100202:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Element state invalid: %{public}s', error.message);
      break;
    default:
      hilog.error(TAG_DOMAIN, TAG_TAG, 'Unknown error: %{public}s', error.message);
  }
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    hilog.info(TAG_DOMAIN, TAG_TAG, '%{public}s', 'Ability onCreate');
    
    // 判断设备是否支持NFC能力
    if (!canIUse("SystemCapability.Communication.NFC.Core")) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'NFC System Capability not supported.');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'NFC capability check passed');
    
    // 根据应用程序信息，初始化正确的值
    nfcTagElementName = {
      bundleName: want.bundleName ?? '',
      abilityName: want.abilityName ?? '',
      moduleName: want.moduleName,
    };
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'ElementName initialized: %{public}s', JSON.stringify(nfcTagElementName));
  }

  // 应用进入前台，调用tag模块中前台优先的接口，使能前台应用程序优先处理所发现的NFC标签功能
  onForeground() {
    hilog.info(TAG_DOMAIN, TAG_TAG, '%{public}s', 'Ability onForeground');
    
    if (nfcTagElementName != undefined) {
      // 根据业务需要，选择需要读取标签的通信技术
      let techList: number[] = [tag.NFC_A, tag.NFC_B, tag.NFC_F, tag.NFC_V, tag.ISO_DEP, tag.NDEF];
      
      try {
        tag.on('readerMode', nfcTagElementName, techList, readerModeCb);
        foregroundRegister = true;
        hilog.info(TAG_DOMAIN, TAG_TAG, 'tag.on readerMode registered successfully');
      } catch (error) {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'on readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }

  // 退出应用程序NFC标签页面时，调用tag模块退出前台优先功能
  onBackground() {
    hilog.info(TAG_DOMAIN, TAG_TAG, '%{public}s', 'Ability onBackground');
    
    if (foregroundRegister) {
      foregroundRegister = false;
      try {
        tag.off('readerMode', nfcTagElementName);
        hilog.info(TAG_DOMAIN, TAG_TAG, 'tag.off readerMode unregistered successfully');
      } catch (error) {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'off readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }

  onDestroy() {
    hilog.info(TAG_DOMAIN, TAG_TAG, '%{public}s', 'Ability onDestroy');
    
    if (foregroundRegister) {
      foregroundRegister = false;
      try {
        tag.off('readerMode', nfcTagElementName);
        hilog.info(TAG_DOMAIN, TAG_TAG, 'tag.off readerMode unregistered in onDestroy');
      } catch (error) {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'off readerMode error in onDestroy = %{public}s', JSON.stringify(error));
      }
    }
  }
}