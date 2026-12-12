---
name: hmos-arkgraphics-3d-resource-management
description: 创建和使用ArkGraphics 3D四类资源(shader配置、Image图片、Material材质、Environment环境)，支持JSON格式.shader文件、png/jpg/ktx图片加载、Shader/PBR双材质类型、等距柱状投影环境背景，需HarmonyOS API 12+（部分PBR属性需API 20+），不支持SPIR-V编译和跨场景资源共享，适用于3D自定义着色器渲染、材质替换、PBR真实感渲染、场景背景与环境光照定义场景
verification: 已通过 DevEco Studio 6.1.1 / API 24 编译验证（BUILD SUCCESSFUL），修复 ModelType/SceneOptions 误从 @kit.ArkGraphics3D 导入的问题
---

# ArkGraphics 3D资源创建与使用技能

## 功能描述

本技能用于在HarmonyOS应用中创建和使用ArkGraphics 3D的四种核心资源，涵盖从着色器配置到环境光照的完整3D资源管线：

1. **Shader资源(.shader文件)**: 采用JSON格式定义vertex/fragment shader路径、渲染管线状态(光栅化、深度模板、颜色混合)及材质元数据，实现自定义着色器材质渲染效果。

2. **Image图片资源**: 创建基于png/jpg/ktx格式的图片资源(本质为储存渲染信息的二维内存块)，用于3D材质贴图，支持基础颜色、法线等纹理数据加载并绑定到着色器材质。

3. **Material材质资源**: 创建Shader材质(MaterialType.SHADER，绑定自定义.shader)和PBR材质(MaterialType.METALLIC_ROUGHNESS，基于金属-粗糙度模型)，支持动态属性调整和材质切换。

4. **Environment环境资源**: 创建Environment对象并绑定图片贴图，支持等距柱状投影背景类型(BACKGROUND_EQUIRECTANGULAR)，配置环境光强度参数，为3D场景提供背景定义和环境光照。

## 使用场景

### 触发词
- "创建shader资源文件" / "配置.shader文件"
- "创建3D图片资源" / "Image资源创建" / "模型贴图替换"
- "创建材质" / "Shader材质" / "PBR材质" / "材质资源"
- "创建环境资源" / "设置3D场景背景" / "环境贴图" / "等距柱状投影" / "环境光照"
- "ArkGraphics 3D资源"

### 能做
- 创建符合JSON格式的.shader资源文件，配置渲染管线状态和材质元数据
- 创建png/jpg/ktx格式图片资源并绑定到着色器材质的inputs属性
- 创建Shader材质和PBR材质，设置金属度、粗糙度、清漆层等属性
- 动态切换模型材质，调整颜色、透明度、剔除模式等通用属性
- 创建Environment对象并绑定图片，设置背景类型和环境光强度
- 将环境应用到3D场景，实现环境光照和背景渲染

### 绝不做
- 不生成或编译SPIR-V着色器二进制文件(.vert.spv/.frag.spv需开发者自行准备)
- 不创建或修改vertex/fragment shader源代码
- 不处理非png/jpg/ktx格式的图片
- 不支持跨场景共享材质资源(需使用RenderResourceFactory)
- 不修改场景中的几何体材质结构(仅替换材质引用)
- 不处理相机、灯光创建或动画播放控制

### 补充
- 四类资源均需先通过Scene.load()加载场景后才能创建
- Shader材质需开发者提供预编译的.spv文件和.shader配置文件
- PBR材质属性需根据模型内容适配，不同模型携带的PBR属性可能存在差异
- 材质创建后需绑定到Geometry节点的mesh.subMeshes[0].material才能生效
- 基础接口从API version 12开始，部分PBR属性(如clearCoat、blend、renderSort)从API version 20开始
- 环境图片建议使用高分辨率HDR全景图片(推荐2048x1024或更高)

## 调用规范和规则

### 输入约束
- 场景文件: .glb/.gltf格式，建议不超过50MB
- Shader文件: .shader(JSON格式)，最大1MB，vertex/fragment shader必须预编译为.spv格式
- 图片文件: .png/.jpg/.ktx格式，纹理分辨率最大4096x4096
- 材质名称: 1-64字符，支持字母、数字、下划线
- alphaCutoff值范围: [0, 1]
- 渲染图层ID范围: [0, 63]
- 环境光强度(Vec4): 取值范围[0, 2]，每个分量建议[0, 1]
- shader路径协议: 仅支持`3dshaders://`(系统内置)或`appshaders://`(应用自定义)
- 材质元数据数据类型: 仅支持vec4、vec3、vec2、float、int

