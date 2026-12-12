---
name: hmos-agent-framework-kit-hmaf-function
description: 通过FunctionComponent组件拉起智能体，支持图标组件和按钮组件两种类型，最大支持64位字符agentId，适用于应用内智能体主入口、智能创建等场景
---

# 通过Function组件拉起智能体技能

## 功能描述

本技能提供通过FunctionComponent组件拉起智能体的能力。FunctionComponent分为图标组件和按钮组件两种类型：
- **图标组件**：综合型入口，不带用户意图，可作为应用内智能体主入口（无标题时默认显示）
- **按钮组件**：允许应用自定义功能描述的组件（有标题时默认显示）

支持查询Agent是否可用、监听对话框事件、自定义组件样式等功能，适用于在应用内集成智能体交互入口的场景。

## 使用场景

### 触发词
- "拉起智能体"
- "Function组件"
- "FunctionComponent"
- "智能体按钮"
- "智能体入口"
- "打开智能体对话框"

### 能做
- 在应用内集成智能体拉起功能
- 判断指定的agentId是否可用
- 监听智能体对话框打开和关闭事件
- 自定义Function组件的标题、查询文本、按钮类型、图标大小等样式
- 处理智能体加载错误和降级场景

### 绝不做
- 不支持在未登录华为账号或无网络环境下使用
- 不支持超过64位字符的agentId
- 不支持在Agent不支持或不可用时强制拉起
- 不处理智能体对话的具体业务逻辑

### 补充
- 需要提前在小艺开放平台创建智能体并获取agentId
- 需要确保终端设备已登录华为账号并处于联网状态
- 组件从API 6.0.0(20)开始支持，元服务API从6.0.1(21)开始支持
- ButtonType.CIRCLE类型不显示title属性

## 调用规范和规则

### 输入约束
- agentId长度：1~64位字符
- agentId格式：从小艺智能体平台获取的唯一标识
- title长度：建议不超过8个中文字符（超出会省略）
- titleFontSize范围：[14, 16]，超出范围取默认值16
- iconSize范围：[16, 24]，超出范围取默认值
- queryText：无明确长度限制，建议简洁明了

### 执行约束
- 必须在UI组件生命周期内调用（aboutToAppear、build等）
- 事件监听必须在组件销毁时取消订阅（aboutToDisappear）
- 异步查询agent可用性时需要正确处理Promise
- 最大耗时：网络请求类操作建议设置超时处理

### 内容约束
- 禁止使用硬编码的agentId（应从配置或服务获取）
- 禁止在错误回调中执行耗时操作
- 禁止忽略onError回调的必填要求
- 禁止在组件外部直接操作FunctionComponent实例

### 降级约束
- 网络失败：提示用户检查网络连接，禁用FunctionComponent
- 未登录华为账号：提示用户登录华为账号，禁用FunctionComponent
- agentId无效或Agent不支持：不显示FunctionComponent或显示占位UI
- 权限不足：提示用户权限不足，引导用户去设置页面授权

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确保已在小艺开放平台创建智能体并获取agentId
2. 确保终端设备已登录华为账号
3. 确保终端设备处于联网状态
4. 确认应用已关联智能体

**依赖导入**：
```typescript
import { FunctionComponent, FunctionController } from '@kit.AgentFrameworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
```

### 步骤2：（可选）查询Agent是否可用

**示例代码**：
```typescript
@State isAgentSupport: boolean = false;
private controller: FunctionController = new FunctionController();
private agentId: string = 'agentproxy65481da1fa2293a8482d45'; // 从小艺智能体平台获取

aboutToAppear() {
  this.checkAgentSupport();
}

async checkAgentSupport() {
  try {
    let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;
    this.isAgentSupport = await this.controller.isAgentSupport(context, this.agentId);
    if (this.isAgentSupport) {
      hilog.info(0x0001, 'AgentExample', 'Agent is available');
    } else {
      hilog.warn(0x0001, 'AgentExample', 'Agent is not available');
    }
  } catch (err) {
    hilog.error(0x0001, 'AgentExample', `Check agent support failed: code=${err.code}, message=${err.message}`);
    this.isAgentSupport = false;
  }
}
```

