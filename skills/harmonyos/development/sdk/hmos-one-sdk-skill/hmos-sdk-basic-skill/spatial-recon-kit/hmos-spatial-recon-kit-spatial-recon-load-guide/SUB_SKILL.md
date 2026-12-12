---
name: hmos-spatial-recon-kit-spatial-recon-load-guide
description: 加载3DGS模型到场景中,支持MP4/PLY/GLB格式,最大文件200MB,适用于3D渲染、AR/VR场景
---

# 加载3DGS模型技能

## 功能描述

本技能用于在HarmonyOS应用中加载3DGS(3D Gaussian Splatting)模型到3D场景中。支持MP4、PLY、GLB三种格式的3DGS模型文件加载,通过Spatial Recon Kit提供的API实现模型的加载和渲染。加载后的模型可以挂载到场景的任意节点,支持设置数据偏移量,适用于3D可视化、AR/VR应用、虚拟展示等场景。

## 使用场景

### 触发词
- "加载3DGS模型"
- "加载3D Gaussian Splatting模型"
- "导入3DGS文件"
- "添加3DGS渲染对象"
- "Spatial Recon Kit加载模型"

### 能做
- 加载MP4/PLY/GLB格式的3DGS模型文件
- 将3DGS模型挂载到指定的场景节点
- 设置模型数据的偏移量
- 获取GSNode对象进行后续操作(位置、旋转、缩放等)
- 在多个场景间共享渲染资源

### 绝不做
- 不支持非MP4/PLY/GLB格式的3DGS模型
- 不处理模型文件的大小超过200MB的情况
- 不负责模型的创建或编辑(仅加载已有模型)
- 不处理模型的动画或交互逻辑
- 不替代ArkGraphics 3D的基础场景管理功能

### 补充
- 必须先加载GSPlugin插件ID才能调用加载接口
- 加载的模型路径必须是应用可访问的沙箱路径或rawfile路径
- offset参数默认为0,仅在模型文件包含多个数据段时需要设置
- 需要配合ArkGraphics 3D的Scene和Component3D组件使用
- API版本要求: HarmonyOS 6.0.1(21)及以上
- `Component3D` 是 ArkUI 内置组件,**无需** `import`(也不能从 `@kit.ArkGraphics3D` 导入);`Scene`/`RenderContext`/`Node` 等场景对象才从 `@kit.ArkGraphics3D` 导入(见问题7)
- ArkTS 严格模式: 给 `Node` 的 position/rotation/scale 赋值对象字面量需先用 `Position3`/`Quaternion`/`Scale3` 标注局部变量;`catch (err)` 的 `err` 为 `unknown`,不能直接 `throw err`(见问题8、问题9)

## 调用规范和规则

### 输入约束
- 文件格式: 仅支持MP4、PLY、GLB三种格式
- 文件大小: 单个模型文件最大200MB
- 文件路径: 必须是有效的沙箱路径或rawfile路径(如"OhosRawFile://assets/model.glb")
- offset范围: 0到文件大小-1之间的整数,默认为0
- parent节点: 必须是有效的Node对象或null

### 执行约束
- 最大耗时: 模型加载耗时取决于文件大小,大文件(>100MB)可能需要10-30秒
- 最大并发: 同一场景不建议同时加载超过5个3DGS模型
- 插件加载: 必须先调用loadPlugin加载GSPlugin.PLUGIN_ID
- RenderContext检查: 加载前必须确保RenderContext不为null

### 内容约束
- 禁止推测: 不允许推测API参数或返回值类型,必须参考API文档
- 禁止硬编码: 文件路径应使用变量而非硬编码字符串
- 禁止跳过校验: 必须检查RenderContext、Scene、parent节点是否有效
- 禁止异常忽略: 必须使用try-catch捕获加载异常并处理

### 降级约束
- RenderContext为null: 提示"渲染上下文未初始化"并终止流程
- 插件加载失败: 提示"插件加载失败"并提供重试方案
- 模型文件不存在: 提示"模型文件路径错误"并建议检查路径
- 模型格式不支持: 提示"仅支持MP4/PLY/GLB格式"
- 文件过大(>200MB): 提示"文件大小超限,建议压缩或分片"

## 调用流程和步骤

### 步骤1: 准备阶段

**前置校验**:
1. 检查API版本是否满足要求(HarmonyOS 6.0.1及以上)
2. 验证模型文件是否存在且格式正确
3. 确认应用已导入必要的Kit模块

