#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <iostream>
#include <algorithm>
#include <cmath>

OH_AudioSuiteEngine* g_audioSuiteEngine = nullptr;
OH_AudioSuitePipeline* g_audioSuitePipeline = nullptr;
OH_AudioNode* g_inputNode = nullptr;
OH_AudioNode* g_spaceNode = nullptr;
OH_AudioNode* g_outputNode = nullptr;

struct AudioDataInfo {
    uint8_t* buffer = nullptr;
    int32_t bufferSize = 0;
    int32_t totalWriteSize = 0;
};

static int32_t InputNodeWriteDataCallBack(
    OH_AudioNode* audioNode,
    void* userData,
    void* audioData,
    int32_t audioDataSize,
    bool* finished
) {
    if (!audioNode || !userData || !audioData || audioDataSize <= 0 || !finished) {
        return -1;
    }
    
    AudioDataInfo* info = static_cast<AudioDataInfo*>(userData);
    int32_t actualDataSize = std::min(audioDataSize, info->bufferSize - info->totalWriteSize);
    
    if (actualDataSize > 0) {
        std::copy(
            info->buffer + info->totalWriteSize,
            info->buffer + info->totalWriteSize + actualDataSize,
            static_cast<uint8_t*>(audioData)
        );
    }
    
    info->totalWriteSize += actualDataSize;
    
    if (info->totalWriteSize >= info->bufferSize) {
        *finished = true;
    }
    
    return actualDataSize;
}

void ConfigureAudioFormat(OH_AudioFormat& audioFormat) {
    audioFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    audioFormat.channels = OH_Audio_ChannelLayout::CHANNEL_LAYOUT_STEREO;
    audioFormat.channelCount = 2;
    audioFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    audioFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
}

void HandleError(OH_AudioSuite_Result result, const char* operation) {
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << operation << " 失败，错误码: " << result << std::endl;
    }
}

int main() {
    std::cout << "=== 空间渲染固定摆位示例 ===" << std::endl;
    
    OH_AudioSuite_Result result;
    
    AudioDataInfo* audioInfo = new AudioDataInfo();
    const int32_t dataDuration = 5;
    const int32_t sampleRate = 48000;
    const int32_t channelCount = 2;
    const int32_t bytesPerSample = 2;
    audioInfo->bufferSize = dataDuration * sampleRate * channelCount * bytesPerSample;
    audioInfo->buffer = new uint8_t[audioInfo->bufferSize];
    
    for (int32_t i = 0; i < audioInfo->bufferSize; i++) {
        audioInfo->buffer[i] = static_cast<uint8_t>(rand() % 256);
    }
    
    result = OH_AudioSuiteEngine_Create(&g_audioSuiteEngine);
    HandleError(result, "创建引擎");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        return -1;
    }
    
    result = OH_AudioSuiteEngine_CreatePipeline(
        g_audioSuiteEngine,
        &g_audioSuitePipeline,
        OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_EDIT_MODE
    );
    HandleError(result, "创建管线");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return -1;
    }
    
    OH_AudioNodeBuilder* nodeBuilder = nullptr;
    result = OH_AudioSuiteNodeBuilder_Create(&nodeBuilder);
    HandleError(result, "创建节点构造器");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return -1;
    }
    
    OH_AudioFormat audioFormat;
    ConfigureAudioFormat(audioFormat);
    
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT);
    
    void* userData = static_cast<void*>(audioInfo);
    OH_AudioSuiteNodeBuilder_SetRequestDataCallback(nodeBuilder, InputNodeWriteDataCallBack, userData);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_inputNode);
    HandleError(result, "创建输入节点");
    
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    // 空间渲染节点（EFFECT_NODE_TYPE_SPACE_RENDER，API version 23起），必须在编辑模式下使用
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_SPACE_RENDER);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_spaceNode);
    HandleError(result, "创建空间渲染节点");
    
    // 固定摆位模式：将音频源放置在固定位置；坐标范围[-5.0, 5.0]米，左手坐标系
    // X轴左右（负左正右）、Y轴上下（负下正上）、Z轴前后（负后正前）
    OH_AudioSuite_SpaceRenderPositionParams positionParams;
    positionParams.x = -2.5f;
    positionParams.y = 0.0f;
    positionParams.z = -2.5f;
    
    result = OH_AudioSuiteEngine_SetSpaceRenderPositionParams(g_spaceNode, positionParams);
    HandleError(result, "设置固定摆位参数");
    
    std::cout << "固定摆位坐标: (" << positionParams.x << ", " 
              << positionParams.y << ", " << positionParams.z << ") 米" << std::endl;
    
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT);
    ConfigureAudioFormat(audioFormat);
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_outputNode);
    HandleError(result, "创建输出节点");
    
    OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
    
    result = OH_AudioSuiteEngine_ConnectNodes(g_inputNode, g_spaceNode);
    HandleError(result, "连接输入节点到空间渲染节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(g_spaceNode, g_outputNode);
    HandleError(result, "连接空间渲染节点到输出节点");
    
    result = OH_AudioSuiteEngine_StartPipeline(g_audioSuitePipeline);
    HandleError(result, "启动管线");
    
    const int32_t frameSize = 40 * sampleRate * channelCount * bytesPerSample / 1000;
    uint8_t* outputBuffer = new uint8_t[frameSize];
    int32_t responseSize = 0;
    bool finishedFlag = false;
    int32_t totalProcessedBytes = 0;
    
    std::cout << "开始渲染处理..." << std::endl;
    
    while (!finishedFlag) {
        result = OH_AudioSuiteEngine_RenderFrame(
            g_audioSuitePipeline,
            outputBuffer,
            frameSize,
            &responseSize,
            &finishedFlag
        );
        
        if (result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            totalProcessedBytes += responseSize;
        } else {
            HandleError(result, "渲染帧");
            break;
        }
    }
    
    std::cout << "渲染完成，处理数据: " << totalProcessedBytes << " 字节" << std::endl;
    
    OH_AudioSuiteEngine_StopPipeline(g_audioSuitePipeline);
    HandleError(result, "停止管线");
    
    OH_AudioSuiteEngine_DestroyNode(g_inputNode);
    OH_AudioSuiteEngine_DestroyNode(g_spaceNode);
    OH_AudioSuiteEngine_DestroyNode(g_outputNode);
    
    OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
    OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
    
    delete[] audioInfo->buffer;
    delete audioInfo;
    delete[] outputBuffer;
    
    std::cout << "资源已释放，示例完成" << std::endl;
    
    return 0;
}