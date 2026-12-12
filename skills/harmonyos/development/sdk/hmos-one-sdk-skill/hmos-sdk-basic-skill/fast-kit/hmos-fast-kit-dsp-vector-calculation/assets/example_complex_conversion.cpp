/**
 * DSP向量计算 - 复数格式转换示例
 * 
 * 功能说明：
 * - 交错复数格式转分离复数格式
 * - 分离复数格式转交错复数格式
 * 
 * 使用场景：
 * - FFT算法数据准备
 * - 复数信号处理
 * - DSP算法数据格式转换
 */

#include <cstdio>
#include <cstdlib>
#include "FASTKit/fast_dsp_common.h"

/**
 * 交错格式转分离格式示例
 */
FAST_ErrorCode example_interleaved_to_split() {
    printf("=== 交错格式转分离格式示例 ===\n");
    
    // 定义交错格式复数输入 (real, imag, real, imag...)
    float interleaved[] = {1.0f, 2.0f, 3.0f, 4.0f, 5.0f, 6.0f};
    size_t length = 3;  // 3个复数
    
    printf("交错格式输入(real,imag,real,imag...): ");
    for (size_t i = 0; i < length * 2; ++i) {
        printf("%.1f ", interleaved[i]);
    }
    printf("\n");
    
    // 准备分离格式输出数组
    float real_array[3];
    float imag_array[3];
    
    // 初始化分离复数结构体
    FAST_SplitComplex split_output = {
        .real = real_array,
        .imag = imag_array
    };
    
    size_t stride_input = 1;
    size_t stride_output = 1;
    
    // 执行转换
    HMS_FAST_DSP_Ctoz(interleaved, stride_input, &split_output, stride_output, length);
    
    printf("分离格式输出:\n");
    printf("  实部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", real_array[i]);
    }
    printf("\n");
    
    printf("  虚部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", imag_array[i]);
    }
    printf("\n");
    
    printf("  复数形式:\n");
    for (size_t i = 0; i < length; ++i) {
        printf("    Complex[%zu] = %.1f + %.1fi\n", i, real_array[i], imag_array[i]);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 分离格式转交错格式示例
 */
FAST_ErrorCode example_split_to_interleaved() {
    printf("\n=== 分离格式转交错格式示例 ===\n");
    
    // 定义分离格式输入
    float real_array[] = {1.0f, 3.0f, 5.0f};
    float imag_array[] = {2.0f, 4.0f, 6.0f};
    size_t length = 3;
    
    printf("分离格式输入:\n");
    printf("  实部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", real_array[i]);
    }
    printf("\n");
    
    printf("  虚部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", imag_array[i]);
    }
    printf("\n");
    
    // 初始化分离复数结构体
    FAST_SplitComplex split_input = {
        .real = real_array,
        .imag = imag_array
    };
    
    // 准备交错格式输出数组
    float interleaved_output[6];
    
    size_t stride_input = 1;
    size_t stride_output = 1;
    
    // 执行转换
    HMS_FAST_DSP_Ztoc(&split_input, stride_input, interleaved_output, stride_output, length);
    
    printf("交错格式输出(real,imag,real,imag...): ");
    for (size_t i = 0; i < length * 2; ++i) {
        printf("%.1f ", interleaved_output[i]);
    }
    printf("\n");
    
    printf("  复数形式:\n");
    for (size_t i = 0; i < length; ++i) {
        printf("    Complex[%zu] = %.1f + %.1fi\n", i, 
               interleaved_output[i * 2], interleaved_output[i * 2 + 1]);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 双精度版本示例
 */
FAST_ErrorCode example_double_precision_complex() {
    printf("\n=== 双精度复数格式转换示例 ===\n");
    
    // 定义双精度交错格式输入
    double interleaved[] = {1.5, 2.8, 3.2, 4.9, 5.1, 6.3};
    size_t length = 3;  // 3个复数
    
    printf("交错格式输入(double): ");
    for (size_t i = 0; i < length * 2; ++i) {
        printf("%.2f ", interleaved[i]);
    }
    printf("\n");
    
    // 准备分离格式输出数组
    double real_array[3];
    double imag_array[3];
    
    // 初始化分离复数结构体
    FAST_SplitComplexD split_output = {
        .real = real_array,
        .imag = imag_array
    };
    
    size_t stride_input = 1;
    size_t stride_output = 1;
    
    // 使用双精度版本API（带D后缀）
    HMS_FAST_DSP_CtozD(interleaved, stride_input, &split_output, stride_output, length);
    
    printf("分离格式输出(double):\n");
    printf("  实部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", real_array[i]);
    }
    printf("\n");
    
    printf("  虚部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.2f ", imag_array[i]);
    }
    printf("\n");
    
    // 转换回交错格式
    double interleaved_output[6];
    HMS_FAST_DSP_ZtocD(&split_output, stride_output, interleaved_output, stride_input, length);
    
    printf("转换回交错格式(double): ");
    for (size_t i = 0; i < length * 2; ++i) {
        printf("%.2f ", interleaved_output[i]);
    }
    printf("\n");
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * FFT数据准备示例
 */
