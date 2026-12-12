/**
 * HDR Vivid相机拍照完整示例代码
 * 功能：实现HDR Vivid拍照，设置DISPLAY_P3色彩空间拍摄高动态范围照片
 * API版本：API 12+
 * 权限：ohos.permission.READ_IMAGEVIDEO, ohos.permission.WRITE_IMAGEVIDEO
 */

import { camera } from '@kit.CameraKit';
import { colorSpaceManager } from '@kit.ArkGraphics2D';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';

/**
 * HDR拍照配置参数
 */
interface HdrShootingConfig {
  context: Context;             // 应用Context
  surfaceId: string;            // XComponent提供的surfaceId
  isHdr: boolean;               // 是否启用HDR(true=DISPLAY_P3, false=SRGB)
  quality?: camera.QualityLevel; // 照片质量(可选)
  rotation?: camera.ImageRotation; // 照片旋转角度(可选)
}

/**
 * HDR拍照结果
 */
interface HdrShootingResult {
  success: boolean;
  photoUri?: string;
  colorSpace?: colorSpaceManager.ColorSpace;
  error?: BusinessError;
}

/**
 * HDR Vivid相机拍照类
 */
class HdrCameraShooting {
  private cameraManager: camera.CameraManager | undefined;
  private cameraInput: camera.CameraInput | undefined;
  private previewOutput: camera.PreviewOutput | undefined;
  private photoOutput: camera.PhotoOutput | undefined;
  private photoSession: camera.PhotoSession | undefined;
  private context: Context;

  constructor(context: Context) {
    this.context = context;
  }