**参数准备**:
```typescript
// 导入必要模块
import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext } from '@kit.ArkGraphics3D';

// 准备模型参数
const modelUri = "OhosRawFile://assets/gltf/model.glb"; // 3DGS模型路径
const dataOffset = 0; // 数据偏移量
```

### 步骤2: 获取渲染上下文

**示例代码**:
```typescript
// 获取默认渲染上下文
let renderContext: RenderContext | null = Scene.getDefaultRenderContext();

// 检查渲染上下文是否有效
if (renderContext === null) {
  console.error('RenderContext is null, cannot load 3DGS model');
  throw new Error('渲染上下文未初始化');
}
```

### 步骤3: 加载GSPlugin插件

**示例代码**:
```typescript
// 加载3DGS插件(必须先加载插件才能调用后续API)
try {
  const pluginLoaded = await renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
  if (!pluginLoaded) {
    console.error('GSPlugin load failed');
    throw new Error('插件加载失败');
  }
  console.info('GSPlugin loaded successfully');
} catch (error) {
  console.error('Load plugin error:', error);
  throw error;
}
```

### 步骤4: 创建或加载场景

**示例代码**:
```typescript
// 方式1: 创建空场景
let scene: Scene = await Scene.load();

// 方式2: 从glTF/glb文件加载场景(如果模型已包含场景信息)
// let scene: Scene = await Scene.load($rawfile("gltf/scene.glb"));

// 检查场景根节点
if (scene.root === null) {
  console.error('Scene root node is null');
  throw new Error('场景根节点无效');
}
```

### 步骤5: 配置加载参数

**示例代码**:
```typescript
// 创建GSImportSettings对象
const importSettings: spatialRender.GSImportSettings = {
  uri: modelUri,      // 模型文件路径
  offset: dataOffset  // 数据偏移量(默认0)
};

// 选择挂载节点(可选)
// 如果不传parent参数,模型会自动挂载到scene.root
const parentNode = scene.root; // 或指定其他Node节点
```

### 步骤6: 调用loadGSNode加载模型

**示例代码**:
```typescript
// 加载3DGS模型
try {
  const gsNode: spatialRender.GSNode = await spatialRender.GSPlugin.loadGSNode(
    scene,           // 目标场景
    importSettings,  // 加载设置
    parentNode       // 挂载节点(可选)
  );
  
  console.info('3DGS model loaded successfully');
  console.info('GSNode path:', gsNode.path);
  
  // 返回GSNode对象供后续操作
  return gsNode;
} catch (error) {
  console.error('Load GSNode failed:', error);
  throw new Error('模型加载失败');
}
```

### 步骤7: 后续操作(可选)

> **ArkTS 规范提示**: 给 `Node` 属性(position/rotation/scale)赋值对象字面量时,必须先用已声明的类型别名(`Position3`/`Quaternion`/`Scale3`)标注局部变量,再赋值;直接 `gsNode.rotation = { x, y, z, w }` 会触发 `arkts-no-untyped-obj-literals`(见问题8)。

**示例代码**:
```typescript
import { Position3, Quaternion, Scale3 } from '@kit.ArkGraphics3D';

// 设置模型位置
const pos: Position3 = { x: 0, y: 1, z: -3 };
gsNode.position = pos;

// 设置模型旋转
const rot: Quaternion = { x: 0, y: 0, z: 0, w: 1 };
gsNode.rotation = rot;

// 设置模型缩放
const scl: Scale3 = { x: 1, y: 1, z: 1 };
gsNode.scale = scl;

// 设置模型可见性
gsNode.visible = true;
```

### 步骤8: 错误处理

