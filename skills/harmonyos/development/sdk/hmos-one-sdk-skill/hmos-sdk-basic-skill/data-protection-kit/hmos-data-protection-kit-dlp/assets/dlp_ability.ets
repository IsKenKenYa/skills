import { UIAbility, AbilityConstant, Want } from '@kit.AbilityKit';
import { dlpPermission } from '@kit.DataProtectionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';

const TAG = 'DLP_Ability';
const DOMAIN = 0x0000;

interface DLPFileParams {
  dlpFuseUri: string;
  dlpFuseWriteable: boolean;
  dlpUri: string;
  dlpName: string;
  dlpFuseName: string;
}

interface DLPUriObj { name: string }
interface DLPWriteable { name: boolean }
interface DLPNameObj { displayName: string }
interface DLPLinkNameObj { name: string }

export default class DLPAbility extends UIAbility {
  private dlpFileOpenCallback = (info: dlpPermission.AccessedDLPFileInfo) => {
    hilog.info(DOMAIN, TAG, `DLP file opened: ${info.uri}, time: ${info.lastOpenTime}`);
  };
  
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, TAG, 'Ability created');
    
    // 订阅DLP文件打开事件
    this.subscribeDLPFileOpenEvent();
    
    // 处理打开DLP文件的请求
    if (want.uri && want.uri.endsWith('.dlp')) {
      this.handleDLPFileOpen(want);
    }
  }
  
  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability destroyed');
    
    // 取消订阅DLP文件打开事件
    this.unsubscribeDLPFileOpenEvent();
  }
  
  private subscribeDLPFileOpenEvent(): void {
    try {
      // 注册dlp文件打开事件监听，用于原始应用获取dlp文件打开事件
      dlpPermission.on('openDLPFile', this.dlpFileOpenCallback);
      hilog.info(DOMAIN, TAG, 'Subscribe DLP file open event success');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Subscribe failed: ${(err as BusinessError).message}`);
    }
  }
   
  private unsubscribeDLPFileOpenEvent(): void {
    try {
      // 取消dlp文件打开事件监听
      dlpPermission.off('openDLPFile', this.dlpFileOpenCallback);
      hilog.info(DOMAIN, TAG, 'Unsubscribe DLP file open event success');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Unsubscribe failed: ${(err as BusinessError).message}`);
    }
  }
  
  private handleDLPFileOpen(want: Want): void {
    hilog.info(DOMAIN, TAG, `Handling DLP file: ${want.uri}`);
    
    // 解析DLP文件参数
    const params = this.parseDLPWantParams(want);
    
    // 检查是否在沙箱环境
    this.checkSandboxAndLoadFile(params);
  }
  
  private parseDLPWantParams(want: Want): DLPFileParams {
    // 接收打开DLP文件传过来的参数
    const dlpFuseUri: string = want.uri || '';  // FUSE文件的uri，存放解密后的明文
    const dlpFuseWriteable: boolean = (want.parameters?.linkFileWriteable as DLPWriteable)?.name || false; // 对FUSE文件是否有写权限
    const dlpUri: string = (want.parameters?.dlpUri as DLPUriObj)?.name || ''; // DLP文件的uri
    const dlpName: string = (want.parameters?.fileAsset as DLPNameObj)?.displayName || ''; // DLP文件的文件名
    const dlpFuseName: string = (want.parameters?.linkFileName as DLPLinkNameObj)?.name || ''; // FUSE文件的文件名
    
    hilog.info(DOMAIN, TAG, `DLP params: name=${dlpName}, writable=${dlpFuseWriteable}`);
    
    return {
      dlpFuseUri,
      dlpFuseWriteable,
      dlpUri,
      dlpName,
      dlpFuseName
    };
  }
  
  private async checkSandboxAndLoadFile(params: DLPFileParams): Promise<void> {
    try {
      // 判断当前是否是dlp沙箱应用
      const inSandbox = await dlpPermission.isInSandbox();
      hilog.info(DOMAIN, TAG, `In sandbox: ${inSandbox}`);
       
      if (inSandbox) {
        // 获取当前沙箱应用的权限类型，dlpFileAccess表示用户权限，flags表示操作权限的按位组合
        const permissionInfo = await dlpPermission.getDLPPermissionInfo();
        hilog.info(DOMAIN, TAG, `Permission: ${permissionInfo.dlpFileAccess}`);
        
        // 根据权限适配界面
        this.adaptUIByPermission(permissionInfo);
        
        // 加载FUSE文件内容
        this.loadFUSEFileContent(params.dlpFuseUri, permissionInfo);
      } else {
        hilog.warn(DOMAIN, TAG, 'Not in sandbox, normal file operation');
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Check sandbox failed: ${(err as BusinessError).message}`);
    }
  }
  
  private adaptUIByPermission(permissionInfo: dlpPermission.DLPPermissionInfo): void {
    const userAccess = permissionInfo.dlpFileAccess;
    const flags = permissionInfo.flags;
    
    // 根据权限类型适配UI，不同用户权限对应不同的操作权限
    switch (userAccess) {
      // 只读：能读取文件内容但不能修改，禁用保存、编辑按钮
      case dlpPermission.DLPFileAccess.READ_ONLY:
        hilog.info(DOMAIN, TAG, 'Read only: disable save button');
        break;
      // 编辑：能够读写文件内容，但不能修改文件权限配置
      case dlpPermission.DLPFileAccess.CONTENT_EDIT: {
        // flags & ACTION_EDIT判断是否具有编辑操作权限，结果为number类型
        const canEdit: number = flags & dlpPermission.ActionFlagType.ACTION_EDIT;
        if (canEdit !== 0) {
          hilog.info(DOMAIN, TAG, 'Edit permission: enable save button');
        } else {
          hilog.info(DOMAIN, TAG, 'No edit permission: disable save button');
        }
        break;
      }
      // 完全控制（文件拥有者）：可读写文件、修改权限配置、恢复原始文件等
      case dlpPermission.DLPFileAccess.FULL_CONTROL:
        hilog.info(DOMAIN, TAG, 'Full control: enable all buttons');
        break;
      default:
        hilog.warn(DOMAIN, TAG, 'No permission');
    }
  }
  
  private loadFUSEFileContent(uri: string, permissionInfo: dlpPermission.DLPPermissionInfo): void {
    hilog.info(DOMAIN, TAG, `Loading FUSE file: ${uri}`);
    
    // 根据权限决定是否可以写入
    const canWrite = permissionInfo.dlpFileAccess !== dlpPermission.DLPFileAccess.READ_ONLY;
    
    if (canWrite) {
      hilog.info(DOMAIN, TAG, 'File can be edited');
    } else {
      hilog.info(DOMAIN, TAG, 'File is read only');
    }
    
    // 这里应该调用实际的文件加载逻辑
    // 例如: readFileContent(uri)
  }
  
  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, TAG, 'Window stage created');
    
    // 设置主窗口
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, `Load content failed: ${JSON.stringify(err)}`);
        return;
      }
      hilog.info(DOMAIN, TAG, 'Load content success');
    });
  }
  
  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'Ability foreground');
  }
  
  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'Ability background');
  }
}