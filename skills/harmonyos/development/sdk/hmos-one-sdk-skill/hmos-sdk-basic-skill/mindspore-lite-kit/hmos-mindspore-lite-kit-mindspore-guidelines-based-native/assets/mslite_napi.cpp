// 使用 MindSpore Lite C API 实现端侧图像分类推理，通过 N-API 封装为 ArkTS 模块。
// 推理流程：引用头文件 -> 读取模型文件 -> 创建上下文并加载模型 -> 设置输入并执行推理 -> 输出结果。
// 引用对应的头文件
#include <iostream>
#include <sstream>
#include <cstdlib>
#include <vector>
#include <string>
#include <hilog/log.h>
#include <rawfile/raw_file_manager.h>
#include <mindspore/types.h>
#include <mindspore/model.h>
#include <mindspore/context.h>
#include <mindspore/status.h>
#include <mindspore/tensor.h>
#include <mindspore/data_type.h>
#include "napi/native_api.h"

#define LOG_DOMAIN 0xFF00
#define LOGI(...) ((void)OH_LOG_Print(LOG_APP, LOG_INFO, LOG_DOMAIN, "[MSLiteNapi]", __VA_ARGS__))
#define LOGD(...) ((void)OH_LOG_Print(LOG_APP, LOG_DEBUG, LOG_DOMAIN, "[MSLiteNapi]", __VA_ARGS__))
#define LOGW(...) ((void)OH_LOG_Print(LOG_APP, LOG_WARN, LOG_DOMAIN, "[MSLiteNapi]", __VA_ARGS__))
#define LOGE(...) ((void)OH_LOG_Print(LOG_APP, LOG_ERROR, LOG_DOMAIN, "[MSLiteNapi]", __VA_ARGS__))
#define K_NUM_PRINT_OF_OUT_DATA 20

void DestroyModelBuffer(void **buffer)
{
    if (buffer == nullptr) {
        return;
    }
    if (*buffer != nullptr) {
        free(*buffer);
        *buffer = nullptr;
    }
}

// 读取模型文件：运行时通过 OH_ResourceManager_OpenRawFile 从 entry/src/main/resources/rawfile 目录加载 .ms 模型到内存缓冲区
void *ReadModelFile(NativeResourceManager *nativeResourceManager, const std::string &modelName, size_t *modelSize)
{
    if (nativeResourceManager == nullptr || modelSize == nullptr) {
        LOGE("MS_LITE_ERR: invalid args, nativeResourceManager or modelSize is null");
        return nullptr;
    }
    auto rawFile = OH_ResourceManager_OpenRawFile(nativeResourceManager, modelName.c_str());
    if (rawFile == nullptr) {
        LOGE("MS_LITE_ERR: Open model file failed, name=%{public}s", modelName.c_str());
        return nullptr;
    }
    long fileSize = OH_ResourceManager_GetRawFileSize(rawFile);
    if (fileSize <= 0) {
        LOGE("MS_LITE_ERR: FileSize not correct, size=%{public}ld", fileSize);
        OH_ResourceManager_CloseRawFile(rawFile);
        return nullptr;
    }
    void *modelBuffer = malloc(fileSize);
    if (modelBuffer == nullptr) {
        LOGE("MS_LITE_ERR: malloc failed, size=%{public}ld", fileSize);
        OH_ResourceManager_CloseRawFile(rawFile);
        return nullptr;
    }
    int ret = OH_ResourceManager_ReadRawFile(rawFile, modelBuffer, fileSize);
    if (ret == 0) {
        LOGE("MS_LITE_ERR: OH_ResourceManager_ReadRawFile failed");
        OH_ResourceManager_CloseRawFile(rawFile);
        free(modelBuffer);
        return nullptr;
    }
    OH_ResourceManager_CloseRawFile(rawFile);
    *modelSize = static_cast<size_t>(fileSize);
    LOGI("MS_LITE_LOG: Read model file success, size=%{public}zu", *modelSize);
    return modelBuffer;
}

// 创建上下文，设置线程数、设备类型等参数，并加载模型。本样例模型不支持使用 NNRt 推理，仅配置 CPU 设备。
// 传入 void** 以便失败路径能置空调用方指针，避免悬空指针。
OH_AI_ContextHandle CreateMSLiteContext(void **modelBuffer)
{
    // Set executing context for model. 创建上下文对象，需与 OH_AI_ContextDestroy 配套使用。
    auto context = OH_AI_ContextCreate();
    if (context == nullptr) {
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Create MSLite context failed");
        return nullptr;
    }
    // 本样例模型不支持配置 OH_AI_DeviceInfoCreate(OH_AI_DEVICETYPE_NNRT)，创建 CPU 设备信息对象
    auto cpu_device_info = OH_AI_DeviceInfoCreate(OH_AI_DEVICETYPE_CPU);
    if (cpu_device_info == nullptr) {
        OH_AI_ContextDestroy(&context);
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Create CPU device info failed");
        return nullptr;
    }
    // 设置开启 float16 推理模式，仅 CPU/GPU 设备可用
    OH_AI_DeviceInfoSetEnableFP16(cpu_device_info, true);
    // 将设备信息附加到推理上下文中
    OH_AI_ContextAddDeviceInfo(context, cpu_device_info);
    LOGI("MS_LITE_LOG: Build MSLite context success");
    return context;
}

