/**
 * 获取诈骗通话记录完整示例
 * 
 * 本示例展示如何使用Device Security Kit的selectFraudCallLog接口
 * 拉起诈骗通话记录选择器并获取用户选择的通话记录信息
 * 
 * 功能说明:
 * - 拉起系统诈骗通话记录选择器UI
 * - 获取用户选择的诈骗通话记录详情
 * - 支持设置最大可选项数(1-50条)
 * - 处理各种错误情况
 * 
 * 使用限制:
 * - 仅支持手机、平板设备
 * - 仅限反诈类应用使用
 * - 需申请ohos.permission.USE_FRAUD_CALL_LOG_PICKER权限
 * - API版本:5.0.3(15)及以上
 */

import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

const TAG = "FraudCallLogExample";
const DOMAIN = 0xFF00;

/**
 * 诈骗通话记录管理类
 * 提供完整的诈骗通话记录获取和处理功能
 */
export class FraudCallLogManager {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /**
   * 拉起诈骗通话记录选择器并获取用户选择的记录
   * 
   * @param maxSelectNumber 最大可选数量,默认5条,范围1-50
   * @returns 返回诈骗通话记录结果,如果用户取消或出错则返回null
   */
  async selectFraudCallLogs(maxSelectNumber: number = 5): Promise<antifraudPicker.AntifraudCallLogResult | null> {
    try {
      // 参数校验
      if (!this.validateMaxSelectNumber(maxSelectNumber)) {
        hilog.error(DOMAIN, TAG, 'Invalid maxSelectNumber: %{public}d', maxSelectNumber);
        return null;
      }

      // 准备选项参数
      let options: antifraudPicker.AntifraudCallLogOptions = {
        maxSelectNumber: maxSelectNumber
      };

      hilog.info(DOMAIN, TAG, 
        'Starting fraud call log selector, max %{public}d items', 
        maxSelectNumber);

      // 调用API拉起选择器，拉起诈骗通话记录选择器并获取用户选择的诈骗通话记录信息，使用 Promise 异步回调
      const result: antifraudPicker.AntifraudCallLogResult = 
        await antifraudPicker.selectFraudCallLog(this.context, options);

      // 处理结果
      if (result && result.callLogInfo && result.callLogInfo.length > 0) {
        hilog.info(DOMAIN, TAG, 
          'User selected %{public}d fraud call logs', 
          result.callLogInfo.length);
        
        this.logCallLogDetails(result.callLogInfo);
        return result;
      } else {
        hilog.info(DOMAIN, TAG, 'User canceled or no call logs selected');
        return null;
      }

    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, 
        'Failed to select fraud call log: code=%{public}d, message=%{public}s',
        e.code, e.message);
      
      this.handleSelectError(e);
      return null;
    }
  }

  /**
   * 校验maxSelectNumber参数
   * 
   * @param number 待校验的数值
   * @returns 是否有效
   */
  private validateMaxSelectNumber(number: number): boolean {
    return number >= 1 && number <= 50;
  }

  /**
   * 打印通话记录详情日志
   * 
   * @param callLogs 通话记录列表
   */
  private logCallLogDetails(callLogs: antifraudPicker.SingleAntifraudCallLogInfo[]): void {
    callLogs.forEach((log, index) => {
      hilog.info(DOMAIN, TAG, 
        'Call log %{public}d: number=%{public}s, name=%{public}s, time=%{public}d, duration=%{public}d ms, type=%{public}d',
        index + 1,
        log.callerNumber,
        log.callerName,
        log.receivingTime,
        log.callDuration,
        log.callLogType
      );
    });
  }

  /**
   * 处理选择过程中的错误
   * 
   * @param error 业务错误对象
   */
  private handleSelectError(error: BusinessError): void {
    const errorMessages = new Map<number, string>([
      [201, '权限不足:应用缺少ohos.permission.USE_FRAUD_CALL_LOG_PICKER权限'],
      [401, '参数错误:请检查参数是否正确'],
      [1017100001, '未知错误:请稍后重试'],
      [1017100002, '设备不支持:此功能仅支持手机和平板设备']
    ]);

    const message = errorMessages.get(error.code) || `未处理的错误:${error.code}`;
    hilog.error(DOMAIN, TAG, 'Error: %{public}s', message);

    // 可在此处添加UI提示逻辑
    // 例如:显示错误对话框或Toast提示
  }

  /**
   * 处理诈骗通话记录
   * 
   * @param result 诈骗通话记录结果
   * @returns 处理后的数据数组
   */
  async processCallLogs(result: antifraudPicker.AntifraudCallLogResult): Promise<ProcessedCallLogData[]> {
    const processedData: ProcessedCallLogData[] = [];

    for (const log of result.callLogInfo) {
      // 提取和转换数据
      const data: ProcessedCallLogData = {
        number: log.callerNumber,
        name: log.callerName,
        callType: this.getCallTypeName(log.callLogType),
        timestamp: log.receivingTime,
        formattedTime: this.formatTime(log.receivingTime),
        duration: log.callDuration,
        formattedDuration: this.formatDuration(log.callDuration)
      };

      processedData.push(data);

      // 可在此处添加上报逻辑
      // await this.reportFraudCall(log);
    }

    hilog.info(DOMAIN, TAG, 'Processed %{public}d call logs', processedData.length);
    return processedData;
  }

  /**
   * 获取通话类型名称
   * 
   * @param type 通话类型码(0:来电, 1:拨出)
   * @returns 通话类型名称
   */
  private getCallTypeName(type: number): string {
    return type === 0 ? '来电' : '拨出';
  }

  /**
   * 格式化时间戳为可读字符串
   * 
   * @param timestamp 时间戳(毫秒)
   * @returns 格式化的时间字符串
   */
  private formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const year = date.getFullYear();
    const month = date.getMonth() + 1;
    const day = date.getDate();
    const hours = date.getHours().toString().padStart(2, '0');
    const minutes = date.getMinutes().toString().padStart(2, '0');
    
    return `${year}-${month}-${day} ${hours}:${minutes}`;
  }

  /**
   * 格式化通话时长为可读字符串
   * 
   * @param duration 通话时长(毫秒)
   * @returns 格式化的时长字符串
   */
  private formatDuration(duration: number): string {
    const totalSeconds = Math.floor(duration / 1000);
    const minutes = Math.floor(totalSeconds / 60);
    const seconds = totalSeconds % 60;
    
    if (minutes > 0) {
      return `${minutes}分${seconds}秒`;
    } else {
      return `${seconds}秒`;
    }
  }

  /**
   * 举报诈骗通话(示例实现)
   * 
   * @param logInfo 通话记录信息
   */
  private async reportFraudCall(logInfo: antifraudPicker.SingleAntifraudCallLogInfo): Promise<void> {
    // 此处为示例实现,实际应根据业务需求实现上报逻辑
    hilog.info(DOMAIN, TAG, 
      'Reporting fraud call: number=%{public}s, time=%{public}s',
      logInfo.callerNumber,
      this.formatTime(logInfo.receivingTime)
    );

    // 示例:构造上报数据
    const reportData = {
      number: logInfo.callerNumber,
      time: logInfo.receivingTime,
      duration: logInfo.callDuration,
      type: logInfo.callLogType,
      name: logInfo.callerName
    };

    // 示例:上报到服务器(需要实现具体上报逻辑)
    // await this.uploadToServer(reportData);
  }

  /**
   * 上报数据到服务器(示例)
   * 
   * @param data 待上报的数据
   */
  private async uploadToServer(data: any): Promise<void> {
    // 此处为示例,实际应实现HTTP请求等上报逻辑
    hilog.info(DOMAIN, TAG, 'Uploading data to server');
    
    // 示例HTTP请求代码(需要根据实际情况调整)
    // try {
    //   const response = await fetch('https://your-server.com/report', {
    //     method: 'POST',
    //     headers: { 'Content-Type': 'application/json' },
    //     body: JSON.stringify(data)
    //   });
    //   hilog.info(DOMAIN, TAG, 'Upload success');
    // } catch (error) {
    //   hilog.error(DOMAIN, TAG, 'Upload failed: %{public}s', error);
    // }
  }
}

