import { tag } from '@kit.ConnectivityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'IsoDepExample';
const DOMAIN = 0x0000;

export class IsoDepReader {
  private isoDep: tag.IsoDepTag | null = null;
  private retryCount: number = 0;
  private maxRetry: number = 3;

  constructor(tagInfo: tag.TagInfo) {
    // 标签里面可能支持多种技术类型，选择特定的技术类型接口，完成标签数据的读取或写入
    for (let i = 0; i < tagInfo.technology.length; i++) {
      if (tagInfo.technology[i] == tag.ISO_DEP) {
        try {
          this.isoDep = tag.getIsoDep(tagInfo);
          hilog.info(DOMAIN, TAG, 'IsoDep tag object created');
        } catch (error) {
          hilog.error(DOMAIN, TAG, 'getIsoDep error = %{public}s', JSON.stringify(error));
        }
      }
    }
  }

  // 使用IsoDep技术连接到NFC标签
  async connect(): Promise<boolean> {
    if (this.isoDep == null) {
      hilog.error(DOMAIN, TAG, 'IsoDep object is null');
      return false;
    }

    this.retryCount = 0;
    while (this.retryCount < this.maxRetry) {
      try {
        this.isoDep.connect();
        if (this.isoDep.isConnected()) {
          hilog.info(DOMAIN, TAG, 'Tag connected successfully');
          return true;
        }
      } catch (error) {
        this.retryCount++;
        hilog.warn(DOMAIN, TAG, 'Connection failed, retry %{public}d/%{public}d', 
          this.retryCount, this.maxRetry);
        await this.sleep(1000);
      }
    }

    hilog.error(DOMAIN, TAG, 'Connection failed after %{public}d retries', this.maxRetry);
    return false;
  }

  // 发送指令到已连接的标签，获取标签的响应数据
  async transmit(cmdData: number[]): Promise<number[] | null> {
    if (this.isoDep == null) {
      hilog.error(DOMAIN, TAG, 'IsoDep object is null');
      return null;
    }

    if (!this.isoDep.isConnected()) {
      hilog.error(DOMAIN, TAG, 'Tag not connected');
      return null;
    }

    try {
      const response = await this.isoDep.transmit(cmdData);
      hilog.info(DOMAIN, TAG, 'transmit success: %{public}s', JSON.stringify(response));
      return response;
    } catch (error) {
      let err = error as BusinessError;
      this.handleTransmitError(err);
      return null;
    }
  }

  private handleTransmitError(error: BusinessError) {
    switch (error.code) {
      case 3100201:
        hilog.error(DOMAIN, TAG, 'NFC service read/write error: %{public}s', error.message);
        break;
      case 3100204:
        hilog.error(DOMAIN, TAG, 'NFC chip I/O error');
        break;
      case 3100205:
        hilog.error(DOMAIN, TAG, 'Tag left the field');
        break;
      case 401:
        hilog.error(DOMAIN, TAG, 'Parameter check failed: %{public}s', error.message);
        break;
      default:
        hilog.error(DOMAIN, TAG, 'Unknown error: %{public}s', JSON.stringify(error));
    }
  }

  private async sleep(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  disconnect() {
    if (this.isoDep != null) {
      try {
        this.isoDep.reset();
        hilog.info(DOMAIN, TAG, 'Tag disconnected');
      } catch (error) {
        hilog.error(DOMAIN, TAG, 'reset error = %{public}s', JSON.stringify(error));
      }
    }
  }
}

export async function readIsoDepTag(tagInfo: tag.TagInfo): Promise<void> {
  const reader = new IsoDepReader(tagInfo);
  
  const connected = await reader.connect();
  if (!connected) {
    hilog.error(DOMAIN, TAG, 'Failed to connect to tag');
    return;
  }

  const cmdData = [0x01, 0x02, 0x03, 0x04]; // 修改为正确的访问标签的指令数据
  const response = await reader.transmit(cmdData);
  
  if (response != null) {
    hilog.info(DOMAIN, TAG, 'Tag read successfully: %{public}s', JSON.stringify(response));
  }

  reader.disconnect();
}