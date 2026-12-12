#include <string>
#include <vector>
#include <algorithm>
#include <xengine/xeg_vulkan_extension.h>
#include <xengine/xeg_vulkan_spatial_upscale.h>
#include <vulkan/vulkan.h>

class VulkanSpatialUpscaler {
private:
    bool m_supported;
    VkDevice m_device;
    VkPhysicalDevice m_physicalDevice;
    XEG_SpatialUpscale m_xegSpatialUpscale;
    uint32_t m_renderWidth;
    uint32_t m_renderHeight;
    uint32_t m_upscaleWidth;
    uint32_t m_upscaleHeight;
    VkImageView m_inputImageView;
    VkImageView m_outputImageView;
    
public:
    VulkanSpatialUpscaler(VkDevice device, VkPhysicalDevice physicalDevice,
                          uint32_t renderWidth, uint32_t renderHeight,
                          uint32_t upscaleWidth, uint32_t upscaleHeight)
        : m_device(device), m_physicalDevice(physicalDevice),
          m_renderWidth(renderWidth), m_renderHeight(renderHeight),
          m_upscaleWidth(upscaleWidth), m_upscaleHeight(upscaleHeight),
          m_xegSpatialUpscale(VK_NULL_HANDLE),
          m_inputImageView(VK_NULL_HANDLE), m_outputImageView(VK_NULL_HANDLE) {
        
        m_supported = checkExtensionSupport();
        
        if (m_supported) {
            createUpscaleInstance();
        }
    }
    
    ~VulkanSpatialUpscaler() {
        cleanupResources();
    }
    
    // 使用此头文件接口前必须通过 HMS_XEG_EnumerateDeviceExtensionProperties 查询 XEG_SPATIAL_UPSCALE_EXTENSION_NAME 扩展可用,不支持时需降级处理
    bool checkExtensionSupport() {
        std::vector<std::string> supportedExtensions;
        uint32_t propertyCount = 0;
        
        VkResult result = HMS_XEG_EnumerateDeviceExtensionProperties(m_physicalDevice, 
                                                                       &propertyCount, nullptr);
        
        if (result != VK_SUCCESS || propertyCount == 0) {
            printf("Warning: Failed to enumerate device extension properties\n");
            return false;
        }
        
        std::vector<XEG_ExtensionProperties> properties(propertyCount);
        result = HMS_XEG_EnumerateDeviceExtensionProperties(m_physicalDevice, 
                                                             &propertyCount, &properties.front());
        
        if (result == VK_SUCCESS) {
            for (const auto& ext : properties) {
                supportedExtensions.push_back(ext.extensionName);
            }
        }
        
        bool supported = std::find(supportedExtensions.begin(), supportedExtensions.end(),
                                    XEG_SPATIAL_UPSCALE_EXTENSION_NAME) != supportedExtensions.end();
        
        if (!supported) {
            printf("Warning: XEG_SPATIAL_UPSCALE_EXTENSION_NAME not supported\n");
        }
        
        return supported;
    }
    
