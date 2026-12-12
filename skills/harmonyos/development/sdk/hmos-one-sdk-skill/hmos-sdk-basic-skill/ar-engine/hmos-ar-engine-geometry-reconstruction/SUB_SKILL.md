---
name: hmos-ar-engine-geometry-reconstruction
description: 基于AR Engine高精几何重建能力实现立方体体积测量，支持ArkTS与C/C++两种语言获取立方体顶点数据、置信度和语义标签，需要设备支持ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE特性(API 6.0.0(20)+)，适用于物体体积估算、室内空间测量、立方体识别与3D建模等场景
---

# 高精几何重建（立方体体积测量）技能

## 功能描述

本技能提供基于AR Engine高精几何重建能力的立方体体积测量功能。通过AR Engine的深度感知和几何重建算法，识别并测量场景中的立方体物体，获取立方体的顶点坐标、置信度和语义标签信息。支持ArkTS与C/C++两种开发语言。

**核心能力**:
- 开启高精几何重建的立方体体积测量模式（CUBE_VOLUME）
- 获取识别到的立方体对象数据（顶点坐标、置信度、语义标签）
- 提取立方体8个顶点的3D坐标数据并计算体积
- 自动释放高精几何重建数据资源，避免内存泄漏
- 支持稠密点云数据获取

**技术原理**:
AR Engine通过摄像头采集的深度信息和视觉特征，结合AI算法进行场景几何重建，自动识别立方体形状的物体，并输出其几何参数。立方体顶点从后表面开始按逆时针方向排列。

## 使用场景

### 触发词
- "测量立方体体积"
- "体积测量"
- "高精几何重建"
- "立方体识别"
- "AR体积测量"
- "物体体积估算"
- "空间测量"
- "稠密点云"
- "ARENGINE_SEMANTIC_DENSE_MODE_CUBE_VOLUME"

### 能做
- 测量立方体形状物体的体积和空间参数
- 获取立方体的8个顶点坐标用于3D建模
- 根据置信度（0/1/2）判断测量结果的可靠性
- 区分不同类型的立方体物体（通过语义标签）
- 实时更新立方体测量数据
- 获取稠密点云数据进行环境重建

### 绝不做
- 不测量非立方体形状的物体（球体、圆柱体、不规则形状等）
- 不在设备不支持ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE时强制使用
- 不在AR会话未初始化或暂停状态下获取立方体数据
- 不处理超出1个立方体的场景（ArkTS中cubeDataSize最大为1）
- 不在数据未释放时重复获取帧数据
- 不跳过会话配置步骤直接获取数据

### 补充
- 从6.0.0(20)开始，高精几何重建能力仅支持部分Phone、部分Tablet设备
- 需要申请相机权限（ohos.permission.CAMERA）、陀螺仪权限（ohos.permission.GYROSCOPE）、加速度计权限（ohos.permission.ACCELEROMETER）
- 置信度说明：0=低置信度，1=中等置信度，2=高置信度
- C/C++开发需引入头文件ar_engine_core.h，UI层使用XComponent组件加载相机预览画面
- 完整示例代码可参考：https://gitcode.com/harmonyos_samples/arengine_-sample-code_-clientdemo_cpp

## 调用规范和规则

### 输入约束
- 设备要求：API版本≥6.0.0(20)，支持ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE特性
- AR会话必须已正确初始化并配置CUBE_VOLUME模式
- 相机、陀螺仪、加速度计权限必须已获取
- C/C++开发需配置Native开发环境，引入ar_engine_core.h头文件

### 执行约束
- 最大立方体数量：1个（cubeDataSize最大为1）
- 立方体顶点数量：固定8个顶点，每顶点3个坐标（共24个数值）
- 置信度范围：0、1、2三个等级
- 建议帧率：30fps以下，避免资源耗尽
- 每帧必须释放ARSemanticDenseData对象和ARFrame对象

### 内容约束
- 禁止在AR会话暂停状态下获取立方体数据
- 禁止在cubeDataSize为0时强行访问立方体数据
- 禁止忽略置信度判断直接使用低置信度数据
- 禁止在未释放前一帧数据时获取下一帧数据
- 必须释放所有创建的AR对象（会话、配置、帧、语义密集数据等）

### 降级约束
- 设备不支持特性：提示用户设备不支持，引导查看硬件要求文档
- 未获取权限：自动跳转到权限申请页面或提示用户手动授权
- 置信度过低（0）：建议用户调整拍摄角度或距离，重新测量
- 未识别到立方体：提示用户将摄像头对准立方体物体，保持稳定并缓慢移动

