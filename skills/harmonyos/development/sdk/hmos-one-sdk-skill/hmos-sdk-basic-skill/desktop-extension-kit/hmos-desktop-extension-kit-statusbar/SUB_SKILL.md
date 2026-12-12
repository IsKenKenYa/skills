---
name: hmos-desktop-extension-kit-statusbar
description: 接入状态栏显示应用图标，支持左键弹窗和右键菜单，最大支持20个一级菜单项，适用于PC/2in1设备桌面应用快捷操作场景
---

# 应用接入状态栏技能

## 功能描述

本技能提供HarmonyOS应用接入状态栏的完整实现方案，包括添加图标、配置左键弹窗、自定义右键菜单、监听点击事件、更新状态等功能。状态栏图标可以显示应用自定义图标，左键显示自定义弹窗，右键显示菜单，应用退出时图标自动消失。

**核心能力**：
- 添加/移除状态栏图标
- 配置左键业务弹窗（自定义UIAbility）
- 配置右键菜单（支持一级和二级菜单项）
- 监听图标点击事件（左键/右键菜单）
- 更新图标、弹窗高度、菜单内容
- 支持hover提示信息（6.0.2+版本）
- 支持更新单个菜单项（6.1.1+版本）

**适用设备**：仅PC/2in1设备

**API版本要求**：
- 基础功能：5.0.0(12)+
- 点击事件监听：5.0.2(14)+
- Hover提示：6.0.2(22)+
- 菜单项独立更新：6.1.1(24)+

## 使用场景

### 触发词
- "接入状态栏"
- "状态栏图标"
- "添加状态栏图标"
- "状态栏右键菜单"
- "桌面状态栏"
- "系统托盘图标"

### 能做
- 添加应用图标到状态栏，显示自定义图标（深色/浅色双图标）
- 配置左键点击弹窗，加载自定义UIAbility页面
- 配置右键菜单，支持一级菜单项和二级子菜单项（最多20个一级菜单项）
- 监听状态栏图标点击事件，自定义左键点击业务
- 监听右键菜单点击事件，自定义菜单项点击业务
- 更新状态栏图标（深色/浅色图标切换）
- 更新左键弹窗高度
- 更新右键菜单内容
- 更新hover提示信息
- 更新单个一级菜单项或二级菜单项内容
- 移除状态栏图标

### 绝不做
- 不支持移动设备（手机、平板）
- 不支持添加多个状态栏图标（同一应用只能添加一个）
- 不支持在后台移除状态栏图标（必须在前台窗口）
- 不支持超过20个一级菜单项或单个一级菜单项超过20个二级菜单项
- 不支持自定义"退出"菜单项（系统自动生成，不可自定义）
- 不支持跨应用操作状态栏图标

### 补充
- API调用频率限制：同一API调用间隔不得小于20ms
- 图标尺寸建议：24vp * 24vp（支持JPEG、PNG、GIF、WebP、BMP、SVG、ICO、DNG等格式）
- hoverTips字符串长度：1-128字符
- menuCode需保证唯一性，用于区分不同菜单项
- context仅支持UIAbilityContext、ServiceExtensionContext、FormExtensionContext

## 调用规范和规则

### 输入约束
- 图标文件：必须在rawfile目录预置，文件大小无严格限制
- 图标格式：JPEG、PNG、GIF、WebP、BMP、SVG、ICO、DNG
- 图标尺寸：建议24vp * 24vp
- 一级菜单项数量：最多20个
- 单个一级菜单项的二级菜单项：最多20个
- hoverTips字符串长度：1-128字符
- 弹窗高度：大于0（单位：vp）
- menuCode：需保证唯一性

### 执行约束
- API调用间隔：不得小于20ms（addToStatusBar、removeFromStatusBar、updateStatusBarIcon、updateQuickOperationHeight、updateStatusBarMenu）
- 最大耗时：无限制（取决于图片加载和UIAbility启动）
- 最大迭代次数：单次执行，无迭代
- 设备限制：仅PC/2in1设备

