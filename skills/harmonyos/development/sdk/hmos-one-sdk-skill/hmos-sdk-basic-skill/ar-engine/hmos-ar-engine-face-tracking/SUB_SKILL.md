---
name: hmos-ar-engine-face-tracking
description: 使用AR Engine进行人脸跟踪，获取人脸位姿、几何数据和微表情数据，支持ArkTS与C/C++开发及前置相机多人脸识别(最多3个)，需设备支持ARENGINE_FEATURE_TYPE_FACE特性且人脸跟踪从6.1.0(23)开始，不提供身份认证或比对功能，适用于人脸特效滤镜、表情识别、虚拟形象、人脸建模等AR应用场景
---

# 人脸跟踪技能

## 功能描述

本技能提供HarmonyOS AR Engine的人脸跟踪能力，通过前置相机实时识别和跟踪人脸，获取人脸位姿、几何数据（顶点坐标、三角形索引、纹理坐标）和微表情数据（表情类型、强度）。支持ArkTS与C/C++两种开发语言，支持多人脸同时识别（最多3个）。适用于人脸特效滤镜、表情识别、虚拟形象、人脸建模等AR应用场景。

### 核心能力

- 人脸跟踪：实时检测和跟踪环境中的多个人脸
- 位姿获取：获取人脸在世界坐标系中的位置和旋转信息
- 几何信息：获取人脸Mesh网格数据，包括顶点、三角形、纹理坐标、语义标签
- 微表情识别：获取人脸微表情数据，支持表情分析和动画驱动
- 视图矩阵：获取人脸视图矩阵，用于3D渲染MVP矩阵生成

## 使用场景

### 触发词
- "人脸跟踪"
- "AR人脸识别"
- "人脸几何数据"
- "人脸微表情"
- "AR表情识别"
- "人脸特效"
- "人脸位姿获取"

### 能做
- 创建人脸跟踪AR会话并配置人脸跟踪模式（单/多人脸）
- 实时检测和跟踪环境中的人脸，获取追踪状态
- 获取人脸在世界坐标系中的位姿（位置和旋转四元数）
- 获取人脸几何信息（Mesh网格数据、顶点、三角形索引、纹理坐标）
- 获取人脸微表情数据（BlendShapes类型与强度）
- 获取人脸视图矩阵用于3D渲染
- 支持ArkTS与C/C++两种开发语言
- 支持前置相机人脸跟踪（C/C++亦支持后置）

### 绝不做
- 不提供人脸识别或身份认证功能
- 不提供人脸比对或人脸检索功能
- 不处理人脸图像存储或传输
- 不处理非人脸AR场景（如平面检测、图像跟踪）
- 不替代完整的3D渲染引擎
- 不直接操作相机硬件，只通过AR Engine API访问

### 补充
- 需要设备支持ARENGINE_FEATURE_TYPE_FACE特性
- 人脸跟踪能力从API 6.1.0(23)开始支持部分Phone、Tablet、TV设备
- 多人脸模式下最多同时跟踪3个人脸
- 人脸几何数据和微表情数据需要手动释放，避免内存泄漏
- ArkTS需相机、陀螺仪、加速度计三项权限；C/C++需相机权限

## 调用规范和规则

### 输入约束
- 设备要求：必须支持ARENGINE_FEATURE_TYPE_FACE特性
- API版本：最低5.0.0(12)（C/C++）/ 5.1.0(18)（ArkTS），人脸跟踪特性从6.1.0(23)开始
- 权限要求：
  - ArkTS：ohos.permission.CAMERA、ohos.permission.GYROSCOPE、ohos.permission.ACCELEROMETER
  - C/C++：ohos.permission.CAMERA
- 相机设置：推荐使用前置相机（FRONT）
- 人脸数量：单人脸模式最多1个，多人脸模式最多3个

### 执行约束
- ArkTS：必须在onFrameUpdate回调中处理人脸数据，每帧处理完成后调用release()释放资源
- C/C++：每帧处理应在33ms内完成（30fps），需调用HMS_AREngine_ARSession_Update更新帧
- 内存管理：必须释放创建的AR对象（Session、Config、Frame、Geometry、BlendShapes、Pose等）
- 线程安全：AR Engine API应在主线程或渲染线程调用
- C/C++：需要XComponent组件显示相机预览画面

