import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';

function setFileTagPromise() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  let tag: string = 'test';
  
  // 设置文件安全等级标签，EXTERNAL表示文件安全等级为外部公开，需配合queryFileTag接口使用
  guard.setFileTag(path, fileGuard.SecurityLevel.EXTERNAL, tag).then(() => {
    console.info(`Succeeded in setting file tag.`);
  }).catch((err: BusinessError) => {
    console.error(`Failed to set file tag. Code: ${err.code}, message: ${err.message}.`);
    if (err.code === 201) {
      console.error('权限被拒绝，请检查是否已申请ohos.permission.FILE_GUARD_MANAGER权限');
    } else if (err.code === 401) {
      console.error('参数检查失败，请检查参数类型和取值范围');
    }
  });
}

function setFileCustomTagPromise() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  let tagList: string[] = ['project-a', 'department-finance'];
  
  // 设置自定义标签（最多5个），API 5.1.1(19)+
  guard.setFileCustomTag(path, tagList).then(() => {
    console.info(`Succeeded in setting file custom tag.`);
  }).catch((err: BusinessError) => {
    console.error(`Failed to set file custom tag. Code: ${err.code}, message: ${err.message}.`);
    if (err.code === 1001700103) {
      console.error('文件路径不存在，请检查文件路径是否正确');
    } else if (err.code === 1001700104) {
      console.error('标签列表验证失败，请检查标签数量（最多5个）和格式');
    }
  });
}

function unsetFileCustomTagPromise() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  let tagList: string[] = ['project-a'];
  
  // 取消自定义标签
  guard.unsetFileCustomTag(path, tagList).then(() => {
    console.info(`Succeeded in unsetting file custom tag.`);
  }).catch((err: BusinessError) => {
    console.error(`Failed to unset file custom tag. Code: ${err.code}, message: ${err.message}.`);
  });
}

async function setMultipleTagsAsync() {
  try {
    let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
    let path: string = '/data/service/el2/test/test.txt';
    
    await guard.setFileTag(path, fileGuard.SecurityLevel.SECRET, 'classified');
    console.info('Security level tag set successfully');
    
    await guard.setFileCustomTag(path, ['project-x', 'team-alpha']);
    console.info('Custom tags set successfully');
    
  } catch (err) {
    const businessError = err as BusinessError;
    console.error(`Operation failed. Code: ${businessError.code}, message: ${businessError.message}`);
  }
}

export { setFileTagPromise, setFileCustomTagPromise, unsetFileCustomTagPromise, setMultipleTagsAsync };