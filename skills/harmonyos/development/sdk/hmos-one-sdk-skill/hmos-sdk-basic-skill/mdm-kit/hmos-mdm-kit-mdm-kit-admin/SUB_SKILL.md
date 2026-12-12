---
name: hmos-mdm-kit-mdm-kit-admin
description: 企业设备管理扩展能力组件开发，接收设备管理应用激活/去激活、应用安装/卸载等系统事件通知，支持事件上报和策略初始化，适用于企业设备管理应用开发场景
---

# EnterpriseAdminExtensionAbility开发指南技能

## 功能描述

EnterpriseAdminExtensionAbility是企业设备管理应用必备组件，提供系统管理状态变化通知功能。开发者继承此类实现回调方法，可接收设备管理应用激活、去激活、应用安装、卸载等系统事件通知，进行初始化策略设置和事件上报。

**核心能力**：
- 接收设备管理应用激活/去激活事件通知
- 接收应用安装/卸载事件通知
- 接收应用启动/停止事件通知
- 接收系统更新事件通知
- 接收账号管理事件通知
- 接收Kiosk模式进入/退出事件通知

## 使用场景

### 触发词
- "创建企业设备管理应用"
- "实现EnterpriseAdminExtensionAbility"
- "设备管理应用回调"
- "企业设备管理扩展能力"
- "MDM Kit回调方法"
- "应用安装卸载监听"

### 能做
- 创建EnterpriseAdminExtensionAbility组件
- 实现设备管理应用激活/去激活回调方法
- 实现应用安装/卸载事件监听
- 实现应用启动/停止事件监听
- 实现系统更新事件监听
- 实现账号管理事件监听
- 实现Kiosk模式事件监听
- 在回调方法中进行初始化策略设置
- 在回调方法中进行事件上报

### 绝不做
- 不处理普通应用的业务逻辑
- 不处理非企业设备管理场景
- 不替代adminManager的事件订阅功能
- 不处理非系统级事件

### 补充
- 仅支持Stage模型
- 需要在module.json5中注册ExtensionAbility
- 部分回调需要通过adminManager.subscribeManagedEventSync注册事件
- API version 12开始支持，后续版本新增接口有上角标标记

## 调用规范和规则

### 输入约束
- 必须继承EnterpriseAdminExtensionAbility类
- 必须在module.json5中注册type为"enterpriseAdmin"的ExtensionAbility
- 回调方法参数类型必须符合API定义
- 部分回调方法需要先注册事件才能接收通知

### 执行约束
- 最大回调处理时间：建议不超过5秒
- 避免在回调中执行耗时操作
- 避免在回调中进行同步I/O操作
- 建议使用异步处理机制

### 内容约束
- 禁止在回调中执行阻塞操作
- 禁止在回调中执行长时间循环
- 禁止在回调中调用可能导致死锁的方法
- 禁止在回调中进行UI操作

### 降级约束
- 回调执行失败：记录日志并继续运行
- 策略设置失败：记录错误并通知管理员
- 事件上报失败：缓存事件并重试

## 调用流程和步骤

### 步骤1：创建EnterpriseAdminExtensionAbility组件

**前置校验**：
1. 确认项目使用Stage模型
2. 确认已安装MDMKit依赖
3. 确认有企业设备管理应用开发权限

**组件创建**：
1. 在DevEco Studio中创建EnterpriseAdmin类型的ExtensionAbility
2. 或手动创建继承EnterpriseAdminExtensionAbility的类

**示例代码**：
```typescript
import { EnterpriseAdminExtensionAbility } from '@kit.MDMKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  // 实现回调方法
}
```

### 步骤2：实现必要的回调方法

**基础回调方法**：
```typescript
import { EnterpriseAdminExtensionAbility } from '@kit.MDMKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  // 设备管理应用激活回调
  onAdminEnabled() {
    console.info('EnterpriseAdminAbility onAdminEnabled');
    // 进行初始化策略设置
  }

  // 设备管理应用去激活回调
  onAdminDisabled() {
    console.info('EnterpriseAdminAbility onAdminDisabled');
    // 通知企业管理员设备已脱管
  }

  // 应用安装回调
  onBundleAdded(bundleName: string, accountId?: number) {
    console.info(`EnterpriseAdminAbility onBundleAdded: ${bundleName}, accountId: ${accountId}`);
    // 事件上报，通知企业管理员
  }

  // 应用卸载回调
  onBundleRemoved(bundleName: string, accountId?: number) {
    console.info(`EnterpriseAdminAbility onBundleRemoved: ${bundleName}, accountId: ${accountId}`);
    // 事件上报，通知企业管理员
  }
}
```

