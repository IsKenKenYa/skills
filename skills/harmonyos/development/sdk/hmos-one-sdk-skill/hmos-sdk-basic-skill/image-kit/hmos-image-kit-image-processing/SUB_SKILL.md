---
name: hmos-image-kit-image-processing
description: 实现ArkTS与Native层图片编辑与处理,涵盖PixelMap图像变换/位图读写/Exif编辑/ImageEffect滤镜链/HDR单双层转换/色彩空间转换/图片缩放与元数据生成,覆盖ArkTS PixelMap与C API,需DMA内存及API 7+/12+/13+,适用于图片编辑、滤镜特效、HDR内容适配、图库相机应用开发场景
---

# 图片编辑与处理技能

## 功能描述

本技能提供HarmonyOS Image Kit图片编辑与处理能力，覆盖ArkTS与Native(C/C++)两套开发体系，包含图像变换、位图读写、Exif编辑、滤镜效果、HDR转换、色彩空间转换、缩放增强与元数据生成共10类子功能。

### 子功能对比

| 子功能 | 语言/模块 | 核心API | 起始版本 | 关键约束 |
|---|---|---|---|---|
| PixelMap图像变换 | ArkTS @kit.ImageKit | crop/scale/translate/rotate/flip/opacity | 9+(同步12+) | YUV不支持透明度；最大128MB |
| PixelMap位图操作 | ArkTS @kit.ImageKit | readPixelsToBuffer/writePixels/clone/concat | 7+(同步12+) | 拼接需同宽同格式；最大128MB |
| Exif读取与编辑 | C Image_NativeModule | OH_ImageSourceNative_GetImageProperty/ModifyImageProperty | 12+(部分20+) | 需读/写权限；DNG不支持修改 |
| Native Pixelmap位图操作 | C pixelmap_native.h | OH_PixelmapNative_CreatePixelmap/ReadPixels/Scale/ConvertAlphaFormat | 12+ | 默认BGRA_8888；资源逆序释放 |
| ImageEffect滤镜编辑 | C image_effect.h | OH_ImageEffect_Create/AddFilter/Start；OH_EffectFilter_Render | 12+(纹理20+) | 输入输出类型须一致；纹理不能同块 |
| 色彩空间转换 | C image_processing.h | OH_ImageProcessing_ConvertColorSpace | 13+ | PixelMap须DMA内存；32*32~8880*8880 |
| HDR双层转单层 | C image_processing.h | OH_ImageProcessing_Compose | 13+ | 8bit SDR+Gainmap→10bit HDR；DMA内存 |
| HDR单层转双层 | C image_processing.h | OH_ImageProcessing_Decompose | 13+ | 10bit HDR→8bit SDR+Gainmap；DMA内存 |
| 图片缩放与增强 | C image_processing.h | OH_ImageProcessing_EnhanceDetail | 13+ | 仅SDR；RGBA/BGRA/NV12/NV21；4档质量 |
| 动态元数据生成 | C image_processing.h | OH_ImageProcessing_GenerateMetadata | 13+ | 仅HDR(BT2020)；10bit格式；DMA内存 |

## 使用场景

### 触发词
- 裁剪/缩放/旋转/翻转/偏移/透明度图片；PixelMap变换
- 读取/写入像素数据；深拷贝位图；纵向拼接位图；图片像素处理
- 读取图片Exif信息；修改图片拍摄参数；获取GPS/方向/焦距
- 创建Native Pixelmap；AlphaType预乘转换；提取主色调/平均颜色
- 图片滤镜处理；亮度/对比度调节；自定义滤镜；滤镜链；相机预览实时滤镜
- 图片色彩空间转换；HDR转SDR；SDR转HDR
- 双层HDR转单层；HDR图片合成；Gainmap合成
- HDR单层转双层；HDR图片分解
- 图片缩放；图片放大/缩小；图片超分；清晰度增强
- 生成HDR元数据；HDR Vivid元数据；10bit HDR图片处理

