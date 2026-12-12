---
name: hmos-calendar-kit-event-management
description: 管理日历账户下的日程，支持创建/查询/更新/删除日程，可设置标题/时间/地点/提醒/重复规则等属性，需申请日历读写权限，适用于日程安排/会议管理/活动提醒场景
---

# 日程管理技能

## 功能描述

本技能提供Calendar Kit中日程管理的完整能力，包括日程的创建、查询、更新和删除操作。日程（Event）归属于日历账户（Calendar），需要先创建或获取Calendar对象后才能进行日程管理。

日程支持设置丰富的属性信息：
- 基本信息：标题、类型、开始时间、结束时间、是否全天日程
- 详细信息：地点、描述、参与者、时区
- 提醒设置：提醒时间（可设置多个提醒时间）
- 重复规则：支持按天/周/月/年重复，可设置重复次数、间隔、截止日期、排除日期等
- 一键服务：支持一键入会、一键追剧、一键还款等多种服务类型

日程管理分为两种创建方式：
- 方式一：通过Calendar对象的addEvent/addEvents接口直接创建日程
- 方式二：通过CalendarManager的editEvent接口跳转到系统日程创建页面

## 使用场景

### 触发词
- "创建日程"
- "添加日程"
- "查询日程"
- "更新日程"
- "修改日程"
- "删除日程"
- "日程管理"
- "日历日程"
- "会议安排"
- "活动提醒"

### 能做
- 创建单个或批量日程
- 查询指定日历账户下的所有日程
- 根据日程ID、标题、时间范围查询日程
- 更新已存在的日程信息
- 删除单个或批量日程
- 设置日程的标题、时间、地点、提醒、重复规则等属性
- 创建周期性重复日程
- 设置日程的一键服务功能

### 绝不做
- 不创建或管理其他应用创建的日历账户（除非申请了WRITE_WHOLE_CALENDAR权限）
- 不查询其他应用创建的日程（除非申请了READ_WHOLE_CALENDAR权限）
- 不删除系统默认日历账户
- 不处理与日程无关的其他日历功能
- 不推荐使用IMPORTANT类型的日程（不支持自定义提醒和一键服务）

### 补充
- 必须先申请ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR权限
- 日程归属于日历账户，必须先创建或获取Calendar对象
- 方式一创建的日程仅当前应用可管理，方式二创建的日程系统日历也可管理
- 重要日程类型不支持自定义提醒时间和一键服务跳转功能

## 调用规范和规则

### 输入约束
- 日程标题：最大5000字符
- 日程描述：最大5000字符
- 日程地点：最大5000字符
- 日程参与者数量：数组长度无限制，单个参与者姓名和邮箱最大5000字符
- 日程时间：必须为13位时间戳
- 提醒时间：单位为分钟，可为负值表示延期提醒
- 经度范围：[-180, 180]
- 纬度范围：[-90, 90]
- 日历颜色：number类型0x000000至0xFFFFFF或0x00000000至0xFFFFFFFF，string类型长度7或9（如'#FFFFFF'）

### 执行约束
- 日程创建：返回日程ID大于0表示成功，小于0表示失败
- 日程查询：无查询条件时返回日历账户下所有日程
- 日程更新：必须填写日程ID
- 日程删除：日程ID必须为整数
- 最大耗时：单次API调用不超过5秒
- 权限申请：必须在EntryAbility中申请权限并获取CalendarManager对象

### 内容约束
- 禁止使用不存在的API接口
- 禁止填写不支持的日程属性值
- 禁止创建日程时填写日程ID、instanceStartTime、instanceEndTime
- 禁止使用eval、exec等高危函数
- 禁止硬编码敏感信息（如账号密码）

### 降级约束
- 权限申请失败：提示用户手动授权或使用系统默认日历
- 日历账户创建失败：使用系统默认日历账户
- 日程创建失败：检查参数是否正确，提供错误码说明
- 查询失败：返回空数组并记录错误日志
- 更新/删除失败：验证日程ID是否存在

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 验证是否已申请ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR权限
2. 验证是否已获取CalendarManager对象
3. 验证是否已创建或获取Calendar对象

