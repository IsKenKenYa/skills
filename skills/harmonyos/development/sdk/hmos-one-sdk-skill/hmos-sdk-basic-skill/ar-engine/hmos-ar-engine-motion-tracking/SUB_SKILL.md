---
name: hmos-ar-engine-motion-tracking
description: 获取AR Engine设备相机位姿信息（平移分量与旋转分量）+支持ArkTS与C/C++双语言及运动跟踪场景+需设备支持SLAM特性且AR会话已初始化+适用于AR内容渲染、设备位置追踪、虚拟物体放置、运动跟踪等场景
---

# 获取设备位姿技能

## 功能描述

本技能通过AR Engine获取设备相机在世界坐标系中的位姿信息，包括平移分量（x、y、z坐标）和旋转分量（四元数），支持实时追踪设备位置和方向。提供ArkTS与C/C++两种实现方式。

**核心能力**：
- 获取摄像机在世界空间中的位姿（ARPose）
- 提取平移分量（`pose.translation`: Vec3，含 x/y/z）与旋转分量（`pose.rotation`: Quaternion，含 x/y/z/w）
- 监控追踪状态（TRACKING/PAUSED/STOPPED）与失败原因
- 支持实时帧更新（ArkTS建议30fps，C++在OpenGL渲染线程逐帧更新）

**坐标系说明**：使用AR Engine重力对齐世界坐标系，Y轴与重力方向一致，原点为设备初始位置。

**ARPose属性（ArkTS）**：
- `pose.translation: Vec3` — 只读，平移分量 { x, y, z }（单位：米）
- `pose.rotation: Quaternion` — 只读，旋转分量四元数 { x, y, z, w }
- `pose.getMatrix(): Matrix4` — 转换为4×4列主序矩阵（16个float）
- `pose.release(): Promise<void>` — 释放位姿对象内存

## 使用场景

### 触发词
- "获取设备位姿"
- "获取相机位姿"
- "AR相机定位"
- "设备姿态追踪"
- "运动跟踪"
- "AR位姿获取"

### 能做
- 获取AR场景中设备的实时位姿信息
- 实时追踪设备的移动和旋转
- 监控追踪状态和失败原因
- 在AR场景中定位虚拟物体
- 将位姿数据转换为4x4矩阵格式（C++）

### 绝不做
- 不在未创建/初始化ARSession的情况下获取位姿
- 不在追踪暂停或停止状态下使用位姿数据
- 不处理超出AR Engine范围的请求（如人脸识别、GPS定位）
- 不在非回调函数中直接调用getPose（ArkTS）

### 补充
- **设备要求**：支持ARENGINE_FEATURE_TYPE_SLAM特性的设备（部分Phone/Tablet，TV从6.1.0(23)起）
- **ArkTS版本**：从5.1.0(18)开始支持
- **C/C++版本**：从5.0.0(12)开始支持
- **前提条件**：需先初始化AR会话和AR场景，相机权限已授予
- **位姿有效性**：位姿仅在TRACKING状态下有效

## 调用规范和规则

### 输入约束
- **设备要求**：必须支持ARENGINE_FEATURE_TYPE_SLAM特性
- **权限要求**：ohos.permission.CAMERA、ohos.permission.GYROSCOPE、ohos.permission.ACCELEROMETER
- **ArkTS**：必须已创建并初始化ARViewContext（设置scene、config、callback后调用init）
- **C/C++**：ARSession必须已成功创建并配置，ARFrame对象必须已创建
- **位姿数组大小**（C++）：必须为7（ARENGINE_POSE_RAW_SIZE），前3个为平移（x,y,z），后4个为旋转（qx,qy,qz,qw）

### 执行约束
- **ArkTS帧率**：建议30fps更新频率（间隔33ms），通过ARViewCallback.onFrameUpdate获取
- **C++线程**：必须在OpenGL渲染线程中调用HMS_AREngine_ARSession_Update
- **状态检查**：必须检查camera.state为TRACKING后再使用位姿
- **资源释放**：ArkTS需调用frame.release()；C++需按顺序释放ARCamera→ARFrame→ARPose→ARSession