### 能做
- ArkTS：对PixelMap执行裁剪/缩放/偏移/旋转/翻转/透明度调整；读写整图或区域像素；深拷贝并改变像素格式；纵向拼接同宽位图
- Native(C)：创建/读写OH_PixelmapNative并获取宽高/格式/rowStride；执行变换与AlphaType转换；提取平均颜色
- Exif：读取/修改JPG/PNG/HEIF/WebP/DNG的拍摄参数与GPS信息
- ImageEffect：以Pixelmap/NativeBuffer/URI/纹理/NativeWindow为输入添加滤镜链，注册自定义滤镜，序列化/反序列化效果器
- ImageProcessing：执行色彩空间转换、HDR单双层互转、缩放增强、HDR动态元数据生成，并支持能力查询

### 绝不做
- 不处理已释放的PixelMap/PixelmapNative/ImageProcessing实例
- 不对YUV格式设置透明度或createAlphaPixelmap
- 不对非DMA内存PixelMap执行色彩空间/HDR/缩放/元数据操作
- 不处理超出分辨率范围(小于32*32或大于8880*8880)的ImageProcessing图片
- 不对DNG格式修改Exif；不绕过权限读取GPS等隐私Exif
- 不在纹理输入场景使用相同的输入输出纹理
- 不在ImageEffect已释放实例或未注册的自定义滤镜名上调用方法
- 不跳过OH_ImageProcessing_IsXxxSupported能力查询直接执行转换
- 不在实例未销毁时调用OH_ImageProcessing_DeinitializeEnvironment

### 补充
- PixelMap最大序列化128MB，超过会送显失败；建议缩放倍数取非负数，负数产生翻转
- 旋转非90整数倍会改变图片尺寸；偏移后尺寸变为width+X/height+Y
- readPixelsToBuffer与writeBufferToPixels成对使用；readPixels与writePixels成对使用，避免像素格式不一致造成异常
- Native资源释放须按创建顺序逆序：先Release Pixelmap，再Release InitializationOptions/ImageInfo
- 跨线程须用Worker；PixelMap跨线程后原线程所有接口不可调用(报错501)，可用setTransferDetached(true)断开
- ImageProcessing部分能力依赖厂商支持，建议使用前调用IsXxxSupported查询

## 调用规范和规则

### 输入约束
- ArkTS PixelMap：须由image.createPixelMap或ImageSource解码创建；裁剪region不得超出原图；透明度rate∈(0,1]；缩放倍数建议非负
- C PixelmapNative：缓冲区大小须匹配宽*高*每像素字节数；像素格式须为PIXEL_FORMAT枚举；裁剪region须在图像范围内
- Exif：图片须含Exif信息且格式为JPG/PNG/HEIF/WebP+/DNG+；属性键须为OHOS_IMAGE_PROPERTY_XXX；值长度建议≤1024字节
- ImageEffect：输入支持Pixelmap/NativeBuffer/URI(Jpeg/Heif)/纹理/NativeWindow；滤镜数受EFFECT_EFFECT_NUMBER_LIMITED限制
- ImageProcessing：PixelMap须DMA内存；分辨率32*32~8880*8880；缩放HIGH档要求512~2000像素；HDR/元数据需10bit格式(YCBCR_P010/YCRCB_P010/RGBA_1010102)

### 执行约束
- 内存：PixelMap最大128MB；ImageProcessing单图2GB限制；建议用onMemoryLevel监听
- 并发：同一PixelMap不支持并发操作；ImageProcessing建议单实例保证实时响应
- 顺序：先获取图片信息再变换；先IsXxxSupported查询再执行ImageProcessing操作
- 资源：所有创建的OH_PixelmapNative/OH_Pixelmap_InitializationOptions/OH_Pixelmap_ImageInfo/OH_ImageProcessing/NativeWindow须主动释放

### 内容约束
- 禁止空指针：操作前确认对象已初始化且未释放
- 禁止越界：裁剪/读写区域不得超出图像范围
- 禁止无效值：透明度rate不为0；缩放倍数不为0；色彩空间组合须在规格表内
- 隐私保护：未经授权不得展示或上传含GPS等隐私信息的Exif数据

### 降级约束
- 内存不足：提示降低分辨率或分批处理；ImageEffect减少滤镜数量
- 能力不支持：ImageProcessing调用IsXxxSupported查询并列出支持组合；提示更换设备
- 格式不支持：YUV无法设透明度需转RGBA；非DMA内存需重建PixelMap
- 参数错误：检查region/rate/色彩空间/像素格式取值范围

## 调用流程和步骤

### 一、ArkTS PixelMap图像变换

