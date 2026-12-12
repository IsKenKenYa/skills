#include <string>
#include <cstdint>
#include <ContentEmbedKit/content_embed/content_embed_common.h>
#include <ContentEmbedKit/content_embed/content_embed_document.h>
#include <ContentEmbedKit/content_embed/content_embed_proxy.h>
#include <hilog/log.h>
#include <multimedia/image_framework/image/pixelmap_native.h>

// 注意：MAX_OEID_LENGTH / MAX_NAME_LENGTH / MAX_DESCRIPTION_LENGTH 已在
// content_embed_common.h / content_embed_proxy.h 中定义，此处不要重复 #define，
// 否则会产生宏重定义告警（值不一致还可能引发缓冲区溢出）。

static ContentEmbed_ExtensionProxy* currentProxy = nullptr;

void ClientCallBack_OnUpdateFunc(ContentEmbed_ExtensionProxy *proxy)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnUpdateFunc");
    
    // 将OE文档数据写入客户端应用文档
    ContentEmbed_Document *document = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_Proxy_GetDocument(proxy, &document);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetDocument failed, errCode: %{public}d.", errCode);
        return;
    }
    
    bool isLinking = false;
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_Document_IsLinking(document, &isLinking);
    OH_LOG_INFO(LOG_APP, "ret: %{public}d, isLinking: %{public}d", ret, isLinking);
    
    if (ret == CE_ERR_OK && isLinking) {
        OH_LOG_INFO(LOG_APP, "linking document, No need to save to the sandbox");
        return;
    }
    
    const size_t CHUNK_SIZE = 4096;
    uint8_t *buffer = new (std::nothrow) uint8_t[CHUNK_SIZE + 1];
    if (!buffer) {
        OH_LOG_ERROR(LOG_APP, "Failed to allocate buffer");
        return;
    }
    
    size_t offset = 0;
    size_t actualRead = 0;
    do {
        // 读取OE文档内容
        ret = OH_ContentEmbed_Document_Read(buffer, CHUNK_SIZE, document, offset, &actualRead);
        if (ret != CE_ERR_OK || actualRead == 0) {
            break;
        }
        
        OH_LOG_INFO(LOG_APP, "Read %{public}zu bytes from offset %{public}zu", actualRead, offset);
        
        offset += actualRead;
    } while (true);
    
    delete[] buffer;
    OH_LOG_INFO(LOG_APP, "Document read completed, total bytes: %{public}zu", offset);
}

void ClientCallBack_OnErrorFunc(ContentEmbed_ExtensionProxy *proxy, ContentEmbed_ErrorCode error)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnErrorFunc, error: %{public}d", error);
}

void ClientCallBack_OnEditingFinishedFunc(ContentEmbed_ExtensionProxy *proxy, bool dataModified)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnEditingFinishedFunc, dataModified: %{public}d", dataModified);
    
    // 建议此时销毁OE文档和客户端OE对象，释放资源。
    ContentEmbed_Document *document = nullptr;
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_Proxy_GetDocument(proxy, &document);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetDocument failed, errCode: %{public}d.", errCode);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Destroying document and proxy");
    // 销毁OE文档
    OH_ContentEmbed_DestroyDocument(document);
    // 销毁客户端OE对象
    OH_ContentEmbed_DestroyExtensionProxy(proxy);
    currentProxy = nullptr;
}

void ClientCallBack_OnExtensionStoppedFunc(ContentEmbed_ExtensionProxy *proxy)
{
    OH_LOG_INFO(LOG_APP, "Enter ClientCallBack_OnExtensionStoppedFunc");
}

