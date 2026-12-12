---
name: hmos-media-library-kit-photoaccesshelper-photoviewpicker
description: 使用PhotoViewPicker选择媒体库资源(图片/视频),支持配置媒体类型和最大选择数量,返回PhotoSelectResult结果集,适用于分享图片视频、选择文件等场景
---

# 使用Picker选择媒体库资源技能

## 功能描述

本技能提供通过PhotoViewPicker拉起系统图库选择媒体文件的能力。用户可以通过配置选择选项,拉起系统图库界面,选择一个或多个图片/视频文件,返回包含文件URI的结果集。支持以下核心功能:

- 拉起系统图库界面进行图片/视频选择
- 配置可选媒体文件类型(图片、视频、图片+视频)
- 设置最大选择数量(最大500个)
- 支持拍照功能(可选)
- 支持搜索功能(可选)
- 返回PhotoSelectResult结果集,包含文件URI数组
- 通过URI读取文件数据
- 通过URI获取图片或视频资源

**技术特点**:
- 无需申请权限即可使用Picker选择功能
- 返回的URI具有只读权限
- 支持Promise和Callback两种异步调用方式
- 适用于UIAbility界面,需使用窗口组件触发
- API version 10开始支持,元服务API version 11开始支持

## 使用场景

### 触发词
- "选择图片"
- "选择视频"
- "从图库选择文件"
- "拉起图库选择器"
- "PhotoViewPicker"
- "分享图片"
- "分享视频"
- "选择媒体文件"

### 能做
- 拉起系统图库界面让用户选择图片或视频
- 配置选择选项(媒体类型、最大数量、是否支持拍照等)
- 获取用户选择的媒体文件URI列表
- 通过URI读取文件数据
- 通过URI获取图片或视频资源数据
- 获取媒体文件的元数据信息(文件大小、访问时间、修改时间等)

### 绝不做
- 不处理音频文件选择(音频选择需使用AudioViewPicker)
- 不在Picker回调中直接打开文件(需通过全局变量保存URI后异步打开)
- 不对返回的URI进行写操作(仅支持只读权限)
- 不在没有窗口组件的环境中使用(需UIAbility界面)

### 补充
- 如果需要读取和保存音频文件,请使用AudioViewPicker(音频选择器对象)
- select返回的URI权限是只读权限,只能读取文件数据
- 不能在picker的回调里直接使用URI进行打开文件操作,需要定义全局变量保存URI
- 如需获取完整EXIF信息(地理位置、拍摄参数),需申请'ohos.permission.MEDIA_LOCATION'权限
- 通过URI获取媒体资源(getAssets/requestImageData)需申请'ohos.permission.READ_IMAGEVIDEO'权限,该权限为user_grant需运行时请求
- 如果需要重复拉起PhotoViewPicker,需要先通过NavDestination或跟随进程销毁前一个photoViewPicker
- ArkTS不支持对象字面量作为类型声明(如`{ key: string }`),需定义显式interface;不支持`type`定义函数类型别名,需使用内联函数类型

## 调用规范和规则

### 输入约束
- 最大选择数量: 最大500个文件(默认50)
- 支持媒体类型: 图片(IMAGE_TYPE)、视频(VIDEO_TYPE)、图片+视频(IMAGE_VIDEO_TYPE)、动态照片(MOVING_PHOTO_IMAGE_TYPE)
- 文件大小: 无限制
- 调用环境: 必须在UIAbility界面中使用窗口组件触发

### 执行约束
- 最大耗时: Picker界面拉起时间取决于用户交互
- 异步调用: 支持Promise和Callback两种异步方式
- API调用频次: 无限制
- 权限要求:
  - Picker选择(select): 无需申请权限
  - 通过URI读取文件数据(fileIo.openSync): 使用Picker返回的只读URI权限,无需额外权限
  - 通过URI获取媒体资源(getAssets/requestImageData): 需申请`ohos.permission.READ_IMAGEVIDEO`(user_grant)
  - 获取完整EXIF信息(地理位置/拍摄参数): 需申请`ohos.permission.MEDIA_LOCATION`(user_grant)

