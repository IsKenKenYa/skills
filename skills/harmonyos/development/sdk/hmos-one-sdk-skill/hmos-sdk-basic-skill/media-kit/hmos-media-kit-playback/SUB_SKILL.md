---
name: hmos-media-kit-playback
description: 使用AVPlayer实现音视频端到端播放全流程，覆盖音频播放、视频播放、流媒体(HLS/DASH/HTTP)播放、播放URL设置、视频外挂字幕五大场景，支持本地与网络资源，单应用最多16实例，最大文件200MB，适用于音乐播放、视频点播、直播、在线教育、多语言字幕场景
---

# 使用AVPlayer播放音视频技能

## 功能描述

本技能基于HarmonyOS Media Kit的AVPlayer组件，提供端到端播放原始媒体资源的完整开发能力。AVPlayer是HarmonyOS提供的播放管理类，用于管理和播放音视频媒体资源。

**核心能力**：
- 创建和管理AVPlayer实例，按状态机规范驱动播放全流程
- 设置播放资源：支持网络URL（HTTP/HTTPS/HLS/DASH）、本地fd、文件描述符、MediaSource自定义头域、流式数据源
- 播放控制：播放、暂停、跳转、停止、倍速、音量、循环、缩放模式
- 事件监听：状态变化、错误、时长、进度、缓冲、音频焦点、字幕更新
- 流媒体高级功能：HLS码率自适应切换、DASH音视频轨道选择
- 视频外挂字幕：加载SRT格式字幕并监听字幕更新事件
- 资源回收：reset重置更换资源、release销毁实例

**支持格式**：
- 音频：m4a、aac、mp3、ogg、wav、flac、amr、ape
- 视频：mp4、mkv、mpeg-ts
- 流媒体协议：HLS（m3u8，点播+直播）、DASH（mpd，点播）、HTTP/HTTPS（点播）、HTTP-FLV（点播+直播）

**状态机**：idle → initialized → prepared → playing/paused/completed → stopped → released，异常进入error状态。通过state属性主动获取，或on('stateChange')监听。

## 使用场景

### 触发词
- "AVPlayer播放"、"播放音频"、"播放视频"、"播放音乐"
- "流媒体播放"、"HLS播放"、"DASH播放"、"m3u8播放"
- "设置播放URL"、"设置HTTP请求头"
- "码率切换"、"音视频轨道选择"
- "添加视频字幕"、"外挂字幕"、"SRT字幕"
- "音频焦点"、"后台播放"

### 能做
- 播放本地音频文件（应用沙箱路径、fd、Raw资源）
- 播放网络音视频资源（HTTP/HTTPS/HLS协议）
- 播放流媒体点播和直播（HLS/DASH/HTTP-FLV）
- 通过MediaSource设置自定义HTTP请求头（User-Agent、Cookie、Referer）
- 通过本地m3u8文件播放在线流媒体资源
- 设置视频渲染窗口（surfaceId，基于XComponent）
- 动态切换HLS码率（setBitrate）和DASH轨道（selectTrack）
- 为视频添加SRT外挂字幕并实时显示字幕文本
- 控制播放状态（播放/暂停/跳转/停止）和参数（倍速/音量/循环/缩放）
- 处理音频焦点打断事件和缓冲状态
- 实现后台播放（配合AVSession和长时任务）

### 绝不做
- 不播放PCM音频数据（应使用AudioRenderer）
- 不处理超出200MB的媒体文件
- 不支持WebM格式（API version 11起已移除）
- 不在error状态下执行播放控制操作
- 不在播放过程中修改url属性
- 不将同一fd句柄传递给多个AVPlayer实例
- 不支持播放过程中动态切换字幕（仅播放前设置）
- 不支持ASS/SSA/VTT等非SRT格式字幕
- 不录制、编辑、转码、压缩音视频
- 不处理DRM许可证获取（仅播放DRM内容）

