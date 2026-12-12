/**
 * DSP向量计算 - 向量运算示例
 * 
 * 功能说明：
 * - 计算两个向量的点积
 * - 执行向量减法与标量乘法的组合运算
 * 
 * 使用场景：
 * - 信号相关性分析
 * - 向量相似度计算
 * - 数值序列运算处理
 */

#include <cstdio>
#include <cstdlib>
#include "FASTKit/fast_dsp_common.h"

/**
 * 向量点积计算示例
 */
FAST_ErrorCode example_dot_product() {
    printf("=== 向量点积计算示例 ===\n");
    
    // 定义两个输入向量
    float inputA[] = {1.0f, 2.0f, 3.0f, 4.0f, 5.0f};
    float inputB[] = {0.5f, 1.0f, 1.5f, 2.0f, 2.5f};
    size_t length = sizeof(inputA) / sizeof(float);
    size_t strideA = 1;
    size_t strideB = 1;
    
    // 打印输入数据
    printf("向量A: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", inputA[i]);
    }
    printf("\n");
    
    printf("向量B: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", inputB[i]);
    }
    printf("\n");
    
    // 计算点积
    float dot_product = HMS_FAST_DSP_Dotpr(inputA, strideA, inputB, strideB, length);
    printf("点积结果: %.2f\n", dot_product);
    // 输出: 27.5 (1*0.5 + 2*1.0 + 3*1.5 + 4*2.0 + 5*2.5 = 0.5+2+4.5+8+12.5=27.5)
    
    // 验证结果
    float expected_dot = 1.0f*0.5f + 2.0f*1.0f + 3.0f*1.5f + 4.0f*2.0f + 5.0f*2.5f;
    printf("预期点积: %.2f\n", expected_dot);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 向量减法与乘法组合运算示例
 */
FAST_ErrorCode example_vector_subtraction_multiply() {
    printf("\n=== 向量减法与乘法组合运算示例 ===\n");
    
    // 定义两个输入向量
    float inputA[] = {10.0f, 20.0f, 30.0f, 40.0f, 50.0f};
    float inputB[] = {1.0f, 2.0f, 3.0f, 4.0f, 5.0f};
    float scalar = 2.0f;
    float outputC[5];
    size_t length = 5;
    size_t stride = 1;
    
    // 打印输入数据
    printf("向量A: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", inputA[i]);
    }
    printf("\n");
    
    printf("向量B: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", inputB[i]);
    }
    printf("\n");
    
    printf("标量系数: %.1f\n", scalar);
    
    // 执行向量运算: outputC[i] = (inputA[i] - inputB[i]) * scalar
    HMS_FAST_DSP_Vsbsm(inputA, stride, inputB, stride, scalar, outputC, stride, length);
    
    printf("输出向量C (A-B)*2: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", outputC[i]);
    }
    printf("\n");
    // 输出: 18.0, 36.0, 54.0, 72.0, 90.0
    
    // 验证结果
    printf("验证结果:\n");
    for (size_t i = 0; i < length; ++i) {
        float expected = (inputA[i] - inputB[i]) * scalar;
        printf("  outputC[%zu] = %.1f (预期: %.1f)\n", i, outputC[i], expected);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 双精度版本示例
 */
FAST_ErrorCode example_double_precision_operations() {
    printf("\n=== 双精度向量运算示例 ===\n");
    
    // 定义双精度输入向量
    double inputA[] = {1.5, 2.8, 3.2, 4.9, 5.1};
    double inputB[] = {0.8, 1.5, 2.0, 2.5, 3.0};
    size_t length = sizeof(inputA) / sizeof(double);
    size_t stride = 1;
    
    // 打印输入数据
    printf("向量A(double): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", inputA[i]);
    }
    printf("\n");
    
    printf("向量B(double): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", inputB[i]);
    }
    printf("\n");
    
    // 使用双精度版本API（带D后缀）
    double dot_product = HMS_FAST_DSP_DotprD(inputA, stride, inputB, stride, length);
    printf("点积结果(double): %.4lf\n", dot_product);
    
    // 向量减法与乘法
    double outputC[5];
    double scalar = 1.5;
    HMS_FAST_DSP_VsbsmD(inputA, stride, inputB, stride, scalar, outputC, stride, length);
    
    printf("输出向量C(double): ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", outputC[i]);
    }
    printf("\n");
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 信号相关性分析示例
 */
FAST_ErrorCode example_signal_correlation() {
    printf("\n=== 信号相关性分析示例 ===\n");
    
    // 模拟两个信号序列
    float signalA[] = {1.0f, 0.5f, -0.3f, 0.8f, -0.2f};
    float signalB[] = {0.9f, 0.6f, -0.4f, 0.7f, -0.1f};
    size_t length = sizeof(signalA) / sizeof(float);
    size_t stride = 1;
    
    printf("信号A: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", signalA[i]);
    }
    printf("\n");
    
    printf("信号B: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", signalB[i]);
    }
    printf("\n");
    
    // 计算点积（衡量相关性）
    float correlation = HMS_FAST_DSP_Dotpr(signalA, stride, signalB, stride, length);
    printf("相关性(点积): %.4f\n", correlation);
    
    // 计算信号能量
    float energyA = HMS_FAST_DSP_Svemg(signalA, stride, length);
    float energyB = HMS_FAST_DSP_Svemg(signalB, stride, length);
    printf("信号A能量: %.4f\n", energyA);
    printf("信号B能量: %.4f\n", energyB);
    
    // 计算归一化相关性系数
    float normalized_correlation = correlation / (energyA * energyB);
    printf("归一化相关性系数: %.4f\n", normalized_correlation);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 向量相似度计算示例
 */
FAST_ErrorCode example_vector_similarity() {
    printf("\n=== 向量相似度计算示例 ===\n");
    
    // 定义两个特征向量
    float featureA[] = {2.0f, 3.0f, 1.5f, 4.0f, 2.5f};
    float featureB[] = {2.5f, 3.5f, 1.2f, 3.8f, 2.8f};
    size_t length = sizeof(featureA) / sizeof(float);
    size_t stride = 1;
    
    printf("特征向量A: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", featureA[i]);
    }
    printf("\n");
    
    printf("特征向量B: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", featureB[i]);
    }
    printf("\n");
    
    // 计算点积（相似度指标）
    float similarity = HMS_FAST_DSP_Dotpr(featureA, stride, featureB, stride, length);
    printf("相似度(点积): %.4f\n", similarity);
    
    // 计算向量差的绝对值之和（距离指标）
    float difference[5];
    float scalar = 1.0f;
    HMS_FAST_DSP_Vsbsm(featureA, stride, featureB, stride, scalar, difference, stride, length);
    
    float distance = 0.0f;
    for (size_t i = 0; i < length; ++i) {
        distance += fabs(difference[i]);
    }
    printf("距离(向量差绝对值之和): %.4f\n", distance);
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 主函数
 */
int main() {
    printf("DSP向量计算 - 向量运算示例\n");
    printf("==========================\n\n");
    
    // 执行各个示例
    FAST_ErrorCode result;
    
    result = example_dot_product();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例1执行失败: %d\n", result);
        return -1;
    }
    
    result = example_vector_subtraction_multiply();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例2执行失败: %d\n", result);
        return -1;
    }
    
    result = example_double_precision_operations();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例3执行失败: %d\n", result);
        return -1;
    }
    
    result = example_signal_correlation();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例4执行失败: %d\n", result);
        return -1;
    }
    
    result = example_vector_similarity();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例5执行失败: %d\n", result);
        return -1;
    }
    
    printf("\n所有示例执行成功!\n");
    return 0;
}