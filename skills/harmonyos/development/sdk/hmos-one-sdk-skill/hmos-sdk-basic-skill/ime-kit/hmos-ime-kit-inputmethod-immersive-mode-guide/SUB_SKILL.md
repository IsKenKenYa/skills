---
name: hmos-ime-kit-inputmethod-immersive-mode-guide
description: 实现输入法应用沉浸模式功能，支持前台应用和输入法应用之间的沉浸式体验通信，通过EditorAttribute感知前台应用期望的沉浸模式并设置最终沉浸模式，适用于输入法应用提供一致沉浸式体验的场景
---

# 输入法应用沉浸模式技能

## 功能描述

本技能实现输入法应用沉浸模式功能，提供前台应用和输入法应用之间的通信机制。通过该机制，前台应用可以设置期望的沉浸模式，输入法应用根据前台应用的沉浸模式决定最终的沉浸模式，从而提供一致的沉浸式体验。

**核心能力**：
- 前台应用设置编辑框沉浸模式
- 输入法应用订阅编辑框属性变化事件
- 输入法应用感知前台应用期望的沉浸模式
- 输入法应用设置最终沉浸模式

**技术特点**：
- 支持IMMERSIVE（沉浸模式由输入法应用决定）
- 支持LIGHT_IMMERSIVE（浅色沉浸模式）
- 支持DARK_IMMERSIVE（深色沉浸模式）
- 支持NONE_IMMERSIVE（非沉浸模式）

## 使用场景

### 触发词
- "输入法沉浸模式"
- "输入法应用沉浸式体验"
- "设置输入法沉浸模式"
- "IME Kit 沉浸模式"
- "编辑框沉浸模式"

### 能做
- 前台应用设置编辑框的沉浸模式属性
- 输入法应用订阅编辑框属性变化事件
- 输入法应用感知前台应用期望的沉浸模式
- 输入法应用设置最终的沉浸模式给输入法框架
- 实现前台应用和输入法应用的沉浸式体验协同

### 绝不做
- 不支持在非输入法应用中设置沉浸模式
- 不支持输入法应用直接设置IMMERSIVE模式给输入法框架
- 不支持在没有Panel实例的情况下调用setImmersiveMode
- 不支持在EditorAttribute.immersiveMode为IMMERSIVE时忽略系统主题模式

### 补充
- 输入法应用必须先通过createPanel获取Panel实例
- 当收到前台应用期望的沉浸模式为IMMERSIVE时，建议根据系统主题模式设置LIGHT_IMMERSIVE或DARK_IMMERSIVE
- keyboardAppearance属性支持TextArea、TextInput、RichEditor、Search等文本组件
- EditorAttribute包含多个属性，immersiveMode只是其中之一

## 调用规范和规则

### 输入约束
- 前台应用必须提供有效的编辑框组件（TextArea/TextInput等）
- 输入法应用必须在InputMethodExtensionAbility中调用createPanel
- Panel创建参数必须符合PanelInfo规范
- 沉浸模式值必须在KeyboardAppearance枚举范围内（IMMERSIVE或NONE_IMMERSIVE）

### 执行约束
- 最大耗时：createPanel调用不超过5秒
- 最大迭代次数：单次沉浸模式设置不超过1次
- API调用频次：editorAttributeChanged事件订阅仅1次
- 必须在InputMethodExtensionAbility.onCreate生命周期中创建Panel

### 内容约束
- 禁止生成：不支持子窗口创建、不支持bindContextMenu创建子窗口弹窗
- 禁止使用高危函数：不使用window.createWindow创建子窗口
- 禁止操作：不直接修改前台应用的UI组件属性

### 降级约束
- Panel创建失败：提示用户"输入法面板创建失败"并记录错误日志
- 沉浸模式设置失败：保持默认模式NONE_IMMERSIVE
- EditorAttribute获取失败：不设置沉浸模式，保持默认状态
- 前台应用未设置沉浸模式：默认使用NONE_IMMERSIVE模式

## 调用流程和步骤

### 步骤1：前台应用设置编辑框沉浸模式

**前置校验**：
1. 验证编辑框组件是否为TextArea、TextInput、RichEditor或Search
2. 验证应用是否需要沉浸式体验
3. 验证KeyboardAppearance参数是否合法

**参数准备**：
```typescript
// TypeScript示例
const textAreaOptions: TextAreaOptions = {
  placeholder: '沉浸模式示例'
};
```

**示例代码**：
```typescript
import { TextArea, KeyboardAppearance } from '@kit.ArkUI';

// 前台应用设置沉浸模式
TextArea({ placeholder: '沉浸模式' })
  .keyboardAppearance(KeyboardAppearance.IMMERSIVE);

// 前台应用设置非沉浸模式
TextArea({ placeholder: '非沉浸模式' })
  .keyboardAppearance(KeyboardAppearance.NONE_IMMERSIVE);
```

