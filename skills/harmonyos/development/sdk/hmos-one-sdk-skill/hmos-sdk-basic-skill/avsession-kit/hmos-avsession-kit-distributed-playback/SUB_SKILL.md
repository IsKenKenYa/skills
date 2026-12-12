---
name: hmos-avsession-kit-distributed-playback
description: 实现音视频跨设备投播、扩展屏投播和通话设备切换能力，支持AVCastPicker/AVCastController组件及Cast+/DLNA协议，覆盖DRM在线资源投播、扩展屏UIAbility启动、通话音频输入输出设备切换；仅支持HarmonyOS 5.0.0+本端设备且远端需支持Cast+/DLNA协议，扩展屏需系统投屏后使用，通话场景需voice_call类型会话；适用于手机投屏到大屏设备、视频会议双屏互动、VOIP通话设备切换等场景
---

# 分布式媒体会话开发指导技能

## 功能描述

本技能涵盖HarmonyOS AVSession Kit提供的三大分布式媒体会话能力，通过统一的AVCastPicker投播组件和AVCastController投播控制器，实现音视频资源的跨设备流转、扩展屏双屏协作以及通话设备切换。

**子功能一：音视频跨设备投播**
通过AVCastPicker组件自动发现远端设备，使用AVCastController进行播放控制和状态监听，支持Cast+ Stream和DLNA协议，支持在线DRM资源投播，申请长时任务保证后台不冻结。

**子功能二：扩展屏投播**
在系统投屏建立虚拟扩展屏后，通过AVSession获取投屏设备信息，在扩展屏上启动UIAbility实现双屏协作，适用于视频会议、双屏互动等场景。

**子功能三：通话设备切换**
使用AVCastPicker和AVInputCastPicker组件，在VOIP通话场景中切换音频输出设备（扬声器、听筒、蓝牙）和输入设备（麦克风、蓝牙麦克风），支持默认样式和自定义样式。

## 使用场景

### 触发词
- "投播"、"投屏"、"跨设备播放"、"分布式播放"
- "扩展屏投播"、"双屏协作"、"虚拟扩展屏"
- "切换通话设备"、"AVCastPicker"、"AVInputCastPicker"
- "DRM投播"、"手机投屏到大屏"

### 能做
- 将音视频资源投播到HarmonyOS设备（2in1、智慧屏）及DLNA标准设备
- 实现投播播放控制（播放、暂停、调节进度、调节音量）和状态监听
- 支持在线DRM视频资源投播，处理许可证请求回调
- 获取系统扩展屏投播设备信息，在扩展屏启动UIAbility实现双屏协作
- 监听扩展屏设备连接和断开事件
- 实现通话音频输出/输入设备切换，支持默认和自定义样式
- 申请投播长时任务避免应用后台冻结

### 绝不做
- 不支持投播不支持Cast+/DLNA协议的设备
- 不支持未建立系统投屏的扩展屏场景（必须有系统发起的投屏）
- 不支持跨应用启动UIAbility到扩展屏（系统校验同一应用）
- 不支持非通话场景的设备切换（如音乐播放场景）
- 不直接操作远端设备的文件系统
- 不替代远端设备的播放器实现
- 不处理普通镜像投屏（扩展屏功能仅处理扩展屏模式）

### 补充
- 本端设备要求：HarmonyOS 5.0.0+手机/平板（投播），NEXT Developer Beta1+（扩展屏），API 10+（AVCastPicker），API 20+（AVInputCastPicker）
- 远端设备要求：HarmonyOS 5.0.0+的2in1、HarmonyOS 3.1+的智慧屏、支持DLNA的设备、支持Cast+/Miracast的设备
- 双端设备需打开蓝牙和WIFI并可访问网络
- 投播前需先接入系统播控中心的基础播控
- 投播期间需保持AVSession对象不被销毁
- 扩展屏默认镜像主屏内容，当虚拟扩展屏上有UIAbility绘制时会投屏该屏内容

## 调用规范和规则

