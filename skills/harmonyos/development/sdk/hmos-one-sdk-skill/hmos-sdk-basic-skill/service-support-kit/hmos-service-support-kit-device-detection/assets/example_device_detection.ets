import { BusinessError } from "@kit.BasicServicesKit";
import { deviceDetection } from "@kit.ServiceSupportKit";

/**
 * 设备硬件一致性检测完整示例
 *
 * 功能：检测设备主板、电池、屏幕的硬件一致性校验结果
 * 前提条件：
 *   1. 应用已申请 ohos.permission.DETECT_DEVICE 受限权限
 *   2. 设备保持联网状态
 *   3. 用户已在"我的华为 -> 服务 -> 快捷服务 -> 智能检测"中同意隐私声明
 *   4. HarmonyOS 版本 >= 26.0.0，Stage 模型
 */

/** 硬件类型名称映射 */
const COMPONENT_TYPE_NAMES: Record<string, string> = {
  'MOTHERBOARD': '主板',
  'BATTERY': '电池',
  'SCREEN': '屏幕'
};

/** 校验结果名称映射 */
const RESULT_TYPE_NAMES: Record<number, string> = {
  0: '校验通过',
  1: '校验不通过',
  2: '校验系统无当前硬件数据',
  3: '校验结果无法确定'
};

/** 检测结果报告接口 */
interface DetectionReport {
  status: 'success' | 'failed';
  componentCount: number;
  components: Array<{
    componentType: string;
    resultType: number;
    resultDescription: string;
  }>;
  errorCode: number | null;
  errorMessage: string | null;
}

/**
 * 执行设备硬件一致性检测
 * @returns 检测结果报告
 */
async function performDeviceDetection(): Promise<DetectionReport> {
  const report: DetectionReport = {
    status: 'failed',
    componentCount: 0,
    components: [],
    errorCode: null,
    errorMessage: null
  };

  let result: deviceDetection.DeviceComponentVerificationResult = {
    componentDetails: []
  };

  try {
    result = await deviceDetection.getDeviceComponentVerificationDetails();
    console.info('Device detection succeeded, component count: ' + result.componentDetails.length);

    report.status = 'success';
    report.componentCount = result.componentDetails.length;

    for (const detail of result.componentDetails) {
      const componentName = detail.componentType;
      const resultCode = detail.resultType;
      const resultDesc = RESULT_TYPE_NAMES[resultCode] || `未知结果(${resultCode})`;

      console.info(`${componentName}: ${resultDesc}`);

      report.components.push({
        componentType: componentName,
        resultType: resultCode,
        resultDescription: resultDesc
      });
    }
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    report.errorCode = err.code;
    report.errorMessage = err.message;

    switch (err.code) {
      case 201:
        console.error('权限校验失败，请确认已申请 ohos.permission.DETECT_DEVICE 权限');
        break;
      case 1029600001:
        console.error('设备运行内存不足，请关闭其他应用后重试');
        break;
      case 1029600101:
        console.error('设备一致性校验服务异常，请重启设备或升级系统后重试');
        break;
      case 1029600301:
        console.error('网络异常，请确保设备网络连接正常后重试');
        break;
      case 1029600302:
        console.error('智能检测隐私声明未同意，请前往"我的华为 -> 服务 -> 快捷服务 -> 智能检测"同意隐私声明');
        break;
      default:
        console.error('未知错误，code: ' + err.code + ', message: ' + err.message);
    }
  }

  return report;
}

/**
 * 生成检测结果摘要文本
 * @param report 检测结果报告
 * @returns 摘要文本
 */
function generateSummary(report: DetectionReport): string {
  if (report.status === 'failed') {
    return `检测失败，错误码: ${report.errorCode}, 错误信息: ${report.errorMessage}`;
  }

  const lines: string[] = [`设备硬件一致性检测完成，共检测 ${report.componentCount} 项硬件:`];
  for (const comp of report.components) {
    const name = COMPONENT_TYPE_NAMES[comp.componentType] || comp.componentType;
    lines.push(`  - ${name}: ${comp.resultDescription}`);
  }
  return lines.join('\n');
}

/**
 * 检查是否有硬件校验不通过
 * @param report 检测结果报告
 * @returns 是否存在不通过的硬件
 */
function hasFailedComponents(report: DetectionReport): boolean {
  return report.components.some(c => c.resultType === deviceDetection.ResultType.FAIL);
}

/**
 * 入口函数：执行检测并输出结果
 */
async function main(): Promise<void> {
  console.info('===== 开始设备硬件一致性检测 =====');

  const report = await performDeviceDetection();
  const summary = generateSummary(report);
  console.info(summary);

  if (report.status === 'success') {
    if (hasFailedComponents(report)) {
      console.warn('警告：检测到部分硬件一致性校验不通过，建议进一步人工确认');
    } else {
      console.info('所有硬件一致性校验通过');
    }
  }

  console.info('===== 设备硬件一致性检测结束 =====');
}

export { performDeviceDetection, generateSummary, hasFailedComponents, DetectionReport };

main();