**完整错误处理示例**:
```typescript
async function load3DGSModel(uri: string, offset: number = 0): Promise<spatialRender.GSNode | null> {
  try {
    // 步骤1: 检查参数
    if (!uri || uri.trim() === '') {
      throw new Error('模型路径不能为空');
    }
    
    // 步骤2: 获取渲染上下文
    const renderContext = Scene.getDefaultRenderContext();
    if (!renderContext) {
      throw new Error('渲染上下文未初始化');
    }
    
    // 步骤3: 加载插件
    const pluginLoaded = await renderContext.loadPlugin(spatialRender.GSPlugin.PLUGIN_ID);
    if (!pluginLoaded) {
      throw new Error('GSPlugin插件加载失败');
    }
    
    // 步骤4: 创建场景
    const scene = await Scene.load();
    if (!scene || !scene.root) {
      throw new Error('场景创建失败');
    }
    
    // 步骤5: 配置参数
    const settings: spatialRender.GSImportSettings = { uri, offset };
    
    // 步骤6: 加载模型
    const gsNode = await spatialRender.GSPlugin.loadGSNode(scene, settings, scene.root);
    
    console.info('3DGS模型加载成功');
    return gsNode;
    
  } catch (error) {
    const errMsg = error instanceof Error ? error.message : String(error);
    console.error('加载3DGS模型失败:', errMsg);
    
    // 根据错误类型提供具体建议
    if (errMsg.includes('RenderContext')) {
      console.warn('建议: 检查Component3D组件是否已正确初始化');
    } else if (errMsg.includes('plugin')) {
      console.warn('建议: 确认设备支持Spatial Recon Kit功能');
    } else if (errMsg.includes('场景')) {
      console.warn('建议: 检查Scene.load调用是否正确');
    } else if (errMsg.includes('路径')) {
      console.warn('建议: 验证模型文件路径是否正确,格式是否为MP4/PLY/GLB');
    }
    
    return null;
  }
}
```

## 错误码说明

| 错误类型 | 错误说明 | 解决方法 |
|---------|---------|---------|
| RENDER_CONTEXT_NULL | 渲染上下文为null | 检查Component3D组件是否已初始化,确保在UI渲染后调用 |
| PLUGIN_LOAD_FAILED | GSPlugin插件加载失败 | 确认设备API版本>=6.0.1,检查设备是否支持Spatial Recon Kit |
| SCENE_LOAD_FAILED | 场景创建或加载失败 | 检查Scene.load()调用,验证glTF/glb文件路径 |
| MODEL_FILE_NOT_FOUND | 模型文件不存在 | 验证uri路径是否正确,检查文件是否在rawfile或沙箱目录中 |
| MODEL_FORMAT_UNSUPPORTED | 模型格式不支持 | 仅支持MP4/PLY/GLB格式,转换模型格式后重试 |
| MODEL_SIZE_EXCEEDED | 模型文件大小超限(>200MB) | 建议压缩模型或使用分片加载方案 |
| GSNODE_LOAD_FAILED | GSNode加载失败 | 检查offset参数是否正确,验证模型数据完整性 |
| INVALID_PARENT_NODE | 挂载节点无效 | 确保parent节点是有效的Node对象且存在于场景中 |

## 编译和修复问题

### 依赖声明

> **重要**: `@kit.SpatialReconKit` 与 `@kit.ArkGraphics3D` 由 HarmonyOS SDK 提供,**无需**在 `oh-package.json5` 的 `dependencies` 中声明。仅需在 `build-profile.json5` 中将 `compatibleSdkVersion` 设为 `6.0.1(21)` 及以上,即可在源码中 `import { spatialRender } from '@kit.SpatialReconKit'`。

**build-profile.json5**(工程级,关键片段):
```json5
{
  "app": {
    "products": [
      {
        "name": "default",
        "targetSdkVersion": "6.1.1(24)",
        "compatibleSdkVersion": "6.1.1(24)",
        "runtimeOS": "HarmonyOS",
        "buildOption": {
          "strictMode": {
            "caseSensitiveCheck": true,
            "useNormalizedOHMUrl": true
          }
        }
      }
    ]
  }
}
```

