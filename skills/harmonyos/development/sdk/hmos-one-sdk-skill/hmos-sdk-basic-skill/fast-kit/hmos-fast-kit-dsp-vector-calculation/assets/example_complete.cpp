/**
 * DSP向量计算 - 完整综合示例
 * 
 * 功能说明：
 * - 整合所有DSP向量计算功能
 * - 展示完整的实际应用场景
 * - 包含错误处理和参数校验
 * 
 * 使用场景：
 * - 完整的DSP数据处理流程
 * - 多功能组合应用
 * - 实际项目代码参考
 */

#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include "FASTKit/fast_dsp_common.h"

/**
 * 参数校验函数
 */
bool validate_parameters(const float* input, size_t length, size_t stride) {
    if (input == nullptr) {
        printf("错误: 输入指针为NULL\n");
        return false;
    }
    
    if (length == 0) {
        printf("错误: 向量长度为0\n");
        return false;
    }
    
    if (stride == 0) {
        printf("错误: 步长为0\n");
        return false;
    }
    
    return true;
}

/**
 * 完整的传感器数据处理示例
 */
FAST_ErrorCode complete_sensor_processing() {
    printf("=== 完整传感器数据处理示例 ===\n");
    
    // 模拟温度和湿度传感器数据
    float temp_data[] = {23.5f, 24.2f, 25.1f, 24.8f, 23.9f, 25.3f, 24.5f, 26.1f, 23.8f, 24.7f};
    float humidity_data[] = {45.2f, 46.8f, 43.5f, 47.1f, 44.3f, 48.2f, 45.9f, 42.8f, 46.5f, 44.1f};
    size_t length = sizeof(temp_data) / sizeof(float);
    size_t stride = 1;
    
    printf("温度数据(°C): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", temp_data[i]);
    }
    printf("\n");
    
    printf("湿度数据(%): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", humidity_data[i]);
    }
    printf("\n");
    
    // 参数校验
    if (!validate_parameters(temp_data, length, stride) || 
        !validate_parameters(humidity_data, length, stride)) {
        return FAST_ERROR_CODE_ILLEGAL_INPUT;
    }
    
    // 1. 温度数据分析
    printf("\n温度数据分析:\n");
    
    float temp_sum = HMS_FAST_DSP_Sve(temp_data, stride, length);
    float temp_avg = temp_sum / length;
    printf("  平均温度: %.2f°C\n", temp_avg);
    
    float temp_max = 0.0f;
    size_t temp_max_idx = 0;
    HMS_FAST_DSP_Maxvi(temp_data, stride, length, &temp_max, &temp_max_idx);
    printf("  最高温度: %.2f°C (位置: %zu)\n", temp_max, temp_max_idx);
    
    float temp_fluctuation = HMS_FAST_DSP_Meamgv(temp_data, stride, length);
    printf("  温度波动指标: %.2f\n", temp_fluctuation);
    
    // 2. 湿度数据分析
    printf("\n湿度数据分析:\n");
    
    float humidity_sum = HMS_FAST_DSP_Sve(humidity_data, stride, length);
    float humidity_avg = humidity_sum / length;
    printf("  平均湿度: %.2f%%\n", humidity_avg);
    
    float humidity_max = 0.0f;
    size_t humidity_max_idx = 0;
    HMS_FAST_DSP_Maxvi(humidity_data, stride, length, &humidity_max, &humidity_max_idx);
    printf("  最高湿度: %.2f%% (位置: %zu)\n", humidity_max, humidity_max_idx);
    
    // 3. 温湿度相关性分析
    printf("\n温湿度相关性分析:\n");
    
    float correlation = HMS_FAST_DSP_Dotpr(temp_data, stride, humidity_data, stride, length);
    printf("  温湿度相关性(点积): %.4f\n", correlation);
    
    float temp_energy = HMS_FAST_DSP_Svemg(temp_data, stride, length);
    float humidity_energy = HMS_FAST_DSP_Svemg(humidity_data, stride, length);
    float normalized_correlation = correlation / sqrt(temp_energy * humidity_energy);
    printf("  归一化相关性: %.4f\n", normalized_correlation);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 音频信号完整处理示例
 */