## 调用流程和步骤

### ArkTS 开发流程

#### 步骤1：权限申请和设备校验

**设备特性校验**:
```typescript
import { arEngine, arViewController } from '@kit.AREngine';
import { BusinessError } from '@kit.BasicServicesKit';

let isSupported: boolean = false;
try {
  isSupported = arViewController.isARTypeSupported(
    arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE
  );
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error(`Failed to check device support. Code: ${err.code}, Message: ${err.message}`);
}
if (!isSupported) {
  console.error('Device does not support semantic dense feature');
  return;
}
```
> **注意**：`arViewController.isARTypeSupported` 可能抛出异常，必须使用 try-catch 包裹，否则 ArkTS 编译器会告警 "Function may throw exceptions. Special handling is required."

**权限申请**:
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
> **重要编译注意**：
> - 使用 `requestPermissionOnSetting` 返回 `Array<abilityAccessCtrl.GrantStatus>`，类型明确且编译稳定。
> - 若使用 `requestPermissionsFromUser`，其返回类型 `PermissionRequestResult` **不是** `abilityAccessCtrl` 命名空间的成员（`abilityAccessCtrl.PermissionRequestResult` 会导致编译错误 "Namespace 'abilityAccessCtrl' has no exported member 'PermissionRequestResult'"）。必须通过 `import { PermissionRequestResult } from '@kit.AbilityKit'` 单独导入该类型，或使用上述 `requestPermissionOnSetting` 方案。

#### 步骤2：初始化AR会话和AR场景

创建ARViewContext并配置高精几何重建模式，关键是将semanticDenseMode设置为CUBE_VOLUME。

```typescript
import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';

let cubeVertexData: Array<number> = [];
let cubeConfidence: number = -1;
let cubeLabel: arEngine.ARSemanticPlaneLabel = arEngine.ARSemanticPlaneLabel.UNKNOWN;

@Component
struct ARSemanticDense {
  @State arContext?: arViewController.ARViewContext = undefined;

  build(): void {
    NavDestination() {
      RelativeContainer() {
        if (this.arContext) {
          ARView({ context: this.arContext })
            .height('100%').width('100%')
            .alignRules({
              center: { anchor: '__container__', align: VerticalAlign.Center },
              middle: { anchor: '__container__', align: HorizontalAlign.Center }
            })
        }
      }
    }
    .onAppear(() => { this.initARView(); })
    .onWillDisappear(() => { this.stopARView(); })
    .onShown(() => { this.resumeARView(); })
    .onHidden(() => { this.pauseARView(); })
    .hideTitleBar(true).hideBackButton(true).hideToolBar(true)
  }

  private initARView(): void {
    Scene.load().then((scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      viewContext.callback = new ARViewCallbackImpl();
      viewContext.config = {
        type: arEngine.ARType.WORLD,
        planeFindingMode: arEngine.ARPlaneFindingMode.HORIZONTAL_AND_VERTICAL,
        powerMode: arEngine.ARPowerMode.NORMAL,
        semanticDenseMode: arEngine.ARSemanticDenseMode.CUBE_VOLUME, // 开启立方体体积测量
        poseMode: arEngine.ARPoseMode.GRAVITY,
        depthMode: arEngine.ARDepthMode.DISABLED,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO
      };
      viewContext.init().then(() => {
        this.arContext = viewContext;
        console.info('Succeeded in initializing ARView with CUBE_VOLUME mode.');
      }).catch((err: BusinessError) => {
        console.error(`Failed to init ARView. Code: ${err.code}, Message: ${err.message}.`);
      });
    }).catch((err: BusinessError) => {
      console.error(`Failed to load scene. Code: ${err.code}, Message: ${err.message}.`);
    });
  }

  private stopARView(): void {
    if (!this.arContext) { return; }
    this.arContext.destroy().then(() => {
      console.info('Succeeded in destroying ARView.');
    }).catch((err: BusinessError) => {
      console.error(`Failed to destroy ARView. Code: ${err.code}, Message: ${err.message}.`);
    });
  }

  private resumeARView(): void {
    if (!this.arContext) { return; }
    try { this.arContext.resume(); } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to resume ARView. Code: ${err.code}, Message: ${err.message}.`);
    }
  }

  private pauseARView(): void {
    if (!this.arContext) { return; }
    try { this.arContext.pause(); } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to pause ARView. Code: ${err.code}, Message: ${err.message}.`);
    }
  }
}
```

#### 步骤3：获取立方体体积数据

通过ARViewCallback的onFrameUpdate方法实时获取立方体数据，每帧必须释放semanticData。

```typescript
class ARViewCallbackImpl extends arViewController.ARViewCallback {
  async onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): Promise<void> {
    if (!ctx.session) { console.warn('AR session not available'); return; }
    let arSession: arEngine.ARSession = ctx.session;
    try {
      let frame: arEngine.ARFrame = arSession.getFrame();
      if (!frame) { return; }
      let semanticData: arEngine.ARSemanticDenseData = frame.acquireSemanticDense();
      if (!semanticData) { await frame.release(); return; }

      if (semanticData.cubeDataSize > 0) {
        let cube: arEngine.ARSemanticDenseCubeData = semanticData.acquireCubeData()[0];
        cubeVertexData = cube.vertexData;
        cubeConfidence = cube.confidence;
        cubeLabel = cube.label;
        console.info(`Cube ID: ${cube.id}, Confidence: ${cubeConfidence}, Label: ${cubeLabel}`);
        if (cubeConfidence === 0) {
          console.warn('Low confidence. Suggest adjusting camera angle.');
        } else if (cubeConfidence === 2) {
          console.info('High confidence. Data reliable.');
        }
      } else {
        console.info('No cube detected in current frame');
      }
      await semanticData.release();
      await frame.release();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to update cube data. Code: ${err.code}, Message: ${err.message}.`);
    }
  }
}
```

> **编译注意事项**：
> - `onFrameUpdate` 的基类签名为 `void` 返回类型。可以使用 `async ... : Promise<void>` 重写（官方API指南推荐），也可以使用 `void` 返回类型并在内部不 await `release()` 调用（即 `semanticData.release();` 不带 await）。两种方式均可编译通过。
> - `ARFrame.acquireSemanticDense()` 返回非可选类型 `ARSemanticDenseData`，对非可选类型做 `if (!semanticData)` 判断在某些 ArkTS 严格模式下可能告警，但不会阻断编译。
> - 官方API指南（api-guide-arkts.md）中仅释放 `semanticData`，未调用 `frame.release()`。实际开发中释放 `frame` 也是安全的（`ARFrame.release()` 方法存在且返回 `Promise<void>`），可按需选择。

### C/C++ 开发流程

#### 步骤1：创建AR会话并配置高精几何重建模式

```cpp
#include <ar_engine_core.h>