**高级回调方法**：
```typescript
import { EnterpriseAdminExtensionAbility, systemManager, common } from '@kit.MDMKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  // 应用启动回调
  onAppStart(bundleName: string) {
    console.info(`EnterpriseAdminAbility onAppStart: ${bundleName}`);
  }

  // 应用停止回调
  onAppStop(bundleName: string) {
    console.info(`EnterpriseAdminAbility onAppStop: ${bundleName}`);
  }

  // 系统更新回调
  onSystemUpdate(systemUpdateInfo: systemManager.SystemUpdateInfo) {
    console.info(`EnterpriseAdminAbility onSystemUpdate: ${systemUpdateInfo.versionName}`);
  }

  // 账号新增回调
  onAccountAdded(accountId: number) {
    console.info(`EnterpriseAdminAbility onAccountAdded: ${accountId}`);
  }

  // 账号切换回调
  onAccountSwitched(accountId: number) {
    console.info(`EnterpriseAdminAbility onAccountSwitched: ${accountId}`);
  }

  // 账号删除回调
  onAccountRemoved(accountId: number) {
    console.info(`EnterpriseAdminAbility onAccountRemoved: ${accountId}`);
  }

  // 进入Kiosk模式回调
  onKioskModeEntering(bundleName: string, accountId: number) {
    console.info(`EnterpriseAdminAbility onKioskModeEntering: ${bundleName}, ${accountId}`);
  }

  // 退出Kiosk模式回调
  onKioskModeExiting(bundleName: string, accountId: number) {
    console.info(`EnterpriseAdminAbility onKioskModeExiting: ${bundleName}, ${accountId}`);
  }

  // 应用市场应用安装结果回调
  onMarketAppInstallResult(bundleName: string, result: common.InstallationResult) {
    console.info(`EnterpriseAdminAbility onMarketAppInstallResult: ${bundleName}, ${result}`);
  }
}
```

### 步骤3：在module.json5中注册ExtensionAbility

**配置示例**：
```json
{
  "module": {
    "extensionAbilities": [
      {
        "name": "EnterpriseAdminAbility",
        "type": "enterpriseAdmin",
        "exported": true,
        "srcEntry": "./ets/enterpriseadminability/EnterpriseAdminAbility.ets"
      }
    ]
  }
}
```

**参数说明**：
- `name`：ExtensionAbility组件名称
- `type`：必须设置为"enterpriseAdmin"
- `exported`：是否可被其他应用调用
- `srcEntry`：组件代码路径

### 步骤4：错误处理

**错误处理示例**：
```typescript
import { EnterpriseAdminExtensionAbility } from '@kit.MDMKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  onAdminEnabled() {
    try {
      console.info('EnterpriseAdminAbility onAdminEnabled');
      // 初始化策略设置
      this.initializePolicies();
    } catch (error) {
      console.error(`Failed to initialize policies: ${error.message}`);
      // 记录错误日志
      this.logError('onAdminEnabled', error);
    }
  }

  private initializePolicies() {
    // 策略初始化逻辑
  }

  private logError(methodName: string, error: Error) {
    // 错误日志记录逻辑
    console.error(`[${methodName}] Error: ${error.message}`);
  }
}
```

### 步骤5：降级处理

**降级处理示例**：
```typescript
import { EnterpriseAdminExtensionAbility } from '@kit.MDMKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  private eventQueue: Array<{type: string, data: any}> = [];

  onBundleAdded(bundleName: string, accountId?: number) {
    const event = { type: 'bundleAdded', data: { bundleName, accountId } };
    
    try {
      // 尝试立即上报事件
      this.reportEvent(event);
    } catch (error) {
      console.warn(`Failed to report event immediately: ${error.message}`);
      // 降级方案：缓存事件并稍后重试
      this.eventQueue.push(event);
      this.retryReportEvents();
    }
  }

  private reportEvent(event: {type: string, data: any}) {
    // 事件上报逻辑
  }

  private retryReportEvents() {
    // 重试逻辑
    setTimeout(() => {
      while (this.eventQueue.length > 0) {
        const event = this.eventQueue.shift();
        try {
          this.reportEvent(event);
        } catch (error) {
          console.warn(`Failed to report event in retry: ${error.message}`);
          this.eventQueue.unshift(event);
          break;
        }
      }
    }, 5000);
  }
}
```

## 错误码说明

本组件为回调机制，不直接返回错误码。常见问题如下：

| 问题类型 | 说明 | 解决方法 |
|---------|------|---------|
| 回调未触发 | 事件未注册 | 调用adminManager.subscribeManagedEventSync注册事件 |
| 参数类型错误 | 参数不符合API定义 | 检查参数类型，确保符合API文档要求 |
| 回调执行超时 | 回调处理时间过长 | 优化回调逻辑，避免耗时操作 |
| ExtensionAbility未注册 | module.json5配置错误 | 检查type是否为"enterpriseAdmin"，路径是否正确 |

