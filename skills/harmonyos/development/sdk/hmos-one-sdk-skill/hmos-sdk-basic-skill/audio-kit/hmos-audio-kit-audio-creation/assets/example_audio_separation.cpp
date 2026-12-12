/**
 * @file example_audio_separation.cpp
 * @brief 音源分离示例 - 使用音源分离节点分离人声和背景声
 * 
 * 本示例演示如何使用OHAudioSuite进行音源分离：
 * 1. 创建引擎和管线
 * 2. 创建输入、音源分离、输出节点
 * 3. 使用OH_AudioSuiteEngine_MultiRenderFrame获取两路输出
 * 4. 人声和背景声分别输出
 */

#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <iostream>
#include <algorithm>

const int32_t RENDER_FRAME_DURATION_MS = 20;
const int32_t MS_PER_SECOND = 1000;
const int32_t SAMPLE_FORMAT_F32LE_BYTE_SIZE = 4;
const int32_t CHANNEL_COUNT = 2;
const int32_t OUTPUT_NUM = 2;  // 音源分离节点有2路输出

struct AudioDataInfo {
    uint8_t *buffer;
    int32_t bufferSize;
    int32_t totalWriteSize;
};

static int32_t InputNodeWriteDataCallBack(
    OH_AudioNode *audioNode,
    void *userData,
    void *audioData,
    int32_t audioDataSize,
    bool *finished
) {
    if (audioNode == nullptr || userData == nullptr || 
        audioData == nullptr || audioDataSize <= 0 || finished == nullptr) {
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
    }
    
    return actualDataSize;
}

void HandleAudioSuiteError(OH_AudioSuite_Result result, const char *operation) {
    if (result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cout << operation << " succeeded" << std::endl;
    } else {
        std::cerr << operation << " failed: " << static_cast<int>(result) << std::endl;
    }
}