### 补充
- 网络播放需声明ohos.permission.INTERNET权限
- 后台播放需申请长时任务并接入AVSession
- 单应用创建的播放实例不超过16个，按需创建及时释放
- prepare()操作最长10秒，seek()间隔不少于500ms
- 直播场景duration和currentTime默认返回-1，不支持loop和seek
- API version 12起支持外挂字幕，API version 14起细化网络错误码
- API version 23起播放音频时会跳过静音帧
- AVPlayer独占fd，播放期间不可被其他进程读写

## 调用规范和规则

### 输入约束
- 文件大小：最大200MB
- URL长度：不超过2048字符
- URL格式：HTTP/HTTPS（http(s)://xxx）、HLS（http(s)://xxx.m3u8）、DASH（http(s)://xxx.mpd）、fd（fd://xx）
- Raw文件：必须位于resources/rawfile目录
- 沙箱文件：必须位于应用沙箱路径内
- HTTP请求头：键值对Record<string, string>格式
- PlaybackStrategy：preferredWidth/Height为正整数像素，preferredBufferDuration为1-30秒
- 字幕文件：仅SRT格式，建议不超过1MB，预置在resources/rawfile
- surfaceId：从XComponent获取的有效字符串

### 执行约束
- 状态机调用顺序：idle → initialized → prepared → playing/paused/completed → stopped → released
- 必须在idle状态下设置监听事件（stateChange、error），设置资源前完成
- url/fdSrc/dataSrc只在idle状态设置
- surfaceId在initialized状态初始化，prepared/playing/paused等状态可重新设置
- audioRendererInfo只在initialized状态、第一次prepare()前设置
- loop/videoScaleType/audioInterruptMode在prepared/playing/paused/completed状态设置
- HLS码率切换：prepared/playing/paused/completed状态
- DASH轨道切换：播放过程中
- 字幕设置：idle或initialized状态，先设置视频源再设置字幕
- API调用间隔：建议至少100ms

### 内容约束
- 禁止跨状态调用API（如idle状态直接调用play）
- 禁止忽略error状态，必须调用reset()或release()处理
- 禁止使用eval、exec等高危函数
- 禁止硬编码敏感信息（API密钥、DRM许可证）
- 禁止同时创建超过16个AVPlayer实例
- 禁止在播放期间访问被AVPlayer占用的fd
- 字幕文本每条建议不超过100字符

### 降级约束
- 网络失败：播放器30秒内自动重试最多10次，超限后上报错误码，建议提供重试按钮
- 弱网卡顿：播放器自动缓冲，应用监听bufferingUpdate显示加载进度，可切换低码率
- 格式不支持：上报5400106，提示用户更换播放源
- 权限不足：上报201，引导用户申请INTERNET权限
- 内存不足：上报5400101，释放未使用的AVPlayer实例
- 服务死亡：上报5400105，释放并重新创建播放器
- 字幕加载失败：降级为无字幕播放，记录错误日志
- API版本过低（<12）：提示不支持外挂字幕功能

## 调用流程和步骤

### 步骤1：创建AVPlayer实例并设置监听

**前置校验**：导入MediaKit模块；确认权限已申请（网络播放需INTERNET）；确认实例数未超16个。

