---
name: hmos-speech-kit-textreader
description: 使用AI能力将文本实时转化成语音并进行朗读，适用于新闻类文本内容浏览类APP，帮助用户在无法直接浏览文本内容的场景下通过文本朗读高效获取信息，支持手机/平板/2in1设备，起始版本5.0.0(12)
---

# TextReader朗读控件技能

## 功能描述

TextReader朗读控件使用AI能力将文本实时转化成语音并进行朗读，为用户提供便捷的文本内容语音播报服务。主要功能包括：

- **文本转语音朗读**：将文章、新闻等文本内容实时转化为语音播放
- **播放控制**：支持播放、暂停、继续、上一篇、下一篇等播控操作
- **播放面板管理**：提供播放面板的显示/隐藏控制，支持Minibar模式
- **文章管理**：支持文章列表管理、动态加载更多文章、设置文章内容
- **事件监听**：提供完整的事件回调机制，监听播放状态、用户交互等事件
- **多设备适配**：支持手机、平板、2in1设备，2in1设备需特殊适配

## 使用场景

### 触发词
- "朗读控件" - 实现文本朗读功能
- "文本转语音" - TTS文本朗读
- "新闻朗读" - 新闻类应用朗读场景
- "语音播报" - 文本内容语音播报
- "小艺朗读" - HarmonyOS朗读控件
- "TextReader" - API名称匹配
- "@kit.SpeechKit" - Kit导入匹配

### 能做
- 为新闻类APP提供文本朗读功能，帮助用户在无法直接浏览文本时获取信息
- 实现文章列表的朗读播控，支持上一篇/下一篇切换
- 管理播放面板，支持显示/隐藏控制
- 监听用户交互事件，如点击文章、作者、面板等
- 动态加载更多文章内容，支持无限列表
- 查询文章播报状态，获取当前播放进度
- 支持2in1设备的特殊适配方案
- 配置后台长时任务，确保后台朗读正常工作

### 绝不做
- 不支持实时语音录制或语音识别功能
- 不支持视频内容的朗读
- 不支持非文本内容（如图片、音频文件）的朗读
- 不支持自定义TTS引擎或音色模型
- 不支持跨应用朗读其他应用的内容
- 不支持文件本地保存或导出功能

### 补充
- **初始化必须**：调用start前必须先调用init初始化，否则会报错1010600012
- **权限配置**：后台朗读需配置ohos.permission.KEEP_BACKGROUND_RUNNING权限，切换音色需配置ohos.permission.INTERNET和ohos.permission.GET_NETWORK_INFO权限
- **设备适配**：2in1设备需额外配置SubAbility，否则无法拉起播放面板
- **API版本**：起始版本5.0.0(12)，部分接口5.0.2(14)新增，5.0.3(15)支持元服务
- **状态管理**：必须监听stateChange事件以获取播放状态，否则无法正确显示按钮状态

## 调用规范和规则

### 输入约束
- **文章ID**：必须唯一，不能重复，否则会自动选择同ID的第一篇文章
- **文章内容**：bodyInfo字段不能为空，否则会显示加载失败
- **文章列表**：至少包含1篇文章，文章数量无上限限制
- **标题/作者**：title和author字段必须包含text和isClickable属性
- **分类管理**：若第一篇文章带category字段，后续文章归为"其他"分类；若第一篇文章无分类，后续文章带分类也不生效

### 执行约束
- **初始化顺序**：必须先调用init，再调用start，否则报错
- **监听注册**：同一类型监听，注册多个回调函数仅第一个有效
- **资源释放**：页面销毁时必须调用release释放资源，避免内存泄漏
- **异步调用**：init、start、stop、release使用Promise异步回调，需正确处理异步错误
- **事件注销**：监听结束后必须调用off注销，避免重复触发

### 内容约束
- **禁止伪造API**：所有API名称、参数必须来自官方文档，禁止推测或虚构API
- **禁止高危函数**：代码中禁止使用eval、exec、os.system等高危函数
- **禁止硬编码**：禁止在代码中硬编码敏感信息（如API Key、密码等）
- **禁止无限循环**：loadMore调用必须有终止条件（isEnd=true），避免无限加载
- **禁止空指针**：调用API前必须校验context、readInfoList等参数是否为undefined