```typescript
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 1. 获取图片信息
const info = pixelMap.getImageInfoSync();

// 2. 裁剪(异步) / cropSync(同步,API12+)
const region: image.Region = { x: 0, y: 0, size: { width: 400, height: 400 } };
await pixelMap.crop(region).catch((e: BusinessError) => console.error(`code=${e.code}`));

// 3. 缩放(可指定抗锯齿级别)
await pixelMap.scale(0.5, 0.5, image.AntiAliasingLevel.HIGH);

// 4. 旋转/翻转/偏移/透明度
await pixelMap.rotate(90);            // 顺时针90°
await pixelMap.flip(false, true);     // 垂直翻转
await pixelMap.translate(100, 100);   // 偏移
await pixelMap.opacity(0.5);          // 透明度(YUV不支持)

// 5. 创建变换副本(不修改原图)
const scaled = await pixelMap.createScaledPixelMap(2.0, 2.0, image.AntiAliasingLevel.HIGH);

// 6. 释放
pixelMap.release();
```

### 二、ArkTS PixelMap位图操作

```typescript
import { image } from '@kit.ImageKit';

// 1. 获取位图信息
const pixelBytes = pixelMap.getPixelBytesNumber();   // 总字节数
const rowBytes = pixelMap.getBytesNumberPerRow();    // 每行字节数

// 2. 整图读写(readPixelsToBuffer/writeBufferToPixels成对使用)
const buffer = new ArrayBuffer(pixelBytes);
await pixelMap.readPixelsToBuffer(buffer);
// 修改buffer...
await pixelMap.writeBufferToPixels(buffer);

// 3. 区域读写(固定BGRA_8888格式)
const area: image.PositionArea = {
  pixels: new ArrayBuffer(8), offset: 0, stride: 8,
  region: { size: { height: 1, width: 2 }, x: 0, y: 0 }
};
await pixelMap.readPixels(area);
// 修改area.pixels...
await pixelMap.writePixels(area);

// 4. 深拷贝并改变像素格式(不支持转RGBA_1010102/YCBCR_P010/YCRCB_P010/ASTC_4x4)
const imageInfo = pixelMap.getImageInfoSync();
const opts: image.InitializationOptions = {
  srcPixelFormat: imageInfo.pixelFormat,
  pixelFormat: image.PixelMapFormat.BGRA_8888,
  alphaType: imageInfo.alphaType, size: imageInfo.size
};
const cloned = await image.createPixelMap(buffer, opts);
```

### 三、Native Exif读取与编辑

```cpp
// CMake: target_link_libraries(entry PUBLIC libhilog_ndk.z.so libimage_source.so)
#include <multimedia/image_framework/image/image_source_native.h>

// 1. 创建ImageSourceNative
OH_ImageSourceNative *source = nullptr;
char uri[] = "file:///path/to/image.jpg";
OH_ImageSourceNative_CreateFromUri(uri, strlen(uri), &source);

// 2. 读取Exif属性(推荐GetImagePropertyWithNull,返回值带'\0')
Image_String key = { "Orientation", strlen("Orientation") };
Image_String value = { nullptr, 0 };
Image_ErrorCode err = OH_ImageSourceNative_GetImagePropertyWithNull(source, &key, &value);
if (err == IMAGE_SUCCESS && value.data) {
    printf("Orientation=%s", value.data);
    free(value.data);
}

// 3. 修改Exif属性(需写权限;DNG不支持)
Image_String setKey = { "Orientation", strlen("Orientation") };
Image_String setValue = { "6", 1 };
OH_ImageSourceNative_ModifyImageProperty(source, &setKey, &setValue);

// 4. 释放
OH_ImageSourceNative_Release(source);
```

### 四、Native Pixelmap位图操作

