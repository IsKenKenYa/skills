---
name: hmos-content-embed-kit-content-embed-client-guidelines
description: 实现OE客户端应用开发，支持文档嵌入与协同编辑，需具备SystemCapability.ContentEmbed.ObjectEditor系统能力并申请ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION权限，适用于CAD嵌入Excel、文档编辑器嵌入图片表格、笔记应用跨应用协作等场景
---

# 客户端应用开发技能

## 功能描述

本技能用于开发OE（Object Editor）客户端应用，实现文档嵌入与协同编辑功能。OE客户端应用指嵌入其他文档的应用，通过调用OE框架层接口实现：
- 嵌入外部文档
- 展示文档快照
- 按需启动OE服务端应用编辑文档
- 跨进程通信与服务端OE对象交互

## 使用场景

### 触发词
- "Content Embed客户端开发"
- "OE客户端应用"
- "文档嵌入开发"
- "Object Editor客户端"
- "嵌入文档协同编辑"

### 能做
- 查询设备支持的可嵌入文档格式信息
- 创建OE文档（基于OEID或文件）
- 创建客户端OE对象并与服务端通信
- 实现文档嵌入、快照获取、编辑启动功能
- 处理文档更新、错误、编辑完成等回调
- 读写OE格式文件数据

### 绝不做
- 不处理OE服务端应用开发（需要使用服务端开发技能）
- 不处理超出Content Embed Kit范围的文档操作
- 不支持不具备系统能力的设备
- 不处理未申请权限的场景

### 补充
- 必须具备SystemCapability.ContentEmbed.ObjectEditor系统能力
- 必须申请ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION权限
- 仅支持Native C++ API开发（ArkTS侧仅负责UI与Context传递）
- OE格式文件数据流存储时需先落盘至本地
- 需在`entry/build-profile.json5`中配置`externalNativeOptions`指向CMakeLists.txt
- 需创建`.d.ts`声明文件供ArkTS侧import，路径为`cpp/types/lib<模块名>/Index.d.ts`
- Native模块注册函数必须使用`napi_module_register`（非`napi_register`），且构造函数需`extern "C"`声明
- ArkTS侧调用NAPI函数时必须为返回值添加显式类型注解（如`const result: boolean = ...`）
- Content Embed Kit 头文件标注 `@since 24`，最低支持 API 24（HarmonyOS 6.1.1），API 23 及以下设备不可用
- `hilog/log.h` 已定义 `LOG_TAG`、`LOG_DOMAIN` 宏，源文件中**不得**再用这两个名字作为变量名（详见问题8）
- `MAX_OEID_LENGTH`、`MAX_NAME_LENGTH`、`MAX_DESCRIPTION_LENGTH` 已在 `content_embed_common.h`/`content_embed_proxy.h` 中定义，源文件中**不得**重定义（详见问题9）
- `CanIUse` 为 ArkTS 接口，Native C++ 侧无法直接调用，需在 ArkTS 侧完成能力检查或将 `CE_ERR_DEVICE_NOT_SUPPORTED` 作为兜底判断

## 调用规范和规则

### 输入约束
- 文件路径：必须是有效的本地文件路径
- OEID长度：不超过MAX_OEID_LENGTH
- 文件后缀：必须是设备支持的格式
- locale参数：必须为有效的语言标识
- buffer大小：建议使用4096字节分块

### 执行约束
- 最大迭代次数：读取OE文档时采用分块读取
- API调用频次：建议在API调用间添加0.1秒延迟
- 资源管理：必须及时销毁ContentEmbedInfo、Document、ExtensionProxy等对象
- 回调注册：必须完整注册所有4个回调函数

### 内容约束
- 禁止跳过系统能力检查
- 禁止跳过权限申请
- 禁止使用未注册的客户端OE对象进行通信
- 禁止在回调函数中执行耗时操作

### 降级约束
- 系统能力不支持：提示用户设备不支持并引导升级
- 权限不足：提示用户申请必要权限
- API调用失败：记录错误日志并返回错误码
- 文件不存在：提示用户检查文件路径
- 服务端不支持编辑：跳过编辑操作，仅获取快照

## 调用流程和步骤

### 步骤1：环境准备与权限检查

**前置校验**：
1. 检查设备是否具备SystemCapability.ContentEmbed.ObjectEditor系统能力
2. 确认已申请ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION权限
3. 准备UIAbility Context实例

