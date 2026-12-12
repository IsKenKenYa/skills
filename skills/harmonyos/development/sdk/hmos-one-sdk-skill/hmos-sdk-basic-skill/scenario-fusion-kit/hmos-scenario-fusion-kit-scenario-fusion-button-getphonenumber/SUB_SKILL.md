---
name: hmos-scenario-fusion-kit-scenario-fusion-button-getphonenumber
description: 快速验证手机号Button功能，用于向用户发起手机号申请并获取临时登录凭证（Authorization Code），授权码有效期5分钟，需服务端换取真实手机号，适用于用户注册、登录验证、身份认证场景
---

# 快速验证手机号Button技能

## 功能描述

本技能提供快速验证手机号Button功能的完整实现方案。通过FunctionalButton组件的GET_PHONE_NUMBER类型，开发者可以向用户发起手机号申请，经用户同意后获取临时登录凭证（Authorization Code），再通过服务端接口换取真实手机号。

**核心能力**：
- 提供标准化的手机号验证Button组件
- 自动拉起华为账号授权页面
- 获取临时登录凭证（有效期5分钟）
- 支持自定义按钮样式
- 自动处理用户授权流程

**适用范围**：
- HarmonyOS应用和元服务
- Phone、Tablet、PC/2in1设备（从API版本5.1.0(18)开始支持TV设备，从API版本26.0.0开始支持Car设备）
- Stage模型应用
- 符合《常见类型移动互联网应用程序必要个人信息范围规定》的必要业务场景

**限制条件**：
- 仅在首次使用时需要用户授权，授权成功后不可修改授权手机号
- 临时登录凭证有效期仅5分钟
- 需要服务端接口配合获取真实手机号
- 依赖华为账号服务（Account Kit）

**典型场景**：
- 用户注册：获取用户手机号完成账号注册
- 登录验证：使用手机号快速登录
- 身份认证：验证用户手机号身份
- 业务办理：需要手机号的必要业务场景（如物流配送、金融业务等）

## 使用场景

### 触发词
- "快速验证手机号"
- "获取手机号授权码"
- "手机号Button"
- "手机号验证Button"
- "FunctionalButton GET_PHONE_NUMBER"
- "手机号申请"

### 能做
- 创建快速验证手机号Button组件
- 配置按钮样式和文字标签
- 获取用户授权后的临时登录凭证
- 处理授权成功和失败的回调
- 提供完整的错误处理方案
- 提供服务端接口调用指引

### 绝不做
- 不直接获取真实手机号（需要服务端处理）
- 不绕过用户授权流程
- 不处理超出必要业务范围的手机号申请
- 不在用户拒绝授权后强制重新申请
- 不修改已授权的手机号
- 不处理其他类型的Button功能（如实时验证、选择头像等）

### 补充
- 必须符合《常见类型移动互联网应用程序必要个人信息范围规定》的使用要求
- 需要在服务端使用临时登录凭证换取真实手机号
- 建议在用户点击Button前说明用途和必要性
- 临时登录凭证（Authorization Code）时效5分钟，需及时处理
- 应用/元服务首次使用需要用户授权，授权成功后后续只验证授权手机号

## 调用规范和规则

### 输入约束
- **openType参数**：必须设置为`functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER`
- **label参数**：必须提供按钮展示文字（ResourceStr类型），建议使用"快速验证手机号"
- **controller参数**：必须设置`onGetPhoneNumber`回调函数
- **样式参数**：可选配置styleOption，包括尺寸、颜色、字体大小等
- **ButtonModifier**：可选使用ButtonModifier自定义按钮样式（从API版本5.1.0(18)开始）

### 执行约束
- **授权流程**：用户点击按钮后自动拉起授权页面，无需手动触发
- **回调时机**：用户完成授权或拒绝授权后触发回调函数
- **凭证时效**：临时登录凭证有效期5分钟，必须在时效内调用服务端接口
- **设备限制**：仅在支持设备上运行，其他设备返回801错误码
- **API版本**：从4.1.0(11)版本开始支持，元服务API从相同版本开始支持