### 内容约束
- **禁止阻塞**：onFrameUpdate中禁止执行耗时操作（ArkTS）
- **禁止忽略状态**：必须检查trackingState后再使用位姿
- **禁止重复释放**：C++禁止重复释放已释放的对象
- **禁止数组不足**：C++禁止在位姿数组大小不足7时调用GetPoseRaw

### 降级约束
- **追踪失败**：根据stateReason提示用户（EXCESSIVE_MOTION放慢移动、INSUFFICIENT_FEATURES移至纹理丰富区域）
- **设备不支持**：提示用户设备不支持运动跟踪特性
- **权限缺失**：引导用户授予CAMERA、GYROSCOPE、ACCELEROMETER权限
- **会话异常**：销毁并重新初始化AR会话

## 调用流程和步骤

### 方式一：ArkTS实现

#### 步骤1：准备阶段

**前置校验**：
1. 检查设备是否支持ARENGINE_FEATURE_TYPE_SLAM特性
2. 验证CAMERA、GYROSCOPE、ACCELEROMETER权限已授予
3. 确认ARViewContext未在未配置时初始化

**导入模块与定义变量**：
```typescript
import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene, Vec3, Quaternion } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { abilityAccessCtrl } from '@kit.AbilityKit';

let pose: arEngine.ARPose;
let stateReason: arEngine.ARTrackingStateReason = arEngine.ARTrackingStateReason.NONE;
```

**设备支持检查与权限申请（运行时）**：
```typescript

import { abilityAccessCtrl, PermissionRequestResult} from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { arEngine, ARView, arViewController } from '@kit.AREngine';

// 检查设备是否支持SLAM运动跟踪特性
checkDeviceSupport(): boolean {
  let isSupported: boolean =
    arViewController.isARTypeSupported(arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_SLAM);
  if (!isSupported) {
    console.error('设备不支持运动跟踪');
  }
  return isSupported;
}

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

#### 步骤2：初始化AR会话和场景

通过ARViewContext设置场景、配置、回调后调用init初始化AR会话：

```typescript
async initARScene(context: arViewController.ARViewContext, scene: Scene): Promise<void> {
  try {
    context.scene = scene;
    context.config = {
      type: arEngine.ARType.WORLD,
      powerMode: arEngine.ARPowerMode.NORMAL,
      planeFindingMode: arEngine.ARPlaneFindingMode.HORIZONTAL_AND_VERTICAL,
      poseMode: arEngine.ARPoseMode.GRAVITY,
      depthMode: arEngine.ARDepthMode.DISABLED,
      focusMode: arEngine.ARFocusMode.AUTO
    };
    context.callback = new ARViewCallbackImpl();
    await context.init();
    console.info('AR会话初始化成功');
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`AR初始化失败: Code=${err.code}, Message=${err.message}`);
    throw error;
  }
}
```

#### 步骤3：实现ARViewCallback获取位姿

在onFrameUpdate回调中通过arSession获取每一帧的设备位姿信息，位姿仅在TRACKING状态下有效：

```typescript
class ARViewCallbackImpl extends arViewController.ARViewCallback {
  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {}
  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {}

  onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): void {
    if (!ctx.session) {
      console.error('ARSession未初始化');
      return;
    }
    let arSession: arEngine.ARSession = ctx.session;
    try {
      let frame: arEngine.ARFrame = arSession.getFrame();
      let camera: arEngine.ARCamera = frame.getCamera();
      if (camera.state === arEngine.ARTrackingState.TRACKING) {
        pose = camera.getPose();
        stateReason = camera.stateReason;
        console.info(`平移: x=${pose.translation.x.toFixed(4)}, y=${pose.translation.y.toFixed(4)}, z=${pose.translation.z.toFixed(4)}`);
        console.info(`旋转: qx=${pose.rotation.x.toFixed(4)}, qy=${pose.rotation.y.toFixed(4)}, qz=${pose.rotation.z.toFixed(4)}, qw=${pose.rotation.w.toFixed(4)}`);
      } else {
        stateReason = camera.stateReason;
        console.warn(`追踪暂停或停止: reason=${stateReason}`);
      }
      frame.release();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`获取位姿失败: Code=${err.code}, Message=${err.message}`);
    }
  }
}
```

#### 步骤4：UI显示与实时更新

使用setInterval在30fps下更新界面位姿显示，并在页面生命周期中暂停/恢复/销毁AR会话：

```typescript
.onAppear(() => {
  this.initARView();
  this.intervalId = setInterval(() => {
    if (pose !== undefined) {
      this.translation = pose.translation;
      this.reason = stateReason;
    }
  }, 33); // 30fps
})
.onWillDisappear(() => {
  clearInterval(this.intervalId);
  this.stopARView();
})
.onShown(() => { this.resumeARView(); })
.onHidden(() => { this.pauseARView(); })
```

#### 步骤5：错误处理与降级

根据错误码进行针对性处理，根据追踪失败原因提示用户：

```typescript
handleTrackingFailure(reason: arEngine.ARTrackingStateReason): void {
  switch (reason) {
    case arEngine.ARTrackingStateReason.EXCESSIVE_MOTION:
      console.warn('移动过快，请放慢速度'); break;
    case arEngine.ARTrackingStateReason.INSUFFICIENT_FEATURES:
      console.warn('视觉特征不足，请移至光线充足、纹理丰富区域'); break;
    case arEngine.ARTrackingStateReason.NONE:
      console.info('追踪正常'); break;
    default: break;
  }
}
```

#### 步骤6：销毁AR会话

页面退出时调用destroy释放ARViewContext资源：

```typescript
private stopARView(): void {
  if (this.arContext) {
    this.arContext.destroy().catch((error: BusinessError) => {
      console.error(`销毁失败: ${error.message}`);
    });
  }
}
```

### 方式二：C/C++实现

#### 步骤1：准备阶段

**前置校验**：
1. 检查设备是否支持AR Engine运动跟踪特性
2. 检查相机权限（ohos.permission.CAMERA）已申请
3. 确认在OpenGL渲染线程中调用

**引入头文件与定义变量**：
```cpp
#include "ar/ar_engine_core.h"

AREngine_ARSession *arSession = nullptr;
AREngine_ARFrame *arFrame = nullptr;
AREngine_ARCamera *arCamera = nullptr;
AREngine_ARPose *cameraPose = nullptr;
float poseRaw[7] = { 0.0f }; // x,y,z,qx,qy,qz,qw
```

#### 步骤2：检查设备支持并创建ARSession

```cpp
// 1. 检查设备是否支持SLAM特性
auto ret = HMS_AREngine_CheckSupported(ARENGINE_FEATURE_TYPE_SLAM);
if (ret == ARENGINE_ERROR_DEVICE_NOT_SUPPORTED) {
    return; // 设备不支持，降级处理
}

// 2. 创建ARSession
AREngine_ARStatus status = HMS_AREngine_ARSession_Create(nullptr, nullptr, &arSession);
if (status != ARENGINE_SUCCESS) {
    return; // 创建失败
}

// 3. 创建并配置ARConfig（可选）
AREngine_ARConfig *arConfig = nullptr;
HMS_AREngine_ARConfig_Create(arSession, &arConfig);
HMS_AREngine_ARSession_Configure(arSession, arConfig);
HMS_AREngine_ARConfig_Destroy(arConfig);
```

#### 步骤3：创建ARPose对象

```cpp
AREngine_ARStatus status = HMS_AREngine_ARPose_Create(arSession, nullptr, 0, &cameraPose);
if (status != ARENGINE_SUCCESS) {
    return; // 创建位姿对象失败
}
```

#### 步骤4：创建ARFrame并更新（OpenGL渲染线程）

必须在OpenGL渲染线程中调用Update，且需先设置GL纹理（HMS_AREngine_ARSession_SetCameraGLTexture）：

```cpp
AREngine_ARFrame *arFrame = nullptr;
HMS_AREngine_ARFrame_Create(arSession, &arFrame);

