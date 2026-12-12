/**
 * 示例：使用AR Engine数据进行三维场景重建
 * 功能：使用AR Engine提供的相机内参和位姿进行实时三维重建
 * 输出：PLY点云文件或MP4运镜视频文件
 *
 * 注意：本示例为 API 用法参考片段，需集成到 NAPI 工程中（add_library SHARED +
 * 链接 libspatial_recon_ndk.z.so / libarengine_ndk.z.so / libace_napi.z.so）
 * 才能编译运行。完整可编译工程见同级 SpatialReconPipeline/ 目录。
 */

#include <chrono>
#include <cstring>
#include <hilog/log.h>
#include <thread>
#include "ar/ar_engine_core.h"
#include "spatial/spatial_recon_interface.h"

#ifndef LOG_DOMAIN
#define LOG_DOMAIN 0x3200
#endif
#ifndef LOGI
#define LOGI(...) ((void)OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, "[SpatialReconAR]", __VA_ARGS__))
#endif
#ifndef LOGE
#define LOGE(...) ((void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "[SpatialReconAR]", __VA_ARGS__))
#endif

static HMS_SpatialReconStatus g_lastStatus = SPATIAL_RECON_STATUS_FAILED;

static void OnReconFinished(HMS_SpatialReconStatus status)
{
    g_lastStatus = status;
    LOGI("Reconstruction callback triggered, status=%d", status);
}

/**
 * 初始化 AR Engine Session（预览尺寸必须 1080x1440）
 */
static AREngine_ARSession *InitAREngine()
{
    LOGI("Initializing AR Engine...");
    AREngine_ARSession *arSession = nullptr;
    AREngine_ARFrame *arFrame = nullptr;

    if (HMS_AREngine_ARSession_Create(nullptr, nullptr, &arSession) != ARENGINE_SUCCESS) {
        LOGE("HMS_AREngine_ARSession_Create failed");
        return nullptr;
    }

    AREngine_ARConfig *arConfig = nullptr;
    if (HMS_AREngine_ARConfig_Create(arSession, &arConfig) != ARENGINE_SUCCESS) {
        LOGE("HMS_AREngine_ARConfig_Create failed");
        return arSession;
    }
    HMS_AREngine_ARConfig_SetPreviewSize(arSession, arConfig, 1080, 1440);
    HMS_AREngine_ARConfig_SetUpdateMode(arSession, arConfig, ARENGINE_UPDATE_MODE_LATEST);
    HMS_AREngine_ARConfig_SetFocusMode(arSession, arConfig, ARENGINE_FOCUS_MODE_AUTO);
    HMS_AREngine_ARSession_Configure(arSession, arConfig);
    HMS_AREngine_ARConfig_Destroy(arConfig);

    HMS_AREngine_ARFrame_Create(arSession, &arFrame);
    LOGI("AR Engine initialized");
    return arSession;
}

/**
 * 完整的 AR Engine 三维重建流水线
 */
HMS_SpatialReconStatus FullARFramePipeline(HMS_SpatialRecon_Session *session,
                                           const char *modelFile,
                                           int frameCount)
{
    if (session == nullptr || modelFile == nullptr) {
        return SPATIAL_RECON_STATUS_INVALID_FRAME_DATA;
    }

    AREngine_ARSession *arSession = InitAREngine();
    AREngine_ARFrame *arFrame = nullptr;
    if (arSession != nullptr) {
        HMS_AREngine_ARFrame_Create(arSession, &arFrame);
    }

    int pushed = 0;
    for (int i = 0; i < frameCount && arSession != nullptr && arFrame != nullptr; i++) {
        AREngine_ARStatus arRet = HMS_AREngine_ARSession_Update(arSession, arFrame);
        if (arRet != ARENGINE_SUCCESS) {
            LOGE("HMS_AREngine_ARSession_Update failed: %d", arRet);
            break;
        }
        HMS_SpatialReconStatus ret = HMS_SpatialRecon_PushARFrame(session, arSession, arFrame);
        if (ret == SPATIAL_RECON_STATUS_SUCCESS) {
            pushed++;
        } else {
            LOGE("PushARFrame failed at %d: %d", i, ret);
        }
    }
    LOGI("Pushed %d/%d AR frames", pushed, frameCount);

    HMS_SpatialRecon_ModelWriteInfo writeInfo;
    memset(&writeInfo, 0, sizeof(HMS_SpatialRecon_ModelWriteInfo));
    writeInfo.modelFile = modelFile;
    writeInfo.modelFormat = SPATIAL_RECON_OUTPUT_FORMAT_MP4;

    HMS_SpatialReconStatus ret = HMS_SpatialRecon_StartSession(session, &writeInfo, OnReconFinished);
    LOGI("StartSession: %d", ret);

    if (ret == SPATIAL_RECON_STATUS_SUCCESS) {
        // SetRunningMode 必须传 session 指针（两个参数）
        HMS_SpatialRecon_SetRunningMode(session, SPATIAL_RECON_RUNNING_FOREGROUND_MODE);
    }

    float progress = 0.0f;
    HMS_SpatialReconStage stage = SPATIAL_RECON_STAGE_UNKNOWN;
    for (int i = 0; i < 10; i++) {
        std::this_thread::sleep_for(std::chrono::milliseconds(100));
        HMS_SpatialRecon_GetProgress(session, &progress, &stage);
        LOGI("Progress: %.2f%%, stage=%d", progress * 100, stage);
        if (stage == SPATIAL_RECON_STAGE_FINISHED) {
            break;
        }
    }

    HMS_SpatialRecon_DestroySession(session);
    return ret;
}