```typescript
import { media } from '@kit.MediaKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { audio } from '@kit.AudioKit';

let avPlayer: media.AVPlayer | null = null;

async function createAVPlayerWithListeners(): Promise<media.AVPlayer> {
  const player = await media.createAVPlayer();
  // 必要事件：stateChange - 监听状态机切换
  player.on('stateChange', async (state: string, reason: media.StateChangeReason) => {
    console.info(`State changed to: ${state}, reason: ${reason}`);
    switch (state) {
      case 'idle': console.info('Ready to set resource'); break;
      case 'initialized':
        // 视频播放时在此设置surfaceId，然后调用prepare()
        if (surfaceId) { player.surfaceId = surfaceId; }
        await player.prepare();
        break;
      case 'prepared': await player.play(); break;
      case 'playing': console.info('Playing'); break;
      case 'paused': console.info('Paused'); break;
      case 'completed': console.info('Completed'); break;
      case 'stopped': console.info('Stopped'); break;
      case 'released': console.info('Released'); break;
      case 'error': await player.reset(); break;
    }
  });
  // 必要事件：error - 监听错误信息
  player.on('error', (error: BusinessError) => {
    console.error(`Error: code=${error.code}, message=${error.message}`);
  });
  // 可选事件
  player.on('durationUpdate', (d: number) => console.info(`Duration: ${d}ms`));
  player.on('timeUpdate', (t: number) => console.info(`Time: ${t}ms`));
  player.on('seekDone', (t: number) => console.info(`Seek done: ${t}ms`));
  player.on('speedDone', (s: number) => console.info(`Speed: ${s}`));
  player.on('volumeChange', (v: number) => console.info(`Volume: ${v}`));
  player.on('bufferingUpdate', (type: media.BufferingInfoType, val: number) => {
    console.info(`Buffering: type=${type}, value=${val}`);
  });
  player.on('audioInterrupt', (info: audio.InterruptEvent) => {
    console.info(`Audio interrupt: ${info.eventType}`);
  });
  return player;
}

avPlayer = await createAVPlayerWithListeners();
```

### 步骤2：设置播放资源

根据场景选择资源设置方式。

**网络资源（HTTP/HTTPS/HLS）**：
```typescript
// 简单URL设置，AVPlayer进入initialized状态
avPlayer.url = 'https://example.com/video.mp4';
// HLS直播/点播
avPlayer.url = 'https://example.com/live/index.m3u8';
```

**MediaSource设置自定义HTTP请求头**：
```typescript
const headers: Record<string, string> = {
  "User-Agent": "MyApp/1.0",
  "Cookie": "session_id=abc123",
  "Referer": "https://example.com"
};
const mediaSource: media.MediaSource = media.createMediaSourceWithUrl(
  'https://example.com/stream.m3u8', headers
);
const playbackStrategy: media.PlaybackStrategy = {
  preferredWidth: 1920, preferredHeight: 1080,
  preferredBufferDuration: 10, preferredHdr: false
};
await avPlayer.setMediaSource(mediaSource, playbackStrategy);
```

**本地沙箱文件（fd路径）**：
```typescript
import { fileIo as fs } from '@kit.CoreFileKit';
const path = `${context.filesDir}/audio.mp3`;
const file = await fs.open(path, fs.OpenMode.READ_ONLY);
avPlayer.url = `fd://${file.fd}`; // 播放期间保持fd打开
```

**Raw资源（文件描述符）**：
```typescript
const rawFd = await context.resourceManager.getRawFd('video.mp4');
avPlayer.fdSrc = { fd: rawFd.fd, offset: rawFd.offset, length: rawFd.length };
```

**本地m3u8播放在线流媒体**：
```typescript
const fdUrl = `fd://${rawFd.fd}?offset=${rawFd.offset}&size=${rawFd.length}`;
const ms = media.createMediaSourceWithUrl(fdUrl, headers);
ms.setMimeType(media.AVMimeTypes.APPLICATION_M3U8);
await avPlayer.setMediaSource(ms, { preferredBufferDuration: 20 });
```

### 步骤3：设置视频渲染窗口（视频播放必需）

**前置校验**：AVPlayer已进入initialized状态；已通过XComponent获取有效surfaceId。

```typescript
import { XComponentController } from '@kit.ArkUI';
const xComponentController = new XComponentController();
let surfaceId: string = '';

// XComponent组件配置
XComponent({ id: 'videoPlayer', type: 'surface', controller: xComponentController })
  .onLoad(() => {
    surfaceId = xComponentController.getXComponentSurfaceId();
    if (avPlayer.state === 'initialized') {
      avPlayer.surfaceId = surfaceId;
    }
  })
  .width('100%').height('300vp');
