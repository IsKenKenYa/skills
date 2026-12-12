/**
 * @file example_get_pose.cpp
 * @brief AR Engine获取设备位姿示例代码
 * 
 * 本示例演示如何使用AR Engine C API获取设备相机位姿信息。
 * 包括创建AR会话、更新帧数据、获取相机位姿、提取位姿分量等完整流程。
 */

#include "ar/ar_engine_core.h"
#include <stdio.h>
#include <stdlib.h>

/**
 * @brief 检查设备是否支持AR Engine运动跟踪特性
 * @return true 设备支持
 * @return false 设备不支持
 */
bool checkDeviceSupport() {
    // 检查设备是否支持ARENGINE_FEATURE_TYPE_SLAM（运动跟踪）特性
    auto ret = HMS_AREngine_CheckSupported(ARENGINE_FEATURE_TYPE_SLAM);
    if (ret == ARENGINE_ERROR_DEVICE_NOT_SUPPORTED) {
        printf("Device does not support AR Engine SLAM feature.\n");
        return false;
    }
    printf("Device supports AR Engine SLAM feature.\n");
    return true;
}

/**
 * @brief 创建并配置AR会话
 * @param arSession AR会话对象指针
 * @return AREngine_ARStatus 操作结果状态码
 */
AREngine_ARStatus createARSession(AREngine_ARSession** arSession) {
    // 创建AR会话
    AREngine_ARStatus status = HMS_AREngine_ARSession_Create(nullptr, nullptr, arSession);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create AR session, error code: %d\n", status);
        return status;
    }
    printf("AR session created successfully.\n");
    
    // 创建配置对象（可选）
    AREngine_ARConfig* arConfig = nullptr;
    status = HMS_AREngine_ARConfig_Create(*arSession, &arConfig);
    if (status == ARENGINE_SUCCESS) {
        // 配置AR会话（可根据需要设置配置项）
        HMS_AREngine_ARSession_Configure(*arSession, arConfig);
        HMS_AREngine_ARConfig_Destroy(arConfig);
        printf("AR session configured.\n");
    }
    
    return ARENGINE_SUCCESS;
}

/**
 * @brief 获取当前帧的相机位姿
 * @param arSession AR会话对象
 * @param poseRaw 位姿数据数组（7个元素）
 * @return AREngine_ARStatus 操作结果状态码
 */
AREngine_ARStatus getCameraPose(AREngine_ARSession* arSession, float* poseRaw) {
    // 1. 创建位姿对象
    AREngine_ARPose* cameraPose = nullptr;
    AREngine_ARStatus status = HMS_AREngine_ARPose_Create(arSession, nullptr, 0, &cameraPose);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create pose object, error code: %d\n", status);
        return status;
    }
    
    // 2. 创建AR帧对象
    AREngine_ARFrame* arFrame = nullptr;
    status = HMS_AREngine_ARFrame_Create(arSession, &arFrame);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create frame object, error code: %d\n", status);
        HMS_AREngine_ARPose_Destroy(cameraPose);
        return status;
    }
    
    // 3. 更新AR帧数据（必须在OpenGL渲染线程中调用）
    status = HMS_AREngine_ARSession_Update(arSession, arFrame);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to update AR frame, error code: %d\n", status);
        HMS_AREngine_ARFrame_Destroy(arFrame);
        HMS_AREngine_ARPose_Destroy(cameraPose);
        return status;
    }
    
    // 4. 获取相机对象
    AREngine_ARCamera* arCamera = nullptr;
    status = HMS_AREngine_ARFrame_AcquireCamera(arSession, arFrame, &arCamera);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to acquire camera, error code: %d\n", status);
        HMS_AREngine_ARFrame_Destroy(arFrame);
        HMS_AREngine_ARPose_Destroy(cameraPose);
        return status;
    }
    
    // 5. 获取相机位姿
    status = HMS_AREngine_ARCamera_GetPose(arSession, arCamera, cameraPose);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to get camera pose, error code: %d\n", status);
        HMS_AREngine_ARCamera_Release(arCamera);
        HMS_AREngine_ARFrame_Destroy(arFrame);
        HMS_AREngine_ARPose_Destroy(cameraPose);
        return status;
    }
    
    // 6. 提取位姿数据
    status = HMS_AREngine_ARPose_GetPoseRaw(arSession, cameraPose, poseRaw, ARENGINE_POSE_RAW_SIZE);
    if (status == ARENGINE_SUCCESS) {
        // poseRaw[0~2]: 平移分量 (x, y, z)
        // poseRaw[3~6]: 旋转分量 (qx, qy, qz, qw)
        // 打印位姿数据
        printf("Camera pose data:\n");
        printf("Translation: x=%.3f, y=%.3f, z=%.3f\n", poseRaw[0], poseRaw[1], poseRaw[2]);
        printf("Rotation (quaternion): qx=%.3f, qy=%.3f, qz=%.3f, qw=%.3f\n", 
               poseRaw[3], poseRaw[4], poseRaw[5], poseRaw[6]);
    }
    
    // 7. 释放对象
    HMS_AREngine_ARCamera_Release(arCamera);
    HMS_AREngine_ARFrame_Destroy(arFrame);
    HMS_AREngine_ARPose_Destroy(cameraPose);
    
    return status;
}

/**
 * @brief 处理错误
 * @param status 错误状态码
 * @param arSession AR会话对象
 */
void handleError(AREngine_ARStatus status, AREngine_ARSession* arSession) {
    switch (status) {
        case ARENGINE_ERROR_SESSION_PAUSED:
            printf("Error: Session paused. Resuming...\n");
            HMS_AREngine_ARSession_Resume(arSession);
            break;
        case ARENGINE_ERROR_NOT_TRACKING:
            printf("Error: Not tracking. Check session state.\n");
            break;
        case ARENGINE_ERROR_CAMERA_NOT_AVAILABLE:
            printf("Error: Camera not available. Check permissions.\n");
            break;
        case ARENGINE_ERROR_DEVICE_NOT_SUPPORTED:
            printf("Error: Device not supported.\n");
            break;
        case ARENGINE_ERROR_MISSING_GL_CONTEXT:
            printf("Error: Missing GL context. Call in OpenGL thread.\n");
            break;
        case ARENGINE_ERROR_RESOURCE_EXHAUSTED:
            printf("Error: Resource exhausted. Check memory.\n");
            break;
        default:
            printf("Error: Unknown error code %d\n", status);
            break;
    }
}

/**
 * @brief 主函数 - 完整的获取设备位姿流程示例
 */
int main() {
    printf("=== AR Engine Get Camera Pose Example ===\n\n");
    
    // 1. 检查设备支持
    if (!checkDeviceSupport()) {
        return -1;
    }
    
    // 2. 创建AR会话
    AREngine_ARSession* arSession = nullptr;
    AREngine_ARStatus status = createARSession(&arSession);
    if (status != ARENGINE_SUCCESS) {
        return -1;
    }
    
    // 3. 获取相机位姿（模拟多次获取）
    for (int i = 0; i < 5; i++) {
        printf("\n--- Frame %d ---\n", i + 1);
        float poseRaw[7] = { 0.0f };
        status = getCameraPose(arSession, poseRaw);
        if (status != ARENGINE_SUCCESS) {
            handleError(status, arSession);
        }
    }
    
    // 4. 销毁AR会话
    HMS_AREngine_ARSession_Destroy(arSession);
    printf("\nAR session destroyed.\n");
    
    printf("\n=== Example completed ===\n");
    return 0;
}