### 内容约束
- 禁止在主线程执行耗时操作
- 禁止跨帧保留未释放的几何数据对象
- 禁止在未初始化AR会话时调用人脸跟踪API
- 必须校验AR Session状态和对象有效性
- 必须处理所有可能的错误码

### 降级约束
- 设备不支持：提示用户设备不支持人脸跟踪特性，建议使用其他设备
- 权限不足：提示用户授予相机权限，否则无法使用人脸跟踪功能
- 相机不可用：提示用户检查相机权限和硬件状态
- 追踪丢失：暂停渲染AR内容，等待重新检测到人脸
- 多人脸超限：启用多人脸模式或提示用户减少人脸数量

## 调用流程和步骤

本技能支持ArkTS与C/C++两种语言，开发者根据项目语言选择对应路径。

### ArkTS 路径

#### 步骤1：开发准备

前置校验：
1. 使用arViewController.isARTypeSupported检查设备是否支持ARENGINE_FEATURE_TYPE_FACE特性
2. 申请相机、陀螺仪、加速度计权限
3. 创建AR会话管理页面

权限申请：
```typescript
import { abilityAccessCtrl, PermissionRequestResult} from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

async requestPermissions(): Promise<boolean> {
    try {
        let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
        let context: Context = this.getUIContext().getHostContext() as Context;
        let granted = false;
        let data: PermissionRequestResult =await atManager.requestPermissionsFromUser(context, [
            'ohos.permission.CAMERA',
            'ohos.permission.GYROSCOPE',
            'ohos.permission.ACCELEROMETER']);
        this.hasPermission = data.authResults.every((status: number): boolean => {
              return status === abilityAccessCtrl.PermissionStatus.GRANTED;
            });
        if (this.hasPermission) {
            console.info('Permissions granted');
        } else {
            console.error('Permissions denied');
        }
    } catch (err) {
        const error: BusinessError = err as BusinessError;
        console.error('Failed to request permissions: ' + error.message);
    }
}
```

#### 步骤2：初始化AR会话

导入模块并创建ARViewContext，配置type为FACE、cameraLensFacing为FRONT、multiFaceMode为MULTIFACE_ENABLE：
```typescript
import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';

@Component
struct ARFace {
  @State arContext?: arViewController.ARViewContext = undefined;

  private initARView(): void {
    Scene.load().then((scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      viewContext.callback = new ARViewCallbackImpl();
      viewContext.config = {
        type: arEngine.ARType.FACE,
        planeFindingMode: arEngine.ARPlaneFindingMode.DISABLED,
        semanticMode: arEngine.ARSemanticMode.NONE,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO,
        cameraLensFacing: arEngine.ARCameraLensFacing.FRONT,
        multiFaceMode: arEngine.ARMultiFaceMode.MULTIFACE_ENABLE
      };
      viewContext.init().then(() => {
        this.arContext = viewContext;
      }).catch((err: BusinessError) => {
        console.error(`Failed to init ARView. Code: ${err.code}, message: ${err.message}.`);
      });
    });
  }

  build() {
    NavDestination() {
      RelativeContainer() {
        if (this.arContext) {
          ARView({ context: this.arContext }).height('100%').width('100%')
        }
      }
    }
    .onAppear(() => { this.initARView(); })
    .onWillDisappear(() => { this.arContext?.destroy(); })
    .onShown(() => { this.arContext?.resume(); })
    .onHidden(() => { this.arContext?.pause(); })
    .hideTitleBar(true).hideBackButton(true).hideToolBar(true)
  }
}
```

生命周期说明：onAppear初始化、onWillDisappear销毁、onShown恢复、onHidden暂停。

#### 步骤3：获取人脸数据

在onFrameUpdate回调中，通过ARSession.getFrame获取当前帧，getAllTrackables(FACE)获取人脸对象，再取几何数据和微表情数据：