```cpp
// CMake: target_link_libraries(entry PUBLIC libhilog_ndk.z.so libpixelmap.so)
#include <multimedia/image_framework/image/pixelmap_native.h>

// 1. 创建InitializationOptions并设参
OH_Pixelmap_InitializationOptions *opts = nullptr;
OH_PixelmapInitializationOptions_Create(&opts);
OH_PixelmapInitializationOptions_SetWidth(opts, 6);
OH_PixelmapInitializationOptions_SetHeight(opts, 4);
OH_PixelmapInitializationOptions_SetPixelFormat(opts, PIXEL_FORMAT_RGBA_8888);
OH_PixelmapInitializationOptions_SetAlphaType(opts, PIXELMAP_ALPHA_TYPE_UNKNOWN);

// 2. 创建Pixelmap并读写像素
uint8_t data[96]; /* RGBA_8888 6*4 */
OH_PixelmapNative *pixelmap = nullptr;
OH_PixelmapNative_CreatePixelmap(data, 96, opts, &pixelmap);
uint8_t dst[96]; size_t dstSize = 96;
OH_PixelmapNative_ReadPixels(pixelmap, dst, &dstSize);
OH_PixelmapNative_WritePixels(pixelmap, data, 96);

// 3. 变换: Opacity/Scale/Translate/Rotate/Flip/Crop
OH_PixelmapNative_Opacity(pixelmap, 0.5);
OH_PixelmapNative_Scale(pixelmap, 2.0, 1.0);
OH_PixelmapNative_Rotate(pixelmap, 90.0);
Image_Region region = { 100, 100, 6, 4 };
OH_PixelmapNative_Crop(pixelmap, &region);

// 4. AlphaType转换(源UNPREMULTIPLIED→目标PREMULTIPLIED)
OH_PixelmapNative_ConvertAlphaFormat(srcPixelmap, dstPixelmap, true);

// 5. 释放(逆序)
OH_PixelmapNative_Release(pixelmap);
OH_PixelmapInitializationOptions_Release(opts);
```

### 五、ImageEffect滤镜编辑

```cpp
// CMake: target_link_libraries(entry PUBLIC libace_ndk.z.so libimage_effect.so libpixelmap.so)
#include <multimedia/image_effect/image_effect.h>
#include <multimedia/image_effect/image_effect_filter.h>
#include <multimedia/image_effect/image_effect_errors.h>

// 1. 创建效果器并添加滤镜(可多次AddFilter组成滤镜链)
OH_ImageEffect *effect = OH_ImageEffect_Create("ImageEdit");
OH_EffectFilter *filter = OH_ImageEffect_AddFilter(effect, OH_EFFECT_BRIGHTNESS_FILTER);
ImageEffect_Any val = { .dataType = ImageEffect_DataType::EFFECT_DATA_TYPE_FLOAT,
                        .dataValue.floatValue = 50.0f };
OH_EffectFilter_SetValue(filter, OH_EFFECT_FILTER_INTENSITY_KEY, &val);

// 2. 设置输入输出(Pixelmap/NativeBuffer/URI/纹理/NativeWindow)
OH_ImageEffect_SetInputPixelmap(effect, inputPixelmap);
OH_ImageEffect_SetOutputPixelmap(effect, outputPixelmap);

// 3. 启动并释放
OH_ImageEffect_Start(effect);
OH_ImageEffect_Release(effect);

// 快速单滤镜: OH_EffectFilter_Create → SetValue → Render(input, output) → Release
```

### 六~十、ImageProcessing色彩/HDR/缩放/元数据(共享流程)

```cpp
// CMake: target_link_libraries(entry PUBLIC libimage_processing.so libpixelmap.so libnative_color_space_manager.so)
#include <multimedia/video_processing_engine/image_processing.h>
#include <multimedia/video_processing_engine/image_processing_types.h>

// 公共步骤0(可选): 初始化环境(进程首次使用时,减少Create耗时)
OH_ImageProcessing_InitializeEnvironment();

// 公共步骤1: 配置色彩空间信息并查询能力
ImageProcessing_ColorSpaceInfo src = { DISPLAY_P3, HDR_METADATA_TYPE_BASE, PIXEL_FORMAT_RGBA_8888 };
ImageProcessing_ColorSpaceInfo dst = { BT2020_HLG, HDR_METADATA_TYPE_ALTERNATE, PIXEL_FORMAT_RGBA_1010102 };
// 各子功能调用对应IsXxxSupported

// 公共步骤2: 创建实例(type决定子功能)
OH_ImageProcessing *instance = nullptr;
OH_ImageProcessing_Create(&instance, IMAGE_PROCESSING_TYPE_XXX); // 见下表

// 公共步骤3: 执行操作(调用对应函数)
// 公共步骤4: OH_ImageProcessing_Destroy(instance); 若初始化过环境则OH_ImageProcessing_DeinitializeEnvironment()
```

