---
name: hmos-contacts-kit-contacts-addcontactviaui
description: 通过picker UI界面管理联系人信息，支持新建联系人和保存至已有联系人两个场景，适用于需要用户交互的联系人管理场景
---

# 使用picker管理联系人技能

## 功能描述

本技能提供通过picker UI界面管理联系人的能力，包括两个核心功能场景：

1. **新建联系人**：通过addContactViaUI接口打开新建联系人UI界面，用户可在界面中填写并新建联系人
2. **保存至已有联系人**：通过saveToExistingContactViaUI接口打开联系人选择UI界面，将信息保存至已有联系人

该技能通过系统提供的UI界面，简化了联系人管理流程，用户可以直接在界面中编辑和确认联系人信息，适用于需要用户交互确认的联系人添加和更新场景。

## 使用场景

### 触发词
- "新建联系人UI"
- "添加联系人picker"
- "打开联系人添加界面"
- "保存到已有联系人"
- "更新联系人UI"
- "联系人picker"
- "添加联系人via UI"

### 能做
- 打开新建联系人UI界面，用户填写信息后创建联系人
- 打开联系人选择UI界面，将信息保存至已有联系人
- 提供联系人基本信息（姓名、电话号码等）作为预设值
- 异步处理联系人操作结果
- 处理用户取消操作的场景

### 绝不做
- 不绕过UI界面直接添加联系人（如需直接添加请使用addContact接口）
- 不处理批量联系人添加（picker仅支持单个联系人）
- 不在后台静默添加联系人（必须用户确认）
- 不处理联系人删除或查询操作
- 不替代完整的联系人管理系统

### 补充
- 该技能仅适用于需要用户交互确认的场景
- 两个API从API version 15开始支持
- 需要在UI组件中获取context
- 用户可以在UI界面中修改预设的联系人信息

## 调用规范和规则

### 输入约束
- context参数：必须提供UIAbilityContext，通过getUIContext().getHostContext()获取
- contact参数：必须符合Contact类型定义
  - 新建联系人：name和phoneNumbers建议填写
  - 保存至已有联系人：id必填，建议填写name和phoneNumbers
- phoneNumber格式：建议使用标准电话号码格式
- fullName长度：建议不超过100字符

### 执行约束
- 最大耗时：UI交互时长由用户决定，建议设置超时提醒
- API调用频次：无限制，但建议避免短时间内多次调用
- 必须在UI组件中调用
- 必须等待Promise返回结果

### 内容约束
- 禁止生成绕过UI直接添加联系人的代码
- 禁止使用高危函数（如eval、exec等）
- 禁止硬编码敏感信息（如真实电话号码）
- 必须处理用户取消操作（错误码16700103）
- 必须处理参数错误（错误码401）

### 降级约束
- 用户取消：正常处理，返回用户取消提示
- 参数错误：提示用户检查输入参数
- 系统能力不支持：提示用户设备不支持此功能
- UI界面无法打开：提示用户稍后重试或使用其他方式

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用已导入必要的Kit（@kit.ContactsKit、@kit.AbilityKit、@kit.BasicServicesKit）
2. 确认当前处于UI组件上下文中
3. 确认已准备好联系人基本信息

**参数准备**：
```typescript
// 新建联系人参数准备
let contactInfo: contact.Contact = {
  name: {
    fullName: '联系人姓名'
  },
  phoneNumbers: [{
    phoneNumber: '电话号码'
  }]
};

// 保存至已有联系人参数准备
let contactInfo: contact.Contact = {
  id: 已有联系人id,  // 必填，需先通过selectContacts获取
  name: {
    fullName: '更新后的姓名'
  },
  phoneNumbers: [{
    phoneNumber: '更新的电话号码'
  }]
};
```

### 步骤2：获取Context

**示例代码**：
```typescript
import { common } from '@kit.AbilityKit';

// 在UI组件中获取context
let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
```

### 步骤3：调用API