> **注意**：`ARGeometry.getVertices()`、`ARGeometry.getIndices()`、`ARBlendShapes.getData()` 返回的是 `ArrayBuffer`（不是 `Array<number>`），不能直接用 `.length` 访问长度。需通过 `Float32Array`/`Uint32Array` 等类型化数组视图访问元素个数与内容（`ArrayBuffer` 只有 `.byteLength`，无 `.length`）。`ARBlendShapes.getTypes()` 返回 `Array<ARBlendShapeType>`，可直接用 `.length`。

```typescript
let face: arEngine.ARFace;
let faceGeometry: arEngine.ARGeometry;
let faceBlendShapes: arEngine.ARBlendShapes;

class ARViewCallbackImpl extends arViewController.ARViewCallback {
  onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): void {
    if (!ctx.session) { return; }
    let arSession: arEngine.ARSession = ctx.session;
    try {
      let frame: arEngine.ARFrame = arSession.getFrame();
      if (frame) {
        let trackables: Array<arEngine.ARTrackable> =
          arSession.getAllTrackables(arEngine.ARTrackableType.FACE);
        for (let i = 0; i < trackables.length; ++i) {
          if (trackables[i].state !== arEngine.ARTrackingState.TRACKING) {
            console.error('Face not in tracking state');
            continue;
          }
          face = trackables[i] as arEngine.ARFace;
          faceGeometry = face.getGeometry();
          faceBlendShapes = face.getBlendShapes();
          if (faceGeometry) {
            let vertices: ArrayBuffer = faceGeometry.getVertices();
            let indices: ArrayBuffer = faceGeometry.getIndices();
            let verticesView: Float32Array = new Float32Array(vertices);
            let indicesView: Uint32Array = new Uint32Array(indices);
            console.info('vertices count: ' + verticesView.length + ', indices count: ' + indicesView.length);
          }
          if (faceBlendShapes) {
            let data: ArrayBuffer = faceBlendShapes.getData();
            let types: Array<arEngine.ARBlendShapeType> = faceBlendShapes.getTypes();
            let dataView: Float32Array = new Float32Array(data);
            console.info('blend shapes count: ' + dataView.length + ', types count: ' + types.length);
          }
          faceGeometry.release();
          faceBlendShapes.release();
        }
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to update frame. Code: ${err.code}, message: ${err.message}.`);
    }
  }
}
```

### C/C++ 路径

#### 步骤1：创建AR会话并配置人脸跟踪模式

使用HMS_AREngine_ARSession_Create_Human_Perception创建会话，设置ARType为FACE、可选前置相机和多人脸模式：
```cpp
#include <ar_engine_core.h>

AREngine_ARSession* arSession = nullptr;
AREngine_ARConfig* arConfig = nullptr;
AREngine_ARFrame* arFrame = nullptr;

AREngine_ARStatus status = HMS_AREngine_ARSession_Create_Human_Perception(nullptr, nullptr, &arSession);
status = HMS_AREngine_ARConfig_Create(arSession, &arConfig);
// 设置AR类型为人脸跟踪
status = HMS_AREngine_ARConfig_SetARType(arSession, arConfig, ARENGINE_TYPE_FACE);
// （可选）设置前置相机
status = HMS_AREngine_ARConfig_SetCameraLensFacing(arSession, arConfig, ARENGINE_CAMERA_FACING_FRONT);
// （可选）设置多人脸模式（最多3个）
status = HMS_AREngine_ARConfig_SetMultiFaceMode(arSession, arConfig, ARENGINE_MULTIFACE_ENABLE);
// 应用配置并创建帧对象
status = HMS_AREngine_ARSession_Configure(arSession, arConfig);
status = HMS_AREngine_ARFrame_Create(arSession, &arFrame);
```

#### 步骤2：帧更新并获取人脸信息

每帧调用ARSession_Update更新数据，获取人脸列表后遍历处理位姿、几何、微表情：
```cpp
// 更新AR Engine每帧计算结果（30fps）
AREngine_ARStatus status = HMS_AREngine_ARSession_Update(arSession, arFrame);
if (status != ARENGINE_SUCCESS) { return; }

