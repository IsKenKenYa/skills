// Halton算法实现 - 用于生成相机抖动(Jitter)序列的工具函数
// 时域AI超分利用相机的抖动获取不同位置的采样信息，推荐使用Halton算法生成Jitter序列
#include <cstdio>
#include <cstdint>

class HaltonSequence {
public:
    // Halton序列生成函数，使用Halton算法生成一个[0.0, 1.0]的低差异序列
    static float Generate(uint32_t index, uint32_t base) {
        float result = 0.0f;
        float fraction = 1.0f / base;
        
        while (index > 0) {
            result += fraction * (index % base);
            index /= base;
            fraction /= base;
        }
        
        return result;
    }
    
    // 生成Jitter值（范围[-0.5, 0.5]），保证低差异序列长度与count保持一致
    static void GenerateSequence(uint32_t count, uint32_t baseX, uint32_t baseY,
                                  float* jitterX, float* jitterY) {
        for (uint32_t i = 0; i < count; i++) {
            jitterX[i] = Generate(i + 1, baseX) - 0.5f;
            jitterY[i] = Generate(i + 1, baseY) - 0.5f;
        }
    }
    
    static void PrintSequence(uint32_t count, uint32_t baseX, uint32_t baseY) {
        printf("Halton Sequence (base %u, %u) for %u samples:\n", baseX, baseY, count);
        printf("Index |    X     |    Y     | X[-0.5,0.5] | Y[-0.5,0.5]\n");
        printf("------|----------|----------|-------------|------------\n");
        
        for (uint32_t i = 0; i < count; i++) {
            float x = Generate(i + 1, baseX);
            float y = Generate(i + 1, baseY);
            float xNorm = x - 0.5f;
            float yNorm = y - 0.5f;
            
            printf("%5u | %.6f | %.6f |   %.6f  |   %.6f\n",
                   i + 1, x, y, xNorm, yNorm);
        }
    }
};

// 相机抖动计算器：当前帧数每帧+1，用于确定当前帧使用的Jitter值，使Jitter值在jitterNum范围内轮转
class JitterCalculator {
private:
    uint32_t jitterNum;
    uint32_t lowResWidth;
    uint32_t lowResHeight;
    uint64_t currentFrame;
    
public:
    JitterCalculator(uint32_t num, uint32_t width, uint32_t height)
        : jitterNum(num), lowResWidth(width), lowResHeight(height), currentFrame(0) {}
    
    // 生成Jitter值（范围[-0.5, 0.5]），再除以输入图像分辨率转换到UV坐标系
    void Calculate(float& jitterX, float& jitterY) {
        // 此处需要保证生成的低差异序列长度与jitterNum保持一致，且在[-0.5, 0.5]的范围内
        jitterX = HaltonSequence::Generate((currentFrame % jitterNum) + 1, 2) - 0.5f;
        jitterY = HaltonSequence::Generate((currentFrame % jitterNum) + 1, 3) - 0.5f;
        
        // 转换到UV坐标系
        jitterX /= static_cast<float>(lowResWidth);
        jitterY /= static_cast<float>(lowResHeight);
        
        currentFrame++;
    }
    
    void CalculateNDC(float& jitterXNDC, float& jitterYNDC) {
        Calculate(jitterXNDC, jitterYNDC);
        jitterXNDC *= -0.5f;
        jitterYNDC *= -0.5f;
    }
    
    void Reset() {
        currentFrame = 0;
    }
    
    uint64_t GetCurrentFrame() const {
        return currentFrame;
    }
};

int main() {
    printf("=== Halton Sequence Demo ===\n\n");
    
    printf("Standard Halton sequence (base 2 and 3) for 16 samples:\n");
    HaltonSequence::PrintSequence(16, 2, 3);
    
    printf("\n=== Jitter Calculator Demo ===\n\n");
    
    JitterCalculator calculator(8, 800, 600);
    
    printf("Calculating jitter for 10 frames (800x600 resolution, jitterNum=8):\n");
    printf("Frame |   JitterX   |   JitterY   | JitterX(NDC) | JitterY(NDC)\n");
    printf("------|-------------|-------------|--------------|-------------\n");
    
    for (int i = 0; i < 10; i++) {
        float jitterX, jitterY;
        float jitterXNDC, jitterYNDC;
        
        calculator.Calculate(jitterX, jitterY);
        jitterXNDC = -0.5f * jitterX;
        jitterYNDC = -0.5f * jitterY;
        
        printf("%5llu |   %.6f  |   %.6f  |   %.6f   |   %.6f\n",
               calculator.GetCurrentFrame(),
               jitterX, jitterY,
               jitterXNDC, jitterYNDC);
        
        calculator.Reset();
        calculator.Calculate(jitterX, jitterY);
    }
    
    printf("\n=== Verification Tests ===\n\n");
    
    printf("Testing Halton sequence properties:\n");
    
    float sumX = 0.0f, sumY = 0.0f;
    uint32_t testCount = 1000;
    
    for (uint32_t i = 0; i < testCount; i++) {
        sumX += HaltonSequence::Generate(i + 1, 2);
        sumY += HaltonSequence::Generate(i + 1, 3);
    }
    
    float avgX = sumX / testCount;
    float avgY = sumY / testCount;
    
    printf("Average values for %u samples:\n", testCount);
    printf("  Base 2: %.6f (expected ~0.5)\n", avgX);
    printf("  Base 3: %.6f (expected ~0.5)\n", avgY);
    
    printf("\nChecking range [-0.5, 0.5] for normalized sequence:\n");
    bool allInRange = true;
    for (uint32_t i = 0; i < testCount; i++) {
        float x = HaltonSequence::Generate(i + 1, 2) - 0.5f;
        float y = HaltonSequence::Generate(i + 1, 3) - 0.5f;
        
        if (x < -0.5f || x > 0.5f || y < -0.5f || y > 0.5f) {
            allInRange = false;
            printf("  ERROR: Index %u out of range: x=%.6f, y=%.6f\n", i + 1, x, y);
        }
    }
    
    if (allInRange) {
        printf("  All %u samples are in range [-0.5, 0.5] ✓\n", testCount);
    }
    
    printf("\nDemo completed successfully\n");
    return 0;
}