/**
 * OHAudioSuite实时预览示例代码
 * 
 * 本示例演示如何使用OHAudioSuite实现音频编创实时预览功能:
 * 1. 创建音频编创管线(输入节点→均衡器节点→输出节点)
 * 2. 在播放过程中实时应用均衡器效果
 * 3. 动态修改均衡器参数
 * 4. 正确销毁所有资源
 * 
 * 注意:本示例需要在HarmonyOS API version 22及以上版本运行
 */

#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <ohaudio/native_audiorenderer.h>
#include <ohaudio/native_audiostreambuilder.h>
#include <iostream>
#include <algorithm>
#include <cstring>

// 常量定义
constexpr int32_t CHANNEL_COUNT = 2;
constexpr int32_t SAMPLE_FORMAT_S16LE_BYTE_SIZE = 2;
constexpr int32_t RENDER_FRAME_DURATION_MS = 40;
constexpr int32_t MS_PER_SECOND = 1000;

// 音频数据信息结构体
struct AudioDataInfo {
    uint8_t *buffer = nullptr;
    int32_t bufferSize = 0;
    int32_t totalWriteSize = 0;
    int32_t totalReadSize = 0;
};

// 全局变量(示例简化,实际使用时建议封装到类中)
static OH_AudioSuiteEngine* g_audioSuiteEngine = nullptr;
static OH_AudioSuitePipeline* g_audioSuitePipeline = nullptr;
static OH_AudioNode* g_inputNode = nullptr;
static OH_AudioNode* g_eqNode = nullptr;
static OH_AudioNode* g_outputNode = nullptr;
static OH_AudioRenderer* g_audioRenderer = nullptr;
static OH_AudioStreamBuilder* g_rendererBuilder = nullptr;
static AudioDataInfo g_audioInfo;

/**
 * 输入节点请求数据回调函数
 * 用户在此回调中向audioData写入需要处理的PCM音频数据
 * 
 * @param audioNode 音频节点句柄
 * @param userData 用户数据指针(AudioDataInfo)
 * @param audioData 系统提供的内存地址,用于写入音频数据
 * @param audioDataSize audioData的字节大小
 * @param finished 标记数据是否已全部写入完成
 * @return 实际写入的数据大小(字节)
 */
static int32_t InputNodeWriteDataCallBack(
    OH_AudioNode *audioNode, 
    void *userData, 
    void *audioData,
    int32_t audioDataSize, 
    bool *finished
) {
    if ((audioNode == nullptr) || (userData == nullptr) || 
        (audioData == nullptr) || (audioDataSize <= 0) || (finished == nullptr)) {
        std::cerr << "InputNodeWriteDataCallBack: Invalid parameters" << std::endl;
        return -1;
    }
    
    struct AudioDataInfo *info = static_cast<struct AudioDataInfo *>(userData);
    
    // 计算需要处理的数据大小
    int32_t actualDataSize = std::min(audioDataSize, info->bufferSize - info->totalWriteSize);
    
    // 将PCM音频数据写入audioData
    if (actualDataSize > 0) {
        std::copy(info->buffer + info->totalWriteSize, 
                  info->buffer + info->totalWriteSize + actualDataSize,
                  static_cast<uint8_t *>(audioData));
    }
    
    info->totalWriteSize += actualDataSize;
    
    // 检查音频数据是否全部处理完成
    if (info->totalWriteSize >= info->bufferSize) {
        *finished = true;
    }
    
    return actualDataSize;
}

/**
 * 播放器写入数据回调函数
 * 在此回调中调用OH_AudioSuiteEngine_RenderFrame处理音频数据
 * 
 * @param renderer 播放器句柄
 * @param userData 用户数据指针(audioSuitePipeline)
 * @param audioData 播放器缓冲区地址
 * @param audioDataSize 缓冲区大小
 * @return 回调结果状态
 */
static OH_AudioData_Callback_Result AudioRendererOnWriteData(
    OH_AudioRenderer *renderer, 
    void *userData,
    void *audioData, 
    int32_t audioDataSize
) {
    bool finishedFlag = false;
    int32_t writeSize = 0;
    
    // 调用管线渲染接口获取处理后的音频数据
    OH_AudioSuite_Result result = OH_AudioSuiteEngine_RenderFrame(
        static_cast<OH_AudioSuitePipeline *>(userData),
        audioData, 
        audioDataSize, 
        &writeSize, 
        &finishedFlag
    );
    
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "AudioRendererOnWriteData: RenderFrame failed, error=" << result << std::endl;
        return AUDIO_DATA_CALLBACK_RESULT_INVALID;
    }
    
    // 音频编创渲染完成
    if (finishedFlag) {
        std::cout << "Rendering finished, total processed=" << g_audioInfo.totalWriteSize << " bytes" << std::endl;
    }
    
    return AUDIO_DATA_CALLBACK_RESULT_VALID;
}