### 步骤2：输入法应用订阅编辑框属性变化事件

**前置校验**：
1. 验证是否已获取InputMethodAbility实例
2. 验证是否已获取KeyboardDelegate实例
3. 验证是否在InputMethodExtensionAbility中调用

**参数准备**：
```typescript
// TypeScript示例
import { inputMethodEngine } from '@kit.IMEKit';

let keyboardDelegate: inputMethodEngine.KeyboardDelegate = 
  inputMethodEngine.getKeyboardDelegate();
```

**示例代码**：
```typescript
import { inputMethodEngine } from '@kit.IMEKit';

// 输入法应用订阅编辑框属性变化事件
inputMethodEngine.getKeyboardDelegate().on(
  'editorAttributeChanged',
  (attr: inputMethodEngine.EditorAttribute) => {
    console.info(`recv editorAttributeChanged, immersiveMode: ${attr.immersiveMode}`);
    
    // 感知是否设置沉浸模式
    if (attr.immersiveMode === 1) {
      console.info('前台应用期望沉浸模式');
    }
  }
);
```

### 步骤3：输入法应用创建Panel

**前置校验**：
1. 验证是否在InputMethodExtensionAbility.onCreate中调用
2. 验证context参数是否为BaseContext类型
3. 验证PanelInfo参数是否合法（type和flag）
4. 验证是否只创建一个软键盘类型面板

**参数准备**：
```typescript
// TypeScript示例
import { inputMethodEngine } from '@kit.IMEKit';
import { BusinessError } from '@kit.BasicServicesKit';

let panelInfo: inputMethodEngine.PanelInfo = {
  type: inputMethodEngine.PanelType.SOFT_KEYBOARD,
  flag: inputMethodEngine.PanelFlag.FLG_FIXED
};
```

**示例代码**：
```typescript
import { inputMethodEngine } from '@kit.IMEKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 创建输入法面板
let panel: inputMethodEngine.Panel | undefined = undefined;

if (this.context) {
  inputMethodEngine.getInputMethodAbility()
    .createPanel(this.context, panelInfo)
    .then((inputPanel: inputMethodEngine.Panel) => {
      panel = inputPanel;
      console.info('Succeed in creating panel.');
    })
    .catch((err: BusinessError) => {
      console.error(`Failed to create panel. Code: ${err.code}, Message: ${err.message}`);
    });
}
```

**错误处理**：
```typescript
// 错误处理代码
try {
  await inputMethodEngine.getInputMethodAbility().createPanel(context, panelInfo);
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 401:
      console.error('参数错误：必要参数未指定或参数类型不正确');
      break;
    case 12800004:
      console.error('非输入法应用调用：仅支持输入法应用调用此接口');
      break;
    default:
      console.error(`未知错误：${err.message}`);
  }
}
```

### 步骤4：输入法应用设置沉浸模式

**前置校验**：
1. 验证Panel实例是否已创建
2. 验证EditorAttribute.immersiveMode是否为IMMERSIVE
3. 验证系统主题模式（深色或浅色）
4. 釾证ImmersiveMode参数是否合法

**参数准备**：
```typescript
// TypeScript示例
import { inputMethodEngine } from '@kit.IMEKit';

// 根据系统主题模式选择沉浸模式类型
const immersiveMode = systemTheme === 'dark' 
  ? inputMethodEngine.ImmersiveMode.DARK_IMMERSIVE 
  : inputMethodEngine.ImmersiveMode.LIGHT_IMMERSIVE;
```

**示例代码**：
```typescript
import { inputMethodEngine } from '@kit.IMEKit';

// 输入法应用设置沉浸模式
inputMethodEngine.getKeyboardDelegate().on(
  'editorAttributeChanged',
  (attr: inputMethodEngine.EditorAttribute) => {
    console.info(`recv editorAttributeChanged, immersiveMode: ${attr.immersiveMode}`);
    
    if (attr.immersiveMode === 1) {
      // 根据系统主题模式设置沉浸模式
      const systemTheme = getSystemTheme(); // 获取系统主题
      const immersiveMode = systemTheme === 'dark' 
        ? inputMethodEngine.ImmersiveMode.DARK_IMMERSIVE 
        : inputMethodEngine.ImmersiveMode.LIGHT_IMMERSIVE;
      
      panel?.setImmersiveMode(immersiveMode);
      console.info(`Set immersive mode: ${panel?.getImmersiveMode()}`);
    }
  }
);
```

