import { camera } from '@kit.CameraKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 错误处理示例：完整的错误捕获和降级处理
export class MacroErrorHandler {
  // 错误处理策略：捕获所有错误并记录错误码，根据错误码提供明确的解决建议，提供降级方案
  static handleMacroError(error: BusinessError): string {
    let errorMessage = '';
    
    switch (error.code) {
      // 7400102 非法操作：未按照既定方式操作（接口执行顺序错误）
      case 7400102:
        errorMessage = 'Operation not allowed. The operation is not permitted in current state.';
        console.error(errorMessage);
        console.warn('Fallback: Check if PhotoSession is in correct state.');
        break;
        
      // 7400103 会话未配置：会话未配置之前即执行了需要会话配置的操作
      case 7400103:
        errorMessage = 'Session not config. PhotoSession has not been configured.';
        console.error(errorMessage);
        console.warn('Fallback: Call commitConfig() before using macro features.');
        break;
        
      // 7400201 相机服务异常：相机服务重启、跨进程调用异常等
      case 7400201:
        errorMessage = 'Camera service fatal error. Critical camera service failure.';
        console.error(errorMessage);
        console.warn('Fallback: Restart camera session or reboot device.');
        break;
        
      default:
        errorMessage = `Unknown error code: ${error.code}`;
        console.error(errorMessage);
        console.warn('Fallback: Use normal shooting mode and report error.');
    }
    
    return errorMessage;
  }
  
  // 校验微距操作：必须先调用isMacroSupported查询，再调用enableMacro
  static validateMacroOperation(session: camera.PhotoSession): boolean {
    if (!session) {
      console.error('PhotoSession is null or undefined');
      return false;
    }
    
    try {
      // 查询设备微距能力支持情况
      let isSupported = session.isMacroSupported();
      
      if (!isSupported) {
        console.warn('Device does not support macro capability');
        console.info('Fallback: Proceed with normal shooting mode');
        return false;
      }
      
      return true;
      
    } catch (error) {
      let err = error as BusinessError;
      this.handleMacroError(err);
      return false;
    }
  }
  
  // 安全开启/关闭微距模式（enabled=true开启，enabled=false关闭）
  static safeEnableMacro(session: camera.PhotoSession, enabled: boolean): boolean {
    if (!this.validateMacroOperation(session)) {
      return false;
    }
    
    try {
      // 开启或关闭微距模式，必须在commitConfig之后调用
      session.enableMacro(enabled);
      console.info(`Macro mode ${enabled ? 'enabled' : 'disabled'} successfully`);
      return true;
      
    } catch (error) {
      let err = error as BusinessError;
      this.handleMacroError(err);
      return false;
    }
  }
  
  // 带降级方案执行：操作失败时执行降级（使用普通拍摄模式），避免程序崩溃
  static async executeWithFallback(
    session: camera.PhotoSession,
    operation: () => Promise<void>,
    fallback: () => Promise<void>
  ): Promise<void> {
    try {
      await operation();
      console.info('Operation completed successfully');
      
    } catch (error) {
      let err = error as BusinessError;
      console.error('Operation failed, executing fallback');
      this.handleMacroError(err);
      await fallback();
    }
  }
}

// 演示错误处理流程
export function demonstrateErrorHandling(session: camera.PhotoSession): void {
  console.info('=== Demonstrating Error Handling ===');
  
  MacroErrorHandler.safeEnableMacro(session, true);
  
  if (!session) {
    MacroErrorHandler.executeWithFallback(
      session,
      async () => {
        session.enableMacro(true);
      },
      async () => {
        console.warn('Fallback: Cannot enable macro, using normal mode');
      }
    );
  }
}