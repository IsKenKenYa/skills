---
name: hmos-media-library-kit-moving-photo
description: 访问管理和播放动态照片资源+支持保存获取加载读取动态照片及MovingPhotoView组件播放+视频时长不超10秒且并发AVPlayer不超3个需API12+适用于图库社交类应用动态照片管理分享与播放场景
---

# 动态照片访问管理与播放技能

## 功能描述

动态照片是一种结合了图片和视频的照片形式，可以显示一小段时间的动态画面和声音，帮助用户捕捉精彩瞬间。本技能提供动态照片资源的完整访问、管理与播放能力，包括：

- 使用安全控件 SaveButton 保存动态照片资源到媒体库（无需申请权限）
- 通过 Picker 从媒体库选择动态照片，或从应用沙箱加载本地动态照片
- 获取 MovingPhoto 对象用于播放或资源读取
- 使用 MovingPhotoView 组件播放动态照片，支持静音、显示模式、自动播放、循环播放控制
- 读取动态照片的图片和视频资源内容（导出到沙箱或获取 ArrayBuffer）

**技术特点**：
- 组件化设计：MovingPhotoView 组件 + MovingPhotoViewController 控制器
- 异步资源请求：通过 MediaAssetManager.requestMovingPhoto / loadMovingPhoto 获取对象
- 事件驱动：支持播放状态回调（开始、暂停、完成、错误、停止）
- 版本兼容：核心功能 API version 12 起支持，API version 22 优化导入方式

## 使用场景

### 触发词
- "保存动态照片"
- "获取动态照片"
- "访问动态照片"
- "读取动态照片"
- "播放动态照片"
- "管理动态照片"
- "导出动态照片资源"
- "MovingPhotoView"
- "动态照片播放器"

### 能做
- 使用安全控件保存动态照片到媒体库，无需申请 WRITE_IMAGEVIDEO 权限
- 通过 Picker 从媒体库选择动态照片（无需申请 READ_IMAGEVIDEO 权限）
- 从应用沙箱加载本地动态照片文件构造 MovingPhoto 对象
- 在应用中集成 MovingPhotoView 组件播放动态照片
- 控制动态照片的播放状态（开始、停止）及显示属性（静音、显示模式、自动播放、循环播放）
- 监听动态照片的播放事件（开始、完成、错误等）
- 读取动态照片的图片和视频数据，导出到应用沙箱或获取 ArrayBuffer 用于上传分享

### 绝不做
- 不处理普通图片或视频（仅针对动态照片格式）
- 不进行动态照片的编辑修改
- 不拍摄动态照片（拍摄由 Camera Kit 提供）
- 不创建动态照片相册，不删除或移动动态照片
- 不播放非动态照片格式的媒体文件
- 不支持超过 3 个 AVPlayer 并发播放
- 不支持动态属性设置和 expandSafeArea 属性设置
- 不在预览器中使用 MovingPhotoView 组件

### 补充
- 动态照片的视频时长不能超过 10 秒
- 使用安全控件保存时需要用户点击按钮授权
- 通过 Picker 获取动态照片无需申请 READ_IMAGEVIDEO 权限
- 本应用保存的动态照片可直接访问无需额外权限
- 长按触发播放时组件区域放大为 1.1 倍
- repeatPlay 与 autoPlay 及长按播放互斥，repeatPlay 设置时 autoPlay 和长按播放均不生效
- API version 21 及之前版本必须手动导入 MovingPhotoViewAttribute

## 调用规范和规则

### 输入约束
- 图片格式：JPEG、HEIF 等标准图片格式
- 视频格式：MP4 等标准视频格式
- 视频时长：最大 10 秒
- 文件路径：必须是有效的应用沙箱路径或媒体库 URI
- URI 数量：单次最多选择 9 个动态照片
- MovingPhoto 对象必须通过 photoAccessHelper 接口正确构造
- 同时开启的 AVPlayer 个数不超过 3 个
- API version 要求：最低 API version 12

