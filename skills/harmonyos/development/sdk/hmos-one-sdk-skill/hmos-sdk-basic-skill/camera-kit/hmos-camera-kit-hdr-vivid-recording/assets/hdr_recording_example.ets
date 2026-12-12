import { camera } from '@kit.CameraKit';
import { colorSpaceManager } from '@kit.ArkGraphics2D';
import { BusinessError } from '@kit.BasicServicesKit';
import { media } from '@kit.MediaKit';
import { common } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { fileIo } from '@kit.CoreFileKit';

const TAG: string = 'HdrRecordingExample';

function getPreviewProfile(previewProfiles: Array<camera.Profile>, size: camera.Size): camera.Profile | undefined {
  let previewProfile: camera.Profile | undefined = previewProfiles.find((profile: camera.Profile) => {
    return profile.format === camera.CameraFormat.CAMERA_FORMAT_YCRCB_P010 &&
      profile.size.width === size.width && profile.size.height === size.height;
  });
  return previewProfile;
}

function getVideoProfile(videoProfiles: Array<camera.VideoProfile>, size: camera.Size): camera.VideoProfile | undefined {
  let videoProfile: camera.VideoProfile | undefined = videoProfiles.find((profile: camera.VideoProfile) => {
    return profile.format === camera.CameraFormat.CAMERA_FORMAT_YCRCB_P010 &&
      profile.size.width === size.width && profile.size.height === size.height;
  });
  return videoProfile;
}

function isVideoStabilizationModeSupported(session: camera.VideoSession, mode: camera.VideoStabilizationMode): boolean {
  let isSupported: boolean = false;
  try {
    isSupported = session.isVideoStabilizationModeSupported(mode);
  } catch (error) {
    // 失败返回错误码error.code并处理
    let err = error as BusinessError;
    console.error(`${TAG}: isVideoStabilizationModeSupported failed. code: ${err.code}`);
  }
  return isSupported;
}

function setVideoStabilizationMode(session: camera.VideoSession): void {
  let mode: camera.VideoStabilizationMode = camera.VideoStabilizationMode.AUTO;
  // 查询是否支持视频防抖
  let isSupported: boolean = isVideoStabilizationModeSupported(session, mode);
  if (isSupported) {
    console.info(`${TAG}: setVideoStabilizationMode: ${mode}`);
    // 设置视频防抖
    try {
      session.setVideoStabilizationMode(mode);
    } catch (error) {
      // 失败返回错误码error.code并处理
      let err = error as BusinessError;
      console.error(`${TAG}: setVideoStabilizationMode failed. code: ${err.code}`);
    }
    let activeMode = session.getActiveVideoStabilizationMode();
    console.info(`${TAG}: activeVideoStabilizationMode: ${activeMode}`);
  } else {
    console.info(`${TAG}: videoStabilizationMode: ${mode} is not supported`);
  }
}

