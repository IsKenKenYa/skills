---
name: hmos-input-kit-pointer-style
description: 控制鼠标光标的显示隐藏和样式设置，支持全局和窗口级光标控制，提供同步和异步接口，适用于视频播放、取色器、自定义光标等场景
---

# 鼠标光标开发技能

## 功能描述

本技能提供鼠标光标的完整控制能力，包括：

- **光标可见性控制**：设置和查询鼠标光标的显示/隐藏状态
- **光标样式管理**：设置和查询49种预定义的光标样式（如默认、取色器、十字、移动等）
- **自定义光标**：支持使用自定义图片作为光标样式
- **窗口级控制**：支持对指定窗口的光标样式进行设置和查询
- **同步/异步接口**：提供同步和异步两种调用方式

核心API模块：`@kit.InputKit` 的 `pointer` 模块

## 使用场景

### 触发词
- "隐藏鼠标光标"
- "显示鼠标光标"
- "设置光标样式"
- "取色器光标"
- "全屏视频隐藏光标"
- "自定义光标"
- "鼠标光标控制"

### 能做
- 在全屏视频播放时隐藏鼠标光标，提升用户体验
- 在取色器功能中使用取色器样式的光标
- 根据应用状态动态切换光标样式（如移动、缩放、文本选择等）
- 使用自定义图片作为光标
- 查询当前光标的显示状态和样式

### 绝不做
- 不处理触摸事件或手势识别
- 不处理键盘输入事件
- 不处理鼠标点击事件
- 不控制其他输入设备
- 不处理光标移动轨迹追踪

### 补充
- 光标控制接口会影响全局或指定窗口的光标状态
- 自定义光标图片最大支持256x256像素
- 光标样式设置后，在窗口布局改变、页面跳转等场景可能需要重新设置
- API支持从API version 9开始，部分接口有更高版本要求

## 调用规范和规则

### 输入约束
- **windowId**: 窗口ID，取值范围：大于等于0的整数（setPointerStyle），或大于等于-1（getPointerStyle，-1表示全局窗口）
- **visible**: 布尔值，true表示显示光标，false表示隐藏光标
- **pointerStyle**: PointerStyle枚举值，共49种预定义样式
- **pixelMap**: 自定义光标图片，最大尺寸256x256像素
- **focusX/focusY**: 自定义光标焦点坐标，取值范围：大于等于0，最大不超过图片尺寸

### 执行约束
- 最大耗时：异步接口建议设置超时时间5秒
- 最大迭代次数：不建议在循环中频繁调用
- API调用频次：无明确限制，但应避免短时间内大量调用

### 内容约束
- 禁止使用无效的窗口ID（不属于当前进程的窗口ID）
- 禁止使用超出范围的枚举值
- 禁止使用null或undefined作为必要参数
- 自定义光标图片必须为有效的PixelMap对象

### 降级约束
- 窗口ID无效：提示错误并使用有效窗口ID重试
- 光标样式设置失败：使用默认光标样式
- 自定义光标加载失败：回退到系统默认光标
- API版本不支持：提示用户升级系统版本

## 调用流程和步骤

### 场景1：设置鼠标光标隐藏（全屏视频播放）

#### 步骤1：导入必要模块

```typescript
import { pointer } from '@kit.InputKit';
import { hilog } from '@kit.PerformanceLogKit';

const DOMAIN = 0xFF00;
const TAG = 'PointerControl';
```

#### 步骤2：隐藏鼠标光标

```typescript
// 隐藏鼠标光标（应用切换到全屏播放时）
try {
  pointer.setPointerVisible(false, (error: Error) => {
    if (error) {
      hilog.error(DOMAIN, TAG, `Set pointer visible failed, error: %{public}s`,
        JSON.stringify(error, ["code", "message"]));
      return;
    }
    hilog.info(DOMAIN, TAG, 'Set pointer visible success.');
  });
} catch (error) {
  hilog.error(DOMAIN, TAG, `The mouse pointer hide attributes is failed. %{public}s`,
    JSON.stringify(error, ["code", "message"]));
}
```

#### 步骤3：显示鼠标光标（退出全屏时）

```typescript
// 显示鼠标光标（应用退出全屏播放时）
try {
  pointer.setPointerVisible(true, (error: Error) => {
    if (error) {
      hilog.error(DOMAIN, TAG, `Set pointer visible failed, error: %{public}s`,
        JSON.stringify(error, ["code", "message"]));
      return;
    }
    hilog.info(DOMAIN, TAG, 'Set pointer visible success.');
  });
} catch (error) {
  hilog.error(DOMAIN, TAG, `Set pointer visible failed, error: %{public}s`,
    JSON.stringify(error, ["code", "message"]));
}
```

### 场景2：设置鼠标光标样式（取色器功能）

#### 步骤1：导入必要模块

```typescript
import { pointer } from '@kit.InputKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceLogKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0xFF00;
const TAG = 'PointerStyleControl';
```

#### 步骤2：获取窗口ID

