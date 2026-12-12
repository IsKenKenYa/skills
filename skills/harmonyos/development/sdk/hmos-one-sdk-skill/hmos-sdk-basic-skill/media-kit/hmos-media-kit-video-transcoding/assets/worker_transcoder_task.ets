import { worker, workerPort } from '@kit.ArkTS';
import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { common, sendableContextManager } from '@kit.AbilityKit';
import { SendableObject } from '../util/SendableObject';

// Worker线程中执行转码逻辑：API调用顺序 create -> setFdSrc/fdDst -> prepare -> start -> pause/resume -> release
async function doSome(context: common.Context) {
  console.info(`doSome in`);
  try {
    // 创建AVTranscoder实例
    let transcoder = await media.createAVTranscoder();
    
    // 转码完成回调：必须调用release()释放资源后才能操作输出文件
    transcoder.on('complete', async () => {
      console.info(`transcode complete`);
      await transcoder?.release();
      if (transcoder.fdDst != undefined) {
        fileIo.closeSync(transcoder.fdDst);
      }
      if (transcoder.fdSrc != undefined) {
        fileIo.closeSync(transcoder.fdSrc.fd);
      }
      workerPort.postMessage('complete');
    });
    
    // 错误回调：收到错误后必须release退出，不能继续转码
    transcoder.on('error', async (err: BusinessError) => {
      console.error(`transcode error: code=${err.code}, message=${err.message}`);
      await transcoder?.release();
      if (transcoder.fdDst != undefined) {
        fileIo.closeSync(transcoder.fdDst);
      }
      if (transcoder.fdSrc != undefined) {
        fileIo.closeSync(transcoder.fdSrc.fd);
      }
    });
    
    // 进度更新回调（所有回调必须在prepare之前设置）
    transcoder.on('progressUpdate', (progress: number) => {
      console.info(`AVTranscoder progressUpdate = ${progress}`);
      workerPort.postMessage(progress);
    });
    
    try {
      // 设置源文件fd（rawfile资源）
      let fileDescriptor = await context.resourceManager.getRawFd('H264_AAC.mp4');
      transcoder.fdSrc = fileDescriptor;
    } catch (error) {
      console.error('Failed to get the file descriptor, please check the resource and path.');
    }
    
    // 设置目标文件fd（应用沙箱路径）
    let fdPath = context.filesDir + "/" + "VID_" + Date.parse(new Date().toString()) + ".mp4";
    let file = fileIo.openSync(fdPath, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
    let fd = file.fd;
    console.info(`file fd ${fd}`);
    transcoder.fdDst = file.fd;
    
    // 配置转码参数：封装格式MP4、音频编码AAC、视频编码AVC、视频码率200000
    let config: media.AVTranscoderConfig = {
      fileFormat: media.ContainerFormatType.CFT_MPEG_4,
      audioCodec: media.CodecMimeType.AUDIO_AAC,
      videoCodec: media.CodecMimeType.VIDEO_AVC,
      videoBitrate: 200000,
    };
    
    // prepare必须在start之前调用
    await transcoder?.prepare(config);
    await transcoder?.start();
  } catch (e) {
    console.error(`transcode error: code = ` + e.code.toString() + `, message = ${JSON.stringify(e.message)}`);
  }
}

// Worker线程接收Sendable对象，通过convertToContext还原Context后执行转码
workerPort.onmessage = (e: MessageEvents) => {
  const sendableObject: SendableObject = e.data;
  const sendableContext: sendableContextManager.SendableContext =
    sendableObject.getSendableContext() as sendableContextManager.SendableContext;
  const context: common.Context =
    sendableContextManager.convertToContext(sendableContext) as common.Context;
  
  doSome(context);
  workerPort.postMessage('start end');
};