**oh-package.json5**(工程级,仅声明测试依赖,Kit 模块不在 dependencies 中):
```json5
{
  "modelVersion": "6.1.1",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API版本: 6.0.1(21)及以上(推荐 6.1.1(24),对应 DevEco Studio 6.1.1)
- 设备支持: 需要设备支持 SystemCapability.Graphics.SpatialRender
- 开发工具: DevEco Studio 6.1.1+
- SDK Home 环境变量: `DEVECO_SDK_HOME` 指向 SDK 根目录(包含 `default\` 子目录的上一级,如 `...\DevEco Studio\sdk`),而**不是** `...\sdk\default`,否则 hvigor 报 "SDK component missing"(见问题5)

### 常见编译问题

**问题1: 找不到spatialRender模块**
```
Error: Cannot find module '@kit.SpatialReconKit'
```
**解决方法**: 
- 检查项目API版本是否>=6.0.1
- 在build-profile.json5中设置compatibleSdkVersion为6.0.1及以上
- 同步项目依赖: ohpm install

**问题2: GSPlugin未定义**
```
Error: 'GSPlugin' is not defined
```
**解决方法**:
- 确保正确导入: `import { spatialRender } from '@kit.SpatialReconKit';`
- 使用完整路径: `spatialRender.GSPlugin.PLUGIN_ID`

**问题3: Scene类型错误**
```
Error: Type 'Scene' is not assignable to type 'Scene'
```
**解决方法**:
- 检查ArkGraphics3D导入: `import { Scene, RenderContext } from '@kit.ArkGraphics3D';`
- 确认Scene对象是通过Scene.load()获取

**问题4: Promise类型不匹配**
```
Error: Type 'Promise<GSNode>' is not assignable
```
**解决方法**:
- 使用async/await正确处理Promise
- 检查返回值类型: `Promise<spatialRender.GSNode>`

**问题5: SDK component missing (hvigor 配置错误, 错误码 00303168)**
```
hvigor ERROR: 00303168 Configuration Error
Error Message: SDK component missing.
```
**原因**: `DEVECO_SDK_HOME`(或 `local.properties` 的 `sdk.dir`)指向了 `...\sdk\default`,而 hvigor 期望指向上一级 `...\sdk`(包含 `default\` 子目录的目录)。
**解决方法**: 将 `DEVECO_SDK_HOME` 指向 SDK 根目录(包含 `default\` 的目录):
```
DEVECO_SDK_HOME = {DevEco Studio安装目录}\sdk
```
并在工程根目录 `local.properties` 中:
```
sdk.dir={DevEco Studio安装目录}\\sdk
```

**问题6: Component3D 不能从 @kit.ArkGraphics3D 导入**
```
Error: 'Component3D' is not exported by '@kit.ArkGraphics3D' (or its corresponding type declarations).
```
**原因**: `Component3D` 是 ArkUI 内置组件(声明于 `openharmony/ets/component/component3d.d.ts`),`@kit.ArkGraphics3D` 仅 re-export `Scene/RenderContext/Node/Camera/Light` 等场景对象,**不导出** `Component3D`。示例资产 `assets/load_3dgs_model_complete.ets` 中的 `import { Component3D } from '@kit.ArkGraphics3D';` 会编译失败。
**解决方法**: 直接在 `build()` 中使用 `Component3D({ scene: this.scene })`,无需 import;仅导入场景对象:
```typescript
import { spatialRender } from '@kit.SpatialReconKit';
import { Scene, RenderContext } from '@kit.ArkGraphics3D';
// Component3D 是全局 ArkUI 组件,无需导入
```

**问题7: 对象字面量赋值给 Node 属性需显式类型标注 (arkts-no-untyped-obj-literals, 错误码 10605038)**
```
Error: Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)
At File: xxx.ets:NN  (定位到 node.rotation = { x: 0, y: 0, z: 0, w: 1 })
```
**原因**: ArkTS 严格模式下,直接 `node.rotation = { x, y, z, w }`(对象字面量赋值给属性)与 `return { ... }`(返回对象字面量)可能被判定为"未类型化对象字面量"。
**解决方法**: 用已声明的 interface/类型别名显式标注局部变量后再赋值或返回:
```typescript
import { Position3, Quaternion, Scale3 } from '@kit.ArkGraphics3D';

