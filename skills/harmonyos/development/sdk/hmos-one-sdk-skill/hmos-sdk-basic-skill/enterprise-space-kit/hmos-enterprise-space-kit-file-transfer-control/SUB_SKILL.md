---
name: hmos-enterprise-space-kit-file-transfer-control
description: 配置空间互传单双通策略、设置和获取审批信息，支持文件外发管控和审批流程管理，适用于企业空间文件传输安全管控场景
---

# 文件外发管控技能

## 功能描述

本技能提供企业空间文件外发管控能力，支持配置空间互传单双通策略、设置和获取审批信息。主要功能包括：

- **空间互传策略配置**：通过设置单通或双通策略，灵活配置应用文件在个人空间与企业空间间的外发权限
- **审批流程管理**：支持设置审批信息、获取审批状态，实现文件外发的审批流程管控
- **安全检测配置**：支持配置病毒检测、资产检测等安全检测规则，确保文件传输安全

**API版本要求**：6.0.0(20)及以上版本

## 使用场景

### 触发词
- "文件外发管控"
- "空间互传策略"
- "单双通配置"
- "审批信息设置"
- "审批信息获取"
- "企业空间文件传输"
- "Enterprise Space Kit文件传输"

### 能做
- 配置空间互传单双通策略（policyPush）
- 设置文件外发审批信息（setAuditInfo）
- 获取文件外发审批信息（getAuditInfo）
- 配置病毒检测、资产检测等安全检测规则
- 配置审批点信息

### 绝不做
- 不处理非企业空间相关的文件传输
- 不执行实际的文件传输操作
- 不处理个人空间内部的文件管理
- 不支持API版本6.0.0(20)以下的功能调用

### 补充
- 需要企业安全管控类MDM应用权限
- 需要申请`ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT`或`ohos.permission.FILE_TRANSFER_OPERATION`权限
- 单通模式：仅允许个人空间向企业空间发送文件，禁止反向传输
- 双通模式：允许个人空间与企业空间双向互发文件

## 调用规范和规则

### 输入约束
- **transactionNum**：传输编号，必须为19位数字字符串，不能为空字符串
- **auditId**：审批ID，通常为9位数字字符串，不能为空字符串
- **policyContext**：策略配置JSON字符串，必须符合JSON格式规范
- **status**：审批状态，只能为"1"(等待审批)、"2"(取消审批)、"3"(拒绝审批)、"4"(同意审批)
- **time**：审批时间戳，以ms为单位的整型数值

### 执行约束
- API调用频次：建议间隔100ms以上，避免频繁调用
- 策略配置复杂度：policyContext参数可能较大，注意字符串长度限制
- 审批信息设置后需验证返回值，确保设置成功

### 内容约束
- 禁止使用空的transactionNum或auditId参数
- 禁止传入非法的status值
- 禁止在policyContext中使用无效的JSON格式
- 禁止使用未授权的bundle_name或ability_name

### 降级约束
- **权限不足**：提示用户申请相应权限`ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT`
- **参数错误**：检查参数格式，确保transactionNum为19位数字、auditId为9位数字
- **系统异常**：捕获错误码1020300001，建议稍后重试或联系系统管理员
- **传输编号不存在**：检查数据库中是否存在对应的传输编号

## 调用流程和步骤

### 步骤1：权限申请和模块导入

**前置校验**：
1. 确认应用为企业安全管控类MDM应用
2. 确认已申请`ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT`或`ohos.permission.FILE_TRANSFER_OPERATION`权限
3. 确认API版本不低于6.0.0(20)

**模块导入**：
```typescript
import { fileTransfer } from '@kit.EnterpriseSpaceKit';
```

### 步骤2：配置空间互传单双通策略

**功能说明**：配置企业空间接收和外发文件的权限策略