**系统能力检查示例**：
> 注意：`CanIUse` 是 ArkTS 侧的全局接口，Native C++ 侧无法直接调用。推荐在 ArkTS 侧（如 `EntryAbility.onWindowStageCreate` 中）调用 `canIUse(SystemCapability.ContentEmbed.ObjectEditor)` 完成能力检测，再将结果传给 Native；或在 C++ 侧直接调用 OE 接口，根据返回的错误码 `CE_ERR_DEVICE_NOT_SUPPORTED (801)` 判断设备是否支持。

ArkTS 侧能力检查（推荐）：
```typescript
// ArkTS 侧（EntryAbility 或页面 aboutToAppear 中）
const canUse: boolean = canIUse('SystemCapability.ContentEmbed.ObjectEditor');
if (!canUse) {
    hilog.error(0x0000, 'ContentEmbedClient', 'Device does not support ContentEmbed capability');
    return;
}
```

C++ 侧按错误码降级（兜底方案）：
```cpp
// Native 侧调用 OE 接口后检查错误码
ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateContentEmbedInfo(&info);
if (errCode == CE_ERR_DEVICE_NOT_SUPPORTED) {
    OH_LOG_ERROR(LOG_APP, "Device does not support ContentEmbed capability, errCode: %{public}d.", errCode);
    return;
}
```

**权限配置示例**：
```json
// module.json5中配置权限
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION"
      }
    ]
  }
}
```

### 步骤2：查询设备支持的文档格式信息

**示例代码**：
```cpp
void QueryAllFormat(const std::string &locale)
{
    ContentEmbed_Info* contentEmbedInfo = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateContentEmbedInfo(&contentEmbedInfo);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateContentEmbedInfo failed, errCode: %{public}d.", errCode);
        return;
    }
    
    errCode = OH_ContentEmbed_GetContentEmbedInfo(locale.c_str(), contentEmbedInfo);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetContentEmbedInfo failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
        return;
    }
    
    uint32_t count = 0;
    errCode = OH_ContentEmbed_GetFormatCountFromInfo(contentEmbedInfo, &count);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetFormatCountFromInfo failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
        return;
    }
    
    for (uint32_t i = 0; i < count; i++) {
        ContentEmbed_Format* ceFormat = nullptr;
        errCode = OH_ContentEmbed_GetFormatFromInfo(contentEmbedInfo, i, &ceFormat);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetFormatFromInfo failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        char oeid[MAX_OEID_LENGTH];
        errCode = OH_ContentEmbed_GetOEidFromFormat(ceFormat, oeid);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetOEidFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        char name[MAX_NAME_LENGTH];
        char description[MAX_DESCRIPTION_LENGTH];
        errCode = OH_ContentEmbed_GetNameAndDescriptionFromFormat(ceFormat, name, description);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetNameAndDescriptionFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        OH_PixelmapNative* pixelMap = nullptr;
        errCode = OH_ContentEmbed_GetIconFromFormat(ceFormat, &pixelMap);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetIconFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        unsigned int extCount = 0;
        char **fileNameExtensions = OH_ContentEmbed_GetFileNameExtensionsFromFormat(ceFormat, &extCount);
        if (fileNameExtensions == nullptr) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetFileNameExtensionsFromFormat failed");
            continue;
        }
    }
    
    OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
}
```

### 步骤3：创建OE文档

**方式一：基于OEID创建**：
```cpp
void CreateDocumentByOEid(const std::string &oeid)
{
    ContentEmbed_Document* ceDocument = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateDocumentByOEid(oeid.c_str(), &ceDocument);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateDocumentByOEid failed, errCode: %{public}d.", errCode);
        return;
    }
    // 使用ceDocument进行后续操作
}
```

**方式二：基于文件创建**：
```cpp
void CreateDocumentByFile(std::string filePath)
{
    ContentEmbed_Document *ceDocument = nullptr;
    bool isLinking = false;  // true为链接方式，false为嵌入方式
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_CreateDocumentByFile(
        filePath.c_str(), filePath.size(), isLinking, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateDocumentByFile failed, errCode: %{public}d.", ret);
        return;
    }
}
```

**方式三：基于OE格式文件加载**：
```cpp
void LoadDocumentFromFile(std::string oeFormatFilePath)
{
    ContentEmbed_Document *ceDocument = nullptr;
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_LoadDocumentFromFile(
        oeFormatFilePath.c_str(), oeFormatFilePath.size(), &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_LoadDocumentFromFile failed, errCode: %{public}d.", ret);
        return;
    }
}
```

