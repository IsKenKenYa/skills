---
name: hmos-health-service-kit-exercise-sequence-manage
description: 管理用户锻炼记录数据,支持保存、读取、删除操作,每条记录需关联数据源并需用户授权,API版本5.0.0(12)以上,适用于健身应用、运动追踪、健康数据管理场景
---

# 锻炼记录管理技能

## 功能描述

本技能用于管理HarmonyOS运动健康服务中的锻炼记录数据。锻炼记录记录用户一次活动的基本信息,包括锻炼的起止时间、运动类型、统计数据、详情数据等。支持写入、读取和删除操作,每条锻炼记录数据需要关联数据源,并需要用户授权后才能访问。

**主要功能**:
- 保存用户锻炼记录数据
- 查询用户锻炼记录数据
- 删除用户锻炼记录数据

**支持的运动类型**:
- 跑步(running)
- 其他运动类型请参考exerciseSequenceHelper定义

## 使用场景

### 触发词
- "保存锻炼记录"
- "写入锻炼数据"
- "查询锻炼记录"
- "读取锻炼数据"
- "删除锻炼记录"
- "管理运动记录"

### 能做
- 保存单条或多条锻炼记录数据到运动健康服务
- 查询指定时间范围、运动类型的锻炼记录
- 删除指定的锻炼记录或按条件批量删除
- 读取锻炼记录的统计数据和详情数据

### 绝不做
- 不处理健康记录数据(HealthSequence)
- 不处理数据采样点(SamplePoint)
- 不处理数据源管理操作(insertDataSource/readDataSource)
- 不处理用户授权操作(requestAuthorizations)

### 补充
- 所有操作前需先调用healthStore.init进行初始化
- 需要获取dataSourceId并关联到锻炼记录
- 需先通过用户授权接口获取相应权限
- 查询时间跨度范围最大为31天
- API从版本5.0.0(12)开始支持

## 调用规范和规则

### 输入约束
- 时间参数(startTime/endTime): Unix时间戳,以毫秒为单位,取值范围(0, ∞)
- localDate: 格式'MM/DD/YYYY',必须提供
- timeZone: 格式'+0800',必须提供
- exerciseType: 必须使用exerciseSequenceHelper定义的运动类型常量
- dataSourceId: 必须为有效字符串,长度小于256字节
- 查询时间跨度: 最大31天

### 执行约束
- 初始化: 所有接口调用前需先调用healthStore.init
- 授权: 需先通过requestAuthorizations获取用户授权
- 数据源: 需先获取或插入数据源,获得dataSourceId
- 异步操作: 所有API使用Promise异步方式
- 设备限制: Phone/Tablet正常调用,Wearable返回1002700001错误码

### 内容约束
- 禁止使用虚假或推测的API名称
- 禁止硬编码dataSourceId(需动态获取)
- 禁止忽略错误处理(必须try-catch)
- 禁止未经授权直接操作数据
- 禁止使用eval/exec等高危函数

### 降级约束
- 网络失败(1002701001): 提示用户检查网络连接,稍后重试
- 未登录华为账号(1002702001): 提示用户登录华为账号
- 用户隐私未同意(1002703001): 提示用户同意隐私协议
- 权限验证失败(201): 提示用户检查权限配置
- 数据库错误(1002700002): 记录日志,提示系统异常

## 调用流程和步骤

### 步骤1: 准备阶段

**前置校验**:
1. 验证API版本是否>=5.0.0(12)
2. 验证设备类型是否为Phone/Tablet(Wearable不支持)
3. 验证是否已完成申请运动健康服务和配置Client ID
4. 验证是否已调用healthStore.init初始化
5. 验证是否已获取用户授权

**参数准备**:
```typescript
// 导入必要模块
import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

// 准备时间参数
const startTime = 1698040800000; // 2023-10-23 14:00:00
const endTime = 1698042600000; // 2023-10-23 14:30:00
const localDate = '10/23/2023';
const timeZone = '+0800';
const modifiedTime = new Date().getTime();

// 准备dataSourceId(需从数据源管理获取)
const dataSourceId = 'xxx'; // 从insertDataSource或readDataSource获取
```

### 步骤2: 保存锻炼记录

