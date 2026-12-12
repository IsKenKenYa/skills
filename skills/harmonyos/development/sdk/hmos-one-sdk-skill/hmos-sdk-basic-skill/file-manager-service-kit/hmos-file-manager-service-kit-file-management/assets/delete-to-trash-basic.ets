/**
 * 删除文件到回收站 - 基础示例
 * 
 * 功能说明：
 * 演示如何使用fileManagerService.deleteToTrash API删除文件到回收站
 * 
 * API版本要求：HarmonyOS 5.0.5(17)及以上
 * 系统能力：SystemCapability.FileManagement.FileManagerService.Core
 */

import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 删除文件到回收站
 * @param fileUri 要删除的文件URI
 * @returns Promise<string> 返回回收站中的文件URI
 */
async function deleteFileToTrash(fileUri: string): Promise<string> {
  try {
    // 参数验证
    if (!fileUri || typeof fileUri !== 'string') {
      throw new Error('Invalid fileUri parameter');
    }

    // 调用API删除文件到回收站
    const trashUri: string = await fileManagerService.deleteToTrash(fileUri);
    
    console.info(`File moved to trash successfully.`);
    console.info(`Trash URI: ${trashUri}`);
    return trashUri;
    
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`Delete to trash failed.`);
    console.error(`Error code: ${error.code}, Message: ${error.message}`);
    throw error;
  }
}

/**
 * URI格式验证
 * @param uri 文件URI
 * @returns boolean 是否为有效的文档类URI
 */
function isValidFileUri(uri: string): boolean {
  // 文档类URI格式: file://docs/storage/Users/currentUser/...
  const uriPattern = /^file:\/\/docs\/storage\/Users\/currentUser\/.+/;
  return uriPattern.test(uri);
}

/**
 * 主函数 - 使用示例
 */
async function main(): Promise<void> {
  // 示例1：删除Download目录下的文件
  const downloadFile = "file://docs/storage/Users/currentUser/Download/example.txt";
  
  // 验证URI格式
  if (!isValidFileUri(downloadFile)) {
    console.error('Invalid file URI format');
    return;
  }

  try {
    console.info('Starting to delete file...');
    const trashUri = await deleteFileToTrash(downloadFile);
    console.info(`File successfully moved to trash.`);
    console.info(`You can restore it using the trash URI: ${trashUri}`);
  } catch (error) {
    console.error('Failed to delete file:', error);
  }
}

// 执行示例
main();

/**
 * 使用说明：
 * 
 * 1. 基本用法：
 *    const trashUri = await deleteFileToTrash("file://docs/storage/Users/currentUser/Download/test.txt");
 * 
 * 2. URI格式要求：
 *    - 必须以 file://docs/storage/Users/currentUser/ 开头
 *    - 示例：file://docs/storage/Users/currentUser/Download/filename.txt
 * 
 * 3. 权限要求：
 *    - 需要对目标文件具有读写权限
 *    - 推荐使用FilePicker选择文件（自动获得临时权限）
 * 
 * 4. 错误处理：
 *    - 401: 参数错误
 *    - 1014000001: 权限不足
 *    - 1014000002: 文件不存在
 *    - 1014000003: 存储空间不足
 *    - 1014000004: 系统错误
 * 
 * 5. 注意事项：
 *    - 仅支持文件，不支持目录
 *    - 文件必须存在
 *    - 返回的trashUri可用于恢复文件
 *    - 操作是异步的，使用Promise回调
 */