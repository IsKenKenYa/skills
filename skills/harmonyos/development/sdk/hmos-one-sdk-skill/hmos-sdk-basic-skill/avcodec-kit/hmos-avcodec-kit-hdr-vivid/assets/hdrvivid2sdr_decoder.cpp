/**
 * @file hdrvivid2sdr_decoder.cpp
 * @brief HDR Vivid to SDR video decoder example
 * 
 * This example demonstrates how to decode HDR Vivid video and convert it to SDR output
 * using HarmonyOS AVCodec Kit native APIs.
 * 
 * Key requirements:
 * - Only hardware decoder supported
 * - Only Surface mode supported
 * - Input must be HDR Vivid video
 * - Output color space must be OH_COLORSPACE_BT709_LIMIT
 */

#include <multimedia/player_framework/native_avcodec_videodecoder.h>
#include <multimedia/player_framework/native_avcapability.h>
#include <multimedia/player_framework/native_avcodec_base.h>
#include <multimedia/player_framework/native_avformat.h>
#include <multimedia/player_framework/native_avbuffer.h>
#include <multimedia/player_framework/native_avsource.h>
#include <fstream>
#include <iostream>
#include <string>

using namespace std;

// Decoder context
struct DecoderContext {
    OH_AVCodec *decoder;
    OHNativeWindow *window;
    ifstream inputFile;
    bool isEOS;
    int32_t width;
    int32_t height;
};

// Error callback
static void OnError(OH_AVCodec *codec, int32_t errorCode, void *userData) {
    DecoderContext *ctx = (DecoderContext *)userData;
    
    cerr << "Decoder error: " << errorCode << endl;
    
    if (errorCode == AV_ERR_VIDEO_UNSUPPORTED_COLOR_SPACE_CONVERSION) {
        cerr << "Error: Unsupported color space conversion (input may not be HDR Vivid)" << endl;
    } else if (errorCode == AV_ERR_UNSUPPORT) {
        cerr << "Error: Resolution change not supported during HDR Vivid to SDR conversion" << endl;
    }
    
    // Handle error: stop decoder or reset
}

// Stream changed callback
static void OnStreamChanged(OH_AVCodec *codec, OH_AVFormat *format, void *userData) {
    DecoderContext *ctx = (DecoderContext *)userData;
    
    cout << "Stream changed" << endl;
    
    // Get updated video parameters
    OH_AVFormat_GetIntValue(format, OH_MD_KEY_WIDTH, &ctx->width);
    OH_AVFormat_GetIntValue(format, OH_MD_KEY_HEIGHT, &ctx->height);
    
    cout << "New resolution: " << ctx->width << "x" << ctx->height << endl;
}

// Input buffer available callback
static void OnNeedInputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    DecoderContext *ctx = (DecoderContext *)userData;
    
    if (!ctx->inputFile.is_open() || ctx->isEOS) {
        // Send EOS
        OH_AVCodecBufferAttr attr;
        attr.pts = 0;
        attr.size = 0;
        attr.offset = 0;
        attr.flags = AVCODEC_BUFFER_FLAGS_EOS;
        
        OH_AVBuffer_SetBufferAttr(buffer, &attr);
        OH_VideoDecoder_PushInputBuffer(codec, index);
        return;
    }
    
    // Read HDR Vivid stream data from file
    uint8_t *data = OH_AVBuffer_GetAddr(buffer);
    int32_t capacity = OH_AVBuffer_GetCapacity(buffer);
    
    // Fill buffer with stream data (implementation depends on file format)
    // For demonstration, we assume reading raw HEVC stream
    char *bufferData = new char[capacity];
    ctx->inputFile.read(bufferData, capacity);
    int32_t bytesRead = ctx->inputFile.gcount();
    
    if (bytesRead > 0) {
        memcpy(data, bufferData, bytesRead);
        
        OH_AVCodecBufferAttr attr;
        attr.pts = 0;  // Set proper presentation timestamp
        attr.size = bytesRead;
        attr.offset = 0;
        attr.flags = 0;
        
        OH_AVBuffer_SetBufferAttr(buffer, &attr);
        OH_VideoDecoder_PushInputBuffer(codec, index);
    } else {
        // End of stream
        OH_AVCodecBufferAttr attr;
        attr.pts = 0;
        attr.size = 0;
        attr.offset = 0;
        attr.flags = AVCODEC_BUFFER_FLAGS_EOS;
        
        OH_AVBuffer_SetBufferAttr(buffer, &attr);
        OH_VideoDecoder_PushInputBuffer(codec, index);
        ctx->isEOS = true;
    }
    
    delete[] bufferData;
}

