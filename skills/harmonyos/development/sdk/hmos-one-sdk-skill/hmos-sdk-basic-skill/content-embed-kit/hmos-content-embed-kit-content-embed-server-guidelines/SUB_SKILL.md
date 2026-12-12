---
name: hmos-content-embed-kit-content-embed-server-guidelines
description: 开发OE服务端应用提供文档嵌入与协同编辑能力,支持Extension回调注册、文档快照和编辑操作,适用于服务端应用开发场景
---

# OE服务端应用开发技能

## 功能描述

本技能用于开发HarmonyOS OE服务端应用,基于Content Embed Kit提供对象编辑框架与技术,实现应用间文档嵌入与协同编辑能力。OE服务端应用使用OE Extension框架接口,向客户端应用提供特定格式文档的嵌入与编辑能力。

核心功能包括:
- Extension生命周期管理(创建、销毁)
- 服务端OE对象绑定与解绑
- OE文档快照生成与设置
- OE文档编辑操作(启动UIAbility)
- OE Extension能力查询
- OE文档编辑状态查询
- OE文档数据读写操作

## 使用场景

### 触发词
- "开发OE服务端应用"
- "Content Embed服务端开发"
- "OE Extension开发"
- "服务端OE对象"
- "文档嵌入服务端"

### 能做
- 注册OE Extension回调函数响应客户端请求
- 实现服务端OE对象绑定和解绑逻辑
- 生成OE文档快照图像
- 启动UIAbility编辑OE文档
- 查询和返回OE Extension能力
- 实现OE文档数据读写操作
- 处理客户端OE对象的各种请求

### 绝不做
- 开发OE客户端应用(使用OH_ContentEmbed_Proxy接口)
- 直接访问其他应用的OE文档
- 跨进程访问OE对象
- 绕过Extension框架直接操作OE文档

### 补充
- 需要设备具备SystemCapability.ContentEmbed.ObjectEditor系统能力
- 需要申请ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION权限
- 仅支持Native API开发(C++)
- 需要配置OE ExtensionAbility和二级配置文件
- API版本要求: API version 24+

## 调用规范和规则

### 输入约束
- 配置文件格式: JSON格式,需包含oeid、file_exts、icon、name、description字段
- oeid格式: UUID格式字符串(建议使用uuidgen命令生成)
- file_exts: 文件扩展名列表,使用"|"分隔(如".doc|.docx")
- 资源索引: icon、name、description必须使用资源索引格式($media:app_logo, $string:name)
- 动态链接库: 必须在CMakeLists.txt中声明libcontent_embed_ndk.so等依赖库

### 执行约束
- Extension生命周期: 必须在OH_AbilityRuntime_OnNativeExtensionCreate中注册所有回调
- 回调注册顺序: 先注册OnCreate/OnDestroy,再注册ObjectAttach/ObjectDetach
- 文档快照设置: 必须在NativeOnGetSnapshot回调中调用OH_ContentEmbed_Extension_SetSnapshot
- UIAbility启动: 必须通过OH_ContentEmbed_Extension_ContextStartSelfUIAbility启动
- 最大耗时: 单个回调函数执行时间不超过5秒
- 错误处理: 每个API调用后必须检查返回值(ContentEmbed_ErrorCode)

### 内容约束
- 禁止生成: 客户端OE对象相关代码(使用OH_ContentEmbed_Proxy接口)
- 禁止使用高危函数: eval、exec、system等动态执行函数
- 禁止操作: 直接修改OE文档内存结构、绕过Extension框架调用客户端API
- 必须校验: instance、object、want等关键参数是否为nullptr
- 必须记录: 使用OH_LOG_ERROR/OH_LOG_INFO记录关键操作日志

### 降级约束
- 系统能力不支持: 提示设备不支持ObjectEditor系统能力,建议更换设备
- 权限未申请: 提示申请ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION权限
- 快照生成失败: 返回默认占位图或提示客户端重新请求
- 文档编辑失败: 返回错误码并记录日志,提示客户端重试
- UIAbility启动失败: 返回CE_ERR_START_ABILITY_FAILED错误码,建议检查Want参数

## 调用流程和步骤

### 步骤1: 开发准备

**前置校验**:
1. 检查设备系统能力: 确认设备具备SystemCapability.ContentEmbed.ObjectEditor
2. 申请权限: 在module.json5中声明ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION权限
3. 检查API版本: 确认设备API version >= 24

