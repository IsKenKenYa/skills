import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = 'HealthSequenceExample';
const DOMAIN = 0x0000;

// 健康记录管理：支持保存、查询、删除健康记录（夜间睡眠记录sleepRecord等），每条记录需关联数据源
export class HealthSequenceManager {
  private context: common.UIAbilityContext;
  
  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }
  
  // 必须先调用init方法初始化healthStore，才能调用其他API
  async initialize(): Promise<void> {
    try {
      await healthStore.init(this.context);
      hilog.info(DOMAIN, TAG, 'HealthStore initialized successfully.');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to initialize. Code: ${err.code}, message: ${err.message}`);
      throw err;
    }
  }
  
  // 创建数据源并返回dataSourceId，每条健康记录必须关联有效的数据源
  async createDataSource(): Promise<string> {
    try {
      const dataSource: healthStore.DataSourceBase = {
        deviceInfo: {
          uniqueId: 'health_sequence_device',
          name: 'Health Sequence Device',
          category: healthStore.DeviceCategory.MANUAL_INPUT,
          productId: '0062',
          model: 'Manual Input',
          manufacturer: 'HUAWEI',
          mac: '',
          sn: '',
          hardwareVersion: '1',
          softwareVersion: '1',
          firmwareVersion: '1',
          udid: ''
        },
        appInfo: {
          bundleName: this.context.applicationInfo.name,
          appId: '',
          appName: 'Health Sequence App',
          version: '1.0.0'
        }
      };
      
      const dataSourceId = await healthStore.insertDataSource(dataSource);
      hilog.info(DOMAIN, TAG, `DataSource created with ID: ${dataSourceId}`);
      return dataSourceId;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to create dataSource. Code: ${err.code}, message: ${err.message}`);
      throw err;
    }
  }
  
  // 保存夜间睡眠记录；dataType为sleepRecord.DATA_TYPE，dataSourceId从insertDataSource返回或readDataSource获取，时间戳为Unix毫秒
  async saveSleepRecord(dataSourceId: string): Promise<void> {
    try {
      const sleepRecord: healthStore.healthSequenceHelper.sleepRecord.Model = {
        summaries: {
          fallAsleepTime: 1695740400000,
          wakeupTime: 1695769200000,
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
        dataSourceId: dataSourceId,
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
      
      await healthStore.saveData(sleepRecord);
      hilog.info(DOMAIN, TAG, 'Sleep record saved successfully.');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to save sleep record. Code: ${err.code}, message: ${err.message}`);
      this.handleError(err);
      throw err;
    }
  }
  
  // 查询健康记录；查询时间跨度≤31天，withDetails为true表示查询包含明细数据
  async readSleepRecord(): Promise<healthStore.healthSequenceHelper.sleepRecord.Model[]> {
    try {
      const readRequest: healthStore.HealthSequenceReadRequest = {
        healthSequenceDataType: healthStore.healthSequenceHelper.sleepRecord.DATA_TYPE,
        startTime: 1695740400000,
        endTime: 1695769200000,
        readOptions: {
          // 查询包含明细数据
          withDetails: true
        }
      };
      
      const sleepRecords = await healthStore.readData(readRequest);
      hilog.info(DOMAIN, TAG, `Read ${sleepRecords.length} sleep records.`);
      
      sleepRecords.forEach((record) => {
        hilog.info(DOMAIN, TAG, `Sleep record: startTime=${record.startTime}, endTime=${record.endTime}`);
        if (record.summaries) {
          hilog.info(DOMAIN, TAG, `Sleep score: ${record.summaries.sleepScore}`);
        }
      });
      
      return sleepRecords;
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to read sleep records. Code: ${err.code}, message: ${err.message}`);
      this.handleError(err);
      throw err;
    }
  }
  
  // 删除指定的健康记录（按记录对象逐条删除）
  async deleteSleepRecordByObject(records: healthStore.HealthSequence[]): Promise<void> {
    try {
      for (const record of records) {
        await healthStore.deleteData(record);
      }
      hilog.info(DOMAIN, TAG, `Deleted ${records.length} sleep records successfully.`);
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to delete sleep records. Code: ${err.code}, message: ${err.message}`);
      this.handleError(err);
      throw err;
    }
  }
  
  // 根据请求条件批量删除健康记录（按数据类型和时间范围）
  async deleteSleepRecordByRequest(): Promise<void> {
    try {
      const deleteRequest: healthStore.HealthSequenceDeleteRequest = {
        healthSequenceDataType: healthStore.healthSequenceHelper.sleepRecord.DATA_TYPE,
        startTime: 1695740400000,
        endTime: 1695769200000
      };
      
      await healthStore.deleteData(deleteRequest);
      hilog.info(DOMAIN, TAG, 'Sleep records deleted by request successfully.');
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Failed to delete sleep records. Code: ${err.code}, message: ${err.message}`);
      this.handleError(err);
      throw err;
    }
  }
  
  // 错误码处理：201权限验证失败；401参数错误；1002700001系统内部错误或设备不支持(Wearable)；1002700002数据库处理错误；1002701001网络错误；1002702001/1002702002账号错误；1002703001用户隐私未同意
  private handleError(error: any): void {
    switch (error.code) {
      case 201:
        hilog.error(DOMAIN, TAG, 'Permission verification failed. Please check user authorization.');
        break;
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter error. Please check mandatory parameters.');
        break;
      case 1002700001:
        hilog.error(DOMAIN, TAG, 'System internal error or device not supported.');
        break;
      case 1002700002:
        hilog.error(DOMAIN, TAG, 'Database processing error.');
        break;
      case 1002701001:
        hilog.error(DOMAIN, TAG, 'Network error. Please check network connection.');
        break;
      case 1002702001:
        hilog.error(DOMAIN, TAG, 'Account error. User not logged in with HUAWEI ID.');
        break;
      case 1002702002:
        hilog.error(DOMAIN, TAG, 'Account error. Failed to obtain account information.');
        break;
      case 1002703001:
        hilog.error(DOMAIN, TAG, 'User privacy not agreed.');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: ${error.message}`);
    }
  }
}

export async function healthSequenceExample(context: common.UIAbilityContext): Promise<void> {
  const manager = new HealthSequenceManager(context);
  
  try {
    await manager.initialize();
    
    const dataSourceId = await manager.createDataSource();
    
    await manager.saveSleepRecord(dataSourceId);
    
    const records = await manager.readSleepRecord();
    
    if (records.length > 0) {
      await manager.deleteSleepRecordByObject(records);
    }
    
    hilog.info(DOMAIN, TAG, 'Health sequence example completed successfully.');
  } catch (err) {
    hilog.error(DOMAIN, TAG, `Health sequence example failed. Error: ${err.message}`);
  }
}