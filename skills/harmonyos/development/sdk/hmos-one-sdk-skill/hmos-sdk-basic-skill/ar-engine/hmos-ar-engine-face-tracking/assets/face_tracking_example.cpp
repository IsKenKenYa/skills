#include <ar_engine_core.h>
#include <stdio.h>
#include <string.h>

class ARFaceTrackingDemo {
private:
    AREngine_ARSession* arSession = nullptr;
    AREngine_ARConfig* arConfig = nullptr;
    AREngine_ARFrame* arFrame = nullptr;
    AREngine_ARPose* facePose = nullptr;
    
public:
// 创建 AR 会话并配置人脸跟踪模式
int initialize() {
    AREngine_ARStatus status;
    
    // 创建 AR 会话
    status = HMS_AREngine_ARSession_Create_Human_Perception(nullptr, nullptr, &arSession);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create AR session: %d\n", status);
        return -1;
    }
    
    // 创建 AR 会话配置器
    status = HMS_AREngine_ARConfig_Create(arSession, &arConfig);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create AR config: %d\n", status);
        HMS_AREngine_ARSession_Destroy(arSession);
        return -1;
    }
    
    // 设置 ARType 为 FACE 开启人脸跟踪模式
    status = HMS_AREngine_ARConfig_SetARType(arSession, arConfig, ARENGINE_TYPE_FACE);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to set AR type: %d\n", status);
    }
    
    // (可选)设置为前置相机
    status = HMS_AREngine_ARConfig_SetCameraLensFacing(arSession, arConfig, ARENGINE_CAMERA_FACING_FRONT);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to set camera facing: %d\n", status);
    }
    
    // (可选)设置为多人脸模式（最多3个）
    status = HMS_AREngine_ARConfig_SetMultiFaceMode(arSession, arConfig, ARENGINE_MULTIFACE_ENABLE);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to set multi-face mode: %d\n", status);
    }
    
    // 配置器设置给 AR 会话
    status = HMS_AREngine_ARSession_Configure(arSession, arConfig);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to configure AR session: %d\n", status);
    }
    
    // 创建帧对象
    status = HMS_AREngine_ARFrame_Create(arSession, &arFrame);
    if (status != ARENGINE_SUCCESS) {
        printf("Failed to create AR frame: %d\n", status);
        return -1;
    }
    
    // 创建位姿对象
    status = HMS_AREngine_ARPose_Create(arSession, nullptr, 0, &facePose);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to create pose: %d\n", status);
            return -1;
        }
        
        printf("AR Face Tracking initialized successfully\n");
        return 0;
    }
    
// 帧更新并获取人脸信息
void processFrame() {
    // 更新 AR Engine 每帧计算结果（30fps）
    AREngine_ARStatus status = HMS_AREngine_ARSession_Update(arSession, arFrame);
    if (status != ARENGINE_SUCCESS) {
        if (status == ARENGINE_ERROR_NOT_TRACKING) {
            printf("Face tracking lost\n");
        }
        return;
    }
    
    // 创建可追踪对象列表，用于存放检测到的所有人脸
    AREngine_ARTrackableList* faceList = nullptr;
    status = HMS_AREngine_ARTrackableList_Create(arSession, &faceList);
    if (status != ARENGINE_SUCCESS) {
        return;
    }
    
    // 检测当前环境中的所有人脸，结果存放在 faceList 中
    status = HMS_AREngine_ARSession_GetAllTrackables(arSession, ARENGINE_TRACKABLE_FACE, faceList);
    
    // 获取可追踪对象数量（未设置多人脸模式时最多1个，设置后最多3个）
    int32_t faceCount = 0;
    HMS_AREngine_ARTrackableList_GetSize(arSession, faceList, &faceCount);
    printf("Detected faces: %d\n", faceCount);
    
    for (int i = 0; i < faceCount; ++i) {
        // 遍历所有人脸信息对象
        AREngine_ARTrackable* trackable = nullptr;
        HMS_AREngine_ARTrackableList_AcquireItem(arSession, faceList, i, &trackable);
        AREngine_ARFace* face = reinterpret_cast<AREngine_ARFace*>(trackable);
        
        processFace(face);
    }
    
    HMS_AREngine_ARTrackableList_Destroy(faceList);
}

// 处理单个人脸：获取位姿、视图矩阵、几何信息和微表情数据
void processFace(AREngine_ARFace* face) {
    // 获取当前人脸的位姿信息（人脸中心点）
    HMS_AREngine_ARFace_GetCenterPose(arSession, face, facePose);
    
    // 获取当前人脸的视图矩阵，用于后续生成 MVP 矩阵实现渲染
    float viewMatrix[16];
    HMS_AREngine_ARFace_AcquireViewMatrix(arSession, face, viewMatrix, 16);
    
    // 获取当前人脸的几何信息
    AREngine_ARFaceGeometry* geometry = nullptr;
    HMS_AREngine_ARFace_AcquireGeometry(arSession, face, &geometry);
    
    if (geometry) {
        // 获取人脸几何信息中的三角形数量
        int32_t triangleCount = 0;
        HMS_AREngine_ARFaceGeometry_GetTriangleCount(arSession, geometry, &triangleCount);
        
        // 获取人脸几何信息中的三角形顶点数量
        int32_t verticesSize = 0;
        HMS_AREngine_ARFaceGeometry_GetVerticesSize(arSession, geometry, &verticesSize);
        
        // 获取人脸几何信息中的三角形顶点集合
        const float* vertices = nullptr;
        HMS_AREngine_ARFaceGeometry_AcquireVertices(arSession, geometry, &vertices);
        
        printf("Face geometry: triangles=%d, vertices=%d\n", triangleCount, verticesSize);
        
        // 使用完毕后必须释放
        HMS_AREngine_ARFaceGeometry_Release(geometry);
    }
    
    // 获取当前人脸的微表情信息
    AREngine_ARFaceBlendShapes* blendShapes = nullptr;
    HMS_AREngine_ARFace_AcquireBlendShapes(arSession, face, &blendShapes);
    
    if (blendShapes) {
        // 获取当前人脸的微表情的数量
        int32_t count = 0;
        HMS_AREngine_ARFaceBlendShapes_GetCount(arSession, blendShapes, &count);
        
        // 获取当前人脸的微表情的数据集合，元素表示该位置微表情的变化程度
        const float* data = nullptr;
        HMS_AREngine_ARFaceBlendShapes_AcquireData(arSession, blendShapes, &data);
        
        printf("Blend shapes count: %d\n", count);
        
        // 使用完毕后必须释放
        HMS_AREngine_ARFaceBlendShapes_Release(blendShapes);
    }
}

// 停止 AR 会话并按序释放所有 AR 对象，避免内存泄漏
void cleanup() {
        if (facePose) {
            HMS_AREngine_ARPose_Destroy(facePose);
        }
        if (arFrame) {
            HMS_AREngine_ARFrame_Destroy(arFrame);
        }
        if (arConfig) {
            HMS_AREngine_ARConfig_Destroy(arConfig);
        }
        if (arSession) {
            HMS_AREngine_ARSession_Destroy(arSession);
        }
        printf("AR Face Tracking cleaned up\n");
    }
};

int main() {
    ARFaceTrackingDemo demo;
    
    if (demo.initialize() != 0) {
        return -1;
    }
    
    for (int i = 0; i < 100; ++i) {
        demo.processFrame();
    }
    
    demo.cleanup();
    return 0;
}