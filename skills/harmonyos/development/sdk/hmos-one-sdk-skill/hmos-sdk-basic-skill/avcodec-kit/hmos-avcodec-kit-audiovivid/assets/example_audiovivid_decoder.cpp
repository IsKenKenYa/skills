#include <multimedia/player_framework/native_avcodec_audiocodec.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avdemuxer.h>
#include <string>
#include <mutex>
#include <condition_variable>
#include <queue>
#include <thread>
#include <fstream>
#include <iostream>

struct AudioSampleInfo {
    std::string audioCodecMime = "";
    int32_t audioSampleFormat = 0;
    int32_t audioSampleRate = 0;
    int32_t audioChannelCount = 0;
    int64_t audioChannelLayout = 0;
    uint8_t audioCodecConfig[100] = {0};
    size_t audioCodecSize = 0;
    int64_t bitrate = 0;
};

struct CodecBufferInfo {
    uint32_t bufferIndex = 0;
    uintptr_t *buffer = nullptr;
    uint8_t *bufferAddr = nullptr;
    OH_AVCodecBufferAttr attr = {0, 0, 0, AVCODEC_BUFFER_FLAGS_NONE};

    CodecBufferInfo(uint8_t *addr) : bufferAddr(addr) {};

    CodecBufferInfo(uint32_t argBufferIndex, OH_AVBuffer *argBuffer)
        : bufferIndex(argBufferIndex), buffer(reinterpret_cast<uintptr_t *>(argBuffer)) {
        OH_AVBuffer_GetBufferAttr(argBuffer, &attr);
    };
};

class CodecUserData {
public:
    OH_AVCodec *audioDecoder_ = nullptr;
    OH_AVDemuxer *demuxer_ = nullptr;
    int32_t audioTrackId_ = -1;

    std::mutex inputMutex_;
    std::condition_variable inputCond_;
    std::queue<CodecBufferInfo> inputBufferInfoQueue_;
    uint32_t inputFrameCount_ = 0;

    std::mutex outputMutex_;
    std::condition_variable outputCond_;
    std::queue<CodecBufferInfo> outputBufferInfoQueue_;
    uint32_t outputFrameCount_ = 0;

    bool isStarted_ = false;
    std::ofstream audioOutputFile_;

    void ClearQueue() {
        {
            std::unique_lock<std::mutex> lock(inputMutex_);
            auto emptyQueue = std::queue<CodecBufferInfo>();
            inputBufferInfoQueue_.swap(emptyQueue);
        }
        {
            std::unique_lock<std::mutex> lock(outputMutex_);
            auto emptyQueue = std::queue<CodecBufferInfo>();
            outputBufferInfoQueue_.swap(emptyQueue);
        }
    }
};

class AudioVividDecoderCallback {
public:
    static void OnCodecError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
        std::cout << "Codec error: " << errorCode << std::endl;
        if (userData != nullptr) {
            CodecUserData *codecUserData = static_cast<CodecUserData *>(userData);
            codecUserData->isStarted_ = false;
            codecUserData->ClearQueue();
        }
    }

    static void OnCodecFormatChange(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
        std::cout << "Codec format changed" << std::endl;
        if (format != nullptr && userData != nullptr) {
            CodecUserData *codecUserData = static_cast<CodecUserData *>(userData);
            int32_t sampleRate, channelCount;
            OH_AVFormat_GetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, &sampleRate);
            OH_AVFormat_GetIntValue(format, OH_MD_KEY_AUD_CHANNEL_COUNT, &channelCount);
            std::cout << "New format: sampleRate=" << sampleRate << ", channelCount=" << channelCount << std::endl;
        }
    }

        // 回调函数将输入/输出buffer加入队列，通过条件变量通知工作线程（编解码采用异步Buffer模式）
        static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
        if (userData == nullptr) {
            return;
        }
        CodecUserData *codecUserData = static_cast<CodecUserData *>(userData);
        std::unique_lock<std::mutex> lock(codecUserData->inputMutex_);
        codecUserData->inputBufferInfoQueue_.emplace(index, buffer);
        codecUserData->inputCond_.notify_all();
    }

    static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
        if (userData == nullptr) {
            return;
        }
        CodecUserData *codecUserData = static_cast<CodecUserData *>(userData);
        std::unique_lock<std::mutex> lock(codecUserData->outputMutex_);
        codecUserData->outputBufferInfoQueue_.emplace(index, buffer);
        codecUserData->outputCond_.notify_all();
    }
};