### 输入约束
- 资源类型：音频（'audio'）或视频（'video'）
- 资源格式：支持在线资源（mediaUri）和本地资源（fdSrc）
- 会话类型：投播为'video'/'audio'，通话设备切换为'voice_call'/'video_call'
- Context类型：必须为UIAbilityContext
- 参数校验：assetId、title、mediaType为必填参数
- 扩展屏启动：bundleName和abilityName必须与主屏前台UIAbility属于同一应用

### 执行约束
- 投播连接建立耗时约5-10秒
- 获取扩展屏设备信息建议在5秒内完成
- 监听事件注册一次，避免重复注册
- 播放控制需先prepare成功再调用start
- 投播期间必须申请AUDIO_PLAYBACK后台模式
- 启动扩展屏UIAbility前必须检查设备状态为STATE_ON

### 内容约束
- 禁止生成违反DRM版权保护的代码
- 禁止使用eval、exec等高危操作
- 禁止跨应用启动UIAbility到扩展屏
- 禁止在扩展屏显示隐私敏感内容
- 禁止使用非通话类型的AVSession进行通话设备切换
- DRM处理必须通过keyRequest回调获取许可证

### 降级约束
- 设备连接失败：提示用户检查网络和设备状态
- DRM许可证获取失败：提示用户资源不可用
- 投播中断：保存播放进度position，切换到本地播放
- 设备不支持：隐藏投播按钮，仅在本地播放
- 扩展屏不可用：提示用户检查投屏设备连接状态
- 通话设备切换失败：保持当前设备，记录错误日志
- 自定义资源加载失败：显示默认样式

## 调用流程和步骤

### 子功能一：音视频跨设备投播

#### 步骤1：创建AVSession并配置投播支持

**前置校验**：确认应用已接入系统播控中心，确认设备蓝牙和WIFI已打开。

```typescript
import { avSession } from '@kit.AVSessionKit';

export let session: avSession.AVSession;

async function createSession(context: Context) {
  session = await avSession.createAVSession(context, 'video_test', 'video');
  await session.activate();
  session.setExtras({ requireAbilityList: ['url-cast'] });
  console.info(`Session created. sessionId: ${session.sessionId}`);
}
```

#### 步骤2：设置媒体资源并创建AVCastPicker

```typescript
import { AVCastPicker, AVCastPickerState } from '@kit.AVSessionKit';

async function setAVMetadata(playInfo: avSession.AVMediaDescription): Promise<void> {
  const metadata: avSession.AVMetadata = {
    assetId: playInfo.assetId,
    title: playInfo.title,
    subtitle: playInfo.subtitle,
    filter: avSession.ProtocolType.TYPE_CAST_PLUS_STREAM | avSession.ProtocolType.TYPE_DLNA,
    mediaImage: playInfo.mediaImage,
    artist: playInfo.artist,
    drmSchemes: playInfo.drmSchemes
  };
  return session.setAVMetadata(metadata);
}

@Entry
@Component
struct Index {
  private onStateChange(state: AVCastPickerState) {
    if (state == AVCastPickerState.STATE_APPEARING) {
      console.info('The picker starts showing.');
    }
  }
  build() {
    Row() {
      Column() {
        AVCastPicker({ normalColor: Color.Red, onStateChange: this.onStateChange })
          .width('40vp').height('40vp')
      }.height('50%')
    }.width('50%')
  }
}
```

#### 步骤3：注册设备连接回调并获取AVCastController

```typescript
import { BusinessError } from '@kit.BasicServicesKit';
let castController: avSession.AVCastController | undefined = undefined;

function getAVCastController() {
  session.on('outputDeviceChange', async (connectState: avSession.ConnectionState,
    device: avSession.OutputDeviceInfo) => {
    let currentDevice: avSession.DeviceInfo = device?.devices?.[0];
    if (currentDevice.castCategory === avSession.AVCastCategory.CATEGORY_REMOTE &&
      connectState === avSession.ConnectionState.STATE_CONNECTED) {
      castController = await session.getAVCastController();
      castController?.on('playbackStateChange', 'all', (state: avSession.AVPlaybackState) => {
        console.info(`Playback state: ${state.state}`);
      });
    }
  });
}
```