void QueryAllFormat(const std::string &locale)
{
    OH_LOG_INFO(LOG_APP, "QueryAllFormat with locale: %{public}s", locale.c_str());
    
    ContentEmbed_Info* contentEmbedInfo = nullptr;
    // 创建ContentEmbedInfo
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateContentEmbedInfo(&contentEmbedInfo);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateContentEmbedInfo failed, errCode: %{public}d.", errCode);
        return;
    }
    
    // 获取locale语言的ContentEmbedInfo信息
    errCode = OH_ContentEmbed_GetContentEmbedInfo(locale.c_str(), contentEmbedInfo);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetContentEmbedInfo failed, errCode: %{public}d.", errCode);
        // 查询失败销毁ContentEmbedInfo对象
        OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
        return;
    }
    
    uint32_t count = 0;
    // 获取ContentEmbedInfo对象Format对象数量
    errCode = OH_ContentEmbed_GetFormatCountFromInfo(contentEmbedInfo, &count);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetFormatCountFromInfo failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Total formats: %{public}u", count);
    
    for (uint32_t i = 0; i < count; i++) {
        ContentEmbed_Format* ceFormat = nullptr;
        // 从ContentEmbedInfo对象获取索引为i的ContentEmbed_Format信息
        errCode = OH_ContentEmbed_GetFormatFromInfo(contentEmbedInfo, i, &ceFormat);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetFormatFromInfo failed at index %{public}u, errCode: %{public}d.", i, errCode);
            continue;
        }
        
        char oeid[MAX_OEID_LENGTH];
        // 获取OEID
        errCode = OH_ContentEmbed_GetOEidFromFormat(ceFormat, oeid);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetOEidFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        char name[MAX_NAME_LENGTH];
        char description[MAX_DESCRIPTION_LENGTH];
        // 获取名称和描述
        errCode = OH_ContentEmbed_GetNameAndDescriptionFromFormat(ceFormat, name, description);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetNameAndDescriptionFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        OH_LOG_INFO(LOG_APP, "Format %{public}u: OEID=%{public}s, Name=%{public}s, Description=%{public}s", 
                    i, oeid, name, description);
        
        OH_PixelmapNative* pixelMap = nullptr;
        // 获取图标
        errCode = OH_ContentEmbed_GetIconFromFormat(ceFormat, &pixelMap);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_GetIconFromFormat failed, errCode: %{public}d.", errCode);
            continue;
        }
        
        unsigned int extCount = 0;
        // 获取文件后缀
        char **fileNameExtensions = OH_ContentEmbed_GetFileNameExtensionsFromFormat(ceFormat, &extCount);
        if (fileNameExtensions != nullptr) {
            OH_LOG_INFO(LOG_APP, "File extensions count: %{public}u", extCount);
        }
    }
    
    // 销毁ContentEmbedInfo对象
    OH_ContentEmbed_DestroyContentEmbedInfo(contentEmbedInfo);
    OH_LOG_INFO(LOG_APP, "QueryAllFormat completed");
}

void CreateDocumentByOEid(const std::string &oeid)
{
    OH_LOG_INFO(LOG_APP, "CreateDocumentByOEid: %{public}s", oeid.c_str());
    
    ContentEmbed_Document* ceDocument = nullptr;
    // 基于OEID创建OE文件
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateDocumentByOEid(oeid.c_str(), &ceDocument);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateDocumentByOEid failed, errCode: %{public}d.", errCode);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Document created successfully");
}

