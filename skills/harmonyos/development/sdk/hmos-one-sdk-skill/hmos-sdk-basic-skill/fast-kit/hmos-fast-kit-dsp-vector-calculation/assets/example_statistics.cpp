/**
 * DSP向量计算 - 统计计算示例
 * 
 * 功能说明：
 * - 计算向量总和
 * - 计算向量绝对值之和（L1范数）
 * - 计算向量绝对值均值
 * 
 * 使用场景：
 * - 传感器数据统计分析
 * - 音频信号能量计算
 * - 数值序列统计特征提取
 */

#include <cstdio>
#include <cstdlib>
#include <cmath>
#include "FASTKit/fast_dsp_common.h"

/**
 * 向量求和示例
 */
FAST_ErrorCode example_vector_sum() {
    printf("=== 向量求和示例 ===\n");
    
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", input[i]);
    }
    printf("\n");
    
    // 计算向量总和
    float sum = HMS_FAST_DSP_Sve(input, stride, length);
    printf("向量总和: %.2f\n", sum);  // 输出: 3.0 (1-2+3-4+5=3)
    
    // 验证结果
    float expected_sum = 1.0f - 2.0f + 3.0f - 4.0f + 5.0f;
    printf("预期总和: %.2f\n", expected_sum);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 绝对值之和（L1范数）示例
 */
FAST_ErrorCode example_absolute_sum() {
    printf("\n=== 绝对值之和示例(L1范数) ===\n");
    
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", input[i]);
    }
    printf("\n");
    
    // 计算绝对值之和（L1范数）
    float sum_abs = HMS_FAST_DSP_Svemg(input, stride, length);
    printf("绝对值之和(L1范数): %.2f\n", sum_abs);  // 输出: 15.0 (|1|+|2|+|3|+|4|+|5|=15)
    
    // 验证结果
    float expected_sum_abs = fabs(1.0f) + fabs(-2.0f) + fabs(3.0f) + fabs(-4.0f) + fabs(5.0f);
    printf("预期绝对值之和: %.2f\n", expected_sum_abs);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 绝对值均值示例
 */
FAST_ErrorCode example_absolute_mean() {
    printf("\n=== 绝对值均值示例 ===\n");
    
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", input[i]);
    }
    printf("\n");
    
    // 计算绝对值均值
    float mean_abs = HMS_FAST_DSP_Meamgv(input, stride, length);
    printf("绝对值均值: %.2f\n", mean_abs);  // 输出: 3.0 (15/5=3)
    
    // 验证结果
    float sum_abs = fabs(1.0f) + fabs(-2.0f) + fabs(3.0f) + fabs(-4.0f) + fabs(5.0f);
    float expected_mean_abs = sum_abs / length;
    printf("预期绝对值均值: %.2f\n", expected_mean_abs);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 双精度版本示例
 */
FAST_ErrorCode example_double_precision_stats() {
    printf("\n=== 双精度统计计算示例 ===\n");
    
    // 定义双精度输入向量
    double input[] = {1.5, -2.8, 3.2, -4.9, 5.1, -1.2, 2.3};
    size_t length = sizeof(input) / sizeof(double);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量(double): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", input[i]);
    }
    printf("\n");
    
    // 使用双精度版本API（带D后缀）
    double sum = HMS_FAST_DSP_SveD(input, stride, length);
    printf("向量总和(double): %.4lf\n", sum);
    
    double sum_abs = HMS_FAST_DSP_SvemgD(input, stride, length);
    printf("绝对值之和(double): %.4lf\n", sum_abs);
    
    double mean_abs = HMS_FAST_DSP_MeamgvD(input, stride, length);
    printf("绝对值均值(double): %.4lf\n", mean_abs);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 音频信号能量计算示例
 */
FAST_ErrorCode example_audio_energy() {
    printf("\n=== 音频信号能量计算示例 ===\n");
    
    // 模拟音频采样数据（PCM格式）
    float audio_samples[] = {
        0.5f, -0.3f, 0.8f, -0.6f, 0.2f,
        0.7f, -0.4f, 0.9f, -0.5f, 0.3f,
        0.6f, -0.2f, 0.4f, -0.7f, 0.1f
    };
    size_t length = sizeof(audio_samples) / sizeof(float);
    size_t stride = 1;
    
    printf("音频采样数据(15个样本): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", audio_samples[i]);
    }
    printf("\n");
    
    // 计算音频能量（绝对值之和）
    float energy = HMS_FAST_DSP_Svemg(audio_samples, stride, length);
    printf("音频能量(绝对值之和): %.2f\n", energy);
    
    // 计算平均振幅
    float avg_amplitude = HMS_FAST_DSP_Meamgv(audio_samples, stride, length);
    printf("平均振幅: %.2f\n", avg_amplitude);
    
    // 找出最大振幅
    float max_amplitude = HMS_FAST_DSP_Maxmgv(audio_samples, stride, length);
    printf("最大振幅: %.2f\n", max_amplitude);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 传感器数据分析示例
 */
FAST_ErrorCode example_sensor_analysis() {
    printf("\n=== 传感器数据分析示例 ===\n");
    
    // 模拟温度传感器数据（摄氏度）
    float temp_data[] = {23.5f, 24.2f, 25.1f, 24.8f, 23.9f, 25.3f, 24.5f};
    size_t length = sizeof(temp_data) / sizeof(float);
    size_t stride = 1;
    
    printf("温度传感器数据(摄氏度): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", temp_data[i]);
    }
    printf("\n");
    
    // 计算平均温度
    float sum_temp = HMS_FAST_DSP_Sve(temp_data, stride, length);
    float avg_temp = sum_temp / length;
    printf("平均温度: %.2f°C\n", avg_temp);
    
    // 计算温度波动（绝对值均值）
    float fluctuation = HMS_FAST_DSP_Meamgv(temp_data, stride, length);
    printf("温度波动指标: %.2f\n", fluctuation);
    
    // 找出最高温度及其位置
    float max_temp = 0.0f;
    size_t max_index = 0;
    HMS_FAST_DSP_Maxvi(temp_data, stride, length, &max_temp, &max_index);
    printf("最高温度: %.2f°C (位置: %zu)\n", max_temp, max_index);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 主函数
 */
int main() {
    printf("DSP向量计算 - 统计计算示例\n");
    printf("==========================\n\n");
    
    // 执行各个示例
    FAST_ErrorCode result;
    
    result = example_vector_sum();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例1执行失败: %d\n", result);
        return -1;
    }
    
    result = example_absolute_sum();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例2执行失败: %d\n", result);
        return -1;
    }
    
    result = example_absolute_mean();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例3执行失败: %d\n", result);
        return -1;
    }
    
    result = example_double_precision_stats();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例4执行失败: %d\n", result);
        return -1;
    }
    
    result = example_audio_energy();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例5执行失败: %d\n", result);
        return -1;
    }
    
    result = example_sensor_analysis();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例6执行失败: %d\n", result);
        return -1;
    }
    
    printf("\n所有示例执行成功!\n");
    return 0;
}