#### 步骤4：准备并启动投播播放

```typescript
function playItem() {
  let playItem: avSession.AVQueueItem = {
    itemId: 0,
    description: {
      assetId: 'VIDEO-1',
      title: 'ExampleTitle',
      mediaUri: 'https://xxx.xxx.com/example.mp4',
      mediaType: 'VIDEO',
      startPosition: 0,
      duration: 100000,
      drmScheme: '3d5e6d35-9b9a-41e8-b843-dd3c6e72c42c',
    }
  };
  castController?.prepare(playItem, () => {
    castController?.start(playItem, () => {
      console.info('Playback started');
    });
  });
}
```

#### 步骤5：播放控制与状态监听

```typescript
function playControl() {
  let avCommand: avSession.AVCastControlCommand = { command: 'play' };
  castController?.sendControlCommand(avCommand);
  avCommand = { command: 'pause' };
  castController?.sendControlCommand(avCommand);
  avCommand = { command: 'seek', parameter: 1 };
  castController?.sendControlCommand(avCommand);
}

function controlListener() {
  castController?.on('endOfStream', () => { console.info('End of stream'); });
  castController?.on('seekDone', (position: number) => {
    console.info(`Seek done at: ${position}`);
  });
}
```

#### 步骤6：申请长时任务并处理DRM许可证

```typescript
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { wantAgent, WantAgent } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

function startContinuousTask(context: Context) {
  let wantAgentInfo: wantAgent.WantAgentInfo = {
    wants: [{ bundleName: 'com.example.myapplication', abilityName: 'EntryAbility' }],
    actionType: wantAgent.OperationType.START_ABILITY,
    requestCode: 0,
    wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
  };
  wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj: WantAgent) => {
    backgroundTaskManager.startBackgroundRunning(context,
      backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, wantAgentObj);
  }).catch((error: BusinessError) => {
    console.error(`Start background task failed: ${error.code}, ${error.message}`);
  });
}

const keyRequestCallback: avSession.KeyRequestCallback = async (assetId: string, requestData: Uint8Array) => {
  let drmUrl: string = 'http://license.xxx.xxx.com:8080/drmproxy/getLicense';
  let licenseResponseData = await getLicense(drmUrl, requestData);
  await castController?.processMediaKeyResponse(assetId, licenseResponseData);
};
```

#### 步骤7：结束投播

```typescript
async function releaseCast() {
  await session.stopCasting();
  console.info('Cast stopped successfully');
}
```

### 子功能二：扩展屏投播

#### 步骤1：创建AVSession并监听扩展屏设备变化

**前置校验**：确认系统已建立投屏连接，远端设备支持Cast+或Miracast协议。

```typescript
import { avSession } from '@kit.AVSessionKit';
import { BusinessError } from '@kit.BasicServicesKit';

private session: avSession.AVSession | undefined = undefined;
private extCastDisplayInfo: avSession.CastDisplayInfo | undefined = undefined;

async initAVSession(context: Context): Promise<void> {
  this.session = await avSession.createAVSession(context, 'CastDisplay', 'video');
  this.session.on('castDisplayChange', (castDisplayInfo: avSession.CastDisplayInfo) => {
    if (this.extCastDisplayInfo === undefined && castDisplayInfo.state === avSession.CastDisplayState.STATE_ON) {
      this.extCastDisplayInfo = castDisplayInfo;
      this.startExternalDisplay();
    } else if (this.extCastDisplayInfo?.id == castDisplayInfo.id) {
      this.extCastDisplayInfo = castDisplayInfo;
      if (castDisplayInfo.state === avSession.CastDisplayState.STATE_OFF) {
        this.stopExternalDisplay();
        this.extCastDisplayInfo = undefined;
      }
    }
  });
}
```

#### 步骤2：获取设备并启动扩展屏UIAbility

