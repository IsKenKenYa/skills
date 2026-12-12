#include <string>
#include <vector>
#include <algorithm>
#include <xengine/xeg_vulkan_extension.h>
#include <xengine/xeg_vulkan_neural_upscale.h>
#include <vulkan/vulkan.h>

enum VulkanNeuralUpscaleError {
    SUCCESS = 0,
    ERROR_EXTENSION_QUERY_FAILED = 1001,
    ERROR_EXTENSION_NOT_SUPPORTED = 1002,
    ERROR_NEURAL_UPSCALE_CREATE_FAILED = 1008,
    ERROR_NEURAL_UPSCALE_RENDER_FAILED = 1009,
    ERROR_INVALID_PARAMETER = 1010
};

class VulkanNeuralUpscaler {
private:
    VkPhysicalDevice physicalDevice;
    VkDevice device;
    XEG_NeuralUpscale xegNeuralUpscale;
    
    uint32_t renderWidth;
    uint32_t renderHeight;
    uint32_t upscaleWidth;
    uint32_t upscaleHeight;
    
    bool extensionSupported;

public:
    VulkanNeuralUpscaler(VkPhysicalDevice physDev, VkDevice dev,
                         uint32_t renderW, uint32_t renderH,
                         uint32_t upscaleW, uint32_t upscaleH)
        : physicalDevice(physDev), device(dev),
          renderWidth(renderW), renderHeight(renderH),
          upscaleWidth(upscaleW), upscaleHeight(upscaleH),
          xegNeuralUpscale(nullptr), extensionSupported(false) {
    }
    
    ~VulkanNeuralUpscaler() {
        cleanup();
    }

    VulkanNeuralUpscaleError initialize() {
        VulkanNeuralUpscaleError error = queryExtension();
        if (error != SUCCESS) {
            return error;
        }
        
        error = createUpscaleInstance();
        if (error != SUCCESS) {
            return error;
        }
        
        return SUCCESS;
    }

    // 查询XEngine支持的Vulkan扩展列表,只有在支持 XEG_NEURAL_UPSCALE_EXTENSION_NAME 扩展时才可以使用空域AI超分的相关接口
    VulkanNeuralUpscaleError queryExtension() {
        std::vector<std::string> supportedExtensions;
        uint32_t pPropertyCount;
        
        HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount, nullptr);
        
        if (pPropertyCount > 0) {
            std::vector<XEG_ExtensionProperties> pProperties(pPropertyCount);
            
            if (HMS_XEG_EnumerateDeviceExtensionProperties(physicalDevice, &pPropertyCount, &pProperties.front()) == VK_SUCCESS) {
                for (auto ext : pProperties) {
                    supportedExtensions.push_back(ext.extensionName);
                }
            }
        }
        
        if (std::find(supportedExtensions.begin(), supportedExtensions.end(),
                      XEG_NEURAL_UPSCALE_EXTENSION_NAME) == supportedExtensions.end()) {
            return ERROR_EXTENSION_NOT_SUPPORTED;
        }
        
        extensionSupported = true;
        return SUCCESS;
    }

    // 创建超分实例: 前置校验确认Vulkan逻辑设备已初始化、inputSize/outputSize参数合法、outputFormat支持VK_FORMAT_R8G8B8A8_UNORM
    VulkanNeuralUpscaleError createUpscaleInstance() {
        VkRect2D srcRect2D;
        srcRect2D.offset.x = 0;
        srcRect2D.offset.y = 0;
        srcRect2D.extent.width = renderWidth;
        srcRect2D.extent.height = renderHeight;
        
        VkRect2D dstRect2D;
        dstRect2D.offset.x = 0;
        dstRect2D.offset.y = 0;
        dstRect2D.extent.width = upscaleWidth;
        dstRect2D.extent.height = upscaleHeight;
        
        // XEG_NeuralUpscaleCreateInfo: inputRegion/outputRegion为输入输出纹理区域, inputSize/outputSize为输入输出图像尺寸
        XEG_NeuralUpscaleCreateInfo createInfo;
        createInfo.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_CREATE_INFO;
        createInfo.pNext = nullptr;
        createInfo.inputRegion = srcRect2D; // 超分输入纹理区域
        createInfo.outputRegion = dstRect2D; // 超分输出纹理区域
        createInfo.inputSize = srcRect2D.extent; // 超分输入图像尺寸
        createInfo.outputSize = dstRect2D.extent; // 超分输出图像尺寸
        createInfo.outputFormat = VK_FORMAT_R8G8B8A8_UNORM; // 超分输出图像格式
        
        VkResult result = HMS_XEG_CreateNeuralUpscale(device, &createInfo, &xegNeuralUpscale); // 创建 XEG_NeuralUpscale 对象
        if (result != VK_SUCCESS) {
            return ERROR_NEURAL_UPSCALE_CREATE_FAILED;
        }
        
        return SUCCESS;
    }

    VulkanNeuralUpscaleError renderUpscale(VkCommandBuffer cmdBuff,
                                           VkImageView inputImageView,
                                           VkImageView outputImageView,
                                           float sharpness = 0.5f) {
        // 调用 HMS_XEG_CmdRenderNeuralUpscale 接口下发超分,每帧都需要调用
        XEG_NeuralUpscaleDescription description;
        description.sType = XEG_STRUCTURE_TYPE_NEURAL_UPSCALE_DESCRIPTION;
        description.pNext = nullptr;
        description.inputImage = inputImageView; // 超分输入图像的 VkImageView
        description.outputImage = outputImageView; // 超分输出图像的 VkImageView
        description.sharpness = sharpness; // 超分锐化参数,建议范围 [0, 1]
        
        VkResult res = HMS_XEG_CmdRenderNeuralUpscale(cmdBuff, xegNeuralUpscale, &description); // 执行空域AI超分渲染命令
        if (res != VK_SUCCESS) {
            return ERROR_NEURAL_UPSCALE_RENDER_FAILED;
        }
        
        return SUCCESS;
    }

    void cleanup() {
        if (xegNeuralUpscale != nullptr) {
            HMS_XEG_DestroyNeuralUpscale(xegNeuralUpscale); // 销毁 XEG_NeuralUpscale 对象
            xegNeuralUpscale = nullptr;
        }
    }
};

int main() {
    VkPhysicalDevice physicalDevice = VK_NULL_HANDLE;
    VkDevice device = VK_NULL_HANDLE;
    VkCommandBuffer cmdBuff = VK_NULL_HANDLE;
    VkImageView inputImageView = VK_NULL_HANDLE;
    VkImageView outputImageView = VK_NULL_HANDLE;
    
    uint32_t renderWidth = 800;
    uint32_t renderHeight = 600;
    uint32_t upscaleWidth = 1200;
    uint32_t upscaleHeight = 900;
    
    VulkanNeuralUpscaler upscaler(physicalDevice, device,
                                   renderWidth, renderHeight,
                                   upscaleWidth, upscaleHeight);
    
    VulkanNeuralUpscaleError error = upscaler.initialize();
    if (error != SUCCESS) {
        printf("Initialization failed with error code: %d\n", error);
        return -1;
    }
    
    error = upscaler.renderUpscale(cmdBuff, inputImageView, outputImageView, 0.5f);
    if (error != SUCCESS) {
        printf("Render upscale failed with error code: %d\n", error);
        return -1;
    }
    
    printf("Vulkan neural upscale completed successfully\n");
    
    return 0;
}