### 执行约束
- 最大耗时：单次操作建议 30 秒内完成
- 最大并发播放数：3 个 AVPlayer 实例
- 自动播放区间设置时，需先将 autoPlay 设置为 true
- repeatPlay 设置后，autoPlay 和长按播放均不生效
- startTime 取值范围：大于等于 0（单位：毫秒）
- endTime 取值范围：大于 startTime（单位：毫秒）
- 权限要求：使用安全控件时需要用户交互授权

### 内容约束
- 禁止生成虚假的动态照片数据
- 禁止使用未授权的系统调用
- 禁止修改系统媒体库结构
- 禁止使用 expandSafeArea 属性
- 禁止设置动态属性
- 禁止在预览器中使用 MovingPhotoView 组件
- 文件验证：必须验证文件存在性和格式正确性

### 降级约束
- 文件不存在：提示用户检查文件路径并提供正确的路径示例
- 权限不足：引导用户使用 Picker 方式获取或使用安全控件
- 格式错误：提示用户检查文件格式并提供支持的格式列表
- AVPlayer 超过 3 个：提示用户减少并发播放数量
- MovingPhoto 对象未获取：引导用户通过 photoAccessHelper 获取
- 播放失败：通过 onError 回调处理错误，显示错误提示
- 视频时长超限：提示用户视频时长不能超过 10 秒

## 调用流程和步骤

### 步骤1：保存动态照片资源（使用安全控件）

**前置校验**：
1. 验证应用沙箱中的图片和视频文件存在
2. 验证文件格式正确（图片为 jpg 等，视频为 mp4）
3. 验证视频时长不超过 10 秒
4. 确保使用安全控件 SaveButton 组件

**核心步骤**：
1. 获取 PhotoAccessHelper 实例，准备应用沙箱中的图片和视频 fileUri
2. 创建 SaveButton 安全控件，配置按钮属性
3. 调用 `MediaAssetChangeRequest.createAssetRequest` 创建资产变更请求，指定 subtype 为 `PhotoSubtype.MOVING_PHOTO`
4. 调用 `addResource` 分别添加图片资源（IMAGE_RESOURCE）和视频资源（VIDEO_RESOURCE）
5. 调用 `phAccessHelper.applyChanges` 提交变更请求

**示例代码**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';

@Entry({ routeName: 'SaveMovingPhotoScene' })
@Component
export struct SaveMovingPhotoScene {
  @State statusMessage: string = '';

