/**
 * 实时预览(C/C++)完整示例代码
 * 
 * 本示例演示如何使用OHAudioSuite实现音频编创实时预览功能
 * 包含：创建管线、节点组网、均衡器效果、实时播放
 */

#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <ohaudio/native_audiorenderer.h>
#include <ohaudio/native_audiostreambuilder.h>
#include <iostream>
#include <algorithm>
#include <cstring>

// 常量定义
const int32_t CHANNEL_COUNT = 2;
const int32_t SAMPLE_FORMAT_S16LE_BYTE_SIZE = 2;
const int32_t RENDER_FRAME_DURATION_MS = 20;
const int32_t MS_PER_SECOND = 1000;

/**
 * 音频数据信息结构
 */
struct AudioDataInfo {
    uint8_t *buffer = nullptr;     // 音频数据
    int32_t bufferSize = 0;        // 音频数据总大小
    int32_t totalWriteSize = 0;    // 已处理数据大小
    int32_t totalReadSize = 0;     // 已读取数据大小
};

/**
 * 错误处理函数
 */
void HandleAudioSuiteError(OH_AudioSuite_Result result, const char* operation) {
    if (result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cout << "[SUCCESS] " << operation << std::endl;
        return;
    }

    std::cout << "[ERROR] " << operation << ": ";
    switch (result) {
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_INVALID_PARAM:
            std::cout << "Invalid parameter" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_INVALID_STATE:
            std::cout << "Invalid state" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_SYSTEM:
            std::cout << "System error" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_FORMAT:
            std::cout << "Unsupported audio format" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_ENGINE_NOT_EXIST:
            std::cout << "Engine not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_PIPELINE_NOT_EXIST:
            std::cout << "Pipeline not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_NODE_NOT_EXIST:
            std::cout << "Node not exist" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_CONNECT:
            std::cout << "Unsupported node connection" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_UNSUPPORTED_OPERATION:
            std::cout << "Unsupported operation" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_CREATED_EXCEED_SYSTEM_LIMITS:
            std::cout << "Exceed system limits" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_REQUIRED_PARAMETERS_MISSING:
            std::cout << "Required parameters missing" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_TIMEOUT:
            std::cout << "Operation timeout" << std::endl;
            break;
        case OH_AudioSuite_Result::AUDIOSUITE_ERROR_MEMORY_ALLOC_FAILED:
            std::cout << "Memory allocation failed" << std::endl;
            break;
        default:
            std::cout << "Unknown error" << std::endl;
            break;
    }
}

/**
 * 输入节点回调函数
 * 系统通过此回调向应用请求音频数据
 */
static int32_t InputNodeWriteDataCallBack(OH_AudioNode *audioNode, void *userData,
                                          void *audioData, int32_t audioDataSize,
                                          bool *finished) {
    // 参数校验
    if ((audioNode == nullptr) || (userData == nullptr) ||
        (audioData == nullptr) || (audioDataSize <= 0) || (finished == nullptr)) {
        std::cout << "[ERROR] InputNode callback: Invalid parameters" << std::endl;
        return -1;
    }

    AudioDataInfo *info = static_cast<AudioDataInfo *>(userData);
    
    // 计算要写入的数据大小
    int32_t actualDataSize = std::min(audioDataSize, info->bufferSize - info->totalWriteSize);
    
    // 将PCM音频数据写入audioData
    if (actualDataSize > 0) {
        std::copy(info->buffer + info->totalWriteSize,
                  info->buffer + info->totalWriteSize + actualDataSize,
                  static_cast<uint8_t *>(audioData));
        info->totalWriteSize += actualDataSize;
    }

    // 检查是否所有数据都已处理完
    if (info->totalWriteSize >= info->bufferSize) {
        *finished = true;
        std::cout << "[INFO] Input data finished" << std::endl;
    }

    return actualDataSize;
}

/**
 * 播放器回调函数
 * 在播放过程中实时调用OH_AudioSuiteEngine_RenderFrame处理音频
 */
