/**
 * 获取诈骗消息完整示例代码
 * 功能：演示如何使用 Device Security Kit 的 selectFraudMessage 接口获取诈骗消息信息
 * 适用场景：反诈类应用举报诈骗消息、分析诈骗模式等
 * API版本：5.0.3(15)及以上；权限：ohos.permission.USE_FRAUD_MESSAGES_PICKER（受限权限，需ACL申请）
 * 设备限制：仅支持手机和平板设备，仅限反诈类应用使用
 */

import { antifraudPicker } from '@kit.DeviceSecurityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const TAG = "AntifraudPickerDemo";
const DOMAIN = 0x0000;

/**
 * 主功能函数：获取诈骗消息信息
 * @param context 应用上下文
 * @param maxSelectNumber 最大选择数量（可选，默认5）
 */
async function selectFraudMessages(
  context: common.Context,
  maxSelectNumber: number = 5
): Promise<void> {
  try {
    hilog.info(DOMAIN, TAG, '开始获取诈骗消息，最大选择数量：%d', maxSelectNumber);
    
    // 1. 准备请求参数
    let options: antifraudPicker.AntifraudMessageOptions = {
      maxSelectNumber: maxSelectNumber  // 设置最大可选项数，范围1-50
    };
    
    // 2. 调用 selectFraudMessage 接口，拉起诈骗消息选择器并获取用户选择的诈骗消息信息，使用 Promise 异步回调
    const result: antifraudPicker.AntifraudMessageResult = 
      await antifraudPicker.selectFraudMessage(context, options);
    
    // 3. 处理返回结果
    if (result && result.messageInfo && result.messageInfo.length > 0) {
      hilog.info(DOMAIN, TAG, '成功获取到 %d 条诈骗消息', result.messageInfo.length);
      
      // 4. 遍历处理每条消息
      for (let index = 0; index < result.messageInfo.length; index++) {
        let message = result.messageInfo[index];
        processSingleMessage(message, index);
      }
      
      // 5. 执行业务处理
      handleBusinessLogic(result.messageInfo);
      
    } else {
      hilog.info(DOMAIN, TAG, '用户未选择任何诈骗消息');
      showEmptyResultMessage();
    }
    
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    handleSelectFraudMessageError(e);
  }
}

/**
 * 处理单条诈骗消息
 * @param message 单条诈骗消息信息
 * @param index 消息索引
 */
function processSingleMessage(
  message: antifraudPicker.SingleAntifraudMessageInfo,
  index: number
): void {
  hilog.info(DOMAIN, TAG, '--- 第 %d 条消息 ---', index + 1);
  
  // 基本信息展示
  hilog.info(DOMAIN, TAG, '发送方号码：%s', message.senderNumber);
  hilog.info(DOMAIN, TAG, '发送方名称：%s', message.senderName);
  hilog.info(DOMAIN, TAG, '归属地：%s', message.senderPlace);
  hilog.info(DOMAIN, TAG, '接收时间：%d (毫秒)', message.receivingTime);
  hilog.info(DOMAIN, TAG, '消息类型：%s (%s)', 
             message.messageType, 
             message.messageType === '0' ? '短信' : '彩信');
  
  // 消息内容（注意敏感信息处理），messageContent 最长17152个字符
  hilog.info(DOMAIN, TAG, '消息内容长度：%d 字符', message.messageContent.length);
  
  // 彩信附件处理
  if (message.messageType === '1') {
    handleMmsMessage(message);
  }
}

/**
 * 处理彩信消息附件
 * @param message 彩信消息信息
 */
function handleMmsMessage(message: antifraudPicker.SingleAntifraudMessageInfo): void {
  hilog.info(DOMAIN, TAG, '彩信主题：%s', message.mmsSubject || '无主题');
  
  if (message.mmsAttachments && message.mmsAttachments.length > 0) {
    hilog.info(DOMAIN, TAG, '彩信附件数量：%d', message.mmsAttachments.length);
    
    for (let attachment of message.mmsAttachments) {
      let attachmentTypeName = getAttachmentTypeName(attachment.attachmentType);
      hilog.info(DOMAIN, TAG, '附件类型：%d (%s)', 
                 attachment.attachmentType, attachmentTypeName);
      hilog.info(DOMAIN, TAG, '附件URI：%s', attachment.uri);
    }
  } else {
    hilog.info(DOMAIN, TAG, '彩信无附件');
  }
}

