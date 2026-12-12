/**
 * @file example_basic_equalizer.cpp
 * @brief 基础离线编辑示例 - 使用均衡器效果节点处理PCM音频数据
 * 
 * 本示例演示如何使用OHAudioSuite进行基础的音频离线编辑：
 * 1. 创建引擎和管线
 * 2. 创建输入、均衡器、输出节点
 * 3. 连接节点组网
 * 4. 渲染音频数据
 * 5. 销毁资源
 */

#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <iostream>
#include <algorithm>
#include <cstring>

// 常量定义
const int32_t RENDER_FRAME_DURATION_MS = 20;
const int32_t MS_PER_SECOND = 1000;
const int32_t SAMPLE_FORMAT_S16LE_BYTE_SIZE = 2;
const int32_t CHANNEL_COUNT = 2;

// 音频数据结构
struct AudioDataInfo {
    uint8_t *buffer;
    int32_t bufferSize;
    int32_t totalWriteSize;
    int32_t totalReadSize;
};

// 输入节点请求数据回调函数
static int32_t InputNodeWriteDataCallBack(
    OH_AudioNode *audioNode,
    void *userData,
    void *audioData,
    int32_t audioDataSize,
    bool *finished
) {
    if (audioNode == nullptr || userData == nullptr || 
        audioData == nullptr || audioDataSize <= 0 || finished == nullptr) {
        std::cerr << "Invalid callback parameters" << std::endl;
        return -1;
    }
    
    AudioDataInfo *info = static_cast<AudioDataInfo *>(userData);
    
    int32_t actualDataSize = std::min(audioDataSize, info->bufferSize - info->totalWriteSize);
    
    if (actualDataSize > 0) {
        std::copy(
            info->buffer + info->totalWriteSize,
            info->buffer + info->totalWriteSize + actualDataSize,
            static_cast<uint8_t *>(audioData)
        );
    }
    
    info->totalWriteSize += actualDataSize;
    
    if (info->totalWriteSize >= info->bufferSize) {
        *finished = true;
        std::cout << "All input data written" << std::endl;
    }
    
    return actualDataSize;
}

// 错误处理函数
void HandleAudioSuiteError(OH_AudioSuite_Result result, const char *operation) {
    switch (result) {
        case OH_AudioSuite_Result::AUDIOSUITE_SUCCESS:
            std::cout << operation << " succeeded" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_INVALID_PARAM:
            std::cerr << operation << " failed: Invalid parameter" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_INVALID_STATE:
            std::cerr << operation << " failed: Invalid state" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_SYSTEM:
            std::cerr << operation << " failed: System error" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_FORMAT:
            std::cerr << operation << " failed: Unsupported format" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_ENGINE_NOT_EXIST:
            std::cerr << operation << " failed: Engine not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_PIPELINE_NOT_EXIST:
            std::cerr << operation << " failed: Pipeline not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_NODE_NOT_EXIST:
            std::cerr << operation << " failed: Node not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_CONNECT:
            std::cerr << operation << " failed: Unsupported connect" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_OPERATION:
            std::cerr << operation << " failed: Unsupported operation" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_CREATED_EXCEED_SYSTEM_LIMITS:
            std::cerr << operation << " failed: Created exceed system limits" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_REQUIRED_PARAMETERS_MISSING:
            std::cerr << operation << " failed: Required parameters missing" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_TIMEOUT:
            std::cerr << operation << " failed: Timeout" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_MEMORY_ALLOC_FAILED:
            std::cerr << operation << " failed: Memory allocation failed" << std::endl;
            break;
        default:
            std::cerr << operation << " failed: Unknown error " << static_cast<int>(result) << std::endl;
            break;
    }
}

