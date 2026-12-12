/**
 * 隔离文件查询示例
 * 查询当前用户下由本应用隔离的文件信息列表
 * IsolatedFilesQueryManager 完整实现
 */

import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

class IsolatedFilesQueryManager {
  // 隔离文件信息列表，IsolatedFileInfo含id(隔离ID，UUID格式)、absolutePath(原始路径)、size(文件大小)、isolatedTime(隔离时间)
  private isolatedFiles: virusRemediation.IsolatedFileInfo[] = [];
  private queryCompleted: boolean = false;
  private queryError: { code: number; message: string } | null = null;

  async queryIsolatedFiles(batchNum?: number): Promise<virusRemediation.IsolatedFileInfo[]> {
    this.isolatedFiles = [];
    this.queryCompleted = false;
    this.queryError = null;

    return new Promise<virusRemediation.IsolatedFileInfo[]>((resolve, reject) => {
      // 查询隔离文件信息回调，onQuery会被多次调用，在此累积文件信息
      const onQuery: (files: virusRemediation.IsolatedFileInfo[]) => void = 
        (files: virusRemediation.IsolatedFileInfo[]) => {
          files.forEach((value: virusRemediation.IsolatedFileInfo) => {
            // id为隔离ID，UUID格式，长度为36个字符，用于后续恢复/删除操作
            console.info(`[QueryManager] Found isolated file, id: ${value.id}`);
            this.isolatedFiles.push(value);
          });
        };

      // 查询隔离文件信息结束通知
      const onComplete: () => void = () => {
        this.queryCompleted = true;
        console.info(`[QueryManager] Query completed, total files: ${this.isolatedFiles.length}`);
        resolve(this.isolatedFiles);
      };

      // 查询隔离文件信息错误报告
      const onError: (code: number, message: string) => void = 
        (code: number, message: string) => {
          this.queryError = { code, message };
          console.error(`[QueryManager] Query failed, code: ${code}, message: ${message}`);
          reject(new BusinessError(code, message));
        };

      // 查询隔离文件信息的回调类
      const queryCallback: virusRemediation.QueryCallback = {
        onQuery: onQuery,
        onComplete: onComplete,
        onError: onError
      };

      try {
        if (batchNum !== undefined) {
          virusRemediation.queryIsolatedFiles(queryCallback, batchNum);
        } else {
          virusRemediation.queryIsolatedFiles(queryCallback);
        }
      } catch (error) {
        const err = error as BusinessError;
        console.error(`[QueryManager] Exception during query: ${err.message}`);
        reject(err);
      }
    });
  }

  getIsolatedFiles(): virusRemediation.IsolatedFileInfo[] {
    return this.isolatedFiles;
  }

  isQueryCompleted(): boolean {
    return this.queryCompleted;
  }

  getQueryError(): { code: number; message: string } | null {
    return this.queryError;
  }

  findFileById(id: string): virusRemediation.IsolatedFileInfo | undefined {
    return this.isolatedFiles.find(file => file.id === id);
  }

  getFilesCount(): number {
    return this.isolatedFiles.length;
  }
}

async function main(): Promise<void> {
  const queryManager = new IsolatedFilesQueryManager();

  try {
    console.info('[Main] Starting isolated files query...');
    const files = await queryManager.queryIsolatedFiles(1000);

    console.info(`[Main] Successfully queried ${files.length} isolated files`);
    
    files.forEach((file, index) => {
      console.info(`[Main] File ${index + 1}: ID=${file.id}`);
    });

    if (files.length === 0) {
      console.warn('[Main] No isolated files found for current user');
    }

  } catch (error) {
    const err = error as BusinessError;
    console.error(`[Main] Query failed with error: ${err.code} - ${err.message}`);
    
    switch (err.code) {
      case 1023806001:
        // 数据库错误：稍后重试或联系技术支持
        console.error('[Main] Database error occurred');
        break;
      case 1023804001:
        // 权限不足：检查应用权限配置
        console.error('[Main] Permission denied');
        break;
      case 1023804002:
        // 参数无效：验证参数范围和格式
        console.error('[Main] Invalid parameter');
        break;
      default:
        console.error('[Main] Unknown error');
        break;
    }
  }
}

main();
