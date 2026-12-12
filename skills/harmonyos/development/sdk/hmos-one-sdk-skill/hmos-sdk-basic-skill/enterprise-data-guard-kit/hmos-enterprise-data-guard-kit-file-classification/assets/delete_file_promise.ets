import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function deleteFilePromise() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/test.txt';

  try {
    // 删除扫描范围内的文件（用户的个人数据目录下的绝对路径），需ohos.permission.FILE_GUARD_MANAGER权限
    await guard.deleteFile(path);
    console.info(`Succeeded in deleting file.`);
    onFileDeletedSuccessfully(path);
  } catch (err) {
    let error: BusinessError = err as BusinessError;
    console.error(`Failed to delete file. Code: ${error.code}, message: ${error.message}.`);
    handleDeleteError(error);
  }
}

function handleDeleteError(err: BusinessError) {
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please apply for ohos.permission.FILE_GUARD_MANAGER permission.');
      break;
    case 401:
      console.error('Parameter check failed. Please check if the path format is correct.');
      break;
    default:
      console.error(`Unknown error. Code: ${err.code}, message: ${err.message}.`);
      break;
  }
}

function onFileDeletedSuccessfully(path: string) {
  console.info(`File deleted successfully. Path: ${path}`);
}

deleteFilePromise();