AREngine_ARSession *arSession = nullptr;
AREngine_ARConfig *arConfig = nullptr;
AREngine_ARFrame *arFrame = nullptr;
AREngine_ARSemanticDenseData *arSemanticDense = nullptr;

// 创建AR会话
AREngine_ARStatus status = HMS_AREngine_ARSession_Create(nullptr, nullptr, &arSession);
if (status != ARENGINE_SUCCESS) { return; }

// 创建配置器并设置体积识别模式
status = HMS_AREngine_ARConfig_Create(arSession, &arConfig);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARSession_Destroy(arSession); return;
}

status = HMS_AREngine_ARConfig_SetSemanticDenseMode(
    arSession, arConfig, ARENGINE_SEMANTIC_DENSE_MODE_CUBE_VOLUME);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARConfig_Destroy(arConfig);
    HMS_AREngine_ARSession_Destroy(arSession); return;
}

status = HMS_AREngine_ARSession_Configure(arSession, arConfig);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARConfig_Destroy(arConfig);
    HMS_AREngine_ARSession_Destroy(arSession); return;
}
```

#### 步骤2：获取帧数据和高精几何重建对象

```cpp
// 创建帧对象并更新计算结果
status = HMS_AREngine_ARFrame_Create(arSession, &arFrame);
if (status != ARENGINE_SUCCESS) { return; }

status = HMS_AREngine_ARSession_Update(arSession, arFrame);
if (status != ARENGINE_SUCCESS) { return; }

// 获取高精几何重建数据
status = HMS_AREngine_ARFrame_AcquireSemanticDenseData(arSession, arFrame, &arSemanticDense);
if (status != ARENGINE_SUCCESS || arSemanticDense == nullptr) {
    // 未获取到数据，可能是环境扫描不充分
    return;
}
```

#### 步骤3：获取立方体数据并计算体积

```cpp
// 获取立方体数量
int64_t cubeDataSize = 0;
status = HMS_AREngine_ARSemanticDense_AcquireCubeDataSize(arSession, arSemanticDense, &cubeDataSize);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARSemanticDense_Release(arSemanticDense); return;
}

