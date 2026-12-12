---
name: hmos-calendar-kit-calendarmanager-calendar-developer
description: 管理HarmonyOS日历账户，支持创建、查询、更新、删除日历账户，适用于日程管理、日历应用开发场景
---

# 日历账户管理技能

## 功能描述

本技能提供HarmonyOS Calendar Kit的日历账户管理能力，支持创建、查询、更新和删除日历账户。日历账户用于存储和管理个人或团队的日程，每个日程归属于一个特定的日历账户。

主要功能包括：
- 创建应用特有的日历账户
- 查询默认日历账户或指定日历账户
- 获取所有日历账户列表
- 删除指定日历账户
- 配置日历账户属性（颜色、提醒等）

## 使用场景

### 触发词
- "创建日历账户"
- "查询日历账户"
- "获取日历账户"
- "删除日历账户"
- "设置日历配置"
- "日历管理"
- "CalendarManager"

### 能做
- 创建属于应用特有的日历账户
- 查询默认日历账户或指定的日历账户
- 获取当前应用创建的所有日历账户
- 删除指定的日历账户
- 设置日历账户的配置信息（颜色、提醒等）
- 管理日历账户下的日程信息

### 绝不做
- 不处理非日历账户相关的功能
- 不直接管理日程内容（日程管理请使用日程管理技能）
- 不处理跨应用的日历账户权限问题
- 不提供日历UI界面开发指导

### 补充
- 需要申请ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR权限
- 删除日历账户会同时删除该账户下的所有日程
- 日历账户颜色默认为黑色，建议在创建后立即设置颜色
- API version 10开始支持，API version 21权限有变化

## 调用规范和规则

### 输入约束
- 日历账户名称（name）：必填，长度限制0~5000字符
- 日历账户类型（type）：必填，CalendarType枚举值
- 日历账户显示名称（displayName）：可选，长度限制0~64字符
- 日历账户颜色（color）：可选，number类型（0x000000至0xFFFFFF）或string类型（'#FFFFFF'）

### 执行约束
- 最大耗时：单个API调用不超过5秒
- 最大迭代次数：批量操作不超过100个日历账户
- API调用频次：无明显限制，但建议避免短时间内大量调用
- 必须先获取CalendarManager对象才能进行账户操作

### 内容约束
- 禁止创建重复名称的日历账户（建议先查询再创建）
- 禁止删除默认日历账户
- 禁止创建displayName过长的账户（超过64字符）
- 日历账户名称建议使用应用标识避免冲突

### 降级约束
- 权限被拒绝：提示用户授权并引导到权限设置
- 账户创建失败：检查是否已存在同名账户，建议使用唯一标识符
- 查询失败：检查权限是否正确申请
- 删除失败：检查是否为默认账户（默认账户无法删除）

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 检查是否已申请ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR权限
2. 检查是否有可用的UIAbilityContext上下文
3. 确认设备支持SystemCapability.Applications.CalendarData能力

**权限申请**：
```typescript
import { abilityAccessCtrl, AbilityConstant, common, PermissionRequestResult, Permissions, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarManager } from '@kit.CalendarKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
export let calendarMgr: calendarManager.CalendarManager | null = null;
export let mContext: common.UIAbilityContext | null = null;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
    });
    
    mContext = this.context;
    const permissions: Permissions[] = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
    let atManager = abilityAccessCtrl.createAtManager();
    
    atManager.requestPermissionsFromUser(mContext, permissions).then((result: PermissionRequestResult) => {
      hilog.info(DOMAIN, 'testTag', 'get Permission success');
      calendarMgr = calendarManager.getCalendarManager(mContext);
    }).catch((error: BusinessError) => {
      hilog.error(DOMAIN, 'testTag', 'get Permission error, Cause: %{public}s', JSON.stringify(error));
    })
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
```

### 步骤2：创建日历账户

**示例代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

let calendar: calendarManager.Calendar | undefined = undefined;