### 步骤4：创建客户端OE对象

**回调函数定义**：
```cpp
void ClientCallBack_OnUpdateFunc(ContentEmbed_ExtensionProxy *proxy)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnUpdateFunc");
    ContentEmbed_Document *document = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_Proxy_GetDocument(proxy, &document);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetDocument failed, errCode: %{public}d.", errCode);
        return;
    }
    
    bool isLinking = false;
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_Document_IsLinking(document, &isLinking);
    if (ret == CE_ERR_OK && isLinking) {
        OH_LOG_INFO(LOG_APP, "linking document, No need to save to the sandbox");
        return;
    }
    
    const size_t CHUNK_SIZE = 4096;
    uint8_t *buffer = new (std::nothrow) uint8_t[CHUNK_SIZE + 1];
    if (!buffer) return;
    
    size_t offset = 0;
    size_t actualRead = 0;
    do {
        ret = OH_ContentEmbed_Document_Read(buffer, CHUNK_SIZE, document, offset, &actualRead);
        if (ret != CE_ERR_OK || actualRead == 0) break;
        // 处理buffer数据流
        offset += actualRead;
    } while (true);
    
    delete[] buffer;
}

void ClientCallBack_OnErrorFunc(ContentEmbed_ExtensionProxy *proxy, ContentEmbed_ErrorCode error)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnErrorFunc, error: %{public}d", error);
}

void ClientCallBack_OnEditingFinishedFunc(ContentEmbed_ExtensionProxy *proxy, bool dataModified)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnEditingFinishedFunc, dataModified: %{public}d", dataModified);
    ContentEmbed_Document *document = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_Proxy_GetDocument(proxy, &document);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetDocument failed, errCode: %{public}d.", errCode);
        return;
    }
    OH_ContentEmbed_DestroyDocument(document);
    OH_ContentEmbed_DestroyExtensionProxy(proxy);
}

void ClientCallBack_OnExtensionStoppedFunc(ContentEmbed_ExtensionProxy *proxy)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnExtensionStoppedFunc");
}
```

**创建客户端OE对象并注册回调**：
```cpp
void CreateProxy(void* contextPtr, ContentEmbed_Document *oeDocument)
{
    ContentEmbed_ExtensionProxy* proxy;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateExtensionProxy(oeDocument, &proxy, contextPtr);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateExtensionProxy failed, errCode: %{public}d.", errCode);
        return;
    }
    
    errCode = OH_ContentEmbed_Proxy_RegisterOnUpdateFunc(proxy, ClientCallBack_OnUpdateFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnUpdateFunc failed, errCode: %{public}d.", errCode);
        return;
    }
    
    errCode = OH_ContentEmbed_Proxy_RegisterOnErrorFunc(proxy, ClientCallBack_OnErrorFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnErrorFunc failed, errCode: %{public}d.", errCode);
        return;
    }
    
    errCode = OH_ContentEmbed_Proxy_RegisterOnEditingFinishedFunc(proxy, ClientCallBack_OnEditingFinishedFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnEditingFinishedFunc failed, errCode: %{public}d.", errCode);
        return;
    }
    
    errCode = OH_ContentEmbed_Proxy_RegisterOnExtensionStoppedFunc(proxy, ClientCallBack_OnExtensionStoppedFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnExtensionStoppedFunc failed, errCode: %{public}d.", errCode);
        return;
    }
}
```

### 步骤5：获取UIAbility Context

**ArkTS侧获取Context**：
```typescript
import contentembeddemo from 'libcontentembeddemo.so';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 获取UIAbility Context并传递给Native侧
// 注意：NAPI返回值必须显式声明类型，避免arkts-no-any-unknown错误
const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
const result: boolean = contentembeddemo.receiveContext(context);
```

