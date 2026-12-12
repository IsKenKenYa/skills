// Vulkan时域AI超分完整示例
// 包含扩展查询、实例创建、渲染命令录制、资源销毁的完整流程
#include <algorithm>
#include <string>
#include <vector>
#include <cstdio>
// 头文件引用：XEngine Vulkan扩展查询接口与时域AI超分接口
#include "xengine/xeg_vulkan_extension.h"
#include "xengine/xeg_vulkan_temporal_upscale.h"
#include <vulkan/vulkan.h>

// XEngine Vulkan时域AI超分封装类
class XEngineVulkanTemporalUpscale {
private:
    VkDevice device;
    VkPhysicalDevice physicalDevice;
    VkCommandBuffer commandBuffer;
    XEG_TemporalUpscale xegTemporalUpscale;  // XEG_TemporalUpscale对象句柄
    
    uint32_t lowResWidth;
    uint32_t lowResHeight;
    uint32_t highResWidth;
    uint32_t highResHeight;
    uint32_t jitterNum;
    uint64_t frameNum;
    
    VkImageView inputImageView;
    VkImageView depthImageView;
    VkImageView motionVectorImageView;
    VkImageView dynamicMaskImageView;
    VkImageView outputImageView;
    
    bool isInitialized;
    
public:
    XEngineVulkanTemporalUpscale(VkDevice dev, VkPhysicalDevice physDev, VkCommandBuffer cmdBuf)
        : device(dev), physicalDevice(physDev), commandBuffer(cmdBuf)
        , xegTemporalUpscale(nullptr)
        , lowResWidth(800), lowResHeight(600)
        , highResWidth(1200), highResHeight(900)
        , jitterNum(8), frameNum(0)
        , inputImageView(VK_NULL_HANDLE)
        , depthImageView(VK_NULL_HANDLE)
        , motionVectorImageView(VK_NULL_HANDLE)
        , dynamicMaskImageView(VK_NULL_HANDLE)
        , outputImageView(VK_NULL_HANDLE)
        , isInitialized(false) {}
    
    // 初始化：扩展查询 -> 创建时域AI超分实例
    bool Initialize() {
        if (!CheckTemporalUpscaleSupport()) {
            printf("Device does not support temporal AI upscale\n");
            return false;
        }
        
        if (!CreateTemporalUpscaleInstance()) {
            printf("Failed to create temporal upscale instance\n");
            return false;
        }
        
        isInitialized = true;
        printf("XEngine Vulkan temporal upscale initialized successfully\n");
        return true;
    }
    
    // 步骤4：录制时域AI超分渲染命令，每帧都需要调用
    void Render() {
        if (!isInitialized) {
            printf("Not initialized, cannot render\n");
            return;
        }
        
        // 定义渲染描述结构体，描述下发时域AI超分渲染命令时的输入信息
        XEG_TemporalUpscaleDescription description;
        SetupDescription(description);
        
        // 录制超分渲染命令（commandBuffer需要是Primary类型）
        HMS_XEG_CmdRenderTemporalUpscale(commandBuffer, xegTemporalUpscale, &description);
        
        // 增加帧计数
        frameNum++;
        
        if (frameNum % 60 == 0) {
            printf("Rendered frame %llu\n", frameNum);
        }
    }
    
    // 步骤5：销毁实例 - 游戏退出时调用HMS_XEG_DestroyTemporalUpscale销毁XEG_TemporalUpscale对象
    void Cleanup() {
        if (xegTemporalUpscale) {
            HMS_XEG_DestroyTemporalUpscale(xegTemporalUpscale);
            xegTemporalUpscale = nullptr;
        }
        
        printf("Cleanup completed\n");
        isInitialized = false;
    }
    
private:
    // 步骤1：查询扩展特性 - 通过HMS_XEG_EnumerateDeviceExtensionProperties查询，仅在支持XEG_TEMPORAL_UPSCALE_EXTENSION_NAME时才可使用
    bool CheckTemporalUpscaleSupport() {
        // 查询XEngine支持的Vulkan扩展列表
        std::vector<std::string> supportedExtensions;
        uint32_t propertyCount = 0;
        
        // 第一次调用：获取扩展数量
        HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &propertyCount, nullptr);
        
        if (propertyCount > 0) {
            // 第二次调用：获取扩展详情
            std::vector<XEG_ExtensionProperties> properties(propertyCount);
            if (HMS_XEG_EnumerateDeviceExtensionProperties(
                physicalDevice, &propertyCount, &properties.front()) == VK_SUCCESS) {
                for (const auto& ext : properties) {
                    supportedExtensions.push_back(ext.extensionName);
                }
            }
        }
        