// 指定日历账户信息
const calendarAccount: calendarManager.CalendarAccount = {
  name: 'MyCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: 'MyCalendar'
};

// 创建日历账户（建议先查询是否已存在）
calendarMgr?.getCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  console.info('Calendar already exists');
  calendar = data;
}).catch((error: BusinessError) => {
  // 账户不存在，创建新账户
  calendarMgr?.createCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
    console.info(`Succeeded in creating calendar data->${JSON.stringify(data)}`);
    calendar = data;
    
    // 设置日历配置（建议创建后立即设置颜色）
    const config: calendarManager.CalendarConfig = {
      enableReminder: true,
      color: '#aabbcc'
    };
    
    data.setConfig(config).then(() => {
      console.info(`Succeeded in setting config, data->${JSON.stringify(config)}`);
    }).catch((err: BusinessError) => {
      console.error(`Failed to set config. Code: ${err.code}, message: ${err.message}`);
    });
  }).catch((error: BusinessError) => {
    console.error(`Failed to create calendar. Code: ${error.code}, message: ${error.message}`);
  });
});
```

### 步骤3：查询日历账户

**查询指定日历账户**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

const calendarAccount: calendarManager.CalendarAccount = {
  name: 'MyCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: 'MyCalendar'
};

calendarMgr?.getCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  console.info(`Succeeded in getting calendar, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to get calendar. Code: ${err.code}, message: ${err.message}`);
});
```

**查询默认日历账户**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';

calendarMgr?.getCalendar().then((data: calendarManager.Calendar) => {
  console.info(`Succeeded in getting calendar, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to get calendar. Code: ${err.code}, message: ${err.message}`);
});
```

**查询所有日历账户**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';

calendarMgr?.getAllCalendars().then((data: calendarManager.Calendar[]) => {
  console.info(`Succeeded in getting all calendars, data -> ${JSON.stringify(data)}`);
  data.forEach((calendar) => {
    const account = calendar.getAccount();
    console.info(`account -> ${JSON.stringify(account)}`);
  });
}).catch((err: BusinessError) => {
  console.error(`Failed to get all calendars. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤4：设置日历配置

**示例代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

const calendarAccount: calendarManager.CalendarAccount = {
  name: 'MyCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: 'MyCalendar'
};

