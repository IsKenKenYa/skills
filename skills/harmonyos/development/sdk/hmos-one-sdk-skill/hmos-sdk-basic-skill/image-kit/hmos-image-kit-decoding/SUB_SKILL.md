---
name: hmos-image-kit-decoding
description: 图片解码能力，覆盖ImageSource基础解码、Picture多图对象解码、DNG RAW数据获取、区域解码与下采样、内存优化解码，支持JPEG/PNG/GIF/HEIF/DNG等格式，API 6+基础、13+多图对象、15+内存优化、24+ RAW数据，适用于图片显示、HDR处理、大图预览、地图瓦片加载、传感器数据分析场景
---

# 图片解码(ArkTS)技能

## 功能描述

本技能提供基于ImageSource的图片解码能力，涵盖五个子功能：

| 子功能 | 核心API | 输出对象 | API版本 | 适用场景 |
|-------|---------|---------|---------|---------|
| 基础图片解码 | createPixelMap | PixelMap | 6+ | 图片显示、缩略图生成 |
| 多图对象解码 | createPicture | Picture(主图+辅助图+元数据) | 13+ | HDR图片处理、辅助图提取 |
| 获取RAW数据 | createImageRawData | ImageRawData | 24+ | 传感器数据分析、自定义算法 |
| 区域解码与下采样 | createPixelMap(含desiredRegion/desiredSize) | PixelMap | 7+/18+ | 局部放大、大图预览、地图瓦片 |
| 内存优化解码 | createPixelMapUsingAllocator | PixelMap | 15+ | 4K大图显示、高频动态加载 |

**支持格式**：JPEG、PNG、GIF、WebP、BMP、SVG、ICO、DNG、HEIC、TIFF、HEIFS、WBMP；API 26+支持AVIF/AVIS；API 22+支持专业相机格式(CR2/CR3/ARW/NEF等)内嵌预览图。部分格式解码能力依赖设备硬件，建议解码前用`image.getImageSourceSupportedFormats()`动态查询。

**解码处理差异**：
- JPEG、PNG、HEIF格式：解码过程中采用下采样策略，按最优采样率解码，效率更高
- 其他格式：先完整解码原图，再缩放至期望尺寸

**内存分配类型对比（内存优化子功能）**：

| 名称 | SHARE_MEMORY | DMA_ALLOC |
| --- | --- | --- |
| 工作原理 | 进程共享内存，通过CPU读写 | 解码器通过DMA写入dmabuf，GPU/显示直接使用 |
| 适用场景 | 后处理、算法中间结果交换 | 视频/图片硬解、预览、显示等高带宽场景 |
| 性能 | 4K图片单帧渲染约20ms（需纹理上传） | 4K图片单帧渲染约4ms（零拷贝） |
| 限制 | 需额外同步机制 | 依赖硬件DMA控制器，SVG不支持 |

**像素格式对比**：RGBA_8888每像素4字节（支持Alpha通道）；NV21/NV12(YUV 4:2:0)每像素约1.5字节（节省约62.5%内存，适合预览显示，SVG/TIFF不支持）。

## 使用场景

### 触发词
- "图片解码"、"解码图片"、"创建PixelMap" - 基础解码
- "解码HDR图片"、"创建Picture对象"、"获取辅助图"、"提取GAINMAP" - 多图对象解码
- "获取RAW数据"、"解码DNG"、"读取RAW格式" - RAW数据获取
- "图片区域解码"、"图片下采样"、"大图预览"、"图片瓦片加载" - 区域解码与下采样
- "图片解码内存优化"、"DMA内存分配"、"YUV像素格式"、"减少图片内存占用" - 内存优化

### 能做
- 将支持格式的图片文件解码为PixelMap用于显示或处理
- 将JPEG/HEIF图片解码为Picture多图对象，提取主图、辅助图(如GAINMAP增益图、DEPTH_MAP深度图)和元数据
- 将DNG格式图片解码为ImageRawData，获取传感器原始数据缓冲区和像素位数
- 仅解码图片的指定矩形区域（desiredRegion）或按期望尺寸下采样解码（desiredSize）
- 组合区域解码与下采样，通过cropAndScaleStrategy指定裁剪缩放顺序
- 使用SHARE_MEMORY/DMA_ALLOC内存分配类型和RGBA_8888/YUV像素格式优化解码性能
- 解码HDR图片、动图指定帧
- 通过沙箱路径、文件描述符、ArrayBuffer、RawFileDescriptor四种方式创建ImageSource