```typescript
// 获取当前窗口实例和窗口ID
window.getLastWindow(this.getUIContext().getHostContext(),
  (error: BusinessError, windowClass: window.Window) => {
    if (error.code) {
      hilog.error(DOMAIN, TAG, 'Failed to obtain the top window. Cause: %{public}s',
        JSON.stringify(error));
      return;
    }
    let windowId = windowClass.getWindowProperties().id;
    if (windowId < 0) {
      hilog.info(DOMAIN, TAG, 'Invalid windowId');
      return;
    }
    // 后续使用windowId设置光标样式
  });
```

#### 步骤3：设置取色器光标样式

```typescript
// 设置鼠标光标样式为取色器样式
try {
  pointer.setPointerStyle(windowId, pointer.PointerStyle.COLOR_SUCKER).then(() => {
    hilog.info(DOMAIN, TAG, 'Successfully set mouse pointer style to color picker');
  });
} catch (error) {
  hilog.error(DOMAIN, TAG, `Failed to set the pointer style, error=%{public}s, msg=%{public}s`,
    JSON.stringify(error), error.message);
}
```

#### 步骤4：恢复默认光标样式

```typescript
// 取色结束后，恢复默认光标样式
try {
  pointer.setPointerStyle(windowId, pointer.PointerStyle.DEFAULT).then(() => {
    hilog.info(DOMAIN, TAG, 'Successfully set mouse pointer style to default');
  });
} catch (error) {
  hilog.error(DOMAIN, TAG, `Failed to set the pointer style, error=%{public}s, msg=%{public}s`,
    JSON.stringify(error), error.message);
}
```

### 场景3：设置自定义光标

#### 步骤1：导入必要模块

```typescript
import { pointer } from '@kit.InputKit';
import { window } from '@kit.ArkUI';
import { image } from '@kit.ImageKit';
import { hilog } from '@kit.PerformanceLogKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

#### 步骤2：加载自定义光标图片

```typescript
// 加载自定义光标图片资源
this.getUIContext()?.getHostContext()?.resourceManager.getMediaContent(
  $r("app.media.custom_cursor").id, (error: BusinessError, svgFileData: Uint8Array) => {
    if (error) {
      hilog.error(DOMAIN, TAG, 'Failed to load cursor image: %{public}s',
        JSON.stringify(error));
      return;
    }
    const svgBuffer: ArrayBuffer = svgFileData.buffer.slice(0);
    let svgImageSource: image.ImageSource = image.createImageSource(svgBuffer);
    let svgDecodingOptions: image.DecodingOptions = { 
      desiredSize: { width: 48, height: 48 } 
    };
    
    svgImageSource.createPixelMap(svgDecodingOptions).then((pixelMap) => {
      // 获取窗口ID并设置自定义光标
      window.getLastWindow(this.getUIContext().getHostContext(), 
        (error: BusinessError, win: window.Window) => {
          if (error.code) {
            hilog.error(DOMAIN, TAG, 'Failed to obtain window: %{public}s',
              JSON.stringify(error));
            return;
          }
          let windowId = win.getWindowProperties().id;
          
          // 设置自定义光标（焦点在图片中心）
          pointer.setCustomCursor(windowId, pixelMap, 24, 24).then(() => {
            hilog.info(DOMAIN, TAG, 'Successfully set custom cursor');
          }).catch((error: BusinessError) => {
            hilog.error(DOMAIN, TAG, 'Failed to set custom cursor: %{public}s',
              JSON.stringify(error));
          });
        });
    });
  });
```

### 场景4：查询光标状态和样式

#### 步骤1：查询光标显示状态

```typescript
// 使用同步接口查询光标显示状态
try {
  let visible: boolean = pointer.isPointerVisibleSync();
  hilog.info(DOMAIN, TAG, `Current pointer visible: ${visible}`);
} catch (error) {
  hilog.error(DOMAIN, TAG, 'Failed to get pointer visible: %{public}s',
    JSON.stringify(error));
}

// 使用异步接口查询光标显示状态
pointer.isPointerVisible().then((visible: boolean) => {
  hilog.info(DOMAIN, TAG, `Current pointer visible: ${visible}`);
}).catch((error: BusinessError) => {
  hilog.error(DOMAIN, TAG, 'Failed to get pointer visible: %{public}s',
    JSON.stringify(error));
});
```

#### 步骤2：查询光标样式

```typescript
// 获取窗口ID
window.getLastWindow(this.getUIContext().getHostContext(),
  (error: BusinessError, win: window.Window) => {
    if (error.code) {
      hilog.error(DOMAIN, TAG, 'Failed to obtain window: %{public}s',
        JSON.stringify(error));
      return;
    }
    let windowId = win.getWindowProperties().id;
    
    // 使用同步接口查询光标样式
    try {
      let style: pointer.PointerStyle = pointer.getPointerStyleSync(windowId);
      hilog.info(DOMAIN, TAG, `Current pointer style: ${style}`);
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Failed to get pointer style: %{public}s',
        JSON.stringify(error));
    }
  });
