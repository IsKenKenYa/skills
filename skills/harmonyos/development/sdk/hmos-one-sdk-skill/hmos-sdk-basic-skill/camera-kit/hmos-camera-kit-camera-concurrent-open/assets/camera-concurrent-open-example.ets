import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { camera } from '@kit.CameraKit';
import { media } from '@kit.MediaKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct CameraConcurrentOpenExample {
  private cameraManager: camera.CameraManager | undefined = undefined;
  private frontCameraInput: camera.CameraInput | undefined = undefined;
  private backCameraInput: camera.CameraInput | undefined = undefined;
  private frontPreviewOutput: camera.PreviewOutput | undefined = undefined;
  private backPreviewOutput: camera.PreviewOutput | undefined = undefined;
  private frontVideoOutput: camera.VideoOutput | undefined = undefined;
  private backVideoOutput: camera.VideoOutput | undefined = undefined;
  private frontSession: camera.VideoSession | undefined = undefined;
  private backSession: camera.VideoSession | undefined = undefined;
  private frontAvRecorder: media.AVRecorder | undefined = undefined;
  private backAvRecorder: media.AVRecorder | undefined = undefined;
  
  private frontSurfaceId: string = '';
  private backSurfaceId: string = '';
  
  @State frontXComponentController: XComponentController = new XComponentController();
  @State backXComponentController: XComponentController = new XComponentController();
  @State isRecording: boolean = false;
  @State statusText: string = '准备就绪';

  aboutToAppear() {
    this.initCameraManager();
  }

  aboutToDisappear() {
    this.releaseCameraResources();
  }

  async initCameraManager() {
    try {
      let context = getContext(this) as common.UIAbilityContext;
      this.cameraManager = camera.getCameraManager(context);
      console.info('CameraManager initialized successfully.');
      this.statusText = 'CameraManager初始化成功';
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to get CameraManager. Error code: ${err.code}`);
      this.statusText = `初始化失败: ${err.code}`;
    }
  }

  async startConcurrentCamera() {
    if (!this.cameraManager) {
      console.error('CameraManager not initialized.');
      this.statusText = 'CameraManager未初始化';
      return;
    }

    try {
      this.statusText = '正在获取相机设备...';
      
      let cameras = this.cameraManager.getSupportedCameras();
      // 如果相机数量少于2,说明只存在单侧相机,无法多摄同开
      if (cameras.length < 2) {
        this.statusText = '设备仅支持单摄，无法多摄同开';
        console.warn('Device only has single camera.');
        return;
      }

      // 通过getCameraDevice获取对应的前置和后置相机。如果接口返回undefined,表示当前设备不支持指定位置(前置/后置)的默认类型相机,无法实现多摄同开功能。
      let frontCamera = this.cameraManager.getCameraDevice(
        camera.CameraPosition.CAMERA_POSITION_FRONT,
        camera.CameraType.CAMERA_TYPE_DEFAULT
      );
      
      let backCamera = this.cameraManager.getCameraDevice(
        camera.CameraPosition.CAMERA_POSITION_BACK,
        camera.CameraType.CAMERA_TYPE_DEFAULT
      );

      if (!frontCamera || !backCamera) {
        this.statusText = '设备不支持前后相机并发';
        console.warn('Device does not support front/back cameras.');
        return;
      }

      this.statusText = '正在获取并发能力集...';
      
      let deviceArray: Array<camera.CameraDevice> = [frontCamera, backCamera];
      // 获取并发能力集。在多摄同开场景下设置的模式和输出能力必须在并发能力集的范围之内。若getCameraConcurrentInfos接口返回空数组,则表明当前设备不支持并发功能。
      let concurrentInfo = this.cameraManager.getCameraConcurrentInfos(deviceArray);
      
      if (concurrentInfo.length === 0) {
        this.statusText = '设备不支持多摄同开功能';
        console.warn('Device does not support concurrent open.');
        return;
      }

      console.info(`Got ${concurrentInfo.length} concurrent info.`);

      this.statusText = '正在创建预览输出...';
      
      this.frontPreviewOutput = this.createPreviewOutput(
        this.cameraManager,
        concurrentInfo,
        this.frontSurfaceId,
        camera.CameraPosition.CAMERA_POSITION_FRONT
      );
      
      this.backPreviewOutput = this.createPreviewOutput(
        this.cameraManager,
        concurrentInfo,
        this.backSurfaceId,
        camera.CameraPosition.CAMERA_POSITION_BACK
      );

      if (!this.frontPreviewOutput || !this.backPreviewOutput) {
        this.statusText = '创建预览输出失败';
        console.error('Failed to create preview outputs.');
        return;
      }

      this.statusText = '正在打开相机...';
      
      this.frontCameraInput = await this.openCameraConcurrent(this.cameraManager, frontCamera);
      this.backCameraInput = await this.openCameraConcurrent(this.cameraManager, backCamera);

      if (!this.frontCameraInput || !this.backCameraInput) {
        this.statusText = '打开相机失败';
        console.error('Failed to open cameras.');
        return;
      }

      this.statusText = '正在配置会话...';
      
      this.frontSession = await this.configureSession(
        this.cameraManager,
        this.frontCameraInput,
        this.frontPreviewOutput
      );
      
      this.backSession = await this.configureSession(
        this.cameraManager,
        this.backCameraInput,
        this.backPreviewOutput
      );

      if (!this.frontSession || !this.backSession) {
        this.statusText = '配置会话失败';
        console.error('Failed to configure sessions.');
        return;
      }

      this.statusText = '多摄同开成功，可以开始预览';
      console.info('Concurrent camera opened successfully.');
      
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to start concurrent camera. Error code: ${err.code}`);
      this.statusText = `启动失败: ${err.code}`;
      
      if (err.code === 7400107) {
        // 7400107 相机冲突：由于相机冲突导致无法使用。等待冲突的相机被释放。
        this.statusText = '相机冲突，请关闭其他应用';
      } else if (err.code === 7400108) {
        // 7400108 安全策略无法使用相机：由于安全策略导致相机无法使用。应用进入前台状态后打开相机。
        this.statusText = '相机被安全策略禁用';
      }
    }
  }

  createPreviewOutput(
    cameraManager: camera.CameraManager,
    concurrentInfo: Array<camera.CameraConcurrentInfo>,
    surfaceId: string,
    position: camera.CameraPosition
  ): camera.PreviewOutput | undefined {
    let outputCapability: camera.CameraOutputCapability | undefined = undefined;
    
    for (let info of concurrentInfo) {
      if (info.device.cameraPosition === position) {
        outputCapability = info.outputCapabilities[0];
        break;
      }
    }

    if (!outputCapability || outputCapability.previewProfiles.length === 0) {
      console.error('No preview capability found.');
      return undefined;
    }

    // 此处创建预览输出流以format:1003,size:1920*1080的previewProfile为例
    let targetProfile: camera.Profile = {
      format: 1003,
      size: { width: 1920, height: 1080 }
    };

    // 查询对应previewProfile是否存在,对应的previewProfile必须在getCameraConcurrentInfos获取到的并发能力信息数组范围内
    let previewProfiles = outputCapability.previewProfiles;
    let found = previewProfiles.some(profile =>
      profile.size.width === targetProfile.size.width &&
      profile.size.height === targetProfile.size.height &&
      profile.format === targetProfile.format
    );

    if (!found) {
      console.warn('Target profile not found, using default.');
      targetProfile = previewProfiles[0];
    }

    try {
      // 创建previewOutput输出对象
      let previewOutput = cameraManager.createPreviewOutput(targetProfile, surfaceId);
      return previewOutput;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to create preview output. Error: ${err.code}`);
      return undefined;
    }
  }

  async openCameraConcurrent(
    cameraManager: camera.CameraManager,
    cameraDevice: camera.CameraDevice
  ): Promise<camera.CameraInput | undefined> {
    try {
      let cameraInput = cameraManager.createCameraInput(cameraDevice);
      // 通过open以多摄同开状态打开指定相机。当前版本支持camera.CameraConcurrentType.CAMERA_LIMITED_CAPABILITY模式并发打开相机。请勿在未查询并发能力集的情况下使用open,否则会导致打开相机失败。
      await cameraInput.open(camera.CameraConcurrentType.CAMERA_LIMITED_CAPABILITY);
      console.info(`Camera ${cameraDevice.cameraId} opened with concurrent mode.`);
      return cameraInput;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to open camera. Error: ${err.code}`);
      return undefined;
    }
  }

  async configureSession(
    cameraManager: camera.CameraManager,
    cameraInput: camera.CameraInput,
    previewOutput: camera.PreviewOutput
  ): Promise<camera.VideoSession | undefined> {
    try {
      // 创建CaptureSession实例
      let session = cameraManager.createSession(camera.SceneMode.NORMAL_VIDEO) as camera.VideoSession;
      
      // 开始配置会话
      session.beginConfig();
      // 向会话中添加相机输入流
      session.addInput(cameraInput);
      // 向会话中添加预览输出流
      session.addOutput(previewOutput);
      // 提交配置信息
      await session.commitConfig();
      
      console.info('Session configured successfully.');
      return session;
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to configure session. Error: ${err.code}`);
      return undefined;
    }
  }

  async startRecording() {
    if (!this.frontSession || !this.backSession) {
      this.statusText = '请先启动多摄同开';
      return;
    }

    try {
      this.statusText = '正在启动录像...';
      
      if (this.frontAvRecorder && this.backAvRecorder) {
        await this.frontAvRecorder.start();
        await this.backAvRecorder.start();
        
        if (this.frontVideoOutput && this.backVideoOutput) {
          await this.frontVideoOutput.start();
          await this.backVideoOutput.start();
        }
        
        this.isRecording = true;
        this.statusText = '录像进行中';
        console.info('Recording started.');
      }
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to start recording. Error: ${err.code}`);
      this.statusText = `录像失败: ${err.code}`;
    }
  }

  async stopRecording() {
    if (!this.isRecording) {
      return;
    }

    try {
      this.statusText = '正在停止录像...';
      
      if (this.frontAvRecorder && this.backAvRecorder) {
        await this.frontAvRecorder.stop();
        await this.backAvRecorder.stop();
        
        if (this.frontVideoOutput && this.backVideoOutput) {
          await this.frontVideoOutput.stop();
          await this.backVideoOutput.stop();
        }
        
        this.isRecording = false;
        this.statusText = '录像已停止';
        console.info('Recording stopped.');
      }
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to stop recording. Error: ${err.code}`);
      this.statusText = `停止失败: ${err.code}`;
    }
  }

  async releaseCameraResources() {
    try {
      if (this.isRecording) {
        await this.stopRecording();
      }

      if (this.frontSession && this.backSession) {
        await this.frontSession.stop();
        await this.backSession.stop();
      }

      if (this.frontCameraInput && this.backCameraInput) {
        await this.frontCameraInput.close();
        await this.backCameraInput.close();
      }

      if (this.frontAvRecorder && this.backAvRecorder) {
        await this.frontAvRecorder.release();
        await this.backAvRecorder.release();
      }

      console.info('Camera resources released.');
      this.statusText = '资源已释放';
    } catch (error) {
      let err = error as BusinessError;
      console.error(`Failed to release resources. Error: ${err.code}`);
    }
  }

  build() {
    Column() {
      Text(this.statusText)
        .fontSize(20)
        .margin(10);

      Row() {
        XComponent({
          id: 'frontCameraPreview',
          type: 'surface',
          controller: this.frontXComponentController
        })
          .width('45%')
          .height(300)
          .onLoad(() => {
            this.frontSurfaceId = this.frontXComponentController.getXComponentSurfaceId();
            console.info('Front XComponent surface loaded.');
          });

        XComponent({
          id: 'backCameraPreview',
          type: 'surface',
          controller: this.backXComponentController
        })
          .width('45%')
          .height(300)
          .onLoad(() => {
            this.backSurfaceId = this.backXComponentController.getXComponentSurfaceId();
            console.info('Back XComponent surface loaded.');
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround);

      Row() {
        Button('启动多摄同开')
          .onClick(() => {
            this.startConcurrentCamera();
          })
          .width('30%');

        Button('开始录像')
          .onClick(() => {
            this.startRecording();
          })
          .width('30%')
          .enabled(!this.isRecording);

        Button('停止录像')
          .onClick(() => {
            this.stopRecording();
          })
          .width('30%')
          .enabled(this.isRecording);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .margin(20);
    }
    .width('100%')
    .height('100%');
  }
}