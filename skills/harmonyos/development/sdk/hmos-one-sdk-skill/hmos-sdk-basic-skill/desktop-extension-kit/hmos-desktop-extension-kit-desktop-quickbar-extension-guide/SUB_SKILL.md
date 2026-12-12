---
name: hmos-desktop-extension-kit-desktop-quickbar-extension-guide
description: 应用接入快捷栏菜单和窗口分组管理+支持菜单分组/任务的增删改查+最多3个分组+适用于PC/2in1设备的快捷栏应用场景
---

# 应用接入快捷栏技能

## 功能描述

本技能提供HarmonyOS应用接入快捷栏的完整开发能力，包括：
- **快捷栏菜单分组管理**：添加、更新、删除、查询菜单分组
- **快捷栏菜单任务管理**：添加、更新、删除、查询菜单任务
- **快捷栏窗口分组管理**：添加、删除、查询窗口分组，设置窗口到分组

应用接入快捷栏后，可以在快捷栏的应用图标右键菜单中显示自定义的菜单项，支持最多3个分组，每个分组可以包含多个任务。任务点击后可跳转到应用的指定Ability页面。

**起始版本**：6.0.2(22)

## 使用场景

### 触发词
- "快捷栏菜单" - 创建和管理快捷栏菜单分组和任务
- "快捷栏分组" - 管理快捷栏菜单分组
- "快捷栏任务" - 管理快捷栏菜单任务
- "快捷栏窗口分组" - 管理快捷栏窗口分组
- "应用接入快捷栏" - 完整的快捷栏接入开发
- "Desktop Extension Kit" - Desktop Extension Kit相关功能

### 能做
- 添加快捷栏菜单分组（最多3个分组）
- 添加、更新、删除快捷栏菜单任务
- 查询分组和任务信息
- 管理快捷栏窗口分组
- 设置窗口到指定分组
- 自定义菜单任务图标、描述、参数
- 点击任务跳转到应用Ability页面

### 绝不做
- 不支持超过3个分组的应用场景
- 不支持在手机/平板设备上使用（仅PC/2in1设备）
- 不支持直接修改系统快捷栏图标
- 不支持跨应用的快捷栏管理

### 补充
- 仅在PC/2in1设备上生效，需要在module.json5中配置Ability
- 建议使用512vp * 512vp大小的任务图标
- 分组删除时会一并删除该分组下的所有任务
- API版本要求：6.0.2(22)及以上

## 调用规范和规则

### 输入约束
- 分组名称字符串长度：1~512字符，内容不为空
- 任务名称字符串长度：1~512字符，内容不为空
- Ability名称字符串长度：1~512字符，内容不为空
- 模块名称字符串长度：1~512字符，内容不为空（可选）
- 任务描述字符串长度：无限制（可选）
- 自定义参数数组大小：≤64个（可选）
- 分组数量：最多3个分组

### 执行约束
- 最大分组数量：3个
- API调用频次：无限制
- 任务图标建议尺寸：512vp * 512vp
- 支持的图片格式：JPEG、PNG、GIF、WebP、BMP、SVG、ICO、DNG

### 内容约束
- 禁止使用空字符串作为分组名称或任务名称
- 禁止创建超过3个分组
- 禁止使用重复的分组名称
- 禁止添加任务到不存在的分组
- 禁止更新/删除不存在的分组或任务

### 降级约束
- 分组数量达到上限：提示用户删除现有分组或使用其他分组
- 分组不存在：提示用户先创建分组
- 任务不存在：提示用户检查taskId是否正确
- 图片资源加载失败：使用默认应用图标作为任务图标
- Ability不存在：提示用户检查Ability配置

## 调用流程和步骤

### 步骤1：导入模块和准备资源

**导入必要模块**：
```typescript
import { quickBarManager } from '@kit.DeskTopExtensionKit';
import { UIExtensionContentSession, Want, UIAbility } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
```

**准备资源文件**：
- 在`entry/src/main/resources/rawfile/`目录下预置任务图标文件（如testImage.png）
- 建议图标尺寸：512vp * 512vp
- 支持格式：PNG、JPEG等

