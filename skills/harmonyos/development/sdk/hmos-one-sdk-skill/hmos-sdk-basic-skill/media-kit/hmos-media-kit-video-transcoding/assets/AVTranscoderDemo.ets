import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';

export class AVTranscoderDemo {
  private avTranscoder: media.AVTranscoder | undefined = undefined;
  private currentProgress: number = 0;
  private context: Context | undefined;
  private outputFd: number | undefined = undefined;

  constructor(context: Context | undefined) {
    if (context != undefined) {
      this.context = context;
    }
  }

  getCurrentProgress(): number {
    console.info(`getCurrentProgress = ${this.currentProgress}`);
    return this.currentProgress;
  }

  async avTranscoderDemo(): Promise<void> {
    try {
      await this.startTranscoderingProcess();
      await this.pauseTranscoderingProcess();
      await this.resumeTranscoderingProcess();
    } catch (error) {
      console.error('转码演示失败:', error);
    }
  }

  async startTranscoderingProcess(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
      console.error('当前设备不支持AVTranscoder转码能力');
      return;
    }

    try {
      if (this.avTranscoder != undefined) {
        await this.avTranscoder.release();
        this.avTranscoder = undefined;
      }

      this.avTranscoder = await media.createAVTranscoder();
      console.info('AVTranscoder实例创建成功');

      if (this.avTranscoder != undefined) {
        this.avTranscoder.on('complete', async () => {
          console.info('AVTranscoder转码完成');
          await this.releaseTranscoderingProcess();
        });

        this.avTranscoder.on('error', (err: BusinessError) => {
          console.error(`AVTranscoder错误，错误码: ${err.code}, 错误信息: ${err.message}`);
          this.handleError(err.code);
        });

        this.avTranscoder.on('progressUpdate', (progress: number) => {
          console.info(`AVTranscoder转码进度: ${progress}%`);
          this.currentProgress = progress;
        });

        if (this.context != undefined) {
          // 源文件：rawfile资源
          let fileDescriptor = await this.context.resourceManager.getRawFd('H264_AAC.mp4');
          this.avTranscoder.fdSrc = fileDescriptor;
          console.info('源文件设置成功');

          // 目标文件：应用沙箱路径
          let outputFilePath = this.context.filesDir + '/output.mp4';
          let file = fileIo.openSync(outputFilePath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
          this.outputFd = file.fd;
          this.avTranscoder.fdDst = file.fd;
          console.info('目标文件设置成功');
        }

        let avConfig: media.AVTranscoderConfig = {
          audioBitrate: 100000,
          audioCodec: media.CodecMimeType.AUDIO_AAC,
          fileFormat: media.ContainerFormatType.CFT_MPEG_4,
          videoBitrate: 2000000,
          videoCodec: media.CodecMimeType.VIDEO_AVC,
          videoFrameWidth: 640,
          videoFrameHeight: 480,
        };

        await this.avTranscoder.prepare(avConfig);
        console.info('转码参数配置成功');

        await this.avTranscoder.start();
        console.info('转码开始');
      }
    } catch (error) {
      console.error('启动转码失败:', error);
      throw error;
    }
  }

  async pauseTranscoderingProcess(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
      return;
    }

    if (this.avTranscoder != undefined) {
      try {
        // 暂停（仅start后可调用）
        await this.avTranscoder.pause();
        console.info('转码已暂停');
      } catch (error) {
        console.error('暂停转码失败:', error);
        throw error;
      }
    }
  }

  async resumeTranscoderingProcess(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
      return;
    }

    if (this.avTranscoder != undefined) {
      try {
        // 恢复（仅pause后可调用）
        await this.avTranscoder.resume();
        console.info('转码已恢复');
      } catch (error) {
        console.error('恢复转码失败:', error);
        throw error;
      }
    }
  }

  async releaseTranscoderingProcess(): Promise<void> {
    if (!canIUse('SystemCapability.Multimedia.Media.AVTranscoder')) {
      return;
    }

    if (this.avTranscoder != undefined) {
      try {
        // 释放（complete事件后调用，释放后关闭fd）
        await this.avTranscoder.release();
        let lastFdDst = this.avTranscoder.fdDst;
        let lastFdSrc = this.avTranscoder.fdSrc;
        this.avTranscoder = undefined;
        console.info('转码实例已释放');

        if (lastFdDst != undefined) {
          fileIo.closeSync(lastFdDst);
          console.info('目标文件fd已关闭');
        }

        if (lastFdSrc != undefined) {
          console.info('源文件fd（rawfile）由系统管理，无需手动关闭');
        }
      } catch (error) {
        console.error('释放资源失败:', error);
      }
    }
  }

  private handleError(errorCode: number): void {
    switch (errorCode) {
      case 401:
        console.error('参数检查失败，请检查转码配置参数');
        break;
      case 5400101:
        console.error('内存不足，无法创建转码实例');
        break;
      case 5400102:
        console.error('操作不允许，请检查当前转码状态');
        break;
      case 5400103:
        console.error('IO错误，请检查文件路径和读写权限');
        break;
      case 5400104:
        console.error('操作超时');
        break;
      case 5400105:
        console.error('服务异常死亡，请释放资源后重试');
        break;
      case 5400106:
        console.error('不支持的格式，请检查视频编码格式');
        break;
      default:
        console.error('未知错误:', errorCode);
    }
  }
}