**参数准备**：
```typescript
import { abilityAccessCtrl, AbilityConstant, common, PermissionRequestResult, Permissions, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarManager } from '@kit.CalendarKit';
import { window } from '@kit.ArkUI';

export let calendarMgr: calendarManager.CalendarManager | null = null;
export let mContext: common.UIAbilityContext | null = null;

const permissions: Permissions[] = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
```

### 步骤2：申请权限和获取CalendarManager

**示例代码**：
```typescript
export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('Ability onCreate');
  }

  onDestroy(): void {
    console.info('Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    console.info('Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        console.error(`Failed to load the content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info('Succeeded in loading the content.');
    });
    
    mContext = this.context;
    let atManager = abilityAccessCtrl.createAtManager();
    atManager.requestPermissionsFromUser(mContext, permissions).then((result: PermissionRequestResult) => {
      console.info('get Permission success');
      calendarMgr = calendarManager.getCalendarManager(mContext);
    }).catch((error: BusinessError) => {
      console.error(`get Permission error, Cause: ${JSON.stringify(error)}`);
    })
  }
}
```

### 步骤3：创建或获取日历账户

**示例代码**：
```typescript
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

let calendar: calendarManager.Calendar | undefined = undefined;

const calendarAccount: calendarManager.CalendarAccount = {
  name: 'MyCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: 'MyCalendar'
};

const config: calendarManager.CalendarConfig = {
  enableReminder: true,
  color: '#aabbcc'
};