OH_AI_ModelHandle CreateMSLiteModel(void **modelBuffer, size_t modelSize, OH_AI_ContextHandle context)
{
    // Create model. 创建一个模型对象
    auto model = OH_AI_ModelCreate();
    if (model == nullptr) {
        DestroyModelBuffer(modelBuffer);
        LOGE("MS_LITE_ERR: Allocate MSLite Model failed");
        return nullptr;
    }
    // Build model object. 从内存缓冲区加载并编译模型（同一 OH_AI_ContextHandle 仅能传递给 Build 一次）
    auto build_ret = OH_AI_ModelBuild(model, *modelBuffer, modelSize, OH_AI_MODELTYPE_MINDIR, context);
    // 模型数据在 Build 后即可释放，置空调用方指针避免悬空
    DestroyModelBuffer(modelBuffer);
    if (build_ret != OH_AI_STATUS_SUCCESS) {
        OH_AI_ModelDestroy(&model);
        LOGE("MS_LITE_ERR: Build MSLite model failed, ret=%{public}d", static_cast<int>(build_ret));
        return nullptr;
    }
    LOGI("MS_LITE_LOG: Build MSLite model success");
    return model;
}

// 设置模型输入数据
int FillInputTensor(OH_AI_TensorHandle input, const std::vector<float> &input_data)
{
    if (OH_AI_TensorGetDataType(input) != OH_AI_DATATYPE_NUMBERTYPE_FLOAT32) {
        LOGE("MS_LITE_ERR: Input tensor data type is not float32");
        return OH_AI_STATUS_LITE_ERROR;
    }
    float *data = reinterpret_cast<float *>(OH_AI_TensorGetMutableData(input));
    if (data == nullptr) {
        LOGE("MS_LITE_ERR: Get mutable data failed");
        return OH_AI_STATUS_LITE_ERROR;
    }
    size_t elementNum = static_cast<size_t>(OH_AI_TensorGetElementNum(input));
    if (input_data.size() < elementNum) {
        LOGE("MS_LITE_ERR: Input data size %{public}zu less than tensor element num %{public}zu",
             input_data.size(), elementNum);
        return OH_AI_STATUS_LITE_ERROR;
    }
    for (size_t i = 0; i < elementNum; i++) {
        data[i] = input_data[i];
    }
    return OH_AI_STATUS_SUCCESS;
}

// 执行模型推理
int RunMSLiteModel(OH_AI_ModelHandle model, const std::vector<float> &input_data)
{
    // Set input data for model. 获取模型的输入张量数组结构体
    auto inputs = OH_AI_ModelGetInputs(model);
    if (inputs.handle_num == 0 || inputs.handle_list == nullptr) {
        LOGE("MS_LITE_ERR: Model has no inputs");
        return OH_AI_STATUS_LITE_ERROR;
    }
    auto ret = FillInputTensor(inputs.handle_list[0], input_data);
    if (ret != OH_AI_STATUS_SUCCESS) {
        LOGE("MS_LITE_ERR: RunMSLiteModel set input error");
        return OH_AI_STATUS_LITE_ERROR;
    }
    // Get model output. 获取模型的输出张量数组结构体
    auto outputs = OH_AI_ModelGetOutputs(model);
    // Predict model. 执行模型推理
    auto predict_ret = OH_AI_ModelPredict(model, inputs, &outputs, nullptr, nullptr);
    if (predict_ret != OH_AI_STATUS_SUCCESS) {
        LOGE("MS_LITE_ERR: MSLite Predict error, ret=%{public}d", static_cast<int>(predict_ret));
        return OH_AI_STATUS_LITE_ERROR;
    }
    LOGI("MS_LITE_LOG: Run MSLite model Predict success");
    // Print output tensor data.
    for (size_t i = 0; i < outputs.handle_num; i++) {
        auto tensor = outputs.handle_list[i];
        LOGI("MS_LITE_LOG: Tensor %{public}zu name=%{public}s size=%{public}d",
             i, OH_AI_TensorGetName(tensor), static_cast<int>(OH_AI_TensorGetDataSize(tensor)));
        auto out_data = reinterpret_cast<const float *>(OH_AI_TensorGetData(tensor));
        if (out_data == nullptr) {
            continue;
        }
        std::stringstream outStr;
        for (int j = 0; (j < OH_AI_TensorGetElementNum(tensor)) && (j <= K_NUM_PRINT_OF_OUT_DATA); j++) {
            outStr << out_data[j] << " ";
        }
        LOGI("MS_LITE_LOG: %{public}s", outStr.str().c_str());
    }
    return OH_AI_STATUS_SUCCESS;
}

