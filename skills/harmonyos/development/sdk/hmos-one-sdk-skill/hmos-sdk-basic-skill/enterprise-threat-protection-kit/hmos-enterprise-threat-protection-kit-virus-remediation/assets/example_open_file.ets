/**
 * 企业威胁防护 - 打开文件示例
 * 功能：获取文件描述符用于安全扫描
 * 适用场景：病毒扫描、恶意软件检测等企业安全防护
 */

import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 打开文件获取文件描述符的基本示例
 * @param filePath 目标文件的绝对路径
 * @returns Promise<number> 返回文件描述符fd
 */
async function openFileExample(filePath: string): Promise<number> {
  let fd: number | null = null;
  
  try {
    // 参数校验
    if (!filePath || filePath.trim().length === 0) {
      throw new Error('文件路径不能为空');
    }
    
    if (!filePath.startsWith('/')) {
      throw new Error('必须使用绝对路径');
    }
    
    // 获取文件描述符
    fd = await virusRemediation.openFile(filePath);
    
    console.info(`成功打开文件。路径: ${filePath}, 文件描述符: ${fd}`);
    
    return fd;
    
  } catch (err) {
    const error = err as BusinessError;
    
    // 错误处理
    if (error.code === 1023803001) {
      console.error('访问被拒绝，请检查文件是否属于当前用户。');
      throw new Error('权限不足：文件不属于当前用户或无访问权限');
    } else {
      console.error(`打开文件失败。错误码: ${error.code}, 错误信息: ${error.message}`);
      throw error;
    }
  }
}

/**
 * 使用示例：安全扫描单个文件
 */
async function securityScanExample(): Promise<void> {
  const targetFilePath = '/data/local/tmp/testfile.txt';
  
  try {
    // 获取文件描述符
    const fd = await openFileExample(targetFilePath);
    
    // 使用fd进行文件扫描等安全操作
    console.log(`开始扫描文件，文件描述符: ${fd}`);
    
    // 这里可以添加具体的扫描逻辑
    // 例如：使用fileIo.readSync读取文件内容进行病毒扫描
    
    console.log('文件扫描完成');
    
  } catch (error) {
    console.error('安全扫描失败:', error.message);
  }
}

/**
 * 完整流程示例：包含资源管理
 */
async function completeOpenFileExample(filePath: string): Promise<void> {
  let fd: number | null = null;
  
  try {
    // 1. 打开文件获取fd
    fd = await virusRemediation.openFile(filePath);
    console.info(`成功打开文件，文件描述符: ${fd}`);
    
    // 2. 使用fd进行安全操作
    console.log('执行安全扫描操作...');
    
    // 这里可以添加具体的安全扫描逻辑
    // 例如：读取文件内容、扫描病毒特征、检测恶意代码等
    
    // 3. 操作完成
    console.log('安全扫描完成');
    
  } catch (err) {
    const error = err as BusinessError;
    
    // 错误码处理
    switch (error.code) {
      case 1023803001:
        console.error('权限错误：文件不属于当前用户');
        break;
      case 1023803002:
        console.error('文件不存在：路径不正确或文件不存在');
        break;
      case 1023803003:
        console.error('路径错误：必须使用绝对路径');
        break;
      default:
        console.error(`未知错误：错误码 ${error.code}`);
    }
    
  } finally {
    // 4. 关闭文件描述符（资源管理）
    if (fd !== null) {
      fileIo.closeSync(fd);
      console.log('已关闭文件描述符');
    }
  }
}

/**
 * 主函数入口
 */
export async function main(): Promise<void> {
  console.log('=== 企业威胁防护 - 打开文件示例 ===');
  
  // 示例1：基本打开文件
  await securityScanExample();
  
  // 示例2：完整流程（包含资源管理）
  await completeOpenFileExample('/data/local/tmp/example.txt');
  
  console.log('=== 示例执行完成 ===');
}
