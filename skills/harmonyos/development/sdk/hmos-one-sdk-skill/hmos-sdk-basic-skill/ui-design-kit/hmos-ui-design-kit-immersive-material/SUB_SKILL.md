---
name: hmos-ui-design-kit-immersive-material
description: 为HDS组件设置沉浸光感材质效果，支持HDS导航和底部页签的沉浸光感视效配置，提供系统自适应和自定义材质等级选择，适用于提升UI视觉体验和沉浸感场景
---

# 沉浸光感材质效果技能

## 功能描述

本技能提供HarmonyOS HDS组件的沉浸光感材质效果实现能力。从6.1.0(23)版本开始，支持为HDS导航和HDS底部页签设置沉浸光感视效，通过systemMaterialEffect参数配置材质类型和等级，系统会根据设备算力动态调整材质效果，实现性能与显示效果的最佳平衡。

**核心能力**：
- 为HDS导航标题栏按钮设置沉浸光感材质效果
- 为HDS底部页签设置沉浸光感材质效果  
- 提供系统自适应材质效果（ADAPTIVE模式）
- 提供自定义材质效果等级（EXQUISITE、GENTLE、SMOOTH）
- 根据设备性能动态查询支持的材质类型

**适用组件**：
- HdsNavigation组件的标题栏
- HdsTabs组件的底部页签栏

## 使用场景

### 触发词
- "沉浸光感"
- "材质效果"
- "HDS组件材质"
- "设置沉浸光感"
- "自适应材质"
- "HDS导航材质"
- "底部页签材质"
- "systemMaterialEffect"

### 能做
- 为HDS导航和底部页签设置沉浸光感材质效果
- 配置系统自适应材质策略（ADAPTIVE）
- 配置自定义材质等级（EXQUISITE/GENTLE/SMOOTH）
- 查询设备支持的材质类型并动态选择
- 优化UI视觉体验，增强沉浸感
- 根据设备性能自适应调整材质效果

### 绝不做
- 不支持TV设备的沉浸光感效果
- 不支持HDS组件之外的组件材质设置
- 不支持低于6.1.0(23)版本的材质效果
- 不替代基础的HDS组件配置功能
- 不处理与材质效果无关的UI样式设置

### 补充
- 沉浸光感效果依赖设备性能，系统会自适应调整
- 推荐优先使用ADAPTIVE模式获得最佳性能平衡
- 自定义材质等级需要查询设备支持的材质类型
- 如果设备不支持IMMERSIVE材质类型，建议使用SMOOTH效果

## 调用规范和规则

### 输入约束
- API版本：要求HarmonyOS 6.1.0(23)及以上版本
- 设备类型：不支持TV设备
- 组件类型：仅支持HdsNavigation和HdsTabs组件
- 导入模块：必须从@kit.UIDesignKit导入相关模块
- 材质参数：必须包含materialType和materialLevel两个参数

### 执行约束
- 材质类型选择：优先推荐使用ADAPTIVE类型
- 材质等级选择：根据getSystemMaterialTypes()查询结果选择
- 性能优化：在低性能设备上使用SMOOTH等级
- 配置完整性：必须同时设置materialType和materialLevel
- 滚动绑定：建议配合bindToScrollable使用获得最佳效果

### 内容约束
- 禁止使用硬编码的材质参数值
- 禁止跳过材质类型查询直接使用IMMERSIVE类型
- 禁止在TV设备上强制启用沉浸光感效果
- 禁止混用不同版本的导入方式
- 禁止在非HDS组件上使用systemMaterialEffect参数

### 降级约束
- 设备不支持IMMERSIVE：自动降级使用SMOOTH等级
- API版本过低：提示用户升级HarmonyOS版本
- TV设备环境：跳过材质效果设置，使用基础样式
- 性能不足：系统自适应调整为流畅模式

## 调用流程和步骤

### 步骤1：导入必要模块

```typescript
import { 
  HdsNavigation, 
  HdsNavigationTitleMode, 
  HdsTabs, 
  HdsTabsController, 
  HdsNavigationMenuContentOptions, 
  ScrollEffectType, 
  hdsMaterial 
} from '@kit.UIDesignKit';
import { SymbolGlyphModifier } from '@kit.ArkUI';
```

### 步骤2：查询设备支持的材质类型（自定义材质模式）