### 降级约束
- **初始化失败**：提示用户"朗读控件初始化失败，请检查权限配置"，并提供错误码
- **播放失败**：提示用户"朗读启动失败，请检查文章内容是否正确"，降级为静默模式
- **权限不足**：提示用户"缺少必要权限，请在设置中开启后台运行权限"
- **网络异常**：切换音色失败时，使用默认音色继续朗读
- **2in1适配失败**：提示开发者"2in1设备需配置SubAbility，请参考开发指南"

## 调用流程和步骤

### 步骤1：配置权限和Ability

**前置校验**：
1. 检查module.json5是否配置ohos.permission.KEEP_BACKGROUND_RUNNING权限（后台朗读）
2. 检查是否配置ohos.permission.INTERNET和ohos.permission.GET_NETWORK_INFO权限（切换音色）
3. 检查是否配置backgroundModes为audioPlayback（长时任务）
4. 2in1设备需检查是否配置SubAbility（固定窗口大小）

**权限配置示例**：
```typescript
// module.json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.KEEP_BACKGROUND_RUNNING",
        "usedScene": {
          "abilities": []
        }
      },
      {
        "name": "ohos.permission.INTERNET",
        "reason": "$string:reason",
        "usedScene": {"abilities": []}
      },
      {
        "name": "ohos.permission.GET_NETWORK_INFO",
        "reason": "$string:reason",
        "usedScene": {"abilities": []}
      }
    ],
    "abilities": [
      {
        "name": "EntryAbility",
        "backgroundModes": ["audioPlayback"]
      },
      {
        "name": "SubAbility", // 2in1设备专用
        "supportWindowMode": ['floating'],
        "maxWindowWidth": 1158,
        "minWindowWidth": 1158,
        "maxWindowHeight": 772,
        "minWindowHeight": 772
      }
    ]
  }
}
```

### 步骤2：导入模块和设置WindowManager

**导入示例**：
```typescript
// EntryAbility.ets
import { WindowManager } from '@kit.SpeechKit';
import { ConfigurationConstant } from '@kit.AbilityKit';

// Index.ets
import { TextReader, TextReaderIcon, ReadStateCode } from '@kit.SpeechKit';
import { deviceInfo } from '@kit.BasicServicesKit';
```

**设置WindowManager**：
```typescript
// EntryAbility.ets - onWindowStageCreate生命周期
onWindowStageCreate(windowStage: window.WindowStage): void {
  console.info('Ability onWindowStageCreate');
  WindowManager.setWindowStage(windowStage);
  windowStage.loadContent('pages/Index', (err, data) => {
    if (err) {
      console.error(`Failed to load the content. Code: ${err.code}, message: ${err.message}`);
      return;
    }
    console.info(`Succeeded in loading the content. Data: ${JSON.stringify(data)}.`);
  });
}
```

**设置颜色模式**：
```typescript
// EntryAbility.ets - onCreate生命周期
// 注意：onCreate 必须保留完整签名 (want, launchParam)，缺省参数在 strict 模式会报错
onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
  this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
  // 2in1适配前置：在 onCreate 中创建全局状态变量 isReadyToStart，保证 SubAbility 的 AppStorage.link 能取到键
  AppStorage.setOrCreate('isReadyToStart', false);
  // 2in1适配：注册 onShowPanel 事件回调（用于拉起 SubAbility）
  this.context.eventHub.on('onShowPanel', this.onShowPanel);
}
```
> **关键**：`AppStorage.setOrCreate('isReadyToStart', false)` 务必在 `EntryAbility.onCreate` 中调用一次，不能只放在 `Index.aboutToAppear`——否则 SubAbility 被拉起时该键可能尚未创建，`AppStorage.link` 返回 undefined 导致 `this.link.set(true)` 报错。

### 步骤3：初始化朗读控件

**初始化代码**：
```typescript
// Index.ets
@State isInit: boolean = false;

async init() {
  const readerParam: TextReader.ReaderParam = {
    isVoiceBrandVisible: true,
    businessBrandInfo: {
      panelName: '小艺朗读',
      panelIcon: $r('app.media.startIcon')
    },
    keepBackgroundRunning: true // 配置后台朗读
  }
  
  try {
    let context: Context | undefined = this.getUIContext().getHostContext();
    if (!context) {
      console.error('Context is undefined');
      return;
    }
    
    await TextReader.init(context, readerParam);
    this.isInit = true;
    this.setActionListener();
    console.info('TextReader succeeded in initializing.');
  } catch (err) {
    // ArkTS strict 模式下 catch 变量为 unknown，必须断言为 BusinessError
    const error = err as BusinessError;
    console.error(`TextReader failed to init. Code: ${error.code}, message: ${error.message}`);
  }
}
```