### 内容约束
- 禁止生成: 不生成音频文件选择代码
- 禁止高危操作: 不使用eval、exec等高危函数
- 禁止直接在回调中打开文件: 必须保存URI后异步打开

### 降级约束
- Picker拉起失败: 提示用户检查系统图库是否正常
- 文件读取失败: 检查URI权限和文件是否存在
- 权限不足: 提示用户申请必要权限或使用替代方案
- 用户取消选择: 返回空结果或提示用户重新选择

## 调用流程和步骤

### 步骤1: 导入必要模块

**导入模块**:
```typescript
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 步骤2: 创建PhotoSelectOptions配置选项

**创建选择选项**:
```typescript
// 创建图片-视频类型文件选择选项实例
const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();

// 配置可选的媒体文件类型
photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_VIDEO_TYPE;

// 配置媒体文件的最大数目
photoSelectOptions.maxSelectNumber = 5;

// 是否支持拍照
photoSelectOptions.isPhotoTakingSupported = true;

// 是否支持搜索
photoSelectOptions.isSearchSupported = true;

// 是否支持编辑照片
photoSelectOptions.isEditSupported = true;
```

**参数说明**:
- `MIMEType`: 媒体文件类型,可选值:
  - `IMAGE_TYPE`: 图片类型('image/*')
  - `VIDEO_TYPE`: 视频类型('video/*')
  - `IMAGE_VIDEO_TYPE`: 图片和视频类型('*/*')
  - `MOVING_PHOTO_IMAGE_TYPE`: 动态照片类型('image/movingPhoto')
- `maxSelectNumber`: 最大选择数量,最大值500,默认50
- `isPhotoTakingSupported`: 是否支持拍照,默认true
- `isSearchSupported`: 是否支持搜索,默认true
- `isEditSupported`: 是否支持编辑照片,默认true
- `isOriginalSupported`: 是否显示选择原图按钮,默认false

### 步骤3: 创建PhotoViewPicker实例并调用select接口

**使用Promise异步调用**:
```typescript
async function selectMediaFiles(): Promise<photoAccessHelper.PhotoSelectResult | null> {
  try {
    // 创建图库选择器实例
    const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
    
    // 调用select接口拉起图库界面进行文件选择
    const result = await photoViewPicker.select(photoSelectOptions);
    
    // 文件选择成功后,返回PhotoSelectResult结果集
    console.info('选择成功,返回结果: ' + JSON.stringify(result));
    console.info('选择的文件数量: ' + result.photoUris.length);
    
    return result;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`PhotoViewPicker.select failed with err: ${err.code}, ${err.message}`);
    return null;
  }
}
```

**使用Callback异步调用**:
```typescript
function selectMediaFilesCallback(callback: (result: photoAccessHelper.PhotoSelectResult | null, error?: BusinessError) => void): void {
  try {
    const photoViewPicker = new photoAccessHelper.PhotoViewPicker();
    
    photoViewPicker.select(photoSelectOptions, (err: BusinessError, photoSelectResult: photoAccessHelper.PhotoSelectResult) => {
      if (err) {
        console.error(`PhotoViewPicker.select failed with err: ${err.code}, ${err.message}`);
        callback(null, err);
        return;
      }
      
      console.info('选择成功,返回结果: ' + JSON.stringify(photoSelectResult));
      callback(photoSelectResult);
    });
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`PhotoViewPicker failed with err: ${err.code}, ${err.message}`);
    callback(null, err);
  }
}
```

### 步骤4: 处理PhotoSelectResult结果

**结果处理**:
```typescript
// 假设在组件中保存选中的URI列表
@State selectedUris: Array<string> = [];
@State selectedUriForRead: string = '';

