import { dlpPermission } from '@kit.DataProtectionKit';
import { fileIo } from '@kit.CoreFileKit';
import { Want, common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { util } from '@kit.ArkTS';

const TAG = 'DLP_Example';
const DOMAIN = 0x0000;

export class DLPManager {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }
  
  // 判断是否是dlp文件，传入文件的fd
  async checkIsDLPFile(uri: string): Promise<boolean> {
    let file: fileIo.File | undefined = undefined;
    try {
      // 打开文件获取fd
      file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      // 判断是否为DLP文件
      const isDLP: boolean = await dlpPermission.isDLPFile(file.fd);
      hilog.info(DOMAIN, TAG, `File is DLP: ${isDLP}`);
      return isDLP;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Check failed: ${(err as BusinessError).message}`);
      return false;
    } finally {
      if (file) {
        fileIo.closeSync(file);
      }
    }
  }
  
  // 判断当前是否是dlp沙箱应用，并获取当前沙箱应用的权限类型
  async checkSandboxAndPermission(): Promise<dlpPermission.DLPPermissionInfo | null> {
    try {
      // 判断当前是否是dlp沙箱应用
      const inSandbox: boolean = await dlpPermission.isInSandbox();
      hilog.info(DOMAIN, TAG, `In sandbox: ${inSandbox}`);
       
      if (inSandbox) {
        // 获取当前沙箱应用的权限类型
        const permissionInfo = await dlpPermission.getDLPPermissionInfo();
        hilog.info(DOMAIN, TAG, `User access: ${permissionInfo.dlpFileAccess}`);
        return permissionInfo;
      }
      return null;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Permission check failed: ${(err as BusinessError).message}`);
      return null;
    }
  }
  
  // 读取FUSE文件内容，FUSE文件存放解密后的明文
  readFUSEFileContent(uri: string): string {
    let file: fileIo.File | undefined = undefined;
    let content = '';
     
    try {
      // 打开FUSE文件
      file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      const buffer = new ArrayBuffer(4096);
      const bytesRead = fileIo.readSync(file.fd, buffer);
      const actualBuffer = buffer.slice(0, bytesRead);
       
      // 解码为字符串
      const decoder = new util.TextDecoder('utf-8', { ignoreBOM: true });
      content = decoder.decodeToString(new Uint8Array(actualBuffer), { stream: true });
      
      hilog.info(DOMAIN, TAG, `Read ${bytesRead} bytes`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Read failed: ${(err as BusinessError).message}`);
    } finally {
      if (file) {
        fileIo.closeSync(file);
      }
    }
    
    return content;
  }
  
  // 写入FUSE文件内容，需要有FUSE文件的写权限
  writeFUSEFileContent(uri: string, content: string): boolean {
    let file: fileIo.File | undefined = undefined;
     
    try {
      // 以读写模式打开FUSE文件
      file = fileIo.openSync(uri, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
      const writeLen = fileIo.writeSync(file.fd, content);
      hilog.info(DOMAIN, TAG, `Write ${writeLen} bytes`);
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Write failed: ${(err as BusinessError).message}`);
      return false;
    } finally {
      if (file) {
        fileIo.closeSync(file);
      }
    }
  }
  
  // 设置沙箱应用配置信息，DLP沙箱分身必须在读取FUSE文件内容之前调用
  async setSandboxConfig(configInfo: string): Promise<boolean> {
    try {
      await dlpPermission.setSandboxAppConfig(configInfo);
      hilog.info(DOMAIN, TAG, 'Set config success');
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Set config failed: ${(err as BusinessError).message}`);
      return false;
    }
  }
   
  // 查询沙箱应用配置信息，普通应用和DLP沙箱分身都可以调用
  async getSandboxConfig(): Promise<string> {
    try {
      const config = await dlpPermission.getSandboxAppConfig();
      hilog.info(DOMAIN, TAG, `Get config: ${config}`);
      return config;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get config failed: ${(err as BusinessError).message}`);
      return '';
    }
  }
   
  // 清理沙箱应用配置信息，该接口只允许普通应用中调用
  async cleanSandboxConfig(): Promise<boolean> {
    try {
      await dlpPermission.cleanSandboxAppConfig();
      hilog.info(DOMAIN, TAG, 'Clean config success');
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Clean config failed: ${(err as BusinessError).message}`);
      return false;
    }
  }
   
  // 设置dlp分身应用保留状态，该接口只允许在沙箱中调用
  async setRetentionState(docUris: Array<string>): Promise<boolean> {
    try {
      // 检查是否在沙箱环境
      const inSandbox = await dlpPermission.isInSandbox();
      if (!inSandbox) {
        hilog.warn(DOMAIN, TAG, 'Not in sandbox');
        return false;
      }
       
      await dlpPermission.setRetentionState(docUris);
      hilog.info(DOMAIN, TAG, `Set retention for ${docUris.length} files`);
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Set retention failed: ${(err as BusinessError).message}`);
      return false;
    }
  }
   
  // 取消dlp分身应用保留状态，该接口只允许沙箱中调用
  async cancelRetentionState(docUris: Array<string>): Promise<boolean> {
    try {
      await dlpPermission.cancelRetentionState(docUris);
      hilog.info(DOMAIN, TAG, `Cancel retention for ${docUris.length} files`);
      return true;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Cancel retention failed: ${(err as BusinessError).message}`);
      return false;
    }
  }
   
  // 获取当前保留沙箱列表，该接口允许原应用和DLP沙箱分身中调用
  async getRetentionSandboxList(): Promise<Array<dlpPermission.RetentionSandboxInfo>> {
    try {
      const list = await dlpPermission.getRetentionSandboxList();
      hilog.info(DOMAIN, TAG, `Get ${list.length} sandbox info`);
      return list;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get sandbox list failed: ${(err as BusinessError).message}`);
      return [];
    }
  }
   
  // 获取dlp文件访问记录
  async getDLPFileRecords(): Promise<Array<dlpPermission.AccessedDLPFileInfo>> {
    try {
      const records = await dlpPermission.getDLPFileAccessRecords();
      hilog.info(DOMAIN, TAG, `Get ${records.length} records`);
      return records;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get records failed: ${(err as BusinessError).message}`);
      return [];
    }
  }
   
  // 在当前UIAbility界面以无边框形式打开DLP权限管理应用，只支持Stage模型
  async openDLPManager(fileUri: string, fileName: string): Promise<dlpPermission.DLPManagerResult | null> {
    try {
      // want参数中uri为文件uri，parameters.displayName为文件名，这两个值为必传参数
      const want: Want = {
        'uri': fileUri,
        'parameters': {
          'displayName': fileName
        }
      };
       
      const result = await dlpPermission.startDLPManagerForResult(this.context, want);
      hilog.info(DOMAIN, TAG, `Manager result: ${result.resultCode}`);
      return result;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Open manager failed: ${(err as BusinessError).message}`);
      return null;
    }
  }
   
  // 获取当前系统支持添加权限保护的文件格式类型
  async getSupportedFileTypes(): Promise<Array<string>> {
    try {
      const types = await dlpPermission.getDLPSupportedFileTypes();
      hilog.info(DOMAIN, TAG, `Supported types: ${types.length}`);
      return types;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get types failed: ${(err as BusinessError).message}`);
      return [];
    }
  }
   
  // 获取dlp文件原始文件名
  getOriginalFileName(fileName: string): string {
    try {
      const originalName = dlpPermission.getOriginalFileName(fileName);
      hilog.info(DOMAIN, TAG, `Original name: ${originalName}`);
      return originalName;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get original name failed: ${(err as BusinessError).message}`);
      return fileName;
    }
  }
   
  // 获取dlp文件dlp后缀名
  getDLPSuffix(): string {
    try {
      const suffix = dlpPermission.getDLPSuffix();
      hilog.info(DOMAIN, TAG, `DLP suffix: ${suffix}`);
      return suffix;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Get suffix failed: ${(err as BusinessError).message}`);
      return '.dlp';
    }
  }
}

// 根据权限类型适配UI界面，dlpFileAccess表示用户权限，flags表示操作权限的按位组合
export function adaptUIByPermission(permissionInfo: dlpPermission.DLPPermissionInfo): void {
  const userAccess = permissionInfo.dlpFileAccess;
  const flags = permissionInfo.flags;
   
  switch (userAccess) {
    // 只读：能读取文件内容但不能修改
    case dlpPermission.DLPFileAccess.READ_ONLY:
      hilog.info(DOMAIN, TAG, 'Read only mode: disable save and edit');
      break;
    // 编辑：能够读写文件内容，但不能修改文件权限配置
    case dlpPermission.DLPFileAccess.CONTENT_EDIT: {
      // flags & ACTION_EDIT判断是否具有编辑操作权限
      const canEdit: number = flags & dlpPermission.ActionFlagType.ACTION_EDIT;
      hilog.info(DOMAIN, TAG, `Edit mode: can edit=${canEdit !== 0}`);
      break;
    }
    // 完全控制（文件拥有者）：可读写文件、修改权限配置、恢复原始文件等
    case dlpPermission.DLPFileAccess.FULL_CONTROL:
      hilog.info(DOMAIN, TAG, 'Full control: enable all operations');
      break;
    default:
      hilog.warn(DOMAIN, TAG, 'No permission');
  }
}

// 根据错误码进行不同的降级处理
export function handleDLPOperationError(error: BusinessError): void {
  switch (error.code) {
    // 参数错误
    case 401:
      hilog.error(DOMAIN, TAG, 'Parameter error: check input params');
      break;
    // 无效的参数值
    case 19100001:
      hilog.error(DOMAIN, TAG, 'Invalid parameter value');
      break;
    // 无权限调用此API，仅DLP沙箱应用可用
    case 19100006:
      hilog.error(DOMAIN, TAG, 'API only available in sandbox');
      break;
    // 无权限调用此API，仅非DLP沙箱应用可用
    case 19100007:
      hilog.error(DOMAIN, TAG, 'API only available outside sandbox');
      break;
    // 系统能力工作异常
    case 19100011:
      hilog.error(DOMAIN, TAG, 'System ability abnormal');
      break;
    // 账号未登录，提示用户登录域账号
    case 19100014:
      hilog.error(DOMAIN, TAG, 'Account not logged in');
      break;
    default:
      hilog.error(DOMAIN, TAG, `Unknown error: ${error.code} ${error.message}`);
  }
}