> **ArkTS strict 注意**：所有 `catch (err)` 块内的 `err.code`/`err.message` 访问前，需 `const error = err as BusinessError;`（需 `import { BusinessError } from '@kit.BasicServicesKit'`），否则 strict 模式编译报错。

### 步骤4：准备文章数据

**数据准备代码**：
```typescript
@State readInfoList: TextReader.ReadInfo[] = [];
@State selectedReadInfo: TextReader.ReadInfo = this.readInfoList[0];

aboutToAppear() {
  let readInfoList: TextReader.ReadInfo[] = [{
    id: '001', // 文章ID必须唯一
    title: {
      text: '水调歌头.明月几时有',
      isClickable: true
    },
    author: {
      text: '宋.苏轼',
      isClickable: true
    },
    date: {
      text: '2024/01/01',
      isClickable: false
    },
    bodyInfo: '明月几时有？把酒问青天。不知天上宫阙，今夕是何年。'
  }];
  
  this.readInfoList = readInfoList;
  this.selectedReadInfo = this.readInfoList[0];
  void this.init();
}
```

### 步骤5：设置事件监听

**监听代码**：
```typescript
@State readState: ReadStateCode = ReadStateCode.WAITING;

setActionListener() {
  // 播放状态监听（必须）
  TextReader.on('stateChange', (state: TextReader.ReadState) => {
    this.onStateChanged(state);
  });
  
  // 请求更多文章监听
  TextReader.on('requestMore', () => {
    TextReader.loadMore([], true); // 加载完毕标记isEnd=true
  });
  
  // 用户交互监听（可选）
  TextReader.on('setArticle', async (id: string) => {
    console.info(`setArticle ${id}`);
  });
  TextReader.on('clickArticle', (id: string) => {
    console.info(`onClickArticle ${id}`);
  });
  TextReader.on('clickAuthor', (id: string) => {
    console.info(`onClickAuthor ${id}`);
  });
  TextReader.on('showPanel', () => {
    console.info('onShowPanel');
  });
  TextReader.on('hidePanel', () => {
    console.info('onHidePanel');
  });
}

onStateChanged = (state: TextReader.ReadState) => {
  if (this.selectedReadInfo?.id === state.id) {
    this.readState = state.state;
  } else {
    this.readState = ReadStateCode.WAITING;
  }
}

// 注销监听（页面销毁时调用）
releaseActionListener() {
  TextReader.off('stateChange');
  TextReader.off('requestMore');
  TextReader.off('setArticle');
  TextReader.off('clickArticle');
  TextReader.off('clickAuthor');
  TextReader.off('showPanel');
  TextReader.off('hidePanel');
}
```

### 步骤6：启动朗读控件

**启动代码**：
```typescript
build() {
  Column() {
    TextReaderIcon({ readState: this.readState })
      .margin({ right: 20 })
      .width(32)
      .height(32)
      .onClick(() => {
        // 2in1设备特殊处理
        if (deviceInfo.deviceType === '2in1') {
          let context = this.getUIContext().getHostContext();
          context?.eventHub.emit('onShowPanel');
        }
        
        try {
          void TextReader.start(this.readInfoList, this.selectedReadInfo?.id);
          TextReader.showPanel();
        } catch (err) {
          const error = err as BusinessError;
          console.error(`TextReader failed to start. Code: ${error.code}, message: ${error.message}`);
        }
      })
  }
  .height('100%')
}
```

### 步骤7：2in1设备适配（可选）

**SubAbility配置**：
```typescript
// SubAbility.ets
import { TextReader, WindowManager } from '@kit.SpeechKit';
import { emitter } from '@kit.BasicServicesKit';

export default class SubAbility extends UIAbility {
  private link: SubscribedAbstractProperty<boolean> = AppStorage.link('isReadyToStart');
  
  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('SubAbility onWindowStageCreate');
    WindowManager.setWindowStage(windowStage);
    
    let eventData: emitter.EventData = {
      data: { 'state': 'publish' }
    };
    emitter.emit('onLoadSubAbility', eventData);
    this.link.set(true);
  }
  
  async onWindowStageDestroy(): Promise<void> {
    console.info('Ability onWindowStageDestroy');
    TextReader.hidePanel();
    await TextReader.stop();
    this.link.set(false);
  }
}
```

