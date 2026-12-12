#include <cstdint>
#include <fstream>
#include <hilog/log.h>
#include <AbilityKit/ability_base/want.h>
#include <AbilityKit/ability_runtime/application_context.h>
#include <ContentEmbedKit/content_embed/content_embed_document.h>
#include <ContentEmbedKit/content_embed/content_embed_extension.h>
#include <filemanagement/file_uri/oh_file_uri.h>
#include <multimedia/image_framework/image/image_source_native.h>

#define MAX_PATH_LENGTH 256

// 全局变量
static ContentEmbed_ExtensionInstanceHandle g_instance = nullptr;

// 注册Extension回调函数：当OE服务端应用的OE Extension被系统启动以响应OE客户端请求时，首先执行该函数，需在此注册OE Extension回调以响应客户端请求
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
    
    // 获取OE Extension实例
    ret = OH_ContentEmbed_Extension_GetExtensionInstance(instance, &ceExtensionInstance);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetExtensionInstance failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 给全局变量赋值
    g_instance = ceExtensionInstance;
    
    // 注册OE Extension创建函数回调
    ret = OH_ContentEmbed_Extension_RegisterOnCreateFunc(ceExtensionInstance, NativeOnCreate);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnCreateFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 注册OE Extension销毁函数回调
    ret = OH_ContentEmbed_Extension_RegisterOnDestroyFunc(ceExtensionInstance, NativeOnDestroy);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnDestroyFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 注册服务端OE对象绑定回调
    ret = OH_ContentEmbed_Extension_RegisterOnObjectAttachFunc(ceExtensionInstance, RegisterOnObjectAttachFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnObjectAttachFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 注册服务端OE对象解绑回调
    ret = OH_ContentEmbed_Extension_RegisterOnObjectDetachFunc(ceExtensionInstance, RegisterOnObjectDetachFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnObjectDetachFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "OE Extension created successfully");
}

// 实现创建和销毁生命周期回调函数
static void NativeOnCreate(ContentEmbed_ExtensionInstanceHandle instance, AbilityBase_Want *want)
{
    OH_LOG_INFO(LOG_APP, "enter NativeOnCreate");
}

static void NativeOnDestroy(ContentEmbed_ExtensionInstanceHandle instance)
{
    OH_LOG_INFO(LOG_APP, "enter NativeOnDestroy");
    g_instance = nullptr;
}

// 实现服务端OE对象绑定和解绑的回调函数：当OE客户端将客户端OE对象与服务端OE对象绑定时触发RegisterOnObjectAttachFunc，在此回调中OE服务端需调用服务端OE对象的注册函数以响应OE客户端的请求
static void RegisterOnObjectAttachFunc(
    ContentEmbed_ExtensionInstanceHandle instance, 
    ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    
    // 当OE文档是通过文件创建的时候执行该回调函数
    ret = OH_ContentEmbed_Extension_RegisterOnWriteToDataStreamFunc(object, NativeOnWriteToDataStream);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnWriteToDataStreamFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 获取当前OE Extension的能力
    ret = OH_ContentEmbed_Extension_RegisterOnGetCapabilityFunc(object, NativeOnGetCapability);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetCapabilityFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // OE文档触发编辑操作
    ret = OH_ContentEmbed_Extension_RegisterOnDoEditFunc(object, NativeOnDoEdit);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnDoEditFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // OE文档请求获取快照
    ret = OH_ContentEmbed_Extension_RegisterOnGetSnapshotFunc(object, NativeOnGetSnapshot);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetSnapshotFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    // OE文档查询当前编辑状态
    ret = OH_ContentEmbed_Extension_RegisterOnGetEditStatusFunc(object, NativeOnGetEditStatusFunc);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "RegisterOnGetEditStatusFunc failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Object attach callbacks registered successfully");
}

// 当OE客户端调用OH_ContentEmbed_Proxy_StopWork解除绑定时触发该回调，在该回调后服务端OE对象将失效
static void RegisterOnObjectDetachFunc(
    ContentEmbed_ExtensionInstanceHandle instance, 
    ContentEmbed_ObjectHandle object)
{
    OH_LOG_INFO(LOG_APP, "enter RegisterOnObjectDetachFunc");
}