calendarMgr?.createCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  console.info(`Succeeded in creating calendar data->${JSON.stringify(data)}`);
  calendar = data;
  calendar.setConfig(config).then(() => {
    console.info(`Succeeded in setting config, data->${JSON.stringify(config)}`);
  }).catch((err: BusinessError) => {
    console.error(`Failed to set config. Code: ${err.code}, message: ${err.message}`);
  });
}).catch((error: BusinessError) => {
  console.error(`Failed to create calendar. Code: ${error.code}, message: ${error.message}`);
});
```

**降级方案**：使用默认日历账户
```typescript
calendarMgr?.getCalendar().then((data: calendarManager.Calendar) => {
  console.info(`Succeeded in getting calendar, data->${JSON.stringify(data)}`);
  calendar = data;
}).catch((err: BusinessError) => {
  console.error(`Failed to get calendar. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤4：创建日程

**方式一：通过Calendar对象创建日程**
```typescript
let eventId: number | undefined = undefined;
const date = new Date();

const event: calendarManager.Event = {
  title: 'title',
  type: calendarManager.EventType.NORMAL,
  startTime: date.getTime(),
  endTime: date.getTime() + 60 * 60 * 1000,
  reminderTime: [10],
  location: {
    location: '会议室A',
    longitude: 116.397428,
    latitude: 39.90923
  },
  description: '项目讨论会议',
  recurrenceRule: {
    recurrenceFrequency: calendarManager.RecurrenceFrequency.DAILY,
    count: 100,
    interval: 2,
    expire: date.getTime() + 60 * 60 * 1000 * 3,
    excludedDates: [date.getTime() + 60 * 60 * 1000 * 2]
  },
  service: {
    type: calendarManager.ServiceType.MEETING,
    uri: 'xxx://xxx.xxx.com/xxx',
    description: '一键服务'
  }
};

calendar.addEvent(event).then((data: number) => {
  console.info(`Succeeded in adding event, id -> ${data}`);
  eventId = data;
}).catch((err: BusinessError) => {
  console.error(`Failed to addEvent. Code: ${err.code}, message: ${err.message}`);
});
```

**方式二：通过CalendarManager跳转到系统页面创建日程**
```typescript
const eventInfo: calendarManager.Event = {
  title: 'title',
  type: calendarManager.EventType.NORMAL,
  startTime: date.getTime(),
  endTime: date.getTime() + 60 * 60 * 1000
};

calendarMgr?.editEvent(eventInfo).then((id: number): void => {
  console.info(`create Event id = ${id}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to create Event. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤5：查询日程

**查询所有日程**：
```typescript
calendar.getEvents().then((data: calendarManager.Event[]) => {
  console.info(`Succeeded in getting events, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to get events. Code: ${err.code}, message: ${err.message}`);
});
```

**根据日程ID查询**：
```typescript
const filterId = calendarManager.EventFilter.filterById([eventId]);
calendar.getEvents(filterId).then((data: calendarManager.Event[]) => {
  console.info(`Succeeded in getting events filter by eventId, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to get events. Code: ${err.code}, message: ${err.message}`);
});
```

**根据日程标题查询**：
```typescript
const filterTitle = calendarManager.EventFilter.filterByTitle('update');
calendar.getEvents(filterTitle).then((data: calendarManager.Event[]) => {
  console.info(`Succeeded in getting events filter by title, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to get events. Code: ${err.code}, message: ${err.message}`);
});
```

**根据时间范围查询**：
```typescript
const filterTime = calendarManager.EventFilter.filterByTime(1686931200000, 1687017600000);
calendar.getEvents(filterTime).then((data: calendarManager.Event[]) => {
  console.info(`Succeeded in getting events filter by time, data -> ${JSON.stringify(data)}`);
}).catch((err: BusinessError) => {
  console.error(`Failed to filter by time. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤6：更新日程

**示例代码**：
```typescript
const updateEvent: calendarManager.Event = {
  title: 'updateTitle',
  description: 'updateEventTest',
  type: calendarManager.EventType.NORMAL,
  id: eventId,
  startTime: date.getTime(),
  endTime: date.getTime() + 60 * 60 * 1000
};

calendar.updateEvent(updateEvent).then(() => {
  console.info('Succeeded in updating event');
}).catch((err: BusinessError) => {
  console.error(`Failed to update event. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤7：删除日程

**删除单个日程**：
```typescript
calendar.deleteEvent(eventId).then(() => {
  console.info('Succeeded in deleting event');
}).catch((err: BusinessError) => {
  console.error(`Failed to delete event. Code: ${err.code}, message: ${err.message}`);
});
```

**批量删除日程**：
```typescript
const eventIds: number[] = [eventId1, eventId2];
calendar.deleteEvents(eventIds).then(() => {
  console.info('Succeeded in deleting events');
}).catch((err: BusinessError) => {
  console.error(`Failed to delete events. Code: ${err.code}, message: ${err.message}`);
});
```

### 步骤8：错误处理

**统一错误处理代码**：
```typescript
try {
  await calendar.addEvent(event);
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please check calendar permissions.');
      break;
    case 401:
      console.error('Parameter error. Check event parameters.');
      break;
    case 801:
      console.error('Capability not supported on this device.');
      break;
    default:
      console.error(`Unknown error: ${err.message}`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 检查是否已申请ohos.permission.READ_CALENDAR或ohos.permission.WRITE_CALENDAR权限 |
| 401 | 参数错误 | 检查必填参数是否填写，参数类型是否正确，参数值是否在有效范围内 |
| 801 | 设备不支持此能力 | 检查设备系统版本是否满足API version要求 |

**常见参数错误场景**：
- 日程开始时间或结束时间不是13位时间戳
- 日程ID不是整数
- 日程标题超过5000字符
- 经纬度超出有效范围
- 日历颜色格式不正确

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CalendarKit": "API version 10+",
    "@kit.AbilityKit": "API version 10+",
    "@kit.BasicServicesKit": "API version 10+"
  }
}
```

### 环境要求
- HarmonyOS API version: 10+（部分接口需要更高版本）
- 元服务API: 从API version 11开始支持部分接口
- Stage模型: 仅支持Stage模型，不支持FA模型

### 常见编译问题

**问题1：模块导入错误**
```
Error: Cannot find module '@kit.CalendarKit'
```
**解决方法**：确保HarmonyOS SDK版本>=API version 10，并在ohpm.json中配置正确的依赖

**问题2：权限声明缺失或不完整**
```
Error: Permission denied / To use this API, you need to apply for the permissions
```
**解决方法**：`ohos.permission.READ_CALENDAR`与`ohos.permission.WRITE_CALENDAR`均为**user_grant**级别权限，在module.json5中声明时除`name`外**必须**填写`reason`（权限说明，引用string资源）和`usedScene`（使用场景，含abilities与when），否则编译期会产生告警且运行期权限申请失败：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.READ_CALENDAR",
        "reason": "$string:reason_calendar",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.WRITE_CALENDAR",
        "reason": "$string:reason_calendar",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```
同时需在`resources/base/element/string.json`中补充对应reason字符串资源（如`{"name":"reason_calendar","value":"用于创建、查询、更新和删除日历日程"}`），并在EntryAbility中通过`abilityAccessCtrl.createAtManager().requestPermissionsFromUser()`向用户动态申请。

**问题3：Calendar对象未初始化**
```
Error: calendar is undefined
```
**解决方法**：确保在创建日程前已成功创建或获取Calendar对象，添加null检查

**问题4：构建APP包阶段内存不足（Java OOM）**
```
ERROR: Failed ::PackageApp...
There is insufficient memory for the Java Runtime Environment to continue.
Native memory allocation (mmap) failed to map 65536 bytes.
```
**解决方法**：此错误发生在`assembleApp`打包整个.app包阶段（`app_packing_tool.jar`），并非ArkTS编译错误。验证编译是否通过只需构建HAP目标即可：
- 或`hvigorw assembleHap`替代`assembleApp`
- ArkTS编译阶段（`CompileArkTS`）成功即代表代码正确，HAP产物路径：`entry/build/default/outputs/default/entry-default-unsigned.hap`
- 若必须构建.app包，可增大JVM堆内存或关闭其他占内存进程后重试

## 常见问题与解决方法

### Q1：如何创建周期性日程？
**原因**：需要设置recurrenceRule属性
**解决方法**：
- 设置recurrenceFrequency（按天/周/月/年重复）
- 设置count（重复次数）或expire（截止日期）
- 可选设置interval（间隔）、excludedDates（排除日期）
- 示例：每天重复，共100次，每2天一次

### Q2：日程提醒时间如何设置？
**原因**：reminderTime单位为分钟，表示距开始时间的提前分钟数
**解决方法**：
- 正值：提前提醒（如10表示提前10分钟）
- 负值：延期提醒（如-5表示开始后5分钟）
- 数组：可设置多个提醒时间（如[10, 30, 60]表示提前10、30、60分钟提醒）

### Q3：如何查询特定标题的日程？
**原因**：需要使用EventFilter进行过滤
**解决方法**：
- 使用calendarManager.EventFilter.filterByTitle('标题关键词')
- 支持模糊匹配，如查询'MyEvent'可匹配'MyEvent1'

### Q4：日程创建失败返回负数ID？
**原因**：日程ID小于0表示创建失败
**解决方法**：
- 检查Event对象的必填字段是否填写
- 验证时间戳是否为13位
- 检查是否有权限问题（错误码201）
- 检查参数格式是否正确（错误码401）

### Q5：如何区分两种日程创建方式？
**原因**：两种方式创建的日程可见性不同
**解决方法**：
- addEvent方式：仅当前应用可管理，适合私有日程
- editEvent方式：系统日历可查看和修改，适合公开日程

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "calendarId": "日历账户ID",
  "eventId": "日程ID（大于0表示成功）",
  "eventTitle": "日程标题",
  "eventStartTime": "日程开始时间",
  "eventEndTime": "日程结束时间",
  "operation": "操作类型（create/query/update/delete）",
  "apiUsed": [
    "calendarManager.getCalendarManager",
    "calendarManager.createCalendar",
    "calendar.addEvent",
    "calendar.getEvents",
    "calendar.updateEvent",
    "calendar.deleteEvent"
  ]
}
```

## 参考文档

- [日程管理开发指南](references/calendarmanager-event-developer.md)
- [CalendarManager API参考](references/js-apis-calendarmanager.md)

## 完整示例代码

- [ArkTS完整示例](assets/calendar_event_example.ets)