if (cubeDataSize > 0) {
    AREngine_ARSemanticDenseCubeData *cubeData = nullptr;
    status = HMS_AREngine_ARSemanticDense_AcquireCubeData(arSession, arSemanticDense, &cubeData);
    if (status == ARENGINE_SUCCESS && cubeData != nullptr) {
        // cubeData->id: 立方体ID
        // cubeData->vertexData: 8个顶点坐标（后表面开始，逆时针排列）
        // cubeData->vertexSize: 顶点大小
        // cubeData->confidence: 置信度
        // cubeData->label: 语义标签
        float volume = calculateVolume(cubeData);
        mCubeRenderer.Draw(projectionMat, viewMat, arSession, cubeData);
    }
}
```

#### 步骤4：释放资源

```cpp
if (arSemanticDense != nullptr) {
    HMS_AREngine_ARSemanticDense_Release(arSemanticDense);
}
if (arFrame != nullptr) {
    HMS_AREngine_ARFrame_Release(arFrame);
}
if (arConfig != nullptr) {
    HMS_AREngine_ARConfig_Destroy(arConfig);
}
if (arSession != nullptr) {
    HMS_AREngine_ARSession_Stop(arSession);
    HMS_AREngine_ARSession_Destroy(arSession);
}
```

#### 步骤5：体积计算函数

```cpp
float calculateVolume(const Arengine_ARSemanticDenseCubeData* cubeData) {
    if (cubeData == nullptr || cubeData->vertexData == nullptr) { return 0.0f; }
    float* v = cubeData->vertexData;
    // 8个顶点，每顶点3坐标(x,y,z)，从后表面开始逆时针排列
    float width  = calculateDistance(v, v + 3);
    float height = calculateDistance(v, v + 6);
    float depth  = calculateDistance(v, v + 12);
    return width * height * depth;
}

