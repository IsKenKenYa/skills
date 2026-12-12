/**
 * 锻炼记录管理完整示例代码
 * 本示例演示如何保存、查询、删除用户锻炼记录数据
 * 
 * 前提条件:
 * 1. 已完成申请运动健康服务和配置Client ID
 * 2. 已调用healthStore.init进行初始化
 * 3. 已获取dataSourceId(参考数据源管理)
 * 4. 已获取用户授权(参考用户授权文档)
 */

import { healthStore } from '@kit.HealthServiceKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = 'ExerciseSequenceExample';
const DOMAIN = 0x0000;

/**
 * 锻炼记录管理类
 */
export class ExerciseSequenceManager {
  private context: common.UIAbilityContext;
  private dataSourceId: string;

  constructor(context: common.UIAbilityContext, dataSourceId: string) {
    this.context = context;
    this.dataSourceId = dataSourceId;
  }

  /**
   * 保存跑步锻炼记录
   * @param startTime 开始时间(Unix时间戳,毫秒)
   * @param endTime 结束时间(Unix时间戳,毫秒)
   * @param distance 跑步距离(米)
   * @param calories 卡路里消耗
   * @returns Promise<void>
   */
  async saveRunningSequence(
    startTime: number,
    endTime: number,
    distance: number,
    calories: number
  ): Promise<void> {
    try {
      // 构造跑步记录数据
      const runningSequence: healthStore.exerciseSequenceHelper.running.Model = {
        dataType: healthStore.exerciseSequenceHelper.DATA_TYPE,
        dataSourceId: this.dataSourceId,
        startTime: startTime,
        endTime: endTime,
        localDate: this.formatLocalDate(startTime),
        timeZone: '+0800',
        modifiedTime: new Date().getTime(),
        exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
        duration: endTime - startTime,
        summaries: {
          distance: {
            totalDistance: distance
          },
          calorie: {
            totalCalories: calories
          },
          speed: {
            avg: distance / ((endTime - startTime) / 1000), // 平均速度 m/s
            max: distance / ((endTime - startTime) / 1000) * 1.2 // 最大速度估算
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
            },
            {
              startTime: startTime + 10000,
              bpm: 90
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
            },
            {
              startTime: startTime + 10000,
              speed: 2.4
            }
          ]
        }
      };

      // 保存锻炼记录
      await healthStore.saveData(runningSequence);
      hilog.info(DOMAIN, TAG, 'Succeeded in saving running sequence.');
    } catch (err) {
      this.handleError('saveRunningSequence', err);
      throw err;
    }
  }

  /**
   * 查询跑步锻炼记录
   * @param startTime 开始时间(Unix时间戳,毫秒)
   * @param endTime 结束时间(Unix时间戳,毫秒)
   * @param count 查询条数(可选)
   * @returns Promise<跑步记录数组>
   */
  async readRunningSequence(
    startTime: number,
    endTime: number,
    count?: number
  ): Promise<healthStore.exerciseSequenceHelper.running.Model[]> {
    try {
      // 构造查询请求
      const sequenceReadRequest: healthStore.ExerciseSequenceReadRequest<healthStore.exerciseSequenceHelper.running.DetailFields> = {
        startTime: startTime,
        endTime: endTime,
        exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
        count: count || 10,
        sortOrder: 1, // 降序排列
        readOptions: {
          withDetails: true // 读取全部详情数据
        }
      };

      // 查询锻炼记录
      const runningSequences = await healthStore.readData<healthStore.exerciseSequenceHelper.running.Model>(sequenceReadRequest);
      hilog.info(DOMAIN, TAG, `Succeeded in reading ${runningSequences.length} running sequences.`);

      // 遍历结果
      runningSequences.forEach((sequence, index) => {
        hilog.info(DOMAIN, TAG, `[${index}] Start: ${sequence.startTime}, End: ${sequence.endTime}`);
        
        // 输出统计数据
        if (sequence.summaries) {
          Object.keys(sequence.summaries).forEach((key) => {
            hilog.info(DOMAIN, TAG, `[${index}] Summaries[${key}]: ${JSON.stringify(sequence.summaries[key])}`);
          });
        }
        
        // 输出详情数据
        if (sequence.details) {
          Object.keys(sequence.details).forEach((key) => {
            hilog.info(DOMAIN, TAG, `[${index}] Details[${key}]: ${sequence.details[key].length} points`);
          });
        }
      });

      return runningSequences;
    } catch (err) {
      this.handleError('readRunningSequence', err);
      throw err;
    }
  }

  /**
   * 删除指定跑步锻炼记录
   * @param sequence 要删除的跑步记录对象
   * @returns Promise<void>
   */
  async deleteRunningSequence(sequence: healthStore.exerciseSequenceHelper.running.Model): Promise<void> {
    try {
      await healthStore.deleteData(sequence);
      hilog.info(DOMAIN, TAG, `Succeeded in deleting running sequence at ${sequence.startTime}.`);
    } catch (err) {
      this.handleError('deleteRunningSequence', err);
      throw err;
    }
  }

  /**
   * 按条件删除跑步锻炼记录
   * @param startTime 开始时间(Unix时间戳,毫秒)
   * @param endTime 结束时间(Unix时间戳,毫秒)
   * @returns Promise<void>
   */
  async deleteRunningSequenceByRequest(startTime: number, endTime: number): Promise<void> {
    try {
      const exerciseSequenceDeleteRequest: healthStore.ExerciseSequenceDeleteRequest = {
        exerciseType: healthStore.exerciseSequenceHelper.running.EXERCISE_TYPE,
        startTime: startTime,
        endTime: endTime
      };

      await healthStore.deleteData(exerciseSequenceDeleteRequest);
      hilog.info(DOMAIN, TAG, `Succeeded in deleting running sequences between ${startTime} and ${endTime}.`);
    } catch (err) {
      this.handleError('deleteRunningSequenceByRequest', err);
      throw err;
    }
  }

  /**
   * 批量删除跑步锻炼记录
   * @param startTime 开始时间(Unix时间戳,毫秒)
   * @param endTime 结束时间(Unix时间戳,毫秒)
   * @returns Promise<number> 删除的记录数量
   */
  async batchDeleteRunningSequences(startTime: number, endTime: number): Promise<number> {
    try {
      // 先查询记录
      const sequences = await this.readRunningSequence(startTime, endTime);
      
      // 逐条删除
      for (let index = 0; index < sequences.length; index++) {
        await this.deleteRunningSequence(sequences[index]);
      }

      hilog.info(DOMAIN, TAG, `Succeeded in batch deleting ${sequences.length} sequences.`);
      return sequences.length;
    } catch (err) {
      this.handleError('batchDeleteRunningSequences', err);
      throw err;
    }
  }

  /**
   * 格式化本地日期
   * @param timestamp Unix时间戳(毫秒)
   * @returns 格式化后的日期 'MM/DD/YYYY'
   */
  private formatLocalDate(timestamp: number): string {
    const date = new Date(timestamp);
    const month = (date.getMonth() + 1).toString().padStart(2, '0');
    const day = date.getDate().toString().padStart(2, '0');
    const year = date.getFullYear().toString();
    return `${month}/${day}/${year}`;
  }

  /**
   * 错误处理
   * @param operation 操作名称
   * @param err 错误对象
   */
  private handleError(operation: string, err: any): void {
    const errorCode = err.code || 'Unknown';
    const errorMessage = err.message || 'Unknown error';

    hilog.error(DOMAIN, TAG, `Failed in ${operation}. Code: ${errorCode}, Message: ${errorMessage}`);

    // 根据错误码进行针对性处理
    switch (errorCode) {
      case 201:
        hilog.error(DOMAIN, TAG, 'Permission verification failed. Please check user authorization.');
        break;
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter error. Please check parameter values.');
        break;
      case 1002700001:
        hilog.error(DOMAIN, TAG, 'System internal error. Please try again later.');
        break;
      case 1002700002:
        hilog.error(DOMAIN, TAG, 'Database processing error.');
        break;
      case 1002701001:
        hilog.error(DOMAIN, TAG, 'Network error. Please check network connection.');
        break;
      case 1002702001:
        hilog.error(DOMAIN, TAG, 'User not logged in with HUAWEI ID.');
        break;
      case 1002702002:
        hilog.error(DOMAIN, TAG, 'Failed to obtain HUAWEI ID account information.');
        break;
      case 1002703001:
        hilog.error(DOMAIN, TAG, 'User privacy not agreed.');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: ${errorCode}`);
    }
  }
}

/**
 * 使用示例
 */
export async function exerciseSequenceExample(context: common.UIAbilityContext, dataSourceId: string): Promise<void> {
  const manager = new ExerciseSequenceManager(context, dataSourceId);

  try {
    // 示例时间参数
    const startTime = 1698040800000; // 2023-10-23 14:00:00
    const endTime = 1698042600000; // 2023-10-23 14:30:00
    const distance = 5000; // 5公里
    const calories = 300; // 300卡路里

    // 1. 保存跑步记录
    hilog.info(DOMAIN, TAG, '=== Step 1: Save running sequence ===');
    await manager.saveRunningSequence(startTime, endTime, distance, calories);

    // 2. 查询跑步记录
    hilog.info(DOMAIN, TAG, '=== Step 2: Read running sequences ===');
    const sequences = await manager.readRunningSequence(startTime, endTime, 5);

    // 3. 删除跑步记录(按指定记录)
    if (sequences.length > 0) {
      hilog.info(DOMAIN, TAG, '=== Step 3: Delete specific sequence ===');
      await manager.deleteRunningSequence(sequences[0]);
    }

    // 4. 删除跑步记录(按条件)
    hilog.info(DOMAIN, TAG, '=== Step 4: Delete sequences by request ===');
    await manager.deleteRunningSequenceByRequest(startTime, endTime);

    hilog.info(DOMAIN, TAG, '=== All operations completed successfully ===');
  } catch (err) {
    hilog.error(DOMAIN, TAG, 'Example execution failed.');
  }
}