        // 查询是否支持时域AI超分
        bool isSupported = std::find(
            supportedExtensions.begin(),
            supportedExtensions.end(),
            XEG_TEMPORAL_UPSCALE_EXTENSION_NAME
        ) != supportedExtensions.end();
        
        if (!isSupported) {
            printf("Temporal AI upscale extension not found\n");
            return false;
        }
        
        printf("Temporal AI upscale is supported\n");
        return true;
    }
    
    // 步骤2：创建时域AI超分实例 - 填充XEG_TemporalUpscaleCreateInfo并调用HMS_XEG_CreateTemporalUpscale
    bool CreateTemporalUpscaleInstance() {
        // 设置输出区域
        VkRect2D outputRegion;
        outputRegion.offset.x = 0;
        outputRegion.offset.y = 0;
        outputRegion.extent.width = highResWidth;
        outputRegion.extent.height = highResHeight;
        
        // XEG_TemporalUpscaleCreateInfo为创建XEG_TemporalUpscale对象所需信息
        XEG_TemporalUpscaleCreateInfo createInfo;
        // 指定输入图像的大小，即低分辨率图像的尺寸
        createInfo.inputSize = {lowResWidth, lowResHeight};
        // 指定输出图像的大小，即高分辨率图像的尺寸
        createInfo.outputSize = {highResWidth, highResHeight};
        createInfo.outputRegion = outputRegion;
        // 指定输出图像的颜色格式
        createInfo.outputFormat = VK_FORMAT_R8G8B8A8_UNORM;
        // jitterNum为相机抖动的周期数
        createInfo.jitterNum = jitterNum;
        // 指定了深度值是否反转
        createInfo.isDepthReversed = true;
        
        // 创建实例，返回VK_SUCCESS表示成功
        VkResult result = HMS_XEG_CreateTemporalUpscale(device, &createInfo, &xegTemporalUpscale);
        
        if (result != VK_SUCCESS) {
            printf("Failed to create temporal upscale instance: %d\n", result);
            return false;
        }
        
        printf("Temporal upscale instance created\n");
        return true;
    }
    
    // Halton算法示例：生成[0.0, 1.0]的低差异序列
    float GetHaltonSequence(uint32_t index, uint32_t base) {
        float result = 0.0f;
        float fraction = 1.0f / base;
        
        while (index > 0) {
            result += fraction * (index % base);
            index /= base;
            fraction /= base;
        }
        
        return result;
    }
    
    // 步骤3+4：生成Jitter序列并填充XEG_TemporalUpscaleDescription渲染描述结构体
    void SetupDescription(XEG_TemporalUpscaleDescription& description) {
        // 此处需要保证生成的低差异序列长度与jitterNum保持一致，且在[-0.5, 0.5]的范围内
        float jitterX = GetHaltonSequence((frameNum % jitterNum) + 1, 2) - 0.5f;
        float jitterY = GetHaltonSequence((frameNum % jitterNum) + 1, 3) - 0.5f;
        // lowResWidth与lowResHeight为输入图像的宽度和高度
        jitterX /= static_cast<float>(lowResWidth);
        jitterY /= static_cast<float>(lowResHeight);
        
        // inputImageView为用户创建的超分输入图像的VkImageView
        description.inputImage = inputImageView;
        // depthImageView为用户创建的深度图像的VkImageView
        description.depthImage = depthImageView;
        // motionVectorImageView为用户创建的运动矢量图像的VkImageView
        description.motionVectorImage = motionVectorImageView;
        // dynamicMaskImageView为用户创建的物体动态遮罩图像的VkImageView
        description.dynamicMaskImage = dynamicMaskImageView;
        // outputImageView为用户创建的超分输出图像的VkImageView
        description.outputImage = outputImageView;
        description.jitterX = -jitterX;
        description.jitterY = -jitterY;
        // resetHistory为是否重置历史帧数据，true表示重置，false表示不重置；首帧建议为true
        description.resetHistory = (frameNum == 0) ? true : false;
        // steadyLevel为画面偏向当前帧还是历史帧的平衡程度，取值范围[0.0, 1.0]，此处以0.5为例
        description.steadyLevel = 0.5f;
    }
};

int main() {
    VkDevice device = VK_NULL_HANDLE;
    VkPhysicalDevice physicalDevice = VK_NULL_HANDLE;
    VkCommandBuffer commandBuffer = VK_NULL_HANDLE;
    
    XEngineVulkanTemporalUpscale upscale(device, physicalDevice, commandBuffer);
    
    if (!upscale.Initialize()) {
        printf("Initialization failed\n");
        return -1;
    }
    
    printf("Rendering 100 frames...\n");
    for (int i = 0; i < 100; i++) {
        upscale.Render();
    }
    
    upscale.Cleanup();
    
    printf("Demo completed successfully\n");
    return 0;
}