import { Scene, Camera, Material, Node, Image, SceneResourceFactory, Geometry, EnvironmentBackgroundType,
  PostProcessSettings, ToneMappingType, MetallicRoughnessMaterial, Vec4, MaterialProperty, Environment } from '@kit.ArkGraphics3D';

let globalScene: Scene | null = null;
let rf: SceneResourceFactory | null = null;
let pbrMat: Material | null = null;
let textures: Image[] = [];

async function loadPBRScene(): Promise<void> {
  try {
    const scene: Scene = await Scene.load($rawfile('gltf/CompareClearcoat/CompareClearcoat.glb'));
    
    if (!scene) {
      throw new Error('Scene load failed: scene is null');
    }
    
    globalScene = scene;
    rf = scene.getResourceFactory();
    
    if (!rf) {
      throw new Error('ResourceFactory is null');
    }
    
    console.info('PBR scene loaded successfully');
  } catch (error) {
    console.error('PBR scene load failed:', error);
    throw error;
  }
}

async function createPBRMaterial(): Promise<Material> {
  if (!rf) {
    throw new Error('ResourceFactory is not initialized');
  }
  
  try {
    const materialParams: SceneResourceParameters = { 
      name: 'pbrMaterial' 
    };
    
    // 创建PBR类型材质（MaterialType.METALLIC_ROUGHNESS，基于金属-粗糙度模型，需API 20+）
    const pbrMaterial: Material = await rf.createMaterial(materialParams, MaterialType.METALLIC_ROUGHNESS);
    
    if (!pbrMaterial) {
      throw new Error('PBR material creation failed');
    }
    
    console.info('PBR material created successfully');
    return pbrMaterial;
  } catch (error) {
    console.error('PBR material creation failed:', error);
    throw error;
  }
}

async function loadTextures(): Promise<Image[]> {
  if (!rf) {
    throw new Error('ResourceFactory is not initialized');
  }
  
  const textureList: Image[] = [];
  
  try {
    // 加载纹理
    const roundTexture: Image = await rf.createImage({
      name: 'roundPattern',
      uri: $rawfile('image/round_pattern.png')
    });
    
    const irregularTexture: Image = await rf.createImage({
      name: 'irregularPattern',
      uri: $rawfile('image/irregular_pattern.png')
    });
    
    if (roundTexture) textureList.push(roundTexture);
    if (irregularTexture) textureList.push(irregularTexture);
    
    textures = textureList;
    console.info('Textures loaded successfully');
    return textureList;
  } catch (error) {
    console.error('Texture loading failed:', error);
    throw error;
  }
}

async function setClearCoatProperties(material: Material, textureList: Image[]): Promise<void> {
  try {
    const mrMaterial = material as MetallicRoughnessMaterial;
    
    // 设置清漆层属性
    if (textureList.length > 0) {
      mrMaterial.clearCoat.image = textureList[0];
    }
    
    const clearCoatFactor: Vec4 = mrMaterial.clearCoat.factor;
    // 清漆强度取值范围[0,1]
    clearCoatFactor.x = 0.5;
    mrMaterial.clearCoat.factor = clearCoatFactor;
    
    if (textureList.length > 1) {
      mrMaterial.clearCoatRoughness.image = textureList[1];
    }
    
    const clearCoatRoughnessFactor: Vec4 = mrMaterial.clearCoatRoughness.factor;
    clearCoatRoughnessFactor.y = 0.3;
    mrMaterial.clearCoatRoughness.factor = clearCoatRoughnessFactor;
    
    console.info('ClearCoat properties set successfully');
  } catch (error) {
    console.error('ClearCoat properties setting failed:', error);
    throw error;
  }
}

function adjustClearCoatIntensity(material: Material, value: number): void {
  try {
    const mrMaterial = material as MetallicRoughnessMaterial;
    const factor: Vec4 = mrMaterial.clearCoat.factor;
    factor.x = Math.max(0, Math.min(1, value));
    mrMaterial.clearCoat.factor = factor;
    console.info(`ClearCoat intensity adjusted to ${value}`);
  } catch (error) {
    console.error('ClearCoat intensity adjustment failed:', error);
  }
}