### 绝不做
- 不解码不支持的图片格式（Picture仅支持JPEG/HEIF，RAW仅支持DNG）
- 不支持并发调用同一ImageSource实例的方法
- 不解码超出原图范围的区域（区域坐标和大小必须在原图范围内）
- 不接受非正整数的区域大小和期望尺寸
- 不处理超过2GB原始像素内存的图片（建议使用下采样解码避免溢出）
- 不在主线程调用同步解码方法（会导致应用卡顿）
- 不在未设置cropAndScaleStrategy时同时使用desiredRegion和desiredSize
- 不对SVG格式使用DMA_ALLOC内存模式、不对SVG/TIFF使用YUV像素格式
- 不修改图片文件本身，不进行图片编码操作

### 补充
- Picture与PixelMap适用场景不同：PixelMap适合单图显示和基础处理，Picture适合HDR/辅助图/元数据处理
- 同时设置desiredRegion和desiredSize时，建议设置cropAndScaleStrategy为CROP_FIRST以保证解码效果一致
- HDR图片解码和硬件解码必须使用DMA_ALLOC内存模式，SVG必须使用SHARE_MEMORY
- PixelMap最大序列化大小为128MB，单张图片像素内存不超过2GB
- 图片占用内存较大，使用完成后必须主动调用release方法释放ImageSource和PixelMap/Picture
- 建议在Worker线程中执行大图解码以避免阻塞主线程

## 调用规范和规则

### 输入约束
- 图片格式：可通过`image.getImageSourceSupportedFormats()`查询支持的格式列表
- 文件路径：必须为应用沙箱路径或有效的资源文件路径
- 文件描述符：必须为可读的有效文件描述符
- ArrayBuffer：必须包含完整的图片数据
- 动图序号(index)：取值范围[0, (帧数-1)]
- 区域参数：x>=0, y>=0, width>0, height>0, 且x+width<=原图宽度, y+height<=原图高度
- 期望尺寸(desiredSize)：必须为正整数
- 辅助图类型：必须为有效的AuxiliaryPictureType枚举值
- 内存分配类型：SHARE_MEMORY、DMA_ALLOC、AUTO
- 像素格式：RGBA_8888、NV21、NV12

### 执行约束
- ImageSource的所有方法均不支持并发调用，同一实例必须串行调用
- PixelMap序列化大小最大128MB，计算公式：宽*高*每像素占用字节数
- 单张图片像素内存不超过2GB（stride × height ≤ 2GB）
- 同步方法会阻塞当前线程，不建议在主线程调用
- 释放时机：所有异步方法完成后再调用release

### 内容约束
- 禁止使用无效的图片路径或已释放的ImageSource/PixelMap/Picture实例
- 禁止在主线程解码大图片
- 禁止并发调用ImageSource的异步方法
- 禁止设置不支持的解码参数（如SVG使用DMA_ALLOC、SVG/TIFF使用YUV格式）
- 禁止对不包含辅助图的图片强制获取辅助图

### 降级约束
- 图片格式不支持：提示用户更换格式或查询supportedFormats列表
- 图片过大导致内存不足：使用desiredSize下采样或desiredRegion区域解码
- 区域超出原图范围：返回错误码62980115，可降级为完整解码原图
- HDR解码平台不支持：自动降级为SDR解码
- 内存分配类型不支持：根据图片格式自动降级（HDR必须DMA_ALLOC，SVG必须SHARE_MEMORY）
- 辅助图不存在：getAuxiliaryPicture返回null，需null判断

## 调用流程和步骤

### 步骤1：导入模块与查询设备能力

```typescript
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { resourceManager } from '@kit.LocalizationKit';

// 查询设备支持的解码格式（部分格式依赖硬件）
const formats = image.getImageSourceSupportedFormats();
console.info('Supported formats: ' + formats);
```

### 步骤2：获取图片资源并创建ImageSource

支持四种创建方式（以沙箱路径为例，其余方式见完整示例代码）：

```typescript
const filePath: string = context.cacheDir + '/' + fileName;
const imageSource: image.ImageSource = image.createImageSource(filePath);
```

四种方式：沙箱路径、文件描述符(fileIo.openSync获取fd)、ArrayBuffer(resourceManager.getRawFileContent)、RawFileDescriptor(resourceManager.getRawFd)。

### 步骤3a：基础图片解码（createPixelMap）