### 执行约束
- 单次资源创建耗时不超过5秒
- API调用频次不超过20次/秒(防止资源创建过载)
- 所有API均为Promise异步调用，必须使用async/await等待完成
- 必须按顺序执行: 先加载Scene → 获取ResourceFactory → 创建资源 → 设置属性 → 应用到场景
- Shader资源必须先通过createShader()创建再绑定到材质的colorShader属性
- 资源不再使用时调用destroy()释放

### 内容约束
- 禁止使用本地绝对路径(仅支持$rawfile()引用)
- 禁止在shader路径中使用相对路径(必须使用3dshaders://或appshaders://协议)
- 禁止使用无效的枚举值(如无效的混合因子、深度比较操作等)
- 禁止自定义vertex input declaration(当前版本不支持，使用默认值)
- 禁止使用eval、exec等动态代码执行函数
- 禁止跨线程修改材质

### 降级约束
- JSON格式错误: 提示具体语法错误位置和修正建议
- 文件路径无效: 提示检查文件是否存在，提供正确的路径格式示例
- Shader创建失败: 使用系统内置shader作为降级方案
- PBR属性设置失败: 使用默认属性值，提示属性不支持的警告
- 材质绑定失败: 提示几何体节点路径错误，建议检查节点层次结构
- 环境创建失败: 使用BACKGROUND_NONE和默认环境光参数作为降级方案
- 参数值无效: 列出所有可用的有效值供开发者选择

## 调用流程和步骤

### 通用准备阶段

**前置校验**:
1. 确认场景文件(.glb/.gltf)存在于resources/rawfile目录
2. 确认shader文件(.shader及.spv)或图片文件(.png/.jpg/.ktx)路径正确
3. 确认HarmonyOS SDK版本>=API 12(部分PBR属性需API 20)
4. 确认ArkGraphics 3D模块已正确导入

**公共参数准备**:
```typescript
import { Camera, Environment, Geometry, Image, Material, MaterialType, Scene,
  SceneResourceFactory, SceneResourceParameters, SceneNodeParameters, Shader, ShaderMaterial,
  EnvironmentBackgroundType, MetallicRoughnessMaterial, Vec4, CullMode, Node } from '@kit.ArkGraphics3D';

// 注意: ModelType、SceneOptions、Component3D 是 ArkUI 全局声明(来自 @kit.ArkUI 的 component3d.d.ts),
// 不从 '@kit.ArkGraphics3D' 导入，直接全局使用即可，无需 import。

let globalScene: Scene | null = null;
let rf: SceneResourceFactory | null = null;
let originalMat: Material | null = null;
```

**加载场景并获取资源工厂**:
```typescript
// SceneOptions 和 ModelType 是全局 ArkUI 类型，无需 import
let sceneOpt: SceneOptions | null = null;

async function loadScene(): Promise<void> {
  try {
    const scene: Scene = await Scene.load($rawfile('gltf/CubeWithFloor/glTF/AnimatedCube.glb'));
    if (!scene) { throw new Error('Scene load failed: scene is null'); }
    globalScene = scene;
    // 构建 SceneOptions 供 Component3D 渲染使用
    sceneOpt = { scene: scene, modelType: ModelType.SURFACE } as SceneOptions;
    rf = scene.getResourceFactory();
    if (!rf) { throw new Error('ResourceFactory is null'); }
    // createCamera 参数类型为 SceneNodeParameters（含 name 和可选 path）
    const cam: Camera = await rf.createCamera({ name: 'Camera1' } as SceneNodeParameters);
    cam.enabled = true;
    cam.position.z = 5;
    console.info('Scene loaded successfully');
  } catch (error) {
    console.error('Scene load failed:', error);
    throw error;
  }
}
```

### 子功能A: Shader资源创建

**步骤1: 准备.shader配置文件(JSON格式)**

```json
{
  "compatibility_info": { "version": "22.00", "type": "shader" },
  "vert": "appshaders://yourDir/yourShader.vert.spv",
  "frag": "appshaders://yourDir/yourShader.frag.spv",
  "vertexInputDeclaration": "3dvertexinputdeclarations://core3d_dm_fw.shadervid",
  "state": {
    "rasterizationState": {
      "polygonMode": "fill",
      "cullModeFlags": "back",
      "frontFace": "counter_clockwise"
    },
    "depthStencilState": {
      "enableDepthTest": true,
      "enableDepthWrite": true,
      "depthCompareOp": "less_or_equal"
    },
    "colorBlendState": {
      "colorAttachments": [{
        "enableBlend": true,
        "srcColorBlendFactor": "one",
        "dstColorBlendFactor": "one_minus_src_alpha",
        "colorBlendOp": "add"
      }]
    }
  },
  "materialMetadata": [{
    "name": "MaterialComponent",
    "customProperties": [{ "data": [{ "name": "baseColor", "type": "vec4", "value": [1.0, 1.0, 1.0, 1.0] }] }]
  }]
}
```

**步骤2: 创建并使用Shader资源**:
```typescript
async function createAndUseShader(): Promise<Shader> {
  const shaderParams: SceneResourceParameters = {
    name: 'customShader',
    uri: $rawfile('shaders/custom_shader/custom_material_sample.shader')
  };
  const shader: Shader = await rf.createShader(shaderParams);
  console.info('Shader created successfully');
  return shader;
}
```

### 子功能B: Image图片资源创建

**步骤1: 创建图片资源**:
```typescript
async function createImageResource(): Promise<Image> {
  const sceneImageParameter: SceneResourceParameters = {
    name: 'image',
    uri: $rawfile('image/Cube_BaseColor.png')
  };
  const image: Image = await rf.createImage(sceneImageParameter);
  console.info('Image created: width=' + image.width + ', height=' + image.height);
  return image;
}
```

**步骤2: 绑定图片到着色器材质并应用**:
```typescript
async function applyImageToGeometry(geometryPath: string): Promise<void> {
  const geometry = globalScene.getNodeByPath(geometryPath) as Geometry;
  // 创建着色器材质
  const material: Material = await rf.createMaterial({ name: 'imageMat' }, MaterialType.SHADER);
  const shaderMaterial = material as ShaderMaterial;
  // 创建并绑定Shader
  const shader: Shader = await rf.createShader({
    name: 'shaderResource', uri: $rawfile('shaders/custom_shader/custom_material_sample.shader')
  });
  shaderMaterial.colorShader = shader;
  // 创建图片并绑定到着色器输入
  const createdImage = await createImageResource();
  shaderMaterial.colorShader.inputs['BASE_COLOR_Image'] = createdImage;
  // 应用材质到几何体
  geometry.mesh.materialOverride = undefined;
  geometry.mesh.subMeshes[0].material = shaderMaterial;
  console.info('Image material applied successfully');
}
```

### 子功能C: Material材质资源创建

**选项A: 创建Shader材质**:
```typescript
async function createShaderMaterialWorkflow(): Promise<void> {
  // 1. 创建Shader类型材质
  const shaderMat: Material = await rf.createMaterial({ name: 'shaderMaterial' }, MaterialType.SHADER);
  // 2. 创建Shader资源并绑定
  const shader: Shader = await rf.createShader({
    name: 'customShader', uri: $rawfile('shaders/custom_shader/custom_material_sample.shader')
  });
  (shaderMat as ShaderMaterial).colorShader = shader;
  // 3. 获取几何体节点并记录原始材质
  const geom = globalScene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
  originalMat = geom.mesh.subMeshes[0].material;
  // 4. 应用Shader材质
  geom.mesh.materialOverride = undefined;
  geom.mesh.subMeshes[0].material = shaderMat;
  console.info('Shader material workflow completed');
}
```

**选项B: 创建PBR材质(需API 20+)**:
```typescript
async function createPBRMaterial(): Promise<void> {
  // 1. 创建PBR类型材质
  const pbrMat: Material = await rf.createMaterial({ name: 'pbrMaterial' }, MaterialType.METALLIC_ROUGHNESS);
  const mrMaterial = pbrMat as MetallicRoughnessMaterial;
  // 2. 加载纹理
  const texture: Image = await rf.createImage({
    name: 'roundPattern', uri: $rawfile('image/round_pattern.png')
  });
  // 3. 设置清漆层属性
  mrMaterial.clearCoat.image = texture;
  const factor: Vec4 = mrMaterial.clearCoat.factor;
  factor.x = 0.5; // 清漆强度[0,1]
  mrMaterial.clearCoat.factor = factor;
  // 4. 应用到几何体
  const geom = globalScene.getNodeByPath('rootNode_/Unnamed Node 1/AnimatedCube') as Geometry;
  geom.mesh.subMeshes[0].material = pbrMat;
  console.info('PBR material created and applied');
}
```

**设置材质通用属性**:
```typescript
function setMaterialCommonProperties(material: Material): void {
  material.shadowReceiver = true;
  material.cullMode = CullMode.BACK;
  if (material.blend) { material.blend.enabled = false; }
  material.alphaCutoff = 1.0; // [0,1]
  if (material.renderSort) {
    material.renderSort.renderSortLayer = 32; // [0,63]
    material.renderSort.renderSortLayerOrder = 0; // [0,255]
  }
}
```

### 子功能D: Environment环境资源创建

**步骤1: 创建环境图片资源**(同子功能B的createImageResource)

**步骤2: 创建环境并设置属性**:
```typescript
async function createEnvironment(imageEntity: Image): Promise<Environment> {
  const env: Environment = await rf.createEnvironment({ name: 'env' });
  // 设置背景类型为等距柱状投影
  env.backgroundType = EnvironmentBackgroundType.BACKGROUND_EQUIRECTANGULAR;
  // 绑定环境图片
  env.environmentImage = imageEntity;
  // 设置环境光强度参数(取值范围[0, 2])
  env.indirectDiffuseFactor = { x: 1, y: 1, z: 1, w: 1 };
  env.indirectSpecularFactor = { x: 1, y: 1, z: 1, w: 1 };
  env.environmentMapFactor = { x: 1, y: 1, z: 1, w: 1 };
  console.info('Environment created successfully');
  return env;
}
```

**步骤3: 应用环境到场景**:
```typescript
async function applyEnvironmentToScene(): Promise<void> {
  const image: Image = await createImageResource();
  const env: Environment = await createEnvironment(image);
  globalScene.environment = env;
  console.info('Environment applied to scene successfully');
}
```

**步骤4: 降级处理**:
```typescript
async function createEnvironmentWithFallback(): Promise<void> {
  try {
    await loadScene();
    await applyEnvironmentToScene();
  } catch (error) {
    console.warn('环境创建失败，使用默认配置');
    if (rf && globalScene) {
      const env: Environment = await rf.createEnvironment({ name: 'default_env' });
      env.backgroundType = EnvironmentBackgroundType.BACKGROUND_NONE;
      env.indirectDiffuseFactor = { x: 0.5, y: 0.5, z: 0.5, w: 0.5 };
      globalScene.environment = env;
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| SCENE_LOAD_FAILED | 场景加载失败，文件路径错误或格式不支持 | 检查.glb/.gltf文件路径和格式，确保文件在resources/rawfile目录下 |
| RESOURCEFACTORY_NULL | ResourceFactory为空，Scene未正确加载 | 确保Scene.load()成功后再调用getResourceFactory() |
| JSON_SYNTAX_ERROR | .shader文件JSON格式错误 | 检查JSON语法，确保括号匹配、逗号正确、字符串使用双引号 |
| FILE_NOT_FOUND | Shader或资源文件路径无效 | 检查文件路径，确保使用appshaders://或3dshaders://协议 |
| INVALID_ENUM_VALUE | 枚举参数值无效(混合因子、深度比较操作等) | 使用文档中定义的有效枚举值 |
| INVALID_VERTEX_INPUT_DECLARATION | Vertex input declaration配置错误 | 当前版本不支持自定义，使用默认值3dvertexinputdeclarations://core3d_dm_fw.shadervid |
| IMAGE_CREATE_FAILED | 图片创建失败，路径错误或格式不支持 | 检查图片路径和格式(.png/.jpg/.ktx)，确保分辨率不超过4096x4096 |
| MATERIAL_CREATION_FAILED | 材质创建失败，参数错误 | 检查SceneResourceParameters配置，确保name非空，验证MaterialType枚举值 |
| SHADER_BINDING_FAILED | Shader绑定失败，材质类型不匹配 | 确保材质类型为MaterialType.SHADER，检查colorShader属性设置 |
| PBR_PROPERTY_UNSUPPORTED | PBR属性不支持，模型缺少参数或API版本不够 | 检查模型是否包含对应PBR属性，部分属性需API version 20+ |
| GEOMETRY_NODE_NOT_FOUND | 几何体节点未找到，路径错误 | 检查节点路径格式(如rootNode_/Unnamed Node 1/AnimatedCube) |
| PROPERTY_VALUE_OUT_OF_RANGE | 属性值超出范围 | 检查alphaCutoff[0,1]、renderSortLayer[0,63]等属性值范围 |
| ENVIRONMENT_CREATE_FAILED | 环境创建失败 | 检查SceneResourceParameters参数，确保name字段已填写 |
| INVALID_BACKGROUND_TYPE | 背景类型设置错误 | 使用EnvironmentBackgroundType枚举值，推荐BACKGROUND_EQUIRECTANGULAR |
| API_VERSION_UNSUPPORTED | API版本不支持 | 检查API版本，基础接口API 12+，部分PBR属性API 20+ |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ArkGraphics3D": "API version 12+"
  }
}
```

### 环境要求
- HarmonyOS SDK: API version 12+(基础功能)，API version 20+(部分PBR属性)
- 开发环境: DevEco Studio 5.0+
- 运行环境: HarmonyOS 4.0+设备或模拟器，支持ArkGraphics 3D渲染能力
- 资源文件: .shader文件、.glb/.gltf模型文件、.png/.jpg/.ktx图片文件

### 常见编译问题

**问题0: ModelType/SceneOptions/Component3D 导入失败（高频）**
```
Error: '"@kit.ArkGraphics3D"' has no exported member named 'ModelType'.
Error: Module '"@kit.ArkGraphics3D"' has no exported member 'SceneOptions'.
```
解决方法: `ModelType`、`SceneOptions`、`Component3D` 是 ArkUI 全局声明（来自 `@kit.ArkUI` 的 `component3d.d.ts`），**不从 `@kit.ArkGraphics3D` 导入**，直接全局使用即可。正确 import 仅包含 Scene/Camera/Material/Shader 等类型。详见下方"编译验证记录"。

**问题1: 导入模块失败**
```
Error: Cannot find module '@kit.ArkGraphics3D'
```
解决方法: 确保HarmonyOS SDK版本>=API 12，在oh-package.json5中添加依赖声明，检查DevEco Studio配置。

**问题2: 类型定义错误**
```
Error: Property 'clearCoat' does not exist on type 'Material'
```
解决方法: 使用类型断言`(material as MetallicRoughnessMaterial).clearCoat`，检查材质类型是否为METALLIC_ROUGHNESS，确保API version>=20。

**问题3: $rawfile路径错误**
```
Error: Resource not found: gltf/CubeWithFloor/glTF/AnimatedCube.glb
```
解决方法: 确保资源文件位于`resources/rawfile/`目录下，路径使用$rawfile('...')包装。

**问题4: Promise未等待**
```
Error: Cannot access property of null or undefined
```
解决方法: 使用async/await等待Promise完成，添加try-catch错误处理。

**问题5: Shader文件格式错误**
```
Error: Shader compilation failed
```
解决方法: 确保shader文件符合JSON格式规范，检查vertex/fragment shader已编译为.spv格式，使用Vulkan SDK的glslangValidator工具验证。

**问题6: 枚举值无效**
```
Error: Invalid blend factor: 'invalid_value'
```
解决方法: 查阅文档中的有效枚举值列表，确保枚举值使用小写字符串格式。

## 常见问题与解决方法

### Q1: Shader材质创建后无法显示效果
**原因**: Shader资源未创建或未正确绑定到材质
**解决方法**:
- 确保Shader资源已通过createShader()创建
- 检查绑定代码: `(shaderMat as ShaderMaterial).colorShader = shader`
- 验证.shader文件路径和格式，参考shader资源文件格式要求文档

### Q2: PBR材质属性设置无效
**原因**: 模型不包含对应PBR属性或API版本不支持
**解决方法**:
- 检查模型是否包含对应材质参数(如clearCoat)
- 确认API version>=20(部分PBR属性从此版本开始)
- 使用默认值或降级方案: `mrMaterial.clearCoat.factor = { x: 0, y: 0, z: 0, w: 1 }`
- 选择包含对应属性的模型(如CompareClearcoat模型)

### Q3: 材质无法应用到模型
**原因**: Geometry节点路径错误或mesh结构不完整
**解决方法**:
- 检查节点路径: `scene.getNodeByPath('rootNode_/path/to/node')`
- 验证mesh和subMeshes是否存在: `geom.mesh.subMeshes[0]`
- 确保材质绑定代码: `geom.mesh.subMeshes[0].material = material`
- 清除materialOverride: `geom.mesh.materialOverride = undefined`

### Q4: 如何创建透明材质效果
**原因**: 需要正确配置颜色混合状态
**解决方法**:
- 在.shader的colorBlendState中设置`enableBlend: true`
- 配置混合因子: `srcColorBlendFactor: "one"`, `dstColorBlendFactor: "one_minus_src_alpha"`
- 在fragment shader中输出带有alpha通道的颜色值

### Q5: 如何配置深度测试
**原因**: 需要正确配置深度模板状态
**解决方法**:
- 在.shader的depthStencilState中设置`enableDepthTest: true`, `enableDepthWrite: true`
- 配置`depthCompareOp`，常用值为`"less"`或`"less_or_equal"`

### Q6: 环境图片显示不正确
**原因**: 图片格式或分辨率不符合要求
**解决方法**:
- 使用等距柱状投影的全景图片
- 推荐分辨率2048x1024或更高
- 图片格式建议使用HDR格式(.ktx)或高质量.png/.jpg

### Q7: 环境光强度设置后效果不明显
**原因**: indirectDiffuseFactor参数设置过低
**解决方法**:
- 提高indirectDiffuseFactor各分量值，建议范围[0.5, 1.5]
- 同时调整indirectSpecularFactor和environmentMapFactor
- 确保环境图片亮度足够

### Q8: 如何恢复原始材质
**原因**: 需要撤销材质修改或测试对比效果
**解决方法**:
- 修改前记录原始材质: `originalMat = geom.mesh.subMeshes[0].material`
- 恢复时重新赋值: `geom.mesh.subMeshes[0].material = originalMat`
- 清除materialOverride: `geom.mesh.materialOverride = undefined`

### Q9: 如何释放图片资源
**原因**: 资源不再使用需要释放内存
**解决方法**:
- 调用Image.destroy()方法释放资源
- 在组件销毁或页面卸载时调用destroy()

### Q10: 系统内置shader和自定义shader的区别
**原因**: 需要理解两种shader的使用场景
**解决方法**:
- 系统内置shader: 使用`3dshaders://`协议，提供基础渲染功能
- 自定义shader: 使用`appshaders://`协议，可实现特殊渲染效果

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "sceneLoaded": "AnimatedCube.glb",
  "resourcesCreated": {
    "shader": { "name": "customShader", "uri": "shaders/custom_shader/custom_material_sample.shader" },
    "image": { "name": "image", "width": 512, "height": 512 },
    "material": { "name": "shaderMaterial或pbrMaterial", "type": "SHADER或METALLIC_ROUGHNESS" },
    "environment": { "name": "env", "backgroundType": "BACKGROUND_EQUIRECTANGULAR" }
  },
  "appliedTo": {
    "geometry": "rootNode_/Unnamed Node 1/AnimatedCube",
    "scene": "environment applied"
  },
  "apiUsed": [
    "Scene.load",
    "Scene.getResourceFactory",
    "SceneResourceFactory.createShader",
    "SceneResourceFactory.createImage",
    "SceneResourceFactory.createMaterial",
    "SceneResourceFactory.createEnvironment",
    "Scene.getNodeByPath",
    "Geometry.mesh.subMeshes[0].material",
    "Scene.environment"
  ],
  "warnings": [],
  "errors": []
}
```

## 参考文档

- [Shader资源文件格式指南](references/arkgraphics3d-shader-resource-guide.md)
- [Shader资源API参考](references/arkgraphics3d-shader-resource.md)
- [图片资源开发指南](references/arkgraphics3d-resource-image-guide.md)
- [材质资源开发指南](references/arkgraphics3d-resource-material.md)
- [环境资源开发指南](references/arkgraphics3d-resource-environment-guide.md)
- [SceneResource API参考](references/js-apis-inner-scene-resources.md)
- [Scene类型参考](references/js-apis-inner-scene-types.md)
- [Scene内部API参考](references/js-apis-inner-scene.md)
- [Scene公共API参考](references/js-apis-scene.md)

## 示例代码

- [创建Shader资源](assets/create_shader.ets): 创建.shader文件并配置渲染管线状态
- [使用Shader材质](assets/use_shader_material.ets): 创建Shader材质并应用到几何体
- [基础shader配置](assets/basic_shader.json): 包含必需字段的基础shader JSON配置
- [图片资源示例](assets/arkgraphics3d-image-resource-example.ets): 创建图片资源并绑定到材质
- [PBR材质示例](assets/example_pbr_material.ets): 创建PBR材质并设置清漆层属性
- [Shader材质示例](assets/example_shader_material.ets): 完整Shader材质创建和绑定流程
- [环境资源示例](assets/environment_example.ets): 创建环境并应用到3D场景