/**
 * 创建音频编创管线
 * 包括引擎、管线、节点构造器、输入节点、均衡器节点、输出节点
 * 
 * @return 成功返回true,失败返回false
 */
bool CreateAudioSuitePipeline() {
    OH_AudioSuite_Result result;
    
    // 1. 创建音频编创引擎
    result = OH_AudioSuiteEngine_Create(&g_audioSuiteEngine);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "OH_AudioSuiteEngine_Create failed, error=" << result << std::endl;
        return false;
    }
    std::cout << "Audio suite engine created successfully" << std::endl;
    
    // 2. 创建实时预览管线
    // 实时预览模式（AUDIOSUITE_PIPELINE_REALTIME_MODE）：播放时实时处理，API 22仅支持均衡器节点
    result = OH_AudioSuiteEngine_CreatePipeline(
        g_audioSuiteEngine, 
        &g_audioSuitePipeline,
        OH_AudioSuite_PipelineWorkMode::AUDIOSUITE_PIPELINE_REALTIME_MODE
    );
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "OH_AudioSuiteEngine_CreatePipeline failed, error=" << result << std::endl;
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return false;
    }
    std::cout << "Pipeline created in realtime mode" << std::endl;
    
    // 3. 创建节点构造器
    OH_AudioNodeBuilder *nodeBuilder = nullptr;
    result = OH_AudioSuiteNodeBuilder_Create(&nodeBuilder);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "OH_AudioSuiteNodeBuilder_Create failed, error=" << result << std::endl;
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return false;
    }
    
    // 4. 创建输入节点
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT);
    
    // 配置输入音频格式
    OH_AudioFormat audioFormatInput;
    audioFormatInput.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    audioFormatInput.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    audioFormatInput.channelCount = CHANNEL_COUNT;
    audioFormatInput.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    audioFormatInput.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormatInput);
    
    // 设置输入节点数据回调函数
    void *userData = static_cast<void *>(&g_audioInfo);
    OH_AudioSuiteNodeBuilder_SetRequestDataCallback(nodeBuilder, InputNodeWriteDataCallBack, userData);
    
    // 创建输入节点
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_inputNode);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Create input node failed, error=" << result << std::endl;
        OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return false;
    }
    std::cout << "Input node created" << std::endl;
    
    // 5. 创建均衡器效果节点
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_EQUALIZER);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_eqNode);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Create equalizer node failed, error=" << result << std::endl;
        OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
        OH_AudioSuiteEngine_DestroyNode(g_inputNode);
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return false;
    }
    
    // 设置均衡器效果为默认
    result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_DEFAULT);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Set equalizer gains failed, error=" << result << std::endl;
    }
    std::cout << "Equalizer node created with default effect" << std::endl;
    
    // 6. 创建输出节点
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT);
    
    // 配置输出音频格式
    OH_AudioFormat audioFormatOutput;
    audioFormatOutput.samplingRate = OH_Audio_SampleRate::SAMPLE_RATE_48000;
    audioFormatOutput.channelLayout = OH_AudioChannelLayout::CH_LAYOUT_STEREO;
    audioFormatOutput.channelCount = CHANNEL_COUNT;
    audioFormatOutput.sampleFormat = OH_Audio_SampleFormat::AUDIO_SAMPLE_S16LE;
    audioFormatOutput.encodingType = OH_Audio_EncodingType::AUDIO_ENCODING_TYPE_RAW;
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormatOutput);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_outputNode);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Create output node failed, error=" << result << std::endl;
        OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
        OH_AudioSuiteEngine_DestroyNode(g_eqNode);
        OH_AudioSuiteEngine_DestroyNode(g_inputNode);
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        return false;
    }
    std::cout << "Output node created" << std::endl;
    
    // 销毁节点构造器
    OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
    
    // 7. 连接节点组成管线
    result = OH_AudioSuiteEngine_ConnectNodes(g_inputNode, g_eqNode);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Connect input to eq failed, error=" << result << std::endl;
        return false;
    }
    
    result = OH_AudioSuiteEngine_ConnectNodes(g_eqNode, g_outputNode);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "Connect eq to output failed, error=" << result << std::endl;
        return false;
    }
    std::cout << "Nodes connected: input -> equalizer -> output" << std::endl;
    
    return true;
}