```typescript
async function decodeImage(imageSource: image.ImageSource): Promise<image.PixelMap | undefined> {
  const decodingOptions: image.DecodingOptions = {
    editable: true,
    desiredPixelFormat: image.PixelMapFormat.RGBA_8888,
    desiredDynamicRange: image.DecodingDynamicRange.AUTO,
  };
  try {
    const pixelMap = await imageSource.createPixelMap(decodingOptions);
    const info = await pixelMap.getImageInfo();
    console.info(`Decoded: ${info.size.width}x${info.size.height}, isHdr=${info.isHdr}`);
    return pixelMap;
  } catch (error) {
    console.error(`Decode failed: ${(error as BusinessError).code}`);
    return undefined;
  }
}
```

动图指定帧解码：在DecodingOptions中设置`index`参数（取值范围[0, 帧数-1]）。HDR解码：设置`desiredDynamicRange: image.DecodingDynamicRange.HDR`。

### 步骤3b：多图对象解码（createPicture）

```typescript
async function decodePicture(imageSource: image.ImageSource): Promise<void> {
  const options: image.DecodingOptionsForPicture = {
    desiredAuxiliaryPictures: [image.AuxiliaryPictureType.GAINMAP]
  };
  try {
    const picture = await imageSource.createPicture(options);
    const mainPixelmap = picture.getMainPixelmap();           // 获取主图
    const gainMap = picture.getAuxiliaryPicture(image.AuxiliaryPictureType.GAINMAP);
    if (gainMap !== null) {
      const info = gainMap.getAuxiliaryPictureInfo();
      console.info(`GainMap: ${info.size.width}x${info.size.height}`);
      gainMap.release();
    }
    const hdrPixelmap = await picture.getHdrComposedPixelmap(); // 合成HDR图
    picture.release();
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Picture decode failed: ${err.code}, ${err.message}`);
  }
}
```

辅助图类型：GAINMAP(HDR增益图)、DEPTH_MAP(深度图)、UNREFOCUS_MAP(未重对焦原图)、LINEAR_MAP(线性图)、FRAGMENT_MAP(水印裁剪图)。

### 步骤3c：获取RAW数据（createImageRawData，API 24+）

```typescript
async function getRawData(imageSource: image.ImageSource): Promise<void> {
  try {
    const data = await imageSource.createImageRawData();
    if (data.bitsPerPixel === 16 && data.buffer) {
      const array = new Uint16Array(data.buffer);
      console.info(`RAW data length: ${array.byteLength}, bitsPerPixel: ${data.bitsPerPixel}`);
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Get RAW data failed: ${err.code}`);
  }
}
```

仅支持DNG格式。bitsPerPixel为16时使用Uint16Array读取数据。

### 步骤3d：区域解码与下采样

```typescript
// 区域解码：仅解码指定矩形区域
async function decodeRegion(imageSource: image.ImageSource): Promise<image.PixelMap | undefined> {
  const options: image.DecodingOptions = {
    desiredRegion: { size: { width: 1000, height: 1000 }, x: 0, y: 0 }
  };
  return await imageSource.createPixelMap(options);
}

// 下采样解码：按期望尺寸解码大图
async function downsampleDecode(imageSource: image.ImageSource): Promise<image.PixelMap | undefined> {
  const options: image.DecodingOptions = {
    desiredSize: { width: 512, height: 512 }
  };
  return await imageSource.createPixelMap(options);
}

// 组合使用：区域解码+下采样，指定裁剪缩放顺序
async function combinedDecode(imageSource: image.ImageSource): Promise<image.PixelMap | undefined> {
  const options: image.DecodingOptions = {
    desiredRegion: { size: { width: 2000, height: 2000 }, x: 1000, y: 500 },
    desiredSize: { width: 512, height: 512 },
    cropAndScaleStrategy: image.CropAndScaleStrategy.CROP_FIRST  // 先裁剪再缩放（推荐）
  };
  return await imageSource.createPixelMap(options);
}
```

前置校验：用getImageInfo()获取原图尺寸，验证区域参数在原图范围内(x+width<=原图宽度, y+height<=原图高度)。

### 步骤3e：内存优化解码（createPixelMapUsingAllocator，API 15+）

```typescript
async function decodeWithOptimizedMemory(imageSource: image.ImageSource): Promise<void> {
  const options: image.DecodingOptions = {
    desiredPixelFormat: image.PixelMapFormat.NV21  // YUV格式节省62.5%内存
  };
  try {
    const pixelmap = await imageSource.createPixelMapUsingAllocator(options, image.AllocatorType.DMA);
    const info = await pixelmap.getImageInfo();
    console.info(`stride=${info.stride}, size=${info.size.width}x${info.size.height}`);
    const memorySize = info.stride * info.size.height;  // DMA内存按stride计算
    console.info(`Memory: ${(memorySize / 1024 / 1024).toFixed(2)} MB`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Optimized decode failed: ${err.code}`);
  }
}
```

内存类型选择：HDR/硬件解码必须DMA_ALLOC，SVG必须SHARE_MEMORY，不确定用AUTO。DMA_ALLOC可实现零拷贝纹理上传，4K图片渲染从20ms降至4ms。

### 步骤4：释放资源

```typescript
// ImageSource：createPixelMap/createPicture成功后，如不再使用可立即释放
await imageSource.release();
// PixelMap：使用Image组件显示无需手动释放；自行处理时在页面切换/退后台时释放
await pixelMap.release();
// Picture：使用完成后调用release
picture.release();
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误：必填参数未指定、类型错误或验证失败 | 检查参数类型和取值范围 |
| 501 | 资源不可用（跨线程传递后原对象无法调用） | 检查PixelMap是否跨线程传递 |
| 62980096 | 操作失败：图片上传异常、解码过程异常、内存不足 | 检查图片数据完整性，清理内存后重试 |
| 62980100 | 图片解码错误 | 检查图片格式和数据 |
| 62980101 | 图片输入数据错误 | 检查图片路径、格式和大小 |
| 62980103 | 图片数据/类型不支持 | 查询supportedFormats，更换图片格式 |
| 62980106 | 图片数据太大 | 压缩图片或使用区域解码 |
| 62980110 | 图片源数据不正确 | 检查图片文件是否损坏 |
| 62980111 | 图片源数据不完整 | 检查图片文件是否完整 |
| 62980112 | 图片格式不匹配 | 更换匹配类型的图片 |
| 62980113 | 未知图片格式 | 更换支持的图片格式 |
| 62980115 | 无效的图片参数 | 检查desiredRegion、desiredSize参数范围 |
| 62980116 | 解码图片失败 | 尝试使用默认参数解码 |
| 62980118 | 创建图片插件失败 | 检查系统是否支持该格式 |
| 7700101 | 图片源错误：无效宽高、源数据不完整 | 验证图片文件完整性和尺寸 |
| 7700102 | 不支持的MIME类型（Picture仅支持JPEG/HEIF） | 转换图片格式为JPEG/HEIF |
| 7700103 | 图片过大：超出内存限制 | 压缩图片或使用下采样解码 |
| 7700201 | 不支持的内存分配类型 | HDR必须DMA_ALLOC，SVG必须SHARE_MEMORY |
| 7700203 | 不支持的选项：无法转换为指定像素格式 | SVG/TIFF不支持YUV，使用RGBA_8888 |
| 7700301 | 解码失败：解码过程异常或内存不足 | 检查图片数据完整性，释放其他内存 |
| 7700302 | 内存分配失败：内存不足 | 释放其他PixelMap，缩小尺寸，使用SHARE_MEMORY |
| 7600201 | 不支持的操作：图片不包含gainmap或主图内存类型不是DMA | 检查图片是否包含辅助图 |
| 7600202 | 不支持的元数据：类型不匹配 | 检查MetadataType是否正确 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ImageKit": "latest",
    "@kit.BasicServicesKit": "latest",
    "@kit.AbilityKit": "latest",
    "@kit.CoreFileKit": "latest",
    "@kit.LocalizationKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS API version：6+（基础解码），13+（Picture），15+（内存优化），18+（cropAndScaleStrategy），24+（RAW数据）
