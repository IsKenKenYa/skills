#include <ohaudiosuite/native_audio_suite_base.h>
#include <ohaudiosuite/native_audio_suite_engine.h>
#include <iostream>
#include <algorithm>
#include <vector>

OH_AudioSuiteEngine* g_audioSuiteEngine = nullptr;
OH_AudioSuitePipeline* g_audioSuitePipeline = nullptr;

struct AudioDataInfo {
    uint8_t* buffer = nullptr;
    int32_t bufferSize = 0;
    int32_t totalWriteSize = 0;
    std::string name;
};

std::vector<OH_AudioNode*> g_inputNodes;
std::vector<OH_AudioNode*> g_spaceNodes;
std::vector<AudioDataInfo*> g_audioInfos;
OH_AudioNode* g_mixerNode = nullptr;
OH_AudioNode* g_outputNode = nullptr;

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

AudioDataInfo* CreateAudioData(const std::string& name, int32_t duration) {
    AudioDataInfo* audioInfo = new AudioDataInfo();
    audioInfo->name = name;
    
    const int32_t sampleRate = 48000;
    const int32_t channelCount = 2;
    const int32_t bytesPerSample = 2;
    
    audioInfo->bufferSize = duration * sampleRate * channelCount * bytesPerSample;
    audioInfo->buffer = new uint8_t[audioInfo->bufferSize];
    
    for (int32_t i = 0; i < audioInfo->bufferSize; i++) {
        audioInfo->buffer[i] = static_cast<uint8_t>(rand() % 256);
    }
    
    g_audioInfos.push_back(audioInfo);
    return audioInfo;
}

OH_AudioNode* CreateInputNode(
    OH_AudioNodeBuilder* nodeBuilder,
    OH_AudioSuitePipeline* pipeline,
    AudioDataInfo* audioInfo
) {
    OH_AudioFormat audioFormat;
    ConfigureAudioFormat(audioFormat);
    
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, audioFormat);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::INPUT_NODE_TYPE_DEFAULT);
    
    void* userData = static_cast<void*>(audioInfo);
    OH_AudioSuiteNodeBuilder_SetRequestDataCallback(nodeBuilder, InputNodeWriteDataCallBack, userData);
    
    OH_AudioNode* inputNode = nullptr;
    OH_AudioSuite_Result result = OH_AudioSuiteEngine_CreateNode(pipeline, nodeBuilder, &inputNode);
    HandleError(result, ("创建输入节点(" + audioInfo->name + ")").c_str());
    
    if (result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        g_inputNodes.push_back(inputNode);
    }
    
    return inputNode;
}

OH_AudioNode* CreateSpaceRenderNode(
    OH_AudioNodeBuilder* nodeBuilder,
    OH_AudioSuitePipeline* pipeline,
    float x, float y, float z,
    const std::string& mode
) {
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_SPACE_RENDER);
    
    OH_AudioNode* spaceNode = nullptr;
    OH_AudioSuite_Result result = OH_AudioSuiteEngine_CreateNode(pipeline, nodeBuilder, &spaceNode);
    HandleError(result, "创建空间渲染节点");
    
    if (result == OH_AudioSuite_Result::AUDIOSUITE_SUCCESS) {
        if (mode == "position") {
            // 固定摆位模式：将音频源放置在固定位置
            OH_AudioSuite_SpaceRenderPositionParams params;
            params.x = x;
            params.y = y;
            params.z = z;
            OH_AudioSuiteEngine_SetSpaceRenderPositionParams(spaceNode, params);
            std::cout << "空间渲染节点(固定摆位): (" << x << ", " << y << ", " << z << ") 米" << std::endl;
        } else if (mode == "rotation") {
            // 旋转模式：设定环绕时间和时针方向
            OH_AudioSuite_SpaceRenderRotationParams params;
            params.x = x;
            params.y = y;
            params.z = z;
            params.rotationPeriod = 10.0f;
            params.clockwise = true;
            OH_AudioSuiteEngine_SetSpaceRenderRotationParams(spaceNode, params);
            std::cout << "空间渲染节点(旋转模式): 中心(" << x << ", " << y << ", " << z << ") 米，周期10秒" << std::endl;
        } else if (mode == "extension") {
            // 扩展模式：按半径和角度扩展
            OH_AudioSuite_SpaceRenderExtensionParams params;
            params.radius = x;
            params.angle = y;
            OH_AudioSuiteEngine_SetSpaceRenderExtensionParams(spaceNode, params);
            std::cout << "空间渲染节点(扩展模式): 半径" << x << "米，角度" << y << "度" << std::endl;
        }
        
        g_spaceNodes.push_back(spaceNode);
    }
    
    return spaceNode;
}