// 主函数
int main() {
    OH_AudioSuite_Result result;
    OH_AudioSuiteEngine *audioSuiteEngine = nullptr;
    OH_AudioSuitePipeline *audioSuitePipeline = nullptr;
    OH_AudioNodeBuilder *nodeBuilder = nullptr;
    OH_AudioNode *inputNode = nullptr;
    OH_AudioNode *eqNode = nullptr;
    OH_AudioNode *outputNode = nullptr;
    AudioDataInfo *audioInfo = nullptr;
    uint8_t *outputBuffer = nullptr;
    
    // ===== 步骤1：创建引擎 =====
    result = OH_AudioSuiteEngine_Create(&audioSuiteEngine);
    HandleAudioSuiteError(result, "Engine creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || audioSuiteEngine == nullptr) {
        return -1;
    }
    
    // ===== 步骤2：创建管线 =====
    // 离线编辑模式（AUDIOSUITE_PIPELINE_EDIT_MODE）：非实时场景下对PCM音频进行离线处理，支持全部效果节点
    result = OH_AudioSuiteEngine_CreatePipeline(
        audioSuiteEngine,
        &audioSuitePipeline,
        OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_EDIT_MODE
    );
    HandleAudioSuiteError(result, "Pipeline creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || audioSuitePipeline == nullptr) {
        OH_AudioSuiteEngine_Destroy(audioSuiteEngine);
        return -1;
    }
    
    // ===== 步骤3：创建节点构造器 =====
    result = OH_AudioSuiteNodeBuilder_Create(&nodeBuilder);
    HandleAudioSuiteError(result, "NodeBuilder creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || nodeBuilder == nullptr) {
        OH_AudioSuiteEngine_DestroyPipeline(audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(audioSuiteEngine);
        return -1;
    }
    
    // ===== 步骤4：创建输入节点 =====
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        nodeBuilder,
        OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set input node type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    OH_AudioFormat inputFormat;
    inputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    inputFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    inputFormat.channelCount = CHANNEL_COUNT;
    inputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    inputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, inputFormat);
    HandleAudioSuiteError(result, "Set input format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    audioInfo = new AudioDataInfo();
    audioInfo->bufferSize = 1920000;  // 10秒音频：48000Hz * 2声道 * 2字节 * 10秒
    audioInfo->buffer = new uint8_t[audioInfo->bufferSize];
    audioInfo->totalWriteSize = 0;
    audioInfo->totalReadSize = 0;
    
    void *userData = static_cast<void *>(audioInfo);
    result = OH_AudioSuiteNodeBuilder_SetRequestDataCallback(
        nodeBuilder,
        InputNodeWriteDataCallBack,
        userData
    );
    HandleAudioSuiteError(result, "Set input callback");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &inputNode);
    HandleAudioSuiteError(result, "Create input node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || inputNode == nullptr) {
        goto CLEANUP;
    }
    
    // ===== 步骤5：创建均衡器节点 =====
    // 均衡器（EFFECT_NODE_TYPE_EQUALIZER）输出48000Hz/S16LE/2声道
    result = OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    HandleAudioSuiteError(result, "Reset builder for equalizer");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        nodeBuilder,
        OH_AudioNode_Type::EFFECT_NODE_TYPE_EQUALIZER
    );
    HandleAudioSuiteError(result, "Set equalizer node type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &eqNode);
    HandleAudioSuiteError(result, "Create equalizer node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || eqNode == nullptr) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(
        eqNode,
        OH_EQUALIZER_PARAM_DEFAULT
    );
    HandleAudioSuiteError(result, "Set equalizer gains");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    // ===== 步骤6：创建输出节点 =====
    result = OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    HandleAudioSuiteError(result, "Reset builder for output");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        nodeBuilder,
        OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set output node type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    OH_AudioFormat outputFormat;
    outputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    outputFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    outputFormat.channelCount = CHANNEL_COUNT;
    outputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    outputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, outputFormat);
    HandleAudioSuiteError(result, "Set output format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(audioSuitePipeline, nodeBuilder, &outputNode);
    HandleAudioSuiteError(result, "Create output node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || outputNode == nullptr) {
        goto CLEANUP;
    }
    
    OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
    nodeBuilder = nullptr;
    
    // ===== 步骤7：连接节点 =====
    // 连接顺序：输入 -> 效果 -> 输出
    result = OH_AudioSuiteEngine_ConnectNodes(inputNode, eqNode);
    HandleAudioSuiteError(result, "Connect input to equalizer");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(eqNode, outputNode);
    HandleAudioSuiteError(result, "Connect equalizer to output");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    // ===== 步骤8：渲染音频 =====
    // 帧大小计算：采样率11025Hz使用40ms，其他采样率使用20ms；frameSize = 帧时长(ms) × 采样率 × 声道数 × 位深字节数 / 1000
    int32_t frameSize = RENDER_FRAME_DURATION_MS * 
                        OH_Audio_SampleRate::SAMPLE_RATE_48000 * 
                        CHANNEL_COUNT * 
                        SAMPLE_FORMAT_S16LE_BYTE_SIZE / 
                        MS_PER_SECOND;
    
    outputBuffer = (uint8_t *)malloc(frameSize);
    if (outputBuffer == nullptr) {
        std::cerr << "Memory allocation failed for output buffer" << std::endl;
        goto CLEANUP;
    }
    
    int32_t responseSize = 0;
    bool finished = false;
    int32_t totalProcessedBytes = 0;
    
    result = OH_AudioSuiteEngine_StartPipeline(audioSuitePipeline);
    HandleAudioSuiteError(result, "Start pipeline");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    std::cout << "Rendering started..." << std::endl;
    
    do {
        result = OH_AudioSuiteEngine_RenderFrame(
            audioSuitePipeline,
            static_cast<void *>(outputBuffer),
            frameSize,
            &responseSize,
            &finished
        );
        
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || responseSize <= 0) {
            HandleAudioSuiteError(result, "Render frame");
            break;
        }
        
        totalProcessedBytes += responseSize;
        
        std::cout << "Rendered " << responseSize << " bytes, total: " << totalProcessedBytes << std::endl;
        
    } while (!finished);  // finishedFlag为true后不应继续调用渲染接口
    
    result = OH_AudioSuiteEngine_StopPipeline(audioSuitePipeline);
    HandleAudioSuiteError(result, "Stop pipeline");
    
    std::cout << "Rendering completed, total processed: " << totalProcessedBytes << " bytes" << std::endl;
    
    // ===== 步骤9：清理资源 =====
    // 按逆序销毁：节点 -> 管线 -> 引擎，最后释放AudioDataInfo等用户数据
    CLEANUP:
    if (outputBuffer != nullptr) {
        free(outputBuffer);
        outputBuffer = nullptr;
    }
    
    if (nodeBuilder != nullptr) {
        OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
        nodeBuilder = nullptr;
    }
    
    if (inputNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(inputNode);
        inputNode = nullptr;
    }
    
    if (eqNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(eqNode);
        eqNode = nullptr;
    }
    
    if (outputNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(outputNode);
        outputNode = nullptr;
    }
    
    if (audioSuitePipeline != nullptr) {
        OH_AudioSuiteEngine_DestroyPipeline(audioSuitePipeline);
        audioSuitePipeline = nullptr;
    }
    
    if (audioSuiteEngine != nullptr) {
        OH_AudioSuiteEngine_Destroy(audioSuiteEngine);
        audioSuiteEngine = nullptr;
    }
    
    if (audioInfo != nullptr) {
        if (audioInfo->buffer != nullptr) {
            delete[] audioInfo->buffer;
            audioInfo->buffer = nullptr;
        }
        delete audioInfo;
        audioInfo = nullptr;
    }
    
    std::cout << "All resources cleaned up" << std::endl;
    
    return 0;
}