/**
 * 获取附件类型名称
 * @param attachmentType 附件类型编号
 * @returns 附件类型名称
 */
function getAttachmentTypeName(attachmentType: number): string {
  const typeMap: Record<number, string> = {
    [-1]: '彩信未下载',
    0: 'smil文件',
    1: '图片',
    2: '视频',
    3: '音频',
    4: '联系人卡片',
    5: '主题',
    6: '幻灯片',
    7: '文本',
    8: '位置'
  };
  return typeMap[attachmentType] || '未知类型';
}

/**
 * 业务处理逻辑：举报诈骗消息
 * @param messages 诈骗消息列表
 */
function handleBusinessLogic(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  // 1. 记录诈骗消息统计信息
  logStatistics(messages);
  
  // 2. 提交举报（示例）
  submitFraudReports(messages);
  
  // 3. 分析诈骗模式（示例）
  analyzeFraudPatterns(messages);
  
  // 4. 更新数据库（示例）
  updateFraudDatabase(messages);
}

/**
 * 记录统计信息
 * @param messages 消息列表
 */
function logStatistics(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  let smsCount = 0;
  let mmsCount = 0;
  
  for (let message of messages) {
    if (message.messageType === '0') {
      smsCount++;
    } else if (message.messageType === '1') {
      mmsCount++;
    }
  }
  
  hilog.info(DOMAIN, TAG, '统计信息：短信 %d 条，彩信 %d 条', smsCount, mmsCount);
}

/**
 * 提交诈骗举报
 * @param messages 消息列表
 */
async function submitFraudReports(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  hilog.info(DOMAIN, TAG, '开始提交诈骗举报，数量：%d', messages.length);
  
  for (let message of messages) {
    // 这里应该调用实际的举报接口
    // 示例代码仅记录日志
    hilog.info(DOMAIN, TAG, '举报发送方：%s', message.senderNumber);
    // await reportApi.submit(message);
  }
  
  hilog.info(DOMAIN, TAG, '所有举报已提交完成');
}

/**
 * 分析诈骗模式
 * @param messages 消息列表
 */
function analyzeFraudPatterns(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  // 分析常见诈骗特征
  let keywords = extractCommonKeywords(messages);
  hilog.info(DOMAIN, TAG, '分析关键词：%s', keywords.join(', '));
  
  // 分析发送方号码模式
  let numberPatterns = analyzeNumberPatterns(messages);
  hilog.info(DOMAIN, TAG, '号码模式分析完成');
}

/**
 * 提取常见关键词（示例）
 * @param messages 消息列表
 * @returns 关键词列表
 */
function extractCommonKeywords(messages: antifraudPicker.SingleAntifraudMessageInfo[]): string[] {
  let keywords: string[] = [];
  // 实际应用中应使用NLP或关键词提取算法
  keywords.push('诈骗');
  keywords.push('转账');
  keywords.push('银行卡');
  return keywords;
}

/**
 * 分析号码模式（示例）
 * @param messages 消息列表
 */
function analyzeNumberPatterns(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  // 实际应用中应分析号码特征、归属地分布等
  hilog.info(DOMAIN, TAG, '号码模式分析完成');
}

/**
 * 更新反诈数据库
 * @param messages 消息列表
 */
function updateFraudDatabase(messages: antifraudPicker.SingleAntifraudMessageInfo[]): void {
  hilog.info(DOMAIN, TAG, '更新反诈数据库，数量：%d', messages.length);
  
  for (let message of messages) {
    // 这里应该调用实际的数据库更新接口
    // await fraudDatabase.insert(message);
    hilog.info(DOMAIN, TAG, '数据库更新：发送方 %s', message.senderNumber);
  }
}

/**
 * 错误处理函数
 * @param error 业务错误对象
 */
