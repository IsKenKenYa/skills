/**
 * ArkTS示例 - 带完整错误处理的3DGS模型加载
 * 
 * 本示例演示如何正确处理各种异常情况并提供降级方案。
 */

import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext } from '@kit.ArkGraphics3D';

enum LoadErrorCode {
  SUCCESS = 0,
  RENDER_CONTEXT_NULL = 1001,
  PLUGIN_LOAD_FAILED = 1002,
  SCENE_LOAD_FAILED = 1003,
  MODEL_FILE_NOT_FOUND = 1004,
  MODEL_FORMAT_UNSUPPORTED = 1005,
  MODEL_SIZE_EXCEEDED = 1006,
  GSNODE_LOAD_FAILED = 1007,
  INVALID_PARENT_NODE = 1008,
  INVALID_URI = 1009,
  INVALID_OFFSET = 1010
}

interface LoadResult {
  code: LoadErrorCode;
  message: string;
  gsNode?: spatialRender.GSNode;
  suggestion?: string;
}

/**
 * 验证模型URI格式
 */
function validateModelUri(uri: string): LoadErrorCode {
  if (!uri || uri.trim() === '') {
    return LoadErrorCode.INVALID_URI;
  }
  
  // 检查支持的格式
  const supportedFormats = ['.mp4', '.ply', '.glb'];
  const hasValidFormat = supportedFormats.some(format => uri.toLowerCase().endsWith(format));
  
  if (!hasValidFormat) {
    return LoadErrorCode.MODEL_FORMAT_UNSUPPORTED;
  }
  
  return LoadErrorCode.SUCCESS;
}

/**
 * 验证offset参数
 */
function validateOffset(offset: number): LoadErrorCode {
  if (offset < 0) {
    return LoadErrorCode.INVALID_OFFSET;
  }
  
  // offset不能超过文件大小(假设最大200MB)
  if (offset > 200 * 1024 * 1024) {
    return LoadErrorCode.MODEL_SIZE_EXCEEDED;
  }
  
  return LoadErrorCode.SUCCESS;
}

/**
 * 获取错误消息和建议
 */
function getErrorInfo(code: LoadErrorCode): { message: string; suggestion: string } {
  switch (code) {
    case LoadErrorCode.RENDER_CONTEXT_NULL:
      return {
        message: '渲染上下文未初始化',
        suggestion: '检查Component3D组件是否已正确初始化,确保在UI渲染后调用'
      };
    case LoadErrorCode.PLUGIN_LOAD_FAILED:
      return {
        message: 'GSPlugin插件加载失败',
        suggestion: '确认设备API版本>=6.0.1,检查设备是否支持Spatial Recon Kit功能'
      };
    case LoadErrorCode.SCENE_LOAD_FAILED:
      return {
        message: '场景创建失败',
        suggestion: '检查Scene.load()调用,验证glTF/glb文件路径'
      };
    case LoadErrorCode.MODEL_FILE_NOT_FOUND:
      return {
        message: '模型文件不存在',
        suggestion: '验证uri路径是否正确,检查文件是否在rawfile或沙箱目录中'
      };
    case LoadErrorCode.MODEL_FORMAT_UNSUPPORTED:
      return {
        message: '模型格式不支持',
        suggestion: '仅支持MP4/PLY/GLB格式,转换模型格式后重试'
      };
    case LoadErrorCode.MODEL_SIZE_EXCEEDED:
      return {
        message: '模型文件大小超限(>200MB)',
        suggestion: '建议压缩模型或使用分片加载方案'
      };
    case LoadErrorCode.GSNODE_LOAD_FAILED:
      return {
        message: 'GSNode加载失败',
        suggestion: '检查offset参数是否正确,验证模型数据完整性'
      };
    case LoadErrorCode.INVALID_PARENT_NODE:
      return {
        message: '挂载节点无效',
        suggestion: '确保parent节点是有效的Node对象且存在于场景中'
      };
    case LoadErrorCode.INVALID_URI:
      return {
        message: '模型URI无效',
        suggestion: 'URI不能为空,必须包含文件路径'
      };
    case LoadErrorCode.INVALID_OFFSET:
      return {
        message: 'Offset参数无效',
        suggestion: 'Offset必须>=0且不超过文件大小'
      };
    default:
      return {
        message: '未知错误',
        suggestion: '请查看日志获取详细信息'
      };
  }
}

/**
 * 带完整错误处理的模型加载函数
 * 
 * @param uri 模型URI路径
 * @param offset 数据偏移量(默认0)
 * @returns Promise<LoadResult> 加载结果对象
 */
