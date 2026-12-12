import { Camera, Environment, Geometry, Image, Material, MaterialType, Scene, 
  SceneResourceFactory, SceneResourceParameters, Shader, ShaderMaterial, 
  EnvironmentBackgroundType, ModelType, SceneOptions } from '@kit.ArkGraphics3D';

@Entry
@Component
struct EnvironmentExample {
  private scene: Scene | null = null;
  private sceneOpt: SceneOptions | null = null;
  private rf: SceneResourceFactory | null = null;
  private cam: Camera | null = null;
  private env: Environment | null = null;
  private geom: Geometry | null = null;
  private originalMat: Material | null = null;

  build() {
    Column() {
      Row() {
        Button('Load Scene')
          .width('45%')
          .height('40vp')
          .onClick(async () => {
            await this.loadScene();
          });

        Button('Add Environment')
          .width('45%')
          .height('40vp')
          .onClick(async () => {
            await this.createAndApplyEnvironment();
          });
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .margin({ top: '20vp', bottom: '20vp' });

      if (this.sceneOpt) {
        Component3D(this.sceneOpt)
          .width('100%')
          .height('60%')
          .backgroundColor('#000000');
      }
    }
    .width('100%')
    .height('100%');
  }

  async loadScene(): Promise<void> {
    try {
      if (this.scene === null) {
        const result: Scene = await Scene.load($rawfile('gltf/CubeWithFloor/glTF/AnimatedCube.glb'));
        this.scene = result;
        this.sceneOpt = { scene: this.scene, modelType: ModelType.SURFACE } as SceneOptions;
        this.rf = this.scene.getResourceFactory();
        
        this.cam = await this.rf.createCamera({ name: 'Camera1' });
        this.cam.enabled = true;
        this.cam.position.z = 5;
        
        this.geom = this.scene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
        if (this.geom && this.geom.mesh && this.geom.mesh.subMeshes && this.geom.mesh.subMeshes[0]) {
          this.originalMat = this.geom.mesh.subMeshes[0].material;
        }
        
        console.info('Scene loaded successfully');
      }
    } catch (error) {
      console.error('Scene load failed: ' + error);
    }
  }

  async createAndApplyEnvironment(): Promise<void> {
    if (!this.scene || !this.rf) {
      console.error('Scene not loaded yet');
      return;
    }

    try {
      // 步骤1：创建环境图片资源
      const imageEntity: Image = await this.createImageResource();
      // 步骤2：创建环境并设置属性
      const envEntity: Environment = await this.createEnvironmentResource(imageEntity);
      // 步骤3：将环境应用到3D场景，实现环境光照和背景渲染
      this.scene.environment = envEntity;
      this.env = envEntity;
      console.info('Environment applied successfully');
    } catch (error) {
      console.error('Environment creation failed: ' + error);
    }
  }

  async createImageResource(): Promise<Image> {
    if (!this.rf) {
      throw new Error('SceneResourceFactory is not initialized');
    }

    const sceneImageParameter: SceneResourceParameters = {
      name: 'image',
      uri: $rawfile('image/Cube_BaseColor.png')
    };

    try {
      const image: Image = await this.rf.createImage(sceneImageParameter);
      console.info('Image created successfully');
      return image;
    } catch (error) {
      console.error('Image creation failed: ' + error);
      throw error;
    }
  }

  async createEnvironmentResource(imageEntity: Image): Promise<Environment> {
    if (!this.rf) {
      throw new Error('SceneResourceFactory is not initialized');
    }

    const sceneEnvironmentParameter: SceneResourceParameters = {
      name: 'env'
    };

    try {
      const env: Environment = await this.rf.createEnvironment(sceneEnvironmentParameter);
      
      // 设置背景类型为等距柱状投影
      env.backgroundType = EnvironmentBackgroundType.BACKGROUND_EQUIRECTANGULAR;
      // 绑定环境图片
      env.environmentImage = imageEntity;
      
      // 设置环境光强度参数（取值范围[0, 2]，每个分量建议[0, 1]）
      env.indirectDiffuseFactor = { x: 1, y: 1, z: 1, w: 1 };
      env.indirectSpecularFactor = { x: 1, y: 1, z: 1, w: 1 };
      env.environmentMapFactor = { x: 1, y: 1, z: 1, w: 1 };
      
      console.info('Environment created successfully');
      return env;
    } catch (error) {
      console.error('Environment creation failed: ' + error);
      throw error;
    }
  }
}