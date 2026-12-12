---
name: hmos-arkgraphics-2d-variable-frame-rate
description: 实现HarmonyOS可变帧率绘制能力，涵盖NativeDisplaySoloist独立线程帧率控制(C/C++)、DisplaySync UI帧率控制(ArkTS)、动画帧率设置及XComponent自绘制帧率控制，API 11+/12+，适用于游戏、自绘制UI框架对接、动画性能优化等场景
---

# HarmonyOS可变帧率绘制能力开发指导

## 功能描述

本技能涵盖HarmonyOS ArkGraphics 2D提供的四类可变帧率绘制能力，开发者可根据业务场景选择合适的帧率控制方案：

**子功能一览**：
1. **NativeDisplaySoloist (C/C++)** - 在UI线程以外的独立线程实现帧率控制，支持独占线程和共享线程两种模式。API 12+。
2. **DisplaySync UI帧率控制 (ArkTS)** - 以独立帧率绘制更新UI界面，通过DisplaySync实例设置帧率并注册回调。API 11+。
3. **动画帧率设置 (ArkTS)** - 为属性动画和显式动画配置ExpectedFrameRateRange参数，控制动画绘制帧率。API 11+。
4. **XComponent自绘制帧率控制 (C/C++)** - 基于XComponent进行Native开发时设置帧率范围并注册每帧回调。API 11+。

**系统能力**：
- NativeDisplaySoloist: SystemCapability.Graphic.Graphic2D.HyperGraphicManager
- DisplaySync/XComponent: SystemCapability.ArkUI.ArkUI.Full

## 使用场景

### 触发词
- "DisplaySoloist"、"DisplaySync"、"可变帧率"、"帧率控制"
- "VSync回调"、"独立线程绘制"、"Native帧率"
- "动画帧率"、"属性动画帧率"、"显式动画帧率"
- "XComponent帧率"、"自绘制帧率"
- "ExpectedFrameRateRange"

### 能做
- 创建多个DisplaySoloist/DisplaySync实例实现不同帧率的并行绘制
- 设置期望帧率范围（min、max、expected），expected=0时跟随应用帧率
- 在Native层实现与VSync信号同步的图形绘制
- 为属性动画和显式动画配置期望帧率范围
- 基于XComponent注册每帧回调实现自绘制内容渲染
- 管理独占线程或共享线程的帧率控制实例

### 绝不做
- 不在UI线程中直接调用DisplaySoloist接口
- 不在回调函数中执行耗时操作（超过帧间隔时间，如60fps时超过16.67ms）
- 不在回调函数中执行阻塞操作（sleep、wait、网络请求、文件I/O）
- 不在未停止的情况下直接销毁实例
- 不在非UI上下文中调用DisplaySync.start接口
- 不创建超过系统限制的实例数量（建议不超过5-10个）
- 不在回调中调用可能引起死锁的同步操作

### 补充
- **独占线程模式**：每个DisplaySoloist实例拥有独立线程，互不影响，适用于高性能游戏
- **共享线程模式**：多个实例共享线程，节省资源，适用于普通UI动画
- **expected=0**：表示跟随应用帧率，系统自动调节，适用于后台动画
- **帧率建议**：min=30，max=120，expected根据需求设置（30/60/90/120）
- **API version 18差异**：XComponent回调从"实例存在期间"变为"上树期间"生效
- 回调中timestamp和targetTimestamp单位为纳秒

## 调用规范和规则

### 输入约束
- **帧率范围**：min >= 0，max <= 120，min <= expected <= max（expected=0除外）
- **DisplaySync实例数**：建议不超过5个
- **DisplaySoloist实例数**：建议不超过10个
- **XComponent类型**：必须使用SURFACE类型
- **线程模式**：独占线程(useExclusiveThread=true)或共享线程(false)
- **回调函数**：必须提供有效的回调函数指针

### 执行约束
- **回调最大耗时**：单次不应超过帧间隔时间（60fps=16.67ms，建议<10ms）
- **调用顺序**：创建实例 → 设置帧率范围 → 注册回调 → 启动 → 停止 → 销毁
- **start操作**：必须在UI上下文环境中执行
- **内存管理**：创建的实例必须手动销毁

