---
name: hmos-mindspore-lite-kit-mindspore-guidelines-based-native
description: 使用MindSpore Lite C API实现端侧图像分类推理，支持模型加载、图片预处理、推理执行、结果解析全流程，适用于AI应用集成、图像识别场景
---

# 使用MindSpore Lite实现图像分类（C/C++）技能

## 功能描述

本技能实现基于MindSpore Lite C API的端侧图像分类推理功能，包含完整的开发流程：模型文件读取、上下文创建、模型编译加载、图片预处理、推理执行、结果解析。通过N-API将C++推理代码封装成ArkTS模块，结合图库选择器（PhotoViewPicker）、图片处理（Image Kit）和文件操作（Core File Kit）实现完整的图像分类应用。

**核心能力**：
- MindSpore Lite模型推理（C API）
- 图片预处理和数据标准化
- N-API模块封装
- 图库图片选择和处理
- 推理结果解析和分类占比计算

**适用范围**：
- 图像分类AI应用开发
- 移动端AI推理集成
- 医学影像分析、自动驾驶、电子商务、人脸识别等场景

**限制条件**：
- 仅支持.ms格式模型文件
- 需配置CPU设备信息（本样例模型不支持NNRt推理）
- 模型文件需放置在entry/src/main/resources/rawfile目录（仅在运行时加载，不影响编译；编译时不要求模型文件存在）
- 需申请ohos.permission.READ_IMAGEVIDEO权限
- API version 9+

## 使用场景

### 触发词
- "图像分类"
- "MindSpore Lite推理"
- "AI模型推理"
- "端侧推理"
- "图片分类应用"
- "图像识别"

### 能做
- 加载.ms格式MindSpore Lite模型并执行推理
- 实现图片预处理（裁剪、缩放、标准化）
- 封装C++推理代码为ArkTS模块
- 集成图库选择器获取图片
- 解析推理结果并计算分类占比

### 绝不做
- 不支持非.ms格式模型文件
- 不支持端侧训练功能（仅推理）
- 不处理视频分类任务
- 不实现模型训练和优化
- 不支持NNRt推理（本样例模型限制）

### 补充
- 需先进行模型转换（参考mindspore-lite-converter-guidelines）
- 模型文件需提前准备并放置在rawfile目录（编译期不需要模型文件，运行时才通过OH_ResourceManager_OpenRawFile加载）
- 图片预处理需匹配模型输入尺寸（本示例224x224）
- 标准化参数需匹配模型训练参数（means=[0.485, 0.456, 0.406], stds=[0.229, 0.224, 0.225]）
- N-API模块需在entry/build-profile.json5的externalNativeOptions和entry/oh-package.json5的dependencies中同时配置，缺一不可

## 调用规范和规则

### 输入约束
- 模型文件格式：.ms格式
- 模型文件大小：无硬限制，建议不超过100MB
- 图片格式：支持图库选择的图片格式（JPEG、PNG等）
- 图片数量：单次推理处理1张图片
- 图片尺寸：需匹配模型输入尺寸（本示例224x224）

### 执行约束
- 推理耗时：取决于模型复杂度和设备性能，建议在后台线程执行
- 内存占用：模型加载和推理过程占用内存，需及时释放
- API调用频次：无限制，但需注意资源释放
- 并发调用：MindSpore Lite接口非线程安全，不支持并发调用

### 内容约束
- 禁止生成：不生成模型训练代码、不生成NNRt配置代码
- 禁止高危函数：不使用eval、exec等高危函数
- 禁止操作：不在主线程执行耗时推理操作、不硬编码模型路径

### 降级约束
- 模型文件读取失败：提示用户检查模型文件路径和格式
- 图片选择失败：提示用户重新选择图片
- 推理执行失败：返回错误码和错误信息，记录日志
- 权限不足：提示用户申请READ_IMAGEVIDEO权限

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 验证模型文件存在：检查entry/src/main/resources/rawfile/mobilenetv2.ms
2. 验证权限配置：检查ohos.permission.READ_IMAGEVIDEO权限是否已申请
3. 验证依赖库：检查mindspore_lite_ndk、hilog_ndk.z、rawfile.z、ace_napi.z是否已链接