## 编译和修复问题

### 依赖声明

**oh-package.json5**：
```json
{
  "dependencies": {
    "@kit.MDMKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS SDK：API version 12及以上
- DevEco Studio：4.0及以上
- Stage模型

### 常见编译问题

**问题1：找不到@kit.MDMKit模块**
```
Error: Cannot find module '@kit.MDMKit'
```
**解决方法**：
- 确认HarmonyOS SDK版本为API 12及以上
- 在oh-package.json5中添加依赖声明
- 同步项目依赖

**问题2：onBundleAdded方法编译错误**
```
Error: Duplicate function implementation
```
**解决方法**：
```typescript
// 错误写法
onBundleAdded(bundleName: string) {}
onBundleAdded(bundleName: string, accountId: number) {}

// 正确写法
onBundleAdded(bundleName: string, accountId?: number) {
  if (accountId !== undefined) {
    console.info(`accountId: ${accountId}`);
  }
}
```

**问题3：ExtensionAbility未生效**
```
Warning: ExtensionAbility not found
```
**解决方法**：
- 检查module.json5中type是否为"enterpriseAdmin"
- 检查srcEntry路径是否正确
- 检查类名是否与配置的name一致

## 常见问题与解决方法

### Q1：回调方法没有被触发
**原因**：部分回调需要先注册事件
**解决方法**：
- 对于onBundleAdded/onBundleRemoved，需调用adminManager.subscribeManagedEventSync注册MANAGED_EVENT_BUNDLE_ADDED/MANAGED_EVENT_BUNDLE_REMOVED事件
- 对于onAppStart/onAppStop，需注册MANAGED_EVENT_APP_START/MANAGED_EVENT_APP_STOP事件
- 对于onSystemUpdate，需注册MANAGED_EVENT_SYSTEM_UPDATE事件
- 对于onAccountAdded/onAccountSwitched/onAccountRemoved，需注册相应事件

### Q2：如何在回调中获取更多信息
**原因**：回调参数有限
**解决方法**：
- 使用bundleManager查询应用详细信息
- 使用systemManager查询系统状态
- 使用accountManager查询账号信息

### Q3：回调方法执行顺序
**原因**：系统回调执行顺序固定
**解决方法**：
- 了解回调触发时机：onAdminEnabled在应用激活时触发
- onAdminDisabled在应用去激活时触发
- 其他回调在对应系统事件发生时触发

### Q4：如何在回调中进行网络请求
**原因**：回调中不适合执行耗时操作
**解决方法**：
```typescript
import { EnterpriseAdminExtensionAbility } from '@kit.MDMKit';
import { http } from '@kit.NetworkKit';

export default class EnterpriseAdminAbility extends EnterpriseAdminExtensionAbility {
  onBundleAdded(bundleName: string, accountId?: number) {
    // 使用异步处理
    setTimeout(() => {
      this.reportEventAsync(bundleName, accountId);
    }, 0);
  }

  private async reportEventAsync(bundleName: string, accountId?: number) {
    try {
      const httpRequest = http.createHttp();
      const response = await httpRequest.request('https://your-server.com/api/report', {
        method: http.RequestMethod.POST,
        extraData: { bundleName, accountId }
      });
      console.info(`Event reported: ${response.result}`);
    } catch (error) {
      console.error(`Failed to report event: ${error.message}`);
    }
  }
}
```

### Q5：如何区分普通设备管理和企业管理
**原因**：存在两套回调体系
**解决方法**：
- onAdminEnabled/onAdminDisabled用于企业管理
- onDeviceAdminEnabled/onDeviceAdminDisabled用于普通设备管理
- 根据业务需求选择合适的回调方法

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "componentName": "EnterpriseAdminAbility",
  "callbacksImplemented": [
    "onAdminEnabled",
    "onAdminDisabled",
    "onBundleAdded",
    "onBundleRemoved"
  ],
  "apiUsed": [
    "EnterpriseAdminExtensionAbility"
  ],
  "configUpdated": {
    "module.json5": "ExtensionAbility registered"
  },
  "message": "EnterpriseAdminExtensionAbility组件创建成功，已实现基础回调方法"
}
```

## 参考文档

- [API开发指南](references/api-guide.md)
- [API参考说明](references/api-reference.md)
- [adminManager.subscribeManagedEventSync](references/js-apis-enterprise-adminmanager.md)

## 完整示例代码

- [ArkTS示例](assets/EnterpriseAdminAbility.ets)