**C++侧接收Context**：
```cpp
#include <string>
#include <napi/native_api.h>

static napi_ref contextRef = nullptr;

static napi_value ReceiveContext(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value argv[1] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    
    napi_value contextObj = argv[0];
    void* contextPtr = nullptr;
    
    // 创建强引用，防止ArkTS垃圾回收
    napi_create_reference(env, contextObj, 1, &contextRef);
    
    // 解包为C++指针
    napi_status status = napi_unwrap(env, contextObj, &contextPtr);
    if (status != napi_ok || contextPtr == nullptr) {
        napi_throw_error(env, nullptr, "Failed to unwrap context");
        return nullptr;
    }
    
    // 记录contextPtr，后续使用
    napi_value result;
    napi_get_boolean(env, true, &result);
    return result;
}

EXTERN_C_START
static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor desc[] = {
        {"receiveContext", nullptr, ReceiveContext, nullptr, nullptr, nullptr, napi_default, nullptr},
    };
    napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
    return exports;
}
EXTERN_C_END

static napi_module demoModule = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = Init,
    .nm_modname = "contentembeddemo",
    .nm_priv = ((void*)0),
    .reserved = { 0 },
};

// 注意：必须使用extern "C"和napi_module_register（非napi_register）
extern "C" __attribute__((constructor)) void RegisterModule(void) {
    napi_module_register(&demoModule);
}
```

### 步骤6：客户端OE对象与OE Extension交互

**示例代码**：
```cpp
void HandleProxy(ContentEmbed_ExtensionProxy* proxy)
{
    ContentEmbed_ErrorCode errCode = CE_ERR_OK;
    
    // 启动OE Extension组件
    errCode = OH_ContentEmbed_Proxy_StartWork(proxy);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_StartWork failed, errCode: %{public}d.", errCode);
        return;
    }
    
    // 查询OE Extension组件能力
    uint32_t bitmask = 0;
    errCode = OH_ContentEmbed_Proxy_GetCapability(proxy, &bitmask);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetCapability failed, errCode: %{public}d.", errCode);
        return;
    }
    
    if ((bitmask & CE_CAPABILITY_SUPPORT_DO_EDIT) != 0) {
        // 服务端支持编辑能力时，通知OE服务端编辑OE文档
        errCode = OH_ContentEmbed_Proxy_DoEdit(proxy);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_DoEdit failed, errCode: %{public}d.", errCode);
            return;
        }
    }
    
    // 查询OE文档的编辑状态
    bool isEditing = false;
    bool isModified = false;
    errCode = OH_ContentEmbed_Proxy_GetEditStatus(proxy, &isEditing, &isModified);
    
    if ((bitmask & CE_CAPABILITY_SUPPORT_SNAPSHOT) != 0) {
        // 服务端支持获取OE快照能力时，获取OE文档快照
        OH_PixelmapNative* pixelMap;
        errCode = OH_ContentEmbed_Proxy_GetSnapshot(proxy, &pixelMap);
    }
    
    // 当proxy不需要和服务端交互时
    OH_ContentEmbed_Proxy_StopWork(proxy);
}
```

### 步骤7：资源清理

```cpp
// 在编辑完成或Extension停止回调中清理资源
void CleanupResources(ContentEmbed_ExtensionProxy* proxy) {
    ContentEmbed_Document *document = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_Proxy_GetDocument(proxy, &document);
    if (errCode == CE_ERR_OK && document != nullptr) {
        OH_ContentEmbed_DestroyDocument(document);
    }
    OH_ContentEmbed_DestroyExtensionProxy(proxy);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| CE_ERR_OK | 操作成功 | 无需处理 |
| 其他错误码 | API调用失败 | 检查参数、权限、系统能力，查看日志详情 |

## 编译和修复问题

### 工程结构

Native C++工程需在`entry/src/main/cpp/`目录下创建以下文件：

```
entry/src/main/
├── cpp/
│   ├── CMakeLists.txt
│   ├── napi_init.cpp          # Native模块注册与接口导出
│   ├── content_embed_client.cpp # Content Embed客户端逻辑
│   └── types/
│       └── libcontentembeddemo/
│           └── Index.d.ts     # TypeScript声明文件（必需）
├── ets/
│   └── pages/
│       └── Index.ets          # ArkTS UI页面
└── module.json5
```

### 依赖声明

**CMakeLists.txt（完整示例）**：
```cmake
cmake_minimum_required(VERSION 3.5.0)
project(contentembeddemo)

set(NATIVERENDER_ROOT_PATH ${CMAKE_CURRENT_SOURCE_DIR})

include_directories(${NATIVERENDER_ROOT_PATH})

add_library(contentembeddemo SHARED
    napi_init.cpp
    content_embed_client.cpp)