**参数准备**：
```cpp
// C++参数定义
const std::string modelName = "mobilenetv2.ms";
const int modelInputHeight = 224;
const int modelInputWidth = 224;
```

### 步骤2：编写推理代码（C++）

**引用头文件**：
```cpp
#include <iostream>
#include <sstream>
#include <cstdlib>
#include <vector>
#include <string>
#include <hilog/log.h>
#include <rawfile/raw_file_manager.h>
#include <mindspore/types.h>
#include <mindspore/model.h>
#include <mindspore/context.h>
#include <mindspore/status.h>
#include <mindspore/tensor.h>
#include <mindspore/data_type.h>
#include "napi/native_api.h"
```

**读取模型文件**：
```cpp
void DestroyModelBuffer(void **buffer)
{
    if (buffer == nullptr) {
        return;
    }
    if (*buffer != nullptr) {
        free(*buffer);
        *buffer = nullptr;
    }
}

void *ReadModelFile(NativeResourceManager *nativeResourceManager, const std::string &modelName, size_t *modelSize)
{
    auto rawFile = OH_ResourceManager_OpenRawFile(nativeResourceManager, modelName.c_str());
    if (rawFile == nullptr) {
        LOGE("MS_LITE_ERR: Open model file failed");
        OH_ResourceManager_CloseRawFile(rawFile);
        return nullptr;
    }
    long fileSize = OH_ResourceManager_GetRawFileSize(rawFile);
    if (fileSize <= 0) {
        LOGE("MS_LITE_ERR: FileSize not correct");
        OH_ResourceManager_CloseRawFile(rawFile);
        return nullptr;
    }
    void *modelBuffer = malloc(fileSize);
    if (modelBuffer == nullptr) {
        LOGE("MS_LITE_ERR: malloc failed");
        OH_ResourceManager_CloseRawFile(rawFile);
        return nullptr;
    }
    int ret = OH_ResourceManager_ReadRawFile(rawFile, modelBuffer, fileSize);
    if (ret == 0) {
        LOGE("MS_LITE_ERR: OH_ResourceManager_ReadRawFile failed");
        OH_ResourceManager_CloseRawFile(rawFile);
        free(modelBuffer);
        return nullptr;
    }
    OH_ResourceManager_CloseRawFile(rawFile);
    *modelSize = static_cast<size_t>(fileSize);
    return modelBuffer;
}
```

**创建上下文并加载模型**：
```cpp
// 传入 void** 以便失败路径能置空调用方指针，避免悬空指针
OH_AI_ContextHandle CreateMSLiteContext(void **modelBuffer)
{
    auto context = OH_AI_ContextCreate();
    if (context == nullptr) {
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Create MSLite context failed.\n");
        return nullptr;
    }
    // 本样例模型不支持配置 OH_AI_DeviceInfoCreate(OH_AI_DEVICETYPE_NNRT)
    auto cpu_device_info = OH_AI_DeviceInfoCreate(OH_AI_DEVICETYPE_CPU);
    if (cpu_device_info == nullptr) {
        OH_AI_ContextDestroy(&context);
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Create CPU device info failed.\n");
        return nullptr;
    }
    OH_AI_DeviceInfoSetEnableFP16(cpu_device_info, true);
    OH_AI_ContextAddDeviceInfo(context, cpu_device_info);
    LOGI("MS_LITE_LOG: Build MSLite context success.\n");
    return context;
}

OH_AI_ModelHandle CreateMSLiteModel(void **modelBuffer, size_t modelSize, OH_AI_ContextHandle context)
{
    auto model = OH_AI_ModelCreate();
    if (model == nullptr) {
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Allocate MSLite Model failed.\n");
        return nullptr;
    }
    auto build_ret = OH_AI_ModelBuild(model, *modelBuffer, modelSize, OH_AI_MODELTYPE_MINDIR, context);
    // 模型数据在 Build 后即可释放，置空调用方指针避免悬空
    DestroyModelBuffer(modelBuffer);
    if (build_ret != OH_AI_STATUS_SUCCESS) {
        OH_AI_ModelDestroy(&model);
        LOGE("MS_LITE_ERR: Build MSLite model failed.\n");
        return nullptr;
    }
    LOGI("MS_LITE_LOG: Build MSLite model success.\n");
    return model;
}
```