**EntryAbility配置**：
```typescript
// EntryAbility.ets
onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
  let eventHub = this.context.eventHub;
  eventHub.on('onShowPanel', this.onShowPanel);
}

onShowPanel = () => {
  let context: common.UIAbilityContext = this.context;
  let want: Want = {
    deviceId: '',
    bundleName: 'com.example.speechkit',
    abilityName: 'SubAbility',
    parameters: { info: 'From EntryAbility onShowPanel' }
  };
  
  context?.startAbility(want).then(() => {
    console.info('Succeeded in starting ability');
  }).catch((e: BusinessError) => {
    console.error(`Failed to start ability. Code: ${e.code}, message: ${e.message}`);
  });
};
```

### 步骤8：错误处理

**错误处理代码**：
```typescript
async init() {
  try {
    let context: Context | undefined = this.getUIContext().getHostContext();
    if (!context) {
      throw new Error('Context is undefined');
    }
    
    await TextReader.init(context, readerParam);
  } catch (err) {
    const error = err as BusinessError;
    switch (error.code) {
      case 201:
        console.error('权限不足：缺少ohos.permission.KEEP_BACKGROUND_RUNNING权限');
        break;
      case 401:
        console.error('参数错误：请检查readerParam配置');
        break;
      case 1010600011:
        console.error('初始化失败：TTS引擎或播放器初始化异常');
        break;
      default:
        console.error(`未知错误：Code: ${error.code}, message: ${error.message}`);
    }
  }
}
```

### 步骤9：资源释放

**释放代码**：
```typescript
// 页面销毁时释放资源
async aboutToDisappear() {
  try {
    this.releaseActionListener();
    await TextReader.stop();
    await TextReader.release();
    console.info('TextReader resources released successfully');
  } catch (err) {
    console.error(`Failed to release resources. Code: ${err.code}, message: ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限不足，缺少ohos.permission.KEEP_BACKGROUND_RUNNING权限 | 在module.json5中添加该权限，并在usedScene中配置abilities |
| 401 | 参数错误，参数类型或格式不正确 | 检查参数是否为undefined，检查ReadInfo结构是否完整，检查文章ID是否重复 |
| 1010600011 | 初始化失败 | 检查context是否正确，检查readerParam配置，检查TTS引擎是否可用 |
| 1010600012 | 未初始化，调用start前未调用init | 必须先调用TextReader.init()初始化，再调用TextReader.start() |
| 1010600013 | TTS引擎错误 | 检查设备是否支持TTS功能，检查网络连接是否正常（在线TTS） |
| 1010600014 | AudioRenderer播放错误 | 检查音频播放器是否正常，检查音频焦点是否被其他应用占用 |
| 1010600015 | 音频解码错误 | 检查TTS生成的音频数据是否正常 |
| 1010600016 | AVSession错误 | 检查AVSession是否正确注册，检查播控中心是否可用 |
| 1010600017 | 其他错误 | 查看详细错误信息，根据具体错误排查 |
| 1010600018 | 播放上一篇失败 | 检查是否已到达文章列表第一篇，检查文章列表是否为空 |
| 1010600019 | 播放下一篇失败 | 检查是否已到达文章列表最后一篇，检查是否需要加载更多文章 |
| 1010600020 | 释放资源错误 | 检查是否已调用stop()停止播放，检查监听是否已注销 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.SpeechKit": ">=5.0.0(12)",
    "@kit.AbilityKit": ">=5.0.0(12)",
    "@kit.BasicServicesKit": ">=5.0.0(12)",
    "@kit.ArkUI": ">=5.0.0(12)",
    "@kit.ImageKit": ">=5.0.0(12)"
  }
}
```

### 环境要求
- **HarmonyOS版本**：>=5.0.0(12)，部分功能需要>=5.0.2(14)或>=5.0.3(15)
- **DevEco Studio**：>=5.0.0
- **设备类型**：phone、tablet、2in1
- **API Stage**：Stage模型（不支持FA模型）

### 常见编译问题

**问题1：导入错误**
```
Error: Cannot find module '@kit.SpeechKit' or its corresponding type declarations.
```
**解决方法**：确保HarmonyOS版本>=5.0.0(12)，在oh-package.json5中添加依赖声明，检查DevEco Studio版本。

**问题2：权限错误**
```
Error: Permission denied. Interface caller does not have permission ohos.permission.KEEP_BACKGROUND_RUNNING.
```
**解决方法**：在module.json5的requestPermissions中添加权限，并在usedScene中配置abilities。

**问题3：初始化失败**
```
Error: Initialize failed. Code: 1010600011
```
**解决方法**：检查context是否为undefined，检查readerParam参数是否完整，检查设备是否支持TTS功能。

**问题4：2in1设备无法拉起播放面板**
```
播放面板无法显示，点击图标无响应
```
**解决方法**：2in1设备需配置SubAbility，在module.json5中添加SubAbility配置，在EntryAbility中设置onShowPanel回调。

**问题5：后台播放中断**
```
应用切换到后台后朗读停止
```
**解决方法**：配置backgroundModes为audioPlayback，设置keepBackgroundRunning为true，申请KEEP_BACKGROUND_RUNNING权限。

**问题6：hvigor daemon 构建崩溃（00306056 Specification Limit Violation）**
```
> hvigor ERROR: hvigor client: This is an error caused by hvigor daemon. The daemon process was stopped.
> hvigor ERROR: 00306056 Specification Limit Violation
* Try the following:
  > Increase the daemon memory size by setting nodeOptions.maxOldSpaceSize.
  > Run the build with '--no-daemon' to verify whether the issue is daemon-related.
