/**
 * DSP向量计算 - 最大值查找示例
 * 
 * 功能说明：
 * - 查找向量中的最大幅值（绝对值）
 * - 查找向量中的最大值及其索引
 * 
 * 使用场景：
 * - 传感器数据峰值检测
 * - 音频信号最大值分析
 * - 数值序列极值查找
 */

#include <cstdio>
#include <cstdlib>
#include "FASTKit/fast_dsp_common.h"

/**
 * 查找向量最大幅值示例
 */
FAST_ErrorCode example_max_magnitude() {
    printf("=== 最大幅值查找示例 ===\n");
    
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;  // 连续存储
    
    // 打印输入数据
    printf("输入向量: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", input[i]);
    }
    printf("\n");
    
    // 计算最大幅值（绝对值最大值）
    float max_magnitude = HMS_FAST_DSP_Maxmgv(input, stride, length);
    printf("最大幅值: %.2f\n", max_magnitude);  // 输出: 5.0
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 查找最大值及其索引示例
 */
FAST_ErrorCode example_max_value_with_index() {
    printf("\n=== 最大值及其索引查找示例 ===\n");
    
    // 定义输入向量
    float input[] = {1.0f, -2.0f, 3.0f, -4.0f, 5.0f, 2.5f, -1.0f};
    size_t length = sizeof(input) / sizeof(float);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", input[i]);
    }
    printf("\n");
    
    // 查找最大值及其索引
    float max_value = 0.0f;
    size_t max_index = 0;
    HMS_FAST_DSP_Maxvi(input, stride, length, &max_value, &max_index);
    
    printf("最大值: %.2f, 索引: %zu\n", max_value, max_index);
    // 输出: 最大值: 5.00, 索引: 4
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 双精度版本示例
 */
FAST_ErrorCode example_double_precision() {
    printf("\n=== 双精度版本示例 ===\n");
    
    // 定义双精度输入向量
    double input[] = {1.5, -2.8, 3.2, -4.9, 5.1};
    size_t length = sizeof(input) / sizeof(double);
    size_t stride = 1;
    
    // 打印输入数据
    printf("输入向量(double): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", input[i]);
    }
    printf("\n");
    
    // 使用双精度版本API（带D后缀）
    double max_magnitude = HMS_FAST_DSP_MaxmgvD(input, stride, length);
    printf("最大幅值(double): %.4lf\n", max_magnitude);
    
    double max_value = 0.0;
    size_t max_index = 0;
    HMS_FAST_DSP_MaxviD(input, stride, length, &max_value, &max_index);
    printf("最大值(double): %.4lf, 索引: %zu\n", max_value, max_index);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 非连续存储示例（stride访问）
 */
FAST_ErrorCode example_strided_access() {
    printf("\n=== 非连续存储示例 ===\n");
    
    // 定义交错存储的复数数据 (real, imag, real, imag...)
    float interleaved[] = {1.0f, 10.0f, 2.0f, 20.0f, 3.0f, 30.0f, 4.0f, 40.0f, 5.0f, 50.0f};
    size_t length = 5;  // 5个实数值
    size_t stride = 2;  // 步长为2，跳过虚部
    
    printf("交错存储数据(复数): ");
    for (size_t i = 0; i < 10; ++i) {
        printf("%.1f ", interleaved[i]);
    }
    printf("\n");
    
    // 计算实部向量的最大幅值（stride=2访问实部）
    float max_real_magnitude = HMS_FAST_DSP_Maxmgv(interleaved, stride, length);
    printf("实部最大幅值: %.2f\n", max_real_magnitude);  // 输出: 5.0
    
    // 计算虚部向量的最大幅值（从索引1开始，stride=2）
    float max_imag_magnitude = HMS_FAST_DSP_Maxmgv(&interleaved[1], stride, length);
    printf("虚部最大幅值: %.2f\n", max_imag_magnitude);  // 输出: 50.0
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 主函数
 */
int main() {
    printf("DSP向量计算 - 最大值查找示例\n");
    printf("==============================\n\n");
    
    // 执行各个示例
    FAST_ErrorCode result;
    
    result = example_max_magnitude();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例1执行失败: %d\n", result);
        return -1;
    }
    
    result = example_max_value_with_index();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例2执行失败: %d\n", result);
        return -1;
    }
    
    result = example_double_precision();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例3执行失败: %d\n", result);
        return -1;
    }
    
    result = example_strided_access();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例4执行失败: %d\n", result);
        return -1;
    }
    
    printf("\n所有示例执行成功!\n");
    return 0;
}