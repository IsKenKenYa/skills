import { Shader, SceneResourceParameters, SceneResourceFactory, Scene } from '@kit.ArkGraphics3D';

async function createShaderResource(): Promise<Shader> {
  try {
    // 先加载Scene
    const scene: Scene = await Scene.load($rawfile("gltf/CubeWithFloor/glTF/AnimatedCube.glb"));
    
    // 获取ResourceFactory
    const sceneFactory: SceneResourceFactory = scene.getResourceFactory();
    
    // shader路径仅支持3dshaders://（系统内置）或appshaders://（应用自定义）协议
    const shaderParams: SceneResourceParameters = {
      name: "customShader",
      uri: $rawfile("shaders/custom_shader/custom_material_sample.shader")
    };
    
    // 创建Shader资源，必须先通过createShader()创建再绑定到材质的colorShader属性
    const shader: Shader = await sceneFactory.createShader(shaderParams);
    
    console.info('Shader created successfully');
    return shader;
  } catch (error) {
    console.error('Failed to create shader:', error);
    throw error;
  }
}

async function createShaderWithMetadata(): Promise<Shader> {
  try {
    const scene: Scene = await Scene.load($rawfile("gltf/CubeWithFloor/glTF/AnimatedCube.glb"));
    const sceneFactory: SceneResourceFactory = scene.getResourceFactory();
    
    const shaderParams: SceneResourceParameters = {
      name: "colorShader",
      uri: $rawfile("shaders/color_shader/color.shader")
    };
    
    const shader: Shader = await sceneFactory.createShader(shaderParams);
    
    if (shader.inputs) {
      shader.inputs["baseColor"] = [1.0, 0.0, 0.0, 1.0];
      shader.inputs["metallic"] = 0.8;
      shader.inputs["roughness"] = 0.2;
    }
    
    console.info('Shader with metadata created successfully');
    return shader;
  } catch (error) {
    console.error('Failed to create shader with metadata:', error);
    throw error;
  }
}

export { createShaderResource, createShaderWithMetadata };