- 开发环境：DevEco Studio 3.1+

### 常见编译问题

**问题1：导入模块错误** `Cannot find module '@kit.ImageKit'`
解决：检查项目SDK配置，确保compatibleSdkVersion符合要求。

**问题2：API不存在** `Property 'createImageRawData' does not exist on type 'ImageSource'`
解决：确认API版本要求（createImageRawData需24+，createPixelMapUsingAllocator需15+，createPicture需13+，cropAndScaleStrategy需18+），在module.json5中配置minAPIVersion。

**问题3：内存分配类型不支持** `Unsupported allocator type (7700201)`
解决：HDR/硬件解码必须DMA_ALLOC，SVG必须SHARE_MEMORY。

**问题4：内存溢出** `Failed to decode image: insufficient memory`
解决：使用desiredSize下采样解码降低分辨率，或使用desiredRegion区域解码减少解码区域。

## 常见问题与解决方法

### Q1：如何选择解码对象（PixelMap vs Picture）？
PixelMap是单一像素数据，适合单图显示和裁剪/缩放/旋转等基础处理，可直接传给Image组件显示。Picture包含主图+辅助图+元数据，适合HDR处理、辅助图提取(如GAINMAP)和元数据操作。需直接显示单张图片用PixelMap，需处理HDR/辅助图/元数据用Picture。