function handleSelectFraudMessageError(error: BusinessError): void {
  hilog.error(DOMAIN, TAG, '获取诈骗消息失败，错误码：%d，错误信息：%s', 
              error.code, error.message);
  
  switch (error.code) {
    case 201:
      // 权限不足
      hilog.error(DOMAIN, TAG, '权限不足：应用未获得 USE_FRAUD_MESSAGES_PICKER 权限');
      showPermissionDeniedDialog();
      break;
      
    case 401:
      // 参数错误
      hilog.error(DOMAIN, TAG, '参数错误：检查参数类型和取值范围');
      showParameterErrorDialog(error.message);
      break;
      
    case 1017100001:
      // 未知错误
      hilog.error(DOMAIN, TAG, '未知错误：记录详细日志');
      showUnknownErrorDialog();
      break;
      
    case 1017100002:
      // 设备不支持
      hilog.error(DOMAIN, TAG, '设备不支持：仅支持手机和平板设备');
      showDeviceUnsupportedDialog();
      break;
      
    default:
      hilog.error(DOMAIN, TAG, '未处理的错误码：%d', error.code);
      showGenericErrorDialog(error.message);
  }
}

/**
 * 显示权限不足对话框
 */
function showPermissionDeniedDialog(): void {
  // 实际应用中应显示对话框引导用户申请权限
  hilog.info(DOMAIN, TAG, '显示权限不足提示对话框');
}

/**
 * 显示参数错误对话框
 * @param message 错误信息
 */
function showParameterErrorDialog(message: string): void {
  hilog.info(DOMAIN, TAG, '显示参数错误提示对话框：%s', message);
}

/**
 * 显示未知错误对话框
 */
function showUnknownErrorDialog(): void {
  hilog.info(DOMAIN, TAG, '显示未知错误提示对话框');
}

/**
 * 显示设备不支持对话框
 */
function showDeviceUnsupportedDialog(): void {
  hilog.info(DOMAIN, TAG, '显示设备不支持提示对话框');
}

/**
 * 显示通用错误对话框
 * @param message 错误信息
 */
function showGenericErrorDialog(message: string): void {
  hilog.info(DOMAIN, TAG, '显示通用错误提示对话框：%s', message);
}

/**
 * 显示空结果提示
 */
function showEmptyResultMessage(): void {
  hilog.info(DOMAIN, TAG, '显示用户未选择消息的提示');
}

/**
 * 降级方案：手动输入诈骗消息
 */
function showManualInputInterface(): void {
  hilog.info(DOMAIN, TAG, '显示手动输入诈骗消息的界面（降级方案）');
}

/**
 * 权限申请引导
 */
async function requestPermission(): Promise<void> {
  hilog.info(DOMAIN, TAG, '引导用户申请权限');
  // 实际应用中应调用权限申请接口
}

/**
 * 完整流程示例：带降级处理
 * @param context 应用上下文
 */
async function selectFraudMessagesWithFallback(context: common.Context): Promise<void> {
  try {
    // 主要方案：使用 selectFraudMessage 接口
    await selectFraudMessages(context, 10);
    
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    
    if (e.code === 1017100002) {
      // 设备不支持降级：提供手动输入
      hilog.warn(DOMAIN, TAG, '设备不支持，启用手动输入降级方案');
      showManualInputInterface();
      
    } else if (e.code === 201) {
      // 权限不足降级：尝试申请权限
      hilog.warn(DOMAIN, TAG, '权限不足，尝试申请权限');
      await requestPermission();
      // 再次尝试（注意防止无限循环）
      // await selectFraudMessagesWithFallback(context);
      
    } else {
      // 其他错误：显示友好提示
      hilog.error(DOMAIN, TAG, '操作失败，显示友好提示');
      showGenericErrorDialog('获取诈骗消息失败，请稍后重试或手动输入信息');
    }
  }
}

/**
 * 使用示例：在 UI 组件中调用
 */
// @Entry
// @Component
// struct AntifraudPickerPage {
//   build() {
//     Column() {
//       Button('举报诈骗消息')
//         .onClick(async () => {
//           let context = this.getUIContext().getHostContext();
//           await selectFraudMessages(context, 5);
//         })
//       
//       Button('批量举报（最多10条）')
//         .onClick(async () => {
//           let context = this.getUIContext().getHostContext();
//           await selectFraudMessages(context, 10);
//         })
//       
//       Button('使用降级方案')
//         .onClick(async () => {
//           let context = this.getUIContext().getHostContext();
//           await selectFraudMessagesWithFallback(context);
//         })
//     }
//   }
// }

// 导出主要功能函数供外部调用
export { 
  selectFraudMessages,
  selectFraudMessagesWithFallback,
  handleBusinessLogic,
  handleSelectFraudMessageError
};