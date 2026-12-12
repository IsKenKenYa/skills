---
name: hmos-ui-design-kit-hds-tabs-bar-floating-style
description: 设置HdsTabs页签栏的悬浮样式，支持页签栏悬浮和迷你栏显示，需6.1.0(23)版本，适用于底部导航页签的悬浮显示场景
---

# 设置页签栏的悬浮样式技能

## 功能描述

本技能用于设置HdsTabs组件的页签栏悬浮样式，实现页签栏悬浮于TabContent之上的视觉效果。支持配置页签栏宽度、底部边距、渐变蒙层、材质效果以及可选的迷你栏自定义区域。从6.1.0(23)版本开始支持。

### 核心特性

- **页签栏悬浮**：页签栏叠加在TabContent之上，背后模糊效果
- **迷你栏支持**：自定义区域与页签栏高度相等且水平对齐，支持展开和折叠
- **渐变蒙层**：可配置渐变模糊的颜色和高度
- **材质效果**：支持系统材质效果的沉浸式和自适应模式

## 使用场景

### 触发词

- "设置页签栏悬浮样式"
- "页签栏悬浮"
- "迷你栏"
- "HdsTabs悬浮效果"
- "底部页签悬浮"

### 能做

- 配置页签栏悬浮样式，包括宽度、边距、蒙层等参数
- 设置迷你栏的自定义内容，实现展开和折叠效果
- 配置系统材质效果的类型和级别
- 实现页签栏与内容区的叠加布局

### 绝不做

- 不支持TV设备（HdsTabs组件在TV无效果）
- 不支持顶部页签栏的悬浮样式（必须barPosition为BarPosition.End）
- 不支持纵向页签栏的悬浮样式（必须vertical为false）
- 不支持低于6.1.0(23)版本的环境

### 补充

- 页签栏悬浮样式必须同时设置barOverlap(true)、barPosition(BarPosition.End)、vertical(false)三个属性
- 迷你栏为可选配置，不设置时仅显示页签栏
- 页签栏宽度支持小、中、大三种尺寸配置

## 调用规范和规则

### 输入约束

- **API版本**：最低6.1.0(23)
- **组件导入**：需从@kit.UIDesignKit导入HdsTabs、HdsTabsController、hdsMaterial
- **属性配置**：必须设置barOverlap、barPosition、vertical三个基础属性
- **页签数量**：至少2个TabContent子组件

### 执行约束

- **布局位置**：barPosition必须为BarPosition.End（底部）
- **布局方向**：vertical必须为false（横向）
- **层级叠加**：barOverlap必须为true（悬浮）
- **材质类型**：支持hdsMaterial.MaterialType.IMMERSIVE等系统材质类型
- **材质级别**：支持hdsMaterial.MaterialLevel.ADAPTIVE等材质级别

### 内容约束

- 禁止使用无效的材质类型或级别
- 禁止设置超出组件范围的页签栏宽度
- 禁止设置负数的底部边距或蒙层高度
- 迷你栏的miniBarBuilder必须返回有效的组件内容

### 降级约束

- **版本不支持**：提示用户升级到6.1.0(23)及以上版本
- **参数无效**：使用默认参数值，如默认宽度、默认边距等
- **迷你栏构建失败**：仅显示页签栏悬浮效果，不显示迷你栏

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：

1. 检查API版本是否≥6.1.0(23)
2. 确认运行环境非TV设备
3. 准备HdsTabsController控制器实例

**参数准备**：

```typescript
import { HdsTabs, HdsTabsController, hdsMaterial } from '@kit.UIDesignKit';

private controller: HdsTabsController = new HdsTabsController();
```

### 步骤2：设置基础属性

**基础配置**：

```typescript
HdsTabs({ controller: this.controller }) {
  // TabContent子组件
}
.barOverlap(true)       // 设置TabBar悬浮于TabContent之上
.barPosition(BarPosition.End)  // 设置页签栏位于容器底部
.vertical(false)        // 设置为横向布局
```

### 步骤3：配置悬浮样式