**参数说明**：
- `context`: 当前UIAbility上下文环境，必填
- `agentId`: 智能体唯一标识，必填，长度1~64位字符

**返回值**：
- `Promise<boolean>`: true表示agentId有效且Agent功能支持，false表示无效或不支持

### 步骤3：构建FunctionComponent组件

**示例代码**：
```typescript
@Entry
@Component
export struct AgentExample {
  private controller: FunctionController = new FunctionController();
  private agentId: string = 'agentproxy65481da1fa2293a8482d45';

  build() {
    Column() {
      FunctionComponent({
        agentId: this.agentId,
        onError: (err: BusinessError) => {
          hilog.error(0x0001, 'AgentExample', `Error: code=${err.code}, message=${err.message}`);
          // 处理错误，如显示提示信息
        },
        options: {
          title: '智能创建',
          queryText: '创建一个新的模式',
          buttonType: 1, // ButtonType.CAPSULE
          isShowShadow: true,
          titleFontSize: 16,
          iconSize: 20
        },
        controller: this.controller
      })
    }
  }
}
```

**参数说明**：
- `agentId`（必填）: 智能体唯一标识，从小艺智能体平台获取
- `onError`（必填）: 错误回调函数，处理加载失败等异常情况
- `options`（可选）: 组件配置选项
  - `title`: 组件标题，建议不超过8个中文字符
  - `queryText`: 初始查询文本
  - `buttonType`: 按钮类型（0=CIRCLE, 1=CAPSULE, 2=ICON_ABOVE_TITLE）
  - `isShowShadow`: 是否显示阴影（仅CAPSULE类型有效）
  - `titleFontSize`: 标题字体大小，范围[14, 16]
  - `iconSize`: 图标大小，范围[16, 24]
  - `iconColors`: 图标颜色数组，当前仅支持设置一种颜色
  - `titleColors`: 标题颜色数组，最多支持两种颜色（渐变）
  - `backgroundColor`: 背景颜色
  - `controlSize`: 按钮大小，默认ControlSize.NORMAL
- `controller`（可选）: Function控制器，用于事件监听

### 步骤4：添加事件监听

**示例代码**：
```typescript
aboutToAppear() {
  this.initListeners();
}

initListeners() {
  this.controller?.on('agentDialogOpened', this.onAgentOpenedCallback);
  this.controller?.on('agentDialogClosed', this.onAgentClosedCallback);
}

onAgentOpenedCallback = () => {
  hilog.info(0x0001, 'AgentExample', 'Agent dialog opened');
  // 对话框打开后的处理逻辑
};

onAgentClosedCallback = () => {
  hilog.info(0x0001, 'AgentExample', 'Agent dialog closed');
  // 对话框关闭后的处理逻辑
};

aboutToDisappear() {
  this.controller?.off('agentDialogOpened');
  this.controller?.off('agentDialogClosed');
}
```

**事件说明**：
- `agentDialogOpened`: 智能体对话框打开事件
- `agentDialogClosed`: 智能体对话框关闭事件

### 步骤5：错误处理

**错误处理代码**：
```typescript
FunctionComponent({
  agentId: this.agentId,
  onError: (err: BusinessError) => {
    hilog.error(0x0001, 'AgentExample', `Error code: ${err.code}, message: ${err.message}`);
    
    switch (err.code) {
      case 1022400010:
        hilog.error(0x0001, 'AgentExample', 'Parameter error. Please check agentId and options.');
        break;
      case 1022400011:
        hilog.error(0x0001, 'AgentExample', 'Privacy agreement not accepted.');
        break;
      case 1022400012:
        hilog.error(0x0001, 'AgentExample', 'HUAWEI ID not signed in.');
        break;
      case 1022400013:
        hilog.error(0x0001, 'AgentExample', 'Internet error.');
        break;
      case 1022400014:
        hilog.error(0x0001, 'AgentExample', 'Internal error.');
        break;
      default:
        hilog.error(0x0001, 'AgentExample', `Unknown error: ${err.code}`);
    }
  },
  options: {
    title: '智能创建',
    queryText: '创建一个新的模式'
  }
})
```

