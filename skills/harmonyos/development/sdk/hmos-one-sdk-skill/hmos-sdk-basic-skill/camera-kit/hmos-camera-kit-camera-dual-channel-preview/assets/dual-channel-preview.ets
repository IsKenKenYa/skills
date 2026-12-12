import { image } from '@kit.ImageKit';
import { camera } from '@kit.CameraKit';
import { display } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'DualChannelPreview';
const PROFILE_DIFFERENCE = 0.01;

export class ImageReceiverManager {
  public output?: camera.PreviewOutput;
  public isActive: boolean = true;
  private position: camera.CameraPosition = camera.CameraPosition.CAMERA_POSITION_BACK;
  
  constructor(private callback: (px: image.PixelMap) => void) {}

  async createOutput(config: CreateOutputConfig): Promise<camera.PreviewOutput | undefined> {
    try {
      // 查询设备支持的输出能力
      const cameraOutputCap = config.cameraManager.getSupportedOutputCapability(
        config.device, 
        config.sceneMode
      );
      
      const displayRatio = config.profile.size.width / config.profile.size.height;
      const profileWidth = config.profile.size.width;
      
      // 查找匹配的previewProfile
      const previewProfile = cameraOutputCap.previewProfiles
        .sort((a, b) => Math.abs(a.size.width - profileWidth) - Math.abs(b.size.width - profileWidth))
        .find(pf => {
          const pfDisplayRatio = pf.size.width / pf.size.height;
          return pf.format === config.profile.format &&
            Math.abs(pfDisplayRatio - displayRatio) <= PROFILE_DIFFERENCE;
        });
      
      if (!previewProfile) {
        console.error(TAG, 'Failed to get preview profile');
        return undefined;
      }
      
      const surfaceId = await this.init(config.profile.size);
      this.output = config.cameraManager.createPreviewOutput(previewProfile, surfaceId);
      this.position = config.device.cameraPosition;
      
      return this.output;
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `Failed to create output: ${err.code}, ${err.message}`);
      return undefined;
    }
  }

  async release(): Promise<void> {
    try {
      if (this.output) {
        await this.output.release();
        this.output = undefined;
        console.info(TAG, 'PreviewOutput released successfully');
      }
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `Failed to release output: ${err.code}, ${err.message}`);
    }
  }

  private async init(size: camera.Size, format: number = image.ImageFormat.JPEG, capacity: number = 8): Promise<string> {
    // 创建ImageReceiver实例
    const receiver = image.createImageReceiver(size, format, capacity);
    // 获取SurfaceId用于创建预览输出流
    const surfaceId = await receiver.getReceivingSurfaceId();
    // 注册图像到达监听
    this.onImageArrival(receiver);
    console.info(TAG, `ImageReceiver initialized, surfaceId: ${surfaceId}`);
    return surfaceId;
  }

  private async getPixelMap(imgComponent: image.Component, width: number, height: number, stride: number): Promise<image.PixelMap> {
    // 如果stride和width一致，直接创建PixelMap
    if (stride === width) {
      return await image.createPixelMap(imgComponent.byteBuffer, {
        size: { height: height, width: width },
        srcPixelFormat: image.PixelMapFormat.NV21,
      });
    }
    
    // 如果stride和width不一致，去除多余的stride数据
    const dstBufferSize = width * height * 1.5;
    const dstArr = new Uint8Array(dstBufferSize);
    
    for (let j = 0; j < height * 1.5; j++) {
      const srcBuf = new Uint8Array(imgComponent.byteBuffer, j * stride, width);
      dstArr.set(srcBuf, j * width);
    }
    
    return await image.createPixelMap(dstArr.buffer, {
      size: { height: height, width: width },
      srcPixelFormat: image.PixelMapFormat.NV21,
    });
  }

  private onImageArrival(receiver: image.ImageReceiver): void {
    receiver.on('imageArrival', () => {
      console.info(TAG, 'Image arrival event triggered');
      
      // 读取最新图像
      receiver.readNextImage((err: BusinessError, nextImage: image.Image) => {
        if (err || nextImage === undefined) {
          console.error(TAG, 'Failed to read next image');
          return;
        }
        
        // 获取图像组件
        nextImage.getComponent(image.ComponentType.JPEG, async (err: BusinessError, imgComponent: image.Component) => {
          if (err || imgComponent === undefined) {
            console.error(TAG, 'Failed to get image component');
            nextImage.release();
            return;
          }
          
          if (imgComponent.byteBuffer) {
            const width = nextImage.size.width;
            const height = nextImage.size.height;
            const stride = imgComponent.rowStride;
            
            console.info(TAG, `Image info: width=${width}, height=${height}, stride=${stride}`);
            
            const pixelMap = await this.getPixelMap(imgComponent, width, height, stride);
            
            // 获取设备显示旋转角度
            const displayRotation = display.getDefaultDisplaySync().rotation * camera.ImageRotation.ROTATION_90;
            // 获取预览旋转角度
            const rotation = this.output!.getPreviewRotation(displayRotation);
            
            // 前置摄像头：需要特殊处理
            if (this.position === camera.CameraPosition.CAMERA_POSITION_FRONT) {
              if (displayRotation === 90 || displayRotation === 270) {
                await pixelMap.rotate((rotation + 180) % 360);
              } else {
                await pixelMap.rotate(rotation);
              }
              // 前置摄像头需要水平翻转
              await pixelMap.flip(true, false);
            } else {
              // 后置摄像头：直接旋转
              await pixelMap.rotate(rotation);
            }
            
            this.callback(pixelMap);
          } else {
            console.error(TAG, 'byteBuffer is null');
          }
          
          nextImage.release()
            .then(() => console.info(TAG, 'Image released'))
            .catch((error: BusinessError) => console.error(TAG, `Release failed: ${error.code}`));
        });
      });
    });
  }
}

