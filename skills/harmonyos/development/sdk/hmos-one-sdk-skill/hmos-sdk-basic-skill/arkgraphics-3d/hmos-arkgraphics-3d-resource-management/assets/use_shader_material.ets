import { Shader, Material, ShaderMaterial, SceneResourceParameters, SceneResourceFactory, Scene, Node } from '@kit.ArkGraphics3D';

async function createShaderMaterial(): Promise<Material> {
  try {
    const scene: Scene = await Scene.load($rawfile("gltf/CubeWithFloor/glTF/AnimatedCube.glb"));
    const sceneFactory: SceneResourceFactory = scene.getResourceFactory();
    
    const shaderParams: SceneResourceParameters = {
      name: "customMaterialShader",
      uri: $rawfile("shaders/custom_shader/custom_material.shader")
    };
    
    // 创建Shader资源
    const shader: Shader = await sceneFactory.createShader(shaderParams);
    
    // 创建Shader类型材质
    const shaderMaterial: ShaderMaterial = await sceneFactory.createMaterial({
      name: "customMaterial",
      materialType: MaterialType.SHADER
    }) as ShaderMaterial;
    
    // 绑定Shader到材质的colorShader属性
    shaderMaterial.colorShader = shader;
    
    if (shaderMaterial.colorShader && shaderMaterial.colorShader.inputs) {
      shaderMaterial.colorShader.inputs["baseColor"] = [0.8, 0.2, 0.1, 1.0];
      shaderMaterial.colorShader.inputs["metallic"] = 0.9;
      shaderMaterial.colorShader.inputs["roughness"] = 0.1;
    }
    
    console.info('Shader material created successfully');
    return shaderMaterial;
  } catch (error) {
    console.error('Failed to create shader material:', error);
    throw error;
  }
}

async function applyShaderToMesh(nodePath: string): Promise<void> {
  try {
    const scene: Scene = await Scene.load($rawfile("gltf/CubeWithFloor/glTF/AnimatedCube.glb"));
    
    const nodes: Node[] = scene.nodes;
    const targetNode = nodes.find(node => node.name === nodePath);
    
    if (targetNode && targetNode.mesh) {
      const material: Material = await createShaderMaterial();
      
      // 通过materialOverride应用材质到mesh
      targetNode.mesh.materialOverride = material;
      
      console.info('Shader applied to mesh successfully');
    }
  } catch (error) {
    console.error('Failed to apply shader to mesh:', error);
    throw error;
  }
}

async function updateShaderProperties(shader: Shader): Promise<void> {
  try {
    if (shader.inputs) {
      shader.inputs["baseColor"] = [0.2, 0.5, 0.8, 1.0];
      shader.inputs["time"] = 0.0;
      shader.inputs["dof"] = 1;
      shader.inputs["motionblur"] = 1;
      
      console.info('Shader properties updated successfully');
    }
  } catch (error) {
    console.error('Failed to update shader properties:', error);
    throw error;
  }
}

export { createShaderMaterial, applyShaderToMesh, updateShaderProperties };