```

### 步骤4：设置音频渲染信息（可选）

**说明**：在initialized状态、第一次prepare()前设置。纯音频默认STREAM_USAGE_MUSIC，含视频默认STREAM_USAGE_MOVIE。

```typescript
if (avPlayer.state === 'initialized') {
  avPlayer.audioRendererInfo = {
    usage: audio.StreamUsage.STREAM_USAGE_MUSIC,
    rendererFlags: 0
  };
}
```

### 步骤5：添加视频外挂字幕（可选，API 12+）

**说明**：仅在视频播放前设置，支持SRT格式，同时只能加载1个字幕文件。先设置视频源，再设置字幕。

```typescript
// 设置视频源后加载字幕
const subtitleFd = await context.resourceManager.getRawFd('subtitle.srt');
await avPlayer.addSubtitleFromFd(subtitleFd.fd, subtitleFd.offset, subtitleFd.length);

// 注册字幕更新监听
avPlayer.on('subtitleUpdate', (info: media.SubtitleInfo) => {
  if (info) {
    console.info(`Subtitle: text=${info.text}, start=${info.startTime}ms, duration=${info.duration}ms`);
  }
});
```

### 步骤6：准备播放

**前置校验**：已进入initialized状态；视频已设置surfaceId。

```typescript
await avPlayer.prepare();
console.info(`Duration: ${avPlayer.duration}ms, size: ${avPlayer.width}x${avPlayer.height}`);
// 可选：设置播放参数
avPlayer.loop = false;
avPlayer.videoScaleType = media.VideoScaleType.VIDEO_SCALE_TYPE_FIT;
avPlayer.audioInterruptMode = audio.InterruptMode.SHARE_MODE;
```

### 步骤7：播放控制

```typescript
// 播放（prepared/paused/completed状态）
await avPlayer.play();
// 暂停（playing状态）
await avPlayer.pause();
// 跳转（prepared/playing/paused/completed状态，单位毫秒）
await avPlayer.seek(10000, media.SeekMode.SEEK_PREV_SYNC);
// 设置倍速
await avPlayer.setSpeed(media.PlaybackSpeed.SPEED_2_00_X);
// 设置音量（0.0-1.0）
await avPlayer.setVolume(0.8);
// 停止（prepared/playing/paused/completed状态）
await avPlayer.stop();
```

### 步骤8：HLS码率切换与DASH轨道选择

**HLS码率切换**：
```typescript
// 监听可用码率列表
avPlayer.on('availableBitrates', (bitrates: Array<number>) => {
  console.info(`Available bitrates: ${bitrates}`);
});
avPlayer.on('bitrateDone', (bitrate: number) => {
  console.info(`Bitrate switched to: ${bitrate}`);
});
// 切换码率（prepared/playing/paused/completed状态）
await avPlayer.setBitrate(96000);
// 弱网切换最低码率
const lowest = Math.min(...availableBitrates);
await avPlayer.setBitrate(lowest);
```

**DASH音视频轨道选择**：
```typescript
avPlayer.on('trackChange', (index: number, isSelected: boolean) => {
  console.info(`Track ${index} changed, selected: ${isSelected}`);
});
// 获取轨道信息
const tracks: Array<media.MediaDescription> = await avPlayer.getTrackDescription();
for (const track of tracks) {
  const idx = track[media.MediaDescriptionKey.MD_KEY_TRACK_INDEX];
  const type = track[media.MediaDescriptionKey.MD_KEY_TRACK_TYPE];
  const w = track[media.MediaDescriptionKey.MD_KEY_WIDTH];
  const h = track[media.MediaDescriptionKey.MD_KEY_HEIGHT];
  if (type === media.MediaType.MEDIA_TYPE_VID && w === 1920 && h === 1080) {
    await avPlayer.selectTrack(parseInt(idx?.toString() || '0'));
  }
}
// 取消选择恢复自适应
await avPlayer.deselectTrack(trackIndex);
```

### 步骤9：错误处理

```typescript
function handlePlaybackError(error: BusinessError): void {
  switch (error.code) {
    case 201: console.error('Permission denied, grant INTERNET'); break;
    case 401: console.error('Parameter error'); break;
    case 801: console.error('Capability not supported'); break;
    case 5400101: console.error('No memory, release unused players'); break;
    case 5400102: console.error('Operation not allowed, check state'); break;
    case 5400103: console.error('IO error, network abnormal'); break;
    case 5400104: console.error('Timeout'); break;
    case 5400105: console.error('Service died, recreate player'); break;
    case 5400106: console.error('Unsupported format'); break;
    case 5411001: console.error('Host not found'); break;
    case 5411002: console.error('Connection timeout'); break;
    case 5411003: console.error('Network abnormal'); break;
    case 5411004: console.error('Network unavailable'); break;
    case 5411007: console.error('Resource not found (404)'); break;
    case 5411009: console.error('SSL connection failed'); break;
    default: console.error(`Unknown error: ${error.code}`); break;
  }
  if (avPlayer && avPlayer.state === 'error') {
    avPlayer.reset().catch(() => avPlayer?.release());
  }
}
```

### 步骤10：重置与释放资源

```typescript
// 重置：更换播放资源，回到idle状态（非released状态均可调用）
await avPlayer.reset();
avPlayer.url = newUrl; // 设置新资源