async function load3DGSModelWithErrorHandling(
  uri: string,
  offset: number = 0
): Promise<LoadResult> {
  try {
    // 步骤1: 参数校验
    const uriValidation = validateModelUri(uri);
    if (uriValidation !== LoadErrorCode.SUCCESS) {
      const errorInfo = getErrorInfo(uriValidation);
      return {
        code: uriValidation,
        message: errorInfo.message,
        suggestion: errorInfo.suggestion
      };
    }
    
    const offsetValidation = validateOffset(offset);
    if (offsetValidation !== LoadErrorCode.SUCCESS) {
      const errorInfo = getErrorInfo(offsetValidation);
      return {
        code: offsetValidation,
        message: errorInfo.message,
        suggestion: errorInfo.suggestion
      };
    }
    
    console.info(`参数校验通过: uri=${uri}, offset=${offset}`);
    
    // 步骤2: 获取渲染上下文
    const renderContext = Scene.getDefaultRenderContext();
    if (!renderContext) {
      const errorInfo = getErrorInfo(LoadErrorCode.RENDER_CONTEXT_NULL);
      return {
        code: LoadErrorCode.RENDER_CONTEXT_NULL,
        message: errorInfo.message,
        suggestion: errorInfo.suggestion
      };
    }
    
    // 步骤3: 加载插件
    const pluginLoaded = await renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    if (!pluginLoaded) {
      const errorInfo = getErrorInfo(LoadErrorCode.PLUGIN_LOAD_FAILED);
      return {
        code: LoadErrorCode.PLUGIN_LOAD_FAILED,
        message: errorInfo.message,
        suggestion: errorInfo.suggestion
      };
    }
    
    console.info('GSPlugin loaded successfully');
    
    // 步骤4: 创建场景
    const scene = await Scene.load();
    if (!scene || !scene.root) {
      const errorInfo = getErrorInfo(LoadErrorCode.SCENE_LOAD_FAILED);
      return {
        code: LoadErrorCode.SCENE_LOAD_FAILED,
        message: errorInfo.message,
        suggestion: errorInfo.suggestion
      };
    }
    
    // 步骤5: 配置加载参数
    const settings: spatialRender.GSImportSettings = { uri, offset };
    
    // 步骤6: 加载模型
    try {
      const gsNode = await spatialRender.GSPlugin.loadGSNode(scene, settings, scene.root);
      
      if (!gsNode) {
        const errorInfo = getErrorInfo(LoadErrorCode.GSNODE_LOAD_FAILED);
        return {
          code: LoadErrorCode.GSNODE_LOAD_FAILED,
          message: errorInfo.message,
          suggestion: errorInfo.suggestion
        };
      }
      
      console.info('3DGS模型加载成功');
      
      return {
        code: LoadErrorCode.SUCCESS,
        message: '模型加载成功',
        gsNode: gsNode
      };
      
    } catch (loadError) {
      const errorMsg = loadError instanceof Error ? loadError.message : String(loadError);
      
      // 根据错误消息判断具体错误类型
      let errorCode = LoadErrorCode.GSNODE_LOAD_FAILED;
      
      if (errorMsg.includes('not found') || errorMsg.includes('不存在')) {
        errorCode = LoadErrorCode.MODEL_FILE_NOT_FOUND;
      } else if (errorMsg.includes('format') || errorMsg.includes('格式')) {
        errorCode = LoadErrorCode.MODEL_FORMAT_UNSUPPORTED;
      } else if (errorMsg.includes('size') || errorMsg.includes('大小')) {
        errorCode = LoadErrorCode.MODEL_SIZE_EXCEEDED;
      } else if (errorMsg.includes('node') || errorMsg.includes('节点')) {
        errorCode = LoadErrorCode.INVALID_PARENT_NODE;
      }
      
      const errorInfo = getErrorInfo(errorCode);
      return {
        code: errorCode,
        message: `${errorInfo.message} - ${errorMsg}`,
        suggestion: errorInfo.suggestion
      };
    }
    
  } catch (systemError) {
    const errorMsg = systemError instanceof Error ? systemError.message : String(systemError);
    console.error('System error:', errorMsg);
    
    return {
      code: LoadErrorCode.GSNODE_LOAD_FAILED,
      message: `系统错误: ${errorMsg}`,
      suggestion: '请检查系统日志并联系技术支持'
    };
  }
}

/**
 * 使用示例
 */
async function exampleLoadWithErrorHandling(): Promise<void> {
  const result = await load3DGSModelWithErrorHandling(
    'OhosRawFile://assets/models/test.glb',
    0
  );
  
  if (result.code === LoadErrorCode.SUCCESS && result.gsNode) {
    console.info('✓ 模型加载成功');
    console.info('GSNode path:', result.gsNode.path);
    
    // 后续操作
    result.gsNode.position = { x: 0, y: 0, z: 0 };
    result.gsNode.visible = true;
    
  } else {
    console.error(`✗ 错误[${result.code}]: ${result.message}`);
    console.warn(`建议: ${result.suggestion}`);
    
    // 降级处理
    if (result.code === LoadErrorCode.RENDER_CONTEXT_NULL) {
      console.warn('降级方案: 等待UI渲染完成后再尝试加载');
    } else if (result.code === LoadErrorCode.MODEL_FORMAT_UNSUPPORTED) {
      console.warn('降级方案: 使用转换工具将模型转为GLB格式');
    } else if (result.code === LoadErrorCode.MODEL_SIZE_EXCEEDED) {
      console.warn('降级方案: 使用低精度模型或分片加载');
    }
  }
}