static OH_AudioData_Callback_Result AudioRendererOnWriteData(OH_AudioRenderer *renderer,
                                                             void *userData,
                                                             void *audioData,
                                                             int32_t audioDataSize) {
    bool finishedFlag = false;
    int32_t writeSize = 0;

    // 调用RenderFrame获取处理后的音频数据
    OH_AudioSuite_Result result = OH_AudioSuiteEngine_RenderFrame(
        static_cast<OH_AudioSuitePipeline *>(userData),
        audioData, audioDataSize, &writeSize, &finishedFlag);

    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cout << "[ERROR] RenderFrame failed in callback" << std::endl;
        return AUDIO_DATA_CALLBACK_RESULT_INVALID;
    }

    // 检查渲染是否完成
    if (finishedFlag) {
        std::cout << "[INFO] Rendering finished in callback" << std::endl;
    }

    return AUDIO_DATA_CALLBACK_RESULT_VALID;
}

/**
 * 实时预览主类
 */
class AudioSuiteRealTimeRendering {
public:
    AudioSuiteRealTimeRendering() {
        engine = nullptr;
        pipeline = nullptr;
        inputNode = nullptr;
        eqNode = nullptr;
        outputNode = nullptr;
        nodeBuilder = nullptr;
        rendererBuilder = nullptr;
        audioInfo = nullptr;
    }

    ~AudioSuiteRealTimeRendering() {
        Cleanup();
    }

    /**
     * 初始化音频编创引擎和管线
     */
    bool Initialize() {
        std::cout << "=== Step 1: Initialize engine and pipeline ===" << std::endl;

        // 创建引擎
        OH_AudioSuite_Result result = OH_AudioSuiteEngine_Create(&engine);
        HandleAudioSuiteError(result, "Create engine");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            return false;
        }