### 内容约束
- 禁止生成：虚假的API、推测的参数、错误的错误码
- 禁止使用高危函数：eval、exec、os.system等
- 禁止操作：在后台移除图标、添加多个图标、超过菜单项限制

### 降级约束
- 图片加载失败：提示用户检查rawfile目录是否预置图标文件
- 图标尺寸超限：提示用户更换图标，建议24vp * 24vp
- 菜单项超限：提示用户减少菜单项数量（一级菜单项最多20个）
- API调用频繁：提示用户增加调用间隔（至少20ms）
- 无前台窗口：提示用户在前台窗口调用removeFromStatusBar
- 字符串长度超限：提示用户调整字符串长度（1-128字符）

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查设备类型（仅PC/2in1设备支持）
2. 检查API版本（基础功能5.0.0(12)+，点击事件5.0.2(14)+，hover提示6.0.2(22)+，菜单项更新6.1.1(24)+）
3. 检查context类型（仅支持UIAbilityContext、ServiceExtensionContext、FormExtensionContext）
4. 检查图标文件是否预置在rawfile目录（testWhite.png、testBlack.png）
5. 检查StatusBarViewExtensionAbility是否配置

**参数准备**：
```typescript
// 导入必要模块
import { statusBarManager, StatusBarViewExtensionAbility } from '@kit.DeskTopExtensionKit';
import { UIExtensionContentSession, Want } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
import { emitter } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

// Context准备
let context: common.Context | undefined = this.getUIContext().getHostContext();
if (!context) {
  console.error('getHostContext failed');
  return;
}

// ResourceManager准备
const resourceMgr: resourceManager.ResourceManager = context.resourceManager;
```

### 步骤2：创建StatusBarViewExtensionAbility

**创建MyStatusBarViewAbility.ets**（如entry/src/main/ets/statusbarviewextensionability/MyStatusBarViewAbility.ets）：
```typescript
let TAG = 'MyStatusBarViewExtAbility';

export default class MyStatusBarViewAbility extends StatusBarViewExtensionAbility {
  onCreate() {
    console.info(TAG, `onCreate`);
  }

  onSessionCreate(want: Want, session: UIExtensionContentSession) {
    console.info(TAG, `onSessionCreate, want: ${want.abilityName}`);
    // pages/StatusBarPage为状态栏图标左键业务弹窗显示的页面
    session.loadContent('pages/StatusBarPage');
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

**配置module.json5**（extensionAbilities配置）：
```json
{
  "extensionAbilities": [
    {
      "name": "MyStatusBarViewAbility",
      "icon": "$media:startIcon",
      "description": "statusBar",
      "type": "statusBarView",
      "exported": true,
      "srcEntry": "./ets/statusbarviewextensionability/MyStatusBarViewAbility.ets"
    }
  ]
}
```

### 步骤3：准备图标资源

**在rawfile目录预置图标**（如entry/src/main/resources/rawfile/）：
- testWhite.png：深色壁纸下展示的图标（纯白色，24vp * 24vp）
- testBlack.png：浅色壁纸下展示的图标（纯黑色，24vp * 24vp）

**加载图标资源**：
```typescript
// 创建white pixelMap
const whiteFileData = resourceMgr.getRawFileContentSync('testWhite.png');
const whiteBuffer = whiteFileData.buffer;
const whiteImageSource = image.createImageSource(whiteBuffer);
let whitePixelMap = await whiteImageSource.createPixelMap();

// 创建black pixelMap
const blackFileData = resourceMgr.getRawFileContentSync('testBlack.png');
const blackBuffer = blackFileData.buffer;
const blackImageSource = image.createImageSource(blackBuffer);
let blackPixelMap = await blackImageSource.createPixelMap();