### 内容约束
- 禁止在回调中执行阻塞操作和耗时计算
- 禁止在异步回调中调用DisplaySync.start接口
- 禁止重入：避免在回调中调用Start/Stop等接口
- 传递给回调的data指针必须保证生命周期有效

### 降级约束
- **start失败**：使用UIContext.runScopedTask指定UI上下文
- **创建失败**：检查返回NULL，独占线程失败可改用共享线程
- **帧率设置失败**：使用默认帧率配置
- **设备不支持**：使用系统默认帧率（通常60fps）

## 调用流程和步骤

### 一、NativeDisplaySoloist (C/C++, API 12+)

#### 步骤1：开发准备

**CMakeLists.txt配置**：
```cmake
target_link_libraries(entry PUBLIC 
    libace_napi.z.so 
    libnative_drawing.so 
    libnative_window.so 
    libace_ndk.z.so 
    libnative_display_soloist.so
)
```

**头文件**：
```c
#include <native_display_soloist/native_display_soloist.h>
#include <ace/xcomponent/native_interface_xcomponent.h>
#include <native_window/external_window.h>
#include "napi/native_api.h"
```

#### 步骤2：创建实例并设置帧率
```c
static OH_DisplaySoloist* g_displaySoloist = NULL;

// 创建实例（false=共享线程，true=独占线程）
g_displaySoloist = OH_DisplaySoloist_Create(false);
if (g_displaySoloist == NULL) {
    printf("Failed to create DisplaySoloist\n");
    return -1;
}

// 设置期望帧率范围
DisplaySoloist_ExpectedRateRange range = {30, 120, 60};  // min, max, expected
int32_t result = OH_DisplaySoloist_SetExpectedFrameRateRange(g_displaySoloist, &range);
```

#### 步骤3：注册并启动帧回调
```c
static void OnFrameCallback(long long timestamp, long long targetTimestamp, void* data) {
    if (data == NULL) return;
    // TODO: 实现每帧绘制逻辑，执行时间不应超过帧间隔
}

// 启动帧回调
OH_DisplaySoloist_Start(g_displaySoloist, OnFrameCallback, userData);

// 停止帧回调
OH_DisplaySoloist_Stop(g_displaySoloist);

// 销毁实例
OH_DisplaySoloist_Destroy(g_displaySoloist);
g_displaySoloist = NULL;
```

#### 步骤4：ArkTS与Native集成
```typescript
export default interface XComponentContext {
  register(): void;
  unregister(): void;
  destroy(): void;
}

@Entry
@Component
struct Index {
  private xComponentContext: XComponentContext | undefined = undefined;
  build() {
    Column() {
      XComponent({ id: 'xcomponentId', type: XComponentType.SURFACE, libraryname: 'entry' })
        .onLoad((ctx) => { this.xComponentContext = ctx as XComponentContext; })
      Button('Start').onClick(() => { this.xComponentContext?.register(); })
      Button('Stop').onClick(() => { this.xComponentContext?.unregister(); })
    }
  }
  aboutToDisappear() {
    this.xComponentContext?.unregister();
    this.xComponentContext?.destroy();
  }
}
```

### 二、DisplaySync UI帧率控制 (ArkTS, API 11+)

#### 步骤1：导入模块并创建实例
```typescript
import { displaySync } from '@kit.ArkGraphics2D';
import { BusinessError } from '@kit.BasicServicesKit';

private backDisplaySync: displaySync.DisplaySync | undefined = undefined;
// 回调引用需保存为成员变量，以便后续 off("frame", callback) 精确取消订阅
private frameCallback: ((intervalInfo: displaySync.IntervalInfo) => void) | undefined = undefined;

// 创建实例
this.backDisplaySync = displaySync.create();

// 设置帧率范围（setExpectedFrameRateRange 校验失败会抛出 401，建议 try-catch）
let range: ExpectedFrameRateRange = {
  expected: 30,
  min: 0,
  max: 120
};
try {
  this.backDisplaySync.setExpectedFrameRateRange(range);
} catch (err) {
  let error = err as BusinessError;
  console.error(`setExpectedFrameRateRange failed, code: ${error.code}, message: ${error.message}`);
}
```