target_link_libraries(contentembeddemo PUBLIC
    libcontent_embed_ndk.so    # content embed
    libhilog_ndk.z.so          # hilog
    libace_napi.z.so           # ace napi
    libpixelmap.so             # pixelmap
)
```

**TypeScript声明文件（Index.d.ts）**：
```typescript
// 路径: entry/src/main/cpp/types/libcontentembeddemo/Index.d.ts
// 模块名必须与CMakeLists.txt中add_library的名称一致
export const receiveContext: (context: Object) => boolean;
export const queryFormats: (locale: string) => boolean;
export const createDocument: (path: string, type: number) => boolean;
```

**build-profile.json5配置（entry模块）**：
```json5
// 路径: entry/build-profile.json5
{
  "apiType": "stageMode",
  "buildOption": {
    "externalNativeOptions": {
      "path": "./src/main/cpp/CMakeLists.txt",
      "arguments": "",
      "cppFlags": ""
    }
  }
}
```

**头文件引用**：
```cpp
#include <string>
#include <cstdint>
#include <napi/native_api.h>
#include <ContentEmbedKit/content_embed/content_embed_common.h>
#include <ContentEmbedKit/content_embed/content_embed_document.h>
#include <ContentEmbedKit/content_embed/content_embed_proxy.h>
#include <hilog/log.h>
#include <multimedia/image_framework/image/pixelmap_native.h>
```

> **注意**：使用`std::string`的`.cpp`文件必须包含`#include <string>`，否则会报`no type named 'string' in namespace 'std'`错误。`napi_init.cpp`中使用`napi` API需包含`#include <napi/native_api.h>`。

### 环境要求
- HarmonyOS SDK：API 24（6.1.1）及以上（Content Embed Kit 头文件标注 `@since 24`，API 23 设备不可用）
- 设备能力：SystemCapability.ContentEmbed.ObjectEditor
- 权限：ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION
- 编译工具：DevEco Studio 6.1.1+ 或 Command Line Tools
- 开发语言：Native C++（ArkTS侧仅负责UI与Context传递）
- 设备类型：建议在 `module.json5` 中配置 `deviceTypes: ["default", "tablet"]`，OE 嵌入场景（如CAD嵌入Excel）主要面向平板/2-in-1设备

### 常见编译问题

**问题1：找不到ContentEmbedKit头文件**
```
fatal error: ContentEmbedKit/content_embed/content_embed_common.h: No such file or directory
```
**解决方法**：确保HarmonyOS SDK版本支持Content Embed Kit（API 24 / 6.1.1+），检查SDK路径配置

**问题2：权限未配置导致运行失败**
```
OH_ContentEmbed_CreateExtensionProxy failed, errCode: xxx
```
**解决方法**：在module.json5中添加ohos.permission.CONNECT_OBJECTEDITOR_EXTENSION权限

**问题3：系统能力不支持**
```
Device does not support ContentEmbed capability
```
**解决方法**：检查设备是否具备SystemCapability.ContentEmbed.ObjectEditor系统能力，引导用户升级设备

**问题4：std::string未定义**
```
error: no type named 'string' in namespace 'std'
```
**解决方法**：在`.cpp`文件顶部添加`#include <string>`。即使其他头文件间接包含了`<string>`，在ArkTS NAPI编译环境下可能不可用，必须显式包含。

**问题5：napi_register未声明**
```
error: use of undeclared identifier 'napi_register'
```
**解决方法**：模块注册函数应使用`napi_module_register`而非`napi_register`：
```cpp
// 错误写法
extern __attribute__((constructor)) void RegisterModule(void) {
    napi_register(&demoModule);  // 编译错误
}

// 正确写法
extern "C" __attribute__((constructor)) void RegisterModule(void) {
    napi_module_register(&demoModule);  // 正确API名称
}
```
> **注意**：构造函数必须使用`extern "C"`声明C链接，否则可能导致符号链接失败。

**问题6：ArkTS catch子句类型注解错误**
```
Error: Type annotation in catch clause is not supported (arkts-no-types-in-catch)
Error: Use explicit types instead of "any", "unknown" (arkts-no-any-unknown)
```
**解决方法**：ArkTS禁止在catch子句中使用类型注解，且禁止直接使用`any`/`unknown`类型。正确写法：
```typescript
// 错误写法
} catch (err: BusinessError) {
    this.appendLog(`error: ${JSON.stringify(err)}`);
}

// 正确写法
import { BusinessError } from '@kit.BasicServicesKit';
// ...
} catch (err) {
    const error: BusinessError = err as BusinessError;
    this.appendLog(`error: ${JSON.stringify(error)}`);
}
```

