import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { osAccount, BusinessError } from '@kit.BasicServicesKit';

async function setKiaFilelistPromise() {
  try {
    let accountManager: osAccount.AccountManager = osAccount.getAccountManager();
    let userId: number = await accountManager.getOsAccountLocalId();
    let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
    
    let fileListStr: string =
      '{"kia_filelist":["/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/1.txt",' +
        '"\/data\/service\/el2\/{account_id}\/hmdfs\/account\/files\/Docs\/Documents\/2.txt"],' +
        '"kia_keyword":["key1","key2","key3"],' +
        '"kia_suffix":[".java", ".html", ".cpp", ".docx"],' +
        '"compress_suffix":[".rar", ".zip"],' +
        `"user_id":${userId},` +
        '"kia_update_type":0}';
    
    // 设置KIA文件列表，通过路径/关键词/后缀指定KIA文件
    await guard.setKiaFilelist(fileListStr);
    console.info(`Succeeded in setting the list of KIA file.`);
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`Failed to set the list of KIA file. Code: ${error.code}, message: ${error.message}.`);
  }
}

setKiaFilelistPromise();