// 更新当前帧结果（必须在OpenGL渲染线程中调用）
AREngine_ARStatus status = HMS_AREngine_ARSession_Update(arSession, arFrame);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARFrame_Destroy(arFrame);
    return;
}

// 获取相机对象
AREngine_ARCamera *arCamera = nullptr;
status = HMS_AREngine_ARFrame_AcquireCamera(arSession, arFrame, &arCamera);
if (status != ARENGINE_SUCCESS) {
    HMS_AREngine_ARFrame_Destroy(arFrame);
    return;
}

// 获取相机位姿
status = HMS_AREngine_ARCamera_GetPose(arSession, arCamera, cameraPose);
```

#### 步骤5：提取位姿分量数据

```cpp
float poseRaw[7] = { 0.0f };
AREngine_ARStatus status = HMS_AREngine_ARPose_GetPoseRaw(arSession, cameraPose, poseRaw, 7);
if (status == ARENGINE_SUCCESS) {
    // poseRaw[0~2]: 平移分量 (x, y, z)
    // poseRaw[3~6]: 旋转分量 (qx, qy, qz, qw)
    float translationX = poseRaw[0];
    float translationY = poseRaw[1];
    float translationZ = poseRaw[2];
    float quaternionX = poseRaw[3];
    float quaternionY = poseRaw[4];
    float quaternionZ = poseRaw[5];
    float quaternionW = poseRaw[6];
}
```

#### 步骤6：释放对象

按正确顺序释放对象（ARCamera → ARFrame → ARPose → ARSession），避免重复释放：

```cpp
if (arCamera != nullptr) { HMS_AREngine_ARCamera_Release(arCamera); arCamera = nullptr; }
if (arFrame != nullptr) { HMS_AREngine_ARFrame_Destroy(arFrame); arFrame = nullptr; }
if (cameraPose != nullptr) { HMS_AREngine_ARPose_Destroy(cameraPose); cameraPose = nullptr; }
if (arSession != nullptr) { HMS_AREngine_ARSession_Destroy(arSession); arSession = nullptr; }
```

#### 步骤7：错误处理

```cpp
AREngine_ARStatus status = HMS_AREngine_ARSession_Update(arSession, arFrame);
if (status != ARENGINE_SUCCESS) {
    switch (status) {
        case ARENGINE_ERROR_SESSION_PAUSED:
            HMS_AREngine_ARSession_Resume(arSession); break;
        case ARENGINE_ERROR_NOT_TRACKING:
            break; // 检查会话对象是否为空
        case ARENGINE_ERROR_CAMERA_NOT_AVAILABLE:
            break; // 检查相机权限和占用
        case ARENGINE_ERROR_MISSING_GL_CONTEXT:
            break; // 检查是否在OpenGL渲染线程中调用
        case ARENGINE_ERROR_FATAL:
            break; // 严重错误，重启应用
        default: break;
    }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 0 (ARENGINE_SUCCESS) | 操作成功 | 无需处理 |
| 201 | 权限未授予 | 申请CAMERA、GYROSCOPE、ACCELEROMETER权限 |
| 401 | 参数无效 | 检查输入参数是否正确（如位姿数组大小） |
| 801 | 设备不兼容 | 检查设备是否支持ARENGINE_FEATURE_TYPE_SLAM |
| 1009200001 | 接口调用失败 | 检查AR会话状态，重启应用或在线提单 |
| 1009200002 | 会话已暂停 | 调用HMS_AREngine_ARSession_Resume恢复（C++） |
| 1009200004 | 未跟踪状态 | 检查会话对象是否为空、是否已Update |
| 1009200005 | 未设置纹理（C++） | 使用SetCameraGLTexture设置GL纹理 |
| 1009200006 | 缺少GL上下文（C++） | 检查是否在OpenGL渲染线程中调用 |
| 1009200007 | 不支持的配置 | 检查ARConfig配置参数、预览尺寸 |
| 1009200008 | 资源耗尽 | 释放不必要的AR资源，降低更新频率 |
| 1009200010 | 相机不可用 | 检查相机权限和占用情况 |
| 1009200201 | ARView无效操作（ArkTS） | ARViewContext已初始化后勿重复设置config/callback |
| 1009200202 | 缺少AR呈现场景（ArkTS） | init前先设置ARViewContext.scene |
| 1009200203 | config未配置（ArkTS） | init前先设置ARViewContext.config |
| 1009200204 | AR会话初始化失败（ArkTS） | 排查config配置，重新初始化 |
| 1009200205 | AR场景相机设置失败（ArkTS） | 检查Scene资源加载与相机配置，确认设备支持 |

## 编译和修复问题

### 依赖声明

**ArkTS（oh-package.json5）**：`@kit.AREngine`、`@kit.ArkGraphics3D`、`@kit.BasicServicesKit` 均为系统内置Kit，通过 `import { arEngine, ARView, arViewController } from '@kit.AREngine'` 直接引用，**无需在 oh-package.json5 的 dependencies 中声明**。oh-package.json5 的 dependencies 留空即可。

**C/C++（CMakeLists.txt）**：
```cmake
find_library(ar-engine-lib libarengine_ndk.z.so)
target_link_libraries(entry PUBLIC ${ar-engine-lib})
```

### 权限配置（module.json5）
```json
{
  "module": {
    "deviceTypes": ["phone", "tablet", "2in1"],
    "requestPermissions": [
      {
        "name": "ohos.permission.CAMERA",
        "reason": "$string:camera_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.GYROSCOPE",
        "reason": "$string:gyroscope_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.ACCELEROMETER",
        "reason": "$string:accelerometer_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```
权限 `reason` 字段引用的字符串资源（camera_reason/gyroscope_reason/accelerometer_reason）必须在 `entry/src/main/resources/base/element/string.json` 中定义，否则编译报错。

### 环境要求
- **HarmonyOS SDK**：ArkTS最低5.1.0(18)，C/C++最低5.0.0(12)
- **设备支持**：支持ARENGINE_FEATURE_TYPE_SLAM的Phone/Tablet（TV从6.1.0(23)起）
- **开发语言**：ArkTS 或 C/C++
- **C++编译**：CMake，SDK需包含AR Engine NDK库与头文件

### 构建命令（实测验证）

**推荐命令**（一步完成 ohpm install + hvigor sync + build）：

**不要直接调用 `hvigorw.bat assembleHap`**：直接调用 hvigorw 会报 `00303168 Configuration Error: SDK component missing`，因为命令行环境缺少 IDE 注入的 SDK 组件路径。

构建产物位于：`entry/build/default/outputs/default/entry-default-unsigned.hap`

### 项目创建路径长度限制（实测）

### 常见编译问题

**问题1：找不到@kit.AREngine模块（ArkTS）**
- 解决：确保HarmonyOS SDK版本≥5.1.0，oh-package.json5正确配置依赖

**问题2：找不到libarengine_ndk.z.so库（C++）**
- 解决：检查CMakeLists.txt配置，确认SDK版本包含AR Engine NDK库

**问题3：头文件ar/ar_engine_core.h找不到（C++）**
- 解决：检查SDK是否包含AR Engine头文件，确保include路径正确

**问题4：API返回错误码801**
- 解决：使用HMS_AREngine_CheckSupported检查设备是否支持SLAM特性

**问题5：编译时大量 ArkTS:WARN "The system capacity of this api 'xxx' is not supported on all devices"**
- 说明：这是**预期警告而非错误**，AR Engine 接口（arEngine/arViewController/ARView 等）的系统能力标记为非全设备支持。编译可成功（BUILD SUCCESSFUL），无需修复。运行时通过 `arViewController.isARTypeSupported(arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_SLAM)` 做设备能力降级即可。

**问题6：直接运行 hvigorw 报 "SDK component missing"**

## 常见问题与解决方法

### Q1：位姿数据一直为0或无法更新
**原因**：AR会话未正确初始化，或追踪状态为PAUSED/STOPPED
**解决方法**：
- 检查ARViewContext.init()是否成功（ArkTS）或ARSession_Update是否成功（C++）
- 检查camera.state是否为TRACKING
- 确认设备在光线充足、纹理丰富的环境中

### Q2：追踪频繁失败，显示EXCESSIVE_MOTION
**原因**：设备移动速度过快，超出AR Engine追踪能力
**解决方法**：降低设备移动速度，增加环境纹理特征，可使用POWER_SAVING模式提高稳定性

### Q3：追踪失败，显示INSUFFICIENT_FEATURES
**原因**：环境视觉特征不足（如纯色墙壁、低光照）
**解决方法**：移动到纹理丰富的环境，提高环境光照亮度，避免纯色或反光表面

### Q4：调用HMS_AREngine_ARSession_Update失败（C++）
**原因**：未在OpenGL渲染线程中调用或缺少GL上下文
**解决方法**：
- 确保在OpenGL渲染线程中调用HMS_AREngine_ARSession_Update
- 检查是否已设置GL纹理（HMS_AREngine_ARSession_SetCameraGLTexture）
- 使用eglGetCurrentContext检查GL上下文

### Q5：应用退出时崩溃
**原因**：对象未正确释放或重复释放（C++）
**解决方法**：确保所有创建的对象正确释放，避免重复释放，按正确顺序释放（ARCamera→ARFrame→ARPose→ARSession）

### Q6：位姿数据跳变或不准确
**原因**：坐标系转换或帧率设置问题
**解决方法**：确认使用AR Engine重力对齐世界坐标系，调整更新频率（建议30fps），检查poseMode配置

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "pose": {
    "translation": {
      "x": "设备在世界坐标系X轴的位置（米）",
      "y": "设备在世界坐标系Y轴的位置（米）",
      "z": "设备在世界坐标系Z轴的位置（米）"
    },
    "rotation": {
      "qx": "四元数X分量",
      "qy": "四元数Y分量",
      "qz": "四元数Z分量",
      "qw": "四元数W分量"
    }
  },
  "trackingState": "TRACKING | PAUSED | STOPPED",
  "trackingReason": "NONE | EXCESSIVE_MOTION | INSUFFICIENT_FEATURES",
  "timestamp": "当前帧的时间戳（纳秒）",
  "apiUsed": "ArkTS: arViewController.isARTypeSupported/abilityAccessCtrl.requestPermissionOnSetting/ARViewContext.init/ARSession.getFrame/ARFrame.getCamera/ARCamera.getPose/pose.translation/pose.rotation/ARFrame.release; C++: HMS_AREngine_ARPose_Create/HMS_AREngine_ARSession_Update/HMS_AREngine_ARFrame_AcquireCamera/HMS_AREngine_ARCamera_GetPose/HMS_AREngine_ARPose_GetPoseRaw"
}
```

## 参考文档

- [获取设备位姿开发指南（ArkTS）](references/arengine-get-pose-guide.md)
- [获取设备位姿开发指南（C/C++）](references/arengine-c-get-pose.md)
- [AR Engine错误码](references/arengine-error-code.md)
- [arViewController（AR场景管理能力）API参考](references/arengine-api-arviewcontroller.md)
- [API参考：arEngine（AR增强现实能力）](references/arengine-api-arengine.md)
- [API参考：AR Engine C API](references/arengine-capi-arengine.md)
- [开发准备：硬件要求](references/arengine-preparations.md)

## 完整示例代码

- [ArkTS完整示例：获取设备位姿](assets/arengine-get-pose-example.ets)
- [ArkTS权限配置示例](assets/module.json5)
- [C/C++完整示例：获取设备位姿](assets/example_get_pose.cpp)
- [ArkTS完整示例项目](https://gitcode.com/HarmonyOS_Samples/arengine_samplecode_clientdemo_arkts)
- [C/C++完整示例项目](https://gitcode.com/harmonyos_samples/arengine_-sample-code_-clientdemo_cpp)