**执行模型推理**：
```cpp
int FillInputTensor(OH_AI_TensorHandle input, const std::vector<float> &input_data)
{
    if (OH_AI_TensorGetDataType(input) != OH_AI_DATATYPE_NUMBERTYPE_FLOAT32) {
        LOGE("MS_LITE_ERR: Input tensor data type is not float32.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    float *data = (float *)OH_AI_TensorGetMutableData(input);
    if (data == nullptr) {
        LOGE("MS_LITE_ERR: Get mutable data failed.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    size_t elementNum = (size_t)OH_AI_TensorGetElementNum(input);
    if (input_data.size() < elementNum) {
        LOGE("MS_LITE_ERR: Input data size is less than tensor element num.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    for (size_t i = 0; i < elementNum; i++) {
        data[i] = input_data[i];
    }
    return OH_AI_STATUS_SUCCESS;
}

int RunMSLiteModel(OH_AI_ModelHandle model, const std::vector<float> &input_data)
{
    auto inputs = OH_AI_ModelGetInputs(model);
    if (inputs.handle_num == 0 || inputs.handle_list == nullptr) {
        LOGE("MS_LITE_ERR: Model has no inputs.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    auto ret = FillInputTensor(inputs.handle_list[0], input_data);
    if (ret != OH_AI_STATUS_SUCCESS) {
        LOGE("MS_LITE_ERR: RunMSLiteModel set input error.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    auto outputs = OH_AI_ModelGetOutputs(model);
    auto predict_ret = OH_AI_ModelPredict(model, inputs, &outputs, nullptr, nullptr);
    if (predict_ret != OH_AI_STATUS_SUCCESS) {
        LOGE("MS_LITE_ERR: MSLite Predict error.\n");
        return OH_AI_STATUS_LITE_ERROR;
    }
    LOGI("MS_LITE_LOG: Run MSLite model Predict success.\n");
    return OH_AI_STATUS_SUCCESS;
}
```

### 步骤3：编写CMake脚本

**链接MindSpore Lite动态库**：
```cmake
cmake_minimum_required(VERSION 3.5.1)
project(MindSporeLiteCDemo)
set(NATIVERENDER_PATH ${CMAKE_CURRENT_SOURCE_DIR})
if(DEFINED PACKAGE_FIND_FILE)
    include(${PACKAGE_FIND_FILE})
endif()
include_directories(${NATIVERENDER_PATH}
                    ${NATIVERENDER_PATH}/include)
add_library(entry SHARED mslite_napi.cpp)
target_link_libraries(entry PUBLIC mindspore_lite_ndk)
target_link_libraries(entry PUBLIC hilog_ndk.z)
target_link_libraries(entry PUBLIC rawfile.z)
target_link_libraries(entry PUBLIC ace_napi.z)
```

**在entry/build-profile.json5中开启C++构建**（关键配置，缺失则CMake不会执行）：
```json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": "",
      "abiFilters": [
        "arm64-v8a"
      ]
    }
  },
  "buildOptionSet": [
    {
      "name": "release",
      "arkOptions": {
        "obfuscation": {
          "ruleOptions": {
            "enable": false,
            "files": [
              "./obfuscation-rules.txt"
            ]
          }
        }
      }
    }
  ],
  "targets": [
    {
      "name": "default"
    }
  ]
}
```