### 步骤6：降级处理

**降级方案代码**：
```typescript
@Entry
@Component
export struct AgentExampleWithFallback {
  private controller: FunctionController = new FunctionController();
  private agentId: string = 'agentproxy65481da1fa2293a8482d45';
  @State isAgentSupport: boolean = false;
  @State hasError: boolean = false;

  async aboutToAppear() {
    await this.checkAgentSupport();
  }

  async checkAgentSupport() {
    try {
      let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;
      this.isAgentSupport = await this.controller.isAgentSupport(context, this.agentId);
    } catch (err) {
      hilog.error(0x0001, 'AgentExample', `Check failed: ${err.message}`);
      this.isAgentSupport = false;
    }
  }

  build() {
    Column() {
      if (this.isAgentSupport && !this.hasError) {
        FunctionComponent({
          agentId: this.agentId,
          onError: (err: BusinessError) => {
            hilog.error(0x0001, 'AgentExample', `Error: ${err.message}`);
            this.hasError = true;
          },
          options: {
            title: '智能创建',
            queryText: '创建一个新的模式'
          },
          controller: this.controller
        })
      } else {
        // 降级UI：显示占位按钮或提示信息
        Button('智能助手暂不可用')
          .enabled(false)
          .opacity(0.5)
        
        Text('请检查网络连接或华为账号登录状态')
          .fontSize(12)
          .fontColor('#999999')
          .margin({ top: 8 })
      }
    }
  }
}
```