function getSupportedColorSpaces(session: camera.VideoSession): Array<colorSpaceManager.ColorSpace> {
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = [];
  try {
    colorSpaces = session.getSupportedColorSpaces();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: getSupportedColorSpaces failed. code: ${err.code}`);
  }
  return colorSpaces;
}

function setColorSpaceBeforeCommitConfig(session: camera.VideoSession, isHdr: boolean): void {
  let colorSpace: colorSpaceManager.ColorSpace = isHdr
    ? colorSpaceManager.ColorSpace.BT2020_HLG_LIMIT
    : colorSpaceManager.ColorSpace.BT709_LIMIT;
  let colorSpaces: Array<colorSpaceManager.ColorSpace> = getSupportedColorSpaces(session);
  let isSupportedColorSpaces = colorSpaces.indexOf(colorSpace) >= 0;
  if (isSupportedColorSpaces) {
    console.info(`${TAG}: setColorSpace: ${colorSpace}`);
    try {
      session.setColorSpace(colorSpace);
    } catch (error) {
      // 失败返回错误码error.code并处理
      let err = error as BusinessError;
      console.error(`${TAG}: setColorSpace failed. code: ${err.code}`);
    }
    let activeColorSpace: colorSpaceManager.ColorSpace = session.getActiveColorSpace();
    console.info(`${TAG}: activeColorSpace: ${activeColorSpace}`);
  } else {
    console.info(`${TAG}: colorSpace: ${colorSpace} is not supported`);
  }
}

async function cameraHdrRecordingCase(context: common.Context, surfaceId: string): Promise<void> {
  // 创建CameraManager对象
  let cameraManager: camera.CameraManager = camera.getCameraManager(context);
  if (!cameraManager) {
    console.error(`${TAG}: camera.getCameraManager error`);
    return;
  }

  // 监听相机状态变化
  cameraManager.on('cameraStatus', (err: BusinessError, cameraStatusInfo: camera.CameraStatusInfo) => {
    if (err !== undefined && err.code !== 0) {
      console.error(`${TAG}: cameraStatus error code: ${err.code}`);
      return;
    }
    console.info(`${TAG}: camera: ${cameraStatusInfo.camera.cameraId}, status: ${cameraStatusInfo.status}`);
  });

  // 获取相机列表
  let cameraArray: Array<camera.CameraDevice> = [];
  try {
    cameraArray = cameraManager.getSupportedCameras();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: getSupportedCameras failed. code: ${err.code}`);
  }
  if (cameraArray.length <= 0) {
    console.error(`${TAG}: no cameras available`);
    return;
  }

  // 获取支持的模式类型
  let sceneModes: Array<camera.SceneMode> = cameraManager.getSupportedSceneModes(cameraArray[0]);
  let isSupportVideoMode: boolean = sceneModes.indexOf(camera.SceneMode.NORMAL_VIDEO) >= 0;
  if (!isSupportVideoMode) {
    console.error(`${TAG}: video mode not supported`);
    return;
  }

  // 获取相机设备支持的输出流能力
  let cameraOutputCap: camera.CameraOutputCapability =
    cameraManager.getSupportedOutputCapability(cameraArray[0], camera.SceneMode.NORMAL_VIDEO);
  if (!cameraOutputCap) {
    console.error(`${TAG}: getSupportedOutputCapability error`);
    return;
  }

  let previewProfilesArray: Array<camera.Profile> = cameraOutputCap.previewProfiles;
  if (!previewProfilesArray || previewProfilesArray.length === 0) {
    console.error(`${TAG}: previewProfilesArray is empty`);
    return;
  }

  let videoProfilesArray: Array<camera.VideoProfile> = cameraOutputCap.videoProfiles;
  if (!videoProfilesArray || videoProfilesArray.length === 0) {
    console.error(`${TAG}: videoProfilesArray is empty`);
    return;
  }

  // videoProfile的宽高需要与AVRecorderProfile的宽高保持一致，并且需要使用AVRecorderProfile所支持的宽高
  let videoSize: camera.Size = { width: 1920, height: 1080 };
  let previewProfile: camera.Profile | undefined = getPreviewProfile(previewProfilesArray, videoSize);
  if (!previewProfile) {
    videoSize = { width: 640, height: 480 };
    previewProfile = getPreviewProfile(previewProfilesArray, videoSize);
    if (!previewProfile) {
      console.error(`${TAG}: previewProfile not found`);
      return;
    }
  }

  let videoProfile: camera.VideoProfile | undefined = getVideoProfile(videoProfilesArray, videoSize);
  if (!videoProfile) {
    console.error(`${TAG}: videoProfile not found`);
    return;
  }

  // 配置参数以实际硬件设备支持的范围为准
  let aVRecorderProfile: media.AVRecorderProfile = {
    audioBitrate: 48000,
    audioChannels: 2,
    audioCodec: media.CodecMimeType.AUDIO_AAC,
    audioSampleRate: 48000,
    fileFormat: media.ContainerFormatType.CFT_MPEG_4,
    videoBitrate: 2000000,
    videoCodec: media.CodecMimeType.VIDEO_HEVC,
    videoFrameWidth: videoSize.width,
    videoFrameHeight: videoSize.height,
    videoFrameRate: 30,
    isHdr: true
  };

  let options: photoAccessHelper.CreateOptions = { title: Date.now().toString() };
  let accessHelper: photoAccessHelper.PhotoAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
  let videoUri: string = await accessHelper.createAsset(photoAccessHelper.PhotoType.VIDEO, 'mp4', options);
  let file: fileIo.File = fileIo.openSync(videoUri, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);

  let aVRecorderConfig: media.AVRecorderConfig = {
    audioSourceType: media.AudioSourceType.AUDIO_SOURCE_TYPE_MIC,
    videoSourceType: media.VideoSourceType.VIDEO_SOURCE_TYPE_SURFACE_YUV,
    profile: aVRecorderProfile,
    url: `fd://${file.fd.toString()}`, // 文件需先由调用者创建，赋予读写权限，将文件fd传给此参数，eg.fd://45--file:///data/media/01.mp4
    rotation: 0, // 合理值0、90、180、270，非合理值prepare接口将报错
    location: { latitude: 30, longitude: 130 }
  };

  let avRecorder: media.AVRecorder | undefined = undefined;
  try {
    avRecorder = await media.createAVRecorder();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: createAVRecorder failed. code: ${err.code}`);
  }
  if (avRecorder === undefined) {
    console.error(`${TAG}: avRecorder is undefined`);
    return;
  }

  try {
    await avRecorder.prepare(aVRecorderConfig);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: prepare failed. code: ${err.code}`);
    return;
  }

  let videoSurfaceId: string | undefined = undefined; // 该surfaceID用于传递给相机接口创建videoOutput
  try {
    videoSurfaceId = await avRecorder.getInputSurface();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: getInputSurface failed. code: ${err.code}`);
    return;
  }
  if (videoSurfaceId === undefined) {
    console.error(`${TAG}: videoSurfaceId is undefined`);
    return;
  }

  // 创建VideoOutput对象
  let videoOutput: camera.VideoOutput | undefined = undefined;
  try {
    videoOutput = cameraManager.createVideoOutput(videoProfile, videoSurfaceId);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: createVideoOutput failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 监听视频输出错误信息
  videoOutput.on('error', (error: BusinessError) => {
    console.error(`${TAG}: videoOutput error code: ${error.code}`);
  });

  // 创建会话
  let videoSession: camera.VideoSession | undefined = undefined;
  try {
    videoSession = cameraManager.createSession(camera.SceneMode.NORMAL_VIDEO) as camera.VideoSession;
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: createSession failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 监听session错误信息
  videoSession.on('error', (error: BusinessError) => {
    console.error(`${TAG}: videoSession error code: ${error.code}`);
  });

  // 开始配置会话
  try {
    videoSession.beginConfig();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: beginConfig failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 创建相机输入流
  let cameraInput: camera.CameraInput | undefined = undefined;
  try {
    cameraInput = cameraManager.createCameraInput(cameraArray[0]);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: createCameraInput failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 监听cameraInput错误信息
  let cameraDevice: camera.CameraDevice = cameraArray[0];
  cameraInput.on('error', cameraDevice, (error: BusinessError) => {
    console.error(`${TAG}: cameraInput error code: ${error.code}`);
  });

  // 打开相机
  try {
    await cameraInput.open();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: cameraInput.open failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 向会话中添加相机输入流
  try {
    videoSession.addInput(cameraInput);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: addInput failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 创建预览输出流，其中参数 surfaceId 参考下面 XComponent 组件，预览流为XComponent组件提供的surface
  let previewOutput: camera.PreviewOutput | undefined = undefined;
  try {
    previewOutput = cameraManager.createPreviewOutput(previewProfile, surfaceId);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: createPreviewOutput failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 向会话中添加预览输出流
  try {
    videoSession.addOutput(previewOutput);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: addOutput(previewOutput) failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 向会话中添加录像输出流
  try {
    videoSession.addOutput(videoOutput);
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: addOutput(videoOutput) failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 设置色彩空间
  setColorSpaceBeforeCommitConfig(videoSession, true);

  // 提交会话配置
  try {
    await videoSession.commitConfig();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: commitConfig failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 设置视频防抖
  setVideoStabilizationMode(videoSession);

  // 启动会话
  try {
    await videoSession.start();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: session.start failed. code: ${JSON.stringify(err)}`);
    return;
  }

  // 启动录像输出流
  videoOutput.start((err: BusinessError) => {
    if (err) {
      console.error(`${TAG}: videoOutput.start failed. code: ${JSON.stringify(err)}`);
      return;
    }
    console.info(`${TAG}: video output started`);
  });

  // 开始录像
  try {
    await avRecorder.start();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: avRecorder.start failed. code: ${JSON.stringify(err)}`);
    return;
  }

  await new Promise<void>(resolve => setTimeout(resolve, 5000));

  // 停止录像输出流
  videoOutput.stop((err: BusinessError) => {
    if (err) {
      console.error(`${TAG}: videoOutput.stop failed. code: ${JSON.stringify(err)}`);
      return;
    }
    console.info(`${TAG}: video output stopped`);
  });

  // 停止录像
  try {
    await avRecorder.stop();
  } catch (error) {
    let err = error as BusinessError;
    console.error(`${TAG}: avRecorder.stop failed. code: ${JSON.stringify(err)}`);
  }

  // 停止当前会话
  await videoSession.stop();
  // 关闭文件
  fileIo.closeSync(file);
  // 释放相机输入流
  await cameraInput.close();
  // 释放预览输出流
  await previewOutput.release();
  // 释放录像输出流
  await videoOutput.release();
  // 释放会话
  await videoSession.release();
  // 会话置空
  videoSession = undefined;

  console.info(`${TAG}: HDR recording completed`);
}

export { cameraHdrRecordingCase };