FAST_ErrorCode example_fft_preparation() {
    printf("\n=== FFT数据准备示例 ===\n");
    
    // FFT算法通常需要分离格式的复数数据
    // 模拟时域信号（交错格式）
    float time_signal[] = {
        1.0f, 0.0f,   // 复数1: 1+0i
        2.0f, 0.5f,   // 复数2: 2+0.5i
        3.0f, -0.5f,  // 复数3: 3-0.5i
        4.0f, 0.0f    // 复数4: 4+0i
    };
    size_t length = 4;  // 4个复数
    
    printf("时域信号(交错格式):\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  Signal[%zu] = %.1f + %.1fi\n", i, 
               time_signal[i * 2], time_signal[i * 2 + 1]);
    }
    
    // 转换为分离格式（FFT输入格式）
    float real_array[4];
    float imag_array[4];
    
    FAST_SplitComplex split_format = {
        .real = real_array,
        .imag = imag_array
    };
    
    HMS_FAST_DSP_Ctoz(time_signal, 1, &split_format, 1, length);
    
    printf("\nFFT输入数据(分离格式):\n");
    printf("  实部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", real_array[i]);
    }
    printf("\n");
    
    printf("  虚部数组: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", imag_array[i]);
    }
    printf("\n");
    
    // 假设经过FFT处理后（这里仅演示格式转换）
    printf("\nFFT输出数据(仍为分离格式):\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  FFT[%zu] = %.1f + %.1fi\n", i, real_array[i], imag_array[i]);
    }
    
    // 转换回交错格式便于显示
    float freq_signal[8];
    HMS_FAST_DSP_Ztoc(&split_format, 1, freq_signal, 1, length);
    
    printf("\n频域信号(交错格式):\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  Frequency[%zu] = %.1f + %.1fi\n", i, 
               freq_signal[i * 2], freq_signal[i * 2 + 1]);
    }
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 步长访问示例
 */
FAST_ErrorCode example_stride_access() {
    printf("\n=== 步长访问示例 ===\n");
    
    // 定义较大的交错格式数据
    float large_interleaved[] = {
        1.0f, 10.0f, 2.0f, 20.0f, 3.0f, 30.0f,
        4.0f, 40.0f, 5.0f, 50.0f, 6.0f, 60.0f
    };
    size_t length = 6;  // 6个复数
    
    printf("大型交错格式数据(6个复数):\n");
    for (size_t i = 0; i < length; ++i) {
        printf("  Complex[%zu] = %.1f + %.1fi\n", i, 
               large_interleaved[i * 2], large_interleaved[i * 2 + 1]);
    }
    
    // 准备输出数组
    float real_array[6];
    float imag_array[6];
    
    FAST_SplitComplex split_output = {
        .real = real_array,
        .imag = imag_array
    };
    
    // 使用stride=1转换
    HMS_FAST_DSP_Ctoz(large_interleaved, 1, &split_output, 1, length);
    
    printf("\n分离格式输出:\n");
    printf("  实部: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", real_array[i]);
    }
    printf("\n");
    
    printf("  虚部: ");
    for (size_t i = 0; i < length; ++i) {
        printf("%.1f ", imag_array[i]);
    }
    printf("\n");
    
    return FAST_ERROR_CODE_SUCCESS;
}

/**
 * 主函数
 */
int main() {
    printf("DSP向量计算 - 复数格式转换示例\n");
    printf("==============================\n\n");
    
    // 执行各个示例
    FAST_ErrorCode result;
    
    result = example_interleaved_to_split();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例1执行失败: %d\n", result);
        return -1;
    }
    
    result = example_split_to_interleaved();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例2执行失败: %d\n", result);
        return -1;
    }
    
    result = example_double_precision_complex();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例3执行失败: %d\n", result);
        return -1;
    }
    
    result = example_fft_preparation();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例4执行失败: %d\n", result);
        return -1;
    }
    
    result = example_stride_access();
    if (result != FAST_ERROR_CODE_SUCCESS) {
        printf("示例5执行失败: %d\n", result);
        return -1;
    }
    
    printf("\n所有示例执行成功!\n");
    return 0;
}