---
name: hmos-health-service-kit-healthsequence-manage
description: 管理健康记录数据,支持保存、查询、删除健康记录,包括睡眠记录等,需要数据源和用户权限,适用于运动健康应用场景
---

# 健康记录管理技能

## 功能描述

本技能提供HarmonyOS健康记录数据的完整管理能力,包括健康记录的保存、查询和删除功能。健康记录包含基本信息(起止时间、数据类型、字段值等)和明细数据,每条健康记录需要关联数据源。

支持的健康记录类型:
- 夜间睡眠记录(sleepRecord)
- 零星小睡记录(sleepNapRecord)

## 使用场景

### 触发词
- "保存健康记录"
- "查询健康记录"
- "删除健康记录"
- "管理睡眠数据"
- "保存睡眠记录"
- "查询睡眠数据"
- "删除睡眠数据"

### 能做
- 保存单个或批量健康记录数据
- 按数据类型、时间范围等条件查询健康记录
- 删除指定的健康记录或按条件批量删除
- 支持查询和保存健康记录的明细数据
- 处理睡眠记录等健康数据的完整生命周期

### 绝不做
- 不处理锻炼记录数据(使用锻炼记录管理技能)
- 不处理数据采样点数据(使用数据采样点管理技能)
- 不管理数据源(使用数据源管理技能)
- 不处理用户授权(使用用户授权技能)
- 不在未初始化healthStore的情况下直接调用API
- 不在未获取用户权限的情况下操作健康数据

### 补充
- 必须先完成初始化(init)才能调用其他API
- 必须先获取用户授权才能操作对应数据类型
- 每条健康记录必须关联有效的数据源(dataSourceId)
- 查询时间跨度最大为31天
- 仅支持Phone/Tablet设备,Wearable设备返回错误码1002700001

## 调用规范和规则

### 输入约束
- 时间戳格式: Unix时间戳(毫秒),取值范围(0, ∞)
- 本地日期格式: 'MM/DD/YYYY'
- 时区格式: '+0800'
- dataSourceId长度: <256字节
- 查询时间跨度: ≤31天
- 查询条数(count): [1, ∞)

### 执行约束
- 必须先调用init方法初始化healthStore
- 必须先申请并获取用户授权
- 必须先创建或获取有效的dataSourceId
- 每条健康记录必须包含完整的必填字段
- 使用try-catch捕获所有异步操作异常
- API调用采用Promise异步方式

### 内容约束
- 禁止使用虚假或不存在的API
- 禁止猜测API参数类型和取值
- 禁止忽略错误码处理
- 禁止在代码中硬编码敏感信息(如dataSourceId)
- 禁止跳过权限校验直接调用API

### 降级约束
- 初始化失败: 提示用户检查应用权限和网络连接
- 权限未授权: 引导用户进行授权操作
- 数据源不存在: 先创建数据源再保存数据
- 网络错误(1002701001): 提示用户检查网络连接
- 账号错误(1002702001/1002702002): 提示用户登录华为账号
- 用户隐私未同意(1002703001): 提示用户同意隐私协议
- Wearable设备不支持: 提示用户该设备不支持此功能

## 调用流程和步骤

### 步骤1: 准备阶段

**前置校验**:
1. 检查是否已完成[申请运动健康服务](references/health-apply.md)与[配置Client ID](references/health-configuration-client-id.md)
2. 检查是否已调用[init](references/health-api-healthstore.md)方法初始化healthStore
3. 检查是否已通过[用户授权](references/health-add-permissions.md)获取相应数据类型权限
4. 检查是否已获取有效的dataSourceId(参考[管理数据源](references/health-datasource-manage.md))