### 步骤2：配置Ability

**创建TestAbility**：
```typescript
let TAG = 'TestAbility';
export default class TestAbility extends UIAbility {
  onCreate() {
    console.info(TAG, `onCreate`);
  }
  
  onSessionCreate(want: Want, session: UIExtensionContentSession) {
    console.info(TAG, `onSessionCreate, want: ${want.abilityName}`);
    // pages/TestIndex为点击菜单任务拉起的页面
    session.loadContent('pages/TestIndex');
  }
  
  onForeground() {
    console.info(TAG, `onForeground`);
  }
  
  onBackground() {
    console.info(TAG, `onBackground`);
  }
  
  onSessionDestroy(session: UIExtensionContentSession) {
    console.info(TAG, `onSessionDestroy`);
  }
  
  onDestroy() {
    console.info(TAG, `onDestroy`);
  }
}
```

**在module.json5中配置Ability**：
```typescript
{
  "name": "TestAbility",
  "srcEntry": "./ets/entryability/TestAbility.ets",
  "description": "$string:EntryAbility_desc",
  "icon": "$media:layered_image",
  "label": "$string:EntryAbility_label",
  "startWindowIcon": "$media:startIcon",
  "startWindowBackground": "$color:start_window_background",
  "exported": true,
  "skills": [
    {
      "entities": [
        "entity.system.home"
      ],
      "actions": [
        "action.system.home"
      ]
    }
  ],
}
```

### 步骤3：添加快捷栏菜单分组

**前置校验**：
1. 检查当前分组数量是否已达上限（3个）
2. 检查分组名称是否重复
3. 获取Context上下文

**示例代码**：
```typescript
let context: Context | undefined = this.getUIContext().getHostContext();
if (context === undefined) {
  console.error('Context is undefined');
  return;
}

try {
  // 先查询现有分组，检查是否已达上限
  const existingCategories = await quickBarManager.getCustomCategories(context);
  if (existingCategories.length >= 3) {
    console.error('已达到最大分组数量(3个)，请先删除现有分组');
    return;
  }
  
  // 检查分组名称是否重复
  const categoryName = '最近任务';
  const isDuplicate = existingCategories.some(cat => cat.categoryName === categoryName);
  if (isDuplicate) {
    console.error('分组名称已存在，请使用不同的名称');
    return;
  }
  
  // 添加分组
  const res = await quickBarManager.addCustomCategory(context, categoryName);
  console.info(`添加分组成功: ${JSON.stringify(res)}`);
} catch (error) {
  console.error(`添加分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤4：添加快捷栏菜单任务

**参数准备**：
```typescript
// 获取resourceManager资源管理器
const resourceMgr: resourceManager.ResourceManager = context.resourceManager;
// 创建任务的pixelMap，需在资源rawfile文件夹中预置testImage.png图片
const fileData = resourceMgr.getRawFileContentSync('testImage.png');
const imageSource = image.createImageSource(fileData.buffer);
const imagePixelMap = await imageSource.createPixelMap();

// 构建parameters信息
let parameters: quickBarManager.ParameterItem = {
  key: 'testKey',
  value: 'testValue'
}

// 构建task任务信息
const task: quickBarManager.QuickTaskInfo = {
  taskName: '测试任务名称',
  abilityName: 'TestAbility',
  moduleName: 'entry', // 可选
  taskIcon: imagePixelMap, // 可选
  taskDetail: '任务的描述', // 可选
  parameters: [parameters] // 可选
}
```

**调用API添加任务**：
```typescript
try {
  // 获取所有的分组信息，将任务添加到想要的分组中
  const categoryList = await quickBarManager.getCustomCategories(context);
  if (categoryList.length === 0) {
    console.error('没有可用的分组，请先创建分组');
    return;
  }
  
  // 选择添加任务到第一个分组中
  const res = await quickBarManager.addQuickTask(context, categoryList[0].categoryId, task);
  console.info(`添加任务成功: ${JSON.stringify(res)}`);
} catch (error) {
  console.error(`添加任务失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤5：查询分组和任务

