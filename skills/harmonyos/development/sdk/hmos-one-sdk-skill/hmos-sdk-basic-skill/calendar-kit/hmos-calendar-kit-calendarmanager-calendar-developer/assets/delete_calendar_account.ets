import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

let calendar: calendarManager.Calendar | undefined = undefined;

const calendarAccount: calendarManager.CalendarAccount = {
  name: 'MyCalendar',
  type: calendarManager.CalendarType.LOCAL,
  displayName: 'MyCalendar'
};

calendarMgr?.getCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  calendar = data;
  
  if (!calendar || calendar === null) {
    console.error('Failed to delete calendar. calendar is null');
    return;
  }
  
  // 删除指定的日历账户，删除账户后，该账户下的所有日程会全部删除。
  calendarMgr?.deleteCalendar(calendar).then(() => {
    console.info('Succeeded in deleting calendar');
    calendar = undefined;
  }).catch((err: BusinessError) => {
    console.error(`Failed to delete calendar. Code: ${err.code}, message: ${err.message}`);
  });
}).catch((err: BusinessError) => {
  console.error(`Calendar not found. Code: ${err.code}, message: ${err.message}`);
});