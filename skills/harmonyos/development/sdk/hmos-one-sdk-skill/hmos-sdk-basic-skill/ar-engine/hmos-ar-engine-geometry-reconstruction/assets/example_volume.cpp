#include <ar_engine_core.h>
#include <stdio.h>
#include <math.h>

class AREngineVolumeMeasurement {
private:
    AREngine_ARSession *arSession = nullptr;
    AREngine_ARConfig *arConfig = nullptr;
    AREngine_ARFrame *arFrame = nullptr;
    AREngine_ARSemanticDenseData *arSemanticDense = nullptr;
    
public:
    bool initialize() {
        AREngine_ARStatus status;
        
        // 创建AR会话
        status = HMS_AREngine_ARSession_Create(nullptr, nullptr, &arSession);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to create AR session: %d\n", status);
            return false;
        }
        
        // 创建AR会话配置器
        status = HMS_AREngine_ARConfig_Create(arSession, &arConfig);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to create AR config: %d\n", status);
            HMS_AREngine_ARSession_Destroy(arSession);
            return false;
        }
        
        // 配置高精几何重建模式中的体积识别模式
        status = HMS_AREngine_ARConfig_SetSemanticDenseMode(
            arSession, 
            arConfig, 
            ARENGINE_SEMANTIC_DENSE_MODE_CUBE_VOLUME
        );
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to set semantic dense mode: %d\n", status);
            HMS_AREngine_ARConfig_Destroy(arConfig);
            HMS_AREngine_ARSession_Destroy(arSession);
            return false;
        }
        
        // 配置器设置给AR会话
        status = HMS_AREngine_ARSession_Configure(arSession, arConfig);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to configure AR session: %d\n", status);
            HMS_AREngine_ARConfig_Destroy(arConfig);
            HMS_AREngine_ARSession_Destroy(arSession);
            return false;
        }
        
        // 创建AR单帧对象
        status = HMS_AREngine_ARFrame_Create(arSession, &arFrame);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to create AR frame: %d\n", status);
            return false;
        }
        
        printf("AR Engine initialized successfully\n");
        return true;
    }
    
    void updateFrame() {
        if (arSession == nullptr || arFrame == nullptr) {
            return;
        }
        
        // 更新计算结果
        AREngine_ARStatus status = HMS_AREngine_ARSession_Update(arSession, arFrame);
        if (status != ARENGINE_SUCCESS) {
            printf("Failed to update session: %d\n", status);
            return;
        }
        
        if (arSemanticDense != nullptr) {
            HMS_AREngine_ARSemanticDense_Release(arSemanticDense);
            arSemanticDense = nullptr;
        }
        
        // 获取当前帧的稠密点云信息，从当前帧中获取环境中的高精几何重建信息（包含稠密点云信息和立方体信息）
        status = HMS_AREngine_ARFrame_AcquireSemanticDenseData(
            arSession, 
            arFrame, 
            &arSemanticDense
        );
        
        if (status != ARENGINE_SUCCESS || arSemanticDense == nullptr) {
            // 未获取到数据，可能是环境扫描不充分
            return;
        }
    }
    
    float calculateVolume(const Arengine_ARSemanticDenseCubeData* cubeData) {
        if (cubeData == nullptr || cubeData->vertexData == nullptr) {
            return 0.0f;
        }
        
        // 顶点数据对应立方体的8个顶点，索引从立方体后表面开始，按逆时针方向排列
        float* vertices = cubeData->vertexData;
        
        float minX = vertices[0], maxX = vertices[0];
        float minY = vertices[1], maxY = vertices[1];
        float minZ = vertices[2], maxZ = vertices[2];
        
        for (int i = 1; i < 8; i++) {
            float x = vertices[i * 3];
            float y = vertices[i * 3 + 1];
            float z = vertices[i * 3 + 2];
            
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
            if (z < minZ) minZ = z;
            if (z > maxZ) maxZ = z;
        }
        
        float width = maxX - minX;
        float height = maxY - minY;
        float depth = maxZ - minZ;
        
        return width * height * depth;
    }
    
    void processCubeData() {
        if (arSemanticDense == nullptr) {
            return;
        }
        
        // 获取立方体数量
        int64_t cubeDataSize = 0;
        AREngine_ARStatus status = HMS_AREngine_ARSemanticDense_AcquireCubeDataSize(
            arSession, 
            arSemanticDense, 
            &cubeDataSize
        );
        
        if (status != ARENGINE_SUCCESS || cubeDataSize == 0) {
            printf("No cube data available\n");
            return;
        }
        
        printf("Detected %lld cubes\n", cubeDataSize);
        
        // 获取识别到的高精几何重建对象数据中的立方体数据
        AREngine_ARSemanticDenseCubeData *cubeData = nullptr;
        status = HMS_AREngine_ARSemanticDense_AcquireCubeData(
            arSession, 
            arSemanticDense, 
            &cubeData
        );
        
        if (status == ARENGINE_SUCCESS && cubeData != nullptr) {
            // cubeData->id: 当前立方体的ID
            // cubeData->vertexData: 8个顶点坐标（后表面开始，逆时针排列）
            // cubeData->vertexSize: 顶点大小
            // cubeData->confidence: 当前立方体的置信度
            // cubeData->label: 当前立方体的语义标签
            float volume = calculateVolume(cubeData);
            printf("Cube ID: %d, Confidence: %.2f, Volume: %.3f cubic meters\n",
                   cubeData->id, cubeData->confidence, volume);
            
            switch (cubeData->label) {
                case ARENGINE_CUBE_VOLUME:
                    printf("Label: VOLUME\n");
                    break;
                case ARENGINE_CUBE_SPACE:
                    printf("Label: SPACE\n");
                    break;
                default:
                    printf("Label: UNKNOWN\n");
                    break;
            }
        }
    }
    
    void cleanup() {
        if (arSemanticDense != nullptr) {
            HMS_AREngine_ARSemanticDense_Release(arSemanticDense);
            arSemanticDense = nullptr;
        }
        
        if (arFrame != nullptr) {
            HMS_AREngine_ARFrame_Release(arFrame);
            arFrame = nullptr;
        }
        
        if (arConfig != nullptr) {
            HMS_AREngine_ARConfig_Destroy(arConfig);
            arConfig = nullptr;
        }
        
        if (arSession != nullptr) {
            HMS_AREngine_ARSession_Stop(arSession);
            HMS_AREngine_ARSession_Destroy(arSession);
            arSession = nullptr;
        }
        
        printf("AR Engine cleanup completed\n");
    }
    
    void runMeasurementLoop(int iterations) {
        for (int i = 0; i < iterations; i++) {
            updateFrame();
            processCubeData();
        }
    }
};

int main() {
    AREngineVolumeMeasurement measurement;
    
    if (!measurement.initialize()) {
        printf("Initialization failed\n");
        return -1;
    }
    
    measurement.runMeasurementLoop(100);
    
    measurement.cleanup();
    
    return 0;
}