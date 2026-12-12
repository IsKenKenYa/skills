/**
 * ArkTS完整示例 - 加载3DGS模型到场景
 * 
 * 本示例演示如何使用Spatial Recon Kit加载3DGS模型到HarmonyOS应用中。
 * 支持MP4、PLY、GLB三种格式的3DGS模型文件。
 * 
 * API版本: HarmonyOS 6.0.1(21)
 * Kit: @kit.SpatialReconKit, @kit.ArkGraphics3D
 */

import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext, Camera, LightType } from '@kit.ArkGraphics3D';
import { Component3D } from '@kit.ArkGraphics3D';

@Entry
@Component
struct Load3DGSModelPage {
  @State scene: Scene | null = null;
  @State gsNode: spatialRender.GSNode | null = null;
  @State message: string = '准备加载模型...';

  build() {
    Column() {
      Text(this.message)
        .fontSize(16)
        .margin(10);
      
      Button('加载3DGS模型')
        .onClick(() => this.loadModel())
        .margin(10);
      
      if (this.scene) {
        Component3D({ scene: this.scene })
          .width('100%')
          .height('60%');
      }
    }
    .width('100%')
    .height('100%');
  }

  /**
   * 加载3DGS模型的主流程
   */
  async loadModel(): Promise<void> {
    try {
      this.message = '步骤1: 获取渲染上下文...';
      
      // 步骤1: 获取默认渲染上下文
      const renderContext: RenderContext | null = Scene.getDefaultRenderContext();
      if (renderContext === null) {
        this.message = '错误: 渲染上下文未初始化';
        console.error('RenderContext is null');
        return;
      }

      this.message = '步骤2: 加载GSPlugin插件...';
      
      // 步骤2: 加载3DGS插件(必须先加载)
      const pluginLoaded = await renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
      if (!pluginLoaded) {
        this.message = '错误: GSPlugin插件加载失败';
        console.error('GSPlugin load failed');
        return;
      }
      console.info('GSPlugin loaded successfully');

      this.message = '步骤3: 创建场景...';
      
      // 步骤3: 创建空场景
      this.scene = await Scene.load();
      if (!this.scene || !this.scene.root) {
        this.message = '错误: 场景创建失败';
        console.error('Scene creation failed');
        return;
      }

      this.message = '步骤4: 创建相机和灯光...';
      
      // 步骤4: 创建相机(可选,如果场景已有相机可跳过)
      const sceneFactory = this.scene.getResourceFactory();
      const camera = await sceneFactory.createCamera({ name: 'mainCamera' });
      camera.enabled = true;
      camera.fov = Math.PI / 4; // 45度视角
      camera.nearPlane = 0.1;
      camera.farPlane = 100;
      camera.position = { x: 0, y: 1, z: -3 }; // 相机位置
      
      // 步骤5: 创建灯光(可选)
      const light = await sceneFactory.createLight({ name: 'mainLight' }, LightType.DIRECTIONAL);
      light.enabled = true;
      light.intensity = 1.0;
      light.color = { r: 1, g: 1, b: 1, a: 1 };

      this.message = '步骤5: 配置模型参数...';
      
      // 步骤6: 配置3DGS模型加载参数
      const modelUri = 'OhosRawFile://assets/gltf/model.glb'; // 模型路径(根据实际情况修改)
      const dataOffset = 0; // 数据偏移量
      
      const importSettings: spatialRender.GSImportSettings = {
        uri: modelUri,
        offset: dataOffset
      };

      this.message = '步骤6: 加载模型(可能需要较长时间)...';
      
      // 步骤7: 调用loadGSNode加载3DGS模型
      this.gsNode = await spatialRender.GSPlugin.loadGSNode(
        this.scene,
        importSettings,
        this.scene.root // 挂载到场景根节点
      );

      if (!this.gsNode) {
        this.message = '错误: GSNode加载失败';
        console.error('GSNode is null');
        return;
      }

      this.message = '步骤7: 设置模型位置...';
      
      // 步骤8: 设置模型的位置、旋转、缩放(可选)
      this.gsNode.position = { x: 0, y: 0, z: 0 };
      this.gsNode.rotation = { x: 0, y: 0, z: 0, w: 1 };
      this.gsNode.scale = { x: 1, y: 1, z: 1 };
      this.gsNode.visible = true;

      this.message = '✓ 3DGS模型加载成功!';
      console.info('Model loaded successfully');
      console.info('GSNode path:', this.gsNode.path);

    } catch (error) {
      const errorMsg = error instanceof Error ? error.message : String(error);
      this.message = `加载失败: ${errorMsg}`;
      console.error('Load model error:', error);
      
      // 根据错误类型提供具体建议
      if (errorMsg.includes('RenderContext')) {
        console.warn('建议: 检查Component3D组件是否已正确初始化');
      } else if (errorMsg.includes('plugin')) {
        console.warn('建议: 确认设备API版本>=6.0.1');
      } else if (errorMsg.includes('路径')) {
        console.warn('建议: 验证模型文件路径是否正确');
      }
    }
  }

  /**
   * 页面销毁时清理资源
   */
  aboutToDisappear(): void {
    if (this.scene) {
      this.scene.destroy();
      this.scene = null;
    }
  }
}