const pos: Position3 = { x: 0, y: 0, z: 0 };
node.position = pos;
const rot: Quaternion = { x: 0, y: 0, z: 0, w: 1 };
node.rotation = rot;
const scl: Scale3 = { x: 1, y: 1, z: 1 };
node.scale = scl;
node.visible = true;
```
> 同理,`GSImportSettings`、`LoadResult` 等对象字面量也应先声明带类型的局部变量:`const settings: spatialRender.GSImportSettings = { uri, offset };`

**问题8: catch 的 err 为 unknown,禁止直接 throw (arkts-limited-throw, 错误码 10605087)**
```
Error: "throw" statements cannot accept values of arbitrary types (arkts-limited-throw)
At File: xxx.ets:NN:7  (定位到 catch (err) { ... throw err; })
```
**原因**: ArkTS 中 `catch (err)` 的 `err` 为 `unknown` 类型,不允许直接 `throw err`,也不允许 `err.message` 直接访问。
**解决方法**: 转为 `Error` 实例后再抛出,用 `instanceof` 收窄类型取 message:
```typescript
} catch (err) {
  const msg: string = err instanceof Error ? err.message : JSON.stringify(err);
  console.error(`Load 3DGS model failed: ${msg}`);
  throw new Error(`Load 3DGS model failed: ${msg}`);
}
```

**问题9: 系统能力告警(非错误,可忽略)**
```
WARN: The system capacity of this api 'spatialRender' is not supported on all devices
WARN: The system capacity of this api 'GSPlugin' is not supported on all devices
WARN: The system capacity of this api 'loadGSNode' is not supported on all devices
```
**说明**: Spatial Recon Kit 的 `spatialRender`、`GSPlugin.PLUGIN_ID`、`GSPlugin.loadGSNode` 依赖 `SystemCapability.Graphics.SpatialRender` 系统能力,仅在支持该能力的设备(6.0.1(21)+ 且具备空间建模硬件)上可用,编译期输出 `system capacity` 类告警;`loadPlugin`/`loadGSNode` 等可抛异常接口还会输出"需要异常处理"告警。这些是 **WARN 而非 ERROR**,不影响 `BUILD SUCCESSFUL` 与产物生成。运行期在非支持设备上调用会抛异常,需在 try-catch 中按错误信息降级处理(见步骤8)。

## 常见问题与解决方法

### Q1: 模型加载后看不到渲染结果
**原因**: 
- Component3D组件未正确配置
- 相机未设置或相机位置不对
- 模型位置超出可视范围

**解决方法**:
1. 检查Component3D组件是否绑定Scene
2. 创建Camera并设置合适的视角(fov、nearPlane、farPlane)
3. 调整GSNode的position使其在相机可视范围内
4. 设置gsNode.visible = true

### Q2: 插件加载失败如何处理
**原因**:
- 设备API版本不满足要求
- 设备不支持Spatial Recon Kit功能
- RenderContext未初始化

**解决方法**:
1. 检查设备系统版本是否>=HarmonyOS 6.0.1
2. 在module.json5中声明必要的能力
3. 确保在Component3D渲染后调用loadPlugin
4. 添加降级方案:不支持时提示用户升级系统

### Q3: 如何加载多个3DGS模型
**原因**: 需要在同一场景显示多个模型

**解决方法**:
- 为每个模型创建不同的GSImportSettings
- 指定不同的parent节点避免冲突
- 设置不同的position位置
- 注意性能:建议不超过5个同时渲染

### Q4: 模型路径如何设置
**原因**: 文件路径格式不正确导致加载失败

**解决方法**:
- rawfile路径: 使用`"OhosRawFile://assets/model.glb"`格式
- 沙箱路径: 使用绝对路径如`"/data/storage/el2/base/files/model.glb"`
- 确保文件已正确放置在resources/rawfile目录或已写入沙箱

### Q5: offset参数如何使用
**原因**: 模型文件包含多个数据段需要指定偏移量

**解决方法**:
- 默认offset=0适用于单数据段文件
- 多段文件需根据模型文件结构设置具体offset值
- offset单位为字节,从文件起始位置计算
- 建议使用工具分析模型文件结构获取正确的offset

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "gsNodePath": "/rootNode_/gsModel_",
  "modelUri": "OhosRawFile://assets/gltf/model.glb",
  "parentNode": "scene.root",
  "dataOffset": 0,
  "apiUsed": [
    "Scene.getDefaultRenderContext()",
    "RenderContext.loadPlugin()",
    "Scene.load()",
    "spatialRender.GSPlugin.loadGSNode()"
  ],
  "kitUsed": [
    "@kit.SpatialReconKit",
    "@kit.ArkGraphics3D"
  ],
  "apiVersion": "6.0.1(21)"
}
```

## 参考文档

- [API开发指南 - 加载3DGS模型](references/spatial-recon-load.md)
- [API参考 - GSPlugin](references/spatial-recon-gsplugin.md)
- [API参考 - GSNode](references/spatial-recon-gsnode.md)
- [API参考 - GSImportSettings](references/spatial-recon-gsimport.md)

## 完整示例代码

- [ArkTS完整示例 - 加载3DGS模型](assets/load_3dgs_model_complete.ets)
- [ArkTS示例 - 多模型加载](assets/load_multiple_3dgs_models.ets)
- [ArkTS示例 - 错误处理](assets/load_3dgs_model_with_error_handling.ets)