```typescript
aboutToAppear(): void {
  let materialTypes: Array<hdsMaterial.MaterialType> = hdsMaterial.getSystemMaterialTypes();
  if (materialTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) < 0) {
    this.customMaterialLevel = hdsMaterial.MaterialLevel.SMOOTH;
  }
}
```

### 步骤3：创建HDS导航组件并设置沉浸光感效果

```typescript
HdsNavigation() {
  HdsTabs({ controller: this.controller }) {
    ForEach(MENU_CONFIG, (item: MenuItem) => {
      TabContent() {
        Stack() {
          Scroll(this.scrollerForScroll) {
            Column() {
              Image($r('app.media.scenery01')).width('100%')
            }
          }
          .clipContent(ContentClipMode.SAFE_AREA)
          .height('100%')
        }
      }
      .tabBar(new BottomTabBarStyle({
        normal: item.symbolGlyph, 
        selected: item.symbolGlyph1
      }, item.label))
    })
  }
  .barOverlap(true)
  .vertical(false)
  .barPosition(BarPosition.End)
  .barFloatingStyle({
    barBottomMargin: 28,
    systemMaterialEffect: {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
    }
  })
}
.mode(NavigationMode.Stack)
.titleBar({
  content: {
    title: {
      mainTitle: 'MainTitle',
    },
    menu: this.menus,
  },
  style: {
    scrollEffectOpts: {
      enableScrollEffect: false,
      scrollEffectType: ScrollEffectType.GRADIENT_BLUR,
    },
    systemMaterialEffect: {
      materialType: hdsMaterial.MaterialType.ADAPTIVE,
      materialLevel: hdsMaterial.MaterialLevel.ADAPTIVE
    },
  },
  avoidLayoutSafeArea: false,
  enableComponentSafeArea: false
})
.bindToScrollable([this.scrollerForScroll])
.hideBackButton(false)
.titleMode(HdsNavigationTitleMode.MINI)
.ignoreLayoutSafeArea(
  [LayoutSafeAreaType.SYSTEM], 
  [LayoutSafeAreaEdge.TOP, LayoutSafeAreaEdge.BOTTOM]
)
```

### 步骤4：错误处理

```typescript
try {
  let materialTypes = hdsMaterial.getSystemMaterialTypes();
  if (materialTypes === undefined || materialTypes.length === 0) {
    console.warn('无法获取材质类型，使用默认ADAPTIVE模式');
    this.customMaterialLevel = hdsMaterial.MaterialLevel.ADAPTIVE;
  }
} catch (error) {
  console.error('材质类型查询失败:', error.message);
  this.customMaterialLevel = hdsMaterial.MaterialLevel.SMOOTH;
}
```

### 步骤5：降级处理

```typescript
function selectMaterialLevel(): hdsMaterial.MaterialLevel {
  try {
    let materialTypes = hdsMaterial.getSystemMaterialTypes();
    if (materialTypes.indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0) {
      return hdsMaterial.MaterialLevel.EXQUISITE;
    } else {
      console.warn('设备不支持IMMERSIVE材质，降级使用SMOOTH效果');
      return hdsMaterial.MaterialLevel.SMOOTH;
    }
  } catch (error) {
    console.error('查询材质类型失败，降级使用ADAPTIVE模式');
    return hdsMaterial.MaterialLevel.ADAPTIVE;
  }
}
```

## 材质类型和等级说明

### MaterialType材质类型枚举

| 类型名称 | 说明 | 适用场景 |
|---------|------|---------|
| ADAPTIVE | 系统自适应材质类型，系统根据设备性能自动选择最佳材质效果 | 推荐首选，适用于所有场景 |
| IMMERSIVE | 沉浸式材质类型，支持EXQUISITE和GENTLE等级 | 高性能设备，追求极致视觉效果 |

### MaterialLevel材质等级枚举

| 等级名称 | 说明 | 性能要求 | 适用场景 |
|---------|------|---------|---------|
| ADAPTIVE | 系统自适应等级，由系统根据设备性能决定材质策略 | 无要求 | 推荐首选 |
| EXQUISITE | 精美等级，提供最佳的视觉效果 | 高性能设备 | 高端设备，追求极致视觉体验 |
| GENTLE | 轻柔等级，视觉效果次于EXQUISITE | 中等性能设备 | 中端设备，平衡性能与视觉 |
| SMOOTH | 流畅等级，降低卡顿和发热风险 | 低性能设备 | 低端设备或性能优化场景 |