        // 创建实时渲染管线
        // 实时预览模式（AUDIOSUITE_PIPELINE_REALTIME_MODE）：播放时实时处理，API 22仅支持均衡器节点
        result = OH_AudioSuiteEngine_CreatePipeline(engine, &pipeline,
            OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_REALTIME_MODE);
        HandleAudioSuiteError(result, "Create realtime pipeline");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        std::cout << "[INFO] Engine and pipeline created successfully" << std::endl;
        return true;
    }

    /**
     * 创建节点组网
     */
    bool CreateNodes(AudioDataInfo* audioData) {
        std::cout << "=== Step 2: Create nodes ===" << std::endl;

        // 创建节点构造器
        OH_AudioSuite_Result result = OH_AudioSuiteNodeBuilder_Create(&nodeBuilder);
        HandleAudioSuiteError(result, "Create node builder");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        // 创建输入节点
        result = CreateInputNode(audioData);
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        // 创建均衡器节点
        result = CreateEqualizerNode();
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        // 创建输出节点
        result = CreateOutputNode();
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        // 销毁节点构造器
        OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
        nodeBuilder = nullptr;

        // 连接节点组网
        std::cout << "=== Step 3: Connect nodes ===" << std::endl;
        result = OH_AudioSuiteEngine_ConnectNodes(inputNode, eqNode);
        HandleAudioSuiteError(result, "Connect input->eq");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        result = OH_AudioSuiteEngine_ConnectNodes(eqNode, outputNode);
        HandleAudioSuiteError(result, "Connect eq->output");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        std::cout << "[INFO] Nodes created and connected successfully" << std::endl;
        return true;
    }

    /**
     * 创建音频播放器并启动实时预览
     */
    bool StartRendering() {
        std::cout << "=== Step 4: Create renderer and start rendering ===" << std::endl;

        // 创建播放器构造器
        OH_AudioStream_Result result = OH_AudioStreamBuilder_Create(&rendererBuilder,
            OH_AudioStream_Type::AUDIOSTREAM_TYPE_RENDERER);
        if (result != OH_AudioStream_Result::AUDIOSTREAM_SUCCESS) {
            std::cout << "[ERROR] Create renderer builder failed" << std::endl;
            Cleanup();
            return false;
        }

        // 设置播放器参数
        OH_AudioStreamBuilder_SetSamplingRate(rendererBuilder, OH_Audio_SampleRate::SAMPLE_RATE_48000);
        OH_AudioStreamBuilder_SetChannelCount(rendererBuilder, CHANNEL_COUNT);
        OH_AudioStreamBuilder_SetSampleFormat(rendererBuilder, AUDIOSTREAM_SAMPLE_S16LE);
        OH_AudioStreamBuilder_SetEncodingType(rendererBuilder, AUDIOSTREAM_ENCODING_TYPE_RAW);
        OH_AudioStreamBuilder_SetRendererInfo(rendererBuilder, AUDIOSTREAM_USAGE_MUSIC);

        // 设置frameSize
        int32_t frameSize = RENDER_FRAME_DURATION_MS * 48000 * CHANNEL_COUNT *
                            SAMPLE_FORMAT_S16LE_BYTE_SIZE / MS_PER_SECOND;
        OH_AudioStreamBuilder_SetFrameSizeInCallback(rendererBuilder, frameSize);
        std::cout << "[INFO] Frame size set: " << frameSize << " bytes" << std::endl;

        // 设置回调函数
        OH_AudioStreamBuilder_SetRendererWriteDataCallback(rendererBuilder,
            AudioRendererOnWriteData, static_cast<void *>(pipeline));

        // 启动管线
        OH_AudioSuite_Result suiteResult = OH_AudioSuiteEngine_StartPipeline(pipeline);
        HandleAudioSuiteError(suiteResult, "Start pipeline");
        if (suiteResult != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            Cleanup();
            return false;
        }

        std::cout << "[INFO] Rendering started successfully" << std::endl;
        std::cout << "[INFO] Note: You need to create and start OH_AudioRenderer yourself" << std::endl;
        std::cout << "[INFO] Use OH_AudioStreamBuilder_GenerateRenderer and OH_AudioRenderer_Start" << std::endl;

        return true;
    }

    /**
     * 停止实时预览
     */
    void StopRendering() {
        std::cout << "=== Step 5: Stop rendering ===" << std::endl;

        if (pipeline != nullptr) {
            OH_AudioSuite_Result result = OH_AudioSuiteEngine_StopPipeline(pipeline);
            HandleAudioSuiteError(result, "Stop pipeline");
        }

        std::cout << "[INFO] Rendering stopped" << std::endl;
    }

    /**
     * 修改均衡器效果
     */
    bool SetEqualizerEffect(OH_EqualizerFrequencyBandGains effect) {
        if (eqNode == nullptr) {
            std::cout << "[ERROR] Equalizer node not created" << std::endl;
            return false;
        }

        OH_AudioSuite_Result result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(eqNode, effect);
        HandleAudioSuiteError(result, "Set equalizer effect");
        return result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS;
    }

    /**
     * 清理所有资源
     */
    void Cleanup() {
        std::cout << "=== Cleanup resources ===" << std::endl;

        if (rendererBuilder != nullptr) {
            OH_AudioStreamBuilder_Destroy(rendererBuilder);
            rendererBuilder = nullptr;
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

        if (pipeline != nullptr) {
            OH_AudioSuiteEngine_DestroyPipeline(pipeline);
            pipeline = nullptr;
        }

        if (engine != nullptr) {
            OH_AudioSuiteEngine_Destroy(engine);
            engine = nullptr;
        }

        if (nodeBuilder != nullptr) {
            OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
            nodeBuilder = nullptr;
        }

        if (audioInfo != nullptr) {
            delete audioInfo;
            audioInfo = nullptr;
        }

        std::cout << "[INFO] All resources cleaned up" << std::endl;
    }

private:
    OH_AudioSuiteEngine *engine;
    OH_AudioSuitePipeline *pipeline;
    OH_AudioNode *inputNode;
    OH_AudioNode *eqNode;
    OH_AudioNode *outputNode;
    OH_AudioNodeBuilder *nodeBuilder;
    OH_AudioStreamBuilder *rendererBuilder;
    AudioDataInfo *audioInfo;

    /**
     * 创建输入节点
     */
    OH_AudioSuite_Result CreateInputNode(AudioDataInfo* audioData) {
        audioInfo = new AudioDataInfo();
        audioInfo->buffer = audioData->buffer;
        audioInfo->bufferSize = audioData->bufferSize;
        audioInfo->totalWriteSize = 0;
        audioInfo->totalReadSize = 0;

        OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT);

        OH_AudioFormat audioFormat;
        audioFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
        audioFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
        audioFormat.channelCount = CHANNEL_COUNT;
        audioFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
        audioFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
        OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);

        void *userData = static_cast<void *>(audioInfo);
        OH_AudioSuiteNodeBuilder_SetRequestDataCallback(nodeBuilder, InputNodeWriteDataCallBack, userData);

        OH_AudioSuite_Result result = OH_AudioSuiteEngine_CreateNode(pipeline, nodeBuilder, &inputNode);
        HandleAudioSuiteError(result, "Create input node");
        return result;
    }

    /**
     * 创建均衡器节点
     */
    OH_AudioSuite_Result CreateEqualizerNode() {
        OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
        OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_EQUALIZER);

        OH_AudioSuite_Result result = OH_AudioSuiteEngine_CreateNode(pipeline, nodeBuilder, &eqNode);
        HandleAudioSuiteError(result, "Create equalizer node");
        if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
            return result;
        }

        // 设置默认均衡器效果
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(eqNode, OH_EQUALIZER_PARAM_DEFAULT);
        HandleAudioSuiteError(result, "Set default equalizer effect");
        return result;
    }

    /**
     * 创建输出节点
     */
    OH_AudioSuite_Result CreateOutputNode() {
        OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
        OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT);

        OH_AudioFormat audioFormat;
        audioFormat.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
        audioFormat.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
        audioFormat.channelCount = CHANNEL_COUNT;
        audioFormat.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
        audioFormat.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
        OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);

        OH_AudioSuite_Result result = OH_AudioSuiteEngine_CreateNode(pipeline, nodeBuilder, &outputNode);
        HandleAudioSuiteError(result, "Create output node");
        return result;
    }
};