// 构建图标信息
let icon: statusBarManager.StatusBarIcon = {
  white: whitePixelMap,
  black: blackPixelMap
};
```

### 步骤4：配置左键弹窗信息

```typescript
// 构建左键业务弹窗信息
let operation: statusBarManager.QuickOperation = {
  abilityName: "MyStatusBarViewAbility", // module.json5中配置的StatusBarViewExtensionAbility名称
  title: "测试Demo",
  height: 300,
  moduleName: 'entry' // 可缺省，默认为''
};
```

**说明**：
- abilityName为空字符串时，支持通过监听statusBarIconClick事件处理点击业务
- height必须大于0，单位：vp
- moduleName可缺省，默认为空字符串

### 步骤5：配置右键菜单（可选）

```typescript
// 构建二级菜单项
let subMenus: Array<statusBarManager.StatusBarSubMenuItem> = [];
let subMenuItemAction: statusBarManager.StatusBarMenuAction = {
  abilityName: "EntryAbility"
};
let subMenu: statusBarManager.StatusBarSubMenuItem = {
  subTitle: "子菜单项",
  menuAction: subMenuItemAction
};
subMenus.push(subMenu);

// 构建一级菜单项
let statusBarMenuItems: Array<statusBarManager.StatusBarMenuItem> = [];
let menuItem: statusBarManager.StatusBarMenuItem = {
  title: "一级菜单项",
  subMenu: subMenus // 一级menuAction和subMenu两项不可都缺省
};
statusBarMenuItems.push(menuItem);

// 构建菜单分组
let statusBarGroupMenus: Array<statusBarManager.StatusBarGroupMenu> = [];
statusBarGroupMenus.push(statusBarMenuItems);
```

**说明**：
- 一级菜单项的menuAction和subMenu两项不可同时缺省
- 所有分组下一级菜单项的总和不可超过20个
- 单个一级菜单项最多支持20个二级菜单项
- 系统自动生成"退出"菜单项，不可自定义

### 步骤6：添加图标到状态栏

```typescript
// 构建添加到状态栏的图标详细信息
let item: statusBarManager.StatusBarItem = {
  icons: icon,
  quickOperation: operation,
  statusBarGroupMenu: statusBarGroupMenus // 可选参数
};