### 内容约束
- **禁止操作**：不能在客户端直接获取真实手机号
- **禁止绕过**：不能绕过用户授权流程直接获取手机号
- **禁止强制**：不能在用户拒绝后强制重新申请授权
- **禁止修改**：不能修改已授权的手机号
- **禁止高危函数**：不能使用eval、exec等高危函数处理授权码
- **必要场景**：仅用于符合规定的必要业务场景

### 降级约束
- **用户拒绝授权**：记录拒绝状态，提供替代方案（如手动输入手机号）
- **设备不支持**：返回801错误码，提示设备不支持此功能
- **网络错误**：提示网络错误，建议检查网络后重试
- **凭证过期**：提示凭证已过期，需要重新获取
- **账号未登录**：引导用户先登录华为账号

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用场景符合《常见类型移动互联网应用程序必要个人信息范围规定》的要求
2. 确认设备类型支持快速验证手机号功能（Phone/Tablet/PC/2in1/TV/Car）
3. 确认API版本支持（4.1.0(11)及以上）
4. 确认应用已集成华为账号服务（Account Kit）
5. 确认用户已登录华为账号（如未登录，Button点击后会引导登录）

**参数准备**：
```typescript
// 导入必要模块
import { FunctionalButton, functionalButtonComponentManager } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 定义Button参数
const buttonParams: functionalButtonComponentManager.FunctionalButtonParams = {
  openType: functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER,
  label: '快速验证手机号',
  styleOption: {
    bgColor: functionalButtonComponentManager.ColorType.DEFAULT,
    size: functionalButtonComponentManager.SizeType.DEFAULT,
    plain: false,
    disabled: false,
    loading: false,
    hoverClass: functionalButtonComponentManager.HoverClassType.HOVER_CLASS,
    hoverStartTime: 0,
    hoverStayTime: 0,
    styleConfig: new functionalButtonComponentManager.ButtonConfig()
      .fontSize(20)
  }
};
```

> **ArkTS严格类型提示**：ArkTS启用严格模式（arkts-no-untyped-obj-literals），所有对象字面量必须对应显式声明的class或interface。服务端请求参数、响应体等结构务必先声明interface再使用，不要使用`object`或`any`作为参数类型。

### 步骤2：创建FunctionalButton组件

**示例代码**：
```typescript
import { FunctionalButton, functionalButtonComponentManager } from '@kit.ScenarioFusionKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct PhoneNumberButtonPage {
  @State authorizationCode: string = '';
  @State errorMessage: string = '';

  build() {
    Row() {
      Column() {
        FunctionalButton({
          params: {
            openType: functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER,
            label: '快速验证手机号',
            styleOption: {
              styleConfig: new functionalButtonComponentManager.ButtonConfig()
                .fontSize(20)
            },
          },
          controller: new functionalButtonComponentManager.FunctionalButtonController()
            .onGetPhoneNumber((err: BusinessError, data: functionalButtonComponentManager.GetPhoneNumberResult) => {
              if (err) {
                hilog.error(0x0000, 'PhoneNumberButton', 'Failed to get phone number, error: %{public}d %{public}s', err.code, err.message);
                this.errorMessage = `获取失败: ${err.message}`;
                return;
              }
              hilog.info(0x0000, 'PhoneNumberButton', 'succeeded in authenticating');
              this.authorizationCode = data.code!;
              this.errorMessage = '';
            })
        })
        
        if (this.authorizationCode) {
          Text(`授权码: ${this.authorizationCode}`)
            .fontSize(16)
            .margin({ top: 20 })
        }
        
        if (this.errorMessage) {
          Text(this.errorMessage)
            .fontSize(16)
            .fontColor(Color.Red)
            .margin({ top: 20 })
        }
      }
      .width('100%')
    }
    .height('100%')
  }
}
```

### 步骤3：处理授权码和错误

