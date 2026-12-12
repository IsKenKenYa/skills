/**
 * MessageSequence数据传递示例
 * 本示例演示如何使用MessageSequence传递不同类型的数据
 * 支持类型：字符串、Parcelable对象、ArrayBuffer等
 */

import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'MessageSequence';
const DOMAIN = 0x0000;

/**
 * 示例1：传递字符串数据
 */
export async function sendStringMessage(proxy: rpc.IRemoteObject, message: string): Promise<string | undefined> {
  hilog.info(DOMAIN, TAG, `send string message: ${message}`);

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 写入字符串
    data.writeString(message);

    // 发送请求
    let result = await proxy.sendMessageRequest(1001, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendStringMessage failed, errCode: ${result.errCode}`);
      return undefined;
    }

    // 读取响应字符串
    let response = result.reply.readString();
    hilog.info(DOMAIN, TAG, `receive response: ${response}`);
    return response;
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `sendStringMessage exception, code: ${e.code}`);
    return undefined;
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * 示例2：传递整数数据
 */
export async function sendIntMessage(proxy: rpc.IRemoteObject, value: number): Promise<number | undefined> {
  hilog.info(DOMAIN, TAG, `send int message: ${value}`);

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 写入整数
    data.writeInt(value);

    let result = await proxy.sendMessageRequest(1002, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendIntMessage failed, errCode: ${result.errCode}`);
      return undefined;
    }

    // 读取响应整数
    let response = result.reply.readInt();
    hilog.info(DOMAIN, TAG, `receive response: ${response}`);
    return response;
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `sendIntMessage exception, code: ${e.code}`);
    return undefined;
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * 示例3：传递多个数据（混合类型）
 */
export async function sendMixedData(
  proxy: rpc.IRemoteObject,
  name: string,
  age: number,
  score: number
): Promise<void> {
  hilog.info(DOMAIN, TAG, `send mixed data: name=${name}, age=${age}, score=${score}`);

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 按顺序写入多个数据
    data.writeString(name);     // 第1个参数：字符串
    data.writeInt(age);         // 第2个参数：整数
    data.writeFloat(score);     // 第3个参数：浮点数

    let result = await proxy.sendMessageRequest(1003, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendMixedData failed, errCode: ${result.errCode}`);
      return;
    }

    // 按相同顺序读取多个数据（顺序必须一致）
    let responseName = result.reply.readString();
    let responseAge = result.reply.readInt();
    let responseScore = result.reply.readFloat();

    hilog.info(DOMAIN, TAG, `receive response: name=${responseName}, age=${responseAge}, score=${responseScore}`);
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `sendMixedData exception, code: ${e.code}`);
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * 示例4：传递ArrayBuffer数据（API version 12+）
 */
export async function sendArrayBufferData(proxy: rpc.IRemoteObject, buffer: ArrayBuffer): Promise<ArrayBuffer | undefined> {
  hilog.info(DOMAIN, TAG, `send ArrayBuffer, byteLength: ${buffer.byteLength}`);

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 写入ArrayBuffer（API version 12+）
    data.writeArrayBuffer(buffer);

    let result = await proxy.sendMessageRequest(1004, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendArrayBufferData failed, errCode: ${result.errCode}`);
      return undefined;
    }

    // 读取ArrayBuffer
    let responseBuffer = result.reply.readArrayBuffer();
    hilog.info(DOMAIN, TAG, `receive ArrayBuffer, byteLength: ${responseBuffer.byteLength}`);
    return responseBuffer;
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `sendArrayBufferData exception, code: ${e.code}`);
    return undefined;
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * 示例5：传递数组数据
 */
export async function sendIntArray(proxy: rpc.IRemoteObject, intArray: number[]): Promise<number[] | undefined> {
  hilog.info(DOMAIN, TAG, `send int array: ${JSON.stringify(intArray)}`);

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 写入整数数组
    data.writeIntArray(intArray);

    let result = await proxy.sendMessageRequest(1005, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendIntArray failed, errCode: ${result.errCode}`);
      return undefined;
    }

    // 读取整数数组
    let responseArray = result.reply.readIntArray();
    hilog.info(DOMAIN, TAG, `receive int array: ${JSON.stringify(responseArray)}`);
    return responseArray;
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `sendIntArray exception, code: ${e.code}`);
    return undefined;
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * 错误处理示例：读写顺序不一致导致1900010错误
 */
export async function demonstrateReadWriteOrderError(proxy: rpc.IRemoteObject): Promise<void> {
  hilog.info(DOMAIN, TAG, 'demonstrate read-write order error');

  let option = new rpc.MessageOption();
  let data = rpc.MessageSequence.create();
  let reply = rpc.MessageSequence.create();

  try {
    // 写入顺序：string -> int
    data.writeString('hello');
    data.writeInt(123);

    let result = await proxy.sendMessageRequest(1006, data, reply, option);

    if (result.errCode !== 0) {
      hilog.error(DOMAIN, TAG, `sendMessageRequest failed, errCode: ${result.errCode}`);
      return;
    }

    // 错误示例：读取顺序不一致（int -> string）
    // 这会导致1900010错误：Failed to read data from the message sequence
    try {
      let wrongOrder1 = result.reply.readInt(); // 应该先读string，但先读了int
      let wrongOrder2 = result.reply.readString();
    } catch (readError) {
      let e: BusinessError = readError as BusinessError;
      if (e.code === 1900010) {
        hilog.error(DOMAIN, TAG, '读写顺序不一致，导致1900010错误');
      }
    }

    // 正确示例：读取顺序必须与写入顺序一致
    let correctOrder1 = result.reply.readString(); // 先读string
    let correctOrder2 = result.reply.readInt();     // 后读int
    hilog.info(DOMAIN, TAG, `correct read order: ${correctOrder1}, ${correctOrder2}`);
  } catch (err) {
    let e: BusinessError = err as BusinessError;
    hilog.error(DOMAIN, TAG, `exception, code: ${e.code}`);
  } finally {
    data.reclaim();
    reply.reclaim();
  }
}

/**
 * MessageSequence使用最佳实践
 */
export class MessageSequenceBestPractice {
  /**
   * 检查写入数据大小是否超限
   * @param data 待写入的数据
   * @param maxLength 最大长度限制
   * @returns boolean 是否超限
   */
  static checkDataSize(data: string, maxLength: number = 40960): boolean {
    if (data.length >= maxLength) {
      hilog.error(DOMAIN, TAG, `data size exceed limit: ${data.length} >= ${maxLength}`);
      return false;
    }
    return true;
  }

  /**
   * 安全写入字符串（带大小检查）
   */
  static safeWriteString(data: rpc.MessageSequence, str: string): boolean {
    if (!this.checkDataSize(str)) {
      return false;
    }

    try {
      data.writeString(str);
      return true;
    } catch (err) {
      let e: BusinessError = err as BusinessError;
      hilog.error(DOMAIN, TAG, `writeString failed, code: ${e.code}`);
      return false;
    }
  }
}