// 处理选择结果
function handleSelectResult(result: photoAccessHelper.PhotoSelectResult): void {
  // 更新选中的URI列表
  this.selectedUris = result.photoUris;
  
  // 设置默认选中第一个URI用于读取操作
  if (this.selectedUris.length > 0) {
    this.selectedUriForRead = this.selectedUris[0];
  }
  
  // 检查是否选择了原图
  const isOriginal = result.isOriginalPhoto;
  console.info('是否原图: ' + isOriginal);
}
```

**PhotoSelectResult结构**:
- `photoUris`: Array<string> - 选择的媒体文件URI数组
- `isOriginalPhoto`: boolean - 是否为原图
- `contextRecoveryInfo`: ContextRecoveryInfo - 恢复上次退出时Picker现场的信息(API version 21+)
- `movingPhotoBadgeStates`: Array<MovingPhotoBadgeStateType> - 动态照片状态数组(API version 22+)

### 步骤5: 指定URI读取文件数据

**注意事项**: 不能在picker的回调里直接使用URI进行打开文件操作,需要定义一个全局变量保存URI,类似使用一个按钮去触发打开文件。

> **ArkTS约束**: 以下示例中`{ fd: number, file: fileIo.File }`和`{ data: ArrayBuffer, length: number }`等内联对象字面量类型在ArkTS中不支持,实际编译时需定义显式interface替代(详见"常见编译问题-问题5")。

**读取文件数据**:
```typescript
// 打开文件并获取文件描述符
function openFileByUri(uri: string): { fd: number, file: fileIo.File } | null {
  try {
    // 使用fileIo.openSync接口通过URI打开文件
    // 注意接口权限参数是fileIo.OpenMode.READ_ONLY
    const file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    console.info('file fd: ' + file.fd);
    return { fd: file.fd, file: file };
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('openSync failed with err: ' + err.message);
    return null;
  }
}

// 读取文件数据
function readFileData(fileObj: fileIo.File, bufferSize: number = 4096): { data: ArrayBuffer, length: number } | null {
  try {
    const buffer = new ArrayBuffer(bufferSize);
    const readLen = fileIo.readSync(fileObj.fd, buffer);
    console.info('readSync data to file succeed and buffer size is:' + readLen);
    return { data: buffer, length: readLen };
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('readSync failed with err: ' + err.message);
    return null;
  }
}

// 关闭文件
function closeFile(fileObj: fileIo.File): void {
  try {
    fileIo.closeSync(fileObj);
    console.info('close file succeed');
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error('closeSync failed with err: ' + err.message);
  }
}

// 完整的读取流程(需要在按钮点击等事件中调用)
async function readSelectedFile(): Promise<void> {
  if (this.selectedUriForRead === '') {
    console.error('No file selected');
    return;
  }
  
  // 打开文件
  const fileResult = openFileByUri(this.selectedUriForRead);
  if (!fileResult) {
    return;
  }
  
  // 读取文件数据
  const dataResult = readFileData(fileResult.file, 8192);
  if (dataResult) {
    console.info('File data read successfully, size: ' + dataResult.length);
    // 处理读取到的数据
  }
  
  // 关闭文件
  closeFile(fileResult.file);
}
```

### 步骤6: 指定URI获取图片或视频资源

**定义媒体资源处理器**:

> **ArkTS约束**: ArkTS不支持`type`关键字定义函数类型别名(如`type Callback = (data) => void`),需使用内联函数类型或interface替代。

```typescript
import { dataSharePredicates } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

// 定义媒体资源处理器
export class MediaAssetDataHandler implements photoAccessHelper.MediaAssetDataHandler<ArrayBuffer> {
  private callback?: (data: ArrayBuffer) => void;
  
  constructor(callback?: (data: ArrayBuffer) => void) {
    this.callback = callback;
  }
  