/**
 * 创建OHAudio播放器
 * 
 * @return 成功返回true,失败返回false
 */
bool CreateAudioRenderer() {
    OH_AudioSuite_Result result;
    
    // 1. 创建播放器构建器
    OH_AudioStreamBuilder_Create(&g_rendererBuilder, OH_AudioStream_Type::AUDIOSTREAM_TYPE_RENDERER);
    
    // 2. 设置播放器参数
    OH_AudioStreamBuilder_SetSamplingRate(g_rendererBuilder, OH_Audio_SampleRate::SAMPLE_RATE_48000);
    OH_AudioStreamBuilder_SetChannelCount(g_rendererBuilder, CHANNEL_COUNT);
    OH_AudioStreamBuilder_SetSampleFormat(g_rendererBuilder, AUDIOSTREAM_SAMPLE_S16LE);
    OH_AudioStreamBuilder_SetEncodingType(g_rendererBuilder, AUDIOSTREAM_ENCODING_TYPE_RAW);
    OH_AudioStreamBuilder_SetRendererInfo(g_rendererBuilder, AUDIOSTREAM_USAGE_MUSIC);
    
    // 3. 计算回调数据大小(40ms)
    int32_t frameSize = RENDER_FRAME_DURATION_MS * 48000 * CHANNEL_COUNT * 
                        SAMPLE_FORMAT_S16LE_BYTE_SIZE / MS_PER_SECOND;
    OH_AudioStreamBuilder_SetFrameSizeInCallback(g_rendererBuilder, frameSize);
    
    // 4. 配置写入音频数据回调函数
    OH_AudioStreamBuilder_SetRendererWriteDataCallback(
        g_rendererBuilder, 
        AudioRendererOnWriteData,
        static_cast<void *>(g_audioSuitePipeline)
    );
    
    // 5. 创建播放器实例
    int32_t genResult = OH_AudioStreamBuilder_GenerateRenderer(g_rendererBuilder, &g_audioRenderer);
    if (genResult != 0) {
        std::cerr << "GenerateRenderer failed, error=" << genResult << std::endl;
        return false;
    }
    std::cout << "Audio renderer created successfully" << std::endl;
    
    return true;
}

/**
 * 启动实时预览
 * 
 * @return 成功返回true,失败返回false
 */
bool StartRealTimePreview() {
    OH_AudioSuite_Result result;
    
    // 1. 启动管线
    result = OH_AudioSuiteEngine_StartPipeline(g_audioSuitePipeline);
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "StartPipeline failed, error=" << result << std::endl;
        return false;
    }
    std::cout << "Pipeline started" << std::endl;
    
    // 2. 启动播放器
    int32_t startResult = OH_AudioRenderer_Start(g_audioRenderer);
    if (startResult != 0) {
        std::cerr << "OH_AudioRenderer_Start failed, error=" << startResult << std::endl;
        OH_AudioSuiteEngine_StopPipeline(g_audioSuitePipeline);
        return false;
    }
    std::cout << "Audio renderer started, playing..." << std::endl;
    
    return true;
}

/**
 * 切换均衡器效果
 * 
 * @param effectType 效果类型名称
 */
void SwitchEqualizerEffect(const std::string& effectType) {
    OH_AudioSuite_Result result;
    
    if (effectType == "pop") {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_POP);
        std::cout << "Switched to POP effect" << std::endl;
    } else if (effectType == "jazz") {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_JAZZ);
        std::cout << "Switched to JAZZ effect" << std::endl;
    } else if (effectType == "rock") {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_ROCK);
        std::cout << "Switched to ROCK effect" << std::endl;
    } else if (effectType == "ballads") {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_BALLADS);
        std::cout << "Switched to BALLADS effect" << std::endl;
    } else if (effectType == "classical") {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_CLASSICAL);
        std::cout << "Switched to CLASSICAL effect" << std::endl;
    } else {
        result = OH_AudioSuiteEngine_SetEqualizerFrequencyBandGains(g_eqNode, OH_EQUALIZER_PARAM_DEFAULT);
        std::cout << "Switched to DEFAULT effect" << std::endl;
    }
    
    if (result != OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        std::cerr << "SetEqualizerFrequencyBandGains failed, error=" << result << std::endl;
    }
}

/**
 * 停止播放并销毁所有资源
 */
