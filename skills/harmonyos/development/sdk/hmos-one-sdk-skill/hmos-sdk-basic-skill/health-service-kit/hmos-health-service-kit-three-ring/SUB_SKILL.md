---
name: hmos-health-service-kit-three-ring
description: 读取实时三环数据（步数、活动热量、锻炼时长、活动小时数及目标），覆盖Phone/Tablet与Wearable设备开发，需日常活动数据读权限且须先初始化healthStore，仅支持当日实时数据读取，适用于健康数据展示、运动目标追踪和健身监测场景
---

# 实时三环数据读取技能

## 功能描述

本技能用于通过HarmonyOS运动健康服务读取用户当日的实时三环数据。实时三环是衡量用户日常活动状态的核心指标集合，包括以下四组数据对：

- **步数**：当日实时步数（steps）及步数目标（stepsGoal）
- **活动热量**：当日活动热量消耗（activeCalories，单位：卡）及目标热量（activeCaloriesGoal）
- **锻炼时长**：当日锻炼时长（exercise，单位：分钟）及目标时长（exerciseGoal）
- **活动小时数**：当日活动小时数（activeHours）及目标小时数（activeHoursGoal）

核心API为 `healthService.workout.readActivityReport()`，返回 `ActivityReport` 对象。目标类字段为可选字段，若用户未在运动健康App中设置目标则返回 `undefined`。

**API版本与设备支持**：
- 起始版本：5.0.0(12)，支持元服务
- Phone/Tablet设备：从5.0.0(12)起支持
- Wearable设备：从5.1.1(19) Release起支持

## 使用场景

### 触发词
- "读取实时三环数据"
- "获取实时步数"
- "读取活动热量"
- "获取锻炼时长"
- "读取活动小时数"
- "获取运动健康数据"
- "Health Service实时数据"
- "读取三环数据"

### 能做
- 读取用户当日实时三环数据（步数、活动热量、锻炼时长、活动小时数）
- 获取用户设置的运动目标数据（目标字段可选，未设置时为undefined）
- 提供完整的数据解析、错误处理和降级策略
- 支持Phone/Tablet设备开发（API 12+）
- 支持Wearable设备开发（API 19 Release+）
- 支持在元服务中使用（从5.0.0(12)开始）

### 绝不做
- 不处理历史运动数据查询（仅支持当日实时数据）
- 不写入或修改三环数据
- 不处理健康数据的删除操作
- 不处理非日常活动数据类型
- 不绕过用户权限授权流程
- 不缓存或持久化存储三环数据
- 不在未初始化healthStore状态下调用API

### 补充
- 接口首次调用前必须先使用 `healthStore.init()` 方法进行初始化
- 必须获得用户授权的日常活动数据类型读权限
- 需要先完成申请运动健康服务和配置Client ID
- 目标类字段（stepsGoal等）为可选字段，未设置时返回undefined，需做空值检查
- 调用频次建议间隔不少于1秒，避免高频重复调用

## 调用规范和规则

### 输入约束
- 无需输入参数，直接调用API
- 依赖初始化状态：必须已调用 `healthStore.init()` 完成初始化
- 依赖用户授权状态：必须已授权日常活动数据读权限
- 依赖账号状态：用户需已登录华为账号
- 依赖隐私协议：用户需已在运动健康App中同意隐私协议

### 执行约束
- API调用模式：异步Promise
- 最大耗时：5秒（网络请求超时）
- 调用频次：建议不超过1次/秒
- 权限要求：日常活动数据（读）权限
- 网络要求：需要网络连接

### 内容约束
- 禁止绕过权限检查直接调用API
- 禁止在未初始化状态下调用API
- 禁止忽略错误处理，必须使用try-catch捕获异常
- 禁止缓存或持久化存储三环数据
- 禁止使用虚假或推测的API参数
- 必须验证返回数据的有效性

### 降级约束
- 权限未授权（错误码201）：提示用户授权并引导至权限设置页面
- 服务异常（错误码14500101）：提示服务暂时不可用，稍后重试
- 账号未登录（错误码1002702001）：引导用户登录华为账号
- 隐私未同意（错误码1002703001）：引导用户启动运动健康App同意隐私协议
- 网络失败：提示网络异常，建议检查网络连接后重试
- 数据为空：提示暂无数据，建议用户开始运动

## 调用流程和步骤

### 步骤1：开发前准备

**前置校验**：
1. 确认已完成申请运动健康服务
2. 确认已配置Client ID
3. 确认已申请OAuth权限：日常活动 > 日常活动数据（读）
4. 确认设备API版本符合要求（Phone/Tablet: 12+，Wearable: 19+）