**悬浮样式配置**：

```typescript
.barFloatingStyle({
  barWidth: { 
    smallWidth: 200,    // 小尺寸宽度（单位：vp）
    mediumWidth: 300,   // 中尺寸宽度（单位：vp）
    largeWidth: 400     // 大尺寸宽度（单位：vp）
  },
  barBottomMargin: 28,  // 页签栏底部边距（单位：vp）
  gradientMask: { 
    maskColor: '#66F1F3F5',  // 渐变蒙层颜色
    maskHeight: 92           // 渐变蒙层高度（单位：vp）
  },
  systemMaterialEffect: {
    materialType: hdsMaterial.MaterialType.IMMERSIVE,  // 材质类型：沉浸式
    materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE  // 材质级别：自适应
  }
})
```

### 步骤4：配置迷你栏（可选）

**迷你栏配置**：

`miniBar` 是 `barFloatingStyle({...})` 对象内部的一个字段（不是链式属性），其唯一必填项为 `miniBarBuilder`（类型为 `CustomBuilder | ComponentContent`）。推荐用箭头函数包裹 `@Builder` 方法：`miniBarBuilder: () => this.miniBarBuilder()`。

```typescript
@Builder
miniBarBuilder() {
  Row() {
    Column() {
      Image($r('sys.media.ohos_ic_public_pause'))
        .width(40)
        .height(40)
        .borderRadius(40)
    }.width(48).height(48).justifyContent(FlexAlign.Center).margin({left: 4, right: 4})

    Text('Hello')

    Column() {
      Image($r('sys.media.ohos_ic_public_play'))
        .width(40)
        .height(40)
        .borderRadius(40)
    }.width(48).height(48).justifyContent(FlexAlign.Center)
  }
}

// 注意：miniBar 是 barFloatingStyle 对象的内部字段，不是独立的链式属性
.barFloatingStyle({
  // ... 其它字段：barWidth / barBottomMargin / gradientMask / systemMaterialEffect
  miniBar: {
    miniBarBuilder: () => this.miniBarBuilder()
  }
})
```

> 说明：`HdsTabsMiniBar` 还包含可选字段 `miniBarWidth`（`HdsBarWidthRangeOptions`）、`miniBarStyle`（`HdsBarStyle`，枚举 `COLLAPSE=0` / `EXPAND=1`）、`enableMiniBarBackground`（默认 `true`）、`enableMiniBarClipBuilder`（默认 `true`）。未设置 `miniBar` 字段时，仅显示页签栏悬浮效果，不显示迷你栏。

### 步骤5：添加TabContent子组件

**页签内容配置**：

```typescript
TabContent() {
  Scroll() {
    Column(){
      // 页签内容
    }
  }
}
.tabBar(new BottomTabBarStyle($r('sys.media.ohos_ic_public_clock'), 'Green'))
```

### 步骤6：错误处理

