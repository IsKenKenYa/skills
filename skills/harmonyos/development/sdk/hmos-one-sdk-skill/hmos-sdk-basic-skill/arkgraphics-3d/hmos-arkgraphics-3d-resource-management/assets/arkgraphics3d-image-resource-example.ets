import { Camera, Environment, Geometry, Image, Material, MaterialType, Scene, 
  SceneResourceFactory, SceneResourceParameters, Shader, ShaderMaterial, 
  EnvironmentBackgroundType, Node } from '@kit.ArkGraphics3D';

@Entry
@Component
struct ImageResourceExample {
  @State scene: Scene | null = null;
  @State sceneOpt: SceneOptions | null = null;
  @State cam: Camera | null = null;
  @State rf: SceneResourceFactory | null = null;
  @State geom: Geometry | null = null;
  @State shader: Shader | null = null;
  @State imageMat: ShaderMaterial | null = null;
  @State originalMat: Material | null = null;
  
  private globalScene: Scene | null = null;

  aboutToAppear() {
    this.loadScene();
  }

  async loadScene(): Promise<void> {
    try {
      if (this.scene === null) {
        // 先加载Scene
        const result: Scene = await Scene.load($rawfile('gltf/CubeWithFloor/glTF/AnimatedCube.glb'));
        this.globalScene = result;
        this.scene = result;
        // 构建 SceneOptions 供 Component3D 渲染使用
        this.sceneOpt = { scene: this.scene, modelType: ModelType.SURFACE } as SceneOptions;
        // 获取ResourceFactory
        this.rf = this.scene.getResourceFactory();
        
        await this.initializeCamera();
        await this.getGeometryNode();
        
        console.info('Scene loaded successfully');
      }
    } catch (error) {
      console.error('Scene load failed: ' + error);
    }
  }

  async initializeCamera(): Promise<void> {
    if (!this.rf) {
      return;
    }
    
    this.cam = await this.rf.createCamera({ 'name': 'Camera1' });
    this.cam.enabled = true;
    this.cam.position.z = 5;
    console.info('Camera initialized');
  }

  async getGeometryNode(): Promise<void> {
    if (!this.scene) {
      return;
    }
    
    this.geom = this.scene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
    if (this.geom && this.geom.mesh && this.geom.mesh.subMeshes[0]) {
      // 修改前记录原始材质，便于后续恢复
      this.originalMat = this.geom.mesh.subMeshes[0].material;
      console.info('Geometry node retrieved, original material saved');
    }
  }

  function createImagePromise(): Promise<Image> {
    return new Promise((resolve, reject) => {
      if (!this.globalScene) {
        reject('Scene is not loaded yet.');
        return;
      }
      
      let sceneFactory: SceneResourceFactory = this.globalScene.getResourceFactory();
      // 创建png/jpg/ktx格式图片资源（本质为储存渲染信息的二维内存块），用于3D材质贴图
      let sceneImageParameter: SceneResourceParameters = {
        name: 'image',
        uri: $rawfile('image/Cube_BaseColor.png')
      };
      
      let imagePromise: Promise<Image> = sceneFactory.createImage(sceneImageParameter);
      imagePromise.then((imageEntity: Image) => {
        console.info('Image created successfully: ' + imageEntity.width + 'x' + imageEntity.height);
        resolve(imageEntity);
      }).catch((err: string) => {
        console.error('Image load failed: ' + err);
        reject(err);
      });
    });
  }

  async applyImageMaterial(): Promise<void> {
    try {
      console.info('Start to replace with a material of image');
      
      if (!this.scene || !this.cam || !this.rf) {
        console.error('Scene, camera, or resource factory not initialized');
        return;
      }

      // 创建并绑定Shader
      this.shader = await this.rf.createShader({
        name: 'shaderResource',
        uri: $rawfile('shaders/custom_shader/custom_material_sample.shader')
      });
      console.info('Shader created');

      // 创建Shader类型材质（MaterialType.SHADER，绑定自定义.shader）
      const material: Material = await this.rf.createMaterial(
        { name: 'imageMat' }, 
        MaterialType.SHADER
      );
      this.imageMat = material as ShaderMaterial;
      console.info('Material created');

      // 绑定Shader到材质的colorShader属性
      this.imageMat.colorShader = this.shader;

      // 创建图片并绑定到着色器输入
      const createdImage: Image = await this.createImagePromise();
      if (createdImage) {
        this.imageMat.colorShader.inputs['BASE_COLOR_Image'] = createdImage;
        console.info('Image bound to shader');
      }

      // 应用材质到几何体：需绑定到Geometry节点的mesh.subMeshes[0].material才能生效
      if (this.scene && this.geom) {
        const geometry = this.scene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
        if (geometry && geometry.mesh) {
          geometry.mesh.materialOverride = undefined;
          geometry.mesh.subMeshes[0].material = this.imageMat;
          console.info('Image material applied successfully');
        }
      }
    } catch (error) {
      console.error('Failed to apply image material: ' + error);
      this.revertToOriginalMaterial();
    }
  }

  revertToOriginalMaterial(): void {
    if (this.geom && this.originalMat && this.geom.mesh && this.geom.mesh.subMeshes[0]) {
      // 恢复时重新赋值原始材质
      this.geom.mesh.subMeshes[0].material = this.originalMat;
      console.warn('Reverted to original material');
    }
  }

  build() {
    Column() {
      Row() {
        Button('Replace with Image Material')
          .onClick(async (): Promise<void> => {
            await this.applyImageMaterial();
          })
          .width('45%')
          .height(40)

        Button('Revert to Original')
          .onClick(() => {
            this.revertToOriginalMaterial();
          })
          .width('45%')
          .height(40)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)
      .margin({ top: 20, bottom: 20 })

      if (this.sceneOpt) {
        Component3D(this.sceneOpt)
          .width('100%')
          .height('70%')
          .onAppear(() => {
            console.info('Component3D appeared');
          })
      } else {
        Text('Loading scene...')
          .width('100%')
          .height('70%')
          .textAlign(TextAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }

  aboutToDisappear() {
    // 资源不再使用时调用destroy()释放
    if (this.shader) {
      this.shader.destroy();
    }
    if (this.imageMat) {
      this.imageMat.destroy();
    }
    if (this.scene) {
      this.scene.destroy();
    }
    console.info('Resources destroyed');
  }
}