**示例代码**：
```typescript
import { fileTransfer } from '@kit.EnterpriseSpaceKit';

@Entry()
@Component
struct FileTransferPolicy {
  policyPush() {
    const policyContext: string = JSON.stringify({
      config: {
        inEnable: "1", // 允许企业空间接收文件
        incoming_check: {
          data_list: [
            {
              check_point: "VirusCheck",
              check_point_name: "VirusCheck_in",
              check_sequence: "Serial",
              order: "0",
              allow: "VirusCheck.result == 0",
              forbidden: "VirusCheck.result == 1"
            }
          ]
        },
        outEnable: "1", // 允许企业空间外发文件
        outgoing_check: {
          data_list: [
            {
              check_point: "SecurityCheck",
              check_point_name: "SecurityCheck_out",
              check_sequence: "Serial",
              order: "0",
              allow: "SecurityCheck.Result == 3 or SecurityCheck.Result == 4",
              approval: "SecurityCheck.Result == 10",
              forbidden: "SecurityCheck.Result == 0 or SecurityCheck.Result == 1"
            }
          ]
        },
        checkpoint_config: {
          data_list: [
            {
              check_point_name: "SecurityCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "2",
              type: "2"
            },
            {
              check_point_name: "VirusCheck",
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestScanAbility",
              func_code: "3",
              type: "1"
            }
          ]
        },
        approvalpoint_config: {
          data_list: [
            {
              bundle_name: "com.example.enterprisespacekit_samplecode_clientdemo_arkts",
              ability_name: "TestApprovalAbility"
            }
          ]
        }
      }
    });

    try {
      fileTransfer.policyPush(policyContext);
      console.info('Succeeded in pushing policy');
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to push policy. Code: ${error.message}`);
      
      // 错误处理
      if (error.message.includes('201')) {
        console.error('Permission denied. Please apply for required permission.');
      } else if (error.message.includes('1020300001')) {
        console.error('System service exception. Please retry later.');
      } else if (error.message.includes('1020300002')) {
        console.error('Parameter error. Please check policyContext format.');
      }
    }
  }

  build() {
    Column() {
      Button('配置空间互传策略')
        .width(200)
        .height(50)
        .onClick(() => {
          this.policyPush();
        });
    }
  }
}
```

### 步骤3：设置审批信息

**功能说明**：设置文件外发的审批信息，记录审批状态

**示例代码**：
```typescript
import { fileTransfer } from '@kit.EnterpriseSpaceKit';

@Entry
@Component
struct AuditInfoManager {
  setAuditInfo() {
    const transactionNum: string = '1234567890123456789'; // 19位传输编号，需在数据库中实际存在
    const info: fileTransfer.AuditInfo = {
      auditId: '123456789', // 9位审批ID
      userId: '100',
      userName: 'test_user',
      time: Date.now(),
      comments: 'Waiting approval',
      status: '1' // 1:等待审批, 2:取消审批, 3:拒绝审批, 4:同意审批
    };

    try {
      const ret: number = fileTransfer.setAuditInfo(transactionNum, info);
      if (ret === 0) {
        console.info('Succeeded in setting audit info');
      } else {
        console.warn('Setting audit info returned non-zero value:', ret);
      }
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to set audit info. Code: ${error.message}`);
      
      // 参数校验
      if (!transactionNum || transactionNum.length !== 19) {
        console.error('Invalid transactionNum. Must be 19-digit string.');
      }
      if (!info.auditId || info.auditId.length !== 9) {
        console.error('Invalid auditId. Must be 9-digit string.');
      }
    }
  }

  build() {
    Column() {
      Button('设置审批信息')
        .width(200)
        .height(50)
        .onClick(() => {
          this.setAuditInfo();
        });
    }
  }
}
```

### 步骤4：获取审批信息

**功能说明**：根据传输编号获取审批信息

**示例代码**：
```typescript
import { fileTransfer } from '@kit.EnterpriseSpaceKit';

@Entry
@Component
struct AuditInfoQuery {
  getAuditInfo() {
    const transactionNum: string = '1234567890123456789';

    try {
      const auditInfo: fileTransfer.AuditInfo = fileTransfer.getAuditInfo(transactionNum);
      console.info('Succeeded in getting audit info:', JSON.stringify(auditInfo));
      
      // 检查审批状态
      if (auditInfo.status === '4') {
        console.info('Audit approved. Ready to proceed.');
      } else if (auditInfo.status === '3') {
        console.warn('Audit rejected. File transfer denied.');
      } else if (auditInfo.status === '1') {
        console.info('Audit pending. Waiting for approval.');
      }
      
      return auditInfo;
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to get audit info. Code: ${error.message}`);
      
      // 降级处理：记录日志并返回null
      return null;
    }
  }

  build() {
    Column() {
      Button('获取审批信息')
        .width(200)
        .height(50)
        .onClick(() => {
          const info = this.getAuditInfo();
        });
    }
  }
}
```

### 步骤5：错误处理和降级

**统一错误处理**：
```typescript
import { fileTransfer } from '@kit.EnterpriseSpaceKit';