**系统能力检查示例**:
```cpp
// 查询系统能力是否支持
bool hasCapability = OH_NativeX_QuerySystemCapability("SystemCapability.ContentEmbed.ObjectEditor");
if (!hasCapability) {
    OH_LOG_ERROR(LOG_APP, "Device does not support ObjectEditor system capability");
    return;
}
```

**权限申请配置**:
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["OEExtAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

### 步骤2: 配置OE ExtensionAbility

**配置module.json5**:
```json
{
  "module": {
    "extensionAbilities": [
      {
        "name": "OEExtAbility",
        "srcEntry": "libentry.so",
        "type": "contentEmbed",
        "exported": true,
        "metadata": [
          {
            "name": "content_embed_config",
            "resource": "$profile:content_embed_config"
          }
        ]
      }
    ]
  }
}
```

**创建二级配置文件**(resources/base/profile/content_embed_config.json):
```json
{
  "content_embed_config": [
    {
      "oeid": "E0A8B74A-445B-4D7A-8B05-07B5509B50D8",
      "file_exts": ".doc|.docx",
      "icon": "$media:app_logo",
      "name": "$string:name",
      "description": "$string:description"
    }
  ]
}
```

**配置说明**:
- oeid: 唯一标识符,建议使用uuidgen命令生成或复用其他系统ID
- file_exts: 支持的文件扩展名,多个使用"|"分隔
- icon/name/description: 必须使用资源索引以支持多语言

### 步骤3: 添加动态链接库

**CMakeLists.txt配置**:
```cmake
add_library(entry SHARED
    # source files
)

target_link_libraries(entry PUBLIC
    # content embed
    libcontent_embed_ndk.so
    # hilog
    libhilog_ndk.z.so
    # ace
    libace_napi.z.so
    # pixelmap
    libpixelmap.so
    # ability
    libability_runtime.so
    # want
    libability_base_want.so
    # fileuri
    libohfileuri.so
    # libimage_source
    libimage_source.so
)
```

### 步骤4: 导入头文件和定义全局变量

```cpp
#include <cstdint>
#include <fstream>
#include <hilog/log.h>
#include <AbilityKit/ability_base/want.h>
#include <AbilityKit/ability_runtime/application_context.h>
#include <ContentEmbedKit/content_embed/content_embed_document.h>
#include <ContentEmbedKit/content_embed/content_embed_extension.h>
#include <filemanagement/file_uri/oh_file_uri.h>
#include <multimedia/image_framework/image/image_source_native.h>

// 全局变量
static ContentEmbed_ExtensionInstanceHandle g_instance = nullptr;
```

### 步骤5: 注册Extension回调函数

**主入口函数**:
```cpp
extern "C" void OH_AbilityRuntime_OnNativeExtensionCreate(
    AbilityRuntime_ExtensionInstance *instance, 
    const char *abilityName) 
{
    if (instance == nullptr) {
        OH_LOG_ERROR(LOG_APP, "instance is null");
        return;
    }
    
    ContentEmbed_ExtensionInstanceHandle ceExtensionInstance;
    ContentEmbed_ErrorCode ret;
    
    // 1. 获取OE Extension实例
    ret = OH_ContentEmbed_Extension_GetExtensionInstance(instance, &ceExtensionInstance);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetExtensionInstance failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 2. 给全局变量赋值
    g_instance = ceExtensionInstance;
    
    // 3. 注册生命周期回调
    ret = OH_ContentEmbed_Extension_RegisterOnCreateFunc(ceExtensionInstance, NativeOnCreate);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnCreateFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    ret = OH_ContentEmbed_Extension_RegisterOnDestroyFunc(ceExtensionInstance, NativeOnDestroy);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnDestroyFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 4. 注册服务端OE对象绑定/解绑回调
    ret = OH_ContentEmbed_Extension_RegisterOnObjectAttachFunc(ceExtensionInstance, RegisterOnObjectAttachFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnObjectAttachFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    ret = OH_ContentEmbed_Extension_RegisterOnObjectDetachFunc(ceExtensionInstance, RegisterOnObjectDetachFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnObjectDetachFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "OE Extension created successfully");
}
```

### 步骤6: 实现生命周期回调函数

```cpp
static void NativeOnCreate(ContentEmbed_ExtensionInstanceHandle instance, AbilityBase_Want *want)
{
    OH_LOG_INFO(LOG_APP, "enter NativeOnCreate");
    // 初始化Extension资源
}

static void NativeOnDestroy(ContentEmbed_ExtensionInstanceHandle instance)
{
    OH_LOG_INFO(LOG_APP, "enter NativeOnDestroy");
    // 清理Extension资源
    g_instance = nullptr;
}
```

### 步骤7: 实现服务端OE对象绑定回调

```cpp
static void RegisterOnObjectAttachFunc(
    ContentEmbed_ExtensionInstanceHandle instance, 
    ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    
    // 1. 注册OE文档写流回调(文件创建场景)
    ret = OH_ContentEmbed_Extension_RegisterOnWriteToDataStreamFunc(object, NativeOnWriteToDataStream);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnWriteToDataStreamFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 2. 注册能力查询回调
    ret = OH_ContentEmbed_Extension_RegisterOnGetCapabilityFunc(object, NativeOnGetCapability);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetCapabilityFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 3. 注册编辑操作回调
    ret = OH_ContentEmbed_Extension_RegisterOnDoEditFunc(object, NativeOnDoEdit);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnDoEditFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 4. 注册快照获取回调
    ret = OH_ContentEmbed_Extension_RegisterOnGetSnapshotFunc(object, NativeOnGetSnapshot);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetSnapshotFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 5. 注册编辑状态查询回调
    ret = OH_ContentEmbed_Extension_RegisterOnGetEditStatusFunc(object, NativeOnGetEditStatusFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetEditStatusFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Object attach callbacks registered successfully");
}

static void RegisterOnObjectDetachFunc(
    ContentEmbed_ExtensionInstanceHandle instance, 
    ContentEmbed_ObjectHandle object)
{
    OH_LOG_INFO(LOG_APP, "enter RegisterOnObjectDetachFunc");
    // 清理object相关资源
}
```

### 步骤8: 实现OE文档快照获取

```cpp
static void NativeOnGetSnapshot(ContentEmbed_ObjectHandle object)
{
    // 1. 获取快照文件路径
    std::string path = "/data/storage/el2/base/haps/entry/temp/snapshot_demo.png";
    
    // 2. 打开文件
    FILE *srcFile = fopen(path.c_str(), "rb");
    if (!srcFile) {
        OH_LOG_ERROR(LOG_APP, "Snapshot file open failed");
        // 降级处理:可以生成默认占位图
        return;
    }
    
    int fd = fileno(srcFile);
    
    // 3. 创建ImageSource实例
    OH_ImageSourceNative *source = nullptr;
    Image_ErrorCode errCode = OH_ImageSourceNative_CreateFromFd(fd, &source);
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "ImageSourceNative_CreateFromFd failed, errCode: %{public}d.", errCode);
        fclose(srcFile);
        return;
    }
    
    // 4. 创建解码选项
    OH_DecodingOptions *ops = nullptr;
    OH_DecodingOptions_Create(&ops);
    OH_DecodingOptions_SetDesiredDynamicRange(ops, IMAGE_DYNAMIC_RANGE_AUTO);
    
    // 5. 创建PixelMap对象
    OH_PixelmapNative *resPixMap = nullptr;
    errCode = OH_ImageSourceNative_CreatePixelmap(source, ops, &resPixMap);
    OH_DecodingOptions_Release(ops);
    
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "CreatePixelmap failed, errCode: %{public}d.", errCode);
        OH_ImageSourceNative_Release(source);
        fclose(srcFile);
        return;
    }
    
    // 6. 设置快照
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_Extension_SetSnapshot(object, resPixMap);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "SetSnapshot failed, errCode: %{public}d.", ret);
    }
    
    // 7. 释放资源
    OH_ImageSourceNative_Release(source);
    fclose(srcFile);
    
    OH_LOG_INFO(LOG_APP, "Snapshot set successfully");
}
```

### 步骤9: 实现OE文档编辑操作

```cpp
static void NativeOnDoEdit(ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    ContentEmbed_Document* ceDocument = nullptr;
    
    // 1. 获取当前OE文档
    ret = OH_ContentEmbed_Extension_GetContentEmbedDocument(object, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedDocument failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 2. 获取上下文实例
    ContentEmbed_ExtensionContextHandle context;
    ret = OH_ContentEmbed_Extension_GetContentEmbedContext(g_instance, &context);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedContext failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 3. 创建Want对象
    char* bundleName = "com.example.oeserverdemo";
    char* moduleName = "entry";
    char* abilityName = "EntryAbility";
    
    AbilityBase_Element element = {
        .bundleName = bundleName,
        .moduleName = moduleName,
        .abilityName = abilityName,
    };
    AbilityBase_Want* want = OH_AbilityBase_CreateWant(element);
    
    // 4. 获取OE文档RootStorage
    ContentEmbed_Storage *rootStorage = nullptr;
    ret = OH_ContentEmbed_Document_GetRootStorage(ceDocument, &rootStorage);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetRootStorage failed, errCode: %{public}d.", ret);
        OH_AbilityBase_DestroyWant(want);
        return;
    }
    
    // 5. 检查文档中是否有指定stream
    ContentEmbed_Stream *childStream;
    char* fileType = "aaa";
    ret = OH_ContentEmbed_Storage_GetStream(rootStorage, fileType, &childStream);
    
    if (ret == CE_ERR_OK) {
        // 6. 读取流数据并写入临时文件
        size_t bufferSize;
        ret = OH_ContentEmbed_Stream_GetSize(childStream, &bufferSize);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_GetSize failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        // 重置流位置
        ret = OH_ContentEmbed_Stream_Seek(childStream, 0);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_Seek failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        // 读取数据
        unsigned char *buffer;
        size_t num = 0;
        ret = OH_ContentEmbed_Stream_Read(childStream, &buffer, bufferSize, &num);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_Read failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        // 写入临时文件
        std::string tempPath = "/data/storage/el2/base/cache/temp_demo.aaa";
        std::ofstream outputFile(tempPath, std::ios::out | std::ios::binary);
        if (outputFile.is_open()) {
            outputFile.write(reinterpret_cast<const char*>(buffer), bufferSize);
            outputFile.close();
            OH_LOG_INFO(LOG_APP, "Data write successful");
        } else {
            OH_LOG_ERROR(LOG_APP, "Cannot open temp file");
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        // 7. 设置文件URI到Want
        char* tempFileUri;
        OH_FileUri_GetUriFromPath(tempPath.c_str(), tempPath.size(), &tempFileUri);
        OH_AbilityBase_SetWantUri(want, tempFileUri);
    }
    
    // 8. 启动UIAbility编辑文档
    ret = OH_ContentEmbed_Extension_ContextStartSelfUIAbility(context, want);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "ContextStartSelfUIAbility failed, errCode: %{public}d.", ret);
        OH_AbilityBase_DestroyWant(want);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "UIAbility started successfully");
    OH_AbilityBase_DestroyWant(want);
}
```

### 步骤10: 实现OE Extension能力查询

```cpp
static void NativeOnGetCapability(ContentEmbed_ObjectHandle object, uint32_t *bitmask)
{
    if (!bitmask) {
        OH_LOG_ERROR(LOG_APP, "bitmask is null");
        return;
    }
    
    // 设置支持的能力标志
    *bitmask = CE_CAPABILITY_SUPPORT_SNAPSHOT | CE_CAPABILITY_SUPPORT_DO_EDIT;
    
    OH_LOG_INFO(LOG_APP, "Capability: %{public}d", *bitmask);
}
```

### 步骤11: 实现OE文档编辑状态查询

```cpp
static void NativeOnGetEditStatusFunc(
    ContentEmbed_ObjectHandle object, 
    bool *isEditing, 
    bool *isModified)
{
    if (!isEditing || !isModified) {
        OH_LOG_ERROR(LOG_APP, "param is null");
        return;
    }
    
    // 返回文档编辑状态
    *isEditing = false;  // 文档未处于编辑态
    *isModified = false; // 文档未修改
    
    OH_LOG_INFO(LOG_APP, "isEditing: %{public}d, isModified: %{public}d", *isEditing, *isModified);
}
```

### 步骤12: 实现OE文档写流操作

```cpp
static void NativeOnWriteToDataStream(ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    ContentEmbed_Document* ceDocument = nullptr;
    
    // 1. 获取OE文档
    ret = OH_ContentEmbed_Extension_GetContentEmbedDocument(object, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedDocument failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 2. 获取Root Storage
    ContentEmbed_Storage *rootStorage = nullptr;
    ret = OH_ContentEmbed_Document_GetRootStorage(ceDocument, &rootStorage);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetRootStorage failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 3. 获取或创建流
    ContentEmbed_Stream *destStream;
    char* fileType = "aaa";
    ret = OH_ContentEmbed_Storage_GetStream(rootStorage, fileType, &destStream);
    if (ret != CE_ERR_OK) {
        // 流不存在则创建
        ret = OH_ContentEmbed_Storage_CreateStream(rootStorage, fileType, &destStream);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "CreateStream failed, errCode: %{public}d.", ret);
            return;
        }
    }
    
    // 4. 获取本地文件路径
    char nativeFilePath[MAX_PATH_LENGTH];
    ret = OH_ContentEmbed_Document_GetNativeFilePath(ceDocument, nativeFilePath);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetNativeFilePath failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 5. 读取本地文件数据
    std::string srcStreamPath = std::string(nativeFilePath);
    std::ifstream oriFile(srcStreamPath, std::ios::binary);
    if (!oriFile) {
        OH_LOG_ERROR(LOG_APP, "File not found: %{public}s", srcStreamPath.c_str());
        return;
    }
    
    oriFile.seekg(0, std::ios::end);
    size_t oriFileSize = oriFile.tellg();
    oriFile.seekg(0, std::ios::beg);
    
    std::vector<unsigned char> buffer(oriFileSize);
    oriFile.read(reinterpret_cast<char*>(buffer.data()), oriFileSize);
    oriFile.close();
    
    // 6. 写入OE文档流
    size_t num = 0;
    ret = OH_ContentEmbed_Stream_Write(destStream, buffer.data(), oriFileSize, &num);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "Stream_Write failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 7. 刷新OE文档
    ret = OH_ContentEmbed_Document_Flush(ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "Document_Flush failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Write to data stream successfully");
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| CE_ERR_OK | 操作成功 | 无需处理 |
| CE_ERR_INVALID_PARAM | 参数无效 | 检查参数是否为nullptr或格式错误 |
| CE_ERR_NULLPTR | 空指针错误 | 确保instance、object等参数不为null |
| CE_ERR_NO_PERMISSION | 权限不足 | 申请ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION权限 |
| CE_ERR_NOT_SUPPORTED | 不支持该功能 | 检查系统能力和API版本 |
| CE_ERR_START_ABILITY_FAILED | 启动UIAbility失败 | 检查Want参数、bundleName、abilityName是否正确 |
| CE_ERR_STREAM_NOT_FOUND | 流不存在 | 使用CreateStream创建流或检查fileType参数 |
| CE_ERR_DOCUMENT_FLUSH_FAILED | 文档刷新失败 | 检查文档状态和数据完整性 |
| IMAGE_SUCCESS | 图片操作成功 | 无需处理 |
| IMAGE_UNKNOWN_ERROR | 图片处理未知错误 | 检查图片文件格式和路径 |

## 编译和修复问题

### 依赖声明

**CMakeLists.txt完整配置**:
```cmake
cmake_minimum_required(VERSION 3.4.1)
project(OEServerDemo)

set(CMAKE_CXX_STANDARD 17)

add_library(entry SHARED
    src/main.cpp
    src/oe_extension_callbacks.cpp
)

target_link_libraries(entry PUBLIC
    libcontent_embed_ndk.so
    libhilog_ndk.z.so
    libace_napi.z.so
    libpixelmap.so
    libability_runtime.so
    libability_base_want.so
    libohfileuri.so
    libimage_source.so
)

target_include_directories(entry PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/include
)
```

### 环境要求
- HarmonyOS SDK: API version 24+
- DevEco Studio: 3.1+
- CMake: 3.4.1+
- C++标准: C++17

### 常见编译问题

**问题1: 找不到libcontent_embed_ndk.so**
```
error: cannot find -lcontent_embed_ndk
```
**解决方法**: 检查HarmonyOS SDK版本是否>=API 24,确保ContentEmbed Kit已安装

**问题2: 头文件找不到**
```
fatal error: ContentEmbedKit/content_embed/content_embed_extension.h: No such file or directory
```
**解决方法**: 在CMakeLists.txt中添加正确的include路径,或检查SDK安装路径

**问题3: 权限未申请**
```
Permission denied: ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION
```
**解决方法**: 在module.json5的requestPermissions中声明权限

**问题4: 系统能力不支持**
```
SystemCapability check failed: SystemCapability.ContentEmbed.ObjectEditor
```
**解决方法**: 检查设备API版本>=24,更换支持ObjectEditor的设备

## 常见问题与解决方法

### Q1: OE Extension无法启动
**原因**: module.json5配置错误或权限未申请
**解决方法**:
- 检查extensionAbilities配置: type必须为"contentEmbed",exported必须为true
- 检查metadata配置: resource指向正确的二级配置文件
- 确认已申请ohos.permission.REGISTER_OBJECTEDITOR_EXTENSION权限

### Q2: 客户端无法连接OE服务端
**原因**: oeid配置错误或文件扩展名不匹配
**解决方法**:
- 检查oeid是否唯一且格式正确(UUID格式)
- 确认file_exts包含客户端请求的文件扩展名
- 使用uuidgen命令生成新的oeid

### Q3: 快照生成失败
**原因**: 图片文件不存在或格式不支持
**解决方法**:
- 检查快照文件路径是否正确
- 确认图片格式为PNG/JPEG等支持格式
- 使用OH_ImageSourceNative API检查图片有效性
- 提供默认占位图作为降级方案

### Q4: UIAbility启动失败
**原因**: Want参数错误或Ability不存在
**解决方法**:
- 检查bundleName、moduleName、abilityName是否正确
- 确认EntryAbility已配置在module.json5中
- 检查Want的URI是否有效
- 使用OH_LOG_ERROR记录详细错误信息

### Q5: 文档数据写入失败
**原因**: 流不存在或文件路径错误
**解决方法**:
- 使用OH_ContentEmbed_Storage_CreateStream创建流
- 检查nativeFilePath是否正确
- 确认文件存在且可读
- 检查文件大小不超过缓冲区限制

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "oeExtensionCreated": true,
  "callbacksRegistered": [
    "OnCreate",
    "OnDestroy",
    "ObjectAttach",
    "ObjectDetach",
    "WriteToDataStream",
    "GetSnapshot",
    "DoEdit",
    "GetCapability",
    "GetEditStatus"
  ],
  "apiUsed": [
    "OH_ContentEmbed_Extension_GetExtensionInstance",
    "OH_ContentEmbed_Extension_RegisterOnCreateFunc",
    "OH_ContentEmbed_Extension_RegisterOnDestroyFunc",
    "OH_ContentEmbed_Extension_RegisterOnObjectAttachFunc",
    "OH_ContentEmbed_Extension_RegisterOnObjectDetachFunc",
    "OH_ContentEmbed_Extension_RegisterOnWriteToDataStreamFunc",
    "OH_ContentEmbed_Extension_RegisterOnGetSnapshotFunc",
    "OH_ContentEmbed_Extension_RegisterOnDoEditFunc",
    "OH_ContentEmbed_Extension_RegisterOnGetCapabilityFunc",
    "OH_ContentEmbed_Extension_RegisterOnGetEditStatusFunc",
    "OH_ContentEmbed_Extension_GetContentEmbedDocument",
    "OH_ContentEmbed_Extension_GetContentEmbedContext",
    "OH_ContentEmbed_Extension_SetSnapshot",
    "OH_ContentEmbed_Extension_ContextStartSelfUIAbility",
    "OH_ContentEmbed_Document_GetRootStorage",
    "OH_ContentEmbed_Storage_GetStream",
    "OH_ContentEmbed_Storage_CreateStream",
    "OH_ContentEmbed_Stream_GetSize",
    "OH_ContentEmbed_Stream_Seek",
    "OH_ContentEmbed_Stream_Read",
    "OH_ContentEmbed_Stream_Write",
    "OH_ContentEmbed_Document_Flush",
    "OH_ImageSourceNative_CreateFromFd",
    "OH_ImageSourceNative_CreatePixelmap",
    "OH_DecodingOptions_Create",
    "OH_DecodingOptions_SetDesiredDynamicRange",
    "OH_AbilityBase_CreateWant",
    "OH_AbilityBase_SetWantUri",
    "OH_FileUri_GetUriFromPath"
  ],
  "configuration": {
    "oeid": "E0A8B74A-445B-4D7A-8B05-07B5509B50D8",
    "fileExts": ".doc|.docx",
    "abilityName": "OEExtAbility"
  },
  "logMessages": [
    "OE Extension created successfully",
    "Object attach callbacks registered successfully",
    "Snapshot set successfully",
    "UIAbility started successfully"
  ]
}
```

## 参考文档

- [API开发指南](references/content-embed-server-guidelines.md)
- [Content Embed Kit术语](references/content-embed-kit-terminology.md)

## 完整示例代码

- [完整C++示例](assets/oe_server_example.cpp)
- [配置文件示例](assets/content_embed_config.json)
- [CMakeLists.txt示例](assets/CMakeLists.txt)