/**
 * 主函数
 */
int main() {
    std::cout << "============================================" << std::endl;
    std::cout << "  Audio Suite Real-Time Rendering Example  " << std::endl;
    std::cout << "============================================" << std::endl;

    // 准备音频数据（实际应用中应从文件读取）
    AudioDataInfo audioData;
    int32_t audioSize = 48000 * CHANNEL_COUNT * SAMPLE_FORMAT_S16LE_BYTE_SIZE * 5; // 5秒音频
    audioData.buffer = new uint8_t[audioSize];
    audioData.bufferSize = audioSize;

    // 填充测试数据（实际应用中应读取真实PCM数据）
    for (int32_t i = 0; i < audioSize; i++) {
        audioData.buffer[i] = (uint8_t)(i % 256);
    }

    // 创建实时预览实例
    AudioSuiteRealTimeRendering rendering;

    // 初始化
    if (!rendering.Initialize()) {
        std::cout << "[ERROR] Initialization failed" << std::endl;
        delete[] audioData.buffer;
        return -1;
    }

    // 创建节点组网
    if (!rendering.CreateNodes(&audioData)) {
        std::cout << "[ERROR] Node creation failed" << std::endl;
        delete[] audioData.buffer;
        return -1;
    }

        // 实时预览过程中只能修改效果节点参数，不能创建新节点
        std::cout << "\n=== Try different equalizer effects ===" << std::endl;
        rendering.SetEqualizerEffect(OH_EQUALIZER_PARAM_POP);
        rendering.SetEqualizerEffect(OH_EQUALIZER_PARAM_ROCK);
        rendering.SetEqualizerEffect(OH_EQUALIZER_PARAM_JAZZ);

    // 启动实时预览
    if (!rendering.StartRendering()) {
        std::cout << "[ERROR] Start rendering failed" << std::endl;
        delete[] audioData.buffer;
        return -1;
    }

    std::cout << "\n[INFO] Real-time rendering is running..." << std::endl;
    std::cout << "[INFO] Press Enter to stop and cleanup..." << std::endl;
    std::cin.get();

    // 停止实时预览
    rendering.StopRendering();

    // 清理资源
    rendering.Cleanup();

    // 清理音频数据
    delete[] audioData.buffer;

    std::cout << "\n[INFO] Example completed successfully" << std::endl;
    return 0;
}