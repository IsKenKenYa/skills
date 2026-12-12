/**
 * 3DGS模型加载完整示例代码
 * 本示例展示如何加载MP4/PLY/GLB格式的3DGS模型到HarmonyOS 3D场景
 */

import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext, Camera, Light, LightType, SceneNodeParameters } from '@kit.ArkGraphics3D';
import { Component } from '@kit.ArkUI';

/**
 * 3DGS模型加载器类
 * 提供完整的3DGS模型加载和管理功能
 */
export class GSModelLoader {
  private renderContext: RenderContext | null = null;
  private scene: Scene | null = null;
  private gsNode: spatialRender.GSNode | null = null;
  private pluginLoaded: boolean = false;

  /**
   * 初始化3DGS加载环境
   * @returns Promise<boolean> 初始化是否成功
   */
  async initialize(): Promise<boolean> {
    console.info('[GSModelLoader] 开始初始化3DGS环境');

    // 步骤1：获取渲染上下文
    this.renderContext = Scene.getDefaultRenderContext();
    if (this.renderContext === null) {
      console.error('[GSModelLoader] RenderContext获取失败');
      return false;
    }
    console.info('[GSModelLoader] RenderContext获取成功');

    // 步骤2：加载Spatial Recon Kit插件
    try {
      this.pluginLoaded = await this.renderContext.loadPlugin(
        spatialRender.GSPlugin.PLUGIN_ID
      );
      if (!this.pluginLoaded) {
        console.error('[GSModelLoader] 插件加载失败');
        return false;
      }
      console.info('[GSModelLoader] Spatial Recon Kit插件加载成功');
    } catch (error) {
      console.error('[GSModelLoader] 插件加载异常:', error);
      return false;
    }

    // 步骤3：创建3D场景
    try {
      this.scene = await Scene.load();
      if (this.scene === null) {
        console.error('[GSModelLoader] 场景创建失败');
        return false;
      }
      console.info('[GSModelLoader] 3D场景创建成功');
    } catch (error) {
      console.error('[GSModelLoader] 场景加载异常:', error);
      return false;
    }

    return true;
  }

  /**
   * 加载3DGS模型
   * @param modelUri 模型文件URI路径（OhosRawFile://或沙箱绝对路径）
   * @param offset 数据偏移量（默认0）
   * @param parentNode 父节点（可选，默认挂载到场景根节点）
   * @returns Promise<spatialRender.GSNode | null> 返回GSNode或null
   */
  async loadModel(
    modelUri: string,
    offset: number = 0,
    parentNode?: any
  ): Promise<spatialRender.GSNode | null> {
    console.info('[GSModelLoader] 开始加载模型:', modelUri);

    // 前置校验
    if (!this.pluginLoaded || this.scene === null) {
      console.error('[GSModelLoader] 环境未初始化，请先调用initialize()');
      return null;
    }

    // 验证模型格式
    const supportedFormats = ['.mp4', '.ply', '.glb'];
    const isFormatValid = supportedFormats.some(format => 
      modelUri.toLowerCase().endsWith(format)
    );
    if (!isFormatValid) {
      console.error('[GSModelLoader] 不支持的模型格式，仅支持MP4/PLY/GLB');
      return null;
    }

    // 配置加载参数
    const gsImportSettings: spatialRender.GSImportSettings = {
      uri: modelUri,
      offset: offset
    };

    // 加载3DGS节点
    try {
      const parent = parentNode || this.scene.root;
      this.gsNode = await spatialRender.GSPlugin.loadGSNode(
        this.scene,
        gsImportSettings,
        parent
      );

      console.info('[GSModelLoader] 模型加载成功');
      console.info('[GSModelLoader] 模型URI:', modelUri);
      console.info('[GSModelLoader] 偏移量:', offset);

      return this.gsNode;
    } catch (error) {
      console.error('[GSModelLoader] 模型加载失败:', error);
      
      // 错误分类处理
      if (error instanceof Error) {
        if (error.message.includes('file not found') || error.message.includes('File not found')) {
          console.error('[GSModelLoader] 文件不存在，请检查URI路径');
        } else if (error.message.includes('invalid format') || error.message.includes('Invalid format')) {
          console.error('[GSModelLoader] 模型格式错误或文件损坏');
        } else if (error.message.includes('offset') || error.message.includes('Offset')) {
          console.error('[GSModelLoader] 偏移量参数错误');
        }
      }
      
      return null;
    }
  }

