import { preferences } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';
import { common } from '@kit.AbilityKit';
import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

const DOMAIN = 0x0000;
const TAG = 'PreferencesDataPersistence';

let dataPreferences: preferences.Preferences | null = null;

class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage): void {
    const context = this.context;
    // 获取Preferences实例（XML默认模式）
    const options: preferences.Options = { name: 'myStore' };
    dataPreferences = preferences.getPreferencesSync(context, options);
  }
}

function preferencesFullExample(context: common.Context): void {
  if (!dataPreferences) {
    const options: preferences.Options = { name: 'myStore' };
    dataPreferences = preferences.getPreferencesSync(context, options);
  }

  // （可选）判断当前平台是否支持GSKV存储模式
  const isGskvSupported: boolean = preferences.isStorageTypeSupported(preferences.StorageType.GSKV);
  hilog.info(DOMAIN, TAG, `Is GSKV supported: ${isGskvSupported}`);

  // 检查Key是否存在
  if (dataPreferences.hasSync('startup')) {
    hilog.info(DOMAIN, TAG, 'The key startup is contained.');
  } else {
    hilog.info(DOMAIN, TAG, 'The key startup does not contain.');
    // 此处以此键值对不存在时写入数据为例
    dataPreferences.putSync('startup', 'auto');

    // 在XML模式下，当字符串包含非UTF-8格式的字符时，需要将字符串转为Uint8Array类型再存储
    const uInt8Array1: Uint8Array = new util.TextEncoder().encodeInto('~！@#￥%……&*（）——+？');
    dataPreferences.putSync('uInt8', uInt8Array1);
  }

  // 读取数据
  const val: preferences.ValueType = dataPreferences.getSync('startup', 'default');
  hilog.info(DOMAIN, TAG, `The startup value is ${val}`);

  const uInt8Array2: preferences.ValueType = dataPreferences.getSync('uInt8', new Uint8Array(0));
  const textDecoder = util.TextDecoder.create('utf-8');
  // 将获取到的Uint8Array转换为字符串
  const uInt8Text: string = textDecoder.decodeToString(uInt8Array2 as Uint8Array);
  hilog.info(DOMAIN, TAG, `The uInt8 value is ${uInt8Text}`);

  // 删除数据
  dataPreferences.deleteSync('startup');

  // 数据持久化：将当前Preferences实例的数据异步存储到用户首选项持久化文件中
  dataPreferences.flush().then(() => {
    hilog.info(DOMAIN, TAG, 'Succeeded in flushing.');
  }).catch((err: BusinessError) => {
    hilog.error(DOMAIN, TAG, `Failed to flush. Code:${err.code}, message:${err.message}`);
  });

  // 订阅数据变更：XML模式下订阅的Key发生变更后，在执行flush方法后触发回调
  const observer = (key: string): void => {
    hilog.info(DOMAIN, TAG, `The key ${key} changed.`);
  };
  dataPreferences.on('change', observer);

  // 读取全部数据
  const all: Record<string, preferences.ValueType> =
    dataPreferences.getAllSync() as Record<string, preferences.ValueType>;
  const keys: string[] = Object.keys(all);
  hilog.info(DOMAIN, TAG, `Total keys: ${keys.length}`);

  // 删除指定Preferences实例及持久化文件（含备份、损坏文件）。调用后不允许再使用原Preferences实例
  const delOptions: preferences.Options = { name: 'myStore' };
  preferences.deletePreferences(context, delOptions).then(() => {
    hilog.info(DOMAIN, TAG, 'Succeeded in deleting preferences.');
    dataPreferences = null;
  }).catch((err: BusinessError) => {
    hilog.error(DOMAIN, TAG, `Failed to delete preferences. Code:${err.code}, message:${err.message}`);
  });
}