// 获取所有人脸
AREngine_ARTrackableList* faceList = nullptr;
HMS_AREngine_ARTrackableList_Create(arSession, &faceList);
HMS_AREngine_ARSession_GetAllTrackables(arSession, ARENGINE_TRACKABLE_FACE, faceList);

int32_t faceCount = 0;
HMS_AREngine_ARTrackableList_GetSize(arSession, faceList, &faceCount);

for (int i = 0; i < faceCount; ++i) {
    AREngine_ARTrackable* trackable = nullptr;
    HMS_AREngine_ARTrackableList_AcquireItem(arSession, faceList, i, &trackable);
    AREngine_ARFace* face = reinterpret_cast<AREngine_ARFace*>(trackable);

    // 获取人脸中心点位姿
    AREngine_ARPose* facePose = nullptr;
    HMS_AREngine_ARPose_Create(arSession, nullptr, 0, &facePose);
    HMS_AREngine_ARFace_GetCenterPose(arSession, face, facePose);

    // 获取视图矩阵（4x4，用于渲染MVP）
    float viewMatrix[16];
    HMS_AREngine_ARFace_AcquireViewMatrix(arSession, face, viewMatrix, 16);

    HMS_AREngine_ARPose_Destroy(facePose);
}
HMS_AREngine_ARTrackableList_Destroy(faceList);
```

#### 步骤3：获取人脸几何信息

获取Mesh网格数据（三角形数量、顶点、索引、纹理坐标、语义标签）：
```cpp
AREngine_ARFaceGeometry* geometry = nullptr;
HMS_AREngine_ARFace_AcquireGeometry(arSession, face, &geometry);

int32_t triangleCount = 0;
HMS_AREngine_ARFaceGeometry_GetTriangleCount(arSession, geometry, &triangleCount);

int32_t verticesSize = 0;
HMS_AREngine_ARFaceGeometry_GetVerticesSize(arSession, geometry, &verticesSize);
const float* vertices = nullptr;
HMS_AREngine_ARFaceGeometry_AcquireVertices(arSession, geometry, &vertices);

int32_t indicesSize = 0;
HMS_AREngine_ARFaceGeometry_GetIndicesSize(arSession, geometry, &indicesSize);
int32_t* indices = nullptr;
HMS_AREngine_ARFaceGeometry_AcquireIndices(arSession, geometry, &indices);

// 纹理坐标（可选）
int32_t texCoordSize = 0;
HMS_AREngine_ARFaceGeometry_GetTexCoordSize(arSession, geometry, &texCoordSize);
const float* texCoords = nullptr;
HMS_AREngine_ARFaceGeometry_AcquireTexCoord(arSession, geometry, &texCoords);

// 使用完毕后必须释放
HMS_AREngine_ARFaceGeometry_Release(geometry);
```

#### 步骤4：获取人脸微表情数据

获取BlendShapes类型标签和数据（表情变化程度）：
```cpp
AREngine_ARFaceBlendShapes* blendShapes = nullptr;
HMS_AREngine_ARFace_AcquireBlendShapes(arSession, face, &blendShapes);

int32_t count = 0;
HMS_AREngine_ARFaceBlendShapes_GetCount(arSession, blendShapes, &count);

const AREngine_ARAnimojiBlendShape* types = nullptr;
HMS_AREngine_ARFaceBlendShapes_AcquireTypes(arSession, blendShapes, &types);

const float* data = nullptr;
HMS_AREngine_ARFaceBlendShapes_AcquireData(arSession, blendShapes, &data);