// 释放：销毁实例（任何状态均可调用），退出时必须调用
avPlayer.off('stateChange');
avPlayer.off('error');
await avPlayer.release();
avPlayer = null;
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限校验失败 | 在module.json5声明ohos.permission.INTERNET |
| 401 | 参数校验失败 | 检查URL格式、参数类型和取值范围 |
| 801 | 能力不支持 | 检查设备API版本是否支持 |
| 5400101 | 内存不足 | 释放未使用的AVPlayer实例 |
| 5400102 | 操作不允许 | 检查当前状态，按状态机规范调用 |
| 5400103 | 数据流异常 | 检查网络连接和资源有效性 |
| 5400104 | 操作超时 | 检查网络响应，稍后重试 |
| 5400105 | 服务死亡 | 释放并重新创建AVPlayer |
| 5400106 | 不支持的格式 | 使用支持的格式（mp4/mkv/mpeg-ts/m4a/mp3等） |
| 5400107 | 音频焦点被抢占 | 监听audioInterrupt事件处理 |
| 5410002 | 不支持连续跳转 | 使用其他Seek模式 |
| 5411001 | 找不到主机 | 检查域名是否正确 |
| 5411002 | 连接超时 | 检查网络连接 |
| 5411003 | 网络异常 | 检查网络稳定性 |
| 5411004 | 网络不可用 | 检查网络设置 |
| 5411005 | 无访问权限 | 检查服务器权限要求 |
| 5411007 | 资源未找到(404) | 更换有效的播放源URL |
| 5411009 | SSL连接失败 | 检查证书配置 |
| 5411010 | 服务端证书不可信 | 检查证书信任链 |

## 编译和修复问题

### 依赖声明
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.INTERNET" }
    ]
  }
}
```

### 环境要求
- HarmonyOS API version：最低9（基础功能），12+（流媒体完整功能/外挂字幕），14+（细化网络错误码）
- DevEco Studio：3.1及以上
- 设备支持：SystemCapability.Multimedia.Media.AVPlayer

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.MediaKit'
```
解决：确保项目API版本配置正确，MediaKit为系统Kit无需额外安装。

**问题2：权限未声明导致网络播放失败**
```
Error: Permission denied (201)
```
解决：在module.json5的requestPermissions中添加ohos.permission.INTERNET。

**问题3：surfaceId获取失败导致视频无画面**
解决：确保XComponent类型为SURFACE，在onLoad回调中获取surfaceId，在initialized状态设置。

**问题4：状态机调用顺序错误**
```
Error: Operation not allowed (5400102)
```
解决：检查当前状态，按idle → initialized → prepared → playing顺序调用。

**问题5：addSubtitleFromFd接口不存在**
解决：外挂字幕功能从API 12开始支持，确认compileSdkVersion >= 12。