void AudioDecInputThread(CodecUserData *codecUserData) {
    while (codecUserData->isStarted_) {
        std::unique_lock<std::mutex> lock(codecUserData->inputMutex_);
        bool condRet = codecUserData->inputCond_.wait_for(
            lock, std::chrono::seconds(5),
            [codecUserData]() { return !codecUserData->isStarted_ || !codecUserData->inputBufferInfoQueue_.empty(); });

        if (!codecUserData->isStarted_ || codecUserData->inputBufferInfoQueue_.empty()) {
            return;
        }

        CodecBufferInfo bufferInfo = codecUserData->inputBufferInfoQueue_.front();
        codecUserData->inputBufferInfoQueue_.pop();
        codecUserData->inputFrameCount_++;
        lock.unlock();

        OH_AVDemuxer_ReadSample(codecUserData->demuxer_, codecUserData->audioTrackId_,
            reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer), &bufferInfo.attr);

        OH_AVErrCode ret = OH_AVBuffer_SetBufferAttr(
            reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer), &bufferInfo.attr);
        if (ret != AV_ERR_OK) {
            std::cout << "SetBufferAttr failed" << std::endl;
            return;
        }

        ret = OH_AudioCodec_PushInputBuffer(codecUserData->audioDecoder_, bufferInfo.bufferIndex);
        if (ret != AV_ERR_OK) {
            std::cout << "PushInputBuffer failed: " << ret << std::endl;
            return;
        }

        if (bufferInfo.attr.flags & AVCODEC_BUFFER_FLAGS_EOS) {
            std::cout << "End of stream reached" << std::endl;
            return;
        }
    }
}

void AudioDecOutputThread(CodecUserData *codecUserData) {
    while (codecUserData->isStarted_) {
        std::unique_lock<std::mutex> lock(codecUserData->outputMutex_);
        bool condRet = codecUserData->outputCond_.wait_for(
            lock, std::chrono::seconds(5),
            [codecUserData]() { return !codecUserData->isStarted_ || !codecUserData->outputBufferInfoQueue_.empty(); });

        if (!codecUserData->isStarted_ || codecUserData->outputBufferInfoQueue_.empty()) {
            return;
        }

        CodecBufferInfo bufferInfo = codecUserData->outputBufferInfoQueue_.front();
        codecUserData->outputBufferInfoQueue_.pop();

        if (bufferInfo.attr.flags & AVCODEC_BUFFER_FLAGS_EOS) {
            std::cout << "Output EOS received" << std::endl;
            return;
        }

        codecUserData->outputFrameCount_++;

        uint8_t *pcmData = OH_AVBuffer_GetAddr(reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer));
        OH_AVFormat *format = OH_AVBuffer_GetParameter(reinterpret_cast<OH_AVBuffer *>(bufferInfo.buffer));

        // 获取Audio Vivid Metadata元数据（音频对象的位置、增益等空间信息）
        uint8_t *metadata = nullptr;
        size_t metadataSize = 0;
        OH_AVFormat_GetBuffer(format, OH_MD_KEY_AUDIO_VIVID_METADATA, &metadata, &metadataSize);

        std::cout << "Output frame #" << codecUserData->outputFrameCount_
                  << ", size=" << bufferInfo.attr.size
                  << ", metadataSize=" << metadataSize << std::endl;

        if (codecUserData->audioOutputFile_.is_open()) {
            codecUserData->audioOutputFile_.write(reinterpret_cast<const char *>(pcmData), bufferInfo.attr.size);
        }

        OH_AVFormat_Destroy(format);
        lock.unlock();

        // 输出buffer使用完后必须及时调用FreeOutputBuffer释放
        OH_AVErrCode ret = OH_AudioCodec_FreeOutputBuffer(codecUserData->audioDecoder_, bufferInfo.bufferIndex);
        if (ret != AV_ERR_OK) {
            std::cout << "FreeOutputBuffer failed: " << ret << std::endl;
        }
    }
}

class AudioVividDecoder {
public:
    AudioVividDecoder() : codecUserData_(new CodecUserData()) {}

    ~AudioVividDecoder() {
        if (codecUserData_ != nullptr) {
            Stop();
            delete codecUserData_;
            codecUserData_ = nullptr;
        }
    }