int main() {
    OH_AudioSuite_Result result;
    OH_AudioSuiteEngine *engine = nullptr;
    OH_AudioSuitePipeline *pipeline = nullptr;
    OH_AudioNodeBuilder *builder = nullptr;
    OH_AudioNode *inputNode = nullptr;
    OH_AudioNode *aissNode = nullptr;
    OH_AudioNode *outputNode = nullptr;
    AudioDataInfo *audioInfo = nullptr;
    OH_AudioDataArray audioDataArray;
    
    audioDataArray.audioDataArray = nullptr;
    
    result = OH_AudioSuiteEngine_Create(&engine);
    HandleAudioSuiteError(result, "Engine creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        return -1;
    }
    
    result = OH_AudioSuiteEngine_CreatePipeline(
        engine,
        &pipeline,
        OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_EDIT_MODE
    );
    HandleAudioSuiteError(result, "Pipeline creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        OH_AudioSuiteEngine_Destroy(engine);
        return -1;
    }
    
    result = OH_AudioSuiteNodeBuilder_Create(&builder);
    HandleAudioSuiteError(result, "Builder creation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set input type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    OH_AudioFormat inputFormat;
    inputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    inputFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    inputFormat.channelCount = CHANNEL_COUNT;
    inputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    inputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(builder, inputFormat);
    HandleAudioSuiteError(result, "Set input format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    audioInfo = new AudioDataInfo();
    audioInfo->bufferSize = 1920000;
    audioInfo->buffer = new uint8_t[audioInfo->bufferSize];
    audioInfo->totalWriteSize = 0;
    
    result = OH_AudioSuiteNodeBuilder_SetRequestDataCallback(
        builder,
        InputNodeWriteDataCallBack,
        static_cast<void *>(audioInfo)
    );
    HandleAudioSuiteError(result, "Set callback");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &inputNode);
    HandleAudioSuiteError(result, "Create input node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_Reset(builder);
    HandleAudioSuiteError(result, "Reset builder");
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::EFFECT_MULTII_OUTPUT_NODE_TYPE_AUDIO_SEPARATION
    );
    HandleAudioSuiteError(result, "Set separation type");
    // 音源分离节点输出48000Hz/F32LE/4声道，只能连接输出节点
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &aissNode);
    HandleAudioSuiteError(result, "Create separation node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_Reset(builder);
    HandleAudioSuiteError(result, "Reset builder");
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set output type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    OH_AudioFormat outputFormat;
    outputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    outputFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    outputFormat.channelCount = CHANNEL_COUNT;
    outputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_F32LE;
    outputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(builder, outputFormat);
    HandleAudioSuiteError(result, "Set output format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &outputNode);
    HandleAudioSuiteError(result, "Create output node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    OH_AudioSuiteNodeBuilder_Destroy(builder);
    builder = nullptr;
    
    result = OH_AudioSuiteEngine_ConnectNodes(inputNode, aissNode);
    HandleAudioSuiteError(result, "Connect input to separation");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(aissNode, outputNode);
    HandleAudioSuiteError(result, "Connect separation to output");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    int32_t frameSize = RENDER_FRAME_DURATION_MS * 
                        OH_Audio_SampleRate::SAMPLE_RATE_48000 * 
                        CHANNEL_COUNT * 
                        SAMPLE_FORMAT_F32LE_BYTE_SIZE / 
                        MS_PER_SECOND;
    
    // 配置OH_AudioDataArray：arraySize=2，audioDataArray[0]接收人声，audioDataArray[1]接收背景声
    audioDataArray.audioDataArray = (void **)malloc(OUTPUT_NUM * sizeof(void *));
    for (int32_t i = 0; i < OUTPUT_NUM; i++) {
        audioDataArray.audioDataArray[i] = (void *)malloc(frameSize);
    }
    audioDataArray.arraySize = OUTPUT_NUM;
    audioDataArray.requestFrameSize = frameSize;
    
    int32_t responseSize = 0;
    bool finished = false;
    int32_t totalVocalBytes = 0;
    int32_t totalBackgroundBytes = 0;
    
    result = OH_AudioSuiteEngine_StartPipeline(pipeline);
    HandleAudioSuiteError(result, "Start pipeline");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    std::cout << "Audio separation started..." << std::endl;
    
    do {
        // 使用MultiRenderFrame获取多路输出（人声和背景声）
        result = OH_AudioSuiteEngine_MultiRenderFrame(
            pipeline,
            &audioDataArray,
            &responseSize,
            &finished
        );
        
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || responseSize <= 0) {
            HandleAudioSuiteError(result, "MultiRenderFrame");
            break;
        }
        
        totalVocalBytes += responseSize;
        totalBackgroundBytes += responseSize;
        
        std::cout << "Separated " << responseSize << " bytes per channel" << std::endl;
        std::cout << "  Vocal: " << totalVocalBytes << " bytes total" << std::endl;
        std::cout << "  Background: " << totalBackgroundBytes << " bytes total" << std::endl;
        
    } while (!finished);
    
    result = OH_AudioSuiteEngine_StopPipeline(pipeline);
    HandleAudioSuiteError(result, "Stop pipeline");
    
    std::cout << "Separation completed" << std::endl;
    std::cout << "Total vocal: " << totalVocalBytes << " bytes" << std::endl;
    std::cout << "Total background: " << totalBackgroundBytes << " bytes" << std::endl;
    
CLEANUP:
    if (audioDataArray.audioDataArray != nullptr) {
        for (int32_t i = 0; i < OUTPUT_NUM; i++) {
            if (audioDataArray.audioDataArray[i] != nullptr) {
                free(audioDataArray.audioDataArray[i]);
            }
        }
        free(audioDataArray.audioDataArray);
    }
    
    if (builder != nullptr) {
        OH_AudioSuiteNodeBuilder_Destroy(builder);
    }
    
    if (inputNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(inputNode);
    }
    
    if (aissNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(aissNode);
    }
    
    if (outputNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(outputNode);
    }
    
    if (pipeline != nullptr) {
        OH_AudioSuiteEngine_DestroyPipeline(pipeline);
    }
    
    if (engine != nullptr) {
        OH_AudioSuiteEngine_Destroy(engine);
    }
    
    if (audioInfo != nullptr) {
        if (audioInfo->buffer != nullptr) {
            delete[] audioInfo->buffer;
        }
        delete audioInfo;
    }
    
    return 0;
}