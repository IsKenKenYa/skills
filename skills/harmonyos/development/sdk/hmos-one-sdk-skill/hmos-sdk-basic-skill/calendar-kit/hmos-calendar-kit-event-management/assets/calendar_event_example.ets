import { abilityAccessCtrl, AbilityConstant, common, PermissionRequestResult, Permissions, UIAbility, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { calendarManager } from '@kit.CalendarKit';
import { window } from '@kit.ArkUI';

export let calendarMgr: calendarManager.CalendarManager | null = null;
export let mContext: common.UIAbilityContext | null = null;
export let calendar: calendarManager.Calendar | undefined = undefined;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    console.info('Ability onCreate');
  }

  onDestroy(): void {
    console.info('Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // 主窗口已创建，请为此Ability设置主页
    console.info('Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        console.error(`Failed to load the content. Code: ${err.code}, message: ${err.message}`);
        return;
      }
      console.info('Succeeded in loading the content.');
    });
    
    mContext = this.context;
    // 申请权限：使用Calendar Kit时，需要在module.json5中声明读写日历日程所需的权限ohos.permission.READ_CALENDAR和ohos.permission.WRITE_CALENDAR。
    const permissions: Permissions[] = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
    let atManager = abilityAccessCtrl.createAtManager();
    
    atManager.requestPermissionsFromUser(mContext, permissions).then((result: PermissionRequestResult) => {
      console.info('get Permission success');
      // 根据上下文获取CalendarManager对象，用于管理日历。
      calendarMgr = calendarManager.getCalendarManager(mContext);
      initCalendar();
    }).catch((error: BusinessError) => {
      console.error(`get Permission error, Cause: ${JSON.stringify(error)}`);
    })
  }

  onWindowStageDestroy(): void {
    // 主窗口已销毁，释放 UI 相关资源
    console.info('Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability 进入前台
    console.info('Ability onForeground');
  }

  onBackground(): void {
    // Ability 进入后台
    console.info('Ability onBackground');
  }
}

async function initCalendar(): Promise<void> {
  // 指定日历账户信息
  const calendarAccount: calendarManager.CalendarAccount = {
    name: 'MyCalendar',
    type: calendarManager.CalendarType.LOCAL,
    // 日历账户显示名称，该字段如果不填，创建的日历账户在界面显示为空字符串。
    displayName: 'MyCalendar'
  };

  // 日历配置信息
  const config: calendarManager.CalendarConfig = {
    // 打开日程提醒
    enableReminder: true,
    // 设置日历账户颜色
    color: '#aabbcc'
  };

  try {
    // 创建日历账户，请确保日历账户创建成功后，再进行相关日程的管理
    calendar = await calendarMgr?.createCalendar(calendarAccount);
    if (calendar) {
      // 设置日历配置信息，打开日程提醒、设置日历账户颜色
      await calendar.setConfig(config);
      console.info(`Succeeded in creating and configuring calendar`);
    }
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create calendar. Code: ${err.code}, message: ${err.message}`);
    await getDefaultCalendar();
  }
}

async function getDefaultCalendar(): Promise<void> {
  try {
    calendar = await calendarMgr?.getCalendar();
    console.info(`Succeeded in getting default calendar`);
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to get default calendar. Code: ${err.code}, message: ${err.message}`);
  }
}

// 在当前日历账户下添加日历日程，注意入参中不需要填写日程id。
export async function createSimpleEvent(title: string, startTime: number, endTime: number): Promise<number | undefined> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return undefined;
  }

  const event: calendarManager.Event = {
    // 日程标题
    title: title,
    // 日程类型
    type: calendarManager.EventType.NORMAL,
    // 日程开始时间
    startTime: startTime,
    // 日程结束时间
    endTime: endTime
  };

  try {
    // 日程创建成功后会返回一个日程id，作为日程的唯一标识，后续可按照日程id进行指定日程的更新或删除。
    const eventId = await calendar.addEvent(event);
    console.info(`Succeeded in creating event, id: ${eventId}`);
    return eventId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create event. Code: ${err.code}, message: ${err.message}`);
    return undefined;
  }
}

export async function createFullEvent(
  title: string,
  startTime: number,
  endTime: number,
  location?: string,
  description?: string,
  reminderMinutes?: number[]
): Promise<number | undefined> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return undefined;
  }

  const event: calendarManager.Event = {
    // 日程标题
    title: title,
    // 日程类型
    type: calendarManager.EventType.NORMAL,
    // 日程开始时间
    startTime: startTime,
    // 日程结束时间
    endTime: endTime,
    description: description || '',
    // 距开始时间提前10分钟提醒
    reminderTime: reminderMinutes || [10]
  };

  if (location) {
    event.location = {
      location: location,
      longitude: 116.397428,
      latitude: 39.90923
    };
  }

  try {
    const eventId = await calendar.addEvent(event);
    console.info(`Succeeded in creating full event, id: ${eventId}`);
    return eventId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create full event. Code: ${err.code}, message: ${err.message}`);
    return undefined;
  }
}