/**
 * 处理后的通话记录数据结构
 */
export interface ProcessedCallLogData {
  number: string;          // 通话号码
  name: string;            // 来电方名称
  callType: string;        // 通话类型(来电/拨出)
  timestamp: number;       // 原始时间戳
  formattedTime: string;   // 格式化的时间字符串
  duration: number;        // 原始时长(毫秒)
  formattedDuration: string; // 格式化的时长字符串
}

/**
 * UI页面示例:展示如何使用FraudCallLogManager
 */
@Entry
@Component
struct FraudCallLogPage {
  @State callLogs: ProcessedCallLogData[] = [];
  @State isLoading: boolean = false;
  @State errorMessage: string = '';

  private manager: FraudCallLogManager | null = null;

  aboutToAppear() {
    // 初始化管理器(需要传入AbilityContext)
    // 注意:在真实应用中,应从Ability中获取context
    // this.manager = new FraudCallLogManager(this.context);
  }

  /**
   * 拉起选择器并获取诈骗通话记录
   */
  async selectCallLogs() {
    if (!this.manager) {
      this.errorMessage = '管理器未初始化';
      return;
    }

    this.isLoading = true;
    this.errorMessage = '';

    try {
      const result = await this.manager.selectFraudCallLogs(5);
      
      if (result) {
        this.callLogs = await this.manager.processCallLogs(result);
      } else {
        this.errorMessage = '用户取消选择或未选择任何记录';
      }
    } catch (error) {
      this.errorMessage = '获取通话记录失败';
      hilog.error(DOMAIN, TAG, 'Error: %{public}s', error);
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 标题
      Text('诈骗通话记录示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 });

      // 选择按钮
      Button('选择诈骗通话记录')
        .width('80%')
        .height(50)
        .onClick(() => {
          this.selectCallLogs();
        })
        .margin({ bottom: 20 });

      // 加载状态
      if (this.isLoading) {
        LoadingProgress()
          .width(50)
          .height(50)
          .margin({ top: 20 });
      }

      // 错误提示
      if (this.errorMessage) {
        Text(this.errorMessage)
          .fontSize(16)
          .fontColor(Color.Red)
          .margin({ top: 10, bottom: 10 });
      }

      // 通话记录列表
      if (this.callLogs.length > 0) {
        Text(`已选择 ${this.callLogs.length} 条记录`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 20, bottom: 10 });

        List() {
          ForEach(this.callLogs, (log: ProcessedCallLogData, index: number) => {
            ListItem() {
              CallLogItem({ log: log })
            }
          });
        }
        .width('90%')
        .height('60%')
        .margin({ top: 10 });
      }
    }
    .width('100%')
    .height('100%')
    .padding(20);
  }
}