```

## 错误码说明

| 错误码 | 说明 | 可能原因 | 解决方法 |
|-------|------|---------|---------|
| 401 | 参数错误 | 1. 必填参数未指定<br>2. 参数类型错误<br>3. 参数验证失败 | 检查参数类型和取值范围，确保参数正确 |
| 801 | 能力不支持 | 设备不支持该能力 | 检查设备是否支持鼠标光标控制能力 |
| 26500001 | 无效的windowId | 窗口ID不属于当前进程 | 使用windowClass.getWindowProperties()获取有效的窗口ID |
| 3800001 | 多模输入服务内部错误 | 内存分配失败、线程繁忙、服务异常退出等 | 建议稍后重试 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.InputKit": ">=1.0.0",
    "@kit.ArkUI": ">=1.0.0",
    "@kit.ImageKit": ">=1.0.0",
    "@kit.PerformanceLogKit": ">=1.0.0",
    "@kit.BasicServicesKit": ">=1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API version >= 9（部分接口需要更高版本）
- DevEco Studio >= 3.1
- ArkTS语言支持

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.InputKit' or its corresponding type declarations.
```
**解决方法**：确保项目配置文件中已添加正确的Kit依赖，检查API version是否满足要求。

**问题2：window.getLastWindow接口找不到**
```
Error: Property 'getLastWindow' does not exist on type 'typeof window'.
```
**解决方法**：确保从 `@kit.ArkUI` 导入 window 模块，而不是其他包。

**问题3：PointerStyle枚举值不存在**
```
Error: Property 'COLOR_SUCKER' does not exist on type 'typeof PointerStyle'.
```
**解决方法**：检查API version是否支持该枚举值，部分样式需要更高版本。

## 常见问题与解决方法

### Q1：设置光标样式后，光标样式自动恢复为默认样式
**原因**：窗口布局改变、热区切换、页面跳转、光标移出再回到窗口等场景可能导致光标样式被重置。
**解决方法**：
- 在窗口焦点恢复或页面显示时重新设置光标样式
- 监听窗口状态变化事件，在合适的时机重新设置
- 使用持久化标记记录光标状态，需要时恢复

### Q2：自定义光标不显示或显示异常
**原因**：图片资源加载失败、图片尺寸超出限制、焦点坐标不正确。
**解决方法**：
- 确保图片资源正确加载，使用有效的PixelMap对象
- 图片尺寸不超过256x256像素
- 焦点坐标不超过图片的实际尺寸
- 使用正确的窗口ID

### Q3：窗口ID无效错误
**原因**：使用的窗口ID不属于当前进程。
**解决方法**：
- 通过 `window.getLastWindow()` 获取当前窗口实例
- 使用 `windowClass.getWindowProperties().id` 获取窗口ID
- 不要使用硬编码的窗口ID

### Q4：API调用失败但没有错误信息
**原因**：未正确捕获异常或处理错误回调。
**解决方法**：
- 使用 try-catch 捕获同步接口的异常
- 为异步接口提供错误回调或使用 .catch() 处理 Promise
- 检查日志输出，使用 hilog 记录详细错误信息

### Q5：某些光标样式在不同设备上显示不一致
**原因**：不同设备对光标样式的支持程度可能不同。
**解决方法**：
- 使用前检查设备是否支持该能力（错误码801）
- 提供降级方案，在不支持的设备上使用默认样式
- 在文档中说明不同设备的兼容性

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "function": "鼠标光标控制",
  "operations": [
    {
      "operation": "设置光标可见性",
      "api": "pointer.setPointerVisible/setPointerVisibleSync",
      "result": "成功/失败"
    },
    {
      "operation": "查询光标可见性",
      "api": "pointer.isPointerVisible/isPointerVisibleSync",
      "result": "true/false"
    },
    {
      "operation": "设置光标样式",
      "api": "pointer.setPointerStyle/setPointerStyleSync",
      "result": "成功/失败"
    },
    {
      "operation": "查询光标样式",
      "api": "pointer.getPointerStyle/getPointerStyleSync",
      "result": "PointerStyle枚举值"
    },
    {
      "operation": "设置自定义光标",
      "api": "pointer.setCustomCursor/setCustomCursorSync",
      "result": "成功/失败"
    }
  ],
  "apiUsed": [
    "@kit.InputKit.pointer",
    "@kit.ArkUI.window",
    "@kit.ImageKit.image"
  ]
}
```

## 参考文档

- [鼠标光标开发指导](references/pointerstyle-guidelines.md)
- [@ohos.multimodalInput.pointer API参考](references/js-apis-pointer.md)
- [鼠标光标错误码](references/errorcode-pointer.md)
- [在线API参考文档](references/js-apis-pointer.md)

## 完整示例代码

- [全屏视频隐藏光标示例](assets/hide-pointer-fullscreen.ets)
- [取色器光标样式示例](assets/color-picker-cursor.ets)
- [自定义光标示例](assets/custom-cursor.ets)
- [光标状态查询示例](assets/query-pointer-status.ets)