  /**
   * 获取当前加载的GSNode
   * @returns spatialRender.GSNode | null
   */
  getGSNode(): spatialRender.GSNode | null {
    return this.gsNode;
  }

  /**
   * 获取当前场景
   * @returns Scene | null
   */
  getScene(): Scene | null {
    return this.scene;
  }

  /**
   * 销毁资源
   */
  destroy(): void {
    if (this.scene) {
      this.scene.destroy();
      this.scene = null;
    }
    this.gsNode = null;
    this.renderContext = null;
    this.pluginLoaded = false;
    console.info('[GSModelLoader] 资源已销毁');
  }
}

/**
 * 示例：加载单个3DGS模型
 */
export async function loadSingleGSModelExample(): Promise<void> {
  const loader = new GSModelLoader();

  // 初始化环境
  const initialized = await loader.initialize();
  if (!initialized) {
    console.error('[Example] 环境初始化失败');
    return;
  }

  // 加载GLB格式模型
  const glbUri = 'OhosRawFile://assets/gltf/doll.glb';
  const gsNode = await loader.loadModel(glbUri, 0);

  if (gsNode) {
    console.info('[Example] GLB模型加载成功');
  }

  // 清理资源
  loader.destroy();
}

/**
 * 示例：加载多个3DGS模型
 */
export async function loadMultipleGSModelsExample(): Promise<void> {
  const loader = new GSModelLoader();

  // 初始化环境
  const initialized = await loader.initialize();
  if (!initialized) {
    console.error('[Example] 环境初始化失败');
    return;
  }

  const scene = loader.getScene();
  if (!scene) {
    return;
  }

  // 加载第一个模型（GLB格式）
  const model1Uri = 'OhosRawFile://assets/gltf/model1.glb';
  const gsNode1 = await loader.loadModel(model1Uri, 0, scene.root);

  // 加载第二个模型（MP4格式）- 挂载到相同父节点
  const model2Uri = 'OhosRawFile://assets/gltf/model2.mp4';
  const gsNode2 = await loader.loadModel(model2Uri, 0, scene.root);

  // 加载第三个模型（PLY格式）- 使用offset参数
  const model3Uri = 'OhosRawFile://assets/gltf/model3.ply';
  const gsNode3 = await loader.loadModel(model3Uri, 100, scene.root);

  console.info('[Example] 多模型加载完成');

  // 清理资源
  loader.destroy();
}

/**
 * 示例：在UI组件中使用3DGS模型
 */
@Component
export struct GSModelComponent {
  private loader: GSModelLoader | null = null;
  private gsNode: spatialRender.GSNode | null = null;

  async aboutToAppear(): Promise<void> {
    this.loader = new GSModelLoader();
    
    const initialized = await this.loader.initialize();
    if (!initialized) {
      console.error('[Component] 初始化失败');
      return;
    }

    const modelUri = 'OhosRawFile://assets/gltf/model.glb';
    this.gsNode = await this.loader.loadModel(modelUri);
    
    if (this.gsNode) {
      console.info('[Component] 模型加载成功');
    }
  }

  aboutToDisappear(): void {
    if (this.loader) {
      this.loader.destroy();
    }
  }

  build() {
    Column() {
      Text('3DGS Model Viewer')
        .fontSize(20)
        .margin({ top: 20 })
      
      // 这里应该嵌入3D组件来渲染场景
      // 实际应用中需要使用ArkGraphics 3D的Component来显示
      Text('模型已加载')
        .fontSize(16)
        .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
  }
}

/**
 * 主入口示例
 */
export async function mainExample(): Promise<void> {
  console.info('=== 3DGS模型加载示例 ===');
  
  // 示例1：加载单个模型
  await loadSingleGSModelExample();
  
  // 示例2：加载多个模型
  await loadMultipleGSModelsExample();
  
  console.info('=== 示例执行完成 ===');
}