try {
  statusBarManager.addToStatusBar(context, item);
} catch (error) {
  console.error(`addToStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
}
```

**说明**：
- 同一应用仅支持添加一个图标，重复添加无效
- statusBarGroupMenu为可选参数

### 步骤7：监听点击事件（可选）

**监听左键点击事件**（当quickOperation未指定abilityName时）：
```typescript
private onStatusBarIconClick = (eventData: emitter.EventData) => {
  let data = eventData.data;
  if (data) {
    switch (data['iconClickType']) {
      case 'leftClick':
        // 自定义左键点击业务
        break;
      default:
        break;
    }
  }
};

// 监听状态栏图标点击事件
statusBarManager.on('statusBarIconClick', this.onStatusBarIconClick);

// 注销状态栏图标点击事件
statusBarManager.off('statusBarIconClick', this.onStatusBarIconClick);
```

**监听右键菜单点击事件**（当menuAction指定notifyOnly和menuCode时）：
```typescript
private onRightMenuClick = (eventData: emitter.EventData) => {
  let data = eventData.data;
  if (data) {
    let menuCode = data['menuCode'] as string;
    // 处理点击菜单项业务
  }
};

// 监听状态栏图标右键菜单点击事件
statusBarManager.on('rightMenuClick', this.onRightMenuClick);

// 注销状态栏图标右键菜单点击事件
statusBarManager.off('rightMenuClick', this.onRightMenuClick);
```

**说明**：
- statusBarIconClick：当quickOperation未指定abilityName时生效
- rightMenuClick：当menuAction指定notifyOnly=true和menuCode时生效

### 步骤8：更新状态栏内容（可选）

**更新右键菜单**：
```typescript
try {
  statusBarManager.updateStatusBarMenu(context, statusBarGroupMenus);
} catch (error) {
  console.error(`updateStatusBarMenu failed. error code: ${error.code}, error message: ${error.message}`);
}
```

**更新弹窗高度**：
```typescript
let height = 200;
statusBarManager.updateQuickOperationHeight(context, height);
```

**更新图标**：
```typescript
let icons: statusBarManager.StatusBarIcon = {
  white: whitePixelMap,
  black: blackPixelMap
};
statusBarManager.updateStatusBarIcon(context, icons);
```

**更新hover提示**（6.0.2+版本）：
```typescript
let hoverTips: string = 'hoverTips';
try {
  await statusBarManager.updateStatusBarHoverTips(context, hoverTips);
} catch (err) {
  console.error(`updateStatusBarHoverTips ${err.message} ${err.code}`);
}
```

**更新单个一级菜单项**（6.1.1+版本）：
```typescript
let menuItemOptions: statusBarManager.StatusBarMenuItemOptions = {
  icon: {
    white: whitePixelMap,
    black: blackPixelMap
  },
  selected: true
};
let menuItemTmp: statusBarManager.StatusBarMenuItem = {
  title: 'menuItem after',
  menuCode: '0', // 当前的menuCode需要已经存在于已有的一级菜单中
  menuAction: {
    abilityName: "EntryAbility"
  },
  options: menuItemOptions
};
try {
  await statusBarManager.updateStatusBarMenuItem(context, menuItemTmp);
} catch (e) {
  console.error(`updateStatusBarMenuItem failed. error code: ${e?.code}, error message: ${e?.message}`);
}
```

**更新单个二级菜单项**（6.1.1+版本）：
```typescript
let subMenuItemTmp: statusBarManager.StatusBarSubMenuItem = {
  subTitle: 'menuItem',
  menuCode: '00', // 当前的menuCode需要存在于已有的二级菜单项中
  menuAction: {
    abilityName: "EntryAbility"
  },
  options: {
    icon: {
      white: whitePixelMap,
      black: blackPixelMap
    },
    selected: true
  }
};
try {
  await statusBarManager.updateStatusBarSubMenuItem(context, subMenuItemTmp);
} catch (e) {
  console.error(`updateStatusBarSubMenuItem failed. error code: ${e?.code}, error message: ${e?.message}`);
}
```

### 步骤9：移除状态栏图标

```typescript
try {
  statusBarManager.removeFromStatusBar(context);
} catch (error) {
  console.error(`removeFromStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
}
```

**说明**：
- 必须在前台窗口调用，应用退后台后调用会报错1010710004
- 应用退出时，状态栏图标会随着应用进程的销毁而自动消失

### 步骤10：错误处理

```typescript
try {
  statusBarManager.addToStatusBar(context, item);
} catch (error) {
  switch (error.code) {
    case 401:
      console.error('参数校验失败');
      break;
    case 1010710001:
      console.error('图片尺寸不符合要求，请更换图标文件');
      break;
    case 1010710002:
      console.error('菜单项数量超出限制，一级菜单项最多20个');
      break;
    case 1010710003:
      console.error('API调用频繁，请增加调用间隔（至少20ms）');
      break;
    case 1010710005:
      console.error('字符串长度超出阈值，hoverTips长度应为1-128字符');
      break;
    case 1010720001:
      console.error('一级菜单项数据不满足要求，menuAction和subMenu不可同时缺省');
      break;
    default:
      console.error(`未知错误: ${error.message}`);
  }
}
```

### 步骤11：降级处理

```typescript
// 图片加载失败降级
async function loadIconWithFallback(resourceMgr: resourceManager.ResourceManager, fileName: string): Promise<image.PixelMap | null> {
  try {
    const fileData = resourceMgr.getRawFileContentSync(fileName);
    const buffer = fileData.buffer;
    const imageSource = image.createImageSource(buffer);
    return await imageSource.createPixelMap();
  } catch (error) {
    console.error(`加载图标失败: ${fileName}, 请检查rawfile目录是否预置该文件`);
    return null;
  }
}

// 使用降级方案
let whitePixelMap = await loadIconWithFallback(resourceMgr, 'testWhite.png');
let blackPixelMap = await loadIconWithFallback(resourceMgr, 'testBlack.png');

if (!whitePixelMap || !blackPixelMap) {
  // 使用默认图标或提示用户
  console.warn('图标加载失败，使用默认配置');
  return;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数校验失败 | 检查参数类型和取值范围 |
| 1010710001 | 图片尺寸不符合要求 | 更换图标文件，建议使用24vp * 24vp尺寸的图片 |
| 1010710002 | 菜单项数量超出限制 | 减少一级菜单项数量（最多20个）或二级菜单项数量（单一级菜单项最多20个二级菜单项） |
| 1010710003 | API调用频繁 | 增加API调用间隔，至少20ms |
| 1010710004 | 无前台窗口不允许移除图标 | 在前台窗口调用removeFromStatusBar，不要在应用退后台后调用 |
| 1010710005 | 字符串长度超出阈值 | 检查hoverTips字符串长度，应在1-128字符范围内 |
| 1010720001 | 一级菜单项数据不满足要求 | 一级菜单项的menuAction和subMenu不可同时缺省 |

**详细错误码说明**：
- [ArkTS API错误码](references/statusbar-extension-error-code.md)

## 编译和修复问题

### 依赖声明

**module.json5配置**：
```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": ["default", "pc", "2in1"],
    "extensionAbilities": [
      {
        "name": "MyStatusBarViewAbility",
        "icon": "$media:startIcon",
        "description": "statusBar",
        "type": "statusBarView",
        "exported": true,
        "srcEntry": "./ets/statusbarviewextensionability/MyStatusBarViewAbility.ets"
      }
    ]
  }
}
```

**import依赖**：
```typescript
import { statusBarManager, StatusBarViewExtensionAbility } from '@kit.DeskTopExtensionKit';
import { UIExtensionContentSession, Want, common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
import { emitter } from '@kit.BasicServicesKit';
```

### 环境要求
- HarmonyOS API版本：5.0.0(12)+
- 设备类型：PC/2in1（desktop-extension-kit仅PC/2in1设备生效）
- DevEco Studio：3.1+

### 常见编译问题

**问题1：StatusBarViewExtensionAbility未找到**
```
Error: Cannot find name 'StatusBarViewExtensionAbility'
```
**解决方法**：
- 检查是否导入`@kit.DeskTopExtensionKit`
- 检查module.json5是否配置extensionAbilities

**问题2：addToStatusBar参数类型错误**
```
Error: Argument of type 'XXX' is not assignable to parameter of type 'StatusBarItem'
```
**解决方法**：
- 检查StatusBarItem参数结构是否完整（icons、quickOperation必填）
- 检查StatusBarIcon是否包含white和black两个PixelMap

**问题3：图标加载失败**
```
Error: getRawFileContentSync failed: file not found
```
**解决方法**：
- 检查图标文件是否预置在entry/src/main/resources/rawfile/目录
- 检查文件名是否正确（testWhite.png、testBlack.png）

**问题4：设备类型不支持**
```
Error: API is not supported on this device type
```
**解决方法**：
- 检查module.json5的deviceTypes是否包含"pc"或"2in1"
- Desktop Extension Kit仅在PC/2in1设备上生效

## 常见问题与解决方法

### Q1：状态栏图标不显示
**原因**：
- 设备类型不支持（手机、平板）
- 图标文件未预置在rawfile目录
- StatusBarViewExtensionAbility未配置
- addToStatusBar调用失败

**解决方法**：
- 检查设备类型是否为PC/2in1
- 检查rawfile目录是否预置图标文件（testWhite.png、testBlack.png）
- 检查module.json5是否配置extensionAbilities（type: "statusBarView"）
- 检查addToStatusBar调用是否成功，捕获错误码

### Q2：左键点击图标无弹窗
**原因**：
- quickOperation未配置abilityName
- StatusBarViewExtensionAbility未正确配置
- UIAbility页面路径错误

**解决方法**：
- 检查quickOperation是否配置abilityName（对应module.json5中的extensionAbilities name）
- 检查StatusBarViewExtensionAbility的onSessionCreate是否调用session.loadContent
- 检查页面路径是否正确（如pages/StatusBarPage）

### Q3：右键菜单不显示
**原因**：
- statusBarGroupMenu未配置
- 菜单项数量超过限制
- menuAction和subMenu同时缺省

**解决方法**：
- 检查StatusBarItem是否配置statusBarGroupMenu
- 检查一级菜单项总数是否超过20个
- 检查一级菜单项是否至少配置menuAction或subMenu之一

### Q4：更新菜单项失败
**原因**：
- menuCode不存在
- 菜单项数量超过限制
- API调用频繁（间隔小于20ms）

**解决方法**：
- 检查menuCode是否已存在于菜单项中
- 检查一级菜单项总数是否超过20个
- 增加API调用间隔（至少20ms）

### Q5：移除图标失败
**原因**：
- 应用退后台后调用removeFromStatusBar
- 无前台窗口

**解决方法**：
- 在前台窗口调用removeFromStatusBar
- 不要在应用退后台后调用removeFromStatusBar

### Q6：点击事件监听无效
**原因**：
- statusBarIconClick：quickOperation未指定abilityName为空字符串
- rightMenuClick：menuAction未指定notifyOnly=true和menuCode

**解决方法**：
- statusBarIconClick：设置quickOperation.abilityName为空字符串
- rightMenuClick：设置menuAction.notifyOnly=true和menuAction.menuCode

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "function": "接入状态栏",
  "deviceType": "PC/2in1",
  "apiVersion": "5.0.0(12)+",
  "apisUsed": [
    "statusBarManager.addToStatusBar",
    "statusBarManager.removeFromStatusBar",
    "statusBarManager.updateStatusBarMenu",
    "statusBarManager.updateQuickOperationHeight",
    "statusBarManager.updateStatusBarIcon",
    "statusBarManager.updateStatusBarHoverTips",
    "statusBarManager.updateStatusBarMenuItem",
    "statusBarManager.updateStatusBarSubMenuItem",
    "statusBarManager.on('statusBarIconClick')",
    "statusBarManager.off('statusBarIconClick')",
    "statusBarManager.on('rightMenuClick')",
    "statusBarManager.off('rightMenuClick')"
  ],
  "features": {
    "iconAdded": true,
    "leftClickPopup": true,
    "rightClickMenu": true,
    "iconUpdated": false,
    "menuUpdated": false,
    "hoverTips": false,
    "menuItemClickEvent": false
  },
  "errors": []
}
```

## 参考文档

- [API开发指南](references/statusbar-extension-guide.md)
- [API参考说明](references/statusbar-extension-manager.md)
- [错误码说明](references/statusbar-extension-error-code.md)

**官方文档链接**：
- [应用接入状态栏](references/statusbar-extension-guide.md)
- [statusBarManager API](references/statusbar-extension-manager.md)
- [错误码](references/statusbar-extension-error-code.md)

## 完整示例代码

- [ArkTS示例 - 基础功能](assets/statusbar_basic_example.ets)
- [ArkTS示例 - 完整功能](assets/statusbar_complete_example.ets)
- [StatusBarViewExtensionAbility示例](assets/MyStatusBarViewAbility.ets)
- [module.json5配置示例](assets/module.json5)

**官方示例代码**：
- [状态栏开放服务](https://gitcode.com/harmonyos_samples/status-bar-extension-kit-samplecode)