// 实现获取OE文档快照：当OE客户端通过新建对象类型或已存在文件来嵌入OE对象时触发NativeOnGetSnapshot回调，在该回调中OE服务端需调用OH_ContentEmbed_Extension_SetSnapshot设置OE文档快照
static void NativeOnGetSnapshot(ContentEmbed_ObjectHandle object)
{
    // 当前OE文档快照路径
    std::string path = "/data/storage/el2/base/haps/entry/temp/snapshot_demo.png";
    
    // 判断当前是否有UI生成的缩略图
    FILE *srcFile = fopen(path.c_str(), "rb");
    if (!srcFile) {
        OH_LOG_ERROR(LOG_APP, "Snapshot file open failed");
        return;
    }
    
    int fd = fileno(srcFile);
    
    // 创建ImageSource实例
    OH_ImageSourceNative *source = nullptr;
    Image_ErrorCode errCode = OH_ImageSourceNative_CreateFromFd(fd, &source);
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "ImageSourceNative_CreateFromFd failed, errCode: %{public}d.", errCode);
        fclose(srcFile);
        return;
    }
    
    // 通过图片解码参数创建PixelMap对象
    OH_DecodingOptions *ops = nullptr;
    OH_DecodingOptions_Create(&ops);
    // 设置为AUTO会根据图片资源格式解码，如果图片资源为HDR资源则会解码为HDR的pixelmap
    OH_DecodingOptions_SetDesiredDynamicRange(ops, IMAGE_DYNAMIC_RANGE_AUTO);
    
    OH_PixelmapNative *resPixMap = nullptr;
    // ops参数支持传入nullptr，当不需要设置解码参数时，不用创建
    errCode = OH_ImageSourceNative_CreatePixelmap(source, ops, &resPixMap);
    OH_DecodingOptions_Release(ops);
    
    if (errCode != IMAGE_SUCCESS) {
        OH_LOG_ERROR(LOG_APP, "CreatePixelmap failed, errCode: %{public}d.", errCode);
        OH_ImageSourceNative_Release(source);
        fclose(srcFile);
        return;
    }
    
    // 设置快照
    ContentEmbed_ErrorCode ret = OH_ContentEmbed_Extension_SetSnapshot(object, resPixMap);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "SetSnapshot failed, errCode: %{public}d.", ret);
    }
    
    // 释放ImageSource实例
    OH_ImageSourceNative_Release(source);
    fclose(srcFile);
    
    OH_LOG_INFO(LOG_APP, "Snapshot set successfully");
}

// 实现编辑OE文档：当OE客户端通知OE服务端编辑OE文档时触发NativeOnDoEdit回调，在该回调中OE服务端需调用OH_ContentEmbed_Extension_ContextStartSelfUIAbility启动UIAbility编辑文档
static void NativeOnDoEdit(ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    ContentEmbed_Document* ceDocument = nullptr;
    
    // 获取当前OE文档
    ret = OH_ContentEmbed_Extension_GetContentEmbedDocument(object, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedDocument failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 获取当前上下文实例
    ContentEmbed_ExtensionContextHandle context;
    ret = OH_ContentEmbed_Extension_GetContentEmbedContext(g_instance, &context);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedContext failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 需要启动的UIAbility的信息
    char* bundleName = "com.example.oeserverdemo";
    char* moduleName = "entry";
    char* abilityName = "EntryAbility";
    
    // 创建Want对象
    AbilityBase_Element element = {
        .bundleName = bundleName,
        .moduleName = moduleName,
        .abilityName = abilityName,
    };
    AbilityBase_Want* want = OH_AbilityBase_CreateWant(element);
    
    // 获取OE文档的RootStorage
    ContentEmbed_Storage *rootStorage = nullptr;
    ret = OH_ContentEmbed_Document_GetRootStorage(ceDocument, &rootStorage);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetRootStorage failed, errCode: %{public}d.", ret);
        OH_AbilityBase_DestroyWant(want);
        return;
    }
    
    // 判断document中是否有指定stream
    ContentEmbed_Stream *childStream;
    char* fileType = "aaa";
    ret = OH_ContentEmbed_Storage_GetStream(rootStorage, fileType, &childStream);
    
    if (ret == CE_ERR_OK) {
        size_t bufferSize;
        // 获取OE文档流的大小
        ret = OH_ContentEmbed_Stream_GetSize(childStream, &bufferSize);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_GetSize failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        // Read之前需要将流位置重置
        ret = OH_ContentEmbed_Stream_Seek(childStream, 0);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_Seek failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        unsigned char *buffer;
        size_t num = 0;
        // 读取流数据
        ret = OH_ContentEmbed_Stream_Read(childStream, &buffer, bufferSize, &num);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "Stream_Read failed, errCode: %{public}d.", ret);
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        std::string tempPath = "/data/storage/el2/base/cache/temp_demo.aaa";
        // 创建输出文件流对象，并以二进制模式打开文件
        std::ofstream outputFile(tempPath, std::ios::out | std::ios::binary);
        // 检查文件是否成功打开
        if (outputFile.is_open()) {
            // 将缓冲区内容写入文件
            outputFile.write(reinterpret_cast<const char*>(buffer), bufferSize);
            // 关闭文件（析构函数会自动调用，但显式关闭是好习惯）
            outputFile.close();
            OH_LOG_INFO(LOG_APP, "Data write successful");
        } else {
            OH_LOG_ERROR(LOG_APP, "Cannot open temp file");
            OH_AbilityBase_DestroyWant(want);
            return;
        }
        
        char* tempFileUri;
        OH_FileUri_GetUriFromPath(tempPath.c_str(), tempPath.size(), &tempFileUri);
        // 设置文件路径
        OH_AbilityBase_SetWantUri(want, tempFileUri);
    }
    
    // 启动UIAbility对文档进行编辑操作
    ret = OH_ContentEmbed_Extension_ContextStartSelfUIAbility(context, want);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "ContextStartSelfUIAbility failed, errCode: %{public}d.", ret);
        OH_AbilityBase_DestroyWant(want);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "UIAbility started successfully");
    OH_AbilityBase_DestroyWant(want);
}

