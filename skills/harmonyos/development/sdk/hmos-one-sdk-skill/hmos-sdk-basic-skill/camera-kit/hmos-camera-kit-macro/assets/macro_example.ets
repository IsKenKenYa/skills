import { camera } from '@kit.CameraKit';
import { BusinessError } from '@kit.BasicServicesKit';

class MacroExample {
  private photoSession: camera.PhotoSession | null = null;
  
  async initializeSession(): Promise<void> {
    try {
      let cameraManager = camera.getCameraManager();
      let cameras = cameraManager.getSupportedCameras();
      let cameraInput = cameraManager.createCameraInput(cameras[0]);
      
      this.photoSession = cameraManager.createSession(camera.SessionType.SESSION_TYPE_PHOTO) as camera.PhotoSession;
      this.photoSession.beginConfig();
      this.photoSession.addInput(cameraInput);
      
      let previewOutput = cameraManager.createPreviewOutput();
      this.photoSession.addOutput(previewOutput);
      
      let photoOutput = cameraManager.createPhotoOutput();
      this.photoSession.addOutput(photoOutput);
      
      await this.photoSession.commitConfig();
      console.info('PhotoSession configured successfully');
      
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Session initialization failed: ${err.code}`);
    }
  }
  
  queryMacroSupport(): boolean {
    if (!this.photoSession) {
      console.error('PhotoSession not initialized');
      return false;
    }
    
    try {
      let isSupported: boolean = this.photoSession.isMacroSupported();
      console.info(`Macro supported: ${isSupported}`);
      return isSupported;
      
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Query macro support failed: ${err.code}`);
      return false;
    }
  }
  
  enableMacro(enabled: boolean): void {
    if (!this.photoSession) {
      console.error('PhotoSession not initialized');
      return;
    }
    
    let isSupported = this.queryMacroSupport();
    if (!isSupported) {
      console.warn('Device does not support macro mode');
      return;
    }
    
    try {
      this.photoSession.enableMacro(enabled);
      console.info(`Macro mode ${enabled ? 'enabled' : 'disabled'} successfully`);
      
    } catch (error) {
      let err = error as BusinessError;
      this.handleMacroError(err);
    }
  }
  
  registerMacroStatusChanged(): void {
    if (!this.photoSession) {
      console.error('PhotoSession not initialized');
      return;
    }
    
    function callback(err: BusinessError, macroStatus: boolean): void {
      if (err !== undefined && err.code !== 0) {
        console.error(`Macro status callback error: ${err.code}`);
        return;
      }
      console.info(`Macro state changed: ${macroStatus ? 'enabled' : 'disabled'}`);
    }
    
    try {
      // 注册回调函数。
      this.photoSession.on('macroStatusChanged', callback);
      console.info('Macro status listener registered');
      
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Register macro status listener failed: ${err.code}`);
    }
  }
  
  unregisterMacroStatusChanged(): void {
    if (!this.photoSession) {
      console.error('PhotoSession not initialized');
      return;
    }
    
    try {
      // 解注册。
      this.photoSession.off('macroStatusChanged');
      console.info('Macro status listener unregistered');
      
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Unregister macro status listener failed: ${err.code}`);
    }
  }
  
  private handleMacroError(err: BusinessError): void {
    switch (err.code) {
      case 7400102:
        console.error('Operation not allowed. Check Session configuration.');
        break;
      case 7400103:
        console.error('Session not config. Call commitConfig before enabling macro.');
        break;
      default:
        console.error(`Unknown error: ${err.code}`);
    }
  }
  
  async executeMacroWorkflow(): Promise<void> {
    console.info('=== Starting Macro Workflow ===');
    
    await this.initializeSession();
    
    let isSupported = this.queryMacroSupport();
    
    if (isSupported) {
      this.enableMacro(true);
      this.registerMacroStatusChanged();
      
      console.info('Macro mode ready for shooting');
      
      await new Promise(resolve => setTimeout(resolve, 5000));
      
      this.unregisterMacroStatusChanged();
      this.enableMacro(false);
      
      console.info('Macro workflow completed');
    } else {
      console.warn('Fallback: Device does not support macro, using normal mode');
    }
  }
}

export async function main(): Promise<void> {
  let macroExample = new MacroExample();
  await macroExample.executeMacroWorkflow();
}