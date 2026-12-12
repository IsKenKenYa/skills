import { Camera, Environment, Geometry, Image, Material, MaterialType, Scene, SceneResourceFactory,
  SceneResourceParameters, Shader, ShaderMaterial, EnvironmentBackgroundType, ModelType, SceneOptions } from '@kit.ArkGraphics3D';

let globalScene: Scene | null = null;
let rf: SceneResourceFactory | null = null;
let geom: Geometry | null = null;
let originalMat: Material | null = null;
let shaderMat: Material | null = null;
let shader: Shader | null = null;

async function loadScene(): Promise<void> {
  try {
    const scene: Scene = await Scene.load($rawfile('gltf/CubeWithFloor/glTF/AnimatedCube.glb'));
    
    if (!scene) {
      throw new Error('Scene load failed: scene is null');
    }
    
    globalScene = scene;
    rf = scene.getResourceFactory();
    
    if (!rf) {
      throw new Error('ResourceFactory is null');
    }
    
    console.info('Scene loaded successfully');
  } catch (error) {
    console.error('Scene load failed:', error);
    throw error;
  }
}

async function getGeometryNode(): Promise<void> {
  if (!globalScene) {
    throw new Error('Scene is not loaded');
  }
  
  geom = globalScene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
  
  if (!geom) {
    throw new Error('Geometry node not found: invalid path');
  }
  
  if (!geom.mesh || !geom.mesh.subMeshes || geom.mesh.subMeshes.length === 0) {
    throw new Error('Geometry mesh or subMeshes not found');
  }
  
  // 修改前记录原始材质，便于后续恢复
  originalMat = geom.mesh.subMeshes[0].material;
  
  console.info('Geometry node retrieved successfully');
}

async function createShaderMaterial(): Promise<Material> {
  if (!rf) {
    throw new Error('ResourceFactory is not initialized');
  }
  
  try {
    const materialParams: SceneResourceParameters = { 
      name: 'shaderMaterial' 
    };
    
    // 1. 创建Shader类型材质（MaterialType.SHADER，绑定自定义.shader）
    const shaderMaterial: Material = await rf.createMaterial(materialParams, MaterialType.SHADER);
    
    if (!shaderMaterial) {
      throw new Error('Material creation failed');
    }
    
    console.info('Shader material created successfully');
    return shaderMaterial;
  } catch (error) {
    console.error('Shader material creation failed:', error);
    throw error;
  }
}

async function createAndBindShader(material: Material): Promise<void> {
  if (!rf) {
    throw new Error('ResourceFactory is not initialized');
  }
  
  try {
    const shaderParams: SceneResourceParameters = {
      name: 'customShader',
      uri: $rawfile('shaders/custom_shader/custom_material_sample.shader')
    };
    
    // 2. 创建Shader资源并绑定到材质的colorShader属性
    const shaderResource: Shader = await rf.createShader(shaderParams);
    
    if (!shaderResource) {
      throw new Error('Shader creation failed: check shader file path and format');
    }
    
    (material as ShaderMaterial).colorShader = shaderResource;
    shader = shaderResource;
    
    console.info('Shader bound to material successfully');
  } catch (error) {
    console.error('Shader creation or binding failed:', error);
    throw error;
  }
}

async function applyShaderMaterial(material: Material): Promise<void> {
  if (!geom) {
    throw new Error('Geometry node is not initialized');
  }
  
  try {
    // 清除materialOverride后绑定材质到subMeshes[0].material才能生效
    geom.mesh.materialOverride = undefined;
    geom.mesh.subMeshes[0].material = material;
    
    console.info('Shader material applied to geometry successfully');
  } catch (error) {
    console.error('Material application failed:', error);
    throw error;
  }
}

async function setMaterialCommonProperties(material: Material): void {
  try {
    // 设置材质通用属性
    material.shadowReceiver = true;
    material.cullMode = CullMode.BACK;
    
    if (material.blend) {
      material.blend.enabled = false;
    }
    
    // alphaCutoff值范围[0, 1]
    material.alphaCutoff = 1.0;
    
    if (material.renderSort) {
      // 渲染图层ID范围[0, 63]
      material.renderSort.renderSortLayer = 32;
      material.renderSort.renderSortLayerOrder = 0;
    }
    
    console.info('Material common properties set successfully');
  } catch (error) {
    console.error('Material common properties setting failed:', error);
  }
}

async function createShaderMaterialWorkflow(): Promise<void> {
  try {
    await loadScene();
    await getGeometryNode();
    
    shaderMat = await createShaderMaterial();
    await createAndBindShader(shaderMat);
    setMaterialCommonProperties(shaderMat);
    await applyShaderMaterial(shaderMat);
    
    console.info('Shader material workflow completed');
  } catch (error) {
    console.error('Shader material workflow failed:', error);
    
    if (originalMat && geom) {
      geom.mesh.subMeshes[0].material = originalMat;
      console.info('Fallback to original material');
    }
  }
}

@Entry
@Component
struct ShaderMaterialExample {
  private scene: Scene | null = null;
  private sceneOpt: SceneOptions | null = null;
  private cam: Camera | null = null;

  build() {
    Column() {
      Button('Create Shader Material')
        .onClick(async () => {
          await createShaderMaterialWorkflow();
        })
        .width('80%')
        .height(50)
        .margin(10);

      Button('Restore Original Material')
        .onClick(async () => {
      if (geom && originalMat) {
        geom.mesh.materialOverride = undefined;
        // 恢复时重新赋值原始材质
        geom.mesh.subMeshes[0].material = originalMat;
            console.info('Original material restored');
          }
        })
        .width('80%')
        .height(50)
        .margin(10);

      if (this.sceneOpt) {
        Component3D(this.sceneOpt)
          .width('100%')
          .height('60%');
      }
    }
    .width('100%')
    .height('100%');
  }

  async aboutToAppear() {
    await createShaderMaterialWorkflow();
  }
}