**新建联系人示例**：
```typescript
import { contact } from '@kit.ContactsKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function addContactViaPicker(context: common.UIAbilityContext, contactInfo: contact.Contact): Promise<number> {
  try {
    const promise = contact.addContactViaUI(context, contactInfo);
    const contactId = await promise;
    console.info(`Succeeded in add Contact via UI. Contact ID: ${contactId}`);
    return contactId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to add Contact via UI. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

**保存至已有联系人示例**：
```typescript
import { contact } from '@kit.ContactsKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function saveToExistingContactViaPicker(context: common.UIAbilityContext, contactInfo: contact.Contact): Promise<number> {
  try {
    const promise = contact.saveToExistingContactViaUI(context, contactInfo);
    const contactId = await promise;
    console.info(`Succeeded in save to existing Contact via UI. Contact ID: ${contactId}`);
    return contactId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to save to existing Contact via UI. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

### 步骤4：错误处理

```typescript
try {
  const contactId = await addContactViaPicker(context, contactInfo);
  // 成功处理逻辑
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 401:
      console.error('参数错误，请检查联系人信息格式');
      break;
    case 801:
      console.error('系统能力不支持，请检查设备是否支持此功能');
      break;
    case 16700001:
      console.error('通用错误，请稍后重试');
      break;
    case 16700102:
      console.error('设置联系人数据失败，请检查数据格式');
      break;
    case 16700103:
      console.error('用户取消操作');
      break;
    case 16700101:
      console.error('获取联系人数据失败');
      break;
    default:
      console.error(`未知错误: ${err.message}`);
  }
}
```

### 步骤5：降级处理

```typescript
async function handleContactOperationFallback(context: common.UIAbilityContext, contactInfo: contact.Contact): Promise<void> {
  try {
    // 尝试使用picker UI
    const contactId = await contact.addContactViaUI(context, contactInfo);
    console.info('通过UI成功添加联系人');
  } catch (error) {
    const err = error as BusinessError;
    if (err.code === 16700103) {
      // 用户取消，正常处理
      console.info('用户取消了添加联系人操作');
    } else {
      // 其他错误，提供替代方案
      console.warn('UI方式失败，建议使用直接添加方式');
      // 可以引导用户使用addContact接口（需要权限）
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。必填参数未指定或参数格式不正确 | 检查context和contact参数是否正确，确保contact包含必要的字段 |
| 801 | 系统能力名称未找到 | 检查设备是否支持SystemCapability.Applications.Contacts，确认API version >= 15 |
| 16700001 | 通用错误 | 系统内部错误，建议稍后重试或联系系统管理员 |
| 16700101 | 获取联系人数据失败 | 检查联系人id是否存在，确保联系人数据可访问 |
| 16700102 | 设置联系人数据失败 | 检查联系人数据格式是否正确，确保必填字段已填写 |
| 16700103 | 用户取消 | 用户在UI界面取消操作，属于正常行为，无需特殊处理 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ContactsKit": "API version 15+",
    "@kit.AbilityKit": "API version 15+",
    "@kit.BasicServicesKit": "API version 15+"
  }
}
```

### 环境要求
- HarmonyOS API version: 最低15
- 系统能力: SystemCapability.Applications.Contacts
- 运行环境: 必须在UIAbility组件中调用

### 常见编译问题

**问题1：导入模块错误**
```
Error: Cannot find module '@kit.ContactsKit'
```
**解决方法**：确保项目支持API version 15+，检查build-profile.json5中的compileSdkVersion

**问题2：Context获取失败**
```
Error: Cannot read property 'getHostContext' of undefined
```
**解决方法**：确保在UI组件中调用，使用this.getUIContext().getHostContext()获取context

**问题3：类型定义错误**
```
Error: Property 'fullName' does not exist on type 'Name'
```
**解决方法**：检查Contact类型定义，确保使用正确的字段名

## 常见问题与解决方法

### Q1：如何获取已有联系人id？
**原因**：saveToExistingContactViaUI需要已有联系人的id作为参数
**解决方法**：
- 使用contact.selectContacts()接口让用户选择联系人
- 使用contact.queryContacts()接口查询联系人列表
- 参考[选择联系人](references/js-apis-contact.md)接口文档

### Q2：用户取消操作如何处理？
**原因**：用户可能在UI界面取消添加联系人操作，返回错误码16700103
**解决方法**：
- 将16700103视为正常操作，不作为错误处理
- 提示用户"已取消添加联系人"
- 不抛出异常，正常返回或继续其他流程

### Q3：phoneNumber格式有什么要求？
**原因**：电话号码格式不规范可能导致添加失败
**解决方法**：
- 使用标准格式：国家代码+号码，如"+86138xxxxxxxx"
- 或使用本地格式："138xxxxxxxx"
- 避免使用特殊字符或空格

### Q4：可以批量添加联系人吗？
**原因**：picker UI界面仅支持单个联系人操作
**解决方法**：
- 需要批量添加时，循环调用addContactViaUI
- 或使用contact.addContact()接口直接添加（需要WRITE_CONTACTS权限）
- 或引导用户使用系统通讯录批量导入功能

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success|failed|cancelled",
  "contactId": "返回的联系人id（number类型）",
  "operation": "add|save",
  "message": "操作结果说明",
  "apiUsed": [
    "contact.addContactViaUI 或 contact.saveToExistingContactViaUI"
  ]
}
```

**状态说明**：
- success: 成功添加或保存联系人
- failed: 操作失败，检查错误码
- cancelled: 用户取消操作（错误码16700103）

## 参考文档

- [API开发指南 - 使用picker管理联系人](references/contacts-addcontactviaui.md)
- [API参考说明 - js-apis-contact](references/js-apis-contact.md)
- [Contacts错误码](references/errorcode-contacts.md)

## 完整示例代码

- [新建联系人完整示例](assets/add_contact_via_ui.ets)
- [保存至已有联系人完整示例](assets/save_to_existing_contact_via_ui.ets)
