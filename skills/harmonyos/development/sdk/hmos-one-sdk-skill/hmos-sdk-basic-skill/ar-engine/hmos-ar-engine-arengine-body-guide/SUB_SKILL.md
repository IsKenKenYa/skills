---
name: hmos-ar-engine-arengine-body-guide
description: 实现人体骨骼点识别与跟踪，获取人体关键点2D坐标和骨骼连接关系，支持人体对象跟踪，适用于AR体感应用、运动分析、健身指导场景
---

# 人体跟踪与骨骼关键点识别技能

## 功能描述

本技能提供AR Engine人体骨骼点识别与跟踪能力，能够实时检测和跟踪摄像头视野中的人体对象，提取人体骨骼关键点的2D坐标信息，建立骨骼连接关系。支持同时跟踪多个人体对象，提供骨骼点坐标映射、骨骼连线绘制等功能。

**核心能力**：
- 实时人体对象检测与跟踪
- 人体骨骼关键点识别（15个关键点）
- 2D坐标提取与屏幕坐标转换
- 多人体对象同时跟踪
- 骨骼连接关系可视化

**适用设备**：支持部分Phone、部分Tablet、TV设备（从API 6.1.0(23)开始）

## 使用场景

### 触发词
- "人体骨骼点识别"
- "人体跟踪"
- "AR人体检测"
- "骨骼关键点提取"
- "AR体感应用"
- "运动姿态分析"
- "健身指导"

### 能做
- 检测摄像头视野中的人体对象
- 提取人体骨骼关键点坐标（鼻子、肩膀、肘部、手腕、髋部、膝盖、脚踝等）
- 跟踪多个人体对象的运动轨迹
- 将骨骼点坐标转换为屏幕坐标用于UI绘制
- 绘制骨骼连接线形成人体骨架图
- 实时更新人体骨骼数据

### 绝不做
- 不进行人体面部特征识别
- 不提取人体深度信息或3D坐标
- 不进行人体姿态评估或动作评分
- 不处理超出摄像头视野的人体对象
- 不支持API 6.1.0以下版本的设备

### 补充
- 需要设备支持ARENGINE_FEATURE_TYPE_BODY特性
- 需要申请相机、陀螺仪、加速度传感器权限
- 建议在光线充足、人体清晰可见的场景使用
- 最大支持跟踪人体数量可通过maxDetectedBodyNum参数配置

## 调用规范和规则

### 输入约束
- 设备要求：API版本≥6.1.0(23)，支持ARENGINE_FEATURE_TYPE_BODY特性
- 权限要求：ohos.permission.CAMERA、ohos.permission.GYROSCOPE、ohos.permission.ACCELEROMETER
- 场景要求：光线充足，人体在摄像头视野中清晰可见
- 参数要求：
  - maxDetectedBodyNum：人体跟踪数量限制（默认1，建议≤3）
  - cameraLensFacing：相机镜头朝向（默认0）

### 执行约束
- 初始化耗时：≤5秒
- 帧更新频率：≥30fps
- 骨骼点识别耗时：≤50ms/帧
- 内存占用：≤100MB
- CPU占用：≤30%

### 内容约束
- 禁止直接使用原始骨骼点坐标进行UI绘制（必须转换为屏幕坐标）
- 禁止在onFrameUpdate回调中执行耗时操作（建议≤20ms）
- 禁止跳过ARViewContext初始化直接获取骨骼数据
- 禁止在未获取ARSession时调用getFrame方法
- 必须释放ARFrame资源避免内存泄漏

### 降级约束
- 设备不支持：提示用户设备不满足要求，建议使用其他设备
- 权限未授予：提示用户授予必要权限，提供权限申请引导
- 光线不足：提示用户改善光线条件，降低识别精度
- 人体超出视野：提示用户调整相机角度或人体位置
- 多人体冲突：建议减少人体数量或增大人体间距

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查设备API版本是否≥6.1.0(23)
2. 检查设备是否支持ARENGINE_FEATURE_TYPE_BODY特性
3. 验证相机、陀螺仪、加速度传感器权限是否已授予