| 子功能 | Create的type | 能力查询 | 执行函数 |
|---|---|---|---|
| 色彩空间转换 | IMAGE_PROCESSING_TYPE_COLOR_SPACE_CONVERSION | IsColorSpaceConversionSupported(src,dst) | OH_ImageProcessing_ConvertColorSpace(instance,src,dst) |
| HDR双层转单层 | IMAGE_PROCESSING_TYPE_COMPOSITION | IsCompositionSupported(src,gain,dst) | OH_ImageProcessing_Compose(instance,sdr,gainmap,hdr) |
| HDR单层转双层 | IMAGE_PROCESSING_TYPE_DECOMPOSITION | IsDecompositionSupported(src,dst,dstGain) | OH_ImageProcessing_Decompose(instance,hdr,sdr,gainmap) |
| 图片缩放增强 | IMAGE_PROCESSING_TYPE_DETAIL_ENHANCER | (创建即可) | OH_ImageProcessing_EnhanceDetail(instance,src,dst) |
| 动态元数据生成 | IMAGE_PROCESSING_TYPE_METADATA_GENERATION | IsMetadataGenerationSupported(src) | OH_ImageProcessing_GenerateMetadata(instance,hdr) |

缩放增强需设置质量档位：`OH_AVFormat_SetIntValue(param, IMAGE_DETAIL_ENHANCER_PARAMETER_KEY_QUALITY_LEVEL, IMAGE_DETAIL_ENHANCER_QUALITY_LEVEL_HIGH)`后调用`OH_ImageProcessing_SetParameter`。

PixelMap须DMA内存：用`OH_PixelmapNative_CreateEmptyPixelmapUsingAllocator(opts, IMAGE_ALLOCATOR_TYPE_DMA, &pixelmap)`创建，并通过`OH_PixelmapNative_ConvertPixelmapNativeFromNapi`从ArkTS PixelMap转换。

## 错误码说明

### ArkTS PixelMap通用错误码
| 错误码 | 说明 | 解决方法 |
|---|---|---|
| 401 | 参数错误(类型/缺失/校验失败) | 检查参数类型与取值范围 |
| 501 | 资源不可用(已释放/跨线程) | 确认PixelMap状态，避免跨线程直接访问 |
| 62980096/7600301 | 内存分配失败 | 降低分辨率或分批处理 |
| 62980102 | 图像内存分配异常 | 检查图片大小，释放内存 |
| 62980103 | YUV/ASTC类型不支持 | 转换为支持的格式 |
| 62980104 | 图像初始化异常 | 检查创建参数 |
| 62980106 | 图像数据过大 | 图片大小超过限制 |
| 62980113 | 图像尺寸无效 | 确保尺寸>0且不超限 |
| 62980115 | 图像数据为空 | 确保PixelMap已正确初始化 |
| 7600201 | PixelMap已释放 | 重新创建PixelMap |
| 7600202 | 不支持的metadata | 检查Exif属性键是否在OHOS_IMAGE_PROPERTY_XXX范围 |
| 7600204 | 裁剪区域超出边界 | 检查region参数 |
| 7600205 | 不支持的内存/像素格式 | 转换支持的格式 |
| 7700101 | 解码数据源异常 | 检查图片是否含Exif、格式是否正确 |
| 7700102 | 不支持的MIME类型 | 检查图片格式 |

### ImageEffect错误码
| 错误码 | 说明 | 解决方法 |
|---|---|---|
| EFFECT_SUCCESS=0 | 成功 | 无 |
| EFFECT_ERROR_PERMISSION_DENIED=201 | 权限校验失败 | 检查权限配置 |
| EFFECT_ERROR_PARAM_INVALID=401 | 参数检查失败 | 检查空指针/无效值 |
| EFFECT_BUFFER_SIZE_NOT_MATCH=29000001 | 输出buffer尺寸不匹配 | 检查输入输出buffer一致性 |
| EFFECT_COLOR_SPACE_NOT_MATCH=29000002 | 色彩空间不匹配 | 检查色彩空间配置 |
| EFFECT_INPUT_OUTPUT_NOT_MATCH=29000101 | 输入输出配置不一致 | 确保类型一致 |
| EFFECT_EFFECT_NUMBER_LIMITED=29000102 | 超出管线最大规格 | 减少滤镜数量 |
| EFFECT_INPUT_OUTPUT_NOT_SUPPORTED=29000103 | 输入输出配置不支持 | 查询支持组合 |
| EFFECT_ALLOCATE_MEMORY_FAILED=29000104 | 申请内存失败 | 减小图片尺寸 |
| EFFECT_PARAM_ERROR=29000121 | 参数值错误 | 检查滤镜参数范围 |
| EFFECT_KEY_ERROR=29000122 | 参数名错误 | 检查滤镜参数名 |
| EFFECT_UNKNOWN=29000199 | 未定义错误 | 查看日志定位 |

