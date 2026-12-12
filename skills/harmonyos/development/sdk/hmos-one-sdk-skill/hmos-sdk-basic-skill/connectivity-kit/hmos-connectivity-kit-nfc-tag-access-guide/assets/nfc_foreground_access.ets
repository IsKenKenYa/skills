import { tag } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { AbilityConstant, UIAbility, Want, bundleManager } from '@kit.AbilityKit';

const TAG = 'NfcForegroundAccess';
const DOMAIN = 0x0000;

let nfcTagElementName: bundleManager.ElementName;
let foregroundRegister: boolean;

async function readerModeCb(error: BusinessError, tagInfo: tag.TagInfo) {
  if (!error) {
    // 获取特定技术类型的NFC标签对象
    if (tagInfo == null) {
      hilog.error(DOMAIN, TAG, 'readerModeCb tagInfo is invalid');
      return;
    }
    if (tagInfo.uid == null) {
      hilog.error(DOMAIN, TAG, 'readerModeCb uid is invalid');
      return;
    }
    if (tagInfo.technology == null || tagInfo.technology.length == 0) {
      hilog.error(DOMAIN, TAG, 'readerModeCb technology is invalid');
      return;
    }

    hilog.info(DOMAIN, TAG, 'Tag found: uid=%{public}s, technology=%{public}s', 
      JSON.stringify(tagInfo.uid), JSON.stringify(tagInfo.technology));

    processTag(tagInfo);
  } else {
    hilog.error(DOMAIN, TAG, 'readerModeCb error %{public}s', JSON.stringify(error));
  }
}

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

    // 判断设备是否支持NFC能力
    if (!canIUse("SystemCapability.Communication.NFC.Core")) {
      hilog.error(DOMAIN, TAG, 'NFC System Capability not supported.');
      return;
    }

    // 根据应用程序信息，初始化正确的值
    nfcTagElementName = {
      bundleName: want.bundleName ?? '',
      abilityName: want.abilityName ?? '',
      moduleName: want.moduleName,
    }
  }

  // 应用进入前台，调用tag模块中前台优先的接口，使能前台应用程序优先处理所发现的NFC标签功能
  onForeground() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onForeground');
    if (nfcTagElementName != undefined) {
      // 根据业务需要，选择需要读取标签的通信技术
      let techList: number[] = [tag.NFC_A, tag.NFC_B, tag.NFC_F, tag.NFC_V];
      try {
        tag.on('readerMode', nfcTagElementName, techList, readerModeCb);
        foregroundRegister = true;
        hilog.info(DOMAIN, TAG, 'Foreground dispatch registered');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'on readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }

  // 退出应用程序NFC标签页面时，调用tag模块退出前台优先功能
  onBackground() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onBackground');
    if (foregroundRegister) {
      foregroundRegister = false;
      try {
        tag.off('readerMode', nfcTagElementName);
        hilog.info(DOMAIN, TAG, 'Foreground dispatch unregistered');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'off readerMode error = %{public}s', JSON.stringify(error));
      }
    }
  }

  onDestroy() {
    hilog.info(DOMAIN, TAG, '%{public}s', 'Ability onDestroy');
    if (foregroundRegister) {
      foregroundRegister = false;
      try {
        tag.off('readerMode', nfcTagElementName);
        hilog.info(DOMAIN, TAG, 'Foreground dispatch unregistered on destroy');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'off readerMode error on destroy = %{public}s', JSON.stringify(error));
      }
    }
  }
}