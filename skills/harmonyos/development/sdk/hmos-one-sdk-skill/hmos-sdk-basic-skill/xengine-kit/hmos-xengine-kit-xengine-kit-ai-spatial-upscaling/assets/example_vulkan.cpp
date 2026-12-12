#include <string>
#include <vector>
#include <algorithm>
#include <xengine/xeg_vulkan_extension.h>
#include <xengine/xeg_vulkan_neural_upscale.h>
#include <hilog/log.h>
#include <vulkan/vulkan.h>

#define LOG_TAG "XEngineAIUpscaleVulkan"
#define LOG_DOMAIN 0x0001

class XEngineNeuralUpscaleVulkan {
public:
    XEngineNeuralUpscaleVulkan() 
        : m_renderWidth(800)
        , m_renderHeight(600)
        , m_upscaleWidth(1200)
        , m_upscaleHeight(900)
        , m_device(VK_NULL_HANDLE)
        , m_physicalDevice(VK_NULL_HANDLE)
        , m_commandBuffer(VK_NULL_HANDLE)
        , m_inputImageView(VK_NULL_HANDLE)
        , m_outputImageView(VK_NULL_HANDLE)
        , m_neuralUpscale(nullptr)
        , m_initialized(false) {}
    
    ~XEngineNeuralUpscaleVulkan() {
        Cleanup();
    }

    bool Initialize(VkPhysicalDevice physicalDevice, VkDevice device, VkCommandBuffer commandBuffer) {
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Initialize XEngine Neural Upscale Vulkan");

        m_physicalDevice = physicalDevice;
        m_device = device;
        m_commandBuffer = commandBuffer;

        if (!CheckExtensionSupport()) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Neural upscale extension not supported");
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Neural upscale extension is supported");

        if (!CreateUpscaleInstance()) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create upscale instance");
            return false;
        }

        m_initialized = true;
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "XEngine Neural Upscale Vulkan initialized successfully");
        return true;
    }

    bool ExecuteUpscale(float sharpness = 0.5f) {
        if (!m_initialized) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Not initialized");
            return false;
        }

        if (m_inputImageView == VK_NULL_HANDLE || m_outputImageView == VK_NULL_HANDLE) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Input or output image view is null");
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Execute neural upscale rendering: sharpness=%f", sharpness);

        // 调用 HMS_XEG_CmdRenderNeuralUpscale 接口下发超分,每帧都需要调用
        XEG_NeuralUpscaleDescription description;
        description.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_DESCRIPTION;
        description.pNext = nullptr;
        description.inputImage = m_inputImageView; // 超分输入图像的 VkImageView
        description.outputImage = m_outputImageView; // 超分输出图像的 VkImageView
        description.sharpness = sharpness; // 超分锐化参数,建议范围 [0, 1]

        VkResult result = HMS_XEG_CmdRenderNeuralUpscale(m_commandBuffer, m_neuralUpscale, &description); // 执行空域AI超分渲染命令
        if (result != VK_SUCCESS) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Neural upscale rendering failed: %d", result);
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Neural upscale rendering completed successfully");
        return true;
    }

    void Cleanup() {
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Cleanup resources");

        if (m_neuralUpscale != nullptr) {
            HMS_XEG_DestroyNeuralUpscale(m_neuralUpscale); // 销毁 XEG_NeuralUpscale 对象
            m_neuralUpscale = nullptr;
        }

        m_initialized = false;
        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Cleanup completed");
    }

    void SetImageViews(VkImageView inputImageView, VkImageView outputImageView) {
        m_inputImageView = inputImageView;
        m_outputImageView = outputImageView;
    }

    bool IsInitialized() const { return m_initialized; }