float calculateDistance(float* p1, float* p2) {
    float dx = p2[0] - p1[0];
    float dy = p2[1] - p1[1];
    float dz = p2[2] - p1[2];
    return sqrt(dx*dx + dy*dy + dz*dz);
}
```

## 错误处理和异常降级

### ArkTS 错误处理

```typescript
async function handleCubeMeasurementError(error: BusinessError): Promise<void> {
  switch (error.code) {
    case 1009200001:
      console.error('AR Engine internal failure. Suggest restarting AR session.'); break;
    case 1009200008:
      console.error('Resource exhausted. Suggest reducing frame rate.'); break;
    case 1009200009:
      console.error('AR service unavailable. Suggest checking device AR capabilities.'); break;
    case 1009200010:
      console.error('Camera unavailable. Suggest checking camera permissions.'); break;
    case 1009200204:
      console.error('AR session setup failed. Suggest re-initializing ARViewContext.'); break;
    case 801:
      console.error('Device not compatible with semantic dense feature.'); break;
    default:
      console.error(`Unknown error. Code: ${error.code}, Message: ${error.message}.`);
  }
}
```

### C/C++ 错误处理

```cpp
void handleAREngineError(AREngine_ARStatus status) {
    switch (status) {
        case ARENGINE_SUCCESS: break;
        case ARENGINE_ERROR_PERMISSION_NOT_GRANTED:
            printf("Permission not granted, request camera permission\n"); break;
        case ARENGINE_ERROR_INVALID_ARGUMENT:
            printf("Invalid argument\n"); break;
        case ARENGINE_ERROR_DEVICE_NOT_SUPPORTED:
            printf("Device not supported\n"); break;
        case ARENGINE_ERROR_FATAL:
            printf("Fatal error, restart application\n"); break;
        case ARENGINE_ERROR_SESSION_PAUSED:
            printf("Session paused, call Resume\n"); break;
        case ARENGINE_ERROR_NOT_TRACKING:
            printf("Not tracking, wait for device to start tracking\n"); break;
        case ARENGINE_ERROR_CAMERA_NOT_AVAILABLE:
            printf("Camera not available\n"); break;
        default:
            printf("Unknown error code %d\n", status); break;
    }
}
```

### 降级处理策略
- AR会话不可用：提示用户重新初始化AR场景
- 置信度过低（confidence=0）：标记为低置信度数据，建议调整拍摄角度、确保光线充足、稳定设备
- 未检测到立方体：提示用户将摄像头对准立方体形状物体并保持稳定
- 会话创建失败（1009200001/1009200204）：尝试重新初始化AR会话或执行暂停/恢复操作

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 / ARENGINE_ERROR_PERMISSION_NOT_GRANTED | 权限未授予 | 申请相机、陀螺仪、加速度计权限，引导用户手动授权 |
| 401 / ARENGINE_ERROR_INVALID_ARGUMENT | 参数无效 | 检查传入参数是否为nullptr或格式不正确 |
| 801 / ARENGINE_ERROR_DEVICE_NOT_SUPPORTED | 设备不支持 | 检查API版本≥6.0.0(20)，验证SEMANTIC_DENSE特性 |
| 1009200001 / ARENGINE_ERROR_FATAL | AR Engine内部失败 | 重启AR会话，重新初始化ARViewContext |
| 1009200002 / ARENGINE_ERROR_SESSION_PAUSED | 会话已暂停 | 调用resume恢复会话 |
| 1009200004 / ARENGINE_ERROR_NOT_TRACKING | 未在跟踪状态 | 等待设备开始跟踪，检查相机是否可用 |
| 1009200008 | 资源耗尽 | 降低帧率，关闭其他应用，释放不必要的内存 |
| 1009200009 | AR服务不可用 | 检查设备AR能力支持，确认系统版本兼容性 |
| 1009200010 / ARENGINE_ERROR_CAMERA_NOT_AVAILABLE | 相机不可用 | 检查相机权限和硬件，确认相机未被占用 |
| 1009200201 | ARView无效操作 | 检查AR会话状态，确认操作顺序正确 |
| 1009200204 | AR会话设置失败 | 重新初始化ARViewContext，检查配置参数 |

## 编译和修复问题

### 环境要求
- HarmonyOS API版本：6.0.0(20)及以上
- 设备类型：部分Phone、部分Tablet设备（需验证ARENGINE_FEATURE_TYPE_SEMANTIC_DENSE特性）
- 开发环境：DevEco Studio 5.0及以上
- C/C++开发需配置Native SDK，CMakeLists.txt添加头文件路径和库链接

### ArkTS 依赖声明
```json
{
  "dependencies": {
    "@kit.AREngine": ">=6.0.0",
    "@kit.ArkGraphics3D": ">=5.1.0",
    "@kit.BasicServicesKit": ">=5.1.0"
  }
}
```

### C/C++ CMake 配置
```cmake
include_directories(${OHOS_SDK_PATH}/native/sysroot/usr/include)
target_link_libraries(your_target libarengine.z.so)
```

### 常见编译问题

**问题1：导入模块失败 / 找不到ar_engine_core.h头文件**
- ArkTS：确认HarmonyOS SDK版本≥6.0.0，在DevEco Studio中更新SDK
- C/C++：确认已安装Native SDK，在CMakeLists.txt中添加正确的头文件路径

**问题2：API不存在错误 / 链接错误**
- 确认API版本≥6.0.0(20)
- C/C++链接错误：在CMakeLists.txt中添加 `target_link_libraries(your_target libarengine.z.so)`
- 使用arViewController.isARTypeSupported验证特性支持

**问题3：权限未授予错误（201）**
- 在module.json5中配置权限声明
- 使用abilityAccessCtrl申请权限，引导用户在设置中手动授权

**问题4：设备不支持错误（801）**
- 检查设备型号和系统版本
- 使用isARTypeSupported验证特性支持，引导用户查看硬件要求文档

**问题5：PermissionRequestResult类型编译错误**
- 错误信息：`Namespace 'abilityAccessCtrl' has no exported member 'PermissionRequestResult'`
- 原因：`PermissionRequestResult`不是`abilityAccessCtrl`命名空间的成员，不能通过`abilityAccessCtrl.PermissionRequestResult`访问
- 解决方法1：使用`requestPermissionOnSetting`替代`requestPermissionsFromUser`，返回`Array<abilityAccessCtrl.GrantStatus>`（类型明确，编译稳定）
- 解决方法2：若坚持使用`requestPermissionsFromUser`，必须单独导入类型：`import { abilityAccessCtrl, PermissionRequestResult } from '@kit.AbilityKit'`，然后用`PermissionRequestResult`（不带命名空间前缀）作为类型标注

**问题6：isARTypeSupported异常处理告警**
- 告警信息：`Function may throw exceptions. Special handling is required.`
- 原因：`arViewController.isARTypeSupported`可能抛出异常，ArkTS编译器要求使用try-catch包裹
- 解决方法：将`isARTypeSupported`调用放在try-catch块中，在catch中设置`isSupported = false`并记录错误日志

## 常见问题与解决方法

### Q1：未检测到立方体数据（cubeDataSize为0）
**原因**：摄像头未对准立方体物体、物体形状不符合立方体特征、光线不佳、设备移动过快
**解决方法**：将摄像头稳定对准立方体形状物体，确保有明显立方体特征（六个面、直角边），在光线充足环境下测量，保持设备稳定并缓慢移动

### Q2：立方体置信度过低（confidence=0）
**原因**：拍摄角度不佳、物体部分遮挡、距离过远或过近、纹理特征不明显
**解决方法**：调整拍摄角度从正面或侧面拍摄，移除遮挡物，保持适中距离（建议0.5m-2m），选择有明显边缘特征的立方体物体

### Q3：数据获取后内存占用持续增长
**原因**：未正确释放ARSemanticDenseData对象、未释放ARFrame对象、频率过高导致资源积累
**解决方法**：每次获取数据后必须调用semanticData.release()，每帧处理后必须调用frame.release()，控制帧率不超过30fps，在暂停或销毁时清理所有资源

### Q4：AR会话初始化失败
**原因**：权限未授予、设备不支持特性、AR场景未正确加载、配置参数错误
**解决方法**：先申请必要权限，使用isARTypeSupported验证设备支持，确保Scene.load()成功后再初始化，检查config配置参数

### Q5：立方体体积计算不准确
**原因**：置信度低导致顶点坐标误差、坐标系理解错误、算法逻辑不正确、单位转换错误
**解决方法**：仅使用高置信度数据（confidence=2）计算，正确理解AR Engine坐标系（重力对齐世界坐标系），参考8顶点索引顺序（后表面逆时针排列），确认坐标单位为米

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "cubeDetected": true,
  "cubeId": 12345,
  "vertexCount": 8,
  "confidence": 2,
  "label": "CUBE_VOLUME",
  "estimatedVolume": 0.001,
  "volumeUnit": "cubic meters",
  "measurementTimestamp": 1234567890,
  "apiUsed": ["ARViewContext.init", "ARSession.getFrame", "ARFrame.acquireSemanticDense", "ARSemanticDenseData.acquireCubeData", "ARSemanticDenseData.release", "ARFrame.release"]
}
```