void CreateDocumentByFile(const std::string &filePath, bool isLinking)
{
    OH_LOG_INFO(LOG_APP, "CreateDocumentByFile: %{public}s, isLinking: %{public}d", filePath.c_str(), isLinking);
    
    // 基于文件创建OE文档
    ContentEmbed_Document *ceDocument = nullptr;
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_CreateDocumentByFile(filePath.c_str(), filePath.size(), isLinking, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateDocumentByFile failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Document created successfully from file");
}

void LoadDocumentFromFile(const std::string &oeFormatFilePath)
{
    OH_LOG_INFO(LOG_APP, "LoadDocumentFromFile: %{public}s", oeFormatFilePath.c_str());
    
    ContentEmbed_Document *ceDocument = nullptr;
    // 基于OE格式文件
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_LoadDocumentFromFile(oeFormatFilePath.c_str(), oeFormatFilePath.size(), &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_LoadDocumentFromFile failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Document loaded successfully from OE format file");
}

void CreateProxy(void* contextPtr, ContentEmbed_Document *oeDocument)
{
    OH_LOG_INFO(LOG_APP, "CreateProxy with context and document");
    
    ContentEmbed_ExtensionProxy* proxy;
    // 创建客户端OE对象
    ContentEmbed_ErrorCode errCode = OH_ContentEmbed_CreateExtensionProxy(oeDocument, &proxy, contextPtr);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_CreateExtensionProxy failed, errCode: %{public}d.", errCode);
        return;
    }
    
    currentProxy = proxy;
    
    // 注册OE文档更新回调
    errCode = OH_ContentEmbed_Proxy_RegisterOnUpdateFunc(proxy, ClientCallBack_OnUpdateFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnUpdateFunc failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyExtensionProxy(proxy);
        currentProxy = nullptr;
        return;
    }
    
    // 注册OE文档发生错误回调
    errCode = OH_ContentEmbed_Proxy_RegisterOnErrorFunc(proxy, ClientCallBack_OnErrorFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnErrorFunc failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyExtensionProxy(proxy);
        currentProxy = nullptr;
        return;
    }
    
    // 注册OE文档编辑结束回调
    errCode = OH_ContentEmbed_Proxy_RegisterOnEditingFinishedFunc(proxy, ClientCallBack_OnEditingFinishedFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnEditingFinishedFunc failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyExtensionProxy(proxy);
        currentProxy = nullptr;
        return;
    }
    
    // 注册Extension实例关闭回调
    errCode = OH_ContentEmbed_Proxy_RegisterOnExtensionStoppedFunc(proxy, ClientCallBack_OnExtensionStoppedFunc);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_RegisterOnExtensionStoppedFunc failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_DestroyExtensionProxy(proxy);
        currentProxy = nullptr;
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Proxy created and all callbacks registered successfully");
}

void HandleProxy(ContentEmbed_ExtensionProxy* proxy)
{
    OH_LOG_INFO(LOG_APP, "HandleProxy - start interacting with OE Extension");
    
    ContentEmbed_ErrorCode errCode = CE_ERR_OK;
    
    // 启动OE Extension组件
    errCode = OH_ContentEmbed_Proxy_StartWork(proxy);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_StartWork failed, errCode: %{public}d.", errCode);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "OE Extension started");
    
    uint32_t bitmask = 0;
    // 查询OE Extension组件能力
    errCode = OH_ContentEmbed_Proxy_GetCapability(proxy, &bitmask);
    if (errCode != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetCapability failed, errCode: %{public}d.", errCode);
        OH_ContentEmbed_Proxy_StopWork(proxy);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Extension capabilities: %{public}u", bitmask);
    
    if ((bitmask & CE_CAPABILITY_SUPPORT_DO_EDIT) != 0) {
        OH_LOG_INFO(LOG_APP, "Extension supports editing, initiating edit");
        // 服务端支持编辑能力时，通知OE服务端编辑OE文档
        errCode = OH_ContentEmbed_Proxy_DoEdit(proxy);
        if (errCode != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_DoEdit failed, errCode: %{public}d.", errCode);
            OH_ContentEmbed_Proxy_StopWork(proxy);
            return;
        }
    } else {
        OH_LOG_INFO(LOG_APP, "Extension does not support editing");
    }
    
    // 主动查询OE文档的编辑状态
    bool isEditing = false;
    bool isModified = false;
    // 查询被嵌入文档编辑状态
    errCode = OH_ContentEmbed_Proxy_GetEditStatus(proxy, &isEditing, &isModified);
    if (errCode == CE_ERR_OK) {
        OH_LOG_INFO(LOG_APP, "Edit status: isEditing=%{public}d, isModified=%{public}d", isEditing, isModified);
    }
    
    if ((bitmask & CE_CAPABILITY_SUPPORT_SNAPSHOT) != 0) {
        OH_LOG_INFO(LOG_APP, "Extension supports snapshot, getting snapshot");
        // 服务端支持获取OE快照能力时，从OE服务端获取OE文档快照
        OH_PixelmapNative* pixelMap;
        // 获取OE文档快照
        errCode = OH_ContentEmbed_Proxy_GetSnapshot(proxy, &pixelMap);
        if (errCode == CE_ERR_OK) {
            OH_LOG_INFO(LOG_APP, "Snapshot obtained successfully");
        } else {
            OH_LOG_ERROR(LOG_APP, "OH_ContentEmbed_Proxy_GetSnapshot failed, errCode: %{public}d.", errCode);
        }
    }
    
    OH_LOG_INFO(LOG_APP, "HandleProxy completed");
}