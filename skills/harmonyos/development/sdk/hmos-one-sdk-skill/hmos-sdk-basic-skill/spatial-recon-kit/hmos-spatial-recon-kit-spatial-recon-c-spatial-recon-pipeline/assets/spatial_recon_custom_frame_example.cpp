/**
 * 示例：使用自定义数据帧进行三维场景重建
 * 功能：使用自定义的相机内参和位姿数据进行三维重建
 * 输出：PLY点云文件或MP4运镜视频文件
 *
 * 注意：本示例为 API 用法参考片段，需集成到 NAPI 工程中（add_library SHARED +
 * 链接 libspatial_recon_ndk.z.so / libace_napi.z.so）才能编译运行。
 * 完整可编译工程见同级 SpatialReconPipeline/ 目录。
 *
 * 关键：HMS_SpatialRecon_DataFrame 的位姿字段为 position[3] + rotation[4]（四元数），
 *       不是 4x4 矩阵 pose[16]。
 */

#include <chrono>
#include <cstring>
#include <hilog/log.h>
#include <thread>
#include "spatial/spatial_recon_interface.h"

#ifndef LOG_DOMAIN
#define LOG_DOMAIN 0x3201
#endif
#ifndef LOGI
#define LOGI(...) ((void)OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, "[SpatialReconCustom]", __VA_ARGS__))
#endif
#ifndef LOGE
#define LOGE(...) ((void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "[SpatialReconCustom]", __VA_ARGS__))
#endif

static HMS_SpatialReconStatus g_lastStatus = SPATIAL_RECON_STATUS_FAILED;

static void OnReconFinished(HMS_SpatialReconStatus status)
{
    g_lastStatus = status;
    LOGI("Reconstruction callback triggered, status=%d", status);
}

/**
 * 组装并推送一帧自定义数据（图像必须 1080x1440 RGB）
 */
HMS_SpatialReconStatus PushCustomFrame(HMS_SpatialRecon_Session *session,
                                       const uint8_t *rgbData,
                                       int frameIndex)
{
    if (session == nullptr || rgbData == nullptr) {
        return SPATIAL_RECON_STATUS_INVALID_FRAME_DATA;
    }

    HMS_SpatialRecon_DataFrame frame;
    memset(&frame, 0, sizeof(HMS_SpatialRecon_DataFrame));

    // 相机内参
    frame.focalX = 1000.0f;
    frame.focalY = 1000.0f;
    frame.principalX = 540.0f;   // imageWidth / 2
    frame.principalY = 720.0f;   // imageHeight / 2

    // 畸变系数（8 个，无畸变填 0）
    for (int i = 0; i < 8; i++) {
        frame.distortionCoef[i] = 0.0f;
    }

    // 图像（必须 1080x1440，仅 RGB）
    frame.imageWidth = 1080;
    frame.imageHeight = 1440;
    frame.imageData = const_cast<uint8_t *>(rgbData);
    frame.format = SPATIAL_RECON_IMAGEDATA_FORMAT_RGB;

    // 位姿：position[3] + rotation[4]（四元数 x,y,z,w），不是 pose[16]
    frame.position[0] = 0.0f;
    frame.position[1] = 0.0f;
    frame.position[2] = static_cast<float>(frameIndex) * 0.1f;  // 模拟前移
    frame.rotation[0] = 0.0f;
    frame.rotation[1] = 0.0f;
    frame.rotation[2] = 0.0f;
    frame.rotation[3] = 1.0f;  // 单位四元数

    frame.timestamp = static_cast<int64_t>(frameIndex) * 33000000LL;

    return HMS_SpatialRecon_PushFrame(session, &frame);
}

/**
 * 完整的自定义数据帧重建流水线
 */
HMS_SpatialReconStatus FullCustomFramePipeline(const char *workPath,
                                               const char *modelFile,
                                               int frameCount)
{
    // 1. 查询设备支持
    if (HMS_SpatialRecon_IsSupport(SPATIAL_RECON_MODEL_TYPE_GS) != SPATIAL_RECON_STATUS_SUCCESS) {
        LOGE("Device does not support SpatialRecon");
        return SPATIAL_RECON_STATUS_DEVICE_NOT_SUPPORT;
    }

    // 2. 创建 Session（必须传 workPath）
    HMS_SpatialRecon_Session *session = nullptr;
    HMS_SpatialReconStatus ret = HMS_SpatialRecon_CreateSession(
        SPATIAL_RECON_MODEL_TYPE_GS, workPath, &session);
    if (ret != SPATIAL_RECON_STATUS_SUCCESS || session == nullptr) {
        LOGE("CreateSession failed: %d", ret);
        return ret;
    }

    // 3. 逐帧推送（1080x1440x3 = 4665600 字节）
    const int dataSize = 1080 * 1440 * 3;
    uint8_t *rgbData = new uint8_t[dataSize];
    int pushed = 0;
    for (int i = 0; i < frameCount; i++) {
        memset(rgbData, 128 + (i * 7) % 100, dataSize);  // 合成数据
        ret = PushCustomFrame(session, rgbData, i);
        if (ret == SPATIAL_RECON_STATUS_SUCCESS) {
            pushed++;
        } else {
            LOGE("PushFrame %d failed: %d", i, ret);
        }
    }
    delete[] rgbData;
    LOGI("Pushed %d/%d frames", pushed, frameCount);

    // 4. 配置输出（PLY 点云）
    HMS_SpatialRecon_ModelWriteInfo writeInfo;
    memset(&writeInfo, 0, sizeof(HMS_SpatialRecon_ModelWriteInfo));
    writeInfo.modelFile = modelFile;
    writeInfo.modelFormat = SPATIAL_RECON_OUTPUT_FORMAT_PLY;

    // 5. 启动重建（writeInfo 非空则重建完成自动保存）
    ret = HMS_SpatialRecon_StartSession(session, &writeInfo, OnReconFinished);
    LOGI("StartSession: %d", ret);

    if (ret == SPATIAL_RECON_STATUS_SUCCESS) {
        // SetRunningMode 必须传 session 指针（两个参数）
        HMS_SpatialRecon_SetRunningMode(session, SPATIAL_RECON_RUNNING_FOREGROUND_MODE);
    }

    // 6. 轮询进度（回调在异步线程触发，GetProgress 可作降级方案）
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

    // 7. 若 StartSession 传 writeInfo=nullptr，可在此手动保存
    // HMS_SpatialRecon_SaveResultToFile(session, &writeInfo, OnReconFinished);

    // 8. 销毁 Session（释放资源）
    HMS_SpatialRecon_DestroySession(session);
    return ret;
}
