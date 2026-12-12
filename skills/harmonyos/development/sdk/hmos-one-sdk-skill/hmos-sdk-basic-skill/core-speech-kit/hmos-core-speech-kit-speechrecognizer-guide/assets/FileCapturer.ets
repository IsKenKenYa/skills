import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'FileCapturer';
// 单次写入音频流长度：1280字节
const SEND_SIZE: number = 1280;

async function sleep(ms: number): Promise<void> {
  return new Promise<void>(resolve => setTimeout(resolve, ms));
}

// PCM文件读取工具：按1280B分片、40ms间隔读取并回调写入asrEngine.writeAudio
export default class FileCapturer {
  private mIsWriting: boolean = false;
  private mFilePath: string = '';
  private mFile: fileIo.File | null = null;
  private mIsReadFile: boolean = true;
  private mDataCallBack: ((data: ArrayBuffer) => void) | null = null;

  public setFilePath(filePath: string): void {
    this.mFilePath = filePath;
  }

  // 初始化：设置数据回调，回调中调用asrEngine.writeAudio写入音频流
  init(dataCallBack: (data: ArrayBuffer) => void): void {
    if (this.mDataCallBack !== null) {
      return;
    }
    this.mDataCallBack = dataCallBack;
    try {
      if (!fileIo.accessSync(this.mFilePath)) {
        return;
      }
    } catch (err) {
      let e = err as BusinessError;
      console.error(`error code: ${e.code}, message: ${e.message}.`);
    }
    console.info(TAG, 'init start ');
  }

  // 开始读取PCM文件：按1280B分片读取，写入间隔40ms（1280B），符合API约束
  async start(): Promise<void> {
    try {
      if (this.mIsWriting || this.mDataCallBack === null) {
        return;
      }
      this.mIsWriting = true;
      this.mIsReadFile = true;
      this.mFile = fileIo.openSync(this.mFilePath, fileIo.OpenMode.READ_ONLY);
      let buf: ArrayBuffer = new ArrayBuffer(SEND_SIZE);
      let offset: number = 0;
      while (SEND_SIZE === fileIo.readSync(this.mFile.fd, buf, { offset: offset }) && this.mIsReadFile) {
        if (this.mDataCallBack !== null) {
          // 回调写入asrEngine.writeAudio，sessionId必须与startListening一致
          this.mDataCallBack(buf);
        }
        // 写入间隔40ms（1280B）
        await sleep(40);
        offset = offset + SEND_SIZE;
      }
    } catch (e) {
      console.error(TAG, 'read file error ' + e);
    } finally {
      if (this.mFile !== null) {
        try {
          fileIo.closeSync(this.mFile);
        } catch (err) {
          let e = err as BusinessError;
          console.error(`error code: ${e.code}, message: ${e.message}.`);
        }
      }
      this.mIsWriting = false;
    }
  }

  stop(): void {
    if (this.mDataCallBack === null) {
      return;
    }
    this.mIsReadFile = false;
  }

  release(): void {
    if (this.mDataCallBack === null) {
      return;
    }
    this.mDataCallBack = null;
    this.mIsReadFile = false;
  }
}