```typescript
try {
  // HdsTabs组件配置
} catch (error) {
  console.error('HdsTabs配置失败:', error.message);
  // 降级处理：使用普通Tabs组件
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| VERSION_NOT_SUPPORT | API版本低于6.1.0(23) | 升级到6.1.0(23)及以上版本 |
| TV_DEVICE_UNSUPPORTED | 在TV设备上运行 | 提示该组件不支持TV设备，使用其他设备类型 |
| INVALID_BAR_POSITION | barPosition未设置为BarPosition.End | 设置barPosition(BarPosition.End) |
| INVALID_VERTICAL | vertical设置为true | 设置vertical(false) |
| INVALID_BAR_OVERLAP | barOverlap未设置为true | 设置barOverlap(true) |
| INVALID_MATERIAL_TYPE | 材质类型参数无效 | 使用hdsMaterial.MaterialType.IMMERSIVE等有效值 |
| INVALID_MATERIAL_LEVEL | 材质级别参数无效 | 使用hdsMaterial.MaterialLevel.ADAPTIVE等有效值 |
| MINIBAR_BUILDER_FAILED | 迷你栏构建器返回无效内容 | 检查miniBarBuilder返回的组件是否有效 |

## 编译和修复问题

### 依赖声明

`@kit.UIDesignKit` 是 HMS 平台 Kit，随 HarmonyOS SDK 分发，**无需在 `oh-package.json5` 中声明依赖**。仅需在 `build-profile.json5` 中将 `compatibleSdkVersion` 与 `targetSdkVersion` 配置为 `6.1.0(23)` 及以上版本：

```json5
// build-profile.json5（节选）
{
  "app": {
    "products": [
      {
        "name": "default",
        "targetSdkVersion": "6.1.1(24)",
        "compatibleSdkVersion": "6.1.1(24)",
        "runtimeOS": "HarmonyOS"
      }
    ]
  }
}
```

编译工具链会自动从 SDK 的 `hms/ets` 目录解析 `@kit.UIDesignKit` 及其内部的 `@hms.hds.hdsBaseComponent`（HdsTabs/HdsTabsAttribute/HdsTabsController）、`@hms.hds.hdsMaterial`（hdsMaterial.MaterialType/MaterialLevel）等模块。

### 环境要求

- **HarmonyOS版本**：6.1.0(23)及以上
- **DevEco Studio**：支持HarmonyOS 6.1.0(23)开发的版本
- **设备类型**：非TV设备（手机、平板等）

### 常见编译问题

**问题1：HdsTabsAttribute未导入**

```
错误：Cannot find name 'HdsTabsAttribute'
```

**解决方法**：从6.0.2(22)版本开始，编译工具链会自动导入HdsTabsAttribute，无需手动导入。如需手动导入：

```typescript
import { HdsTabs, HdsTabsAttribute, HdsTabsController, hdsMaterial } from '@kit.UIDesignKit';
```

**问题2：版本过低导致API不存在**

```
错误：Property 'barFloatingStyle' does not exist on type 'HdsTabsAttribute'
```

**解决方法**：确认API版本≥6.1.0(23)，升级SDK版本或使用普通Tabs组件替代。

**问题3：TV设备编译警告**

```
警告：该组件暂不支持TV设备
```

**解决方法**：该警告为预期行为，HdsTabs组件在TV设备上无效果，建议使用其他设备类型或替代组件。

**问题4：app.media资源不存在导致编译失败**

```
ERROR: Cannot find resource 'app.media.alarm_stop'
ERROR: Cannot find resource 'app.media.ocean'
ERROR: Cannot find resource 'app.media.desert'
ERROR: Cannot find resource 'app.media.mountain'
```

**原因**：完整示例代码（`assets/hds-tabs-bar-floating-example.ets`）中引用了 `app.media.alarm_stop`、`app.media.ocean`、`app.media.desert`、`app.media.mountain` 等**应用级媒体资源**。这些图片仅存在于样例工程，在新建的空鸿蒙工程中并不存在，直接照搬示例会导致 `CompileResource` / `BuildJS` 阶段报"资源未找到"错误而编译失败。

**解决方法**（任选其一）：

1. **推荐**：将 `app.media.*` 引用替换为系统级资源 `sys.media.*`（运行时由系统提供，无需打包进应用，不会引发资源缺失编译错误）：
   ```typescript
   // 示例中的迷你栏图标
   Image($r('sys.media.ohos_ic_public_pause'))   // 替代 app.media.alarm_stop
   Image($r('sys.media.ohos_ic_public_play'))     // 替代 app.media.alarm_stop 的另一处
   // 示例中的页签图标
   Image($r('sys.media.ohos_ic_public_clock'))
   Image($r('sys.media.wifi_router_fill'))
   ```
2. 将内容区的 `Image($r('app.media.ocean'))` 等替换为占位 UI（如带 `backgroundColor` 的 `Column`/`Text`），聚焦验证页签栏悬浮样式本身。
3. 如确需使用应用媒体资源，请将对应图片文件放入 `entry/src/main/resources/base/media/` 目录后再编译。

**问题5：误将@kit.UIDesignKit声明为ohpm依赖**

```
ERROR: '@kit.UIDesignKit' is not a valid ohpm package
```

**原因**：`@kit.UIDesignKit` 是随 SDK 分发的 HMS 平台 Kit，并非 ohpm 仓库中的三方包，不能写入 `oh-package.json5` 的 `dependencies`。

**解决方法**：无需在 `oh-package.json5` 中声明 `@kit.UIDesignKit` 依赖。只需在 `build-profile.json5` 中确保 `compatibleSdkVersion` 与 `targetSdkVersion` 均 ≥ `6.1.0(23)`（如 `6.1.1(24)`），编译工具链会自动从 SDK 的 `hms/ets` 目录解析 `@kit.UIDesignKit` 及其内部的 `@hms.hds.*` 模块。`module.json5` 的 `deviceTypes` 仅声明 `phone`/`tablet` 即可（避免在 TV 设备运行）。

## 常见问题与解决方法

### Q1：页签栏没有悬浮效果

**原因**：未正确设置barOverlap、barPosition、vertical三个基础属性

**解决方法**：

- 设置`.barOverlap(true)`使TabBar悬浮于TabContent之上
- 设置`.barPosition(BarPosition.End)`使页签栏位于底部
- 设置`.vertical(false)`使布局为横向

### Q2：迷你栏显示异常

**原因**：miniBarBuilder返回的组件内容无效或尺寸配置不当

**解决方法**：

- 检查miniBarBuilder返回的组件是否有效
- 确保迷你栏高度与页签栏高度匹配
- 检查组件布局是否正确（Row/Column等）

### Q3：渐变蒙层颜色不符合预期

**原因**：maskColor配置的颜色值格式不正确

**解决方法**：

- 使用标准颜色格式：'#66F1F3F5'（argb）或'#ffffff'（rgb）
- 确认颜色值包含透明度信息（argb格式）

### Q4：材质效果不生效

**原因**：materialType或materialLevel参数无效

**解决方法**：

- 使用有效的材质类型：`hdsMaterial.MaterialType.IMMERSIVE`
- 使用有效的材质级别：`hdsMaterial.MaterialLevel.ADAPTIVE`
- 确认导入hdsMaterial模块

### Q5：页签栏宽度不自适应

**原因**：barWidth配置参数缺失或配置不当

**解决方法**：

- 配置smallWidth、mediumWidth、largeWidth三个尺寸参数
- 根据设备屏幕尺寸合理配置宽度值
- 确保宽度值在合理范围内（建议：200-600vp）

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "component": "HdsTabs",
  "style": "barFloatingStyle",
  "features": {
    "floatingBar": true,
    "miniBar": true,
    "gradientMask": true,
    "materialEffect": true
  },
  "apiUsed": [
    "HdsTabs",
    "HdsTabsController",
    "barFloatingStyle",
    "barOverlap",
    "barPosition",
    "vertical",
    "BottomTabBarStyle",
    "hdsMaterial.MaterialType.IMMERSIVE",
    "hdsMaterial.MaterialLevel.ADAPTIVE"
  ],
  "version": "6.1.0(23)",
  "deviceSupport": ["phone", "tablet"]
}
```

## 参考文档

- [API开发指南：设置页签栏的悬浮样式](references/ui-design-hds-tabs-bar-floating-guide.md)
- [API参考说明：HdsTabs组件](references/ui-design-hdstabs.md)

## 完整示例代码

- [ArkTS完整示例](assets/hds-tabs-bar-floating-example.ets) - 包含页签栏悬浮样式和迷你栏配置的完整示例
- [配置文件示例](assets/hds-tabs-config.json) - HdsTabs组件参数配置示例

> ⚠️ 资源依赖提示：示例代码中引用的 `sys.media.*` 为系统级资源，运行时由系统提供；若示例中出现 `app.media.*` 引用，需将对应图片放入 `entry/src/main/resources/base/media/` 目录，或按"问题4"替换为 `sys.media.*` / 占位 UI 后再编译。