  /**
   * 初始化相机管理器
   */
  async initializeCameraManager(): Promise<boolean> {
    try {
      this.cameraManager = camera.getCameraManager(this.context);
      if (!this.cameraManager) {
        console.error("Failed to get CameraManager");
        return false;
      }

      // 监听相机状态变化
      this.cameraManager.on('cameraStatus', (err: BusinessError, cameraStatusInfo: camera.CameraStatusInfo) => {
        if (err && err.code !== 0) {
          console.error(`Camera status error: ${err.code}`);
          return;
        }
        console.info(`Camera ${cameraStatusInfo.camera.cameraId} status: ${cameraStatusInfo.status}`);
      });

      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Initialize CameraManager failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 获取相机列表
   */
  async getCameraList(): Promise<Array<camera.CameraDevice>> {
    if (!this.cameraManager) {
      console.error("CameraManager not initialized");
      return [];
    }

    try {
      let cameraArray: Array<camera.CameraDevice> = this.cameraManager.getSupportedCameras();
      console.info(`Found ${cameraArray.length} cameras`);
      
      for (let cameraDevice of cameraArray) {
        console.info(`Camera ID: ${cameraDevice.cameraId}`);
        console.info(`Camera Position: ${cameraDevice.cameraPosition}`);
        console.info(`Camera Type: ${cameraDevice.cameraType}`);
      }

      return cameraArray;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Get camera list failed: ${err.code}`);
      return [];
    }
  }

  /**
   * 创建相机输入流
   */
  async createCameraInput(cameraDevice: camera.CameraDevice): Promise<boolean> {
    if (!this.cameraManager) {
      return false;
    }

    try {
      this.cameraInput = this.cameraManager.createCameraInput(cameraDevice);
      if (!this.cameraInput) {
        console.error("Failed to create CameraInput");
        return false;
      }

      // 监听相机输入错误
      this.cameraInput.on('error', cameraDevice, (error: BusinessError) => {
        console.error(`Camera input error: ${error.code}`);
      });

      // 打开相机
      await this.cameraInput.open();
      console.info("Camera input opened successfully");
      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Create camera input failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 创建输出流
   */
  async createOutputs(cameraDevice: camera.CameraDevice, surfaceId: string): Promise<boolean> {
    if (!this.cameraManager) {
      return false;
    }

    try {
      // 检查是否支持拍照模式
      let sceneModes = this.cameraManager.getSupportedSceneModes(cameraDevice);
      if (sceneModes.indexOf(camera.SceneMode.NORMAL_PHOTO) < 0) {
        console.error("Photo mode not supported");
        return false;
      }

      // 获取输出流能力
      let outputCapability = this.cameraManager.getSupportedOutputCapability(
        cameraDevice,
        camera.SceneMode.NORMAL_PHOTO
      );

      if (!outputCapability) {
        console.error("Failed to get output capability");
        return false;
      }

      // 创建预览输出流
      let previewProfiles = outputCapability.previewProfiles;
      if (previewProfiles && previewProfiles.length > 0) {
        this.previewOutput = this.cameraManager.createPreviewOutput(previewProfiles[0], surfaceId);
        this.previewOutput.on('error', (error: BusinessError) => {
          console.error(`Preview output error: ${error.code}`);
        });
      } else {
        console.error("No preview profiles available");
        return false;
      }

      // 创建拍照输出流
      let photoProfiles = outputCapability.photoProfiles;
      if (photoProfiles && photoProfiles.length > 0) {
        this.photoOutput = this.cameraManager.createPhotoOutput(photoProfiles[0]);
        this.photoOutput.on('error', (error: BusinessError) => {
          console.error(`Photo output error: ${error.code}`);
        });
      } else {
        console.error("No photo profiles available");
        return false;
      }

      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Create outputs failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 设置拍照回调
   */
  setupPhotoCallback(): Promise<string> {
    return new Promise((resolve, reject) => {
      if (!this.photoOutput) {
        reject(new Error("PhotoOutput not initialized"));
        return;
      }

      this.photoOutput.on('photoAvailable', async (errCode: BusinessError, photo: camera.Photo) => {
        if (errCode || !photo) {
          console.error(`Photo available error: ${errCode?.code}`);
          reject(errCode);
          return;
        }

        try {
          let imageObj = photo.main;
          imageObj.getComponent(image.ComponentType.JPEG, async (err: BusinessError, component: image.Component) => {
            if (err || !component || !component.byteBuffer) {
              console.error(`Get JPEG component failed: ${err?.code}`);
              reject(err);
              return;
            }

            let photoUri = await this.savePhoto(component.byteBuffer, imageObj);
            resolve(photoUri);
          });
        } catch (error) {
          let err = error as BusinessError;
          console.error(`Process photo failed: ${err.code}`);
          reject(err);
        }
      });
    });
  }

  /**
   * 保存照片到相册
   */
  private async savePhoto(buffer: ArrayBuffer, img: image.Image): Promise<string> {
    try {
      let accessHelper = photoAccessHelper.getPhotoAccessHelper(this.context);
      let options: photoAccessHelper.CreateOptions = {
        title: `HDR_Photo_${Date.now()}`,
        fileNameExtension: 'jpg'
      };

      let photoUri = await accessHelper.createAsset(photoAccessHelper.PhotoType.IMAGE, 'jpg', options);
      
      let file = fileIo.openSync(photoUri, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      await fileIo.write(file.fd, buffer);
      fileIo.closeSync(file);
      
      img.release();
      console.info(`Photo saved to: ${photoUri}`);
      
      return photoUri;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Save photo failed: ${err.code}`);
      throw err;
    }
  }

  /**
   * 查询支持的色彩空间
   */
  getSupportedColorSpaces(): Array<colorSpaceManager.ColorSpace> {
    if (!this.photoSession) {
      console.error("PhotoSession not initialized");
      return [];
    }

    try {
      let colorSpaces = this.photoSession.getSupportedColorSpaces();
      console.info(`Supported color spaces: ${colorSpaces.length}`);
      for (let cs of colorSpaces) {
        console.info(`ColorSpace: ${cs}`);
      }
      return colorSpaces;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Get supported color spaces failed: ${err.code}`);
      return [];
    }
  }

  /**
   * 设置色彩空间
   */
  setColorSpace(isHdr: boolean): boolean {
    if (!this.photoSession) {
      console.error("PhotoSession not initialized");
      return false;
    }

    try {
      // HDR使用DISPLAY_P3，SDR使用SRGB
      let targetColorSpace = isHdr 
        ? colorSpaceManager.ColorSpace.DISPLAY_P3 
        : colorSpaceManager.ColorSpace.SRGB;

      let supportedColorSpaces = this.getSupportedColorSpaces();
      
      if (supportedColorSpaces.indexOf(targetColorSpace) < 0) {
        console.warn(`ColorSpace ${targetColorSpace} not supported, using default`);
        // 降级：如果设备不支持目标色彩空间，使用第一个支持的色彩空间
        if (supportedColorSpaces.length > 0) {
          targetColorSpace = supportedColorSpaces[0];
        } else {
          return false;
        }
      }

      this.photoSession.setColorSpace(targetColorSpace);
      
      let activeColorSpace = this.photoSession.getActiveColorSpace();
      console.info(`ColorSpace set to: ${activeColorSpace}`);
      
      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Set color space failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 创建并配置会话
   */
  async configureSession(cameraDevice: camera.CameraDevice, isHdr: boolean): Promise<boolean> {
    if (!this.cameraManager || !this.cameraInput || !this.previewOutput || !this.photoOutput) {
      console.error("Required components not initialized");
      return false;
    }

    try {
      // 创建拍照会话
      this.photoSession = this.cameraManager.createSession(
        camera.SceneMode.NORMAL_PHOTO
      ) as camera.PhotoSession;

      if (!this.photoSession) {
        console.error("Failed to create PhotoSession");
        return false;
      }

      // 监听会话错误
      this.photoSession.on('error', (error: BusinessError) => {
        console.error(`Photo session error: ${error.code}`);
      });

      // 开始配置
      this.photoSession.beginConfig();
      console.info("Session beginConfig");

      // 添加输入流
      this.photoSession.addInput(this.cameraInput);
      console.info("Session addInput");

      // 添加预览输出流
      this.photoSession.addOutput(this.previewOutput);
      console.info("Session addOutput(preview)");

      // 添加拍照输出流
      this.photoSession.addOutput(this.photoOutput);
      console.info("Session addOutput(photo)");

      // 设置色彩空间(关键步骤：必须在commitConfig之前)
      let colorSpaceSet = this.setColorSpace(isHdr);
      if (!colorSpaceSet) {
        console.warn("Color space setting failed, continuing with default");
      }

      // 提交配置
      await this.photoSession.commitConfig();
      console.info("Session commitConfig");

      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Configure session failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 启动会话
   */
  async startSession(): Promise<boolean> {
    if (!this.photoSession) {
      console.error("PhotoSession not initialized");
      return false;
    }

    try {
      await this.photoSession.start();
      console.info("Session started successfully");
      return true;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Start session failed: ${err.code}`);
      return false;
    }
  }