**依赖导入**：
```typescript
import { healthService, healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

**权限声明**（module.json5）：
在 `requestPermissions` 中声明 `ohos.permission.READ_HEALTH_DATA` 权限，完整配置示例见 [assets/module.json5](assets/module.json5)。

### 步骤2：初始化服务

接口首次调用前必须初始化。建议在应用启动时调用 `healthStore.init()`，使用Promise确保初始化顺序。

```typescript
async function initHealthService(): Promise<boolean> {
  try {
    await healthStore.init();
    hilog.info(0x0000, 'HealthService', 'Health service initialized successfully');
    return true;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'HealthService', `Failed to initialize: ${err.code}, ${err.message}`);
    return false;
  }
}
```

### 步骤3：请求用户授权

引导用户授权日常活动数据读权限。使用 `healthStore.requestPermission()` 拉起授权流程。

```typescript
async function requestActivityPermission(): Promise<boolean> {
  try {
    const permissionType = healthStore.HealthDataTypes.DAILY_ACTIVITY;
    await healthStore.requestPermission([permissionType], 'read');
    hilog.info(0x0000, 'HealthService', 'Activity permission granted');
    return true;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'HealthService', `Permission request failed: ${err.code}, ${err.message}`);
    return false;
  }
}
```

### 步骤4：读取实时三环数据（核心API）

调用 `healthService.workout.readActivityReport()` 读取当日实时三环数据，返回 `ActivityReport` 对象。

```typescript
async function readActivityReport(): Promise<healthService.workout.ActivityReport | null> {
  try {
    const result: healthService.workout.ActivityReport = await healthService.workout.readActivityReport();
    hilog.info(0x0000, 'HealthService', 'Succeeded in reading ActivityReport');

    hilog.info(0x0000, 'HealthService', `步数: ${result.steps}/${result.stepsGoal ?? '未设置'}`);
    hilog.info(0x0000, 'HealthService', `活动热量: ${result.activeCalories}卡/${result.activeCaloriesGoal ?? '未设置'}卡`);
    hilog.info(0x0000, 'HealthService', `锻炼时长: ${result.exercise}分钟/${result.exerciseGoal ?? '未设置'}分钟`);
    hilog.info(0x0000, 'HealthService', `活动小时数: ${result.activeHours}/${result.activeHoursGoal ?? '未设置'}`);

    return result;
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'HealthService', `Failed to read. Code: ${err.code}, message: ${err.message}`);
    return null;
  }
}
```

### 步骤5：数据解析和进度计算

ActivityReport数据结构包含8个字段（4个必填值+4个可选目标）。目标字段需做空值检查后再计算完成进度。

**ActivityReport 字段说明**：

| 字段 | 类型 | 必填 | 说明 |
| --- | --- | --- | --- |
| steps | number | 是 | 步数 |
| stepsGoal | number | 否 | 步数目标（未设置时为undefined） |
| activeCalories | number | 是 | 活动热量，单位：卡 |
| activeCaloriesGoal | number | 否 | 活动热量目标，单位：卡 |
| exercise | number | 是 | 锻炼时长，单位：分钟 |
| exerciseGoal | number | 否 | 锻炼时长目标，单位：分钟 |
| activeHours | number | 是 | 活动小时数 |
| activeHoursGoal | number | 否 | 活动小时数目标 |

```typescript
function parseAndCalcProgress(result: healthService.workout.ActivityReport): void {
  if (result.stepsGoal !== undefined && result.stepsGoal > 0) {
    const stepsProgress = (result.steps / result.stepsGoal) * 100;
    hilog.info(0x0000, 'HealthService', `步数完成度: ${stepsProgress.toFixed(1)}%`);
  }
  if (result.activeCaloriesGoal !== undefined && result.activeCaloriesGoal > 0) {
    const calProgress = (result.activeCalories / result.activeCaloriesGoal) * 100;
    hilog.info(0x0000, 'HealthService', `热量完成度: ${calProgress.toFixed(1)}%`);
  }
  if (result.exerciseGoal !== undefined && result.exerciseGoal > 0) {
    const exProgress = (result.exercise / result.exerciseGoal) * 100;
    hilog.info(0x0000, 'HealthService', `锻炼完成度: ${exProgress.toFixed(1)}%`);
  }
  if (result.activeHoursGoal !== undefined && result.activeHoursGoal > 0) {
    const hrProgress = (result.activeHours / result.activeHoursGoal) * 100;
    hilog.info(0x0000, 'HealthService', `活动小时完成度: ${hrProgress.toFixed(1)}%`);
  }
}
```

### 步骤6：错误处理与降级

根据错误码进行针对性处理，提供降级策略。

```typescript
function handleActivityError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      hilog.error(0x0000, 'HealthService', '权限被拒绝，请引导用户授予日常活动数据读权限');
      break;
    case 14500101:
      hilog.error(0x0000, 'HealthService', '服务异常，请稍后重试');
      break;
    case 1002702001:
      hilog.error(0x0000, 'HealthService', '账号未登录，请引导用户登录华为账号');
      break;
    case 1002703001:
      hilog.error(0x0000, 'HealthService', '隐私未同意，请引导用户启动运动健康App');
      break;
    default:
      hilog.error(0x0000, 'HealthService', `未知错误: ${error.code}, ${error.message}`);
      break;
  }
}
```

### 步骤7：完整调用流程

将初始化、授权、读取、解析、错误处理串联为完整流程。完整OOP封装示例见 [assets/activity_report_reader.ets](assets/activity_report_reader.ets)，含重试机制的示例见 [assets/example_read_three_ring.ets](assets/example_read_three_ring.ets)。

```typescript
class ActivityReportReader {
  private readonly TAG = 'ActivityReportReader';
  private readonly DOMAIN = 0x0000;