function adjustClearCoatRoughness(material: Material, value: number): void {
  try {
    const mrMaterial = material as MetallicRoughnessMaterial;
    const factor: Vec4 = mrMaterial.clearCoatRoughness.factor;
    factor.y = Math.max(0, Math.min(1, value));
    mrMaterial.clearCoatRoughness.factor = factor;
    console.info(`ClearCoatRoughness adjusted to ${value}`);
  } catch (error) {
    console.error('ClearCoatRoughness adjustment failed:', error);
  }
}

async function setEnvironment(scene: Scene): Promise<void> {
  try {
    if (!rf) {
      throw new Error('ResourceFactory is not initialized');
    }
    
    scene.environment = await rf.createEnvironment({ name: 'env' });
    scene.environment.backgroundType = EnvironmentBackgroundType.BACKGROUND_CUBEMAP;
    scene.environment.environmentImage = await rf.createImage({
      name: 'cube',
      uri: $rawfile('Environment/quarry_02_2k_skybox.ktx')
    });
    scene.environment.radianceImage = await rf.createImage({
      name: 'rad',
      uri: $rawfile('Environment/quarry_02_2k_radiance.ktx')
    });
    
    console.info('Environment set successfully');
  } catch (error) {
    console.error('Environment setting failed:', error);
    throw error;
  }
}

async function createPBRMaterialWorkflow(): Promise<void> {
  try {
    await loadPBRScene();
    
    if (!globalScene) {
      throw new Error('Scene not initialized');
    }
    
    pbrMat = await createPBRMaterial();
    const textureList = await loadTextures();
    await setClearCoatProperties(pbrMat, textureList);
    await setEnvironment(globalScene);
    
    const pbrNode: Node | null = globalScene.root?.getNodeByPath('Unnamed Node 1/GeoSphere003');
    if (pbrNode) {
      // 应用到几何体：绑定到mesh.subMeshes[0].material
      (pbrNode as Geometry).mesh.subMeshes[0].material = pbrMat;
      console.info('PBR material applied successfully');
    }
    
    console.info('PBR material workflow completed');
  } catch (error) {
    console.error('PBR material workflow failed:', error);
    
    const defaultFactor: Vec4 = { x: 0, y: 0, z: 0, w: 1 };
    if (pbrMat) {
      // PBR属性设置失败时使用默认属性值降级
      (pbrMat as MetallicRoughnessMaterial).clearCoat.factor = defaultFactor;
      (pbrMat as MetallicRoughnessMaterial).clearCoatRoughness.factor = defaultFactor;
      console.info('Fallback to default PBR properties');
    }
  }
}

@Entry
@Component
struct PBRMaterialExample {
  private scene: Scene | null = null;
  private sceneOpt: SceneOptions | null = null;
  private cam: Camera | null = null;
  @State private clearCoatValue: number = 0.5;
  @State private clearCoatRoughnessValue: number = 0.3;

  build() {
    Column() {
      Text('ClearCoat Intensity')
        .fontSize(16)
        .margin(10);

      Slider({
        value: this.clearCoatValue,
        min: 0,
        max: 1,
        step: 0.01
      })
        .onChange((value: number) => {
          this.clearCoatValue = value;
          if (pbrMat) {
            adjustClearCoatIntensity(pbrMat, value);
          }
        })
        .width('80%')
        .margin(10);

      Text('ClearCoat Roughness')
        .fontSize(16)
        .margin(10);

      Slider({
        value: this.clearCoatRoughnessValue,
        min: 0,
        max: 1,
        step: 0.01
      })
        .onChange((value: number) => {
          this.clearCoatRoughnessValue = value;
          if (pbrMat) {
            adjustClearCoatRoughness(pbrMat, value);
          }
        })
        .width('80%')
        .margin(10);

      if (this.sceneOpt) {
        Component3D(this.sceneOpt)
          .width('100%')
          .height('50%');
      }
    }
    .width('100%')
    .height('100%');
  }

  async aboutToAppear() {
    await createPBRMaterialWorkflow();
  }
}