private:
    // 查询XEngine支持的Vulkan扩展列表,只有在支持 XEG_NEURAL_UPSCALE_EXTENSION_NAME 扩展时才可以使用空域AI超分的相关接口
    bool CheckExtensionSupport() {
        std::vector<std::string> supportedExtensions;
        uint32_t propertyCount = 0;

        VkResult result = HMS_XEG_EnumerateDeviceExtensionProperties(m_physicalDevice, &propertyCount, nullptr);
        if (result != VK_SUCCESS || propertyCount == 0) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to enumerate extension count: %d", result);
            return false;
        }

        std::vector<XEG_ExtensionProperties> properties(propertyCount);
        result = HMS_XEG_EnumerateDeviceExtensionProperties(m_physicalDevice, &propertyCount, &properties.front());
        if (result == VK_SUCCESS) {
            for (const auto& ext : properties) {
                supportedExtensions.push_back(ext.extensionName);
                OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Supported extension: %s", ext.extensionName);
            }
        }

        bool found = std::find(supportedExtensions.begin(), supportedExtensions.end(), 
                              XEG_NEURAL_UPSCALE_EXTENSION_NAME) != supportedExtensions.end();
        return found;
    }

    // 创建超分实例: 前置校验确认Vulkan逻辑设备已初始化、inputSize/outputSize参数合法、outputFormat支持VK_FORMAT_R8G8B8A8_UNORM
    bool CreateUpscaleInstance() {
        VkRect2D srcRect2D;
        srcRect2D.offset.x = 0;
        srcRect2D.offset.y = 0;
        srcRect2D.extent.width = m_renderWidth;
        srcRect2D.extent.height = m_renderHeight;

        VkRect2D dstRect2D;
        dstRect2D.offset.x = 0;
        dstRect2D.offset.y = 0;
        dstRect2D.extent.width = m_upscaleWidth;
        dstRect2D.extent.height = m_upscaleHeight;

        // XEG_NeuralUpscaleCreateInfo: inputRegion/outputRegion为输入输出纹理区域, inputSize/outputSize为输入输出图像尺寸
        XEG_NeuralUpscaleCreateInfo createInfo;
        createInfo.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_CREATE_INFO;
        createInfo.pNext = nullptr;
        createInfo.inputRegion = srcRect2D; // 超分输入纹理区域
        createInfo.outputRegion = dstRect2D; // 超分输出纹理区域
        createInfo.inputSize = srcRect2D.extent; // 超分输入图像尺寸
        createInfo.outputSize = dstRect2D.extent; // 超分输出图像尺寸
        createInfo.outputFormat = VK_FORMAT_R8G8B8A8_UNORM; // 超分输出图像格式
        
        VkResult result = HMS_XEG_CreateNeuralUpscale(m_device, &createInfo, &m_neuralUpscale); // 创建 XEG_NeuralUpscale 对象
        if (result != VK_SUCCESS) {
            OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Failed to create neural upscale instance: %d", result);
            return false;
        }

        OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Neural upscale instance created successfully");
        return true;
    }

private:
    uint32_t m_renderWidth;
    uint32_t m_renderHeight;
    uint32_t m_upscaleWidth;
    uint32_t m_upscaleHeight;

    VkPhysicalDevice m_physicalDevice;
    VkDevice m_device;
    VkCommandBuffer m_commandBuffer;
    VkImageView m_inputImageView;
    VkImageView m_outputImageView;

    XEG_NeuralUpscale m_neuralUpscale;

    bool m_initialized;
};

int main() {
    OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "XEngine Neural Upscale Vulkan Demo");

    VkPhysicalDevice physicalDevice = VK_NULL_HANDLE;
    VkDevice device = VK_NULL_HANDLE;
    VkCommandBuffer commandBuffer = VK_NULL_HANDLE;
    VkImageView inputImageView = VK_NULL_HANDLE;
    VkImageView outputImageView = VK_NULL_HANDLE;

    XEngineNeuralUpscaleVulkan upscale;

    if (!upscale.Initialize(physicalDevice, device, commandBuffer)) {
        OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Initialization failed");
        return -1;
    }

    upscale.SetImageViews(inputImageView, outputImageView);

    if (!upscale.ExecuteUpscale(0.5f)) {
        OH_LOG_ERROR(LOG_DOMAIN, LOG_TAG, "Upscale execution failed");
        return -1;
    }

    upscale.Cleanup();

    OH_LOG_INFO(LOG_DOMAIN, LOG_TAG, "Demo completed successfully");
    return 0;
}