```typescript
async getAvailableCastDisplays(): Promise<void> {
  const infoArr = await this.session.getAllCastDisplays();
  if (infoArr.length > 0) {
    this.extCastDisplayInfo = infoArr[0];
    await this.startExternalDisplay();
  }
}

async startExternalDisplay(): Promise<void> {
  if (!this.extCastDisplayInfo || this.extCastDisplayInfo.id === 0 ||
      this.extCastDisplayInfo.state !== avSession.CastDisplayState.STATE_ON) {
    return;
  }
  try {
    await this.context.startAbility({
      bundleName: 'com.example.myapplication',
      abilityName: 'AbilityB'
    }, { displayId: this.extCastDisplayInfo.id });
    AppStorage.setOrCreate('CastDisplayState', 1);
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed to start ability. Code: ${error.code}, message: ${error.message}`);
  }
}
```

#### 步骤3：停止并销毁

```typescript
destroySession(): void {
  this.stopExternalDisplay();
  this.session?.off('castDisplayChange');
  this.session?.destroy();
  this.session = undefined;
}
```

### 子功能三：通话设备切换

#### 步骤1：创建voice_call类型AVSession

**前置校验**：验证Context为UIAbilityContext，验证当前处于通话状态。

```typescript
import { avSession } from '@kit.AVSessionKit';
import { common } from '@kit.AbilityKit';

async function createCallSession(context: common.UIAbilityContext): Promise<avSession.AVSession | undefined> {
  try {
    let session = await avSession.createAVSession(context, 'voiptest', 'voice_call');
    return session;
  } catch (err) {
    console.error(`AVSession create failed: Code: ${err.code}, message: ${err.message}`);
    return undefined;
  }
}
```

#### 步骤2：创建AVCastPicker和AVInputCastPicker组件

```typescript
import { AVCastPicker, AVCastPickerState, AVInputCastPicker } from '@kit.AVSessionKit';

@Entry
@Component
struct CallDevicePicker {
  @State pickerImage: ResourceStr = $r('app.media.sound');

  private onStateChange(state: AVCastPickerState): void {
    if (state === AVCastPickerState.STATE_APPEARING) {
      console.info('The picker starts showing.');
    }
  }

  build() {
    Row() {
      Column() {
        AVCastPicker({
          customPicker: this.ImageBuilder.bind(this),
          onStateChange: this.onStateChange
        }).size({ width: 45, height: 45 })

        AVInputCastPicker({
          onStateChange: this.onStateChange
        }).size({ width: 45, height: 45 })
      }
    }
  }

  @Builder
  ImageBuilder() {
    Image(this.pickerImage).size({ width: '100%', height: '100%' }).fillColor(Color.Black)
  }
}
```

#### 步骤3：监听设备切换并刷新自定义样式

```typescript
import { audio } from '@kit.AudioKit';