### 步骤4：封装N-API模块

**目录结构**（C++源码与TS接口放在`entry/src/main/cpp/`下）：
```
entry/src/main/cpp/
├── CMakeLists.txt
├── mslite_napi.cpp
└── types/libentry/
    ├── Index.d.ts          # ArkTS接口定义
    └── oh-package.json5   # lib包描述
```

**定义ArkTS接口**（`cpp/types/libentry/Index.d.ts`）：
```typescript
export const runDemo: (a: number[], b: Object) => Array<number>;
```

**配置lib包oh-package.json5**（`cpp/types/libentry/oh-package.json5`）：
```json5
{
  "name": "libentry.so",
  "types": "./Index.d.ts",
  "version": "1.0.0",
  "description": "MindSpore Lite inference module"
}
```

**在entry/oh-package.json5中声明依赖**（关键配置，缺失则`import msliteNapi from 'libentry.so'`无法解析）：
```json5
{
  "name": "entry",
  "version": "1.0.0",
  "description": "MindSpore Lite image classification demo entry module.",
  "main": "",
  "author": "",
  "license": "",
  "dependencies": {
    "libentry.so": "file:./src/main/cpp/types/libentry"
  }
}
```

### 步骤5：实现图片预处理（ArkTS）

> 注意：ArkTS严格模式（`strictMode`）下禁止使用 `any` 类型。资源管理器应使用
> `resourceManager.ResourceManager`（来自 `@kit.LocalizationKit`）显式声明类型。

**获取相册图片（推荐Promise风格）**：
```typescript
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { resourceManager } from '@kit.LocalizationKit';

// 在组件中获取 ability context 与 resourceManager
const ctx = this.getUIContext()?.getHostContext() as common.UIAbilityContext;
const resMgr: resourceManager.ResourceManager = ctx.getApplicationContext().resourceManager;

const photoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
photoSelectOptions.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
photoSelectOptions.maxSelectNumber = 1;
const photoPicker = new photoAccessHelper.PhotoViewPicker();
try {
  const photoSelectResult = await photoPicker.select(photoSelectOptions);
  this.uris = photoSelectResult.photoUris;
} catch (err) {
  const e = err as BusinessError;
  hilog.error(0xFF00, TAG, '%{public}s',
    `MS_LITE_ERR: PhotoViewPicker.select failed, code=${e.code}, msg=${e.message}`);
}
```

**图片预处理和标准化（推荐async/await链式调用）**：
```typescript
let file = fileIo.openSync(this.uris[0], fileIo.OpenMode.READ_ONLY);
let imageSource = image.createImageSource(file.fd);
let pixelMap = await imageSource.createPixelMap({ editable: true });
let info = await pixelMap.getImageInfo();
await pixelMap.scale(256.0 / info.size.width, 256.0 / info.size.height);
await pixelMap.crop({
  x: 16,
  y: 16,
  size: { height: this.modelInputHeight, width: this.modelInputWidth }
});
let readBuffer = new ArrayBuffer(this.modelInputHeight * this.modelInputWidth * 4);
await pixelMap.readPixelsToBuffer(readBuffer);
const imageArr = new Uint8Array(readBuffer.slice(0, this.modelInputHeight * this.modelInputWidth * 4));
const means: number[] = [0.485, 0.456, 0.406];
const stds: number[] = [0.229, 0.224, 0.225];
const float32View = new Float32Array(this.modelInputHeight * this.modelInputWidth * 3);
let index = 0;
for (let i = 0; i < imageArr.length; i++) {
  if ((i + 1) % 4 === 0) {
    float32View[index] = (imageArr[i - 3] / 255.0 - means[0]) / stds[0]; // B
    float32View[index + 1] = (imageArr[i - 2] / 255.0 - means[1]) / stds[1]; // G
    float32View[index + 2] = (imageArr[i - 1] / 255.0 - means[2]) / stds[2]; // R
    index += 3;
  }
}
fileIo.closeSync(file);
```