/**
 * 通话记录项组件
 */
@Component
struct CallLogItem {
  @Prop log: ProcessedCallLogData;

  build() {
    Column() {
      Row() {
        Text(`${this.log.callType}`)
          .fontSize(14)
          .fontColor(this.log.callType === '来电' ? Color.Blue : Color.Orange)
          .margin({ right: 10 });

        Text(this.log.number)
          .fontSize(16)
          .fontWeight(FontWeight.Bold);
      }
      .width('100%')
      .justifyContent(FlexAlign.Start);

      Row() {
        Text(`联系人: ${this.log.name || '未知'}`)
          .fontSize(14)
          .fontColor(Color.Gray)
          .margin({ right: 20 });

        Text(this.log.formattedDuration)
          .fontSize(14)
          .fontColor(Color.Gray);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .margin({ top: 5 });

      Text(this.log.formattedTime)
        .fontSize(12)
        .fontColor(Color.Gray)
        .margin({ top: 5 });
    }
    .width('100%')
    .padding(15)
    .backgroundColor('#F5F5F5')
    .borderRadius(8)
    .margin({ bottom: 10 });
  }
}

/**
 * 使用示例:在UI Ability中调用
 */
export default class EntryAbility extends UIAbility {
  windowStage: window.WindowStage | null = null;