#### 步骤2：注册回调并启动
```typescript
// 注册帧回调（保存为成员变量，便于销毁时精确 off 取消订阅）
this.frameCallback = (intervalInfo: displaySync.IntervalInfo) => {
  let currentTimestamp = intervalInfo.timestamp;
  let nextTimestamp = intervalInfo.targetTimestamp;
  // 执行UI内容更新逻辑（订阅函数运行于UI主线程，禁止耗时操作）
  this.drawSize += 1;
};
try {
  this.backDisplaySync.on("frame", this.frameCallback);
} catch (err) {
  let error = err as BusinessError;
  console.error(`on frame failed, code: ${error.code}, message: ${error.message}`);
}

// 在UI上下文中直接启动（aboutToAppear/onClick 等UI上下文中可直接调用）
this.backDisplaySync.start();

// 异步回调中需使用UIContext.runScopedTask（非UI上下文/异步回调中 start 会失败）
import { UIContext } from '@kit.ArkUI';
let uiContext: UIContext = this.getUIContext();
uiContext?.runScopedTask(() => {
  this.backDisplaySync?.start();
});
```

#### 步骤3：停止并清理资源
```typescript
// 停止帧回调
this.backDisplaySync.stop();

// 取消订阅（推荐传入保存的回调引用做精确取消；不传 callback 则取消全部订阅）
if (this.frameCallback) {
  this.backDisplaySync.off("frame", this.frameCallback);
}
// 取消全部订阅（可选，二选一即可）
// this.backDisplaySync.off("frame");

// 在组件销毁时完整清理（stop + off + 置空，避免内存泄漏与重复回调）
aboutToDisappear() {
  if (this.backDisplaySync) {
    this.backDisplaySync.stop();
    if (this.frameCallback) {
      this.backDisplaySync.off("frame", this.frameCallback);
      this.frameCallback = undefined;
    }
    this.backDisplaySync = undefined;
  }
}
```

### 三、动画帧率设置 (ArkTS, API 11+)

#### 属性动画帧率设置
```typescript
@Entry
@Component
struct PropertyAnimationExample {
  @State widthSize: number = 250;
  
  build() {
    Button('change size')
      .width(this.widthSize)
      .animation({
        duration: 2000,
        curve: Curve.EaseOut,
        expectedFrameRateRange: {
          expected: 60,
          min: 0,
          max: 120
        }
      })
  }
}
```

#### 显式动画帧率设置
```typescript
Button('start animation')
  .onClick(() => {
    this.getUIContext()?.animateTo({
      duration: 2000,
      curve: Curve.EaseOut,
      expectedFrameRateRange: {
        expected: 30,
        min: 0,
        max: 120
      }
    }, () => {
      this.widthSize = 150;
    });
  })
```

#### 错误处理与降级
```typescript
try {
  this.getUIContext()?.animateTo({
    duration: 2000,
    expectedFrameRateRange: { expected: 60, min: 0, max: 120 }
  }, () => { this.widthSize = 150; });
} catch (error) {
  console.error('Animation failed:', error);
  // 降级处理：使用默认帧率
  this.getUIContext()?.animateTo({ duration: 2000 }, () => { this.widthSize = 150; });
}
```

### 四、XComponent自绘制帧率控制 (C/C++, API 11+)

#### 步骤1：设置帧率范围并注册回调
```c
#include <ace/xcomponent/native_interface_xcomponent.h>

// 设置期望帧率范围
OH_NativeXComponent_ExpectedRateRange range;
range.min = 30;
range.max = 120;
range.expected = 60;
int32_t result = OH_NativeXComponent_SetExpectedFrameRateRange(component, &range);

// 定义回调函数（运行于UI主线程，禁止耗时操作）
static void OnFrameCallback(OH_NativeXComponent* component, 
                            uint64_t timestamp, uint64_t targetTimestamp) {
    uint64_t width, height;
    OH_NativeXComponent_GetXComponentSize(component, window, &width, &height);
    // TODO: 执行绘制逻辑
}

// 注册回调（同时启动每帧回调）
OH_NativeXComponent_RegisterOnFrameCallback(component, OnFrameCallback);

// 取消注册（同时停止回调）
OH_NativeXComponent_UnregisterOnFrameCallback(component);
```