### 步骤6：调用推理并解析结果

**调用C++推理模块**：
```typescript
const inputArray: number[] = Array.from(float32View);
const output: Array<number> = msliteNapi.runDemo(inputArray, resMgr);
```

**解析推理结果（基于排序的Top-5，避免原filter去重导致的下标错位问题）**：
```typescript
interface ScoreItem { index: number; score: number; }

parseClassificationResults(output: Array<number>): void {
  this.maxArray = [];
  this.maxIndexArray = [];
  if (output.length === 0) {
    return;
  }
  // 组装(index, score)对并按分数降序排序，取前5
  const items: ScoreItem[] = [];
  for (let i = 0; i < output.length; i++) {
    items.push({ index: i, score: output[i] });
  }
  items.sort((a: ScoreItem, b: ScoreItem) => b.score - a.score);
  const topN = Math.min(5, items.length);
  for (let n = 0; n < topN; n++) {
    this.maxArray.push(Math.round(items[n].score * 10000));
    this.maxIndexArray.push(items[n].index);
  }
}
```

> 注意：原示例使用 `output.filter(value => value !== this.max)` 去重后再找最大值的方式
> 存在两个问题：(1) 当多个类别分数相同时会一次性剔除多个，导致 Top-5 不准；
> (2) `newArray` 的下标与原 `output` 下标不一致，`maxIndex` 记录的是过滤后数组
> 的下标而非原始类别下标。推荐改用上述基于排序的实现。

### 步骤7：错误处理

**C++错误处理**：
```cpp
auto context = CreateMSLiteContext(&modelBuffer);  // 失败时内部已释放 modelBuffer 并置空
if (context == nullptr) {
  LOGE("MS_LITE_ERR: MSLiteFwk Build context failed.\n");
  return error_ret;
}
auto model = CreateMSLiteModel(&modelBuffer, modelSize, context);  // 失败时内部已释放 modelBuffer
if (model == nullptr) {
  OH_AI_ContextDestroy(&context);
  LOGE("MS_LITE_ERR: MSLiteFwk Build model failed.\n");
  return error_ret;
}
```

**ArkTS错误处理（文件操作需在finally中关闭fd）**：
```typescript
let file: fileIo.File | undefined;
try {
  file = fileIo.openSync(this.uris[0], fileIo.OpenMode.READ_ONLY);
  // ... 图像处理与推理
} catch (err) {
  hilog.error(0xFF00, TAG, '%{public}s', `MS_LITE_ERR: uri: open file fd failed. ${err}`);
} finally {
  if (file !== undefined) {
    try { fileIo.closeSync(file); } catch (e) {
      hilog.error(0xFF00, TAG, '%{public}s', `MS_LITE_ERR: closeSync failed: ${e}`);
    }
  }
}
```

**module.json5配置READ_IMAGEVIDEO权限**（需配置reason和usedScene，否则可能审核不通过）：
```json5
{
  "module": {
    // ... 其他配置
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_IMAGEVIDEO",
        "reason": "$string:EntryAbility_label",
        "usedScene": {
          "abilities": [
            "EntryAbility"
          ],
          "when": "always"
        }
      }
    ]
  }
}
```

> 注意：`READ_IMAGEVIDEO` 属于 `user_grant` 级别权限，除在 `module.json5` 声明外，
> 还需在运行时通过 `abilityAccessCtrl.createAtManager().requestPermissionsFromUser()`
> 动态申请，详见步骤5的ArkTS代码。

### 步骤8：降级处理

**模型文件读取失败降级**：
```cpp
if (modelBuffer == nullptr) {
  LOGE("MS_LITE_ERR: Read model failed");
  return error_ret;
}
```