  build() {
    Column({ space: 20 }) {
      SaveButton({
        icon: SaveIconStyle.FULL_FILLED,
        text: SaveDescription.SAVE_IMAGE,
        buttonType: ButtonType.Capsule
      })
        .onClick(async (event, result: SaveButtonOnClickResult) => {
          if (result == SaveButtonOnClickResult.SUCCESS) {
            try {
              let context: Context = this.getUIContext().getHostContext() as common.UIAbilityContext;
              let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
              let imageFileUri = 'file://' + context.filesDir + '/create_moving_photo.jpg';
              let videoFileUri = 'file://' + context.filesDir + '/create_moving_photo.mp4';

              let assetChangeRequest: photoAccessHelper.MediaAssetChangeRequest =
                photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(context,
                  photoAccessHelper.PhotoType.IMAGE, 'jpg', {
                    title: 'moving_photo',
                    subtype: photoAccessHelper.PhotoSubtype.MOVING_PHOTO
                  });
              assetChangeRequest.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, imageFileUri);
              assetChangeRequest.addResource(photoAccessHelper.ResourceType.VIDEO_RESOURCE, videoFileUri);
              await phAccessHelper.applyChanges(assetChangeRequest);
              this.statusMessage = '创建动态照片成功，URI: ' + assetChangeRequest.getAsset().uri;
            } catch (err) {
              this.statusMessage = `创建动态照片失败: ${err.code}, ${err.message}`;
            }
          }
        })
      Text(this.statusMessage)
    }
  }
}
```

### 步骤2：获取媒体库动态照片对象

**前置校验**：
1. 使用 Picker 选择动态照片获取 URI
2. 验证 URI 格式正确
3. 准备 PhotoAccessHelper 实例

**核心步骤**：
1. 配置 `PhotoSelectOptions`，MIMEType 设为 `MOVING_PHOTO_IMAGE_TYPE`，maxSelectNumber 最多 9
2. 调用 `PhotoViewPicker.select` 获取选中的动态照片 URI 列表
3. 使用 `DataSharePredicates` 按 URI 过滤，调用 `phAccessHelper.getAssets` 获取 PhotoAsset
4. 调用 `MediaAssetManager.requestMovingPhoto` 请求 MovingPhoto 对象，在 `onDataPrepared` 回调中获取结果

**示例代码**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { dataSharePredicates } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

async getMovingPhotosFromLibrary(context: Context): Promise<string> {
  let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
  let photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
  photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.MOVING_PHOTO_IMAGE_TYPE;
  photoSelectOptions.maxSelectNumber = 9;

  let photoViewPicker = new photoAccessHelper.PhotoViewPicker();
  let photoSelectResult = await photoViewPicker.select(photoSelectOptions);
  let uris = photoSelectResult.photoUris;

  for (let i = 0; i < uris.length; i++) {
    let predicates = new dataSharePredicates.DataSharePredicates();
    predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uris[i]);
    let fetchOption: photoAccessHelper.FetchOptions = { fetchColumns: [], predicates: predicates };
    let fetchResult = await phAccessHelper.getAssets(fetchOption);
    let photoAsset = await fetchResult.getFirstObject();

    let movingPhoto = await new Promise<photoAccessHelper.MovingPhoto>((resolve) => {
      photoAccessHelper.MediaAssetManager.requestMovingPhoto(context, photoAsset, {
        deliveryMode: photoAccessHelper.DeliveryMode.FAST_MODE
      }, {
        async onDataPrepared(movingPhoto: photoAccessHelper.MovingPhoto) {
          if (movingPhoto !== undefined) { resolve(movingPhoto); }
        }
      });
    });
    this.movingPhotoList.push(movingPhoto);
  }
  return '已选择 ' + uris.length + ' 个动态照片';
}
```

### 步骤3：加载应用沙箱动态照片对象

**前置校验**：
1. 验证应用沙箱中的图片和视频文件存在
2. 验证文件路径格式正确
3. 验证文件格式和时长符合要求

**核心步骤**：
1. 准备应用沙箱中的图片 fileUri 和视频 fileUri
2. 调用 `MediaAssetManager.loadMovingPhoto(context, imageFileUri, videoFileUri)` 加载
3. 返回 Promise<MovingPhoto>，可直接用于播放或资源读取

**示例代码**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';