void StopAndCleanup() {
    std::cout << "Stopping playback and cleaning up resources..." << std::endl;
    
    // 1. 停止播放器
    if (g_audioRenderer) {
        OH_AudioRenderer_Stop(g_audioRenderer);
        OH_AudioRenderer_Destroy(g_audioRenderer);
        g_audioRenderer = nullptr;
        std::cout << "Audio renderer stopped and destroyed" << std::endl;
    }
    
    // 2. 销毁流构造器
    if (g_rendererBuilder) {
        OH_AudioStreamBuilder_Destroy(g_rendererBuilder);
        g_rendererBuilder = nullptr;
        std::cout << "Stream builder destroyed" << std::endl;
    }
    
    // 3. 停止管线
    if (g_audioSuitePipeline) {
        OH_AudioSuiteEngine_StopPipeline(g_audioSuitePipeline);
        std::cout << "Pipeline stopped" << std::endl;
    }
    
    // 4. 销毁节点
    if (g_inputNode) {
        OH_AudioSuiteEngine_DestroyNode(g_inputNode);
        g_inputNode = nullptr;
        std::cout << "Input node destroyed" << std::endl;
    }
    
    if (g_eqNode) {
        OH_AudioSuiteEngine_DestroyNode(g_eqNode);
        g_eqNode = nullptr;
        std::cout << "Equalizer node destroyed" << std::endl;
    }
    
    if (g_outputNode) {
        OH_AudioSuiteEngine_DestroyNode(g_outputNode);
        g_outputNode = nullptr;
        std::cout << "Output node destroyed" << std::endl;
    }
    
    // 5. 销毁管线
    if (g_audioSuitePipeline) {
        OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
        g_audioSuitePipeline = nullptr;
        std::cout << "Pipeline destroyed" << std::endl;
    }
    
    // 6. 销毁引擎
    if (g_audioSuiteEngine) {
        OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
        g_audioSuiteEngine = nullptr;
        std::cout << "Audio suite engine destroyed" << std::endl;
    }
    
    // 7. 释放音频数据缓冲区
    if (g_audioInfo.buffer) {
        delete[] g_audioInfo.buffer;
        g_audioInfo.buffer = nullptr;
        std::cout << "Audio buffer released" << std::endl;
    }
    
    std::cout << "Cleanup completed" << std::endl;
}

/**
 * 主函数
 * 
 * 实际使用时,音频数据应从文件读取或实时采集
 * 本示例仅演示API调用流程
 */
int main() {
    std::cout << "=== OHAudioSuite Real-time Rendering Example ===" << std::endl;
    
    // 模拟音频数据(实际应从文件读取或实时采集)
    // 这里创建一个简单的PCM数据作为示例
    constexpr int32_t audioDurationSec = 10; // 10秒音频
    constexpr int32_t audioDataSize = audioDurationSec * 48000 * CHANNEL_COUNT * SAMPLE_FORMAT_S16LE_BYTE_SIZE;
    
    g_audioInfo.buffer = new uint8_t[audioDataSize];
    g_audioInfo.bufferSize = audioDataSize;
    g_audioInfo.totalWriteSize = 0;
    g_audioInfo.totalReadSize = 0;
    
    // 初始化音频数据(实际应从文件加载)
    std::memset(g_audioInfo.buffer, 0, audioDataSize);
    std::cout << "Audio data prepared, size=" << audioDataSize << " bytes (10 seconds)" << std::endl;
    
    // 创建音频编创管线
    if (!CreateAudioSuitePipeline()) {
        std::cerr << "Failed to create audio suite pipeline" << std::endl;
        StopAndCleanup();
        return -1;
    }
    
    // 创建播放器
    if (!CreateAudioRenderer()) {
        std::cerr << "Failed to create audio renderer" << std::endl;
        StopAndCleanup();
        return -1;
    }
    
    // 启动实时预览
    if (!StartRealTimePreview()) {
        std::cerr << "Failed to start real-time preview" << std::endl;
        StopAndCleanup();
        return -1;
    }
    
    // 模拟播放一段时间(实际应用中应等待播放完成或用户停止)
    std::cout << "Playing for 3 seconds with default effect..." << std::endl;
    std::this_thread::sleep_for(std::chrono::seconds(3));
    
    // 动态切换均衡器效果（实时预览过程中只能修改效果节点参数，不能创建新节点）
    std::cout << "\n=== Switching Equalizer Effects ===" << std::endl;
    SwitchEqualizerEffect("pop");
    std::this_thread::sleep_for(std::chrono::seconds(2));
    
    SwitchEqualizerEffect("jazz");
    std::this_thread::sleep_for(std::chrono::seconds(2));
    
    SwitchEqualizerEffect("rock");
    std::this_thread::sleep_for(std::chrono::seconds(2));
    
    // 停止并清理资源
    StopAndCleanup();
    
    std::cout << "\n=== Example Completed Successfully ===" << std::endl;
    return 0;
}