**图片处理失败降级**：
```typescript
if (imageSource === undefined) {
  hilog.error(0xFF00, TAG, '%{public}s', `MS_LITE_ERR: createImageSource failed.`);
  return;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| OH_AI_STATUS_SUCCESS | 推理成功 | 无需处理 |
| OH_AI_STATUS_LITE_ERROR | MindSpore Lite通用错误 | 检查模型文件、输入数据格式、上下文配置 |
| OH_AI_STATUS_NULLPTR | 空指针错误 | 检查模型对象、上下文对象是否正确创建 |
| 401 | 参数错误 | 检查参数类型和取值范围 |
| 13900042 | 未知错误 | 查看日志详细信息 |
| 62980096 | 图片操作失败 | 检查图片格式、内存占用 |
| 62980103 | 图片数据不支持 | 检查图片格式是否支持 |
| Permission Denied | 权限不足 | 申请ohos.permission.READ_IMAGEVIDEO权限 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt**：
```cmake
target_link_libraries(entry PUBLIC mindspore_lite_ndk)
target_link_libraries(entry PUBLIC hilog_ndk.z)
target_link_libraries(entry PUBLIC rawfile.z)
target_link_libraries(entry PUBLIC ace_napi.z)
```

**oh-package.json5**：
```json
{
  "name": "libentry.so",
  "types": "./Index.d.ts",
  "version": "1.0.0"
}
```

### 环境要求
- HarmonyOS SDK: API version 9+
- DevEco Studio: 最新版本
- MindSpore Lite NDK: libmindspore_lite_ndk.so

### 常见编译问题

**问题1：找不到mindspore_lite_ndk**
```
CMake Error: Could not find mindspore_lite_ndk
```
**解决方法**：检查MindSpore Lite NDK是否正确安装，在build-profile.json5中配置正确的SDK路径

**问题2：链接库失败**
```
ld: cannot find -lmindspore_lite_ndk
```
**解决方法**：在CMakeLists.txt中添加正确的库路径

**问题3：头文件找不到**
```
fatal error: 'mindspore/model.h' file not found
```
**解决方法**：检查include_directories配置，确保MindSpore Lite头文件路径正确

**问题4：N-API封装错误**
```
error: use of undeclared identifier 'napi_create_int32'
```
**解决方法**：确保正确引用napi/native_api.h头文件

**问题5：CMake未执行 / 找不到libentry.so**
```
ArkTS:ERROR — Cannot find module 'libentry.so' or its corresponding type declarations.
```
**原因**：`entry/build-profile.json5` 未配置 `externalNativeOptions`，或 `entry/oh-package.json5`
未声明 `libentry.so` 依赖。
**解决方法**：
1. 在 `entry/build-profile.json5` 的 `buildOption` 中加入：
   ```json5
   "externalNativeOptions": {
     "path": "./src/main/cpp/CMakeLists.txt",
     "abiFilters": ["arm64-v8a"]
   }
   ```
2. 在 `entry/oh-package.json5` 的 `dependencies` 中加入：
   ```json5
   "libentry.so": "file:./src/main/cpp/types/libentry"
   ```

**问题6：CMake最低版本弃用告警**
```
CMake Deprecation Warning at CMakeLists.txt:1 (cmake_minimum_required):
Compatibility with CMake < 3.5 will be removed from a future version of CMake.
```
**解决方法**：将 `cmake_minimum_required(VERSION 3.4.1)` 升级为 `3.5.1` 及以上

**问题7：ArkTS严格模式禁止 `any`**
```
arkts-no-any-unknown
```
**原因**：示例中 `resMgr: any` 在 `strictMode` 下被拒绝
**解决方法**：使用 `resourceManager.ResourceManager`（`import { resourceManager } from '@kit.LocalizationKit'`）显式声明类型

**问题8：cmake_minimum_required 与实际CMake版本不匹配导致构建失败**
**解决方法**：若SDK自带CMake版本较低，可改用 `cmake_minimum_required(VERSION 3.4.1)`；若提示弃用则升级至 `3.5.1`

## 常见问题与解决方法

### Q1：模型文件读取失败
**原因**：模型文件路径错误或文件不存在
**解决方法**：
- 检查模型文件是否放置在entry/src/main/resources/rawfile目录
- 检查模型文件名是否正确（mobilenetv2.ms）
- 检查文件格式是否为.ms格式

### Q2：推理结果不准确
**原因**：图片预处理参数不匹配模型训练参数
**解决方法**：
- 检查图片裁剪尺寸是否匹配模型输入尺寸
- 检查标准化参数是否正确（means=[0.485, 0.456, 0.406], stds=[0.229, 0.224, 0.225]）
- 检查图片数据格式转换是否正确（BGRA -> BGR, RGB顺序）

### Q3：内存占用过高
**原因**：未及时释放模型对象和上下文对象
**解决方法**：
- 推理完成后调用OH_AI_ModelDestroy释放模型对象
- 推理完成后调用OH_AI_ContextDestroy释放上下文对象
- 及时关闭文件fd和释放图片资源

### Q4：权限申请失败
**原因**：未正确配置READ_IMAGEVIDEO权限
**解决方法**：
- 在module.json5中配置权限：`"requestPermissions": [{"name": "ohos.permission.READ_IMAGEVIDEO"}]`
- 在应用启动时动态申请权限

### Q5：PhotoViewPicker选择失败
**原因**：权限不足或PhotoViewPicker实例重复创建
**解决方法**：
- 检查权限是否已申请
- 检查PhotoViewPicker实例是否重复创建，需先销毁前一个实例

### Q6：图片预处理失败
**原因**：图片格式不支持或PixelMap操作错误
**解决方法**：
- 检查图片格式是否为JPEG、PNG等支持格式
- 检查PixelMap操作顺序（scale -> crop -> readPixelsToBuffer）
- 检查图片尺寸和裁剪参数是否正确

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "modelName": "mobilenetv2.ms",
  "inputSize": "224x224",
  "outputLength": 500,
  "classificationResults": {
    "top5": [
      {"index": 323, "score": 0.9497},
      {"index": 46, "score": 0.7756},
      {"index": 13, "score": 0.1970},
      {"index": 6, "score": 0.0435},
      {"index": 349, "score": 0.0046}
    ]
  },
  "apiUsed": [
    "OH_AI_ContextCreate",
    "OH_AI_DeviceInfoCreate",
    "OH_AI_ContextAddDeviceInfo",
    "OH_AI_ModelCreate",
    "OH_AI_ModelBuild",
    "OH_AI_ModelGetInputs",
    "OH_AI_ModelPredict",
    "OH_AI_ModelGetOutputs",
    "OH_AI_TensorGetDataType",
    "OH_AI_TensorGetMutableData",
    "OH_AI_TensorGetElementNum",
    "OH_AI_ModelDestroy",
    "OH_AI_ContextDestroy",
    "photoAccessHelper.PhotoViewPicker.select",
    "image.createImageSource",
    "image.createPixelMap",
    "pixelMap.scale",
    "pixelMap.crop",
    "pixelMap.readPixelsToBuffer",
    "fileIo.openSync",
    "fileIo.readSync",
    "fileIo.closeSync"
  ]
}
```

## 参考文档

- [API开发指南：使用MindSpore Lite实现图像分类（C/C++）](references/mindspore-guidelines-based-native.md)
- [API参考说明：MindSpore C API](references/capi-mindspore.md)
- [API参考说明：context.h](references/capi-context-h.md)
- [API参考说明：model.h](references/capi-model-h.md)
- [API开发指南：MindSpore Lite模型转换](references/mindspore-lite-converter-guidelines.md)

## 完整示例代码

- [C++推理代码示例](assets/mslite_napi.cpp)
- [CMake脚本示例](assets/CMakeLists.txt)
- [oh-package.json5配置示例](assets/oh-package.json5)
- [完整应用示例（ArkTS）](assets/Index.ets)