  // 使用箭头函数确保this引用不会丢失
  onDataPrepared = (data: ArrayBuffer) => {
    if (data === undefined) {
      console.error('Error occurred when preparing data');
      return;
    }
    console.info('on image data prepared');
    if (this.callback) {
      this.callback(data);
    }
  };
}
```

**获取媒体资源**:
```typescript
// 通过URI获取图片或视频资源
static async getMediaResourceByUri(
  uri: string, 
  context: common.Context, 
  callback?: MediaDataHandlerCallback
): Promise<void> {
  try {
    // 创建PhotoAccessHelper实例
    const phAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
    
    // 创建查询条件
    const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
    predicates.equalTo(photoAccessHelper.PhotoKeys.URI, uri);
    
    // 设置查询选项
    const fetchOptions: photoAccessHelper.FetchOptions = {
      fetchColumns: [photoAccessHelper.PhotoKeys.TITLE],
      predicates: predicates
    };
    
    // 查询资产
    const fetchResult: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> =
      await phAccessHelper.getAssets(fetchOptions);
    
    const photoAsset: photoAccessHelper.PhotoAsset = await fetchResult.getFirstObject();
    
    if (photoAsset) {
      console.info('getAssets photoAsset.uri : ' + photoAsset.uri);
      // 获取标题属性
      console.info('title : ' + photoAsset.get(photoAccessHelper.PhotoKeys.TITLE));
      
      // 设置请求选项
      const requestOptions: photoAccessHelper.RequestOptions = {
        deliveryMode: photoAccessHelper.DeliveryMode.HIGH_QUALITY_MODE,
      };
      
      // 请求图片数据
      await photoAccessHelper.MediaAssetManager.requestImageData(
        context, photoAsset, requestOptions, new MediaAssetDataHandler(callback));
      console.info('requestImageData successfully');
    } else {
      console.error('No asset found for URI: ' + uri);
    }
    
    // 关闭查询结果
    fetchResult.close();
  } catch (err) {
    console.error('getMediaResourceByUri failed with err: ' + err);
  }
}
```

**注意事项**:
- 出于对用户隐私安全的保护,对媒体资源EXIF中的地理位置和拍摄参数信息做了去隐私化处理
- 如果需要获取被去隐私化的EXIF信息,需要申请'ohos.permission.MEDIA_LOCATION'权限
- 调用`getAssets`接口查询媒体资产时,需要申请`ohos.permission.READ_IMAGEVIDEO`权限(user_grant),否则接口调用会因权限不足而失败
- `MediaAssetManager.requestImageData`接口同样依赖`ohos.permission.READ_IMAGEVIDEO`权限

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | Parameter error. Possible causes: 1. Mandatory parameters are left unspecified; 2. Incorrect parameter types; 3. Parameter verification failed. | 检查参数类型和取值范围,确保必填参数已指定 |
| 13900042 | Unknown error. | 检查系统状态,重试操作 |
| 23800151 | Scene parameters validate failed, possible causes:1. An illegal enumeration value was passed to PhotoSelectOptions.globalMovingPhotoState. | 检查枚举值是否合法,参考PhotoViewMIMETypes定义 |
| 13900001 | No such file or directory. | 检查文件路径和URI是否正确 |
| 13900002 | I/O error. | 检查文件读写权限和文件状态 |
| 13900004 | Permission denied. | 申请必要的权限或使用Picker选择 |
| 13900012 | Permission denied. | 申请文件访问权限 |
| 13900015 | File already exists. | 检查目标文件是否存在 |
| 13900020 | Invalid argument. | 检查参数格式和取值 |

## 编译和修复问题

### 依赖声明

> **重要说明**: 现代HarmonyOS(API 10+)中,Kit模块(如`@kit.MediaLibraryKit`、`@kit.CoreFileKit`等)通过SDK直接提供,无需在`module.json5`或`oh-package.json5`中声明`dependencies`字段。只需在代码中通过`import { photoAccessHelper } from '@kit.MediaLibraryKit'`导入即可。

**在module.json5中声明权限和模块配置**:
```json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": [
      "default",
      "tablet"
    ],
    "deliveryWithInstall": true,
    "installationFree": false,
    "pages": "$profile:main_pages",
    "abilities": [
      {
        "name": "EntryAbility",
        "srcEntry": "./ets/entryability/EntryAbility.ets",
        "description": "$string:EntryAbility_desc",
        "icon": "$media:layered_image",
        "label": "$string:EntryAbility_label",
        "startWindowIcon": "$media:startIcon",
        "startWindowBackground": "$color:start_window_background",
        "exported": true,
        "skills": [
          {
            "entities": ["entity.system.home"],
            "actions": ["ohos.want.action.home"]
          }
        ]
      }
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_IMAGEVIDEO",
        "reason": "$string:permission_read_imagevideo_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.MEDIA_LOCATION",
        "reason": "$string:permission_media_location_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**权限说明**:
- `ohos.permission.READ_IMAGEVIDEO`: user_grant权限,调用`getAssets`/`requestImageData`等接口查询和获取媒体资源数据时必需
- `ohos.permission.MEDIA_LOCATION`: user_grant权限,获取媒体资源EXIF中的地理位置和拍摄参数信息时必需
- Picker选择(select)本身无需申请权限,但后续通过URI获取媒体资源(getAssets)时需要READ_IMAGEVIDEO权限

### 环境要求
- HarmonyOS API version: 10及以上(首批接口)
- 元服务API version: 11及以上
- 开发工具: DevEco Studio 3.1及以上
- 运行环境: HarmonyOS设备,支持UIAbility
- **路径长度限制**: 构建缓存路径(`entry/build/.../filesInfo.txt`)可能超过Windows 260字符路径限制,建议工程根目录路径不超过80字符

### 常见编译问题

**问题1: 导入模块失败**
```
Error: Cannot find module '@kit.MediaLibraryKit' or '@kit.CoreFileKit'
```
**解决方法**: Kit模块通过SDK提供,无需声明dependencies;检查SDK版本是否支持该Kit

**问题2: PhotoSelectOptions类型错误**
```
Error: Property 'MIMEType' does not exist on type 'PhotoSelectOptions'
```
**解决方法**: 检查API版本是否支持该属性,部分属性需要特定API版本

**问题3: URI权限不足**
```
Error: Permission denied when opening file with URI
```
**解决方法**: 使用Picker返回的URI仅具有只读权限,确保使用READ_ONLY模式打开文件

**问题4: Picker重复拉起失败**
```
Error: PhotoViewPicker already exists
```
**解决方法**: 如果需要重复拉起PhotoViewPicker,需要先通过NavDestination或跟随进程销毁前一个photoViewPicker

**问题5: 对象字面量不能用作类型声明(arkts-no-obj-literals-as-types)**
```
Error: Object literals cannot be used as type declarations
```
**原因**: ArkTS不允许使用内联对象字面量作为类型注解,例如`Array<{ uri: string, type: string }>`或`Promise<{ data: ArrayBuffer, length: number } | null>`
**解决方法**: 定义显式interface替代内联对象字面量类型:
```typescript
// 错误写法(ArkTS不支持)
function getResult(): { data: ArrayBuffer, length: number } | null { ... }

// 正确写法(定义interface)
export interface FileDataResult {
  data: ArrayBuffer;
  length: number;
}
function getResult(): FileDataResult | null { ... }
```

**问题6: 对象字面量必须对应已声明的class或interface(arkts-no-untyped-obj-literals)**
```
Error: Object literal must correspond to some explicitly declared class or interface
```
**原因**: ArkTS中创建对象字面量(如`{ uri, type }`)时,必须确保该对象有对应的interface或class声明,且变量需有显式类型注解
**解决方法**: 为对象字面量变量添加类型注解,或先定义interface:
```typescript
// 错误写法
const item = { uri, type };  // 无类型注解

// 正确写法
export interface ProcessedItem {
  uri: string;
  type: string;
}
const item: ProcessedItem = { uri, type };
```

**问题7: 函数类型别名不支持**
```
Error: Type alias for function type is not allowed
```
**原因**: ArkTS不支持使用`type`关键字定义函数类型别名,例如`type Callback = (data: ArrayBuffer) => void`
**解决方法**: 使用内联函数类型替代:
```typescript
// 错误写法
type MediaDataHandlerCallback = (data: ArrayBuffer) => void;

// 正确写法
private callback?: (data: ArrayBuffer) => void;
```

**问题8: getAssets接口权限不足**
```
Warn: To use this API, you need to apply for the permissions: ohos.permission.READ_IMAGEVIDEO
```
**原因**: 调用`getAssets`、`requestImageData`等接口需要`ohos.permission.READ_IMAGEVIDEO`权限(user_grant)
**解决方法**: 在module.json5的requestPermissions中声明该权限,并在运行时通过`abilityAccessCtrl`请求用户授权

**问题9: 构建路径过长导致filesInfo.txt找不到**
```
Error: Failed to find file '...filesInfo.txt' during input file resolution
```
**原因**: 工程路径过长导致构建缓存路径超过Windows 260字符限制
**解决方法**: 将工程放在短路径下(如`C:\xxx`),确保工程根目录路径不超过80字符

## 常见问题与解决方法

### Q1: 如何在Picker回调中直接打开文件?
**原因**: select返回的URI权限是只读权限,不能在picker的回调里直接使用此URI进行打开文件操作
**解决方法**:
- 定义一个全局变量保存URI
- 使用一个按钮去触发打开文件操作
- 在按钮点击事件中异步打开文件

### Q2: 如何获取音频文件?
**原因**: Media Library Kit主要提供图片和视频的管理能力
**解决方法**:
- 当需要读取和保存音频文件时,请使用AudioViewPicker(音频选择器对象)
- 参考AudioViewPicker相关文档

### Q3: 如何获取完整的EXIF信息?
**原因**: 出于对用户隐私安全的保护,对媒体资源EXIF中的地理位置和拍摄参数信息做了去隐私化处理
**解决方法**:
- 申请相册管理模块权限'ohos.permission.MEDIA_LOCATION'
- 使用photoAccessHelper.getAssets获取资产后读取完整属性

### Q4: 如何配置动态照片选择?
**原因**: 动态照片需要特殊配置
**解决方法**:
- 设置MIMEType为photoAccessHelper.PhotoViewMIMETypes.MOVING_PHOTO_IMAGE_TYPE
- 注意该类型需要API version 12及以上

### Q5: 如何重复拉起Picker?
**原因**: PhotoViewPicker实例不能重复创建
**解决方法**:
- 如果需要重复拉起PhotoViewPicker,需要先通过NavDestination销毁前一个实例
- 或者跟随进程销毁前一个photoViewPicker
- 然后再创建新的实例

### Q6: 如何限制选择的文件大小?
**原因**: 默认配置不限制文件大小
**解决方法**:
- 使用PhotoSelectOptions的fileSizeFilter参数(API version 19+)
- 配置FilterOperator和BETWEEN等操作符
- 设置文件大小的上限和下限

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "selectedFiles": [
    "file://media/Photo/1/IMG_datetime_0001/displayName.jpg",
    "file://media/Photo/2/VID_datetime_0002/displayName.mp4"
  ],
  "fileCount": 2,
  "isOriginal": false,
  "mediaTypes": [
    "IMAGE",
    "VIDEO"
  ],
  "apiUsed": [
    "photoAccessHelper.PhotoSelectOptions",
    "photoAccessHelper.PhotoViewPicker.select",
    "photoAccessHelper.PhotoViewMIMETypes",
    "photoAccessHelper.PhotoSelectResult",
    "fileIo.openSync",
    "fileIo.readSync",
    "fileIo.closeSync"
  ],
  "apiVersion": "API version 10+",
  "metadataServiceSupport": true,
  "recommendations": [
    "建议在按钮点击事件中处理文件读取",
    "建议申请MEDIA_LOCATION权限获取完整EXIF信息",
    "建议使用NavDestination管理Picker实例生命周期"
  ]
}
```

## 参考文档

- [API开发指南](references/photoaccesshelper-photoviewpicker-guide.md)
- [PhotoViewPicker API参考](references/arkts-apis-photoaccesshelper-photoviewpicker.md)
- [PhotoSelectOptions API参考](references/arkts-apis-photoaccesshelper-class.md)
- [PhotoViewMIMETypes API参考](references/arkts-apis-photoaccesshelper-e.md)
- [MediaAssetDataHandler API参考](references/arkts-apis-photoaccesshelper-mediaassetdatahandler.md)

## 完整示例代码

- [ArkTS示例: 选择媒体文件并读取数据](assets/example_picker_select.ets)
- [ArkTS示例: 获取图片资源数据](assets/example_get_media_resource.ets)
- [配置文件示例](assets/module.json5)