### ImageProcessing错误码
| 错误码 | 说明 | 解决方法 |
|---|---|---|
| IMAGE_PROCESSING_SUCCESS | 成功 | 无 |
| IMAGE_PROCESSING_ERROR_INVALID_PARAMETER=401 | 输入参数无效(buffer空/参数空/类型不存在) | 检查PixelMap指针与参数 |
| IMAGE_PROCESSING_ERROR_UNKNOWN=29200001 | 未知错误(GPU计算/memcpy失败) | 检查GPU状态，重启 |
| IMAGE_PROCESSING_ERROR_INITIALIZE_FAILED | 环境初始化失败 | 检查GPU环境 |
| IMAGE_PROCESSING_ERROR_CREATE_FAILED | 创建实例失败(超上限) | 释放已有实例 |
| IMAGE_PROCESSING_ERROR_PROCESS_FAILED | 处理失败(超时) | 降低分辨率，重试 |
| IMAGE_PROCESSING_ERROR_UNSUPPORTED_PROCESSING | 处理不支持 | 调用IsXxxSupported查询，更换组合 |
| IMAGE_PROCESSING_ERROR_OPERATION_NOT_PERMITTED | 无权限操作(状态不正确) | 销毁实例后再反初始化环境 |
| IMAGE_PROCESSING_ERROR_NO_MEMORY | 内存不足 | 降低分辨率 |
| IMAGE_PROCESSING_ERROR_INVALID_INSTANCE | 无效实例 | 检查实例是否已销毁 |
| IMAGE_PROCESSING_ERROR_INVALID_VALUE | 输入值无效(分辨率/色彩空间/质量档) | 检查图片属性 |

## 编译和修复问题

### 依赖声明
```cmake
# ArkTS: oh-package.json5 声明 @kit.ImageKit
# Native按子功能链接:
#   Exif:        libimage_source.so
#   Pixelmap:    libpixelmap.so
#   ImageEffect: libimage_effect.so (+ libpixelmap/libnative_window/libnative_buffer 按输入类型)
#   ImageProcessing: libimage_processing.so (+ libpixelmap.so + libnative_color_space_manager.so)
target_link_libraries(entry PUBLIC libhilog_ndk.z.so <子功能对应库>)
```

### 环境要求
- ArkTS：API 7+(基础)/9+(变换)/11+(元服务)/12+(同步接口与卡片)
- Native：API 12+(Exif/Pixelmap/ImageEffect)；API 13+(ImageProcessing色彩/HDR/缩放/元数据)；纹理输入API 20+
- DevEco Studio 3.1+；HarmonyOS Native SDK

### 常见编译问题
- 找不到头文件：确认SDK版本≥对应API，检查CMakeLists.txt的include路径与SDK配置
- undefined reference：在target_link_libraries中添加对应.so(libimage_effect.so/libimage_processing.so/libpixelmap.so等)
- PIXEL_FORMAT_YCBCR_P010未定义：确认API≥12
- 找不到模块@kit.ImageKit：运行ohpm install并配置正确API版本
- cropSync不存在：确认API≥12

## 常见问题与解决方法

### Q1：操作已释放的PixelMap/PixelmapNative报错
**原因**：对象已release或跨线程后原线程调用
**解决**：操作前用getImageInfoSync确认状态；跨线程用Worker并setTransferDetached(true)；Native侧按创建逆序释放资源

### Q2：ImageProcessing返回UNSUPPORTED_PROCESSING或INVALID_VALUE
**原因**：设备不支持该色彩空间组合，或PixelMap非DMA内存、分辨率超限
**解决**：先调用IsXxxSupported查询支持组合；用OH_PixelmapNative_CreateEmptyPixelmapUsingAllocator(IMAGE_ALLOCATOR_TYPE_DMA)创建DMA PixelMap；确保分辨率在32*32~8880*8880；色彩空间组合参考hdr-dual-to-single-guide.md/hdr-single-to-dual-guide.md规格表