```
**解决方法**：此错误并非 ArkTS 代码错误，而是 hvigor daemon 进程在构建过程中被停止（常见于 daemon 注册表残留条目过多或 daemon 内存超限）。按优先级处理：
1. 在 `hvigor/hvigor-config.json5` 的 `execution` 中设置 `"daemon": false`（禁用 daemon，构建在当前进程内执行，可立即看到真实编译错误）；
2. 或在 `hvigor/hvigor-config.json5` 的 `nodeOptions` 中提高 `"maxOldSpaceSize": 8192`（单位 M）；
3. 清理 daemon 注册表残留：删除 `C:\Users\<user>\.hvigor\daemon\` 下的过期日志与状态文件后重试。
> 经实测：禁用 daemon 后同样代码可一次构建成功，说明 ArkTS 源码本身无问题。

**问题7：ArkTS strict 模式 catch 块类型报错**
```
ArkTS:ERROR ... catch clause variable 'err' has type 'unknown' ...
error: Property 'code' does not exist on type 'unknown'.
```
**解决方法**：ArkTS strict 模式（`build-profile.json5` 中 `strictMode` 开启）下，`catch (err)` 的 `err` 类型为 `unknown`，不能直接访问 `err.code`/`err.message`。必须在 catch 块内显式断言：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
// ❌ 错误：直接访问 err.code
// try { ... } catch (err) { console.error(`code: ${err.code}`); }
// ✅ 正确：断言为 BusinessError
try {
  await TextReader.init(context, readerParam);
} catch (err) {
  const error = err as BusinessError;
  console.error(`TextReader failed to init. Code: ${error.code}, message: ${error.message}`);
}
```

**问题8：EntryAbility onCreate 签名不匹配**
```
error: No overload matches this call. Expected 2 arguments, but got 0.
```
**解决方法**：UIAbility 的 `onCreate` 必须保留完整签名 `onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void`，缺省参数会导致 strict 模式报错。同时 `WindowManager.setWindowStage(windowStage)` 必须在 `onWindowStageCreate` 中、`loadContent` 之前调用。

**问题9：权限 reason 资源未定义**
```
ERROR: Cannot find resource named 'reason' in $string:reason.
```
**解决方法**：module.json5 中 INTERNET、GET_NETWORK_INFO 等权限若写了 `"reason": "$string:reason"`，必须在 `entry/src/main/resources/base/element/string.json` 中定义同名 string 资源（建议用更具描述性的名字如 `reason_internet`、`reason_network`），否则资源编译失败。

**问题10：SubAbility 的 AppStorage.link 找不到键**
```
error: AppStorage.link('isReadyToStart') returns undefined/ cannot set on undefined.
```
**解决方法**：`SubAbility` 通过 `AppStorage.link('isReadyToStart')` 访问全局状态时，该键必须已存在。`AppStorage.setOrCreate('isReadyToStart', false)` 不能只放在 Index.ets 的 `aboutToAppear`（SubAbility 可能在 Index 加载前被拉起）。务必在 `EntryAbility.onCreate` 中调用一次 `AppStorage.setOrCreate('isReadyToStart', false)` 保证键存在。