  async run(): Promise<void> {
    const initOk = await this.initialize();
    if (!initOk) return;
    const permOk = await this.requestPermission();
    if (!permOk) return;
    const data = await this.getActivityData();
    if (data) {
      hilog.info(this.DOMAIN, this.TAG, '三环数据读取完成');
    }
  }

  async initialize(): Promise<boolean> {
    try {
      await healthStore.init();
      return true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(this.DOMAIN, this.TAG, `Init failed: ${err.code}`);
      return false;
    }
  }

  async requestPermission(): Promise<boolean> {
    try {
      await healthStore.requestPermission([healthStore.HealthDataTypes.DAILY_ACTIVITY], 'read');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(this.DOMAIN, this.TAG, `Permission denied: ${err.code}`);
      return false;
    }
  }

  async getActivityData(): Promise<healthService.workout.ActivityReport | null> {
    try {
      return await healthService.workout.readActivityReport();
    } catch (error) {
      const err = error as BusinessError;
      this.handleError(err);
      return null;
    }
  }

  private handleError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        hilog.error(this.DOMAIN, this.TAG, '权限被拒绝');
        break;
      case 14500101:
        hilog.error(this.DOMAIN, this.TAG, '服务异常');
        break;
      default:
        hilog.error(this.DOMAIN, this.TAG, `错误: ${error.code}, ${error.message}`);
        break;
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败，缺少日常活动数据读权限 | 引导用户授予日常活动数据读权限 |
| 401 | 参数不合法 | 检查调用方式是否符合规范 |
| 801 | 设备不支持此API | 确认设备API版本符合要求 |
| 14500101 | 服务异常 | 稍后重试或检查运动健康服务状态 |
| 1002700001 | 系统内部错误 | 根据message提示解决，必要时在线提单 |
| 1002700002 | 数据库异常 | 在线提单反馈 |
| 1002701001 | 网络错误 | 检查网络连接配置 |
| 1002702001 | 账号未登录 | 引导用户登录华为账号后重新调用 |
| 1002702002 | 账号异常 | 在线提单反馈 |
| 1002703001 | 用户隐私未同意 | 引导用户启动运动健康App同意隐私协议 |

详细错误码说明请参考 [references/errorcode-healthservice.md](references/errorcode-healthservice.md)。

## 编译和修复问题

### 依赖声明

oh-package.json5中确保已配置HealthServiceKit依赖。HarmonyOS SDK版本需5.0.0(12)或更高，Wearable设备开发需5.1.1(19) Release或更高。

```json
{
  "dependencies": {
    "@kit.HealthServiceKit": "latest"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12) 或更高版本（Wearable需5.1.1(19) Release+）
- DevEco Studio：3.1 或更高版本
- API版本：Phone/Tablet支持API 12+，Wearable支持API 19+

### 常见编译问题

**问题1：找不到healthService模块**
```
Error: Cannot find module '@kit.HealthServiceKit'
```
解决方法：确保项目已配置HarmonyOS SDK 5.0.0(12)或更高版本，并在oh-package.json5中添加依赖。

**问题2：类型错误，找不到readActivityReport**
```
Error: Property 'readActivityReport' does not exist on type 'typeof workout'
```
解决方法：检查SDK版本，确保使用API 12或更高版本的HarmonyOS SDK，确认API路径为 `healthService.workout.readActivityReport()`。

**问题3：权限配置错误**
```
Error: Permission denied
```
解决方法：在module.json5中添加 `ohos.permission.READ_HEALTH_DATA` 权限声明，并确保用户已通过 `requestPermission` 授权。

**问题4：服务未初始化**
```
Error: Service not initialized
```
解决方法：在调用 `readActivityReport()` 前先执行 `healthStore.init()` 初始化。

## 常见问题与解决方法

### Q1：读取数据时提示"Permission denied"错误（错误码201）
原因：用户未授予日常活动数据读权限。
解决方法：
- 在调用readActivityReport前，先调用requestPermission请求权限
- 引导用户到系统设置中手动授权
- 检查module.json5中是否声明了READ_HEALTH_DATA权限

### Q2：目标字段返回undefined怎么办？
原因：用户未在运动健康App中设置运动目标，目标字段为可选字段。
解决方法：
- 使用可选链或空值检查：`result.stepsGoal ?? '未设置'`
- 使用 `!== undefined` 判断目标是否设置后再计算进度
- 若目标未设置，提示用户在运动健康App中设置目标

### Q3：如何确认healthStore是否已初始化？
原因：未调用init()方法导致服务未就绪。
解决方法：
- 在应用启动时调用 `healthStore.init()`
- 等待init()的Promise完成后再调用readActivityReport()
- 使用状态标志位记录初始化状态，避免重复初始化

### Q4：Wearable设备开发注意事项
原因：Wearable设备有特殊的API支持版本要求。
解决方法：
- readActivityReport从API 19 Release开始支持Wearable设备
- 确保目标Wearable设备运行5.1.1(19) Release或更高版本
- 在代码中添加API版本判断，低版本设备提示升级

### Q5：如何在元服务中使用？
原因：元服务有特殊的环境限制。
解决方法：
- readActivityReport接口从版本5.0.0(12)开始支持在元服务中使用
- 确保元服务项目配置正确
- 测试元服务环境下的权限授权流程

### Q6：账号未登录或隐私未同意怎么办？
原因：用户未登录华为账号或未启动运动健康App同意隐私协议。
解决方法：
- 错误码1002702001：引导用户登录华为账号后重新调用
- 错误码1002703001：引导用户启动运动健康App，同意隐私协议后再使用

### Q7：数据读取频率有限制吗？
原因：API调用可能受系统限制。
解决方法：
- 避免高频重复调用，建议间隔不少于1秒
- 实现合理的调用策略，如定时刷新而非轮询
- 使用本地缓存减少重复调用（注意不可持久化存储）

## 输出结果报告

执行完成后输出以下信息：

```typescript
{
  "status": "success",
  "data": {
    "steps": 8500,
    "stepsGoal": 10000,
    "activeCalories": 320,
    "activeCaloriesGoal": 400,
    "exercise": 45,
    "exerciseGoal": 60,
    "activeHours": 8,
    "activeHoursGoal": 12
  },
  "apiUsed": [
    "healthService.workout.readActivityReport"
  ],
  "timestamp": "2026-07-03T10:30:00Z"
}
```

**数据字段说明**：
- `steps`：当前步数（必填，number）
- `stepsGoal`：步数目标（可选，未设置时为undefined）
- `activeCalories`：活动热量，单位为卡（必填，number）
- `activeCaloriesGoal`：活动热量目标，单位为卡（可选）
- `exercise`：锻炼时长，单位为分钟（必填，number）
- `exerciseGoal`：锻炼时长目标，单位为分钟（可选）
- `activeHours`：活动小时数（必填，number）
- `activeHoursGoal`：活动小时数目标（可选）

## 参考文档

- [API开发指南 - 实时三环数据](references/health-wearable-three-ring-read.md)
- [API参考说明 - healthService.workout](references/health-api-healthservice.md)
- [ArkTS API错误码](references/errorcode-healthservice.md)
- [申请运动健康服务](references/health-apply.md)
- [配置Client ID](references/health-configuration-client-id.md)
- [管理用户授权](references/health-add-permissions.md)
- [权限说明](references/health-permission-description.md)
- [Health Service Kit常见问题](references/health-faqs.md)

## 完整示例代码

- [ArkTS完整封装示例（OOP）](assets/activity_report_reader.ets)：包含初始化、授权、读取、解析、错误处理的完整类封装
- [含重试机制的三环数据读取示例](assets/example_read_three_ring.ets)：包含重试逻辑和进度计算
- [权限配置示例](assets/module.json5)：module.json5权限声明配置