**降级处理**：
```typescript
// 降级处理代码
async function setImmersiveModeFallback(
  panel: inputMethodEngine.Panel | undefined,
  attr: inputMethodEngine.EditorAttribute
): Promise<void> {
  try {
    if (!panel) {
      console.warn('Panel实例未创建，无法设置沉浸模式');
      return;
    }
    
    if (attr.immersiveMode === 1) {
      panel.setImmersiveMode(inputMethodEngine.ImmersiveMode.DARK_IMMERSIVE);
    } else {
      panel.setImmersiveMode(inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE);
    }
  } catch (error) {
    console.warn('沉浸模式设置失败，使用默认模式');
    panel?.setImmersiveMode(inputMethodEngine.ImmersiveMode.NONE_IMMERSIVE);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。必要参数未指定、参数类型不正确或参数验证失败 | 检查createPanel参数：context必须为BaseContext，PanelInfo必须包含type和flag |
| 12800004 | 非输入法应用调用 | 确保在InputMethodExtensionAbility中调用，仅输入法应用可以使用此接口 |
| 12800010 | 不是预配置的默认输入法 | 检查应用是否为系统默认输入法，确保有正确的权限配置 |
| 801 | 能力不支持 | 检查设备是否支持此功能，确保API version >= 10 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.IMEKit": "HarmonyOS SDK",
    "@kit.ArkUI": "HarmonyOS SDK",
    "@kit.BasicServicesKit": "HarmonyOS SDK"
  }
}
```

### 环境要求
- HarmonyOS SDK：API version >= 10
- 输入法应用：必须在InputMethodExtensionAbility中实现
- 系统权限：需要在module.json5中配置输入法相关权限

### 常见编译问题

**问题1：createPanel调用失败**
```
Failed to create panel. Code: 12800004, message: not an input method application
```
**解决方法**：确保在InputMethodExtensionAbility类中调用createPanel，而不是在普通应用中调用

**问题2：keyboardAppearance属性无效**
```
Property 'keyboardAppearance' does not exist on type 'TextAreaOptions'
```
**解决方法**：检查API version是否>= 15，keyboardAppearance从API version 15开始支持

**问题3：setImmersiveMode调用失败**
```
Cannot read properties of undefined (reading 'setImmersiveMode')
```
**解决方法**：确保Panel实例已创建，在createPanel成功回调后再调用setImmersiveMode

**问题4：editorAttributeChanged事件未触发**
```
No callback triggered for editorAttributeChanged event
```
**解决方法**：确保前台应用已设置keyboardAppearance属性，输入法应用已订阅事件

## 常见问题与解决方法

### Q1：前台应用设置了沉浸模式，但输入法应用没有收到事件
**原因**：
- 输入法应用未订阅editorAttributeChanged事件
- 前台应用的keyboardAppearance属性设置时机不正确
- 输入法应用未正确启动

**解决方法**：
- 在InputMethodExtensionAbility.onCreate中订阅editorAttributeChanged事件
- 在前台应用的UI组件初始化时设置keyboardAppearance属性
- 检查输入法应用的启动状态和日志

### Q2：收到IMMERSIVE模式后，应该如何设置最终沉浸模式？
**原因**：
- IMMERSIVE模式表示由输入法应用决定最终沉浸模式
- 需要根据系统主题模式选择LIGHT_IMMERSIVE或DARK_IMMERSIVE

**解决方法**：
- 获取系统当前主题模式（深色或浅色）
- 深色主题使用DARK_IMMERSIVE，浅色主题使用LIGHT_IMMERSIVE
- 不要直接将IMMERSIVE模式传递给输入法框架

### Q3：Panel创建失败，无法设置沉浸模式
**原因**：
- context参数不正确
- PanelInfo参数不合法
- 已创建过软键盘类型的面板
- 在非InputMethodExtensionAbility中调用

**解决方法**：
- 确保使用正确的BaseContext参数
- 确保PanelInfo包含合法的type和flag
- 单个输入法应用只能创建一个软键盘类型面板
- 必须在InputMethodExtensionAbility中调用

### Q4：如何获取系统主题模式？
**原因**：
- 要根据系统主题决定沉浸模式类型
- 系统主题可能动态变化

**解决方法**：
- 使用@ohos.app.ability.ConfigurationConstant获取系统配置
- 监听系统主题变化事件
- 根据colorMode判断深色或浅色主题

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "panelCreated": true,
  "immersiveModeSet": true,
  "finalImmersiveMode": "DARK_IMMERSIVE",
  "apiUsed": [
    "keyboardAppearance",
    "getKeyboardDelegate",
    "editorAttributeChanged",
    "createPanel",
    "setImmersiveMode",
    "getImmersiveMode"
  ],
  "timestamp": "2026-07-03T14:45:00Z"
}
```

## 参考文档

- [API开发指南](references/inputmethod-immersive-mode-guide.md)
- [输入法服务API参考](references/js-apis-inputmethodengine.md)
- [TextArea组件API参考](references/ts-basic-components-textarea.md)

## 完整示例代码

- [前台应用示例（ArkTS）](assets/foreground_app_example.ets)
- [输入法应用示例（ArkTS）](assets/inputmethod_app_example.ets)
- [完整流程示例（ArkTS）](assets/full_flow_example.ets)
