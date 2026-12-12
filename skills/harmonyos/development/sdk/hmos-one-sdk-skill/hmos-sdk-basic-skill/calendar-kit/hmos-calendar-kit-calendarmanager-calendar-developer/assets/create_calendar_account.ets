import { BusinessError } from '@kit.BasicServicesKit';
import { calendarMgr } from '../entryability/EntryAbility';
import { calendarManager } from '@kit.CalendarKit';

let calendar: calendarManager.Calendar | undefined = undefined;

// 指定日历账户信息
const calendarAccount: calendarManager.CalendarAccount = {
  // 日历账户名称
  name: 'MyCalendar',
  // 日历账户类型
  type: calendarManager.CalendarType.LOCAL,
  // 日历账户显示名称，该字段如果不填，创建的日历账户在界面显示为空字符串。
  displayName: 'MyCalendar'
};

// 创建日历账户之前，开发者需要先根据账户信息进行查询，如果账户不存在则抛出异常信息，捕获到异常再进行日历账户的创建，否则可能会出现账户重复创建的问题。
calendarMgr?.getCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
  console.info('Calendar already exists');
  calendar = data;
}).catch((error: BusinessError) => {
  // 创建日历账户
  calendarMgr?.createCalendar(calendarAccount).then((data: calendarManager.Calendar) => {
    console.info(`Succeeded in creating calendar data->${JSON.stringify(data)}`);
    calendar = data;
    
    // 请确保日历账户创建成功后，再进行后续相关操作
    // 日历配置信息
    const config: calendarManager.CalendarConfig = {
      // 打开日程提醒
      enableReminder: true,
      // 设置日历账户颜色
      color: '#aabbcc'
    };
    
    // 设置日历配置信息
    data.setConfig(config).then(() => {
      console.info(`Succeeded in setting config, data->${JSON.stringify(config)}`);
    }).catch((err: BusinessError) => {
      console.error(`Failed to set config. Code: ${err.code}, message: ${err.message}`);
    });
  }).catch((error: BusinessError) => {
    console.error(`Failed to create calendar. Code: ${error.code}, message: ${error.message}`);
  });
});