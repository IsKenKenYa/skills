/**
 * 威胁进程终止示例
 * 终止已识别的恶意或可疑进程，从26.0.0版本开始提供
 * 需 API 26.0.0+，仅支持企业安全类应用使用
 */

import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

class ThreatProcessTerminator {
  private static readonly TAG = 'ThreatProcessTerminator';

  // pid必须为有效正整数（1-2147483647），仅处理当前用户的进程，不支持处置系统进程
  async terminateProcess(pid: number): Promise<boolean> {
    if (pid === undefined || pid === null || pid <= 0) {
      console.error(`${ThreatProcessTerminator.TAG}: Invalid PID: ${pid}`);
      return false;
    }

    try {
      // 终止正在运行的指定进程
      await virusRemediation.terminateProcess(pid);
      console.info(`${ThreatProcessTerminator.TAG}: Successfully terminated process with PID: ${pid}`);
      return true;
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      this.handleError(err, pid);
      return false;
    }
  }

  private handleError(err: BusinessError, pid: number): void {
    switch (err.code) {
      case 1023807001:
        // 进程未找到：指定进程不存在或已终止，建议重新检测或从威胁列表移除
        console.error(`${ThreatProcessTerminator.TAG}: Process not found. PID: ${pid}`);
        break;
      case 1023807002:
        // 访问和处置被拒绝：进程受保护无法终止，检查应用权限配置
        console.error(`${ThreatProcessTerminator.TAG}: Access and disposal are denied for process with PID: ${pid}`);
        break;
      case 1023807003:
        // 不允许访问其他用户进程：仅操作当前用户拥有的进程
        console.error(`${ThreatProcessTerminator.TAG}: Access to other users' processes is not allowed. PID: ${pid}`);
        break;
      default:
        console.error(`${ThreatProcessTerminator.TAG}: Failed to terminate process. Code: ${err.code}, message: ${err.message}. PID: ${pid}`);
        break;
    }
  }
}

async function main(): Promise<void> {
  const terminator = new ThreatProcessTerminator();
  
  const testPid: number = 1234;
  const result: boolean = await terminator.terminateProcess(testPid);
  
  if (result) {
    console.info(`Process termination succeeded for PID: ${testPid}`);
  } else {
    console.error(`Process termination failed for PID: ${testPid}`);
  }
}

main();