**示例代码**:
```typescript
// 构造跑步记录
const runningSequence: healthStore.exerciseSequenceHelper.running.Model = {
  dataType: healthStore.exerciseSequenceHelper.DATA_TYPE,
  dataSourceId: dataSourceId, // 必须为有效数据源ID
  startTime: startTime,
  endTime: endTime,
  localDate: localDate,
  timeZone: timeZone,
  modifiedTime: modifiedTime,
  exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
  duration: 1800, // 锻炼时长,单位毫秒
  summaries: {
    distance: {
      totalDistance: 2000 // 总距离,单位米
    },
    calorie: {
      totalCalories: 20 // 总卡路里
    },
    speed: {
      avg: 5, // 平均速度
      max: 6 // 最大速度
    }
  },
  details: {
    exerciseHeartRate: [
      {
        startTime: startTime,
        bpm: 88
      },
      {
        startTime: startTime + 5000,
        bpm: 89
      }
    ],
    speed: [
      {
        startTime: startTime,
        speed: 2.5
      },
      {
        startTime: startTime + 5000,
        speed: 2.3
      }
    ],
    altitude: [
      {
        startTime: startTime,
        altitude: 100
      },
      {
        startTime: startTime + 5000,
        altitude: 101
      }
    ]
  }
};

// 保存锻炼记录
try {
  await healthStore.saveData(runningSequence);
  hilog.info(0x0000, 'testTag', 'Succeeded in saving exercise sequence.');
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to save data. Code: ${err.code}, message: ${err.message}`);
  // 错误处理见步骤3
}
```

### 步骤3: 错误处理

**错误处理代码**:
```typescript
try {
  await healthStore.saveData(runningSequence);
  hilog.info(0x0000, 'testTag', 'Succeeded in saving exercise sequence.');
} catch (err) {
  switch (err.code) {
    case 201:
      hilog.error(0x0000, 'testTag', 'Permission verification failed. Check if user granted required permissions.');
      break;
    case 401:
      hilog.error(0x0000, 'testTag', 'Parameter error. Check parameter types and values.');
      break;
    case 1002700001:
      hilog.error(0x0000, 'testTag', 'System internal error. Try again later.');
      break;
    case 1002700002:
      hilog.error(0x0000, 'testTag', 'Database processing error. Contact support.');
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
      hilog.error(0x0000, 'testTag', `Unknown error. Code: ${err.code}, message: ${err.message}`);
  }
}
```

### 步骤4: 查询锻炼记录

**示例代码**:
```typescript
// 查询跑步记录
const sequenceReadRequest: healthStore.ExerciseSequenceReadRequest<healthStore.exerciseSequenceHelper.running.DetailFields> = {
  startTime: startTime,
  endTime: endTime,
  exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
  count: 1, // 读取条数,可选
  sortOrder: 1, // 排序顺序: 0升序,1降序
  readOptions: {
    withPartialDetails: ['exerciseHeartRate', 'altitude'] // 读取部分详情数据
  }
};

try {
  const runningSequences = await healthStore.readData<healthStore.exerciseSequenceHelper.running.Model>(sequenceReadRequest);
  hilog.info(0x0000, 'testTag', 'Succeeded in reading exercise sequences.');
  
  runningSequences.forEach((runningSequence) => {
    hilog.info(0x0000, 'testTag', `Start time: ${runningSequence.startTime}.`);
    hilog.info(0x0000, 'testTag', `End time: ${runningSequence.endTime}.`);
    
    // 遍历统计数据
    Object.keys(runningSequence.summaries).forEach((key) => {
      Object.keys(runningSequence.summaries[key]).forEach((fieldName) => {
        hilog.info(0x0000, 'testTag', `Summaries ${key} field ${fieldName}: ${runningSequence.summaries[key][fieldName]}.`);
      });
    });
    
    // 遍历详情数据
    if (runningSequence.details) {
      Object.keys(runningSequence.details).forEach((key) => {
        hilog.info(0x0000, 'testTag', `Details ${key}: ${JSON.stringify(runningSequence.details[key])}.`);
      });
    }
  });
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to read data. Code: ${err.code}, message: ${err.message}`);
}
```

### 步骤5: 删除锻炼记录

**方式一: 按指定记录删除**
```typescript
// 先查询待删除的记录
const sequenceReadRequest: healthStore.ExerciseSequenceReadRequest<healthStore.exerciseSequenceHelper.running.DetailFields> = {
  startTime: startTime,
  endTime: endTime,
  exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE
};

try {
  const runningSequences = await healthStore.readData<healthStore.exerciseSequenceHelper.running.Model>(sequenceReadRequest);
  
  // 逐条删除
  for (let index = 0; index < runningSequences.length; index++) {
    const runningSequence = runningSequences[index];
    await healthStore.deleteData(runningSequence);
  }
  
  hilog.info(0x0000, 'testTag', 'Succeeded in deleting exercise sequences.');
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to delete data. Code: ${err.code}, message: ${err.message}`);
}
```

**方式二: 按条件删除**
```typescript
// 创建删除请求
const exerciseSequenceDeleteRequest: healthStore.ExerciseSequenceDeleteRequest = {
  exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
  startTime: startTime,
  endTime: endTime
};