FAST_ErrorCode complete_audio_processing() {
    printf("\n=== 完整音频信号处理示例 ===\n");
    
    // 模拟音频PCM数据（实部和虚部）
    float audio_real[] = {0.5f, 0.3f, 0.8f, 0.6f, 0.2f, 0.7f, 0.4f, 0.9f};
    float audio_imag[] = {0.1f, 0.2f, 0.15f, 0.25f, 0.05f, 0.18f, 0.12f, 0.22f};
    size_t length = sizeof(audio_real) / sizeof(float);
    
    printf("音频信号实部: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", audio_real[i]);
    }
    printf("\n");
    
    printf("音频信号虚部: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", audio_imag[i]);
    }
    printf("\n");
    
    // 1. 将分离格式转为交错格式
    printf("\n格式转换:\n");
    
    FAST_SplitComplex split_input = {
        .real = audio_real,
        .imag = audio_imag
    };
    
    float interleaved_audio[16];
    HMS_FAST_DSP_Ztoc(&split_input, 1, interleaved_audio, 1, length);
    
    printf("交错格式音频数据: ");
    for (size_t i = 0; i < length * 2; ++i) {
        printf("%.2f ", interleaved_audio[i]);
    }
    printf("\n");
    
    // 2. 计算音频能量
    printf("\n音频能量分析:\n");
    
    float real_energy = HMS_FAST_DSP_Svemg(audio_real, 1, length);
    float imag_energy = HMS_FAST_DSP_Svemg(audio_imag, 1, length);
    float total_energy = real_energy + imag_energy;
    
    printf("  实部能量: %.4f\n", real_energy);
    printf("  虚部能量: %.4f\n", imag_energy);
    printf("  总能量: %.4f\n", total_energy);
    
    // 3. 找出最大振幅
    printf("\n最大振幅分析:\n");
    
    float real_max_mag = HMS_FAST_DSP_Maxmgv(audio_real, 1, length);
    float imag_max_mag = HMS_FAST_DSP_Maxmgv(audio_imag, 1, length);
    
    printf("  实部最大幅值: %.4f\n", real_max_mag);
    printf("  虚部最大幅值: %.4f\n", imag_max_mag);
    
    float real_max_val = 0.0f;
    size_t real_max_idx = 0;
    HMS_FAST_DSP_Maxvi(audio_real, 1, length, &real_max_val, &real_max_idx);
    printf("  实部最大值: %.4f (位置: %zu)\n", real_max_val, real_max_idx);
    
    // 4. 计算平均振幅
    printf("\n平均振幅分析:\n");
    
    float real_mean_mag = HMS_FAST_DSP_Meamgv(audio_real, 1, length);
    float imag_mean_mag = HMS_FAST_DSP_Meamgv(audio_imag, 1, length);
    
    printf("  实部平均幅值: %.4f\n", real_mean_mag);
    printf("  虚部平均幅值: %.4f\n", imag_mean_mag);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 大数据处理示例（分批处理）
 */