## 错误码说明

| 错误场景 | 错误说明 | 解决方法 |
|---------|---------|---------|
| API版本不足 | 当前HarmonyOS版本低于6.1.0(23) | 升级系统版本或使用基础样式 |
| 设备不支持 | TV设备不支持沉浸光感效果 | 检测设备类型，TV设备跳过设置 |
| 材质类型查询失败 | getSystemMaterialTypes()返回空数组 | 使用默认ADAPTIVE模式 |
| 参数配置错误 | materialType或materialLevel参数缺失 | 补充完整的材质参数配置 |
| 模块导入错误 | 缺少@kit.UIDesignKit模块导入 | 添加完整的模块导入语句 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.UIDesignKit": "6.1.0(23)及以上",
    "@kit.ArkUI": "默认系统依赖"
  }
}
```

### 环境要求
- HarmonyOS API版本：6.1.0(23)及以上
- DevEco Studio版本：支持HarmonyOS 6.1.0(23)开发
- 设备类型：非TV设备（手机、平板等）

### 常见编译问题

**问题1：模块导入错误**
```
Cannot find module '@kit.UIDesignKit' or its corresponding type declarations.
```
**解决方法**：确保项目配置支持HarmonyOS 6.1.0(23)及以上版本，添加正确的模块导入。

**问题2：类型定义缺失**
```
Property 'systemMaterialEffect' does not exist on type 'HdsTabsFloatingStyle'.
```
**解决方法**：确认API版本不低于6.1.0(23)，该属性在此版本新增。

**问题3：材质类型未定义**
```
Cannot find name 'hdsMaterial'.
```
**解决方法**：添加完整的导入语句，包含hdsMaterial模块。

## 常见问题与解决方法

### Q1：如何选择合适的材质等级？
**原因**：材质等级选择影响视觉效果和性能
**解决方法**：
- 推荐优先使用ADAPTIVE等级，系统自适应最佳效果
- 高端设备可使用EXQUISITE等级获得最佳视觉
- 低端设备或性能敏感场景使用SMOOTH等级

### Q2：设备不支持IMMERSIVE材质怎么办？
**原因**：设备性能不足以支持沉浸式材质
**解决方法**：
- 使用getSystemMaterialTypes()查询支持的材质类型
- 如果不支持IMMERSIVE，降级使用SMOOTH等级
- 建议使用ADAPTIVE模式自动适配

### Q3：TV设备能否使用沉浸光感？
**原因**：TV设备性能和显示特性不同
**解决方法**：
- TV设备不支持沉浸光感效果
- 检测设备类型，TV设备跳过材质设置
- 使用基础样式替代

### Q4：如何获得最佳滚动效果？
**原因**：沉浸光感效果与滚动联动更佳
**解决方法**：
- 配合bindToScrollable绑定滚动组件
- 设置enableScrollEffect为true
- 使用GRADIENT_BLUR模糊类型

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "component": "HdsNavigation/HdsTabs",
  "materialEffect": {
    "materialType": "ADAPTIVE/IMMERSIVE",
    "materialLevel": "ADAPTIVE/EXQUISITE/GENTLE/SMOOTH"
  },
  "deviceSupport": {
    "supportedTypes": ["ADAPTIVE", "IMMERSIVE"],
    "deviceType": "Phone/Tablet",
    "apiVersion": "6.1.0(23)"
  },
  "apiUsed": [
    "HdsNavigation.titleBar",
    "HdsTabs.barFloatingStyle",
    "hdsMaterial.getSystemMaterialTypes",
    "hdsMaterial.MaterialType",
    "hdsMaterial.MaterialLevel"
  ]
}
```

## 参考文档

- [沉浸光感开发指南](references/ui-design-hds-component-material.md)
- [HdsNavigation API参考](references/ui-design-hdsnavigation.md)
- [HdsTabs API参考](references/ui-design-hdstabs.md)

## 完整示例代码

- [系统自适应材质示例](assets/adaptive_material_example.ets)
- [自定义材质示例](assets/custom_material_example.ets)
- [材质查询示例](assets/material_query_example.ets)
