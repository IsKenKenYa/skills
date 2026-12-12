import { tag } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';

const TAG_DOMAIN = 0x0000;
const TAG_TAG = 'NfcBackgroundRead';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    hilog.info(TAG_DOMAIN, TAG_TAG, '%{public}s', 'Ability onCreate');
    
    if (!canIUse("SystemCapability.Communication.NFC.Core")) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'NFC System Capability not supported.');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'NFC capability check passed');
    
    // 获取特定技术类型的NFC标签对象
    let tagInfo: tag.TagInfo;
    try {
      tagInfo = tag.getTagInfo(want);
      hilog.info(TAG_DOMAIN, TAG_TAG, 'getTagInfo succeeded');
    } catch (error) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'getTagInfo error = %{public}s', JSON.stringify(error));
      return;
    }
    
    if (tagInfo == null) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'tagInfo is invalid');
      return;
    }
    
    if (tagInfo.uid == null) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'uid is invalid');
      return;
    }
    
    if (tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'technology is invalid');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'Tag UID: %{public}s', JSON.stringify(tagInfo.uid));
    hilog.info(TAG_DOMAIN, TAG_TAG, 'Tag technologies: %{public}s', JSON.stringify(tagInfo.technology));
    
    this.processTagByTechnology(tagInfo);
  }

  private processTagByTechnology(tagInfo: tag.TagInfo): void {
    // 标签里面可能支持多种技术类型，选择特定的技术类型接口，完成标签数据的读取或写入
    // 下面示例代码，使用IsoDep完成标签数据的读取或写入
    let isoDep: tag.IsoDepTag | null = null;
    let nfcA: tag.NfcATag | null = null;
    let ndef: tag.NdefTag | null = null;
    
    for (let i = 0; i < tagInfo.technology.length; i++) {
      hilog.info(TAG_DOMAIN, TAG_TAG, 'Checking technology %{public}d: %{public}d', i, tagInfo.technology[i]);
      
      if (tagInfo.technology[i] == tag.ISO_DEP) {
        try {
          isoDep = tag.getIsoDep(tagInfo);
          hilog.info(TAG_DOMAIN, TAG_TAG, 'getIsoDep succeeded');
        } catch (error) {
          hilog.error(TAG_DOMAIN, TAG_TAG, 'getIsoDep error = %{public}s', JSON.stringify(error));
        }
      }
      
      if (tagInfo.technology[i] == tag.NFC_A) {
        try {
          nfcA = tag.getNfcA(tagInfo);
          hilog.info(TAG_DOMAIN, TAG_TAG, 'getNfcA succeeded');
        } catch (error) {
          hilog.error(TAG_DOMAIN, TAG_TAG, 'getNfcA error = %{public}s', JSON.stringify(error));
        }
      }
      
      if (tagInfo.technology[i] == tag.NDEF) {
        try {
          ndef = tag.getNdef(tagInfo);
          hilog.info(TAG_DOMAIN, TAG_TAG, 'getNdef succeeded');
        } catch (error) {
          hilog.error(TAG_DOMAIN, TAG_TAG, 'getNdef error = %{public}s', JSON.stringify(error));
        }
      }
    }
    
    if (isoDep != null) {
      this.readIsoDepTag(isoDep);
    } else if (nfcA != null) {
      this.readNfcATag(nfcA);
    } else if (ndef != null) {
      this.readNdefTag(ndef);
    } else {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'No supported tag technology found');
    }
  }

  private readIsoDepTag(isoDep: tag.IsoDepTag): void {
    // 使用IsoDep技术连接到NFC标签
    try {
      isoDep.connect();
      hilog.info(TAG_DOMAIN, TAG_TAG, 'isoDep.connect succeeded');
    } catch (error) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.connect() error = %{public}s', JSON.stringify(error));
      return;
    }
    
    if (!isoDep.isConnected()) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.isConnected() false.');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'IsoDep tag connected successfully');
    
    // 发送指令到已连接的标签，获取标签的响应数据
    let cmdData = [0x00, 0xA4, 0x04, 0x00, 0x0A, 0xA0, 0x00, 0x00, 0x00, 0x62, 0x03, 0x01, 0x0C, 0x01, 0x01]; // 修改为正确的访问标签的指令数据
    
    try {
      isoDep.transmit(cmdData).then((response: number[]) => {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() response = %{public}s.', JSON.stringify(response));
      }).catch((err: BusinessError) => {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() err = %{public}s.', JSON.stringify(err));
        this.handleTransmitError(err);
      });
    } catch (businessError) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'isoDep.transmit() businessError = %{public}s.', JSON.stringify(businessError));
    }
  }

  private readNfcATag(nfcA: tag.NfcATag): void {
    try {
      nfcA.connect();
      hilog.info(TAG_DOMAIN, TAG_TAG, 'nfcA.connect succeeded');
    } catch (error) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'nfcA.connect() error = %{public}s', JSON.stringify(error));
      return;
    }
    
    if (!nfcA.isConnected()) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'nfcA.isConnected() false.');
      return;
    }
    
    hilog.info(TAG_DOMAIN, TAG_TAG, 'NfcA tag connected successfully');
    
    try {
      nfcA.transmit([0x30, 0x00]).then((response: number[]) => {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'nfcA.transmit() response = %{public}s.', JSON.stringify(response));
      }).catch((err: BusinessError) => {
        hilog.error(TAG_DOMAIN, TAG_TAG, 'nfcA.transmit() err = %{public}s.', JSON.stringify(err));
        this.handleTransmitError(err);
      });
    } catch (businessError) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'nfcA.transmit() businessError = %{public}s.', JSON.stringify(businessError));
    }
  }

  private readNdefTag(ndef: tag.NdefTag): void {
    try {
      let ndefMessage = ndef.getNdefMessage();
      if (ndefMessage != null) {
        hilog.info(TAG_DOMAIN, TAG_TAG, 'getNdefMessage succeeded');
        let records = ndefMessage.getNdefRecords();
        hilog.info(TAG_DOMAIN, TAG_TAG, 'NDEF records count: %{public}d', records.length);
        
        for (let i = 0; i < records.length; i++) {
          let record = records[i];
          hilog.info(TAG_DOMAIN, TAG_TAG, 'Record %{public}d: rtdType=%{public}s, payload=%{public}s', 
            i, JSON.stringify(record.rtdType), JSON.stringify(record.payload));
        }
      }
    } catch (error) {
      hilog.error(TAG_DOMAIN, TAG_TAG, 'getNdefMessage error = %{public}s', JSON.stringify(error));
    }
  }

  private handleTransmitError(error: BusinessError): void {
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
}