import { camera } from '@kit.CameraKit';
import { BusinessError } from '@kit.BasicServicesKit';

// Session配置示例：PhotoSession创建和配置示例
async function createPhotoSession(): Promise<camera.PhotoSession> {
  try {
    let cameraManager = camera.getCameraManager();
    let cameras = cameraManager.getSupportedCameras();
    
    if (cameras.length === 0) {
      throw new Error('No camera available');
    }
    
    let cameraInput = cameraManager.createCameraInput(cameras[0]);
    
    // 创建PhotoSession
    let photoSession = cameraManager.createSession(camera.SessionType.SESSION_TYPE_PHOTO) as camera.PhotoSession;
    
    // 开始配置
    photoSession.beginConfig();
    // 添加输入设备
    photoSession.addInput(cameraInput);
    
    let previewOutput = cameraManager.createPreviewOutput();
    // 添加输出设备
    photoSession.addOutput(previewOutput);
    
    let photoOutput = cameraManager.createPhotoOutput();
    photoSession.addOutput(photoOutput);
    
    // 完成配置（微距API必须在commitConfig之后调用）
    await photoSession.commitConfig();
    
    console.info('PhotoSession created and configured successfully');
    return photoSession;
    
  } catch (error) {
    let err = error as BusinessError;
    console.error(`Failed to create PhotoSession: ${err.code}`);
    throw error;
  }
}

// 初始化相机会话
export async function initializeCameraSession(): Promise<camera.PhotoSession | null> {
  try {
    let session = await createPhotoSession();
    console.info('Camera session initialized');
    return session;
  } catch (error) {
    console.error('Camera session initialization failed');
    return null;
  }
}

// 验证Session配置：检查微距API是否可调用
export function validateSessionConfig(session: camera.PhotoSession): boolean {
  if (!session) {
    console.error('Session is null or undefined');
    return false;
  }
  
  try {
    // 查询设备微距能力支持情况
    let isSupported = session.isMacroSupported();
    return true;
  } catch (error) {
    let err = error as BusinessError;
    // 7400103 会话未配置：会话未配置之前即执行了需要会话配置的操作
    if (err.code === 7400103) {
      console.error('Session not configured, commitConfig not called');
      return false;
    }
    return true;
  }
}