**参数准备与权限申请**：
```typescript
import { arEngine, ARView, arViewController } from '@kit.AREngine';
import { Node, Scene } from '@kit.ArkGraphics3D';
import { BusinessError } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';
import { abilityAccessCtrl, PermissionRequestResult} from '@kit.AbilityKit';

interface BodyInfo {
  trackId: number,
  landmarks: arEngine.ARBodyLandmark2D[]
}

type OnBodyInfoCallback = (bodyInfo: arEngine.ARBody[]) => void;

const DEFAULT_CONVERT_FACTOR: number = 4 / 3;
const FULL_SCREEN_SIZE: string = '100%';

// 检查设备是否支持SLAM运动跟踪特性
checkDeviceSupport(): boolean {
  let isSupported: boolean =
    arViewController.isARTypeSupported(arEngine.ARFeatureType.ARENGINE_FEATURE_TYPE_BODY);
  if (!isSupported) {
    console.error('设备不支持人体骨骼点识别与跟踪');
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

### 步骤2：初始化AR会话和场景

**创建ARViewContext**：
```typescript
@ComponentV2
struct ARBodyTracking {
  @Local arContext?: arViewController.ARViewContext = undefined;
  @Local bodyInfos: BodyInfo[] = [];
  @Local displayWidth: number = display.getDefaultDisplaySync().width;
  @Local displayHeight: number = display.getDefaultDisplaySync().height;
  
  private params: arEngine.ARConfig = {
    type: arEngine.ARType.BODY,
    maxDetectedBodyNum: 1,
    cameraLensFacing: 0
  };
  
  private async initARView(): Promise<void> {
    await Scene.load().then(async (scene: Scene) => {
      let viewContext: arViewController.ARViewContext = new arViewController.ARViewContext();
      viewContext.scene = scene;
      
      let callback = new ARViewCallbackImpl();
      callback.setCallback(this.onBodyInfoCb);
      viewContext.callback = callback;
      
      viewContext.config = {
        type: arEngine.ARType.BODY,
        planeFindingMode: arEngine.ARPlaneFindingMode.DISABLED,
        powerMode: arEngine.ARPowerMode.NORMAL,
        semanticMode: arEngine.ARSemanticMode.NONE,
        poseMode: arEngine.ARPoseMode.GRAVITY,
        depthMode: arEngine.ARDepthMode.DISABLED,
        meshMode: arEngine.ARMeshMode.DISABLED,
        focusMode: arEngine.ARFocusMode.AUTO,
        maxDetectedBodyNum: this.params?.maxDetectedBodyNum ?? 1,
        cameraLensFacing: this.params?.cameraLensFacing ?? 0
      };
      
      viewContext.init().then(() => {
        this.arContext = viewContext;
        console.info('Succeeded in initializing ARView.');
      }).catch((err: BusinessError) => {
        console.error(`Failed to init ARView. Code is ${err.code}, message is ${err.message}.`);
      })
    })
  }
}
```

### 步骤3：实现回调获取骨骼数据

**创建ARViewCallback实现类**：
```typescript
class ARViewCallbackImpl extends arViewController.ARViewCallback {
  private callback?: OnBodyInfoCallback;
  
  setCallback(cb: OnBodyInfoCallback) {
    this.callback = cb;
  }
  
  onAnchorAdd(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info('Anchor added');
  }
  
  onAnchorUpdate(ctx: arViewController.ARViewContext, node: Node, anchor: arEngine.ARAnchor): void {
    console.info('Anchor updated');
  }
  