// 实现获取OE Extension能力：当OE客户端获取OE服务端具备的能力时触发NativeOnGetCapability回调，在该回调中OE服务端通过给bitmask属性赋值通知OE客户端自身具备的能力
static void NativeOnGetCapability(ContentEmbed_ObjectHandle object, uint32_t *bitmask)
{
    if (!bitmask) {
        OH_LOG_ERROR(LOG_APP, "bitmask is null");
        return;
    }
    
    *bitmask = CE_CAPABILITY_SUPPORT_SNAPSHOT | CE_CAPABILITY_SUPPORT_DO_EDIT;
    
    OH_LOG_INFO(LOG_APP, "Capability: %{public}d", *bitmask);
}

// 实现查询OE文档编辑状态：当OE客户端获取OE文档编辑状态时触发NativeOnGetEditStatusFunc回调，在该回调中OE服务端通知OE客户端文档编辑状态
static void NativeOnGetEditStatusFunc(
    ContentEmbed_ObjectHandle object, 
    bool *isEditing, 
    bool *isModified)
{
    if (!isEditing || !isModified) {
        OH_LOG_ERROR(LOG_APP, "param is null");
        return;
    }
    
    // 若文档未处于编辑态
    *isEditing = false;
    *isModified = false;
    
    OH_LOG_INFO(LOG_APP, "isEditing: %{public}d, isModified: %{public}d", *isEditing, *isModified);
}

// 实现OE文档写流操作：当OE客户端通过已存在文件来嵌入OE对象且OE Extension被启动后触发NativeOnWriteToDataStream回调，在该回调中OE服务端需往OE文档中写入数据
static void NativeOnWriteToDataStream(ContentEmbed_ObjectHandle object)
{
    ContentEmbed_ErrorCode ret = CE_ERR_OK;
    ContentEmbed_Document* ceDocument = nullptr;
    
    // 获取OE文档
    ret = OH_ContentEmbed_Extension_GetContentEmbedDocument(object, &ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetContentEmbedDocument failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 获取Root Storage
    ContentEmbed_Storage *rootStorage = nullptr;
    ret = OH_ContentEmbed_Document_GetRootStorage(ceDocument, &rootStorage);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetRootStorage failed, errCode: %{public}d.", ret);
        return;
    }
    
    ContentEmbed_Stream *destStream;
    char* fileType = "aaa";
    // 获取名字为aaa的流
    ret = OH_ContentEmbed_Storage_GetStream(rootStorage, fileType, &destStream);
    if (ret != CE_ERR_OK) {
        // 获取失败创建名字为aaa的流
        ret = OH_ContentEmbed_Storage_CreateStream(rootStorage, fileType, &destStream);
        if (ret != CE_ERR_OK) {
            OH_LOG_ERROR(LOG_APP, "CreateStream failed, errCode: %{public}d.", ret);
            return;
        }
    }
    
    // 获取本地文件路径
    char nativeFilePath[MAX_PATH_LENGTH];
    ret = OH_ContentEmbed_Document_GetNativeFilePath(ceDocument, nativeFilePath);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "GetNativeFilePath failed, errCode: %{public}d.", ret);
        return;
    }
    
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
    
    size_t num = 0;
    // 往OE文档写数据
    ret = OH_ContentEmbed_Stream_Write(destStream, buffer.data(), oriFileSize, &num);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "Stream_Write failed, errCode: %{public}d.", ret);
        return;
    }
    
    // 刷新OE文档
    ret = OH_ContentEmbed_Document_Flush(ceDocument);
    if (ret != CE_ERR_OK) {
        OH_LOG_ERROR(LOG_APP, "Document_Flush failed, errCode: %{public}d.", ret);
        return;
    }
    
    OH_LOG_INFO(LOG_APP, "Write to data stream successfully");
}