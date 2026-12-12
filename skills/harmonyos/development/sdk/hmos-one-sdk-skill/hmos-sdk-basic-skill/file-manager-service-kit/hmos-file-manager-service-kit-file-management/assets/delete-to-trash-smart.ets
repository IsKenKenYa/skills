/**
 * 删除文件到回收站 - 智能降级示例
 * 
 * 功能说明：
 * 提供多种删除策略和降级方案，自动处理权限、空间不足等异常情况
 * 
 * API版本要求：HarmonyOS 5.0.5(17)及以上
 */

import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { picker } from '@kit.CoreFileKit';

/**
 * 删除策略枚举
 */
enum DeleteStrategy {
  DIRECT = 'direct',              // 直接删除（需要权限）
  FILE_PICKER = 'file_picker',    // 使用FilePicker
  SMART = 'smart'                 // 智能选择（推荐）
}

/**
 * 删除结果
 */
interface DeleteResult {
  success: boolean;
  trashUri?: string;
  strategy: DeleteStrategy;
  error?: {
    code: number;
    message: string;
  };
}

/**
 * 智能删除文件到回收站
 * 根据不同情况自动选择最佳策略
 * @param fileUri 文件URI（可选）
 * @param strategy 删除策略
 * @returns Promise<DeleteResult> 删除结果
 */
async function smartDeleteFile(
  fileUri?: string,
  strategy: DeleteStrategy = DeleteStrategy.SMART
): Promise<DeleteResult> {
  // 智能模式：先尝试直接删除，失败则降级到FilePicker
  if (strategy === DeleteStrategy.SMART) {
    if (fileUri) {
      // 有URI，先尝试直接删除
      try {
        const trashUri = await fileManagerService.deleteToTrash(fileUri);
        return {
          success: true,
          trashUri,
          strategy: DeleteStrategy.DIRECT
        };
      } catch (err) {
        const error: BusinessError = err as BusinessError;
        
        // 权限不足，降级到FilePicker
        if (error.code === 1014000001) {
          console.warn('Permission denied, falling back to FilePicker');
          return await deleteViaFilePicker();
        }
        
        // 其他错误，直接返回
        return {
          success: false,
          strategy: DeleteStrategy.DIRECT,
          error: {
            code: error.code,
            message: error.message
          }
        };
      }
    } else {
      // 没有URI，直接使用FilePicker
      return await deleteViaFilePicker();
    }
  }
  
  // 直接删除模式
  if (strategy === DeleteStrategy.DIRECT) {
    if (!fileUri) {
      return {
        success: false,
        strategy: DeleteStrategy.DIRECT,
        error: {
          code: 401,
          message: 'File URI is required for DIRECT strategy'
        }
      };
    }
    
    try {
      const trashUri = await fileManagerService.deleteToTrash(fileUri);
      return {
        success: true,
        trashUri,
        strategy: DeleteStrategy.DIRECT
      };
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      return {
        success: false,
        strategy: DeleteStrategy.DIRECT,
        error: {
          code: error.code,
          message: error.message
        }
      };
    }
  }
  
  // FilePicker模式
  if (strategy === DeleteStrategy.FILE_PICKER) {
    return await deleteViaFilePicker();
  }
  
  return {
    success: false,
    strategy,
    error: {
      code: -1,
      message: 'Invalid strategy'
    }
  };
}

/**
 * 通过FilePicker选择并删除文件
 */
async function deleteViaFilePicker(): Promise<DeleteResult> {
  try {
    const documentPicker = new picker.DocumentViewPicker();
    const selectResult = await documentPicker.select();
    
    if (!selectResult || selectResult.length === 0) {
      return {
        success: false,
        strategy: DeleteStrategy.FILE_PICKER,
        error: {
          code: -2,
          message: 'No file selected'
        }
      };
    }
    
    const selectedUri = selectResult[0];
    console.info(`File selected via FilePicker: ${selectedUri}`);
    
    // FilePicker授予临时权限，可以直接删除
    const trashUri = await fileManagerService.deleteToTrash(selectedUri);
    
    return {
      success: true,
      trashUri,
      strategy: DeleteStrategy.FILE_PICKER
    };
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    return {
      success: false,
      strategy: DeleteStrategy.FILE_PICKER,
      error: {
        code: error.code,
        message: error.message
      }
    };
  }
}

/**
 * 带重试的删除
 * @param fileUri 文件URI
 * @param maxRetries 最大重试次数
 */
async function deleteWithRetry(
  fileUri: string,
  maxRetries: number = 2
): Promise<DeleteResult> {
  let lastError: { code: number; message: string } | undefined;
  
  for (let attempt = 0; attempt <= maxRetries; attempt++) {
    if (attempt > 0) {
      console.info(`Retry attempt ${attempt}/${maxRetries}`);
      await sleep(500 * attempt); // 延迟递增
    }
    
    try {
      const trashUri = await fileManagerService.deleteToTrash(fileUri);
      return {
        success: true,
        trashUri,
        strategy: DeleteStrategy.DIRECT
      };
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      lastError = {
        code: error.code,
        message: error.message
      };
      
      // 只有系统错误才重试
      if (error.code !== 1014000004) {
        break;
      }
    }
  }
  
  return {
    success: false,
    strategy: DeleteStrategy.DIRECT,
    error: lastError
  };
}