async function observerOutputDevices(audioRendererInfo: audio.AudioRendererInfo): Promise<void> {
  let audioRoutingManager = audio.getAudioManager().getRoutingManager();
  audioRoutingManager.on('preferOutputDeviceChangeForRendererInfo', audioRendererInfo,
    (desc: audio.AudioDeviceDescriptors) => {
      if (desc[0].deviceType === 2) {
        this.pickerImage = $r('app.media.sound');
      } else if (desc[0].deviceType === 7) {
        this.pickerImage = $r('app.media.bluetooth');
      } else {
        this.pickerImage = $r('app.media.earpiece');
      }
    });
}
```

#### 步骤4：通话结束销毁会话

```typescript
function destroySession(session: avSession.AVSession | undefined): void {
  session?.destroy((err) => {
    if (err) {
      console.error(`Failed to destroy session. Code: ${err.code}, message: ${err.message}`);
    }
  });
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数校验失败 | 检查Context类型、SessionType、必填参数是否正确 |
| 6600101 | Session服务异常 | 检查AVSession服务状态，定时重试或重新创建会话 |
| 6600102 | 会话不存在 | 确保session已创建并激活，检查sessionId |
| 6600103 | 会话控制器不存在 | 确保controller已获取，检查连接状态 |
| 6600105 | 无效会话命令 | 检查命令参数是否正确，确保command类型有效 |
| 6600107 | 音频设备未连接 | 检查音频设备是否已连接 |
| 6600109 | 远端连接未建立 | 确保设备已连接，等待STATE_CONNECTED状态 |

## 编译和修复问题

### 依赖声明

**module.json5配置**：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.INTERNET" },
      { "name": "ohos.permission.KEEP_BACKGROUND_RUNNING" }
    ],
    "abilities": [
      {
        "name": "EntryAbility",
        "backgroundModes": ["audioPlayback"]
      }
    ]
  }
}
```

**包依赖**：
- @kit.AVSessionKit：AVSession、AVCastPicker、AVInputCastPicker
- @kit.BackgroundTasksKit：长时任务管理
- @kit.AbilityKit：WantAgent配置、UIAbility启动
- @kit.AudioKit：AudioRenderer、AudioRoutingManager
- @kit.NetworkKit：HTTP请求（DRM许可证）
- @kit.BasicServicesKit：BusinessError错误处理

### 环境要求
- HarmonyOS SDK：API version 10+（AVCastPicker），API 12+（扩展屏），API 20+（AVInputCastPicker）
- 本端设备：HarmonyOS 5.0.0+手机/平板（投播），NEXT Developer Beta1+（扩展屏）
- 远端设备：HarmonyOS 5.0.0+的2in1、HarmonyOS 3.1+的智慧屏、支持DLNA/Cast+的设备
- DevEco Studio 4.0+

### 常见编译问题

**问题1：AVCastPicker组件未显示或显示空白**
- 检查是否已创建并激活AVSession
- 确认已设置AVMetadata和Extras参数，requireAbilityList设置为['url-cast']
- 参考应用接入播控自检表适配基础播控

**问题2：投播设备连接失败**
- 确认双端设备蓝牙和WIFI已打开
- 检查网络连接是否正常
- 验证远端设备是否支持Cast+/DLNA协议及HarmonyOS版本

**问题3：DRM许可证处理失败**
- 确认已注册keyRequest回调
- 验证drmUrl和requestData参数正确
- 确保processMediaKeyResponse参数assetId匹配

**问题4：投播后台被冻结**
- 申请长时任务权限ohos.permission.KEEP_BACKGROUND_RUNNING
- 配置UIAbility的backgroundModes为AUDIO_PLAYBACK
- 调用startBackgroundRunning启动长时任务

**问题5：扩展屏API不存在**
- 确认API版本为12+，检查设备SDK版本
- 确保导入avSession模块，使用avSession.CastDisplayInfo类型

**问题6：AVInputCastPicker找不到**
- 确保HarmonyOS API version >= 20
- 正确导入：`import { AVInputCastPicker } from '@kit.AVSessionKit';`

**问题7：arkts-limited-throw —— `throw err as BusinessError` 报错**
- **现象**：`"throw" statements cannot accept values of arbitrary types (arkts-limited-throw)`
- **原因**：catch 子句的 `err` 为 `unknown`，经 `as BusinessError` 转换后，ArkTS 严格模式无法保证其为 `Error` 子类（即便 `BusinessError extends Error`）
- **修复**：先取 `const be = err as BusinessError`，再 `throw new Error(\`${be.code}: ${be.message}\`)`，用标准 `Error` 构造函数包装后抛出

**问题8：WantAgent 类型标注报错 —— `'wantAgent' has no exported member named 'WantAgent'`**
- **现象**：`wantAgent.getWantAgent` refers to a value, but is being used as a type
- **原因**：`WantAgent` 是 `@ohos.app.ability.wantAgent` 的**顶层命名导出**（`export type WantAgent = object`），并非 `wantAgent` 命名空间的成员，因此 `wantAgent.WantAgent` 写法错误
- **修复**：在 import 中以命名类型导入 `WantAgent`：`import { wantAgent, WantAgent } from '@kit.AbilityKit'`，参数标注为 `wantAgentObj: WantAgent`

## ArkTS 严格模式注意事项

1. **throw 仅接受 Error 子类**：禁止 `throw err as BusinessError`（arkts-limited-throw），应 `throw new Error(...)` 或抛出明确的 `Error` 子类实例
2. **catch 变量为 unknown**：catch 子句的 `err` 需先 `const be = err as BusinessError` 收窄类型再使用其 `code`/`message`
3. **命名空间 vs 顶层导出**：`WantAgent` 是顶层 `export type`，不是 `wantAgent` 命名空间成员；用 `import { wantAgent, WantAgent }` 同时导入命名空间与类型
4. **可选链返回值**：`this.session?.xxx()` 当 `session` 为 `null` 时返回 `undefined`，不可直接用于 Promise 链；调用前需显式判空或在 `try` 内使用 `this.session!`
5. **对象字面量必须声明类型**：`AVMetadata`/`AVQueueItem`/`WantAgentInfo` 等参数对象需显式标注类型，避免 `Object` 推断报错
6. **@State 装饰器引用**：UI 组件中通过 `this.manager!` 访问已初始化的成员时，`aboutToAppear` 中必须先完成赋值

## 常见问题与解决方法

### Q1：如何判断当前是否正在投播？
调用session.getOutputDevice()获取设备信息，判断device.castCategory是否为CATEGORY_REMOTE。

### Q2：投播后如何切换播放资源？
检查新资源是否支持投播，若支持直接调用prepare和start切换资源，不需要断开投播重新连接。

### Q3：投播设备断开后如何处理？
监听outputDeviceChange回调，判断STATE_DISCONNECTED后保存播放进度position，切换应用界面为本地播放模式。

### Q4：扩展屏启动UIAbility失败？
确认bundleName为自有应用包名，abilityName与主屏前台UIAbility属于同一应用，检查设备状态为STATE_ON。

### Q5：通话设备切换后音频未切换？
确保AudioRendererInfo.usage为STREAM_USAGE_VOICE_COMMUNICATION或STREAM_USAGE_VIDEO_COMMUNICATION。

### Q6：自定义样式不刷新？
使用AudioRoutingManager监听preferOutputDeviceChangeForRendererInfo事件，在回调中刷新自定义资源。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "sessionId": "session_id_value",
  "castController": "AVCastController instance",
  "connectedDevice": {
    "deviceName": "远端设备名称",
    "castCategory": "CATEGORY_REMOTE",
    "supportedProtocols": ["TYPE_CAST_PLUS_STREAM", "TYPE_DLNA"]
  },
  "playbackState": {
    "state": "PLAYBACK_STATE_PLAY",
    "position": { "elapsedTime": 10000 },
    "volume": 50
  },
  "apiUsed": [
    "avSession.createAVSession",
    "session.activate",
    "session.setAVMetadata",
    "session.on('outputDeviceChange')",
    "session.getAVCastController",
    "AVCastPicker",
    "castController.prepare",
    "castController.start",
    "castController.sendControlCommand",
    "backgroundTaskManager.startBackgroundRunning"
  ]
}
```

## 参考文档

- [扩展屏投播开发指南](references/avsession-extended-screen-guide.md)
- [投播开发指导](references/distributed-playback-guide.md)
- [使用组件切换通话设备](references/using-switch-call-devices.md)
- [AVCastPicker组件](references/ohos-multimedia-avcastpicker.md)
- [AVInputCastPicker组件](references/ohos-multimedia-avinputcastpicker.md)
- [AVSession接口](references/arkts-apis-avsession-avsession.md)
- [AVCastController接口](references/arkts-apis-avsession-avcastcontroller.md)
- [接口定义](references/arkts-apis-avsession-i.md)
- [错误码说明](references/errorcode-avsession.md)

## 完整示例代码

- [扩展屏投播示例](assets/extended_screen_cast_example.ets)
- [视频投播示例](assets/video_cast_example.ets)
- [DRM许可证处理示例](assets/drm_license_handler.ets)
- [通话设备切换完整流程](assets/example_call_flow.ets)
- [通话设备自定义样式](assets/example_custom_style.ets)
- [配置文件示例](assets/module.json5)
