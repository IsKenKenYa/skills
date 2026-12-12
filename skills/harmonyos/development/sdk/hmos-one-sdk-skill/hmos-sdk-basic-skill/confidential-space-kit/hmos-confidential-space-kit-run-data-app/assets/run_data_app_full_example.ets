import { confidentialSpace } from '@kit.ConfidentialSpaceKit';
import { buffer } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'ConfidentialSpaceFullExample';
const DOMAIN = 0x0000;

/**
 * 完整的数据应用运行示例：启动机密空间中的数据应用，发送数据并接收处理结果。
 *
 * 业务流程：
 * 1. 调用 confidentialSpace.runApp 启动数据应用（DA）
 * 2. 注册 onReceiveData 回调接收 DA 返回的数据
 * 3. 注册 onReceiveDataError 回调处理接收数据时的错误
 * 4. 调用 handle.sendData 向 DA 发送数据
 * 5. 在接收回调中获取处理结果后调用 handle.stop 释放资源
 *
 * 约束：
 * - 同一应用一天内最多调用 runApp 20 次
 * - DA 单次运行时长不得超过 5 秒
 * - sendData 单次最大 16MB（16777216 字节）
 * - DA 单次运行最多发送总计 4 比特数据（长度为 1 的数组，元素范围 [0, 15]）
 */
async function runDataAppFullLifecycle(daPath: string, message: string): Promise<Uint8Array | null> {
  let handle: confidentialSpace.DataAppHandle;
  let receivedData: Uint8Array | null = null;

  try {
    // 步骤1：启动数据应用
    // appPath 必须是应用沙箱内的绝对路径，以 /data/storage/el1/bundle/ 开头
    // argv 为命令行参数数组，最大长度 64，参数字符串长度之和不超过 32768
    handle = await confidentialSpace.runApp(daPath, []);
    hilog.info(DOMAIN, TAG, 'runApp succeeded');

    // 步骤2：注册消息接收回调
    // 当 DA 发送数据回应用时，所有已注册的 callback 都会被调用
    handle.onReceiveData((data: Uint8Array) => {
      hilog.info(DOMAIN, TAG, `Received data from DA, length=${data.length}`);
      receivedData = data;
      // 收到数据后停止 DA 并清理回调
      handle.stop();
      handle.offReceiveData();
      handle.offReceiveDataError();
    });

    // 步骤3：注册错误回调
    // 可能的错误码：1028700009, 1028700010, 1028700011, 1028700013, 1028700014
    handle.onReceiveDataError((e: BusinessError<confidentialSpace.DataAppErrorInfo>) => {
      hilog.error(DOMAIN, TAG, `Failed to receive data. code=${e.code}, message=${e.message}`);
      // 1028700014 表示数据应用自身产生的错误，可通过 dataAppErrorCode 获取原始错误码
      if (e.code === 1028700014) {
        hilog.error(DOMAIN, TAG, `DA raw error code=${e.data?.dataAppErrorCode}`);
      }
      handle.stop();
      handle.offReceiveData();
      handle.offReceiveDataError();
    });

    // 步骤4：发送数据到数据应用
    // 将字符串转换为 Uint8Array 后发送
    let payload = new Uint8Array(buffer.from(message, 'utf-8').buffer);
    await handle.sendData(payload);
    hilog.info(DOMAIN, TAG, `sendData succeeded, sent ${payload.length} bytes`);

    // 等待接收回调（实际项目中可用 Promise/async 等待机制替代）
    // 此处仅作演示，等待最多 5 秒（DA 运行时长上限）
    let waitCount = 0;
    while (receivedData === null && waitCount < 50) {
      await new Promise<void>((resolve) => setTimeout(resolve, 100));
      waitCount++;
    }

    if (receivedData === null) {
      hilog.error(DOMAIN, TAG, 'Timed out waiting for DA response');
      handle.stop();
      return null;
    }

    return receivedData;
  } catch (e) {
    let err = e as BusinessError;
    hilog.error(DOMAIN, TAG, `Operation failed. code=${err.code}, message=${err.message}`);
    // 确保 handle 被释放
    if (handle) {
      try {
        handle.stop();
      } catch (stopErr) {
        // stop 失败可忽略，句柄可能已被回收
      }
    }
    return null;
  }
}

/**
 * 示例入口函数。
 */
async function main(): Promise<void> {
  // 数据应用动态库路径（需打包进 HAP，位于应用沙箱 libs 目录）
  const DA_PATH = '/data/storage/el1/bundle/libs/arm64/libdemo_da.so';
  const MESSAGE = 'ECHO:hello-confidential-space';

  let result = await runDataAppFullLifecycle(DA_PATH, MESSAGE);
  if (result !== null) {
    let decoded = buffer.from(result).toString('utf-8');
    hilog.info(DOMAIN, TAG, `Final result: ${decoded}`);
  } else {
    hilog.error(DOMAIN, TAG, 'Data app processing failed');
  }
}

export { runDataAppFullLifecycle, main };