**输出字段说明**：
- `status`: 执行状态（success/failure）
- `cubeDetected`: 是否检测到立方体
- `cubeId`: 立方体唯一标识ID
- `vertexCount`: 顶点数量（固定为8）
- `confidence`: 置信度（0/1/2）
- `label`: 语义标签
- `estimatedVolume`: 估算体积（单位：立方米）
- `volumeUnit`: 体积单位
- `measurementTimestamp`: 测量时间戳
- `apiUsed`: 使用的API列表

## 参考文档

### ArkTS 参考
- [API开发指南 - 高精几何重建（ArkTS）](references/api-guide-arkts.md)
- [API参考 - arEngine（AR增强现实能力）](references/api-reference-arengine-arkts.md)
- [API参考 - arViewController（AR场景管理能力）](references/api-reference-arviewcontroller-arkts.md)

### C/C++ 参考
- [API开发指南 - 高精几何重建（C/C++）](references/api-guide-cpp.md)
- [结构体 - AREngine_ARSemanticDenseCubeData](references/arengine-struct-arsemanticdensecubedata.md)

### 在线文档
- [AR Engine硬件要求](references/arengine-preparations.md)
- [管理AR会话（ArkTS）](references/arengine-arsession.md)
- [AR Engine错误码](references/arengine-error-code.md)
- [声明Native接口](references/arengine-c-arworld.md)

## 完整示例代码

- [ArkTS完整示例代码](assets/example_volume_measurement.ets)：包含权限申请、AR会话初始化、立方体数据获取、体积计算
- [C++完整示例代码](assets/example_volume.cpp)：包含AR会话创建、配置、帧更新、立方体数据获取和体积计算
- [ArkTS配置文件示例](assets/config.json)：module.json5权限声明（相机、陀螺仪、加速度计）
- [C++配置文件示例](assets/config_cpp.json)：module.json5配置示例