try {
  await healthStore.deleteData(exerciseSequenceDeleteRequest);
  hilog.info(0x0000, 'testTag', 'Succeeded in deleting exercise sequences by request.');
} catch (err) {
  hilog.error(0x0000, 'testTag', `Failed to delete data. Code: ${err.code}, message: ${err.message}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败 | 检查是否已申请运动健康服务权限,是否已获得用户授权 |
| 401 | 参数错误 | 检查参数是否正确填写,参数类型是否匹配,参数验证是否通过 |
| 1002700001 | 系统内部错误 | 系统异常,稍后重试或联系技术支持 |
| 1002700002 | 数据库处理错误 | 数据库操作失败,记录日志并联系技术支持 |
| 1002701001 | 网络错误 | 网络不可用,提示用户检查网络连接 |
| 1002702001 | 账号错误-未登录 | 用户未登录华为账号,引导用户登录 |
| 1002702002 | 账号错误-获取信息失败 | 无法获取华为账号信息,稍后重试 |
| 1002703001 | 用户隐私未同意 | 用户未同意隐私协议,引导用户同意隐私政策 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.HealthServiceKit": "^5.0.0",
    "@kit.PerformanceAnalysisKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS API: 版本>=5.0.0(12)
- 设备类型: Phone/Tablet(Wearable设备部分接口不支持)
- 开发环境: DevEco Studio 5.0.0及以上

### 常见编译问题

**问题1: 导入模块错误**
```
Cannot find module '@kit.HealthServiceKit' or its corresponding type declarations.
```
**解决方法**: 确保HarmonyOS SDK版本>=5.0.0(12),在module.json5中配置正确的依赖

**问题2: 类型定义错误**
```
Property 'exerciseSequenceHelper' does not exist on type 'healthStore'.
```
**解决方法**: 确保API版本>=5.0.0(12),exerciseSequenceHelper在API 12及以上版本提供

**问题3: 运行时错误**
```
Error: 1002700001 - System internal error
```
**解决方法**: 检查是否在Wearable设备运行,部分接口在Wearable不支持

## 常见问题与解决方法

### Q1: 如何获取dataSourceId?
**原因**: dataSourceId是数据源的唯一标识,必须关联到锻炼记录
**解决方法**:
- 调用insertDataSource插入新数据源,返回dataSourceId
- 调用readDataSource读取已有数据源,获取dataSourceId
- 参考数据源管理文档

### Q2: 如何获取用户授权?
**原因**: 操作锻炼记录需要用户授权相应数据类型权限
**解决方法**:
- 调用requestAuthorizations接口引导用户授权
- 在申请运动健康服务时勾选需要的数据类型权限
- 参考用户授权文档

### Q3: 查询时间范围超过31天会怎样?
**原因**: 查询接口限制时间跨度最大为31天
**解决方法**:
- 将查询时间范围控制在31天内
- 分多次查询获取更多数据

### Q4: 为什么在Wearable设备上报错?
**原因**: 部分接口在Wearable设备上不支持
**解决方法**:
- 检查设备类型,部分接口仅支持Phone/Tablet
- 使用错误码1002700001判断设备兼容性

### Q5: 如何处理统计数据和详情数据?
**原因**: 锻炼记录包含summaries(统计数据)和details(详情数据)
**解决方法**:
- 参考exerciseSequenceHelper定义的数据模型
- summaries字段为必填,details字段可选
- 使用readOptions控制是否读取详情数据

## 输出结果报告

执行完成后输出以下信息:

```json
{
  "status": "success",
  "operation": "saveData/readData/deleteData",
  "dataType": "ExerciseSequence",
  "exerciseType": "running",
  "startTime": "1698040800000",
  "endTime": "1698042600000",
  "dataSourceId": "xxx",
  "apiUsed": [
    "healthStore.init",
    "healthStore.saveData",
    "healthStore.readData",
    "healthStore.deleteData"
  ],
  "apiVersion": "5.0.0(12)",
  "deviceType": "Phone/Tablet"
}
```

## 参考文档

- [API开发指南](references/health-exercisesequence-manage.md)
- [API参考说明](references/health-api-healthstore.md)
- [申请运动健康服务](references/health-apply.md)
- [配置Client ID](references/health-configuration-client-id.md)
- [管理数据源](references/health-datasource-manage.md)
- [用户授权](references/health-add-permissions.md)
- [ArkTS API错误码](references/errorcode-healthservice.md)
- [Health Service Kit常见问题](references/health-faqs.md)

## 完整示例代码

- [ArkTS示例代码](assets/example_exercise_sequence.ets)