    // 创建超分实例: device 必须是已通过 vkCreateDevice 创建的有效 VkDevice,传入 VK_NULL_HANDLE 会创建失败并返回错误码
    void createUpscaleInstance() {
        VkRect2D srcRect2D = {};
        srcRect2D.offset.x = 0;
        srcRect2D.offset.y = 0;
        srcRect2D.extent.width = m_renderWidth;
        srcRect2D.extent.height = m_renderHeight;
        
        VkRect2D dstRect2D = {};
        dstRect2D.offset.x = 0;
        dstRect2D.offset.y = 0;
        dstRect2D.extent.width = m_upscaleWidth;
        dstRect2D.extent.height = m_upscaleHeight;
        
        // XEG_SpatialUpscaleCreateInfo 各字段建议按名称赋值; inputSize/outputSize 必须与输入/输出 VkImageView 的图像尺寸一致,否则会导致超分失败或程序崩溃
        XEG_SpatialUpscaleCreateInfo createInfo = {};
        createInfo.format = VK_FORMAT_R8G8B8A8_UNORM; // 超分输入图像的格式
        createInfo.sharpness = 0.3f; // 超分的锐化参数,建议取值范围 [0, 1],不同风格图像需调整,过高会出现大量噪点
        createInfo.outputSize = dstRect2D.extent; // 超分输出图像的尺寸,必须与超分结果 VkImageView 的尺寸一致
        createInfo.inputRegion = srcRect2D; // 超分输入图像的采样区域,区域参数必须大于0且小于等于图像尺寸
        createInfo.outputRegion = dstRect2D; // 超分输出图像的绘制区域,区域参数必须大于0且小于等于图像尺寸
        createInfo.inputSize = srcRect2D.extent; // 超分输入图像的尺寸,必须与超分输入图像 VkImageView 的尺寸一致
        
        VkResult result = HMS_XEG_CreateSpatialUpscale(m_device, &createInfo, &m_xegSpatialUpscale); // 创建 XEG_SpatialUpscale 对象
        
        if (result != VK_SUCCESS) {
            printf("Error: Failed to create spatial upscale instance: %d\n", result);
            m_xegSpatialUpscale = VK_NULL_HANDLE;
        }
    }
    
    // 执行空域GPU超分渲染命令: inputImage/outputImage 需为有效的 VkImageView,否则会出现未定义行为; 命令缓冲必须提交到 vkQueueSubmit
    void performUpscale(VkCommandBuffer cmdBuff, 
                        VkImageView inputImageView, VkImageView outputImageView) {
        if (!m_supported || m_xegSpatialUpscale == VK_NULL_HANDLE) {
            printf("Warning: Upscale not supported or instance not created, using fallback\n");
            return;
        }
        
        m_inputImageView = inputImageView;
        m_outputImageView = outputImageView;
        
        // XEG_SpatialUpscaleDescription 描述下发空域GPU超分渲染命令时需要的图像信息
        XEG_SpatialUpscaleDescription description = {};
        description.inputImage = inputImageView; // 超分输入图像的 VkImageView,需为有效值
        description.outputImage = outputImageView; // 超分输出图像的 VkImageView,需为有效值
        
        HMS_XEG_CmdRenderSpatialUpscale(cmdBuff, m_xegSpatialUpscale, &description); // 执行空域GPU超分渲染命令
    }
    
    bool isSupported() const { return m_supported; }
    XEG_SpatialUpscale getInstance() const { return m_xegSpatialUpscale; }
    
private:
    // Vulkan 模式需在退出时销毁超分实例
    void cleanupResources() {
        if (m_xegSpatialUpscale != VK_NULL_HANDLE) {
            HMS_XEG_DestroySpatialUpscale(m_xegSpatialUpscale); // 销毁 XEG_SpatialUpscale 对象
            m_xegSpatialUpscale = VK_NULL_HANDLE;
        }
    }
};

int main() {
    VkDevice device = VK_NULL_HANDLE;
    VkPhysicalDevice physicalDevice = VK_NULL_HANDLE;
    
    uint32_t renderWidth = 800;
    uint32_t renderHeight = 600;
    uint32_t upscaleWidth = 1200;
    uint32_t upscaleHeight = 900;
    
    VulkanSpatialUpscaler upscaler(device, physicalDevice, 
                                    renderWidth, renderHeight, 
                                    upscaleWidth, upscaleHeight);
    
    if (!upscaler.isSupported()) {
        printf("Using fallback upscale mode\n");
        return 0;
    }
    
    VkCommandBuffer cmdBuff = VK_NULL_HANDLE;
    VkImageView inputImageView = VK_NULL_HANDLE;
    VkImageView outputImageView = VK_NULL_HANDLE;
    
    upscaler.performUpscale(cmdBuff, inputImageView, outputImageView);
    
    printf("Upscale command recorded: %ux%u -> %ux%u\n",
           renderWidth, renderHeight, upscaleWidth, upscaleHeight);
    
    return 0;
}