**问题7：NAPI模块返回值类型为any**
```
Error: Use explicit types instead of "any", "unknown" (arkts-no-any-unknown)
```
**解决方法**：从`lib*.so`导入的NAPI函数返回值在类型验证未启用时默认为`any`，必须显式声明类型：
```typescript
// 错误写法（result被推断为any）
const result = contentembeddemo.receiveContext(context);

// 正确写法
const result: boolean = contentembeddemo.receiveContext(context);
```
> **注意**：ArkTS编译器会输出警告"module for 'libcontentembeddemo.so' is not verified"，此警告在当前SDK版本可忽略，但需确保`.d.ts`声明文件存在且路径正确。

**问题8：LOG_TAG/LOG_DOMAIN 宏重定义导致编译失败**
```
error: expected unqualified-id
static const char *LOG_TAG = "ContentEmbedClient";
                   ^
note: expanded from macro 'LOG_TAG'
#define LOG_TAG NULL
```
**原因**：`hilog/log.h` 已将 `LOG_TAG` 定义为 `NULL`、`LOG_DOMAIN` 定义为 `0`。`OH_LOG_INFO`/`OH_LOG_ERROR` 等宏内部直接引用这两个宏。在 `.cpp` 中再用 `LOG_TAG` 作为变量名会被宏展开，导致编译错误。
**解决方法**：不要在源文件中定义名为 `LOG_TAG` 或 `LOG_DOMAIN` 的变量；如需自定义 tag/domain，可在包含 `hilog/log.h` 前用 `#define LOG_DOMAIN 0xXXXX` 与 `#define LOG_TAG "MyTag"` 覆盖（须在 include 之前），或直接使用默认值。
```cpp
// 错误写法
#include <hilog/log.h>
static const char *LOG_TAG = "ContentEmbedClient";  // 与 hilog 宏冲突，编译报错

// 正确写法（使用默认 LOG_TAG/LOG_DOMAIN，不定义同名变量）
#include <hilog/log.h>
OH_LOG_INFO(LOG_APP, "log message");  // 直接使用
```

**问题9：MAX_OEID_LENGTH / MAX_NAME_LENGTH / MAX_DESCRIPTION_LENGTH 宏重定义告警**
```
warning: "MAX_OEID_LENGTH" redefined
note: this is the location of the previous definition
```
**原因**：`content_embed_common.h` 定义了 `MAX_OEID_LENGTH`（值 `1 * 40`），`content_embed_proxy.h` 定义了 `MAX_NAME_LENGTH`、`MAX_DESCRIPTION_LENGTH`（值均为 `1 * 1024`）。在 `.cpp` 中再次 `#define` 这些宏会产生重定义告警；若自定义值小于头文件值，还可能引发缓冲区溢出。
**解决方法**：**不要**在源文件中重定义这三个宏，直接使用头文件提供的定义：
```cpp
// 错误写法
#define MAX_OEID_LENGTH 256         // 与头文件冲突
#define MAX_NAME_LENGTH 128
#define MAX_DESCRIPTION_LENGTH 512

// 正确写法（直接使用头文件宏）
#include <ContentEmbedKit/content_embed/content_embed_common.h>
#include <ContentEmbedKit/content_embed/content_embed_proxy.h>
char oeid[MAX_OEID_LENGTH];          // 头文件已定义，直接使用
char name[MAX_NAME_LENGTH];
char description[MAX_DESCRIPTION_LENGTH];
```

**问题10：Windows 下 CMake/Ninja 因路径过长构建失败**
```
ninja: error: loading 'build.ninja': The system cannot find the path specified.
CMake Warning: The object file directory ... has 282 characters.
The maximum full path to an object file is 250 characters (CMAKE_OBJECT_PATH_MAX).
```
**原因**：当工程路径较长时，`entry/.cxx/default/default/debug/<abi>/CMakeFiles/CMakeScratch/...` 下对象文件全路径会超过 CMake 的 `CMAKE_OBJECT_PATH_MAX`（250）及 Windows `MAX_PATH`（260）限制，导致编译器 ABI 检测步骤失败、`build.ninja` 无法生成。
**解决方法**：将工程置于短路径下构建（如 `C:\xxx`），或通过目录联接（junction）将长路径映射为短路径后再 build。`hvigorw` 会将中间产物输出到工程目录下的 `.cxx`/`build` 子目录，工程根路径越短越好。同时确认 `DEVECO_SDK_HOME` 指向 SDK 根目录（包含 `default` 子目录的 `sdk` 文件夹），而非 `sdk/default`。