### 构建配置提示

- **构建命令**：用 DevEco Studio 构建（生成未签名 HAP）。HAP 产物位于 `entry/build/default/outputs/default/entry-default-unsigned.hap`。
- **签名说明**：仅构建产物（未签名 HAP）用于验证编译通过即可；若需真机运行，需先配置签名。
- **daemon 配置**：若遇到 `00306056` 错误，优先在 `hvigor/hvigor-config.json5` 设置 `"daemon": false` 排查。

## 常见问题与解决方法

### Q1：朗读控件初始化失败
**原因**：缺少必要权限、context为undefined、TTS引擎不可用
**解决方法**：
- 检查module.json5是否配置ohos.permission.KEEP_BACKGROUND_RUNNING权限
- 确认context通过this.getUIContext().getHostContext()正确获取
- 检查设备是否支持TTS功能（可通过queryReadState测试）

### Q2：点击听筒图标无响应
**原因**：未初始化、未监听stateChange事件、readState状态错误
**解决方法**：
- 确保在aboutToAppear中调用init()初始化
- 必须监听stateChange事件以更新readState
- 检查TextReaderIcon的readState参数是否正确传递

### Q3：文章内容显示加载失败
**原因**：bodyInfo字段为空、文章ID不存在
**解决方法**：
- 确保ReadInfo的bodyInfo字段不为空
- 检查文章ID是否在readInfoList中存在
- 如需动态加载内容，监听setArticle事件并通过setArticleContent设置

### Q4：无法切换音色
**原因**：缺少INTERNET和GET_NETWORK_INFO权限、网络异常
**解决方法**：
- 配置ohos.permission.INTERNET和ohos.permission.GET_NETWORK_INFO权限
- 检查网络连接是否正常
- 使用默认音色作为降级方案

### Q5：2in1设备播放面板无法显示
**原因**：未配置SubAbility、WindowManager未设置
**解决方法**：
- 参考"2in1适配步骤"配置SubAbility
- 在SubAbility中调用WindowManager.setWindowStage()
- 设置isReadyToStart全局状态变量控制启动时机

### Q6：应用切换后台后朗读停止
**原因**：未配置长时任务权限、未设置keepBackgroundRunning
**解决方法**：
- 配置ohos.permission.KEEP_BACKGROUND_RUNNING权限
- 配置backgroundModes为audioPlayback
- 在readerParam中设置keepBackgroundRunning: true

### Q7：监听事件重复触发
**原因**：未注销监听、重复注册监听
**解决方法**：
- 页面销毁时调用releaseActionListener()注销所有监听
- 同一类型监听只注册一次，多次注册仅第一个有效

### Q8：loadMore调用后文章列表未更新
**原因**：isEnd参数错误、readInfoList为空
**解决方法**：
- 加载完毕时设置isEnd=true，未完毕时设置isEnd=false
- 确保readInfos参数不为空数组
- 检查requestMore事件是否正确触发

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "功能": "朗读控件已成功初始化并启动朗读",
  "当前文章ID": "selectedReadInfo.id",
  "播放状态": "readState (WAITING/PLAYING/PAUSED/ERROR)",
  "文章列表数量": "readInfoList.length",
  "使用的API": [
    "TextReader.init()",
    "TextReader.start()",
    "TextReader.on('stateChange')",
    "TextReader.on('requestMore')",
    "TextReader.showPanel()"
  ],
  "权限配置": [
    "ohos.permission.KEEP_BACKGROUND_RUNNING",
    "ohos.permission.INTERNET",
    "ohos.permission.GET_NETWORK_INFO"
  ],
  "设备适配": "phone/tablet/2in1 (2in1已配置SubAbility)"
}
```

## 参考文档

- [朗读控件开发指南](references/speech-textreader-guide.md)
- [TextReader API参考](references/speech-textreader-api.md)

## 完整示例代码

- [完整ArkTS示例](assets/textreader-demo.ets)
- [EntryAbility示例](assets/entry-ability-demo.ets)
- [SubAbility示例](assets/sub-ability-demo.ets)
- [module.json5配置示例](assets/module-config-demo.json5)