**查询所有分组**：
```typescript
let context: Context | undefined = this.getUIContext().getHostContext();
if (context === undefined) {
  console.error('Context is undefined');
  return;
}

try {
  const res = await quickBarManager.getCustomCategories(context);
  console.info(`所有分组信息: ${JSON.stringify(res)}`);
} catch (error) {
  console.error(`查询分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**查询分组下的所有任务**：
```typescript
try {
  // 获取所有的分组信息
  const category = await quickBarManager.getCustomCategories(context);
  if (category.length === 0) {
    console.error('没有可用的分组');
    return;
  }
  
  // 获取第一个分组下的所有任务
  const res = await quickBarManager.getTasksFromCategory(context, category[0].categoryId);
  console.info(`分组下的所有任务: ${JSON.stringify(res)}`);
} catch (error) {
  console.error(`查询任务失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤6：更新分组和任务

**更新分组名称**：
```typescript
const category: quickBarManager.CustomCategory = {
  categoryId: 1,
  categoryName: '新分组名称'
}

try {
  await quickBarManager.updateCustomCategory(context, category);
  console.info('更新分组成功');
} catch (error) {
  console.error(`更新分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**更新任务信息**：
```typescript
// 获取resourceManager资源管理器
const resourceMgr: resourceManager.ResourceManager = context.resourceManager;
// 创建新的任务图标
const fileData = resourceMgr.getRawFileContentSync('testUpdateImage.png');
const imageSource = image.createImageSource(fileData.buffer);
const imagePixelMap = await imageSource.createPixelMap();

// 构建新的parameters
let parameters: quickBarManager.ParameterItem = {
  key: 'testKey',
  value: 'testValue'
}

// 构建新的taskInfo
const taskInfo: quickBarManager.QuickTaskInfo = {
  taskName: '更新后的任务名称',
  abilityName: 'TestAbility',
  moduleName: 'entry',
  taskIcon: imagePixelMap,
  taskDetail: '更新后的任务描述',
  parameters: [parameters]
}

// 构建QuickTask对象
const task: quickBarManager.QuickTask = {
  taskId: 1,
  categoryId: 1,
  taskInfo: taskInfo
}

try {
  await quickBarManager.updateQuickTask(context, task);
  console.info('更新任务成功');
} catch (error) {
  console.error(`更新任务失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤7：删除分组和任务

**删除任务**：
```typescript
try {
  await quickBarManager.deleteQuickTask(context, 1);
  console.info('删除任务成功');
} catch (error) {
  console.error(`删除任务失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**删除分组（会删除该分组下的所有任务）**：
```typescript
try {
  await quickBarManager.deleteCustomCategory(context, 1);
  console.info('删除分组成功');
} catch (error) {
  console.error(`删除分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤8：管理快捷栏窗口分组

**添加窗口分组**：
```typescript
// 获取资源管理器
const context: Context | undefined = this.getUIContext().getHostContext();
if (!context) {
  console.error('Context is undefined');
  return;
}

const resourceMgr: resourceManager.ResourceManager = context.resourceManager;
// 从rawfile目录中获取分组图标
const whiteFileData = resourceMgr.getRawFileContentSync('icon.png');
const whiteImageSource = image.createImageSource(whiteFileData.buffer);
const imagePixelMap = await whiteImageSource.createPixelMap();

try {
  // 增加分组
  await quickBarManager.addQuickBarGroup(context, {
    groupKey: 'group_one', // 分组名
    groupIcon: imagePixelMap // 分组图标
  });
  console.info('添加窗口分组成功');
} catch (error) {
  console.error(`添加窗口分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**查询所有窗口分组**：
```typescript
try {
  const groups = await quickBarManager.getQuickBarGroups(context);
  console.info(`所有窗口分组: ${JSON.stringify(groups)}`);
} catch (error) {
  console.error(`查询窗口分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**设置窗口到分组**：