### Q2：大图解码内存占用过高怎么办？
使用desiredSize参数进行下采样解码（解码器自动选择最优采样率，JPEG/PNG/HEIF格式效率更高）；使用desiredRegion参数进行区域解码仅解码需要部分；对于超过2GB像素内存的图片必须使用下采样解码。内存优化场景可使用createPixelMapUsingAllocator配合YUV格式（节省约62.5%内存）和DMA_ALLOC（零拷贝，4K渲染20ms降至4ms）。

### Q3：如何确定区域解码参数在原图范围内？
使用ImageSource.getImageInfo()获取原图尺寸，验证 x + desiredRegion.size.width <= 原图宽度 且 y + desiredRegion.size.height <= 原图高度。区域大小和期望尺寸必须为正整数。同时设置desiredRegion和desiredSize时建议设置cropAndScaleStrategy为CROP_FIRST（先裁剪再缩放），保证不同格式解码效果一致。

### Q4：何时释放ImageSource和PixelMap/Picture？
ImageSource：createPixelMap/createPicture成功后，如不再使用其他方法可立即释放（解码得到的PixelMap是独立实例，不受影响）。PixelMap：使用Image组件显示无需手动释放；自行处理时在页面切换或退后台时释放。Picture：使用完成后调用release()。释放前确保所有异步方法执行完成。建议用onMemoryLevel监听系统内存变化，低内存时主动释放非关键PixelMap。

### Q5：如何获取并处理DMA内存的stride参数？
使用getImageInfo()获取stride值。stride描述图片在内存中每行像素数据的存储宽度，DMA内存必须满足硬件对齐要求（stride值需为硬件平台要求字节数的整数倍）。计算内存占用用 stride × height（不是width × height）。对DMA_ALLOC申请的PixelMap执行编辑等操作时必须使用stride参数。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "decodeType": "pixelmap | picture | rawdata | region_downsample | memory_optimized",
  "imageSize": { "width": 1920, "height": 1080 },
  "isHdr": false,
  "pixelFormat": "RGBA_8888",
  "allocatorType": "DMA_ALLOC",
  "stride": 1920,
  "region": { "x": 1000, "y": 500, "width": 2000, "height": 2000 },
  "cropAndScaleStrategy": "CROP_FIRST",
  "auxiliaryPictureType": "GAINMAP",
  "apiUsed": [
    "image.createImageSource",
    "imageSource.createPixelMap",
    "pixelMap.getImageInfo",
    "imageSource.release"
  ]
}
```

## 参考文档

- [区域解码与下采样开发指南](references/region-downsampling-guide.md)
- [区域解码与下采样API参考](references/region-downsampling-api-reference.md)
- [基础图片解码开发指南](references/image-decoding-guide.md)
- [多图对象解码开发指南](references/picture-decoding-guide.md)
- [RAW数据获取开发指南](references/raw-data-guide.md)
- [内存优化开发指南](references/memory-optimization-guide.md)
- [图片接口参考(Interfaces)](references/image-interfaces.md)

## 完整示例代码

- [组合区域解码与下采样示例](assets/combined_decode_example.ets) - 区域解码+下采样+裁剪缩放策略
- [基础图片解码完整示例](assets/image-decoding-complete-example.ets) - 含四种ImageSource创建方式
- [多图对象解码完整示例](assets/picture-decoding-complete.ets) - 含辅助图提取和HDR合成
- [DNG RAW数据获取示例](assets/image-raw-data-example.ets) - 含四种创建方式和Uint16Array读取
- [DMA内存+YUV格式解码示例](assets/example_dma_yuv.ets) - 内存优化解码
- [PixelMap内存管理示例](assets/example_memory_management.ets) - 含onMemoryLevel监听和批量释放