  async onFrameUpdate(ctx: arViewController.ARViewContext, sysBootTs: number): Promise<void> {
    if (!ctx.session) {
      console.error('ARSession not initialized');
      return;
    }
    
    const arSession: arEngine.ARSession = ctx.session;
    try {
      const frame: arEngine.ARFrame = arSession.getFrame();
      const bodies: arEngine.ARBody[] = frame.acquireBodySkeleton();
      
      if (this.callback) {
        this.callback(bodies);
      } else {
        console.error('Callback not set');
      }
      
      await frame.release();
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to update data. Code: ${err.code}, message: ${err.message}.`);
    }
  }
}
```

### 步骤4：处理骨骼数据并绘制

**数据处理与骨骼绘制**：
```typescript
private onBodyInfoCb: OnBodyInfoCallback = (bodyInfos: arEngine.ARBody[]) => {
  if (display.getDefaultDisplaySync().width * 3 < display.getDefaultDisplaySync().height * 4) {
    this.displayWidth = display.getDefaultDisplaySync().width;
    this.displayHeight = this.displayWidth * DEFAULT_CONVERT_FACTOR;
  } else {
    this.displayHeight = display.getDefaultDisplaySync().height;
    this.displayWidth = this.displayHeight * DEFAULT_CONVERT_FACTOR;
  }
  
  this.bodyInfos = bodyInfos.map((value: arEngine.ARBody) => {
    let landmarks: arEngine.ARBodyLandmark2D[] = value.getLandmarks2D();
    landmarks.forEach((landmark: arEngine.ARBodyLandmark2D) => {
      landmark.x = landmark.x * this.displayWidth;
      landmark.y = landmark.y * this.displayHeight;
    })
    
    let info: BodyInfo = {
      trackId: value.trackId,
      landmarks: landmarks
    }
    return info;
  })
}

function arLandmarksToMap(arLandmarks: arEngine.ARBodyLandmark2D[]): Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D> {
  let typeToLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D> = new Map();
  for (let arLandmark of arLandmarks) {
    typeToLandmarks.set(arLandmark.type, arLandmark);
  }
  return typeToLandmarks;
}
```

### 步骤5：骨骼可视化绘制

**绘制骨骼点和连接线**：
```typescript
@Builder
drawBodyPerception() {
  Shape() {
    ForEach(this.bodyInfos, (bodyInfo: BodyInfo, idx: number) => {
      this.drawBodyBones(arLandmarksToMap(bodyInfo.landmarks));
      this.drawBodyLandmarks(bodyInfo.landmarks);
    })
  }
  .width(this.uiContext.px2vp(this.displayWidth))
  .height(this.uiContext.px2vp(this.displayHeight))
}

@Builder
drawBodyLandmarks(bodyLandmarks: arEngine.ARBodyLandmark2D[]) {
  ForEach(bodyLandmarks, (landmark: arEngine.ARBodyLandmark2D, index: number) => {
    Circle({ width: 4, height: 4 })
      .position({
        x: this.uiContext.px2vp(landmark.x),
        y: this.uiContext.px2vp(landmark.y)
      })
      .fillOpacity(1)
      .fill(Color.White)
  })
}

@Builder
drawBodyBones(bodyLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D>) {
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.NOSE, arEngine.ARBodyLandmarkType.LEFT_SHOULDER, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.NOSE, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_SHOULDER, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER, arEngine.ARBodyLandmarkType.RIGHT_HIP, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_HIP, arEngine.ARBodyLandmarkType.LEFT_HIP, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_HIP, arEngine.ARBodyLandmarkType.LEFT_SHOULDER, Color.Orange);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_SHOULDER, arEngine.ARBodyLandmarkType.LEFT_ELBOW, Color.Green);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_ELBOW, arEngine.ARBodyLandmarkType.LEFT_WRIST, Color.Green);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_HIP, arEngine.ARBodyLandmarkType.LEFT_KNEE, Color.Green);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.LEFT_KNEE, arEngine.ARBodyLandmarkType.LEFT_ANKLE, Color.Green);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_SHOULDER, arEngine.ARBodyLandmarkType.RIGHT_ELBOW, Color.Blue);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_ELBOW, arEngine.ARBodyLandmarkType.RIGHT_WRIST, Color.Blue);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_HIP, arEngine.ARBodyLandmarkType.RIGHT_KNEE, Color.Blue);
  this.drawBodyBoneLine(bodyLandmarks, arEngine.ARBodyLandmarkType.RIGHT_KNEE, arEngine.ARBodyLandmarkType.RIGHT_ANKLE, Color.Blue);
}

@Builder
drawBodyBoneLine(bodyLandmarks: Map<arEngine.ARBodyLandmarkType, arEngine.ARBodyLandmark2D>, start: arEngine.ARBodyLandmarkType, end: arEngine.ARBodyLandmarkType, color: Color) {
  if (bodyLandmarks.has(start) && bodyLandmarks.has(end)) {
    Line()
      .startPoint([this.uiContext.px2vp(bodyLandmarks.get(start)?.x), this.uiContext.px2vp(bodyLandmarks.get(start)?.y)])
      .endPoint([this.uiContext.px2vp(bodyLandmarks.get(end)?.x), this.uiContext.px2vp(bodyLandmarks.get(end)?.y)])
      .stroke(color)
      .strokeWidth(3)
  }
}
```

### 步骤6：生命周期管理

**AR会话生命周期控制**：

> 说明：`NavDestination` 既可作为 `Navigation` 的子页面使用，也可直接作为 `@Entry` 的根组件独立使用。作为独立 `@Entry` 页面时，`onReady` 不会收到导航参数，因此需保证 `this.params` 已用默认值初始化（见步骤2），并建议在 `onReady` 中判空后再赋值，避免将 `params` 覆盖为 `undefined`。
```typescript
build() {
  NavDestination() {
    Stack() {
      Column() {
        RelativeContainer() {
          if (this.arContext) {
            ARView({ context: this.arContext })
              .height(FULL_SCREEN_SIZE)
              .width(FULL_SCREEN_SIZE)
              .alignRules({
                center: { anchor: '__container__', align: VerticalAlign.Center },
                middle: { anchor: '__container__', align: HorizontalAlign.Center }
              })
          }
        }
      }
      .width(this.uiContext.px2vp(this.displayWidth))
      .height(this.uiContext.px2vp(this.displayHeight))
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
      this.drawBodyPerception();
    }
    .width(FULL_SCREEN_SIZE)
    .height(FULL_SCREEN_SIZE)
  }
  .onAppear(() => {
    this.initARView();
  })
  .onWillDisappear(() => {
    this.stopARView();
  })
  .onShown(() => {
    this.resumeARView();
  })
  .onHidden(() => {
    this.pauseARView();
  })
  .onReady(ctx => {
    const param = ctx.pathInfo.param as arEngine.ARConfig;
    if (param) {
      this.params = param;
    }
    this.params.type = arEngine.ARType.BODY;
  })
  .hideTitleBar(true)
  .hideBackButton(true)
  .hideToolBar(true)
}

private stopARView(): void {
  if (!this.arContext) {
    return;
  }
  try {
    this.arContext.destroy();
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to stop context. Code: ${err.code}, message: ${err.message}`);
  }
}