```typescript
try {
  // 将id为80的窗口，增加到分组名为 group_one 的分组
  await quickBarManager.setWindowToGroup(context, '80', 'group_one');
  console.info('设置窗口到分组成功');
} catch (error) {
  console.error(`设置窗口失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

**删除窗口分组**：
```typescript
try {
  // 删除分组名为group_one的分组
  await quickBarManager.deleteQuickBarGroup(context, 'group_one');
  console.info('删除窗口分组成功');
} catch (error) {
  console.error(`删除窗口分组失败. 错误码: ${error.code}, 错误信息: ${error.message}`);
}
```

### 步骤9：错误处理

**完整错误处理示例**：
```typescript
try {
  const res = await quickBarManager.addCustomCategory(context, '最近任务');
  console.info(`操作成功: ${JSON.stringify(res)}`);
} catch (error) {
  switch (error.code) {
    case 1020210001:
      console.error('已达到最大分组数量(3个)');
      // 降级方案：提示用户删除现有分组
      break;
    case 1020210002:
      console.error('分组名称已存在');
      // 降级方案：提示用户使用不同的名称
      break;
    case 1020210003:
      console.error('分组不存在');
      // 降级方案：先创建分组
      break;
    case 1020210004:
      console.error('任务不存在');
      // 降级方案：检查taskId是否正确
      break;
    case 1020210008:
      console.error('字符串长度超出限制');
      // 降级方案：缩短字符串长度
      break;
    case 1020210009:
      console.error('参数无效');
      // 降级方案：检查参数格式
      break;
    default:
      console.error(`未知错误: ${error.message}`);
      // 通用降级方案：记录日志并提示用户
  }
}
```

### 步骤10：降级处理

**分组数量达到上限的降级方案**：
```typescript
async function safeAddCategory(context: Context, categoryName: string): Promise<void> {
  try {
    const existingCategories = await quickBarManager.getCustomCategories(context);
    if (existingCategories.length >= 3) {
      console.warn('已达到最大分组数量，将更新现有分组');
      // 降级方案：更新现有分组的名称
      const oldestCategory = existingCategories[0];
      await quickBarManager.updateCustomCategory(context, {
        categoryId: oldestCategory.categoryId,
        categoryName: categoryName
      });
      return;
    }
    
    await quickBarManager.addCustomCategory(context, categoryName);
  } catch (error) {
    console.error(`添加分组失败: ${error.message}`);
  }
}
```

**任务图标加载失败的降级方案**：
```typescript
async function createTaskIcon(context: Context, iconName: string): Promise<image.PixelMap | undefined> {
  try {
    const resourceMgr = context.resourceManager;
    const fileData = resourceMgr.getRawFileContentSync(iconName);
    const imageSource = image.createImageSource(fileData.buffer);
    return await imageSource.createPixelMap();
  } catch (error) {
    console.warn('任务图标加载失败，将使用默认图标');
    // 降级方案：返回undefined，系统将使用应用图标
    return undefined;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1020210001 | Maximum number of categories reached | 已达到最大分组数量(3个)，删除现有分组后再添加 |
| 1020210002 | Duplicate category name | 分组名称已存在，使用不同的分组名称 |
| 1020210003 | Category not found | 分组不存在，先创建分组或检查categoryId |
| 1020210004 | Quick task not found | 任务不存在，检查taskId是否正确 |
| 1020210008 | The string length exceeds the threshold | 字符串长度超出限制(1~512)，缩短字符串长度 |
| 1020210009 | Invalid parameter | 参数无效，检查参数格式和内容 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DeskTopExtensionKit": "6.0.2(22)+",
    "@kit.AbilityKit": "6.0.2(22)+",
    "@kit.ImageKit": "6.0.2(22)+",
    "@kit.LocalizationKit": "6.0.2(22)+"
  }
}
```