#### 步骤2：ArkTS层对接
```typescript
export default interface XComponentContext {
  register(): void;
  unregister(): void;
}

@Entry
@Component
struct Index {
  private xComponentContext: XComponentContext | undefined = undefined;
  build() {
    Column() {
      XComponent({ id: 'xcomponentId', type: XComponentType.SURFACE, libraryname: 'entry' })
        .onLoad((ctx) => { this.xComponentContext = ctx as XComponentContext; })
      Row() {
        Button('Start').onClick(() => { this.xComponentContext?.register(); })
        Button('Stop').onClick(() => { this.xComponentContext?.unregister(); })
      }
    }
  }
  aboutToDisappear() {
    this.xComponentContext?.unregister();
  }
}
```

#### 步骤3：错误处理
```c
void HandleFrameRateError(int32_t errorCode) {
    switch (errorCode) {
        case OH_NATIVEXCOMPONENT_RESULT_SUCCESS:
            printf("Success\n"); break;
        case OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER:
            printf("Invalid parameter: check component pointer or range values\n"); break;
        case OH_NATIVEXCOMPONENT_RESULT_FAILED:
            printf("Operation failed: check XComponent state\n"); break;
        default:
            printf("Unknown error: %d\n", errorCode);
    }
}
```

## 错误码说明

| 错误码 | 模块 | 说明 | 解决方法 |
|-------|------|------|---------|
| 0 | NativeDisplaySoloist | 执行成功 | - |
| -1 | NativeDisplaySoloist | 执行失败 | 检查参数有效性，实例是否已创建 |
| NULL | NativeDisplaySoloist | Create返回NULL | 内存不足或实例超限，检查系统内存 |
| 401 | DisplaySync/Animation | 参数错误 | 检查ExpectedFrameRateRange：min>=0，max<=120，expected在范围内 |
| OH_NATIVEXCOMPONENT_RESULT_SUCCESS (0) | XComponent | 操作成功 | 无需处理 |
| OH_NATIVEXCOMPONENT_RESULT_FAILED (-1) | XComponent | 操作失败 | 检查XComponent组件状态 |
| OH_NATIVEXCOMPONENT_RESULT_BAD_PARAMETER (-2) | XComponent | 无效参数 | 检查component指针和帧率范围参数 |

## 编译和修复问题

### 环境要求
- **NativeDisplaySoloist**：HarmonyOS API 12+，DevEco Studio 3.1+，NDK r12+
- **DisplaySync UI/动画**：HarmonyOS API 11+，DevEco Studio 4.0+
- **XComponent**：HarmonyOS API 11+，DevEco Studio 3.1+，NDK r12+
- **环境**：HarmonyOS API 24（SDK 6.1.1），DevEco Studio 6.1.1，ArkTS DisplaySync+动画帧率场景已通过编译验证（BUILD SUCCESSFUL）。

### 常见编译问题

**问题1：找不到头文件**
```
fatal error: native_display_soloist/native_display_soloist.h: No such file or directory
```
**解决**：确认SDK版本>=API 12，检查NDK路径配置，build-profile.json5中添加externalNativeOptions。