calendarMgr?.getCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  const config: calendarManager.CalendarConfig = {
    enableReminder: true,
    color: '#aabbcc'
  };
  
  data.setConfig(config).then(() => {
    console.info(`Succeeded in setting config, data->${JSON.stringify(config)}`);
  }).catch((err: BusinessError) => {
    console.error(`Failed to set config. Code: ${err.code}, message: ${err.message}`);
  });
}).catch((err: BusinessError) => {
  console.error(`Failed to get calendar. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤5：删除日历账户

**示例代码**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';

if (!calendar || calendar === null) {
  console.error('Failed to delete calendar. calendar is null');
  return;
}

calendarMgr?.deleteCalendar(calendar).then(() => {
  console.info('Succeeded in deleting calendar');
}).catch((err: BusinessError) => {
  console.error(`Failed to delete calendar. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤6：错误处理

**通用错误处理模式**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';

try {
  // 日历账户操作
  await calendarMgr?.createCalendar(calendarAccount);
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please grant READ_CALENDAR and WRITE_CALENDAR permissions.');
      // 引导用户到权限设置页面
      break;
    case 401:
      console.error('Parameter error. Please check calendarAccount parameters.');
      // 检查参数格式
      break;
    case 801:
      console.error('Capability not supported on this device.');
      // 提示设备不支持
      break;
    default:
      console.error(`Unknown error: Code: ${err.code}, message: ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 在module.json5中声明ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR权限，并运行时申请权限 |
| 401 | 参数错误 | 检查参数类型是否正确，必填参数是否填写，参数长度是否超限 |
| 801 | 能力不支持 | 检查设备是否支持SystemCapability.Applications.CalendarData |
| - | 账户已存在 | 创建前先查询账户是否存在，如不存在再创建 |
| - | 默认账户无法删除 | 不要尝试删除默认日历账户，只能删除应用创建的账户 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CalendarKit": "^1.0.0",
    "@kit.AbilityKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0",
    "@kit.ArkUI": "^1.0.0",
    "@kit.PerformanceAnalysisKit": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS API version 10及以上
- DevEco Studio 3.1及以上
- Stage模型应用

### 常见编译问题

**问题1：找不到calendarManager模块**
```
Error: Cannot find module '@kit.CalendarKit'
```
**解决方法**：确保HarmonyOS SDK版本为API 10或更高，检查module.json5中是否正确配置

**问题2：权限声明无效**
```
Error: Permission denied
```
**解决方法**：检查module.json5中是否声明了权限，并确保运行时申请了权限

**问题3：Context类型错误**
```
Error: Type 'UIAbilityContext' is not assignable to type 'Context'
```
**解决方法**：确保使用UIAbilityContext而非其他Context类型

## 常见问题与解决方法

### Q1：创建日历账户失败，提示账户已存在
**原因**：日历账户名称在系统中是唯一的，重复创建会失败
**解决方法**：
- 创建前先查询账户是否存在
- 使用应用唯一标识符作为账户名称，如'com.example.app.calendar'
- 在账户名称中加入时间戳或UUID保证唯一性

### Q2：无法查询到其他应用创建的日历账户
**原因**：权限管控，ohos.permission.READ_CALENDAR只能查询当前应用创建的账户
**解决方法**：
- 如需查询所有账户，申请ohos.permission.READ_WHOLE_CALENDAR权限
- 注意READ_WHOLE_CALENDAR为系统权限，需要系统签名

### Q3：日历账户颜色设置不生效
**原因**：颜色格式不正确或颜色值超出范围
**解决方法**：
- number类型：使用0x000000至0xFFFFFF或0x00000000至0xFFFFFFFF
- string类型：使用'#FFFFFF'或'#FFFFFFFF'格式（7位或9位）
- 确保颜色值不为undefined或非法值

### Q4：删除日历账户后，日程是否会被删除
**原因**：日历账户与日程是从属关系
**解决方法**：
- 删除日历账户会同时删除该账户下的所有日程
- 如需保留日程，先迁移到其他账户或导出后再删除

### Q5：如何在元服务中使用
**原因**：元服务对API有特殊要求
**解决方法**：
- 确保使用API version 11及以上
- getCalendarManager、getCalendar接口支持元服务
- 注意权限申请流程可能与普通应用不同

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "calendarAccount": {
    "id": 123,
    "name": "MyCalendar",
    "type": "LOCAL",
    "displayName": "MyCalendar"
  },
  "config": {
    "enableReminder": true,
    "color": "#aabbcc"
  },
  "apiUsed": [
    "calendarManager.getCalendarManager",
    "CalendarManager.createCalendar",
    "CalendarManager.getCalendar",
    "CalendarManager.getAllCalendars",
    "CalendarManager.deleteCalendar",
    "Calendar.setConfig",
    "Calendar.getAccount"
  ]
}
```

## 参考文档

- [API开发指南 - 日历账户管理](references/calendarmanager-calendar-developer.md)
- [API参考说明 - @ohos.calendarManager](references/js-apis-calendarmanager.md)
- [华为官方文档 - 日历账户管理](references/calendarmanager-calendar-developer.md)
- [华为官方文档 - @ohos.calendarManager](references/js-apis-calendarmanager.md)

## 完整示例代码

- [ArkTS示例 - 创建和配置日历账户](assets/create_calendar_account.ets)
- [ArkTS示例 - 查询日历账户](assets/query_calendar_account.ets)
- [ArkTS示例 - 删除日历账户](assets/delete_calendar_account.ets)
- [配置文件示例 - 权限声明](assets/module.json5)