### 环境要求
- HarmonyOS API版本：6.0.2(22)及以上
- 设备类型：PC/2in1设备（仅在这些设备上生效）
- DevEco Studio版本：推荐使用最新版本

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.DeskTopExtensionKit' or its corresponding type declarations.
```
**解决方法**：检查项目API版本是否≥6.0.2(22)，在build-profile.json5中配置正确的compileSdkVersion

**问题2：Context获取失败**
```
TypeError: Cannot read property 'getHostContext' of undefined
```
**解决方法**：确保在UI组件中通过`this.getUIContext().getHostContext()`获取Context，不要在非UI组件中调用

**问题3：Ability配置错误**
```
Ability 'TestAbility' not found in module.json5
```
**解决方法**：检查module.json5中是否正确配置了Ability的name、srcEntry等字段

**问题4：图片资源加载失败**
```
Error: getRawFileContentSync failed: File not found
```
**解决方法**：确保图片文件已放置在`entry/src/main/resources/rawfile/`目录下

## 常见问题与解决方法

### Q1：如何获取Context上下文？
**原因**：Context是调用API的必需参数
**解决方法**：
- 在UI组件中使用`this.getUIContext().getHostContext()`
- 在Ability中使用`this.context`
- 确保在正确的生命周期方法中获取

### Q2：分组最多可以添加几个？
**原因**：系统限制分组数量
**解决方法**：
- 最多可添加3个分组
- 如果需要更多分组，考虑合并功能相似的分组
- 删除不常用的分组后再添加新分组

### Q3：任务图标无法显示？
**原因**：图片资源路径错误或格式不支持
**解决方法**：
- 检查图片是否在`resources/rawfile/`目录下
- 确保图片格式为支持的格式（PNG、JPEG等）
- 建议使用512vp * 512vp尺寸的图片
- 如果不传taskIcon，系统会使用应用图标作为默认图标

### Q4：点击任务后无法跳转？
**原因**：Ability配置错误或不存在
**解决方法**：
- 检查module.json5中是否配置了对应的Ability
- 确保abilityName和moduleName与配置一致
- 检查Ability的srcEntry路径是否正确
- 确保Ability的exported属性为true

### Q5：如何传递自定义参数？
**原因**：需要在任务中传递自定义数据
**解决方法**：
- 使用parameters字段传递键值对数组
- 在目标Ability的onSessionCreate方法中通过want.parameters获取参数
- 每个参数项包含key和value两个字符串字段

### Q6：API在手机/平板上无法使用？
**原因**：Desktop Extension Kit仅支持PC/2in1设备
**解决方法**：
- 确认设备类型为PC或2in1设备
- 在手机/平板设备上，快捷栏API不会生效
- 可以通过设备信息判断是否支持快捷栏功能

### Q7：删除分组后任务会消失吗？
**原因**：分组和任务的关联关系
**解决方法**：
- 删除分组会一并删除该分组下的所有任务
- 如需保留任务，先将任务移动到其他分组
- 删除前可以查询分组下的任务列表并备份信息

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "应用接入快捷栏",
  "categories": {
    "total": 3,
    "created": 1,
    "updated": 0,
    "deleted": 0
  },
  "tasks": {
    "total": 5,
    "created": 1,
    "updated": 0,
    "deleted": 0
  },
  "groups": {
    "total": 2,
    "created": 1,
    "deleted": 0
  },
  "apiUsed": [
    "quickBarManager.addCustomCategory",
    "quickBarManager.addQuickTask",
    "quickBarManager.getCustomCategories",
    "quickBarManager.getTasksFromCategory",
    "quickBarManager.updateCustomCategory",
    "quickBarManager.updateQuickTask",
    "quickBarManager.deleteQuickTask",
    "quickBarManager.deleteCustomCategory",
    "quickBarManager.addQuickBarGroup",
    "quickBarManager.getQuickBarGroups",
    "quickBarManager.setWindowToGroup",
    "quickBarManager.deleteQuickBarGroup"
  ]
}
```

## 参考文档

- [应用接入快捷栏开发指南](references/desktop-quickbar-extension-guide.md)
- [快捷栏管理API参考](references/desktop-quickbar-extension-manager.md)

## 完整示例代码

- [ArkTS完整示例](assets/example_quickbar.ets)
- [Ability配置示例](assets/example_ability.ets)
- [module.json5配置示例](assets/module.json5)