private pauseARView(): void {
  if (!this.arContext) {
    return;
  }
  try {
    this.arContext.pause();
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to pause context. Code: ${err.code}, message: ${err.message}`);
  }
}

private resumeARView(): void {
  if (!this.arContext) {
    return;
  }
  try {
    this.arContext.resume();
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to resume context. Code: ${err.code}, message: ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限未授予，如相机权限 | 提示用户授予ohos.permission.CAMERA、ohos.permission.GYROSCOPE、ohos.permission.ACCELEROMETER权限 |
| 801 | 设备不兼容 | 检查设备是否支持ARENGINE_FEATURE_TYPE_BODY特性，提示用户更换设备 |
| 401 | 参数无效，如输入参数为空或无效 | 检查ARConfig参数配置是否正确，确保maxDetectedBodyNum等参数有效 |
| 1009200001 | 操作失败 | 检查ARViewContext初始化状态，确保ARSession已正确创建 |
| 1009200007 | 配置不支持 | 检查ARType.BODY是否在当前设备支持，降低maxDetectedBodyNum数量 |
| 1009200008 | 资源耗尽 | 关闭其他AR应用，释放系统资源，降低人体跟踪数量 |
| 1009200009 | 服务不可用 | 重启AR Engine服务，检查系统状态 |
| 1009200010 | 相机不可用 | 检查相机是否被其他应用占用，关闭其他相机应用 |
| 1009200201 | ARView无效操作 | 检查ARViewContext生命周期，确保在正确的时机调用方法 |
| 1009200202 | Graphics3D AR场景必需 | 确保已设置ARViewContext.scene属性，正确加载Scene |
| 1009200203 | AREngine配置必需 | 确保已设置ARViewContext.config属性，配置ARType.BODY |
| 1009200204 | AR会话设置失败 | 检查ARSession创建流程，确保权限已授予 |
| 1009200205 | AR场景相机设置失败 | 检查Scene配置，确保相机节点正确设置 |

## 编译和修复问题

### 依赖声明

`@kit.AREngine`、`@kit.ArkGraphics3D`、`@kit.BasicServicesKit`、`@kit.ArkUI` 均为 HarmonyOS 系统 Kit（System Kit），通过 `import` 语句直接引用，由 SDK 在编译期解析，**无需**在 `oh-package.json5` 的 `dependencies` 中声明（`dependencies` 保持为 `{}` 即可）。能力可用性仅由 `build-profile.json5` 中的 `compatibleSdkVersion` / `targetSdkVersion` 决定。

### 环境要求
- HarmonyOS API：≥6.1.0(23)（建议 `compatibleSdkVersion` 配置为 `6.1.1(24)`，对应 API level 24）
- DevEco Studio：≥4.0
- 设备特性：ARENGINE_FEATURE_TYPE_BODY
- `module.json5` 的 `deviceTypes` 建议包含 `phone`、`tablet`、`2in1`

### 常见编译问题

**问题1：导入arEngine模块失败**
```
Module '@kit.AREngine' not found
```
**解决方法**：确保HarmonyOS API版本≥6.1.0，更新DevEco Studio和SDK版本

**问题2：ARType.BODY类型未定义**
```
Property 'BODY' does not exist on type 'ARType'
```
**解决方法**：确保API版本≥6.1.0(23)，人体骨骼点识别能力在此版本新增

**问题3：ARBody类型未定义**
```
Cannot find name 'ARBody'
```
**解决方法**：确保使用最新版AREngine SDK，人体骨骼点相关API在6.1.0版本引入

**问题4：权限错误**
```
Permissions not granted
```
**解决方法**：在 `module.json5` 的 `requestPermissions` 数组中声明权限（注意字段名为 `requestPermissions` 而非 `reqPermissions`，且用户态授权权限需补充 `reason` 与 `usedScene`）：
```json
{
  "module": {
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
其中 `reason` 引用的字符串资源（`camera_reason`、`gyroscope_reason`、`accelerometer_reason`）需在 `entry/src/main/resources/base/element/string.json` 中定义，否则编译期会报资源找不到的错误。

**问题5：编译期出现 "The system capacity of this api 'XXX' is not supported on all devices" 告警**
```
WARN: ArkTS:WARN ... The system capacity of this api 'ARBodyLandmarkType' is not supported on all devices
```
**解决方法**：这是**告警而非错误**，不影响 `BUILD SUCCESSFUL`。人体骨骼点相关 API（`ARType.BODY`、`ARBody`、`ARBodyLandmark2D`、`ARBodyLandmarkType` 及其成员等）仅在部分 Phone/Tablet/TV 设备上支持，编译器对所有 `SystemCapability` 非全设备 API 会统一告警。可忽略；如需消除告警，可按需在调用处增加设备能力判断。

**问题6：编译期 "No signingConfigs profile is configured" 告警**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
**解决方法**：这是**告警而非错误**，debug 模式下未配置签名时正常出现，构建仍会产出 `*-unsigned.hap`/`*.app` 产物。如需真机运行，在 `build-profile.json5` 的 `signingConfigs` 中配置证书即可。

**问题7：编译期出现 "Function may throw exceptions" / "declared but its value is never read" 告警**
```
addTryCatch: Function may throw exceptions. Special handling is required.
6133: 'ctx'/'node'/'anchor'/'sysBootTs' is declared but its value is never read.
```
**解决方法**：这两类均为**告警而非错误**，不影响构建产物。前者提示 AR Engine 接口可能抛出异常，步骤3 的 `onFrameUpdate` 已用 `try/catch` 包裹，可忽略；后者源于 `ARViewCallback` 的接口签名要求保留 `ctx`/`node`/`anchor`/`sysBootTs` 等形参（即便方法体未使用），属于接口契约，不可删除，可忽略。

**问题8：Windows 环境下 hvigor 启动阶段出现 "'wmic' 不是内部或外部命令" 告警**
```
hvigor WARN: 'C:\Windows\System32\wbem\wmic' 不是内部或外部命令，也不是可运行的程序或批处理文件。
```
**解决方法**：这是**告警而非错误**，不影响 `BUILD SUCCESSFUL`。`wmic` 在 Windows 11 22H2+ 及较新版本的系统上已被弃用（微软官方公告将于 2025 年后移除），hvigor 在探测系统信息时会调用它但失败后能自动降级继续构建。如需消除告警，可任选其一：
- 安装 `wmic` 兼容包（控制面板 → 可选功能 → 添加 "WMI 命令行工具"）；
- 或升级 DevEco Studio / hvigor 至不再依赖 `wmic` 的版本。
无需为此中断构建流程，可直接忽略。

## 常见问题与解决方法

### Q1：骨骼点坐标显示位置不准确
**原因**：骨骼点坐标为归一化坐标（0-1），需要转换为屏幕像素坐标
**解决方法**：
- 使用`landmark.x * displayWidth`和`landmark.y * displayHeight`进行坐标转换
- 使用`uiContext.px2vp()`将像素坐标转换为虚拟像素坐标用于UI显示

### Q2：无法检测到人体对象
**原因**：光线不足、人体超出摄像头视野、人体姿态不标准
**解决方法**：
- 确保光线充足，避免逆光或过暗场景
- 调整人体位置使其完全在摄像头视野内
- 保持人体正面朝向相机，避免侧身或背对相机

### Q3：骨骼数据更新频率低
**原因**：onFrameUpdate回调耗时过长、系统资源占用高
**解决方法**：
- 优化onFrameUpdate回调逻辑，避免耗时操作
- 减少人体跟踪数量，降低maxDetectedBodyNum
- 关闭其他高资源占用应用

### Q4：内存占用持续增长
**原因**：未正确释放ARFrame资源
**解决方法**：
- 在onFrameUpdate回调中使用`await frame.release()`释放帧数据
- 确保每次获取frame后都调用release方法

### Q5：多人体跟踪时骨骼混淆
**原因**：人体间距过小、人体遮挡
**解决方法**：
- 增大人体间距，确保人体之间有足够空间
- 减少跟踪人体数量，降低maxDetectedBodyNum参数
- 提示用户调整站位避免遮挡

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "bodyCount": "检测到的人体对象数量",
  "bodyInfos": [
    {
      "trackId": "人体跟踪ID",
      "landmarks": [
        {
          "type": "骨骼点类型",
          "x": "屏幕X坐标",
          "y": "屏幕Y坐标"
        }
      ]
    }
  ],
  "frameRate": "帧更新频率（fps）",
  "apiUsed": [
    "arViewController.ARViewContext",
    "arEngine.ARSession.getFrame",
    "arEngine.ARFrame.acquireBodySkeleton",
    "arEngine.ARBody.getLandmarks2D"
  ]
}
```

## 参考文档

- [人体跟踪与骨骼关键点识别开发指南](references/arengine-body-guide.md)
- [AR Engine API参考](references/arengine-api-arengine.md)
- [AR场景管理API参考](references/arengine-api-arviewcontroller.md)
- [硬件要求与设备支持](references/arengine-preparations.md)

## 完整示例代码

- [人体骨骼点识别完整示例](assets/ar_body_tracking_example.ets)
- [module.json5 权限与设备配置示例](assets/module.json5)