FAST_ErrorCode complete_large_data_processing() {
    printf("\n=== 大数据处理示例(分批处理) ===\n");
    
    // 模拟大数据（100万个元素）
    const size_t large_length = 1000000;
    std::vector<float> large_data(large_length);
    
    // 填充随机数据（示例）
    for (size_t i = 0; i < large_length; ++i) {
        large_data[i] = static_cast<float>(rand()) / RAND_MAX * 10.0f;
    }
    
    printf("大数据长度: %zu 个元素\n", large_length);
    
    // 分批处理（每批10万个元素）
    const size_t batch_size = 100000;
    size_t stride = 1;
    
    float total_sum = 0.0f;
    float total_abs_sum = 0.0f;
    float overall_max = 0.0f;
    size_t overall_max_idx = 0;
    
    printf("开始分批处理...\n");
    
    size_t batch_count = 0;
    for (size_t i = 0; i < large_length; i += batch_size) {
        size_t current_batch_size = std::min(batch_size, large_length - i);
        
        // 计算当前批次的统计值
        float batch_sum = HMS_FAST_DSP_Sve(&large_data[i], stride, current_batch_size);
        float batch_abs_sum = HMS_FAST_DSP_Svemg(&large_data[i], stride, current_batch_size);
        float batch_max_val = 0.0f;
        size_t batch_max_idx = 0;
        HMS_FAST_DSP_Maxvi(&large_data[i], stride, current_batch_size, 
                          &batch_max_val, &batch_max_idx);
        
        // 累加结果
        total_sum += batch_sum;
        total_abs_sum += batch_abs_sum;
        
        // 更新全局最大值
        if (batch_max_val > overall_max) {
            overall_max = batch_max_val;
            overall_max_idx = i + batch_max_idx;
        }
        
        batch_count++;
        
        // 每10个批次输出进度
        if (batch_count % 10 == 0) {
            printf("已处理 %zu 个批次 (%zu 个元素)\n", 
                   batch_count, i + current_batch_size);
        }
    }
    
    printf("\n大数据统计结果:\n");
    printf("  总和: %.4f\n", total_sum);
    printf("  绝对值之和(L1范数): %.4f\n", total_abs_sum);
    printf("  平均值: %.4f\n", total_sum / large_length);
    printf("  平均绝对值: %.4f\n", total_abs_sum / large_length);
    printf("  最大值: %.4f (位置: %zu)\n", overall_max, overall_max_idx);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 完整的错误处理示例
 */
FAST_ErrorCode complete_error_handling() {
    printf("\n=== 完整错误处理示例 ===\n");
    
    // 测试各种错误场景
    printf("测试错误场景:\n");
    
    // 1. NULL指针测试
    printf("\n1. NULL指针测试:\n");
    float* null_ptr = nullptr;
    float result = HMS_FAST_DSP_Sve(null_ptr, 1, 10);
    printf("  NULL指针调用结果: %.2f (可能为未定义值)\n", result);
    printf("  建议: 调用前检查指针有效性\n");
    
    // 2. 非法长度测试
    printf("\n2. 非法长度测试:\n");
    float valid_data[] = {1.0f, 2.0f, 3.0f};
    result = HMS_FAST_DSP_Sve(valid_data, 1, 0);
    printf("  长度=0调用结果: %.2f (可能为未定义值)\n", result);
    printf("  建议: 调用前检查length>0\n");
    
    // 3. 非法步长测试
    printf("\n3. 非法步长测试:\n");
    result = HMS_FAST_DSP_Sve(valid_data, 0, 3);
    printf("  步长=0调用结果: %.2f (可能为未定义值)\n", result);
    printf("  建议: 调用前检查stride>0\n");
    
    // 4. 正确的错误处理示例
    printf("\n4. 正确的错误处理示例:\n");
    
    // 定义安全的调用函数
    auto safe_maxmgv = [](const float* input, size_t stride, size_t length) {
        if (input == nullptr) {
            printf("    错误: 输入指针为NULL\n");
            return -1.0f;
        }
        if (stride == 0) {
            printf("    错误: 步长为0\n");
            return -1.0f;
        }
        if (length == 0) {
            printf("    错误: 长度为0\n");
            return -1.0f;
        }
        
        return HMS_FAST_DSP_Maxmgv(input, stride, length);
    };
    
    // 测试安全调用
    float safe_result = safe_maxmgv(valid_data, 1, 3);
    printf("  安全调用结果: %.2f\n", safe_result);
    
    safe_result = safe_maxmgv(nullptr, 1, 3);
    printf("  安全调用(NULL指针): %.2f (返回错误值)\n", safe_result);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 主函数
 */
int main() {
    printf("DSP向量计算 - 完整综合示例\n");
    printf("==========================\n\n");
    
    FAST_ErrorCode result;
    
    // 执行完整示例
    result = complete_sensor_processing();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("传感器处理示例失败: %d\n", result);
        return -1;
    }
    
    result = complete_audio_processing();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("音频处理示例失败: %d\n", result);
        return -1;
    }
    
    result = complete_large_data_processing();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("大数据处理示例失败: %d\n", result);
        return -1;
    }
    
    result = complete_error_handling();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("错误处理示例失败: %d\n", result);
        return -1;
    }
    
    printf("\n所有完整示例执行成功!\n");
    printf("\n总结:\n");
    printf("1. 参数校验是必要的，避免未定义行为\n");
    printf("2. 分批处理可以有效处理大数据\n");
    printf("3. DSP向量计算API适用于传感器、音频等多种场景\n");
    printf("4. 双精度版本提供更高精度\n");
    printf("5. 复数格式转换支持FFT等算法\n");
    
    return 0;
}