export async function createRecurringEvent(
  title: string,
  startTime: number,
  endTime: number,
  recurrenceFrequency: calendarManager.RecurrenceFrequency,
  count?: number,
  interval?: number
): Promise<number | undefined> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return undefined;
  }

  const event: calendarManager.Event = {
    // 日程标题
    title: title,
    // 日程类型
    type: calendarManager.EventType.NORMAL,
    // 日程开始时间
    startTime: startTime,
    // 日程结束时间
    endTime: endTime,
    // 日程重复规则，可选属性。如果日程为周期性日程需要填写该属性。
    recurrenceRule: {
      // 日程重复规则类型，支持按天、按周、按月、按年重复
      recurrenceFrequency: recurrenceFrequency,
      // 日程重复次数，该字段和expire属性只需要填写一个，如果两个都填写按照count属性计算。
      count: count || 10,
      // 重复日程间隔时间，与recurrenceFrequency相关
      interval: interval || 1
    }
  };

  try {
    const eventId = await calendar.addEvent(event);
    console.info(`Succeeded in creating recurring event, id: ${eventId}`);
    return eventId;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to create recurring event. Code: ${err.code}, message: ${err.message}`);
    return undefined;
  }
}

// 查询当前日历账户下的所有日程。当没有查询条件和查询字段时，可查询指定日历账户下的所有日程。
// 由于涉及数据隐私安全，进行了权限管控的应用无法获取其他创建的日程信息。
export async function queryAllEvents(): Promise<calendarManager.Event[]> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return [];
  }

  try {
    const events = await calendar.getEvents();
    console.info(`Succeeded in querying all events, count: ${events.length}`);
    return events;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to query all events. Code: ${err.code}, message: ${err.message}`);
    return [];
  }
}

export async function queryEventById(eventId: number): Promise<calendarManager.Event[]> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return [];
  }

  try {
    // 根据日程id查询
    const filter = calendarManager.EventFilter.filterById([eventId]);
    const events = await calendar.getEvents(filter);
    console.info(`Succeeded in querying event by id, count: ${events.length}`);
    return events;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to query event by id. Code: ${err.code}, message: ${err.message}`);
    return [];
  }
}

export async function queryEventByTitle(titleKeyword: string): Promise<calendarManager.Event[]> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return [];
  }

  try {
    // 根据日程标题查询
    const filter = calendarManager.EventFilter.filterByTitle(titleKeyword);
    const events = await calendar.getEvents(filter);
    console.info(`Succeeded in querying events by title, count: ${events.length}`);
    return events;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to query events by title. Code: ${err.code}, message: ${err.message}`);
    return [];
  }
}

export async function queryEventByTime(startTime: number, endTime: number): Promise<calendarManager.Event[]> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return [];
  }

  try {
    // 根据日程开始和结束时间查询
    const filter = calendarManager.EventFilter.filterByTime(startTime, endTime);
    const events = await calendar.getEvents(filter);
    console.info(`Succeeded in querying events by time, count: ${events.length}`);
    return events;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to query events by time. Code: ${err.code}, message: ${err.message}`);
    return [];
  }
}

// 按照日程id进行指定日程的更新，更新日程相关信息。入参Event需要填写被修改日程的id。
export async function updateEvent(
  eventId: number,
  newTitle?: string,
  newDescription?: string,
  newStartTime?: number,
  newEndTime?: number
): Promise<boolean> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return false;
  }

  const events = await queryEventById(eventId);
  if (events.length === 0) {
    console.error('Event not found');
    return false;
  }

  const originalEvent = events[0];
  const updateEvent: calendarManager.Event = {
    id: eventId,
    title: newTitle || originalEvent.title,
    type: originalEvent.type,
    description: newDescription || originalEvent.description,
    startTime: newStartTime || originalEvent.startTime,
    endTime: newEndTime || originalEvent.endTime
  };

  try {
    await calendar.updateEvent(updateEvent);
    console.info(`Succeeded in updating event, id: ${eventId}`);
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to update event. Code: ${err.code}, message: ${err.message}`);
    return false;
  }
}

// 按照日程id进行指定日程的删除。可以通过deleteEvent()接口进行单个日程的删除。
export async function deleteEvent(eventId: number): Promise<boolean> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return false;
  }

  try {
    await calendar.deleteEvent(eventId);
    console.info(`Succeeded in deleting event, id: ${eventId}`);
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to delete event. Code: ${err.code}, message: ${err.message}`);
    return false;
  }
}

// 通过deleteEvents()接口批量删除指定日程。
export async function deleteMultipleEvents(eventIds: number[]): Promise<boolean> {
  if (!calendar) {
    console.error('Calendar not initialized');
    return false;
  }

  try {
    await calendar.deleteEvents(eventIds);
    console.info(`Succeeded in deleting multiple events, count: ${eventIds.length}`);
    return true;
  } catch (error) {
    const err = error as BusinessError;
    console.error(`Failed to delete multiple events. Code: ${err.code}, message: ${err.message}`);
    return false;
  }
}