// Output buffer available callback
static void OnNewOutputBuffer(OH_AVCodec *codec, uint32_t index, OH_AVBuffer *buffer, void *userData) {
    DecoderContext *ctx = (DecoderContext *)userData;
    
    // Output buffer contains decoded SDR video data
    // Render to Surface or process as needed
    
    int32_t ret = OH_VideoDecoder_RenderOutputBuffer(codec, index);
    if (ret != AV_ERR_OK) {
        cerr << "Error rendering output buffer: " << ret << endl;
        OH_VideoDecoder_FreeOutputBuffer(codec, index);
    }
}

/**
 * Create hardware video decoder for HDR Vivid to SDR conversion
 */
OH_AVCodec* CreateHardwareDecoder() {
    // Get hardware HEVC decoder capability
    OH_AVCapability *capability = OH_AVCodec_GetCapabilityByCategory(
        OH_AVCODEC_MIMETYPE_VIDEO_HEVC,  // HEVC/H.265 format
        false,                            // Decoder (not encoder)
        HARDWARE                          // Hardware category (MUST be hardware)
    );
    
    if (capability == nullptr) {
        cerr << "Error: Hardware decoder not available" << endl;
        return nullptr;
    }
    
    // Get decoder name
    const char *decoderName = OH_AVCapability_GetName(capability);
    if (decoderName == nullptr) {
        cerr << "Error: Failed to get decoder name" << endl;
        return nullptr;
    }
    
    cout << "Using hardware decoder: " << decoderName << endl;
    
    // 由于目前仅硬件解码器支持该能力，因此必须根据解码器name进行创建。
    // Create decoder by name (MUST use CreateByName for hardware decoder)
    OH_AVCodec *decoder = OH_VideoDecoder_CreateByName(decoderName);
    if (decoder == nullptr) {
        cerr << "Error: Failed to create hardware decoder" << endl;
        return nullptr;
    }
    
    return decoder;
}

/**
 * Configure decoder for HDR Vivid to SDR conversion
 */
int32_t ConfigureDecoder(OH_AVCodec *decoder, int32_t width, int32_t height) {
    // Create format
    OH_AVFormat *format = OH_AVFormat_Create();
    if (format == nullptr) {
        cerr << "Error: Failed to create format" << endl;
        return AV_ERR_NO_MEMORY;
    }
    
    // Configure video parameters
    OH_AVFormat_SetIntValue(format, OH_MD_KEY_WIDTH, width);
    OH_AVFormat_SetIntValue(format, OH_MD_KEY_HEIGHT, height);
    OH_AVFormat_SetIntValue(format, OH_MD_KEY_PIXEL_FORMAT, AV_PIXEL_FORMAT_NV12);
    
    // KEY CONFIGURATION: Set output color space to SDR (BT.709 Limited)
    // 通过配置OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE，支持在解码后输出SDR图像，目前输入仅支持为HDR Vivid的码流，输出仅支持配置为OH_COLORSPACE_BT709_LIMIT。
    OH_AVFormat_SetIntValue(format, 
        OH_MD_KEY_VIDEO_DECODER_OUTPUT_COLOR_SPACE, 
        OH_COLORSPACE_BT709_LIMIT);
    
    // Configure decoder
    int32_t ret = OH_VideoDecoder_Configure(decoder, format);
    if (ret != AV_ERR_OK) {
        if (ret == AV_ERR_VIDEO_UNSUPPORTED_COLOR_SPACE_CONVERSION) {
            cerr << "Error: Color space conversion not supported on this device" << endl;
        } else {
            cerr << "Error: Configure failed, ret=" << ret << endl;
        }
        OH_AVFormat_Destroy(format);
        return ret;
    }
    
    OH_AVFormat_Destroy(format);
    return AV_ERR_OK;
}

/**
 * Main decoder workflow
 */