**授权码处理流程**：
```typescript
// 客户端获取授权码后的处理
import { BusinessError } from '@kit.BasicServicesKit';

.onGetPhoneNumber((err: BusinessError, data: functionalButtonComponentManager.GetPhoneNumberResult) => {
  if (err) {
    // 错误处理
    this.handleGetPhoneNumberError(err);
    return;
  }
  
  // 获取授权码
  const authorizationCode = data.code;
  if (!authorizationCode) {
    hilog.error(0x0000, 'PhoneNumberButton', 'Authorization code is null');
    this.errorMessage = '授权码获取失败';
    return;
  }
  
  // 记录授权码（注意：授权码有效期5分钟，需要立即发送到服务端）
  this.authorizationCode = authorizationCode;
  
  // 发送到服务端换取真实手机号
  this.sendAuthorizationCodeToServer(authorizationCode);
})
```

**错误处理代码**：
```typescript
handleGetPhoneNumberError(err: BusinessError): void {
  switch (err.code) {
    case 801:
      this.errorMessage = '设备不支持快速验证手机号功能';
      break;
    case 1001500001:
      this.errorMessage = '用户拒绝授权';
      break;
    case 1001500002:
      this.errorMessage = '授权码获取失败';
      break;
    case 1001500003:
      this.errorMessage = '账号服务异常';
      break;
    default:
      this.errorMessage = `未知错误: ${err.message}`;
  }
  hilog.error(0x0000, 'PhoneNumberButton', 'Error code: %{public}d, message: %{public}s', err.code, err.message);
}
```

### 步骤4：服务端接口调用

**服务端处理流程**：
```typescript
// 注意：以下代码仅为示意，实际需要服务端实现

// 先声明请求/响应体interface（ArkTS要求对象字面量必须对应显式声明的interface）
interface ServerRequest {
  authorizationCode: string;
  timestamp: number;
}

interface ServerResponseData {
  phoneNumber: string;
}

interface ServerResponse {
  success: boolean;
  data: ServerResponseData;
  message: string;
}

async sendAuthorizationCodeToServer(authorizationCode: string): Promise<void> {
  try {
    const requestParams: ServerRequest = {
      authorizationCode: authorizationCode,
      timestamp: Date.now()
    };
    // 发送授权码到服务端
    const response = await this.callServerApi('/api/getPhoneNumber', requestParams);
    
    if (response.success) {
      const phoneNumber = response.data.phoneNumber;
      hilog.info(0x0000, 'PhoneNumberButton', 'Phone number: %{public}s', phoneNumber);
      // 处理获取到的手机号
      this.processPhoneNumber(phoneNumber);
    } else {
      this.errorMessage = response.message || '服务端处理失败';
    }
  } catch (error) {
    hilog.error(0x0000, 'PhoneNumberButton', 'Server error: %{public}s', (error as Error).message);
    this.errorMessage = '服务端请求失败';
  }
}

// 服务端接口调用示意（实际需要根据服务端API调整）
async callServerApi(apiPath: string, params: ServerRequest): Promise<ServerResponse> {
  // 实际服务端调用逻辑
  // 参考服务端开发文档：account-get-phonenumber
  const data: ServerResponseData = { phoneNumber: '' };
  const response: ServerResponse = { success: false, data: data, message: '' };
  return response;
}
```

### 步骤5：降级处理