### Q3：ImageEffect启动失败(INPUT_OUTPUT_NOT_MATCH/COLOR_SPACE_NOT_MATCH)
**原因**：输入输出类型不一致或色彩空间不匹配
**解决**：确保输入输出同为Pixelmap/NativeBuffer等类型；纹理输入与输出不能为同一块纹理；检查色彩空间配置；内存不足时减小图片尺寸

### Q4：Exif读取返回空值或GPS不可获取
**原因**：图片不含Exif/属性键不支持/系统对GPS去隐私化
**解决**：确认图片含Exif且属性键为OHOS_IMAGE_PROPERTY_XXX；确认读/写权限；在合适场景(如应用私有目录)访问以获取GPS

### Q5：自定义滤镜渲染异常或内存泄漏
**原因**：render回调中数据处理错误或NativeWindow未释放
**解决**：检查OH_EffectBufferInfo获取的宽高/格式；确认pushData调用时机；相机预览场景inputNativeWindow与outputNativeWindow均需OH_NativeWindow_DestroyNativeWindow释放

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "子功能名",
  "language": "ArkTS|Native(C)",
  "inputInfo": { "width": 1920, "height": 1080, "pixelFormat": "RGBA_8888", "colorSpace": "DISPLAY_P3" },
  "outputInfo": { "width": 1920, "height": 1080, "pixelFormat": "RGBA_1010102", "colorSpace": "BT2020_HLG" },
  "memoryType": "DMA|SHARE",
  "apiUsed": ["调用的核心API列表"],
  "resourcesReleased": true,
  "errorCode": 0
}
```

## 参考文档

### ArkTS开发指南与API
- [使用PixelMap完成图像变换](references/image-transformation-guide.md)
- [使用PixelMap完成位图操作](references/image-pixelmap-operation.md)
- [PixelMap接口参考](references/arkts-apis-image-pixelmap.md)

### Native C开发指南
- [使用Image_NativeModule读取和编辑图片Exif信息](references/image-tool-c.md)
- [使用Image_NativeModule完成位图操作](references/pixelmap-c-guide.md)
- [使用ImageEffect编辑图片](references/image-effect-guidelines.md)

### Native C API参考
- [image_effect.h效果器接口](references/capi-image-effect-h.md)
- [image_effect_filter.h滤镜接口](references/capi-image-effect-filter-h.md)
- [image_effect_errors.h错误码](references/capi-image-effect-errors-h.md)
- [pixelmap_native.h PixelMap接口](references/capi-pixelmap-native-h.md)
- [image_processing.h图片处理接口](references/capi-image-processing-h.md)
- [image_processing_types.h类型与错误码](references/capi-image-processing-types-h.md)
- [native_color_space_manager.h色彩空间管理](references/capi-native-color-space-manager-h.md)

### HDR与内存优化指南
- [双层HDR图片转换单层](references/hdr-dual-to-single-guide.md)
- [单层HDR图片转换双层](references/hdr-single-to-dual-guide.md)
- [图片解码内存优化(C/C++)](references/image-allocator-type-c.md)

## 完整示例代码

### ArkTS示例
- [PixelMap图像变换演示](assets/image-transformation-demo.ets)：裁剪/缩放/旋转/翻转/透明度全流程
- [PixelMap位图操作演示](assets/pixelmap-operation-demo.ets)：读写像素/深拷贝/拼接

### Native C示例
- [Exif读取与编辑](assets/exif_operations_example.cpp)：ImageSourceNative读写Exif
- [Native Pixelmap基本操作](assets/pixelmap_basic_operations.cpp)：创建/读写/变换/AlphaType转换
- [ImageEffect Pixelmap输入](assets/example_pixelmap.cpp)：滤镜链与自定义滤镜
- [图片色彩空间转换](assets/image_color_space_conversion.cpp)：HDR2SDR/SDR2HDR
- [HDR双层转单层](assets/hdr_dual_to_single.cpp)：Compose合成HDR
- [HDR单层转双层](assets/hdr_decomposition_example.cpp)：Decompose分解HDR
- [图片缩放与增强](assets/example_c.cpp)：EnhanceDetail四档质量
- [动态元数据生成](assets/example_metadata_generation.cpp)：GenerateMetadata生成HDR Vivid元数据