int main() {
    std::cout << "=== 完整多路音频空间渲染示例 ===" << std::endl;
    
    OH_AudioSuite_Result result;
    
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
    
    AudioDataInfo* vocalsInfo = CreateAudioData("人声", 5);
    AudioDataInfo* accompanimentInfo = CreateAudioData("伴奏", 5);
    AudioDataInfo* effectsInfo = CreateAudioData("效果音", 3);
    
    OH_AudioNode* vocalsInput = CreateInputNode(nodeBuilder, g_audioSuitePipeline, vocalsInfo);
    OH_AudioNode* accompanimentInput = CreateInputNode(nodeBuilder, g_audioSuitePipeline, accompanimentInfo);
    OH_AudioNode* effectsInput = CreateInputNode(nodeBuilder, g_audioSuitePipeline, effectsInfo);
    
    OH_AudioNode* vocalsSpaceNode = CreateSpaceRenderNode(nodeBuilder, g_audioSuitePipeline, -2.5f, 0.0f, -2.5f, "position");
    OH_AudioNode* accompanimentSpaceNode = CreateSpaceRenderNode(nodeBuilder, g_audioSuitePipeline, 2.5f, 0.0f, 2.5f, "position");
    OH_AudioNode* effectsSpaceNode = CreateSpaceRenderNode(nodeBuilder, g_audioSuitePipeline, 3.0f, 120.0f, 0.0f, "extension");
    
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::EFFECT_NODE_TYPE_AUDIO_MIXER);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_mixerNode);
    HandleError(result, "创建混音节点");
    
    OH_AudioSuiteNodeBuilder_Reset(nodeBuilder);
    OH_AudioSuiteNodeBuilder_SetNodeType(nodeBuilder, OH_AudioNode_Type::OUTPUT_NODE_TYPE_DEFAULT);
    
    OH_AudioFormat outputFormat;
    ConfigureAudioFormat(outputFormat);
    OH_AudioSuiteNodeBuilder_SetFormat(nodeBuilder, outputFormat);
    
    result = OH_AudioSuiteEngine_CreateNode(g_audioSuitePipeline, nodeBuilder, &g_outputNode);
    HandleError(result, "创建输出节点");
    
    OH_AudioSuiteNodeBuilder_Destroy(nodeBuilder);
    
    // 连接节点拓扑：输入节点 -> 空间渲染节点 -> 混音节点 -> 输出节点；多路音频分别创建输入和空间渲染节点后汇入同一混音节点
    result = OH_AudioSuiteEngine_ConnectNodes(vocalsInput, vocalsSpaceNode);
    HandleError(result, "连接人声输入到空间渲染节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(accompanimentInput, accompanimentSpaceNode);
    HandleError(result, "连接伴奏输入到空间渲染节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(effectsInput, effectsSpaceNode);
    HandleError(result, "连接效果音输入到空间渲染节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(vocalsSpaceNode, g_mixerNode);
    HandleError(result, "连接人声空间渲染到混音节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(accompanimentSpaceNode, g_mixerNode);
    HandleError(result, "连接伴奏空间渲染到混音节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(effectsSpaceNode, g_mixerNode);
    HandleError(result, "连接效果音空间渲染到混音节点");
    
    result = OH_AudioSuiteEngine_ConnectNodes(g_mixerNode, g_outputNode);
    HandleError(result, "连接混音节点到输出节点");
    
    std::cout << "管线拓扑构建完成: 3个输入 -> 3个空间渲染 -> 1个混音 -> 1个输出" << std::endl;
    
    result = OH_AudioSuiteEngine_StartPipeline(g_audioSuitePipeline);
    HandleError(result, "启动管线");
    
    const int32_t sampleRate = 48000;
    const int32_t channelCount = 2;
    const int32_t bytesPerSample = 2;
    const int32_t frameSize = 40 * sampleRate * channelCount * bytesPerSample / 1000;
    
    uint8_t* outputBuffer = new uint8_t[frameSize];
    int32_t responseSize = 0;
    bool finishedFlag = false;
    int32_t totalProcessedBytes = 0;
    int32_t frameCount = 0;
    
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
            frameCount++;
            
            if (frameCount % 100 == 0) {
                std::cout << "已处理帧数: " << frameCount << ", 总数据: " << totalProcessedBytes << " 字节" << std::endl;
            }
        } else {
            HandleError(result, "渲染帧");
            break;
        }
    }
    
    std::cout << "渲染完成!" << std::endl;
    std::cout << "总帧数: " << frameCount << std::endl;
    std::cout << "总处理数据: " << totalProcessedBytes << " 字节" << std::endl;
    
    OH_AudioSuiteEngine_StopPipeline(g_audioSuitePipeline);
    
    for (OH_AudioNode* node : g_inputNodes) {
        OH_AudioSuiteEngine_DestroyNode(node);
    }
    
    for (OH_AudioNode* node : g_spaceNodes) {
        OH_AudioSuiteEngine_DestroyNode(node);
    }
    
    OH_AudioSuiteEngine_DestroyNode(g_mixerNode);
    OH_AudioSuiteEngine_DestroyNode(g_outputNode);
    
    OH_AudioSuiteEngine_DestroyPipeline(g_audioSuitePipeline);
    OH_AudioSuiteEngine_Destroy(g_audioSuiteEngine);
    
    for (AudioDataInfo* info : g_audioInfos) {
        delete[] info->buffer;
        delete info;
    }
    
    delete[] outputBuffer;
    
    std::cout << "所有资源已释放，示例完成" << std::endl;
    
    return 0;
}