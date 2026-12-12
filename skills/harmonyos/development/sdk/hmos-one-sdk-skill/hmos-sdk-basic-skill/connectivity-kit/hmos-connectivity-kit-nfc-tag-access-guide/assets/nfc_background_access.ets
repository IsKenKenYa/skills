import { tag } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';

const TAG = 'NfcBackgroundAccess';
const DOMAIN = 0x0000;

function processTag(tagInfo: tag.TagInfo) {
  // 标签里面可能支持多种技术类型，选择特定的技术类型接口，完成标签数据的读取或写入
  // 下面示例代码，使用IsoDep完成标签数据的读取或写入
  let isoDep: tag.IsoDepTag | null = null;
  for (let i = 0; i < tagInfo.technology.length; i++) {
    if (tagInfo.technology[i] == tag.ISO_DEP) {
      try {
        isoDep = tag.getIsoDep(tagInfo);
        hilog.info(DOMAIN, TAG, 'IsoDep tag object obtained');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'getIsoDep error = %{public}s', JSON.stringify(error));
        return;
      }
    }
  }

  if (isoDep == null) {
    hilog.error(DOMAIN, TAG, 'IsoDep technology not supported');
    return;
  }

  // 使用IsoDep技术连接到NFC标签
  try {
    isoDep.connect();
    hilog.info(DOMAIN, TAG, 'Tag connected');
  } catch (error) {
    let err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 'connect() error = %{public}s', JSON.stringify(error));
    return;
  }

  if (!isoDep.isConnected()) {
    hilog.error(DOMAIN, TAG, 'isConnected() false');
    return;
  }

  // 发送指令到已连接的标签，获取标签的响应数据
  let cmdData = [0x01, 0x02, 0x03, 0x04]; // 修改为正确的访问标签的指令数据
  try {
    isoDep.transmit(cmdData).then((response: number[]) => {
      hilog.info(DOMAIN, TAG, 'transmit() response = %{public}s', JSON.stringify(response));
    }).catch((err: BusinessError) => {
      hilog.error(DOMAIN, TAG, 'transmit() err = %{public}s', JSON.stringify(err));
      return;
    });
  } catch (businessError) {
    hilog.error(DOMAIN, TAG, 'transmit() businessError = %{public}s', JSON.stringify(businessError));
    return;
  }
}

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onCreate');

    // 获取特定技术类型的NFC标签对象
    let tagInfo: tag.TagInfo;
    try {
      tagInfo = tag.getTagInfo(want);
      hilog.info(DOMAIN, TAG, 'getTagInfo success');
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'getTagInfo error = %{public}s', JSON.stringify(error));
      return;
    }

    if (tagInfo == null) {
      hilog.error(DOMAIN, TAG, 'tagInfo is invalid');
      return;
    }
    if (tagInfo.uid == null) {
      hilog.error(DOMAIN, TAG, 'uid is invalid');
      return;
    }
    if (tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(DOMAIN, TAG, 'technology is invalid');
      return;
    }

    hilog.info(DOMAIN, TAG, 'Tag found: uid=%{public}s, technology=%{public}s', 
      JSON.stringify(tagInfo.uid), JSON.stringify(tagInfo.technology));

    processTag(tagInfo);
  }
}