// 使用完毕后必须释放
HMS_AREngine_ARFaceBlendShapes_Release(blendShapes);
```

#### 步骤5：资源释放

停止AR会话并按序释放所有AR对象，避免内存泄漏：
```cpp
HMS_AREngine_ARSession_Pause(arSession);
HMS_AREngine_ARFrame_Destroy(arFrame);
HMS_AREngine_ARConfig_Destroy(arConfig);
HMS_AREngine_ARSession_Destroy(arSession);
```

### 错误处理

ArkTS通过try-catch捕获BusinessError，按错误码处理；C/C++通过检查AREngine_ARStatus返回值处理：
```typescript
// ArkTS 错误处理示例
try {
  let frame: arEngine.ARFrame = arSession.getFrame();
} catch (error) {
  const err: BusinessError = error as BusinessError;
  switch (err.code) {
    case 1009200001: console.error('AR Engine operation failed'); break;
    case 1009200010: console.error('Camera unavailable, check permission'); break;
    case 201: console.error('Permission not granted'); break;
    default: console.error(`Unknown error: ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 0 (ARENGINE_SUCCESS) | 操作成功 | 继续执行后续操作 |
| 201 | 权限未授予 | 申请相机/陀螺仪/加速度计权限并提示用户授权 |
| 401 | 参数无效 | 检查传入参数的有效性 |
| 801 | 设备不支持 | 提示用户使用支持ARENGINE_FEATURE_TYPE_FACE的设备 |
| 1009200001 | AR Engine操作失败/致命错误 | 检查AR会话是否正确初始化，必要时重启会话 |
| 1009200002 | AR会话已暂停 | 调用Resume恢复会话 |
| 1009200004 | 未处于跟踪状态 | 等待人脸重新检测，调整光线或朝向 |
| 1009200007 | 不支持的配置 | 检查AR配置参数是否正确 |
| 1009200008 | 资源耗尽 | 释放未使用的资源，减少人脸数量或重启应用 |
| 1009200009 | 服务不可用 | 检查设备API版本和特性支持，重启应用 |
| 1009200010 | 相机不可用 | 检查相机权限和相机硬件状态 |
| 1009200011 | 图片数量超限 | 减少添加的图片数量 |
| 1009200201 | ARView无效操作 | 检查ARViewContext状态 |

## 编译和修复问题

### 依赖声明

ArkTS：
```json
{
  "dependencies": {
    "@kit.AREngine": "^5.1.0",
    "@kit.ArkGraphics3D": "^5.1.0",
    "@kit.BasicServicesKit": "^5.1.0"
  }
}
```

C/C++（CMakeLists.txt）：
```cmake
include_directories(${OHOS_ROOT_PATH}/sdk/ohos/ar_engine/include)
target_link_libraries(your_target ${OHOS_ROOT_PATH}/sdk/ohos/ar_engine/lib/libar_engine.so)
```

### 权限声明

在module.json5中声明所需权限（ArkTS需三项，C/C++至少相机）：
```json
{
  "requestPermissions": [
    { "name": "ohos.permission.CAMERA", "reason": "$string:camera_reason",
      "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" } },
    { "name": "ohos.permission.GYROSCOPE", "reason": "$string:gyroscope_reason",
      "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" } },
    { "name": "ohos.permission.ACCELEROMETER", "reason": "$string:accelerometer_reason",
      "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" } }
  ]
}
```

### 环境要求
- HarmonyOS API：最低5.0.0(12)（C/C++）/ 5.1.0(18)（ArkTS），人脸跟踪特性需6.1.0(23)
- 设备支持：部分Phone、Tablet、TV（TV从6.1.0(23)开始）
- 开发环境：DevEco Studio 5.0及以上
- C/C++编译：OHOS C++编译器，需链接libar_engine.so

### 常见编译问题

问题1：找不到ar_engine_core.h头文件
- 解决：确保已安装AR Engine SDK，在CMakeLists.txt中添加头文件路径

问题2：未定义的AR Engine API引用（undefined reference）
- 解决：在CMakeLists.txt中链接libar_engine.so

问题3：Cannot find module '@kit.AREngine'
- 解决：检查项目配置，确保HarmonyOS SDK版本不低于5.1.0(18)

问题4：Device not compatible / 设备不支持
- 解决：使用arViewController.isARTypeSupported检查设备支持性

问题5：ArkTS编译报错 "Type 'ArrayBuffer' is missing the following properties from type 'number[]'"
- 原因：`ARGeometry.getVertices()`、`ARGeometry.getIndices()`、`ARBlendShapes.getData()` 返回 `ArrayBuffer`，不是 `Array<number>`，若将变量声明为 `Array<number>` 会类型不匹配
- 解决：将变量声明为 `ArrayBuffer`，并用 `Float32Array`/`Uint32Array` 视图访问元素与长度：
```typescript
let vertices: ArrayBuffer = faceGeometry.getVertices();
let verticesView: Float32Array = new Float32Array(vertices);
console.info('count: ' + verticesView.length);
```
- 注意：`ArrayBuffer` 没有 `.length` 属性（只有 `.byteLength`），直接对返回值调用 `.length` 会编译报错；若要获取元素个数必须通过类型化数组视图的 `.length`

## 常见问题与解决方法

### Q1：无法获取人脸数据 / 人脸检测不到
原因：AR会话未正确初始化或权限未授予，或光线不足、人脸未正对相机
解决方法：
- 检查ARViewContext.init()是否成功（ArkTS）或ARSession_Update返回值（C/C++）
- 确认相机、陀螺仪、加速度计权限已授予
- 检查设备是否支持ARENGINE_FEATURE_TYPE_FACE特性
- 调整光线条件，确保人脸清晰可见，正对相机，避免遮挡

### Q2：人脸追踪状态不稳定 / 跟踪丢失
原因：光线不足、人脸移动过快、遮挡严重
解决方法：
- 确保光线充足，人脸清晰可见
- 降低人脸移动速度，正脸朝向相机
- 减少面部遮挡（如口罩、眼镜）

### Q3：内存泄漏 / 应用崩溃
原因：未及时释放faceGeometry和faceBlendShapes对象
解决方法：
- 每帧处理完成后立即调用release()方法
- ArkTS：faceGeometry.release()、faceBlendShapes.release()
- C/C++：HMS_AREngine_ARFaceGeometry_Release、HMS_AREngine_ARFaceBlendShapes_Release
- 避免跨帧保留几何数据对象，确保所有AR对象都调用对应Destroy函数

### Q4：多人脸识别不准确 / 检测不到多个人脸
原因：未启用多人脸模式或人脸数量超过3个限制
解决方法：
- ArkTS：设置multiFaceMode为ARMultiFaceMode.MULTIFACE_ENABLE
- C/C++：调用HMS_AREngine_ARConfig_SetMultiFaceMode(arSession, arConfig, ARENGINE_MULTIFACE_ENABLE)
- 提示用户保持人脸数量在3个以内，调整相机距离

### Q5：微表情数据不准确
原因：人脸表情不够明显、人脸角度偏离相机、光线影响
解决方法：
- 提示用户做出明显的表情动作
- 保持人脸正对相机，在良好的光线条件下识别

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "faceCount": 1,
  "trackingState": "TRACKING",
  "facePose": {
    "position": [0, 0, 0],
    "rotation": [0, 0, 0, 1]
  },
  "geometryData": {
    "triangleCount": 1234,
    "verticesSize": 5678,
    "indicesSize": 3600,
    "hasTexCoord": true
  },
  "blendShapesData": {
    "count": 46,
    "available": true
  },
  "apiUsed": [
    "ARSession.getFrame",
    "ARSession.getAllTrackables",
    "ARFace.getGeometry",
    "ARFace.getBlendShapes",
    "ARGeometry.getVertices",
    "ARGeometry.getIndices",
    "ARGeometry.release",
    "ARBlendShapes.release"
  ]
}
```

## 参考文档

- [人脸跟踪开发指南（ArkTS）](references/api-guide.md)
- [arViewController API参考](references/api-reference-arviewcontroller.md)
- [人脸跟踪开发指南（C/C++）](references/arengine-c-face.md)
- [C/C++ API参考索引](references/api-references-c.md)
- [人脸跟踪开发指南（在线）](references/arengine-face.md)
- [AR Engine API参考（在线）](references/arengine-api-arengine.md)
- [硬件要求](references/arengine-preparations.md)

## 完整示例代码

- [ArkTS完整示例](assets/ar_face_tracking_example.ets)
- [C/C++完整示例](assets/face_tracking_example.cpp)
- [模块配置（权限声明）](assets/module.json5)
