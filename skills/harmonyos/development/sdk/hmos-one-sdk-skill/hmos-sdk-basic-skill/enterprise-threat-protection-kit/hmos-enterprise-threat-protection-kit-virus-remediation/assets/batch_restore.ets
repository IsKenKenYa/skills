/**
 * 批量恢复隔离文件示例
 */

import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 批量恢复隔离文件
 * @param fileIds 隔离文件ID列表
 * @returns 恢复结果列表
 */
async function batchRestoreFiles(fileIds: string[]): Map<string, string | null> {
  const results: Map<string, string | null> = new Map();
  
  console.log(`开始批量恢复 ${fileIds.length} 个文件...`);
  
  for (const fileId of fileIds) {
    try {
      // 添加间隔避免频繁调用
      if (results.size > 0) {
        await new Promise<string>((resolve) => {
          setTimeout(() => resolve(''), 100);
        });
      }
      
      // 将指定隔离ID的文件还原至原始路径，返回恢复后的文件路径
      const path: string = await virusRemediation.restoreIsolatedFile(fileId);
      results.set(fileId, path);
      console.info(`[成功] 文件 ${fileId} 已恢复到: ${path}`);
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      results.set(fileId, null);
      console.error(`[失败] 文件 ${fileId} 恢复失败: ${businessError.code} - ${businessError.message}`);
    }
  }
  
  return results;
}

/**
 * 批量恢复并统计结果
 */
async function batchRestoreWithStatistics(fileIds: string[]): void {
  const results: Map<string, string | null> = await batchRestoreFiles(fileIds);
  
  // 统计成功和失败数量
  let successCount: number = 0;
  let failCount: number = 0;
  
  results.forEach((path, fileId) => {
    if (path) {
      successCount++;
    } else {
      failCount++;
    }
  });
  
  console.log('=== 批量恢复统计 ===');
  console.log(`总数: ${fileIds.length}`);
  console.log(`成功: ${successCount}`);
  console.log(`失败: ${failCount}`);
  
  // 显示失败的文件ID
  if (failCount > 0) {
    console.log('失败的文件ID:');
    results.forEach((path, fileId) => {
      if (!path) {
        console.log(`- ${fileId}`);
      }
    });
  }
}

/**
 * 从隔离文件列表恢复所有文件
 */
async function restoreAllIsolatedFiles(): void {
  try {
    // 先查询所有隔离文件
    console.log('查询当前隔离文件列表...');
    const files = await virusRemediation.queryIsolatedFiles();
    
    if (files.length === 0) {
      console.log('当前没有隔离文件');
      return;
    }
    
    console.log(`找到 ${files.length} 个隔离文件`);
    
    // 提取所有文件ID
    const fileIds: string[] = files.map(file => file.id);
    
    // 执行批量恢复
    await batchRestoreWithStatistics(fileIds);
    
  } catch (error) {
    const businessError: BusinessError = error as BusinessError;
    console.error(`查询隔离文件失败: ${businessError.message}`);
  }
}

/**
 * 批量恢复示例 - 使用进度回调
 */
async function batchRestoreWithProgress(
  fileIds: string[],
  progressCallback: (current: number, total: number, fileId: string) => void
): void {
  const total: number = fileIds.length;
  
  console.log(`开始批量恢复 ${total} 个文件...`);
  
  for (let i = 0; i < fileIds.length; i++) {
    const fileId: string = fileIds[i];
    
    // 调用进度回调
    progressCallback(i + 1, total, fileId);
    
    try {
      // 添加间隔
      if (i > 0) {
        await new Promise<string>((resolve) => {
          setTimeout(() => resolve(''), 100);
        });
      }
      
      // 将指定隔离ID的文件还原至原始路径，返回恢复后的文件路径
      const path: string = await virusRemediation.restoreIsolatedFile(fileId);
      console.info(`[${i + 1}/${total}] 成功: ${fileId} -> ${path}`);
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      console.error(`[${i + 1}/${total}] 失败: ${fileId} (错误码: ${businessError.code})`);
    }
  }
  
  console.log('批量恢复完成');
}

/**
 * 执行批量恢复示例
 */
async function runBatchRestoreExample(): void {
  console.log('=== 批量恢复示例 ===');
  
  // 示例1: 批量恢复指定文件列表
  const fileIds: string[] = ['id-001', 'id-002', 'id-003', 'id-004', 'id-005'];
  await batchRestoreWithStatistics(fileIds);
  
  // 示例2: 恢复所有隔离文件
  await restoreAllIsolatedFiles();
  
  // 示例3: 带进度回调的批量恢复
  const progressCallback = (current: number, total: number, fileId: string): void => {
    console.log(`进度: ${current}/${total} - 正在恢复 ${fileId}`);
  };
  await batchRestoreWithProgress(fileIds, progressCallback);
}

export { 
  batchRestoreFiles, 
  batchRestoreWithStatistics, 
  restoreAllIsolatedFiles, 
  batchRestoreWithProgress, 
  runBatchRestoreExample 
};