    OH_AVErrCode Initialize(const AudioSampleInfo &info) {
        // 创建解码器：OH_AVCODEC_MIMETYPE_AUDIO_VIVID，isEncoder=false
        codecUserData_->audioDecoder_ = OH_AudioCodec_CreateByMime(info.audioCodecMime.c_str(), false);
        if (codecUserData_->audioDecoder_ == nullptr) {
            std::cout << "Failed to create Audio Vivid decoder" << std::endl;
            return AV_ERR_NO_MEMORY;
        }

        OH_AVFormat *format = OH_AVFormat_Create();
        if (format == nullptr) {
            std::cout << "Failed to create OH_AVFormat" << std::endl;
            OH_AudioCodec_Destroy(codecUserData_->audioDecoder_);
            return AV_ERR_NO_MEMORY;
        }

        OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUDIO_SAMPLE_FORMAT, info.audioSampleFormat);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUD_CHANNEL_COUNT, info.audioChannelCount);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_AUD_SAMPLE_RATE, info.audioSampleRate);
        OH_AVFormat_SetIntValue(format, OH_MD_KEY_AAC_IS_ADTS, 1);
        OH_AVFormat_SetLongValue(format, OH_MD_KEY_BITRATE, info.bitrate);
        OH_AVFormat_SetLongValue(format, OH_MD_KEY_CHANNEL_LAYOUT, info.audioChannelLayout);
        OH_AVFormat_SetBuffer(format, OH_MD_KEY_CODEC_CONFIG, info.audioCodecConfig, info.audioCodecSize);

        // API调用顺序：Configure -> RegisterCallback -> Prepare -> Start
        OH_AVErrCode err = OH_AudioCodec_Configure(codecUserData_->audioDecoder_, format);
        OH_AVFormat_Destroy(format);

        if (err != AV_ERR_OK) {
            std::cout << "Configure failed with error: " << err << std::endl;
            OH_AudioCodec_Destroy(codecUserData_->audioDecoder_);
            return err;
        }

        OH_AVCodecCallback callback = {
            AudioVividDecoderCallback::OnCodecError,
            AudioVividDecoderCallback::OnCodecFormatChange,
            AudioVividDecoderCallback::OnNeedInputBuffer,
            AudioVividDecoderCallback::OnNewOutputBuffer
        };

        err = OH_AudioCodec_RegisterCallback(codecUserData_->audioDecoder_, callback, codecUserData_);
        if (err != AV_ERR_OK) {
            std::cout << "RegisterCallback failed with error: " << err << std::endl;
            OH_AudioCodec_Destroy(codecUserData_->audioDecoder_);
            return err;
        }

        err = OH_AudioCodec_Prepare(codecUserData_->audioDecoder_);
        if (err != AV_ERR_OK) {
            std::cout << "Prepare failed with error: " << err << std::endl;
            OH_AudioCodec_Destroy(codecUserData_->audioDecoder_);
            return err;
        }

        return AV_ERR_OK;
    }

    OH_AVErrCode Start(OH_AVDemuxer *demuxer, int32_t audioTrackId, const std::string &outputFilePath = "") {
        codecUserData_->demuxer_ = demuxer;
        codecUserData_->audioTrackId_ = audioTrackId;

        if (!outputFilePath.empty()) {
            codecUserData_->audioOutputFile_.open(outputFilePath, std::ios::binary);
        }

        OH_AVErrCode err = OH_AudioCodec_Start(codecUserData_->audioDecoder_);
        if (err != AV_ERR_OK) {
            std::cout << "Start failed with error: " << err << std::endl;
            return err;
        }

        codecUserData_->isStarted_ = true;

        inputThread_ = std::thread(AudioDecInputThread, codecUserData_);
        outputThread_ = std::thread(AudioDecOutputThread, codecUserData_);

        return AV_ERR_OK;
    }

    void Stop() {
        if (!codecUserData_->isStarted_) {
            return;
        }

        codecUserData_->isStarted_ = false;
        codecUserData_->inputCond_.notify_all();
        codecUserData_->outputCond_.notify_all();

        if (inputThread_.joinable()) {
            inputThread_.join();
        }
        if (outputThread_.joinable()) {
            outputThread_.join();
        }

        OH_AudioCodec_Stop(codecUserData_->audioDecoder_);
        OH_AudioCodec_Destroy(codecUserData_->audioDecoder_);
        codecUserData_->audioDecoder_ = nullptr;

        if (codecUserData_->audioOutputFile_.is_open()) {
            codecUserData_->audioOutputFile_.close();
        }

        codecUserData_->ClearQueue();
    }

    uint32_t GetInputFrameCount() const { return codecUserData_->inputFrameCount_; }
    uint32_t GetOutputFrameCount() const { return codecUserData_->outputFrameCount_; }

private:
    CodecUserData *codecUserData_ = nullptr;
    std::thread inputThread_;
    std::thread outputThread_;
};

int main() {
    AudioSampleInfo info;
    info.audioCodecMime = OH_AVCODEC_MIMETYPE_AUDIO_VIVID;
    info.audioSampleFormat = SAMPLE_S24LE;
    info.audioSampleRate = 48000;
    info.audioChannelCount = 6;
    info.audioChannelLayout = OH_AUDIO_CHANNEL_LAYOUT_6;
    info.bitrate = 96422;

    AudioVividDecoder decoder;

    OH_AVErrCode err = decoder.Initialize(info);
    if (err != AV_ERR_OK) {
        std::cout << "Initialization failed" << std::endl;
        return -1;
    }

    std::cout << "Audio Vivid decoder initialized successfully" << std::endl;
    std::cout << "Waiting for demuxer to provide audio data..." << std::endl;

    decoder.Stop();

    std::cout << "Input frames: " << decoder.GetInputFrameCount() << std::endl;
    std::cout << "Output frames: " << decoder.GetOutputFrameCount() << std::endl;

    return 0;
}