## 常见问题与解决方法

### Q1：如何选择播放URL设置方式？
- 简单HTTP/HTTPS：直接使用avPlayer.url
- 需自定义HTTP请求头：使用createMediaSourceWithUrl + setMediaSource
- 本地m3u8播放在线流：fd路径 + setMimeType(APPLICATION_M3U8)
- Raw文件：使用fdSrc属性
- 沙箱文件：使用fd://路径设置url

### Q2：播放网络资源失败？
- 检查module.json5是否申请ohos.permission.INTERNET权限
- 验证URL格式正确（http/https开头）
- 检查网络连接是否正常
- 监听error事件获取错误码定位问题

### Q3：HLS如何实现自适应码率切换？
- 监听availableBitrates事件获取可用码率列表
- 调用setBitrate手动切换到目标码率
- 监听bitrateDone事件确认切换完成
- 弱网环境切换到最低码率

### Q4：DASH如何选择特定音视频轨道？
- 调用getTrackDescription获取所有轨道信息
- 根据MD_KEY_WIDTH/HEIGHT筛选目标轨道
- 调用selectTrack选择指定轨道索引
- 调用deselectTrack恢复自适应切换

### Q5：如何实现后台播放？
- 接入AVSession媒体会话服务
- 申请长时任务权限（ohos.permission.KEEP_BACKGROUND_RUNNING）
- 监听audioInterrupt事件处理音频焦点
- 参考AVSession开发指导

### Q6：播放器进入error状态如何处理？
- 监听stateChange事件检测error状态
- 调用reset()尝试重置回到idle状态
- reset()失败则调用release()销毁重建
- 记录错误码日志便于排查

### Q7：如何为视频添加外挂字幕？
- 确认系统API版本>=12
- 将SRT字幕文件预置在resources/rawfile目录
- 先设置视频源，再调用addSubtitleFromFd加载字幕
- 注册on('subtitleUpdate')监听字幕文本更新
- 当前仅支持播放前设置，不支持播放中动态切换

### Q8：播放过程中卡顿缓冲如何处理？
- 监听bufferingUpdate事件显示加载进度
- HLS场景实现低码率自动切换策略
- 增大PlaybackStrategy.preferredBufferDuration
- 提示用户切换更好的网络环境

## 输出结果报告

```json
{
  "status": "success",
  "playerState": "playing",
  "duration": 180000,
  "currentTime": 15000,
  "videoWidth": 1920,
  "videoHeight": 1080,
  "currentBitrate": 96000,
  "bufferingPercent": 100,
  "subtitleLoaded": true,
  "apiUsed": [
    "media.createAVPlayer",
    "avPlayer.on('stateChange')",
    "avPlayer.on('error')",
    "avPlayer.url",
    "avPlayer.surfaceId",
    "avPlayer.prepare",
    "avPlayer.play"
  ],
  "errors": []
}
```

## 参考文档

- [AVPlayer API参考](references/arkts-apis-media-avplayer.md)
- [AVPlayerState状态机类型](references/arkts-apis-media-t.md)
- [AVErrorCode与枚举类型](references/arkts-apis-media-e.md)
- [createAVPlayer函数参考](references/arkts-apis-media-f.md)
- [MediaSource接口参考](references/arkts-apis-media-mediasource.md)
- [流媒体播放开发指南](references/streaming-media-playback-development-guide.md)
- [播放URL设置方法指南](references/playback-url-setting-method.md)
- [视频外挂字幕开发指南](references/video-subtitle-guide.md)

## 完整示例代码

- [音频播放完整示例](assets/avplayer_audio_playback.ets)
- [流媒体播放完整示例](assets/streaming-media-player-complete.ets)
- [视频播放示例](assets/video-player-example.ets)
- [HLS播放与MediaSource示例](assets/example_hls_playback.ets)
- [视频外挂字幕示例](assets/video_subtitle_example.ets)
- [SRT字幕文件示例](assets/test1.srt)