  onWindowStageCreate(windowStage: window.WindowStage): void {
    this.windowStage = windowStage;

    // 创建FraudCallLogManager实例
    const manager = new FraudCallLogManager(this.context);

    // 示例:在应用启动时自动获取诈骗通话记录
    // 注意:实际应用中应由用户触发,不应自动调用
    hilog.info(DOMAIN, TAG, 'Ability created, FraudCallLogManager initialized');

    // 加载主页面
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, 'Failed to load content: %{public}s', err.message);
        return;
      }
      hilog.info(DOMAIN, TAG, 'Succeeded in loading content');
    });
  }

  /**
   * 示例方法:获取并处理诈骗通话记录
   */
  async exampleGetFraudCallLogs(): Promise<void> {
    const manager = new FraudCallLogManager(this.context);

    // 获取用户选择的通话记录
    const result = await manager.selectFraudCallLogs(5);

    if (result) {
      // 处理通话记录
      const processedData = await manager.processCallLogs(result);
      
      // 输出处理结果
      hilog.info(DOMAIN, TAG, 'Processed %{public}d call logs', processedData.length);
      
      for (const data of processedData) {
        hilog.info(DOMAIN, TAG,
          'Number: %{public}s, Type: %{public}s, Time: %{public}s, Duration: %{public}s',
          data.number,
          data.callType,
          data.formattedTime,
          data.formattedDuration
        );
      }
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'Ability destroyed');
  }
}

/**
 * 配置文件示例:module.json5中的权限声明
 * 
 * 在实际应用中,需要在module.json5中添加以下配置:
 * 
 * {
 *   "module": {
 *     "name": "entry",
 *     "type": "entry",
 *     "requestPermissions": [
 *       {
 *         "name": "ohos.permission.USE_FRAUD_CALL_LOG_PICKER",
 *         "reason": "$string:permission_reason",
 *         "usedScene": {
 *           "abilities": ["EntryAbility"],
 *           "when": "inuse"
 *         }
 *       }
 *     ]
 *   }
 * }
 * 
 * 并在string.json中添加权限说明:
 * 
 * {
 *   "string": [
 *     {
 *       "name": "permission_reason",
 *       "value": "用于获取诈骗通话记录以进行举报和分析,保护用户财产安全"
 *     }
 *   ]
 * }
 */

/**
 * 错误处理最佳实践:
 * 
 * 1. 权限错误(201):
 *    - 检查module.json5中的权限声明
 *    - 确认已通过AGC申请权限证书
 *    - 引导用户到设置页面授权
 * 
 * 2. 参数错误(401):
 *    - 检查context是否为有效的UIAbilityContext
 *    - 检查maxSelectNumber是否在1-50范围内
 *    - 确保参数类型正确
 * 
 * 3. 设备不支持(1017100002):
 *    - 检查设备类型(仅支持phone和tablet)
 *    - 在UI中友好提示用户
 *    - 提供降级方案或替代功能
 * 
 * 4. 未知错误(1017100001):
 *    - 记录详细错误日志
 *    - 提示用户稍后重试
 *    - 如持续出现,联系技术支持
 */

/**
 * 数据安全建议:
 * 
 * 1. 仅提取必要的通话记录信息
 * 2. 不要长期存储通话记录数据
 * 3. 上报前对敏感信息进行加密或脱敏
 * 4. 明确告知用户数据用途
 * 5. 遵守隐私保护相关法律法规
 * 6. 仅用于反诈业务,禁止他用
 */