  /**
   * 执行拍照
   */
  async capturePhoto(config: HdrShootingConfig): Promise<HdrShootingResult> {
    if (!this.photoOutput) {
      return {
        success: false,
        error: { code: 7400103, message: "Session not configured" } as BusinessError
      };
    }

    try {
      let photoCaptureSetting: camera.PhotoCaptureSetting = {
        quality: config.quality || camera.QualityLevel.QUALITY_LEVEL_HIGH,
        rotation: config.rotation || camera.ImageRotation.ROTATION_0
      };

      // 设置拍照回调Promise
      let photoPromise = this.setupPhotoCallback();

      // 触发拍照
      this.photoOutput.capture(photoCaptureSetting, (err: BusinessError) => {
        if (err) {
          console.error(`Capture failed: ${err.code}`);
          return;
        }
        console.info("Capture request sent successfully");
      });

      // 等待照片保存完成
      let photoUri = await photoPromise;

      let activeColorSpace = this.photoSession?.getActiveColorSpace();

      return {
        success: true,
        photoUri: photoUri,
        colorSpace: activeColorSpace
      };
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Capture photo failed: ${err.code}`);
      return {
        success: false,
        error: err
      };
    }
  }

  /**
   * 释放资源
   */
  async releaseResources(): Promise<void> {
    try {
      // 停止会话
      if (this.photoSession) {
        await this.photoSession.stop();
        await this.photoSession.release();
        this.photoSession = undefined;
        console.info("PhotoSession released");
      }

      // 关闭相机输入流
      if (this.cameraInput) {
        await this.cameraInput.close();
        this.cameraInput = undefined;
        console.info("CameraInput closed");
      }

      // 释放预览输出流
      if (this.previewOutput) {
        await this.previewOutput.release();
        this.previewOutput = undefined;
        console.info("PreviewOutput released");
      }

      // 释放拍照输出流
      if (this.photoOutput) {
        await this.photoOutput.release();
        this.photoOutput = undefined;
        console.info("PhotoOutput released");
      }

      console.info("All resources released");
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Release resources failed: ${err.code}`);
    }
  }

  /**
   * 完整的HDR拍照流程
   */
  async executeHdrShooting(config: HdrShootingConfig): Promise<HdrShootingResult> {
    console.info("Starting HDR shooting process...");

    // 步骤1: 初始化相机管理器
    let initManager = await this.initializeCameraManager();
    if (!initManager) {
      return { success: false, error: { code: 7400201, message: "CameraManager initialization failed" } as BusinessError };
    }

    // 步骤2: 获取相机列表
    let cameraList = await this.getCameraList();
    if (cameraList.length === 0) {
      return { success: false, error: { code: 7400201, message: "No camera device available" } as BusinessError };
    }

    let cameraDevice = cameraList[0];

    // 步骤3: 创建相机输入流
    let createInput = await this.createCameraInput(cameraDevice);
    if (!createInput) {
      return { success: false, error: { code: 7400201, message: "CameraInput creation failed" } as BusinessError };
    }

    // 步骤4: 创建输出流
    let createOutput = await this.createOutputs(cameraDevice, config.surfaceId);
    if (!createOutput) {
      await this.releaseResources();
      return { success: false, error: { code: 7400201, message: "Outputs creation failed" } as BusinessError };
    }

    // 步骤5: 配置会话并设置色彩空间
    let configSession = await this.configureSession(cameraDevice, config.isHdr);
    if (!configSession) {
      await this.releaseResources();
      return { success: false, error: { code: 7400103, message: "Session configuration failed" } as BusinessError };
    }

    // 步骤6: 启动会话
    let startSession = await this.startSession();
    if (!startSession) {
      await this.releaseResources();
      return { success: false, error: { code: 7400104, message: "Session start failed" } as BusinessError };
    }

    // 步骤7: 执行拍照
    let captureResult = await this.capturePhoto(config);

    // 步骤8: 释放资源
    await this.releaseResources();

    console.info(`HDR shooting completed: ${captureResult.success}`);
    return captureResult;
  }
}