> **注意**：若需实现按错误码分类处理的`handleCheckError`方法，参数类型应使用`BusinessError | Record<string, number>`联合类型，因为`isAgentSupport`的catch分支和`onError`回调传入的错误对象类型可能不同。详见[常见编译问题-问题7](#问题7handlecheckerror方法参数类型不兼容)。

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1022400010 | Parameter error. 参数错误 | 检查agentId是否有效（1~64位字符），检查options参数格式是否正确 |
| 1022400011 | Privacy agreement not accepted. 隐私协议未同意 | 引导用户同意隐私协议，检查应用权限配置 |
| 1022400012 | HUAWEI ID not signed in. 华为账号未登录 | 提示用户登录华为账号，引导用户去设置页面登录 |
| 1022400013 | Internet error. 网络错误 | 检查网络连接，提示用户检查网络设置，稍后重试 |
| 1022400014 | Internal error. 内部错误 | 重启应用或重新初始化组件，如持续出现请联系技术支持 |

## 编译和修复问题

### 依赖声明

`@kit.AgentFrameworkKit`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit`、`@kit.AbilityKit`均为系统Kit，通过`import`语法直接导入即可使用，**无需**在`oh-package.json5`中声明为ohpm依赖。

> **注意**：不要在`oh-package.json5`的`dependencies`中添加`@kit.*`开头的依赖项，这些是系统Kit而非ohpm第三方包，声明会导致编译报错（找不到包）。

```json
// oh-package.json5 - 无需添加 @kit.* 依赖
{
  "modelVersion": "6.1.1",
  "dependencies": {
  },
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

只需在代码文件头部通过`import`语句导入即可：
```typescript
import { FunctionComponent, FunctionController } from '@kit.AgentFrameworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
```

### 环境要求
- HarmonyOS SDK: 6.0.0(20)或更高版本（推荐6.1.1(24)及以上）
- 元服务支持: 6.0.1(21)或更高版本
- DevEco Studio: 最新版本
- 设备要求: 支持SystemCapability.AI.Agent.AgentKit

### 组件化目录结构最佳实践

在将FunctionComponent集成到工程时，建议按以下目录结构组织代码，避免编译问题：

```
entry/src/main/ets/
├── pages/               # 仅存放带@Entry装饰器的页面入口
│   └── Index.ets        # 主入口页面，可使用Tabs展示多个示例
├── components/           # 存放可复用的子组件（不带@Entry）
│   ├── AgentBasicPage.ets       # 基础FunctionComponent用法
│   ├── AgentEventsPage.ets      # 带事件监听的用法
│   └── AgentFallbackPage.ets    # 带降级处理的用法
├── entryability/
│   └── EntryAbility.ets
└── entrybackupability/
    └── EntryBackupAbility.ets
```

**关键规则**：
1. `pages/`目录下的文件必须包含且仅包含一个`@Entry`装饰器
2. 被其他文件import的struct必须使用`export`关键字导出（如`export struct AgentBasicPage`）
3. `main_pages.json`中只需注册带`@Entry`的页面，子组件无需注册
4. 页面间导航推荐使用`Tabs`或`Navigation`组件，避免使用已废弃的`router.pushUrl`

### 常见编译问题

**问题1：找不到@kit.AgentFrameworkKit模块**
```
Error: Cannot find module '@kit.AgentFrameworkKit'
```
**解决方法**：
1. 确保HarmonyOS SDK版本 >= 6.0.0(20)
2. 在DevEco Studio中更新SDK
3. 清理项目并重新编译：Build > Clean Project

**问题2：类型错误 - BusinessError未定义**
```
Error: Cannot find name 'BusinessError'
```
**解决方法**：
确保正确导入BusinessError类型：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
```

**问题3：isAgentSupport方法不存在**
```
Error: Property 'isAgentSupport' does not exist on type 'FunctionController'
```
**解决方法**：
确保FunctionController正确实例化，且SDK版本支持该方法：
```typescript
private controller: FunctionController = new FunctionController();
// 调用方式
await this.controller.isAgentSupport(context, agentId);
```

**问题4：router.pushUrl已废弃（Deprecated）**
```
WARN: ArkTS:WARN 'pushUrl' has been deprecated.
```
**原因**：在API 24（HarmonyOS 6.1.1）及以上版本中，`router.pushUrl`已被标记为废弃接口。
**解决方法**：
推荐使用`Tabs`组件或`Navigation`组件进行页面内导航，避免使用`router.pushUrl`。如果仅需在同一页面内展示多个FunctionComponent示例，使用`Tabs`+`TabContent`组合即可：
```typescript
Tabs({ barPosition: BarPosition.Start, index: this.currentIndex }) {
  TabContent() {
    AgentBasicPage()
  }
  .tabBar(this.tabBuilder('基础用法', 0))

  TabContent() {
    AgentEventsPage()
  }
  .tabBar(this.tabBuilder('事件监听', 1))
}
.onChange((index: number) => {
  this.currentIndex = index;
})
```

**问题5：pages目录下的文件缺少@Entry装饰器**
```
Error: A page configured in 'main_pages.json or build-profile.json5' must have one and only one '@Entry' decorator.
```
**原因**：HarmonyOS ArkTS编译器要求`pages/`目录下的所有文件必须包含且仅包含一个`@Entry`装饰器。
**解决方法**：
如果创建的是可复用的子组件（不需要作为独立页面），应将其放在`components/`目录下而非`pages/`目录：
```
entry/src/main/ets/
├── pages/           # 仅存放带@Entry的页面
│   └── Index.ets
└── components/      # 存放可复用的子组件
    ├── AgentBasicPage.ets
    ├── AgentEventsPage.ets
    └── AgentFallbackPage.ets
```

**问题6：导入的结构体未导出**
```
Error: Module './AgentBasicPage' declares 'AgentBasicPage' locally, but it is not exported.
```
**解决方法**：
被其他文件import的struct必须使用`export`关键字导出：
```typescript
// 正确：使用export导出
@Component
export struct AgentBasicPage {
  // ...
}

// 错误：缺少export，无法被其他文件导入
@Component
struct AgentBasicPage {
  // ...
}
```

**问题7：handleCheckError方法参数类型不兼容**
```
Error: Argument of type 'BusinessError' is not assignable to parameter of type 'Record<string, number>'.
```
**原因**：`isAgentSupport`的catch分支和`onError`回调传入的错误对象类型可能不同。
**解决方法**：
为错误处理方法定义联合类型参数：
```typescript
handleCheckError(err: BusinessError | Record<string, number>) {
  switch (err.code) {
    case 1022400011:
      this.errorMessage = '请先同意隐私协议';
      break;
    // ...
  }
}
```

## 常见问题与解决方法

### Q1：FunctionComponent不显示或点击无响应
**原因**：
1. agentId无效或Agent未上线
2. 未登录华为账号
3. 网络连接问题
4. 隐私协议未同意

**解决方法**：
- 使用isAgentSupport方法预先检查Agent是否可用
- 提示用户登录华为账号
- 检查网络连接状态
- 检查应用权限配置和隐私协议状态

### Q2：组件样式不符合预期
**原因**：
- title或queryText过长被省略
- buttonType设置不正确
- 字体大小或图标大小超出范围

**解决方法**：
- title建议不超过8个中文字符
- titleFontSize范围[14, 16]，超出取默认值16
- iconSize范围[16, 24]，超出取默认值
- ButtonType.CIRCLE类型不显示title，使用CAPSULE或ICON_ABOVE_TITLE类型

### Q3：事件监听未触发或重复触发
**原因**：
- 未正确订阅事件
- 组件销毁时未取消订阅
- 使用了匿名函数导致无法取消订阅

**解决方法**：
```typescript
// 正确做法：使用箭头函数或成员方法
this.controller?.on('agentDialogOpened', this.onAgentOpenedCallback);

// 组件销毁时取消订阅
aboutToDisappear() {
  this.controller?.off('agentDialogOpened');
  this.controller?.off('agentDialogClosed');
}
```

### Q4：元服务中无法使用FunctionComponent
**原因**：
元服务API从6.0.1(21)版本开始支持

**解决方法**：
- 检查元服务的API版本 >= 6.0.1(21)
- 在module.json5中配置正确的API版本：
```json
{
  "module": {
    "compileSdkVersion": "6.0.1(21)",
    "compatibleSdkVersion": "6.0.1(21)"
  }
}
```

### Q5：如何获取agentId
**解决方法**：
1. 登录小艺开放平台：https://developer.huawei.com/consumer/cn/hag/hagindex.html
2. 创建或选择智能体项目
3. 在智能体配置页面查看网址链接，agentId格式为`agentproxy{数字}`

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "component": "FunctionComponent",
  "agentId": "agentproxy65481da1fa2293a8482d45",
  "events": ["agentDialogOpened", "agentDialogClosed"],
  "apiUsed": [
    "FunctionComponent",
    "FunctionController",
    "isAgentSupport",
    "on('agentDialogOpened')",
    "on('agentDialogClosed')",
    "off('agentDialogOpened')",
    "off('agentDialogClosed')"
  ]
}
```

## 参考文档

- [API开发指南 - 通过Function组件拉起智能体](references/hmaf-function.md)
- [API参考说明 - FunctionComponent](references/hmaf-function-component.md)

## 完整示例代码

- [ArkTS示例 - 基础用法](assets/agent-function-basic.ets)
- [ArkTS示例 - 带事件监听](assets/agent-function-with-events.ets)
- [ArkTS示例 - 带错误处理和降级](assets/agent-function-with-fallback.ets)
