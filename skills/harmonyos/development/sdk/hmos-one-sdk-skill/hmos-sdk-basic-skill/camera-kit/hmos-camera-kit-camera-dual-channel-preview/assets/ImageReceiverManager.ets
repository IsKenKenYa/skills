import { image } from '@kit.ImageKit';
import { camera } from '@kit.CameraKit';
import { display } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

export interface CreateOutputConfig {
  cameraManager: camera.CameraManager;
  device: camera.CameraDevice;
  sceneMode: camera.SceneMode;
  profile: camera.Profile;
  surfaceId: string;
}

export interface Size {
  width: number;
  height: number;
}

const TAG = 'ImageReceiverManager';
const PROFILE_DIFFERENCE = 0.01;

export class ImageReceiverManager {
  public output?: camera.PreviewOutput;
  public isActive: boolean = true;
  public callback: (px: image.PixelMap) => void;
  private position: camera.CameraPosition = camera.CameraPosition.CAMERA_POSITION_BACK;

  constructor(cb: (px: image.PixelMap) => void) {
    this.callback = cb;
  }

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

      console.info(TAG, `Preview output created successfully`);
      return this.output;
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `createOutput failed: Code ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  async release(): Promise<void> {
    try {
      await this.output?.release();
      this.output = undefined;
      console.info(TAG, 'Preview output released successfully');
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `release failed: Code ${err.code}, message: ${err.message}`);
    }
  }

  async init(size: Size, format: number = image.ImageFormat.JPEG, capacity: number = 8): Promise<string> {
    try {
      // 创建ImageReceiver实例
      const receiver = image.createImageReceiver(size, format, capacity);
      // 获取SurfaceId用于创建预览输出流
      const surfaceId = await receiver.getReceivingSurfaceId();
      console.info(TAG, `ImageReceiver created with surfaceId: ${surfaceId}`);
      // 注册图像到达监听
      this.onImageArrival(receiver);
      return surfaceId;
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `init failed: Code ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  async getPixelMap(
    imgComponent: image.Component,
    width: number,
    height: number,
    stride: number
  ): Promise<image.PixelMap> {
    try {
      // 如果stride和width一致，直接创建PixelMap
      if (stride === width) {
        return await image.createPixelMap(imgComponent.byteBuffer, {
          size: { height: height, width: width },
          srcPixelFormat: image.PixelMapFormat.NV21,
        });
      }

      // 如果stride和width不一致，去除多余的stride数据
      const dstBufferSize = Math.floor(width * height * 1.5);
      const dstArr = new Uint8Array(dstBufferSize);

      for (let j = 0; j < Math.floor(height * 1.5); j++) {
        const srcBuf = new Uint8Array(imgComponent.byteBuffer, j * stride, width);
        dstArr.set(srcBuf, j * width);
      }

      return await image.createPixelMap(dstArr.buffer, {
        size: { height: height, width: width },
        srcPixelFormat: image.PixelMapFormat.NV21,
      });
    } catch (error) {
      const err = error as BusinessError;
      console.error(TAG, `getPixelMap failed: Code ${err.code}, message: ${err.message}`);
      throw error;
    }
  }

  onImageArrival(receiver: image.ImageReceiver): void {
    receiver.on('imageArrival', () => {
      console.info(TAG, 'Image arrival event triggered');

      // 读取最新图像
      receiver.readNextImage((err: BusinessError, nextImage: image.Image) => {
        if (err || nextImage === undefined) {
          console.error(TAG, 'readNextImage failed');
          return;
        }

        // 获取图像组件
        nextImage.getComponent(image.ComponentType.JPEG, async (err: BusinessError, imgComponent: image.Component) => {
          if (err || imgComponent === undefined) {
            console.error(TAG, 'getComponent failed');
            return;
          }

          if (imgComponent.byteBuffer) {
            const width = nextImage.size.width;
            const height = nextImage.size.height;
            const stride = imgComponent.rowStride;

            console.info(TAG, `getComponent with width:${width} height:${height} stride:${stride}`);

            try {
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
            } catch (error) {
              const err = error as BusinessError;
              console.error(TAG, `Image processing failed: Code ${err.code}, message: ${err.message}`);
            }
          } else {
            console.error(TAG, 'byteBuffer is null');
          }

          nextImage.release().then(() => {
            console.info(TAG, 'Image release done');
          }).catch((error: BusinessError) => {
            console.error(TAG, `Release failed! Code ${error.code}, message: ${error.message}`);
          });

          console.info(TAG, 'Image process done');
        });
      });
    });
  }
}