async loadMovingPhotoFromSandbox(context: Context): Promise<photoAccessHelper.MovingPhoto> {
  try {
    let imageFileUri = 'file://' + context.filesDir + '/local_moving_photo.jpg';
    let videoFileUri = 'file://' + context.filesDir + '/local_moving_photo.mp4';
    let movingPhoto = await photoAccessHelper.MediaAssetManager.loadMovingPhoto(context, imageFileUri, videoFileUri);
    console.info('加载动态照片成功');
    return movingPhoto;
  } catch (err) {
    console.error(`加载动态照片失败: ${err.code}, ${err.message}`);
    throw err;
  }
}
```

### 步骤4：读取动态照片资源内容

**前置校验**：
1. 已获取有效的 MovingPhoto 对象
2. 准备好目标导出路径或准备好接收 ArrayBuffer 数据

**核心步骤**：
1. 调用 `requestContent(imageFileUri, videoFileUri)` 同时导出图片和视频到指定沙箱路径
2. 调用 `requestContent(ResourceType.IMAGE_RESOURCE)` 获取图片 ArrayBuffer
3. 调用 `requestContent(ResourceType.VIDEO_RESOURCE)` 获取视频 ArrayBuffer

**示例代码**：
```typescript
async readMovingPhotoContent(movingPhoto: photoAccessHelper.MovingPhoto, context: Context): Promise<string> {
  try {
    let imageFileUri = context.filesDir + '/request_moving_photo.jpg';
    let videoFileUri = context.filesDir + '/request_moving_photo.mp4';
    // 导出到沙箱路径
    await movingPhoto.requestContent(imageFileUri, videoFileUri);
    // 获取 ArrayBuffer 数据
    let imageData = await movingPhoto.requestContent(photoAccessHelper.ResourceType.IMAGE_RESOURCE);
    let videoData = await movingPhoto.requestContent(photoAccessHelper.ResourceType.VIDEO_RESOURCE);
    return '图片数据: ' + imageData.byteLength + ' bytes\n视频数据: ' + videoData.byteLength + ' bytes';
  } catch (err) {
    console.error(`读取动态照片资源失败: ${err.code}, ${err.message}`);
    throw err;
  }
}
```

### 步骤5：使用 MovingPhotoView 播放动态照片

**前置校验**：
1. 验证 API version 是否大于等于 12
2. 验证 MovingPhoto 对象是否已正确获取
3. 验证并发 AVPlayer 数量是否超过 3 个
4. 验证动态照片视频时长是否超过 10 秒

**核心步骤**：
1. 导入模块：API version 21 及之前需手动导入 MovingPhotoViewAttribute，API version 22 起自动导入
2. 创建 MovingPhotoViewController 控制器用于控制播放状态
3. 创建 MovingPhotoView 组件，传入 movingPhoto 和 controller
4. 链式调用配置属性：muted、objectFit、autoPlay、repeatPlay
5. 注册回调：onStart、onFinish、onStop、onError
6. 通过控制器调用 `startPlayback()` / `stopPlayback()` 控制播放

**示例代码**：
```typescript
import { photoAccessHelper, MovingPhotoView, MovingPhotoViewController } from '@kit.MediaLibraryKit';

@Entry
@Component
struct MovingPhotoViewDemo {
  @State src: photoAccessHelper.MovingPhoto | undefined = undefined
  @State isMuted: boolean = false
  @State autoPlayFlag: boolean = false
  @State repeatPlayFlag: boolean = false
  controller: MovingPhotoViewController = new MovingPhotoViewController()

  build() {
    Column() {
      MovingPhotoView({
        movingPhoto: this.src,
        controller: this.controller
      })
        .width('100%')
        .height('100%')
        .muted(this.isMuted)
        .objectFit(ImageFit.Cover)
        .autoPlay(this.autoPlayFlag)
        .repeatPlay(this.repeatPlayFlag)
        .onStart(() => { console.info('onStart'); })
        .onFinish(() => { console.info('onFinish'); })
        .onStop(() => { console.info('onStop'); })
        .onError(() => { console.error('onError'); })

      Row() {
        Button('start').onClick(() => { this.controller.startPlayback() }).margin(5)
        Button('stop').onClick(() => { this.controller.stopPlayback() }).margin(5)
        Button('mute').onClick(() => { this.isMuted = !this.isMuted }).margin(5)
      }
      .justifyContent(FlexAlign.Center)
      .height('15%')
    }
  }
}
```

### 步骤6：错误处理

对保存、获取、加载、读取、播放各环节的异常进行统一错误码处理：

```typescript
try {
  let assetChangeRequest = photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(
    context, photoAccessHelper.PhotoType.IMAGE, 'jpg', {
      title: 'moving_photo',
      subtype: photoAccessHelper.PhotoSubtype.MOVING_PHOTO
    }
  );
  assetChangeRequest.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, imageFileUri);
  assetChangeRequest.addResource(photoAccessHelper.ResourceType.VIDEO_RESOURCE, videoFileUri);
  await phAccessHelper.applyChanges(assetChangeRequest);
} catch (error) {
  switch (error.code) {
    case 401:
      console.error('参数错误: 请检查参数类型和必填参数');
      break;
    case 13900002:
      console.error('文件不在应用沙箱中: 请使用正确的应用沙箱路径');
      break;
    case 14000011:
      console.error('系统内部错误: 请稍后重试或联系技术支持');
      break;
    case 14000016:
      console.error('操作不支持: 请检查资源类型和操作方式');
      break;
    case 201:
      console.error('权限不足: 请使用安全控件或申请相应权限');
      break;
    case 801:
      console.error('能力不支持: 检查设备是否支持动态照片功能');
      break;
    default:
      console.error(`未知错误: ${error.code}, ${error.message}`);
  }
}
```

### 步骤7：降级处理

当 AVPlayer 并发超限或对象获取失败时执行降级：

```typescript
// 并发数检查降级
function checkAVPlayerCount(currentCount: number): boolean {
  if (currentCount > 3) {
    console.warn('AVPlayer count exceeds 3, may cause playback lag');
    return false;
  }
  return true;
}

