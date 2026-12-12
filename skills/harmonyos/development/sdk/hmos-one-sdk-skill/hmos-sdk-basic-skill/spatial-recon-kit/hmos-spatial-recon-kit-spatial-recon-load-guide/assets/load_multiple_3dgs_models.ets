/**
 * ArkTS示例 - 多个3DGS模型加载
 * 
 * 本示例演示如何在同一场景中加载多个3DGS模型。
 * 注意: 建议不超过5个同时渲染以保证性能。
 */

import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext, Node } from '@kit.ArkGraphics3D';

interface ModelConfig {
  uri: string;
  offset: number;
  position: { x: number; y: number; z: number };
  parentNode?: Node;
}

/**
 * 加载多个3DGS模型的函数
 * 
 * @param scene 目标场景
 * @param modelConfigs 模型配置数组
 * @returns Promise<spatialRender.GSNode[]> 加载的GSNode数组
 */
async function loadMultipleModels(
  scene: Scene,
  modelConfigs: ModelConfig[]
): Promise<spatialRender.GSNode[]> {
  const gsNodes: spatialRender.GSNode[] = [];
  
  for (let i = 0; i < modelConfigs.length; i++) {
    const config = modelConfigs[i];
    console.info(`Loading model ${i + 1}/${modelConfigs.length}: ${config.uri}`);
    
    try {
      // 配置加载参数
      const settings: spatialRender.GSImportSettings = {
        uri: config.uri,
        offset: config.offset
      };
      
      // 确定挂载节点(如果没有指定则挂载到场景根节点)
      const parent = config.parentNode || scene.root;
      
      // 加载模型
      const gsNode = await spatialRender.GSPlugin.loadGSNode(scene, settings, parent);
      
      // 设置模型位置
      gsNode.position = config.position;
      gsNode.visible = true;
      
      gsNodes.push(gsNode);
      console.info(`Model ${i + 1} loaded successfully at position: (${config.position.x}, ${config.position.y}, ${config.position.z})`);
      
    } catch (error) {
      console.error(`Failed to load model ${i + 1}:`, error);
      // 继续加载其他模型,不中断流程
    }
  }
  
  return gsNodes;
}

/**
 * 使用示例
 */
async function exampleLoadMultipleModels(): Promise<void> {
  try {
    // 步骤1: 获取渲染上下文并加载插件
    const renderContext = Scene.getDefaultRenderContext();
    if (!renderContext) {
      throw new Error('RenderContext is null');
    }
    
    await renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    
    // 步骤2: 创建场景
    const scene = await Scene.load();
    if (!scene || !scene.root) {
      throw new Error('Scene creation failed');
    }
    
    // 步骤3: 配置多个模型(建议不超过5个)
    const modelConfigs: ModelConfig[] = [
      {
        uri: 'OhosRawFile://assets/models/model1.glb',
        offset: 0,
        position: { x: -2, y: 0, z: 0 }
      },
      {
        uri: 'OhosRawFile://assets/models/model2.ply',
        offset: 0,
        position: { x: 0, y: 0, z: 0 }
      },
      {
        uri: 'OhosRawFile://assets/models/model3.mp4',
        offset: 0,
        position: { x: 2, y: 0, z: 0 }
      }
    ];
    
    // 步骤4: 批量加载模型
    const gsNodes = await loadMultipleModels(scene, modelConfigs);
    
    console.info(`Successfully loaded ${gsNodes.length} models`);
    
    // 步骤5: 可以对所有模型进行统一操作
    gsNodes.forEach((node, index) => {
      console.info(`Model ${index}: path=${node.path}, visible=${node.visible}`);
    });
    
  } catch (error) {
    console.error('Load multiple models failed:', error);
  }
}