/**
 * 批量智能删除
 * @param fileUris 文件URI列表
 */
async function batchSmartDelete(fileUris: string[]): Promise<Map<string, DeleteResult>> {
  const results = new Map<string, DeleteResult>();
  
  for (const uri of fileUris) {
    const result = await smartDeleteFile(uri, DeleteStrategy.SMART);
    results.set(uri, result);
    
    // 添加延迟
    await sleep(100);
  }
  
  return results;
}

/**
 * 辅助函数：延迟
 */
function sleep(ms: number): Promise<void> {
  return new Promise(resolve => setTimeout(resolve, ms));
}

/**
 * 处理删除结果
 */
function handleDeleteResult(result: DeleteResult): void {
  if (result.success) {
    console.info('✓ File deleted successfully');
    console.info(`  Strategy: ${result.strategy}`);
    console.info(`  Trash URI: ${result.trashUri}`);
  } else {
    console.error('✗ File deletion failed');
    console.error(`  Strategy: ${result.strategy}`);
    if (result.error) {
      console.error(`  Error ${result.error.code}: ${result.error.message}`);
      
      // 根据错误码提供建议
      switch (result.error.code) {
        case 401:
          console.error('  Suggestion: Check URI format and parameter type');
          break;
        case 1014000001:
          console.error('  Suggestion: Use FilePicker to get temporary permission');
          break;
        case 1014000002:
          console.error('  Suggestion: File does not exist, refresh file list');
          break;
        case 1014000003:
          console.error('  Suggestion: Clean up device storage or recycle bin');
          break;
        case 1014000004:
          console.error('  Suggestion: Restart device or try again later');
          break;
        case -2:
          console.error('  Suggestion: User cancelled file selection');
          break;
      }
    }
  }
}

/**
 * 使用示例
 */
async function main(): Promise<void> {
  // 示例1：智能删除（推荐）
  console.info('=== Example 1: Smart Delete ===');
  const result1 = await smartDeleteFile(
    "file://docs/storage/Users/currentUser/Download/test.txt",
    DeleteStrategy.SMART
  );
  handleDeleteResult(result1);

  // 示例2：直接删除
  console.info('\n=== Example 2: Direct Delete ===');
  const result2 = await smartDeleteFile(
    "file://docs/storage/Users/currentUser/Download/example.pdf",
    DeleteStrategy.DIRECT
  );
  handleDeleteResult(result2);

  // 示例3：使用FilePicker
  console.info('\n=== Example 3: File Picker ===');
  const result3 = await smartDeleteFile(undefined, DeleteStrategy.FILE_PICKER);
  handleDeleteResult(result3);

  // 示例4：带重试的删除
  console.info('\n=== Example 4: Delete with Retry ===');
  const result4 = await deleteWithRetry(
    "file://docs/storage/Users/currentUser/Documents/report.docx",
    2
  );
  handleDeleteResult(result4);

  // 示例5：批量智能删除
  console.info('\n=== Example 5: Batch Smart Delete ===');
  const files = [
    "file://docs/storage/Users/currentUser/Download/file1.txt",
    "file://docs/storage/Users/currentUser/Download/file2.txt",
    "file://docs/storage/Users/currentUser/Download/file3.txt"
  ];
  const batchResults = await batchSmartDelete(files);
  
  let successCount = 0;
  let failCount = 0;
  batchResults.forEach((result, uri) => {
    if (result.success) {
      successCount++;
    } else {
      failCount++;
    }
  });
  
  console.info(`\nBatch delete completed: ${successCount} success, ${failCount} failed`);
}

// 执行示例
main();

/**
 * 使用建议：
 * 
 * 1. 一般场景：
 *    - 使用 smartDeleteFile(uri, DeleteStrategy.SMART)
 *    - 自动选择最佳策略，无需手动处理权限
 * 
 * 2. 已有文件URI：
 *    - 使用 DeleteStrategy.DIRECT
 *    - 适用于已获得权限的场景
 * 
 * 3. 需要用户选择文件：
 *    - 使用 DeleteStrategy.FILE_PICKER
 *    - FilePicker自动授予临时权限
 * 
 * 4. 网络或系统不稳定：
 *    - 使用 deleteWithRetry()
 *    - 自动重试失败的删除操作
 * 
 * 5. 批量删除：
 *    - 使用 batchSmartDelete()
 *    - 自动处理每个文件的权限问题
 * 
 * 6. 错误处理：
 *    - 所有函数都返回 DeleteResult 对象
 *    - 包含 success、strategy、error 等信息
 *    - 根据错误码提供针对性建议
 */