## 常见问题与解决方法

### Q1：如何判断设备是否支持Content Embed功能？
**原因**：不同设备可能具备不同的系统能力
**解决方法**：
- 在 ArkTS 侧调用 `canIUse('SystemCapability.ContentEmbed.ObjectEditor')` 查询系统能力（`CanIUse` 为 ArkTS 接口，Native C++ 侧不可直接调用）
- 在应用启动时进行能力检查
- 不支持时提示用户并提供降级方案
- 兜底：C++ 侧调用 OE 接口后检查错误码 `CE_ERR_DEVICE_NOT_SUPPORTED (801)`

### Q2：客户端OE对象的回调函数必须注册吗？
**原因**：回调函数用于处理服务端的状态通知
**解决方法**：
- 必须完整注册所有4个回调函数：OnUpdate、OnError、OnEditingFinished、OnExtensionStopped
- 注册顺序无要求但不能遗漏
- 在回调中避免耗时操作

### Q3：OE文档数据如何保存到客户端应用？
**原因**：需要在OnUpdate回调中处理文档更新
**解决方法**：
- 在OnUpdate回调中调用OH_ContentEmbed_Proxy_GetDocument获取文档
- 使用OH_ContentEmbed_Document_Read分块读取数据
- 判断是否为链接文档，链接文档无需保存
- 将数据写入客户端应用文档

### Q4：如何处理编辑完成的场景？
**原因**：编辑完成时需要释放资源
**解决方法**：
- 在OnEditingFinished回调中销毁OE文档和客户端OE对象
- 释放相关资源避免内存泄漏
- 如果需要继续编辑，重新创建新的客户端OE对象

### Q5：服务端不支持编辑能力怎么办？
**原因**：不同服务端可能具备不同的能力
**解决方法**：
- 使用OH_ContentEmbed_Proxy_GetCapability查询服务端能力
- 检查CE_CAPABILITY_SUPPORT_DO_EDIT标志位
- 不支持编辑时跳过DoEdit调用，仅获取快照或展示文档

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "oeDocumentCreated": true,
  "clientProxyCreated": true,
  "extensionStarted": true,
  "editInitiated": boolean,
  "snapshotObtained": boolean,
  "apiUsed": [
    "OH_ContentEmbed_CreateContentEmbedInfo",
    "OH_ContentEmbed_GetContentEmbedInfo",
    "OH_ContentEmbed_CreateDocumentByOEid",
    "OH_ContentEmbed_CreateExtensionProxy",
    "OH_ContentEmbed_Proxy_RegisterOnUpdateFunc",
    "OH_ContentEmbed_Proxy_RegisterOnErrorFunc",
    "OH_ContentEmbed_Proxy_RegisterOnEditingFinishedFunc",
    "OH_ContentEmbed_Proxy_RegisterOnExtensionStoppedFunc",
    "OH_ContentEmbed_Proxy_StartWork",
    "OH_ContentEmbed_Proxy_GetCapability",
    "OH_ContentEmbed_Proxy_DoEdit",
    "OH_ContentEmbed_Proxy_GetEditStatus",
    "OH_ContentEmbed_Proxy_GetSnapshot",
    "OH_ContentEmbed_Document_Read"
  ]
}
```

## 参考文档

- [客户端应用开发指南](references/content-embed-client-guidelines.md)
- [Content Embed Kit术语](references/content-embed-kit-terminology.md)
**注意**：以下API参考文档需要在HarmonyOS官方文档网站补充：
- OH_ContentEmbed系列API完整参考说明
- OE框架层接口详细说明

## 完整示例代码

- [完整客户端开发示例](assets/content_embed_client_example.cpp)
- [Native模块注册示例](assets/native_module_example.cpp)
- [CMakeLists.txt配置示例](assets/CMakeLists.txt)
- [TypeScript声明文件示例](assets/Index.d.ts)
- [build-profile.json5配置示例](assets/build_profile.json5)
- [ArkTS UI页面示例](assets/Index.ets)
- [权限配置示例](assets/module.json5)