class FileTransferErrorHandler {
  static handleError(err: Error, operation: string): void {
    console.error(`[${operation}] Error:`, err.message);
    
    // 解析错误码
    if (err.message.includes('201')) {
      console.error('Permission denied. Required permission: ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT');
      // 提示用户申请权限
    } else if (err.message.includes('1020300001')) {
      console.error('System service exception. Suggest retry or contact admin.');
      // 建议重试或联系管理员
    } else if (err.message.includes('1020300002')) {
      console.error('Parameter error. Check parameter format and value.');
      // 检查参数格式
    } else {
      console.error('Unknown error. Contact support team.');
    }
  }
}
```

## 错误码说明

| 错误码ID | 错误信息 | 说明 | 解决方法 |
|---------|---------|------|---------|
| 201 | the application does not have permission to call this function. | 权限不足 | 申请`ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT`或`ohos.permission.FILE_TRANSFER_OPERATION`权限 |
| 1020300001 | System service exception. | 系统服务异常 | 检查系统状态，稍后重试，或联系系统管理员 |
| 1020300002 | Parameter error. | 参数错误 | 检查参数格式：transactionNum必须为19位数字字符串，auditId必须为9位数字字符串，policyContext必须为有效JSON |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.EnterpriseSpaceKit": "^6.0.0"
  }
}
```

### 环境要求
- HarmonyOS API版本：6.0.0(20)及以上
- 应用类型：企业安全管控类MDM应用
- 权限要求：`ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT`或`ohos.permission.FILE_TRANSFER_OPERATION`

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.EnterpriseSpaceKit'
```
**解决方法**：确保HarmonyOS SDK版本不低于6.0.0(20)，并在`oh-package.json5`中添加依赖声明

**问题2：权限声明缺失**
```
Error: Permission denied
```
**解决方法**：在`module.json5`中添加权限声明：
```json
{
  "requestPermissions": [
    {
      "name": "ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT"
    }
  ]
}
```

**问题3：参数类型错误**
```
Error: Parameter error
```
**解决方法**：检查参数类型，确保transactionNum为string类型且长度为19位，auditId为string类型且长度为9位

## 常见问题与解决方法

### Q1：设置审批信息后返回值不为0怎么办？
**原因**：返回值为0表示成功，非0表示设置失败
**解决方法**：
- 检查transactionNum是否在数据库中实际存在
- 检查auditId是否已被使用
- 查看错误日志，根据错误码进行相应处理

### Q2：获取审批信息时抛出异常怎么办？
**原因**：传输编号不存在或参数格式错误
**解决方法**：
- 确认transactionNum为19位数字字符串
- 确认数据库中存在该传输编号
- 使用try-catch捕获异常并进行降级处理

### Q3：配置策略后不生效怎么办？
**原因**：策略配置格式错误或权限不足
**解决方法**：
- 检查policyContext的JSON格式是否正确
- 确认已申请相应权限
- 检查checkpoint_config中的bundle_name和ability_name是否有效

### Q4：如何判断审批状态？
**原因**：审批状态有4种取值
**解决方法**：
- status为"1"：等待审批
- status为"2"：取消审批
- status为"3"：拒绝审批
- status为"4"：同意审批

### Q5：单通模式和双通模式的区别？
**原因**：两种模式对应不同的文件传输权限
**解决方法**：
- 单通模式：inEnable为"1"，outEnable为"0"，仅允许个人空间向企业空间发送文件
- 双通模式：inEnable为"1"，outEnable为"1"，允许个人空间与企业空间双向互发文件

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "file_transfer_control",
  "apiUsed": [
    "fileTransfer.policyPush",
    "fileTransfer.setAuditInfo",
    "fileTransfer.getAuditInfo"
  ],
  "permission": "ohos.permission.ENTERPRISE_FILE_TRANSFER_AUDIT_POLICY_MANAGEMENT",
  "apiVersion": "6.0.0(20)",
  "result": {
    "policyConfigured": true,
    "auditInfoSet": true,
    "auditInfoRetrieved": true
  }
}
```

## 参考文档

- [文件外发管控开发指南](references/enterprisespace-file-transfer-control.md)
- [空间数据传输API参考](references/enterprisespace-spacedatatransfer.md)

## 完整示例代码

- [ArkTS示例代码-策略配置](assets/file_transfer_policy.ets)
- [ArkTS示例代码-审批管理](assets/audit_info_manager.ets)