export interface CreateOutputConfig {
  cameraManager: camera.CameraManager;
  device: camera.CameraDevice;
  sceneMode: camera.SceneMode;
  profile: camera.Profile;
}

@Component
export struct DualChannelPreviewComponent {
  @State surfaceId: string = '';
  private xComponentController: XComponentController = new XComponentController();
  private imageReceiverManager?: ImageReceiverManager;
  private cameraManager?: camera.CameraManager;
  private photoSession?: camera.PhotoSession;
  
  aboutToAppear(): void {
    this.initCamera();
  }
  
  aboutToDisappear(): void {
    this.releaseCamera();
  }
  
  private async initCamera(): Promise<void> {
    try {
      this.cameraManager = camera.getCameraManager();
      const cameras = this.cameraManager.getSupportedCameras();
      
      if (cameras.length === 0) {
        console.error(TAG, 'No camera device available');
        return;
      }
      
      const cameraDevice = cameras[0];
      // 查询设备支持的输出能力
      const cameraOutputCap = this.cameraManager.getSupportedOutputCapability(
        cameraDevice,
        camera.SceneMode.NORMAL_PHOTO
      );
      
      const previewProfile = cameraOutputCap.previewProfiles[0];
      
      this.imageReceiverManager = new ImageReceiverManager((pixelMap: image.PixelMap) => {
        console.info(TAG, 'Received pixelMap for processing');
      });
      
      const previewOutput1 = await this.imageReceiverManager.createOutput({
        cameraManager: this.cameraManager!,
        device: cameraDevice,
        sceneMode: camera.SceneMode.NORMAL_PHOTO,
        profile: previewProfile
      });
      
      if (!previewOutput1) {
        console.error(TAG, 'Failed to create preview output 1');
        return;
      }
      
      // 创建CameraInput
      const cameraInput = this.cameraManager.createCameraInput(cameraDevice);
      
      // 创建PhotoSession
      this.photoSession = this.cameraManager.createSession(camera.SceneMode.NORMAL_PHOTO) as camera.PhotoSession;
      
      // 开始配置
      this.photoSession.beginConfig();
      // 添加输入
      this.photoSession.addInput(cameraInput);
      // 添加预览输出
      this.photoSession.addOutput(previewOutput1);
      
      // 提交配置
      await this.photoSession.commitConfig();
      // 启动会话
      await this.photoSession.start();
      
      console.info(TAG, 'Camera initialized successfully');
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `Failed to init camera: ${err.code}, ${err.message}`);
    }
  }
  
  private async releaseCamera(): Promise<void> {
    try {
      if (this.photoSession) {
        await this.photoSession.stop();
        await this.photoSession.release();
      }
      
      if (this.imageReceiverManager) {
        await this.imageReceiverManager.release();
      }
      
      console.info(TAG, 'Camera released successfully');
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `Failed to release camera: ${err.code}, ${err.message}`);
    }
  }
  
  build() {
    Column() {
      XComponent({
        type: XComponentType.SURFACE,
        controller: this.xComponentController
      })
        .size({ height: '100%', width: '100%' })
        .onLoad(async () => {
          // 获取XComponent的SurfaceId
          this.surfaceId = this.xComponentController.getXComponentSurfaceId();
          console.info(TAG, `XComponent surfaceId: ${this.surfaceId}`);
          
          // 设置Surface旋转锁定
          this.xComponentController.setXComponentSurfaceRotation({ lock: true });
        })
    }
    .width('100%')
    .height('100%')
  }
}