// 保存失败降级：使用 Picker 方式让用户手动选择
async function saveMovingPhotoFallback(context: Context, imageFileUri: string, videoFileUri: string): Promise<string> {
  try {
    let phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
    let assetChangeRequest = photoAccessHelper.MediaAssetChangeRequest.createAssetRequest(
      context, photoAccessHelper.PhotoType.IMAGE, 'jpg', {
        title: 'moving_photo_fallback',
        subtype: photoAccessHelper.PhotoSubtype.MOVING_PHOTO
      }
    );
    assetChangeRequest.addResource(photoAccessHelper.ResourceType.IMAGE_RESOURCE, imageFileUri);
    assetChangeRequest.addResource(photoAccessHelper.ResourceType.VIDEO_RESOURCE, videoFileUri);
    await phAccessHelper.applyChanges(assetChangeRequest);
    return '降级方案执行成功';
  } catch (fallbackError) {
    console.error('降级方案执行失败:', fallbackError);
    return '建议使用 Picker 方式让用户手动选择或保存';
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误：必填参数未指定、参数类型错误或参数验证失败 | 检查所有必填参数是否正确设置，验证参数类型匹配 |
| 201 | 权限不足 | 使用安全控件获取临时权限，或申请 ohos.permission.WRITE_IMAGEVIDEO / READ_IMAGEVIDEO 权限 |
| 801 | 能力不支持 | 检查设备是否支持动态照片功能，确认 API 版本要求 |
| 13900002 | URI 对应的文件不在应用沙箱中 | 使用正确的应用沙箱路径，确保路径格式正确 |
| 14000011 | 系统内部错误 | 稍后重试，记录错误日志并联系技术支持 |
| 14000016 | 操作不支持 | 检查资源类型是否正确，确认操作方式符合要求 |
| AVPlayer 超限 | 同时开启的 AVPlayer 超过 3 个 | 减少并发播放数量，建议不超过 3 个 |

## 编译和修复问题

### 依赖声明

`@kit.*` 模块是 HarmonyOS 系统 Kit，通过 `import` 直接引用即可，**无需**在 `oh-package.json5` 的 `dependencies` 中声明。系统会根据 `compatibleSdkVersion` 自动解析这些 Kit。

```typescript
// 直接在代码中导入系统 Kit，无需在 oh-package.json5 中添加依赖
import { photoAccessHelper, MovingPhotoView, MovingPhotoViewController } from '@kit.MediaLibraryKit';
import { dataSharePredicates } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

> **注意**：不要将 `@kit.*` 写入 `oh-package.json5` 的 `dependencies`，否则 ohpm 安装时会因找不到包而报错。`oh-package.json5` 仅声明第三方 ohpm 包（如 `@ohos/hypium` 测试依赖）。

工程级 `oh-package.json5` 参考配置：
```json5
{
  "modelVersion": "6.1.1",
  "description": "动态照片访问管理与播放演示",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- **API版本**：HarmonyOS API version 12 起支持动态照片核心功能；`loadMovingPhoto` 从 API version 14 起支持
- **推荐版本**：API version 22 及以上（编译工具链自动导入 `MovingPhotoViewAttribute`，无需手动导入）
- **构建配置**：在 `build-profile.json5` 中设置 `compatibleSdkVersion` ≥ `5.0.0(12)`（推荐 `6.1.1(24)`）
- **开发环境**：DevEco Studio 6.1.1 及以上（推荐最新版本）
- **目标设备**：支持动态照片的 HarmonyOS 设备（`deviceTypes` 含 `default`/`tablet`）
- 支持在元服务中使用（从 API version 12 开始，`loadMovingPhoto` 从 API version 14 开始）

### 常见编译问题

**问题1：导入模块错误**
```
Error: Cannot find module '@kit.MediaLibraryKit'
```
解决方法：
- 确认 `build-profile.json5` 中 `compatibleSdkVersion` ≥ `5.0.0(12)`（动态照片最低 API）
- 确认 `entry/src/main/module.json5` 的 `deviceTypes` 包含目标设备类型
- **不要**在 `oh-package.json5` 中声明 `@kit.*` 依赖（系统 Kit 由 SDK 自动解析）

> **注意**：`module.json5` 中**不要**添加 `systemCapabilities` 字段，该字段不是 module 级别的合法属性，会导致 hvigor 构建报 Schema validate failed 错误。

**问题2：MovingPhotoViewAttribute 未定义**
```
Error: MovingPhotoViewAttribute is not defined
```
解决方法：
- API version 21 及之前版本必须手动导入：
```typescript
import { MovingPhotoView, MovingPhotoViewController, MovingPhotoViewAttribute } from '@kit.MediaLibraryKit';
```
- API version 22 及之后版本编译工具链会自动导入，无需手动导入 `MovingPhotoViewAttribute`（DevEco Studio 会将其置灰，不影响使用）：
```typescript
import { MovingPhotoView, MovingPhotoViewController } from '@kit.MediaLibraryKit';
```

**问题3：PhotoSubtype.MOVING_PHOTO 不存在**
```
Error: Property 'MOVING_PHOTO' does not exist on type 'PhotoSubtype'
```
解决方法：确保 `compatibleSdkVersion` ≥ `5.0.0(12)`，`PhotoSubtype.MOVING_PHOTO` 从 API version 12 开始支持。

**问题4：权限相关编译告警**
```
WARN: To use this API, you need to apply for the permissions: ohos.permission.READ_IMAGEVIDEO
WARN: To use this API, you need to apply for the permissions: ohos.permission.WRITE_IMAGEVIDEO
```
解决方法：以上为**告警（WARN）非错误，不阻止编译**。动态照片场景通过 Picker 与安全控件授权，运行时无需申请权限：
- 通过 `PhotoViewPicker.select` 选择动态照片时，系统通过 Picker UI 临时授权读取，**无需**在 `module.json5` 中声明 `READ_IMAGEVIDEO`
- 使用 `SaveButton` 安全控件保存时，用户点击按钮临时获取存储权限，**无需**声明 `WRITE_IMAGEVIDEO`
- 若需直接访问媒体库（不通过 Picker），在 `module.json5` 中声明权限：
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_IMAGEVIDEO",
        "reason": "$string:reason_read_imagevideo",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```
> **注意**：`usedScene.abilities` 中的值应与 `module.json5` 中 `abilities[].name` 一致（如 `EntryAbility`）。

**问题5：运行时权限不足**
```
Error: Permission denied (error code: 201)
```
解决方法：使用 `SaveButton` 安全控件保存（用户点击授权临时存储权限），或通过 `PhotoViewPicker` 选择（Picker 临时授权读取），均可避免 201 权限错误。

**问题6：预览器不支持**
```
Error: MovingPhotoView is not supported in previewer
```
解决方法：使用真机或模拟器调试，不在预览器中使用 `MovingPhotoView` 组件。

**问题7：签名相关告警**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
解决方法：调试阶段未配置 `signingConfigs` 时构建会生成 unsigned 产物（`entry-default-unsigned.hap`），属正常现象。发布前请在 `build-profile.json5` 中配置 `signingConfigs` 完成签名。

## 常见问题与解决方法

### Q1：如何判断一个照片是否是动态照片？
检查 PhotoAsset 的 subtype 属性是否为 `PhotoSubtype.MOVING_PHOTO`，或使用 `PhotoViewMIMETypes.MOVING_PHOTO_IMAGE_TYPE` 作为 Picker 的 MIME 类型过滤。

### Q2：动态照片保存失败怎么办？
确保图片和视频文件在应用沙箱中存在；检查文件格式（图片 jpg、视频 mp4）；验证视频时长不超过 10 秒；使用安全控件避免权限问题。

### Q3：动态照片无法播放？
检查 MovingPhoto 对象是否通过 photoAccessHelper 正确获取；确保并发 AVPlayer 数量不超过 3 个；检查动态照片视频时长是否超过 10 秒。

### Q4：自动播放不生效？
确保 repeatPlay 设置为 false（repeatPlay 与 autoPlay 互斥）；检查 autoPlay 是否设置为 true；如果使用 autoPlayPeriod，确保先设置 autoPlay 为 true。

### Q5：如何上传动态照片到服务器？
使用 requestContent 接口获取图片和视频的 ArrayBuffer，将 ArrayBuffer 数据上传到服务器；或导出到应用沙箱后使用文件上传接口。

### Q6：动态照片的视频时长限制是多少？
动态照片的视频时长不能超过 10 秒，超过 10 秒的视频无法创建为动态照片，需在使用前检查视频时长。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "movingPhotoUri": "媒体库动态照片URI",
  "imageSize": "图片数据大小(bytes)",
  "videoSize": "视频数据大小(bytes)",
  "operationType": "操作类型：save/get/load/read/play",
  "playbackState": "playing",
  "configuration": {
    "muted": false,
    "objectFit": "Cover",
    "autoPlay": false,
    "repeatPlay": false
  },
  "apiUsed": [
    "MediaAssetChangeRequest.createAssetRequest",
    "MediaAssetChangeRequest.addResource",
    "PhotoAccessHelper.applyChanges",
    "PhotoViewPicker.select",
    "PhotoAccessHelper.getAssets",
    "MediaAssetManager.requestMovingPhoto",
    "MediaAssetManager.loadMovingPhoto",
    "MovingPhoto.requestContent",
    "MovingPhotoView",
    "MovingPhotoViewController"
  ]
}
```

## 参考文档

- [API开发指南：访问和管理动态照片资源](references/photoaccesshelper-movingphoto-guide.md)
- [API开发指南：使用MovingPhotoView播放动态照片](references/movingphotoview-guidelines.md)
- [API参考：MediaAssetChangeRequest](references/arkts-apis-photoaccesshelper-mediaassetchangerequest.md)
- [API参考：MediaAssetManager](references/arkts-apis-photoaccesshelper-mediaassetmanager.md)
- [API参考：MovingPhoto对象](references/arkts-apis-photoaccesshelper-movingphoto.md)
- [API参考：MovingPhotoView组件](references/ohos-multimedia-movingphotoview.md)

## 完整示例代码

### 场景示例代码片段
- [ArkTS保存动态照片示例](assets/save_moving_photo_example.ets)
- [ArkTS获取媒体库动态照片示例](assets/get_moving_photo_from_library_example.ets)
- [ArkTS加载沙箱动态照片示例](assets/load_moving_photo_from_sandbox_example.ets)
- [ArkTS读取动态照片资源示例](assets/read_moving_photo_content_example.ets)
- [ArkTS MovingPhotoView多种播放模式示例](assets/movingphotoview_demo.ets)
- [ArkTS元服务中使用MovingPhotoView示例](assets/movingphotoview_meta_service.ets)
- [配置文件示例](assets/module.json5)