**问题2：链接错误**
```
undefined reference to `OH_DisplaySoloist_Create'
```
**解决**：CMakeLists.txt中添加`libnative_display_soloist.so`（NativeDisplaySoloist）或`libace_ndk.z.so`（XComponent）。

**问题3：ArkTS模块导入失败**
```
Error: Cannot find module '@kit.ArkGraphics2D'
```
**解决**：确保项目API version >= 11，build-profile.json5配置正确的compileSdkVersion。

**问题4：ExpectedFrameRateRange类型未定义**
```
Error: Type 'ExpectedFrameRateRange' is not defined
```
**解决**：该类型已在动画模块中定义，API 11+无需额外导入，直接使用。确认SDK版本。

**问题5：UI上下文不明确**
```
Error: UI context is not defined.
```
**解决**：使用`this.getUIContext()?.animateTo()`代替全局`animateTo()`，异步回调中使用`UIContext.runScopedTask`。

**问题6：XComponent onLoad回调未触发**
```
TypeError: Cannot read property 'register' of undefined
```
**解决**：检查XComponent的libraryname是否与Native模块名称匹配。

## 常见问题与解决方法

### Q1：start接口调用失败，订阅函数不执行
**原因**：start接口需在UI页面上下文中调用，异步回调中无法跟踪UI上下文。
**解决**：在aboutToAppear等UI生命周期中直接调用start；异步回调中使用`UIContext.runScopedTask`包装。

### Q2：帧率设置无效，实际帧率与期望不符
**原因**：帧率受系统调度和设备性能影响，期望值仅作参考。
**解决**：确保expected在[min,max]范围内；降低回调执行耗时；调整min/max给系统更大调度空间。

### Q3：回调函数执行超时导致掉帧
**原因**：回调中执行了耗时操作。
**解决**：优化回调性能，将耗时操作移到其他线程；简化每帧绘制逻辑；降低帧率减少回调频次。

### Q4：程序退出时崩溃或内存泄漏
**原因**：未正确销毁实例。
**解决**：退出前调用Stop和Destroy；aboutToDisappear中调用stop并置空；使用RAII模式管理资源。

### Q5：独占线程模式创建失败
**原因**：系统线程资源不足。
**解决**：检查系统线程限制；改用共享线程模式；减少其他线程创建。

### Q6：多实例运行冲突
**原因**：多个实例同时运行抢占资源。
**解决**：减少实例数量（DisplaySync<5个）；协调各实例帧率范围避免同时高帧率；适时stop不需要的实例。

### Q7：如何选择帧率模式和参数
**高帧率(90-120fps)**：游戏、快速滑动、复杂动画
**标准帧率(60fps)**：普通UI动画、过渡效果
**低帧率(30fps)**：慢速动画、后台动画、省电模式
**动态帧率(expected=0)**：跟随应用帧率，系统自动调节

### Q8：XComponent回调时机差异
**API 18前**：回调在XComponent实例存在期间持续生效。
**API 18后**：回调仅在XComponent上树期间生效。
**解决**：确认API版本，在正确时机调用UnregisterOnFrameCallback。

### Q9：属性动画和显式动画的帧率设置区别
**属性动画**：在`.animation()`方法中设置expectedFrameRateRange参数。
**显式动画**：在`animateTo()`方法的AnimateParam中设置expectedFrameRateRange参数。
参数格式相同，但调用方式不同。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "module": "NativeDisplaySoloist | DisplaySync | Animation | XComponent",
  "instanceMode": "exclusive_thread | shared_thread",
  "frameRateRange": {
    "min": 30,
    "max": 120,
    "expected": 60
  },
  "callbackRegistered": true,
  "apiUsed": ["Create", "SetExpectedFrameRateRange", "Start", "Stop", "Destroy"],
  "renderingStats": {
    "totalFrames": 0,
    "averageFrameTime": 0,
    "actualFrameRate": 0
  }
}
```

## 参考文档

### NativeDisplaySoloist
- [API开发指南](references/displaysoloist-native-guidelines-original.md) - NativeDisplaySoloist开发指导原始文档
- [API参考说明](references/capi-nativedisplaysoloist.md) - NativeDisplaySoloist C API参考

### DisplaySync UI帧率控制
- [API开发指南](references/displaysync-ui-guide.md) - 请求UI绘制帧率开发指导
- [API参考说明](references/js-apis-graphics-displaysync.md) - @ohos.graphics.displaySync可变帧率模块

### 动画帧率设置
- [API开发指南](references/displaysync-animation-guide.md) - 请求动画绘制帧率开发指导

### XComponent自绘制帧率控制
- [API开发指南](references/displaysync-xcomponent.md) - 请求自绘制内容绘制帧率开发指导
- [ExpectedRateRange结构体](references/expectedraterange-struct.md) - OH_NativeXComponent_ExpectedRateRange定义

## 示例代码

### NativeDisplaySoloist
- [C++完整示例](assets/displaysoloist_complete_example.cpp) - 包含完整初始化、帧回调、绘制、清理流程
- [CMakeLists.txt配置](assets/CMakeLists.txt) - 项目编译配置

### DisplaySync UI帧率控制
- [ArkTS完整示例](assets/example_displaysync_ui.ets) - 多帧率UI绘制示例

### 动画帧率设置
- [属性动画帧率设置示例](assets/property-animation-example.ets) - 属性动画expectedFrameRateRange配置

### XComponent自绘制帧率控制
- [C++示例代码](assets/example_displaysync_xcomponent.cpp) - XComponent帧率设置和回调注册
