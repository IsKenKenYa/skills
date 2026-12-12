import { confidentialSpace } from '@kit.ConfidentialSpaceKit';
import { buffer } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'ConfidentialSpaceEcho';
const DOMAIN = 0x0000;

/**
 * 多段数据交互示例：演示应用与数据应用之间进行多轮 send/receive 通信。
 *
 * 本示例展示了如何在 onReceiveData 回调中动态切换回调函数，实现多段数据的交替收发。
 * 适用场景：数据应用需要分批次处理数据并返回中间结果的场景。
 *
 * 注意事项：
 * - DA 单次运行总时长不得超过 5 秒，多段交互需在时限内完成
 * - 每次 sendData 最大 16MB，超出会返回 1028700011
 * - offReceiveData() 不传参数会取消所有已注册的回调
 */
async function runMultiSegmentEcho(daPath: string): Promise<void> {
  let handle: confidentialSpace.DataAppHandle;

  try {
    handle = await confidentialSpace.runApp(daPath, []);
    hilog.info(DOMAIN, TAG, 'runApp succeeded for multi-segment echo');

    // 注册全局错误回调（整个生命周期共用）
    handle.onReceiveDataError((e: BusinessError<confidentialSpace.DataAppErrorInfo>) => {
      hilog.error(DOMAIN, TAG, `Receive error. code=${e.code}, message=${e.message}`);
      if (e.code === 1028700014) {
        hilog.error(DOMAIN, TAG, `DA raw error code=${e.data?.dataAppErrorCode}`);
      }
      handle.stop();
      handle.offReceiveData();
      handle.offReceiveDataError();
    });

    // 第一段数据：注册接收回调
    handle.onReceiveData((data: Uint8Array) => {
      let segment1Result = buffer.from(data).toString('utf-8');
      hilog.info(DOMAIN, TAG, `Segment 1 received: ${segment1Result}`);

      // 取消第一段回调
      handle.offReceiveData();

      // 注册第二段数据接收回调
      handle.onReceiveData((data2: Uint8Array) => {
        let segment2Result = buffer.from(data2).toString('utf-8');
        hilog.info(DOMAIN, TAG, `Segment 2 received: ${segment2Result}`);
        handle.offReceiveData();
        handle.stop();
        hilog.info(DOMAIN, TAG, 'Multi-segment echo completed');
      });

      // 发送第二段数据
      let payload2 = new Uint8Array(buffer.from('ECHO:segment-2', 'utf-8').buffer);
      handle.sendData(payload2).catch((e: BusinessError) => {
        hilog.error(DOMAIN, TAG, `Failed to send segment 2. code=${e.code}, message=${e.message}`);
        handle.stop();
      });
    });

    // 发送第一段数据
    let payload1 = new Uint8Array(buffer.from('ECHO:segment-1', 'utf-8').buffer);
    await handle.sendData(payload1);
    hilog.info(DOMAIN, TAG, 'Segment 1 sent');

    // 等待通信完成（最多 5 秒）
    await new Promise<void>((resolve) => setTimeout(resolve, 5000));
  } catch (e) {
    let err = e as BusinessError;
    hilog.error(DOMAIN, TAG, `Multi-segment echo failed. code=${err.code}, message=${err.message}`);
    if (handle) {
      try {
        handle.stop();
      } catch {
        // 句柄可能已失效
      }
    }
  }
}

export { runMultiSegmentEcho };