**用户拒绝授权的降级方案**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct PhoneNumberButtonPageWithFallback {
  @State showManualInput: boolean = false;
  @State manualPhoneNumber: string = '';

  build() {
    Column() {
      if (!this.showManualInput) {
        FunctionalButton({
          params: {
            openType: functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER,
            label: '快速验证手机号',
          },
          controller: new functionalButtonComponentManager.FunctionalButtonController()
            .onGetPhoneNumber((err: BusinessError, data: functionalButtonComponentManager.GetPhoneNumberResult) => {
              if (err && err.code === 1001500001) {
                // 用户拒绝授权，显示手动输入选项
                this.showManualInput = true;
                return;
              }
              // 正常处理...
            })
        })
      } else {
        // 降级方案：手动输入手机号
        Text('请手动输入手机号')
          .fontSize(16)
        
        TextInput({ placeholder: '请输入手机号' })
          .type(InputType.PhoneNumber)
          .onChange((value: string) => {
            this.manualPhoneNumber = value;
          })
        
        Button('提交')
          .onClick(() => {
            this.validateManualPhoneNumber(this.manualPhoneNumber);
          })
      }
    }
  }

  validateManualPhoneNumber(phoneNumber: string): void {
    // 手机号验证逻辑
    const phoneRegex = /^1[3-9]\d{9}$/;
    if (phoneRegex.test(phoneNumber)) {
      hilog.info(0x0000, 'PhoneNumberButton', 'Manual phone number validated: %{public}s', phoneNumber);
    } else {
      hilog.error(0x0000, 'PhoneNumberButton', 'Invalid phone number format');
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 801 | 设备不支持该功能 | 检查设备类型，仅支持Phone/Tablet/PC/2in1/TV/Car设备，其他设备不支持 |
| 1001500001 | 用户拒绝授权 | 提供替代方案（如手动输入手机号），不要强制重新申请 |
| 1001500002 | 授权码获取失败 | 检查账号服务是否正常，引导用户重新尝试 |
| 1001500003 | 账号服务异常 | 检查华为账号服务状态，引导用户检查账号登录状态 |
| 12300001 | 账号未登录 | 引导用户先登录华为账号 |
| 12300002 | 账号服务网络错误 | 检查网络连接，引导用户重试 |
| 12300003 | 账号服务内部错误 | 提示服务暂时不可用，稍后重试 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ScenarioFusionKit": "4.1.0(11)及以上",
    "@kit.PerformanceAnalysisKit": "4.1.0(11)及以上",
    "@kit.BasicServicesKit": "4.1.0(11)及以上"
  }
}
```

### 环境要求
- **HarmonyOS版本**：4.1.0(11)及以上
- **API版本**：4.1.0(11)及以上（可在API 24 / SDK 6.1.1(24)下编译通过）
- **模型约束**：仅可在Stage模型下使用
- **设备类型**：Phone、Tablet、PC/2in1设备（从5.1.0(18)开始支持TV设备，从26.0.0开始支持Car设备）
- **系统能力**：SystemCapability.AtomicserviceComponent.UIComponent
- **账号服务**：需要集成Account Kit

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.ScenarioFusionKit' or its corresponding type declarations
```
**解决方法**：
- 检查HarmonyOS SDK版本是否为4.1.0(11)及以上
- 确认项目配置正确，SDK路径正确
- 使用DevEco Studio更新SDK到最新版本

**问题2：类型错误**
```
Property 'OpenType' does not exist on type 'functionalButtonComponentManager'
```
**解决方法**：
- 检查导入语句是否正确：`import { functionalButtonComponentManager } from '@kit.ScenarioFusionKit';`
- 确认API版本支持OpenType枚举（需要4.1.0(11)及以上）

**问题3：Stage模型约束错误**
```
This interface can only be used in Stage model
```
**解决方法**：
- 确认项目使用Stage模型（FA模型不支持此API）
- 在module.json5中配置正确的模型类型

**问题4：ButtonConfig未定义**
```
Cannot find name 'ButtonConfig'
```
**解决方法**：
- ButtonConfig需要通过`new functionalButtonComponentManager.ButtonConfig()`创建
- 确认导入完整：`import { FunctionalButton, functionalButtonComponentManager } from '@kit.ScenarioFusionKit';`

**问题5：对象字面量未显式声明类型（arkts-no-untyped-obj-literals）**
```
error: Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)
```
**解决方法**：
- ArkTS严格模式要求所有对象字面量必须对应显式声明的class或interface
- 服务端请求/响应参数需先声明interface，例如：
  ```typescript
  interface ServerRequest { authorizationCode: string; timestamp: number; }
  interface ServerResponse { success: boolean; data: ServerData; message: string; }
  ```
- 不要使用`object`、`any`作为函数参数类型，改为具体的interface
- 对象字面量赋值时显式标注类型：`const params: ServerRequest = { ... };`
- `Promise.resolve/reject`中的字面量也要显式类型：`const response: ServerResponse = {...}; resolve(response);`

**问题6：回调err类型未声明**
```
error: Property 'code' does not exist on type 'Error' / Need type annotation
```
**解决方法**：
- `onGetPhoneNumber`回调的`err`参数必须声明为`BusinessError`（来自`@kit.BasicServicesKit`），而非`Error`
- `data`参数声明为`functionalButtonComponentManager.GetPhoneNumberResult`
- 完整签名：`.onGetPhoneNumber((err: BusinessError, data: functionalButtonComponentManager.GetPhoneNumberResult) => {...})`

## 常见问题与解决方法

### Q1：用户拒绝授权后如何处理？
**原因**：用户选择拒绝授权手机号
**解决方法**：
- 不要强制重新申请授权
- 提供替代方案（如手动输入手机号）
- 记录用户拒绝状态，避免频繁打扰
- 说明手机号用途和必要性

### Q2：授权码过期怎么办？
**原因**：临时登录凭证有效期仅5分钟
**解决方法**：
- 获取授权码后立即发送到服务端
- 在服务端及时处理授权码换取真实手机号
- 如果过期，引导用户重新点击Button获取新授权码

### Q3：如何在服务端换取真实手机号？
**原因**：客户端仅获取临时登录凭证，真实手机号需服务端处理
**解决方法**：
- 将授权码发送到服务端
- 服务端调用华为账号服务接口获取真实手机号
- 参考服务端开发文档：account-get-phonenumber
- 确保服务端接口安全性

### Q4：Button样式如何自定义？
**原因**：需要调整Button外观以匹配应用设计
**解决方法**：
- 使用styleOption配置基本样式（尺寸、颜色、字体等）
- 使用ButtonModifier自定义高级样式（从5.1.0(18)开始）
- 使用styleConfig配置字体大小、颜色等
- 参考示例：scenario-fusion-functionalbuttoncomponentmanager.md

### Q5：如何判断设备是否支持？
**原因**：不同设备类型支持情况不同
**解决方法**：
- 检查设备类型：Phone/Tablet/PC/2in1/TV/Car支持
- 其他设备会返回801错误码
- 在回调中处理错误码801的情况
- 提供设备不支持的提示信息

### Q6：应用首次使用和后续使用的区别？
**原因**：授权机制有差异
**解决方法**：
- 首次使用：用户需要选择授权手机号
- 后续使用：仅验证已授权手机号，不可修改
- 如果需要更换手机号，引导用户到华为账号设置修改

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "authorizationCode": "临时登录凭证（Authorization Code）",
  "message": "用户授权成功",
  "apiUsed": [
    "FunctionalButton",
    "functionalButtonComponentManager.OpenType.GET_PHONE_NUMBER",
    "functionalButtonComponentManager.FunctionalButtonController",
    "onGetPhoneNumber"
  ],
  "nextStep": "将授权码发送到服务端换取真实手机号",
  "authorizationCodeExpiry": "5分钟有效期"
}
```

## 参考文档

- [API开发指南 - 快速验证手机号Button](references/api-guide.md)
- [API参考 - FunctionalButton组件](references/api-reference-functionalbutton.md)
- [API参考 - functionalButtonComponentManager管理模块](references/api-reference-functionalbuttoncomponentmanager.md)
- [常见类型移动互联网应用程序必要个人信息范围规定](http://www.cac.gov.cn/2021-03/22/c_1617990997054277.htm)

## 完整示例代码

- [ArkTS完整示例 - 快速验证手机号Button](assets/example_getphonenumber.ets)
- [ArkTS完整示例 - 带降级方案的手机号验证](assets/example_getphonenumber_with_fallback.ets)