int main(int argc, char *argv[]) {
    if (argc < 4) {
        cerr << "Usage: " << argv[0] << " <input_file> <width> <height>" << endl;
        cerr << "Note: Input file must be HDR Vivid HEVC stream" << endl;
        return -1;
    }
    
    string inputFile = argv[1];
    int32_t width = atoi(argv[2]);
    int32_t height = atoi(argv[3]);
    
    // Initialize context
    DecoderContext ctx;
    ctx.decoder = nullptr;
    ctx.window = nullptr;
    ctx.isEOS = false;
    ctx.width = width;
    ctx.height = height;
    
    // Open input file
    ctx.inputFile.open(inputFile, ios::binary);
    if (!ctx.inputFile.is_open()) {
        cerr << "Error: Cannot open input file" << endl;
        return -1;
    }
    
    cout << "HDR Vivid to SDR Decoder Example" << endl;
    cout << "Input: " << inputFile << endl;
    cout << "Resolution: " << width << "x" << height << endl;
    
    // Step 1: Create hardware decoder
    ctx.decoder = CreateHardwareDecoder();
    if (ctx.decoder == nullptr) {
        ctx.inputFile.close();
        return -1;
    }
    
    // Step 2: Register callbacks
    OH_AVCodecCallback callback = {
        .onError = OnError,
        .onStreamChanged = OnStreamChanged,
        .onNeedInputBuffer = OnNeedInputBuffer,
        .onNewOutputBuffer = OnNewOutputBuffer
    };
    
    int32_t ret = OH_VideoDecoder_RegisterCallback(ctx.decoder, callback, &ctx);
    if (ret != AV_ERR_OK) {
        cerr << "Error: Failed to register callback" << endl;
        OH_VideoDecoder_Destroy(ctx.decoder);
        ctx.inputFile.close();
        return -1;
    }
    
    // Step 3: Configure decoder (with color space conversion)
    ret = ConfigureDecoder(ctx.decoder, width, height);
    if (ret != AV_ERR_OK) {
        OH_VideoDecoder_Destroy(ctx.decoder);
        ctx.inputFile.close();
        return -1;
    }
    
    // Step 4: Prepare decoder (MUST call before Start)
    ret = OH_VideoDecoder_Prepare(ctx.decoder);
    if (ret != AV_ERR_OK) {
        if (ret == AV_ERR_OPERATE_NOT_PERMIT) {
            cerr << "Error: Buffer mode does not support color space conversion" << endl;
        } else {
            cerr << "Error: Prepare failed, ret=" << ret << endl;
        }
        OH_VideoDecoder_Destroy(ctx.decoder);
        ctx.inputFile.close();
        return -1;
    }
    
    // Step 5: Set output surface (required for Surface mode)
    // Note: OHNativeWindow should be obtained from XComponent or other UI component
    // For this example, we assume window is already initialized
    // ctx.window = ...;  // Initialize window
    
    ret = OH_VideoDecoder_SetSurface(ctx.decoder, ctx.window);
    if (ret != AV_ERR_OK) {
        cerr << "Error: Failed to set surface" << endl;
        OH_VideoDecoder_Destroy(ctx.decoder);
        ctx.inputFile.close();
        return -1;
    }
    
    // Step 6: Start decoder
    ret = OH_VideoDecoder_Start(ctx.decoder);
    if (ret != AV_ERR_OK) {
        cerr << "Error: Start failed" << endl;
        OH_VideoDecoder_Destroy(ctx.decoder);
        ctx.inputFile.close();
        return -1;
    }
    
    cout << "Decoder started successfully" << endl;
    cout << "HDR Vivid video will be decoded to SDR output" << endl;
    
    // Step 7: Wait for decoding to complete (handled by callbacks)
    // In real application, you would have a loop or event system
    // For simplicity, we just wait here
    
    // Simulate waiting for decoding completion
    while (!ctx.isEOS) {
        // Sleep or process other tasks
        // In production code, use proper synchronization
    }
    
    // Step 8: Stop decoder
    ret = OH_VideoDecoder_Stop(ctx.decoder);
    if (ret != AV_ERR_OK) {
        cerr << "Error: Stop failed" << endl;
    }
    
    // Step 9: Destroy decoder
    ret = OH_VideoDecoder_Destroy(ctx.decoder);
    if (ret != AV_ERR_OK) {
        cerr << "Error: Destroy failed" << endl;
    }
    
    ctx.inputFile.close();
    
    cout << "HDR Vivid to SDR decoding completed" << endl;
    
    return 0;
}

/**
 * Build instructions:
 * 
 * CMakeLists.txt:
 * cmake_minimum_required(VERSION 3.10)
 * project(hdrvivid2sdr_decoder)
 * 
 * add_executable(hdrvivid2sdr_decoder hdrvivid2sdr_decoder.cpp)
 * 
 * target_link_libraries(hdrvivid2sdr_decoder 
 *     PUBLIC libnative_media_avsource.so
 *     PUBLIC libnative_media_vdec.so
 *     PUBLIC libnative_media_core.so
 * )
 * 
 * target_include_directories(hdrvivid2sdr_decoder PRIVATE
 *     ${HARMONYOS_SDK_PATH}/native/sysroot/usr/include
 * )
 * 
 * Build:
 * mkdir build && cd build
 * cmake ..
 * make
 */