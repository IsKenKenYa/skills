/**
 * @file example_audio_mixer.cpp
 * @brief 混音示例 - 演示多路音频输入混音处理
 * 
 * 本示例演示如何使用OHAudioSuite实现多路音频混音：
 * 1. 创建两个输入节点（分别对应两路音频）
 * 2. 创建声场效果节点处理第一路音频
 * 3. 创建混音节点合并两路音频
 * 4. 创建输出节点输出混音结果
 */

#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <iostream>
#include <algorithm>

const int32_t RENDER_FRAME_DURATION_MS = 20;
const int32_t MS_PER_SECOND = 1000;
const int32_t SAMPLE_FORMAT_S16LE_BYTE_SIZE = 2;
const int32_t CHANNEL_COUNT = 2;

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
    
    OH_AudioNode *inputNode1 = nullptr;  // 第一路输入（带声场效果）
    OH_AudioNode *inputNode2 = nullptr;  // 第二路输入（直接混音）
    OH_AudioNode *fieldNode = nullptr;   // 声场节点
    OH_AudioNode *mixerNode = nullptr;   // 混音节点
    OH_AudioNode *outputNode = nullptr;  // 输出节点
    
    AudioDataInfo *audioInfo1 = nullptr;
    AudioDataInfo *audioInfo2 = nullptr;
    uint8_t *outputBuffer = nullptr;
    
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
    
    OH_AudioFormat inputFormat;
    inputFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    inputFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    inputFormat.channelCount = CHANNEL_COUNT;
    inputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    inputFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set input1 type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(builder, inputFormat);
    HandleAudioSuiteError(result, "Set input1 format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    audioInfo1 = new AudioDataInfo();
    audioInfo1->bufferSize = 1920000;
    audioInfo1->buffer = new uint8_t[audioInfo1->bufferSize];
    audioInfo1->totalWriteSize = 0;
    
    result = OH_AudioSuiteNodeBuilder_SetRequestDataCallback(
        builder,
        InputNodeWriteDataCallBack,
        static_cast<void *>(audioInfo1)
    );
    HandleAudioSuiteError(result, "Set input1 callback");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &inputNode1);
    HandleAudioSuiteError(result, "Create input1 node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_Reset(builder);
    HandleAudioSuiteError(result, "Reset builder");
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT
    );
    HandleAudioSuiteError(result, "Set input2 type");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_SetFormat(builder, inputFormat);
    HandleAudioSuiteError(result, "Set input2 format");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    audioInfo2 = new AudioDataInfo();
    audioInfo2->bufferSize = 1920000;
    audioInfo2->buffer = new uint8_t[audioInfo2->bufferSize];
    audioInfo2->totalWriteSize = 0;
    
    result = OH_AudioSuiteNodeBuilder_SetRequestDataCallback(
        builder,
        InputNodeWriteDataCallBack,
        static_cast<void *>(audioInfo2)
    );
    HandleAudioSuiteError(result, "Set input2 callback");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &inputNode2);
    HandleAudioSuiteError(result, "Create input2 node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_Reset(builder);
    HandleAudioSuiteError(result, "Reset builder");
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::EFFECT_NODE_TYPE_SOUND_FIELD
    );
    HandleAudioSuiteError(result, "Set sound field type");
    // 声场效果节点（EFFECT_NODE_TYPE_SOUND_FIELD）输出48000Hz/S16LE/2声道
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &fieldNode);
    HandleAudioSuiteError(result, "Create sound field node");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_SetSoundFieldType(
        fieldNode,
        OH_SoundFieldType::SOUND_FIELD_FRONT_FACING
    );
    HandleAudioSuiteError(result, "Set sound field effect");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteNodeBuilder_Reset(builder);
    HandleAudioSuiteError(result, "Reset builder");
    
    result = OH_AudioSuiteNodeBuilder_SetNodeType(
        builder,
        OH_AudioNode_Type::EFFECT_NODE_TYPE_AUDIO_MIXER
    );
    HandleAudioSuiteError(result, "Set mixer type");
    // 混音节点（EFFECT_NODE_TYPE_AUDIO_MIXER）输出F32LE/2声道，将多路输入合并
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_CreateNode(pipeline, builder, &mixerNode);
    HandleAudioSuiteError(result, "Create mixer node");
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
    outputFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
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
    
    // 为每路音频创建独立输入节点，连接到混音节点，混音节点再连接到输出节点
    result = OH_AudioSuiteEngine_ConnectNodes(inputNode1, fieldNode);
    HandleAudioSuiteError(result, "Connect input1 to field");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(fieldNode, mixerNode);
    HandleAudioSuiteError(result, "Connect field to mixer");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(inputNode2, mixerNode);
    HandleAudioSuiteError(result, "Connect input2 to mixer");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(mixerNode, outputNode);
    HandleAudioSuiteError(result, "Connect mixer to output");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    int32_t frameSize = RENDER_FRAME_DURATION_MS * 
                        OH_Audio_SampleRate::SAMPLE_RATE_48000 * 
                        CHANNEL_COUNT * 
                        SAMPLE_FORMAT_S16LE_BYTE_SIZE / 
                        MS_PER_SECOND;
    
    outputBuffer = (uint8_t *)malloc(frameSize);
    if (outputBuffer == nullptr) {
        std::cerr << "Memory allocation failed" << std::endl;
        goto CLEANUP;
    }
    
    int32_t responseSize = 0;
    bool finished = false;
    int32_t totalBytes = 0;
    
    result = OH_AudioSuiteEngine_StartPipeline(pipeline);
    HandleAudioSuiteError(result, "Start pipeline");
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        goto CLEANUP;
    }
    
    std::cout << "Audio mixing started..." << std::endl;
    
    do {
        result = OH_AudioSuiteEngine_RenderFrame(
            pipeline,
            static_cast<void *>(outputBuffer),
            frameSize,
            &responseSize,
            &finished
        );
        
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS || responseSize <= 0) {
            HandleAudioSuiteError(result, "Render frame");
            break;
        }
        
        totalBytes += responseSize;
        std::cout << "Mixed " << responseSize << " bytes, total: " << totalBytes << std::endl;
        
    } while (!finished);
    
    result = OH_AudioSuiteEngine_StopPipeline(pipeline);
    HandleAudioSuiteError(result, "Stop pipeline");
    
    std::cout << "Mixing completed, total: " << totalBytes << " bytes" << std::endl;
    
CLEANUP:
    if (outputBuffer != nullptr) {
        free(outputBuffer);
    }
    
    if (builder != nullptr) {
        OH_AudioSuiteNodeBuilder_Destroy(builder);
    }
    
    if (inputNode1 != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(inputNode1);
    }
    
    if (inputNode2 != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(inputNode2);
    }
    
    if (fieldNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(fieldNode);
    }
    
    if (mixerNode != nullptr) {
        OH_AudioSuiteEngine_DestroyNode(mixerNode);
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
    
    if (audioInfo1 != nullptr) {
        if (audioInfo1->buffer != nullptr) {
            delete[] audioInfo1->buffer;
        }
        delete audioInfo1;
    }
    
    if (audioInfo2 != nullptr) {
        if (audioInfo2->buffer != nullptr) {
            delete[] audioInfo2->buffer;
        }
        delete audioInfo2;
    }
    
    return 0;
}