**参数准备**:
```typescript
import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤2: 保存健康记录

**示例代码**:
```typescript
async function saveHealthSequence(dataSourceId: string): Promise<void> {
  try {
    const healthSequence: healthStore.healthSequenceHelper.sleepRecord.Model = {
      summaries: {
        fallAsleepTime: 1695740400000, // 2023-09-26 23:00:00
        wakeupTime: 1695769200000, // 2023-09-27 7:00:00
        sleepScore: 80,
        wakeCount: 2,
        sleepType: 1,
        shallowDuration: 14400,
        deepDuration: 7200,
        dreamDuration: 7200,
        wakeDuration: 0,
        duration: 28800
      },
      dataType: healthStore.healthSequenceHelper.sleepRecord.DATA_TYPE,
      dataSourceId: dataSourceId, // 从insertDataSource返回或readDataSource获取
      localDate: '09/26/2023',
      startTime: 1695740400000,
      endTime: 1695769200000,
      timeZone: '+0800',
      modifiedTime: 1695769200000,
      details: {
        sleepSegment: [
          {
            startTime: 1695740400000,
            endTime: 1695747600000,
            sleepStatus: 2
          },
          {
            startTime: 1695747600000,
            endTime: 1695754800000,
            sleepStatus: 1
          },
          {
            startTime: 1695754800000,
            endTime: 1695762000000,
            sleepStatus: 3
          },
          {
            startTime: 1695762000000,
            endTime: 1695769200000,
            sleepStatus: 2
          }
        ]
      }
    };
    
    await healthStore.saveData(healthSequence);
    hilog.info(0x0000, 'testTag', 'Succeeded in saving health sequence data.');
  } catch (err) {
    hilog.error(0x0000, 'testTag', `Failed to save data. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

### 步骤3: 查询健康记录

**示例代码**:
```typescript
async function readHealthSequence(): Promise<healthStore.healthSequenceHelper.sleepRecord.Model[]> {
  try {
    const healthSequenceReadRequest: healthStore.HealthSequenceReadRequest = {
      healthSequenceDataType: healthStore.healthSequenceHelper.sleepRecord.DATA_TYPE,
      startTime: 1695740400000,
      endTime: 1695769200000,
      readOptions: {
        withDetails: true // 查询包含明细数据
      }
    };
    
    const healthSequences = await healthStore.readData(healthSequenceReadRequest);
    hilog.info(0x0000, 'testTag', 'Succeeded in reading health sequence data.');
    
    healthSequences.forEach((healthSequence) => {
      hilog.info(0x0000, 'testTag', `Start time: ${healthSequence.startTime}`);
      hilog.info(0x0000, 'testTag', `End time: ${healthSequence.endTime}`);
      Object.keys(healthSequence.summaries).forEach((key) => {
        hilog.info(0x0000, 'testTag', `Summaries ${key}: ${healthSequence.summaries[key]}`);
      });
    });
    
    return healthSequences;
  } catch (err) {
    hilog.error(0x0000, 'testTag', `Failed to read data. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

### 步骤4: 删除指定的健康记录

**示例代码**:
```typescript
async function deleteHealthSequenceByObject(healthSequences: healthStore.HealthSequence[]): Promise<void> {
  try {
    for (let index = 0; index < healthSequences.length; index++) {
      const healthSequence = healthSequences[index];
      await healthStore.deleteData(healthSequence);
    }
    hilog.info(0x0000, 'testTag', 'Succeeded in deleting health sequence data by object.');
  } catch (err) {
    hilog.error(0x0000, 'testTag', `Failed to delete data. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

### 步骤5: 根据请求删除健康记录

**示例代码**:
```typescript
async function deleteHealthSequenceByRequest(): Promise<void> {
  try {
    const healthSequenceDeleteRequest: healthStore.HealthSequenceDeleteRequest = {
      healthSequenceDataType: healthStore.healthSequenceHelper.sleepRecord.DATA_TYPE,
      startTime: 1695740400000,
      endTime: 1695769200000
    };
    
    await healthStore.deleteData(healthSequenceDeleteRequest);
    hilog.info(0x0000, 'testTag', 'Succeeded in deleting health sequence data by request.');
  } catch (err) {
    hilog.error(0x0000, 'testTag', `Failed to delete data. Code: ${err.code}, message: ${err.message}`);
    throw err;
  }
}
```

### 步骤6: 错误处理

```typescript
function handleHealthSequenceError(error: any): void {
  switch (error.code) {
    case 201:
      hilog.error(0x0000, 'testTag', 'Permission verification failed. Check user authorization.');
      break;
    case 401:
      hilog.error(0x0000, 'testTag', 'Parameter error. Check mandatory parameters and types.');
      break;
    case 1002700001:
      hilog.error(0x0000, 'testTag', 'System internal error or device not supported.');
      break;
    case 1002700002:
      hilog.error(0x0000, 'testTag', 'Database processing error.');
      break;
    case 1002701001:
      hilog.error(0x0000, 'testTag', 'Network error. Check network connection.');
      break;
    case 1002702001:
      hilog.error(0x0000, 'testTag', 'Account error. User not logged in with HUAWEI ID.');
      break;
    case 1002702002:
      hilog.error(0x0000, 'testTag', 'Account error. Failed to obtain account information.');
      break;
    case 1002703001:
      hilog.error(0x0000, 'testTag', 'User privacy not agreed. Guide user to agree privacy policy.');
      break;
    default:
      hilog.error(0x0000, 'testTag', `Unknown error: ${error.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败 | 检查是否已申请权限并获得用户授权 |
| 401 | 参数错误 | 检查必填参数是否填写、参数类型是否正确、参数校验是否通过 |
| 1002700001 | 系统内部错误或设备不支持 | Phone/Tablet可正常调用,Wearable返回此错误码 |
| 1002700002 | 数据库处理错误 | 检查数据格式和完整性 |
| 1002701001 | 网络错误 | 检查网络连接是否正常 |
| 1002702001 | 账号错误-未登录华为账号 | 引导用户登录华为账号 |
| 1002702002 | 账号错误-获取账号信息失败 | 引导用户重新登录华为账号 |
| 1002703001 | 用户隐私未同意 | 引导用户同意隐私协议 |

详细错误码请参考[ArkTS API错误码](references/errorcode-healthservice.md)

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.HealthServiceKit": "HarmonyOS SDK"
  }
}
```

### 环境要求
- HarmonyOS API: 5.0.0(12)及以上
- DevEco Studio: 支持HarmonyOS开发的版本
- 设备类型: Phone/Tablet(不支持Wearable)

### 常见编译问题

**问题1: 导入模块失败**
```
Cannot find module '@kit.HealthServiceKit'
```
**解决方法**: 确保HarmonyOS SDK已正确安装和配置,检查module.json5中的依赖声明

**问题2: 类型定义错误**
```
Property 'healthSequenceHelper' does not exist on type 'healthStore'
```
**解决方法**: 确保使用正确的API版本(5.0.0及以上),更新SDK版本

**问题3: 权限错误**
```
Permission verification failed
```
**解决方法**: 在module.json5中声明必要权限,并引导用户授权

## 常见问题与解决方法

### Q1: 如何获取dataSourceId?
**原因**: 每条健康记录必须关联数据源
**解决方法**:
- 参考[管理数据源](references/health-datasource-manage.md)
- 调用insertDataSource插入新数据源,返回dataSourceId
- 或调用readDataSource读取已有数据源

### Q2: 初始化失败怎么办?
**原因**: init方法调用失败或参数错误
**解决方法**:
- 确保传入正确的UIAbilityContext
- 检查应用是否已配置Client ID
- 检查网络连接是否正常

### Q3: 查询不到数据?
**原因**: 权限未授权或时间范围超出限制
**解决方法**:
- 确认已获得用户授权
- 确认查询时间跨度≤31天
- 确认时间戳格式正确(毫秒)

### Q4: Wearable设备返回错误码1002700001?
**原因**: Wearable设备不支持此接口
**解决方法**: 该接口仅支持Phone/Tablet设备,不支持Wearable

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "operation": "saveData/readData/deleteData",
  "dataType": "sleepRecord/sleepNapRecord",
  "dataCount": 1,
  "apiUsed": [
    "healthStore.saveData",
    "healthStore.readData",
    "healthStore.deleteData"
  ]
}
```

## 参考文档

- [健康记录开发指南](references/health-healthsequence-manage.md)
- [健康记录API参考](references/health-api-healthstore.md)
- [健康记录类型常量](references/health-api-healthsequencehelper.md)
- [申请运动健康服务](references/health-apply.md)
- [配置Client ID](references/health-configuration-client-id.md)
- [用户授权](references/health-add-permissions.md)
- [管理数据源](references/health-datasource-manage.md)
- [ArkTS API错误码](references/errorcode-healthservice.md)
- [Health Service Kit常见问题](references/health-faqs.md)

## 完整示例代码

- [ArkTS完整示例](assets/health_sequence_example.ets)