/**
 * 使用示例
 */
async function hdrShootingExample(context: Context, surfaceId: string): Promise<void> {
  let hdrCamera = new HdrCameraShooting(context);

  // HDR拍照配置
  let config: HdrShootingConfig = {
    context: context,
    surfaceId: surfaceId,
    isHdr: true,  // 启用HDR(DISPLAY_P3)
    quality: camera.QualityLevel.QUALITY_LEVEL_HIGH,
    rotation: camera.ImageRotation.ROTATION_0
  };

  // 执行HDR拍照
  let result = await hdrCamera.executeHdrShooting(config);

  if (result.success) {
    console.info(`HDR photo saved to: ${result.photoUri}`);
    console.info(`ColorSpace: ${result.colorSpace}`);
  } else {
    console.error(`HDR shooting failed: ${result.error?.message}`);
  }
}

/**
 * SDR拍照示例
 */
async function sdrShootingExample(context: Context, surfaceId: string): Promise<void> {
  let hdrCamera = new HdrCameraShooting(context);

  // SDR拍照配置
  let config: HdrShootingConfig = {
    context: context,
    surfaceId: surfaceId,
    isHdr: false,  // 使用SDR(SRGB)
    quality: camera.QualityLevel.QUALITY_LEVEL_HIGH,
    rotation: camera.ImageRotation.ROTATION_0
  };

  // 执行SDR拍照
  let result = await hdrCamera.executeHdrShooting(config);

  if (result.success) {
    console.info(`SDR photo saved to: ${result.photoUri}`);
    console.info(`ColorSpace: ${result.colorSpace}`);
  } else {
    console.error(`SDR shooting failed: ${result.error?.message}`);
  }
}

export { HdrCameraShooting, HdrShootingConfig, HdrShootingResult, hdrShootingExample, sdrShootingExample };