// 调用以上方法，实现完整的模型推理流程。
static napi_value RunDemo(napi_env env, napi_callback_info info)
{
    // run demo
    napi_value error_ret;
    napi_create_int32(env, -1, &error_ret);

    // 传入数据处理
    size_t argc = 2;
    napi_value argv[2] = {nullptr};
    napi_get_cb_info(env, info, &argc, argv, nullptr, nullptr);
    if (argc < 2) {
        LOGE("MS_LITE_ERR: args count less than 2");
        return error_ret;
    }

    bool isArray = false;
    napi_is_array(env, argv[0], &isArray);
    if (!isArray) {
        LOGE("MS_LITE_ERR: argv[0] is not array");
        return error_ret;
    }

    // 获取数组的长度
    uint32_t length = 0;
    napi_get_array_length(env, argv[0], &length);
    LOGI("MS_LITE_LOG: argv array length=%{public}u", length);
    if (length == 0) {
        LOGE("MS_LITE_ERR: input array is empty");
        return error_ret;
    }

    std::vector<float> input_data;
    input_data.reserve(length);
    double param = 0;
    for (uint32_t i = 0; i < length; i++) {
        napi_value value;
        napi_get_element(env, argv[0], i, &value);
        napi_get_value_double(env, value, &param);
        input_data.push_back(static_cast<float>(param));
    }

    std::stringstream outstr;
    for (size_t i = 0; i < K_NUM_PRINT_OF_OUT_DATA && i < input_data.size(); i++) {
        outstr << input_data[i] << " ";
    }
    LOGI("MS_LITE_LOG: input_data first %{public}zu: %{public}s",
         input_data.size() < K_NUM_PRINT_OF_OUT_DATA ? input_data.size() : K_NUM_PRINT_OF_OUT_DATA,
         outstr.str().c_str());

    // Read model file
    const std::string modelName = "mobilenetv2.ms";
    LOGI("MS_LITE_LOG: Run model: %{public}s", modelName.c_str());

    auto resourcesManager = OH_ResourceManager_InitNativeResourceManager(env, argv[1]);
    if (resourcesManager == nullptr) {
        LOGE("MS_LITE_ERR: Init native resource manager failed");
        return error_ret;
    }

    size_t modelSize = 0;
    void *modelBuffer = ReadModelFile(resourcesManager, modelName, &modelSize);
    if (modelBuffer == nullptr) {
        LOGE("MS_LITE_ERR: Read model failed");
        return error_ret;
    }

    // 失败时内部已释放 modelBuffer 并置空
    auto context = CreateMSLiteContext(&modelBuffer);
    if (context == nullptr) {
        LOGE("MS_LITE_ERR: Build context failed");
        return error_ret;
    }

    // 失败时内部已释放 modelBuffer
    auto model = CreateMSLiteModel(&modelBuffer, modelSize, context);
    if (model == nullptr) {
        OH_AI_ContextDestroy(&context);
        LOGE("MS_LITE_ERR: Build model failed");
        return error_ret;
    }

    int ret = RunMSLiteModel(model, input_data);
    if (ret != OH_AI_STATUS_SUCCESS) {
        OH_AI_ModelDestroy(&model);
        OH_AI_ContextDestroy(&context);
        LOGE("MS_LITE_ERR: RunMSLiteModel failed");
        return error_ret;
    }

    napi_value out_data;
    napi_create_array(env, &out_data);
    auto outputs = OH_AI_ModelGetOutputs(model);
    if (outputs.handle_num > 0 && outputs.handle_list != nullptr) {
        OH_AI_TensorHandle output_0 = outputs.handle_list[0];
        float *output0Data = reinterpret_cast<float *>(OH_AI_TensorGetMutableData(output_0));
        if (output0Data != nullptr) {
            size_t elementNum = static_cast<size_t>(OH_AI_TensorGetElementNum(output_0));
            for (size_t i = 0; i < elementNum; i++) {
                napi_value element;
                napi_create_double(env, static_cast<double>(output0Data[i]), &element);
                napi_set_element(env, out_data, i, element);
            }
        }
    }

    // 释放模型对象与上下文对象（推理完成后及时释放，避免内存占用）
    OH_AI_ModelDestroy(&model);
    OH_AI_ContextDestroy(&context);
    LOGI("MS_LITE_LOG: Exit runDemo");
    return out_data;
}

extern "C" __attribute__((visibility("default"))) napi_value NAPI_Get_abc(napi_env env, napi_callback_info info)
{
    return RunDemo(env, info);
}
