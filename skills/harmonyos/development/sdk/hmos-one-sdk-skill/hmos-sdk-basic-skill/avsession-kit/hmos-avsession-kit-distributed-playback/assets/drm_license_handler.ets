import { http } from '@kit.NetworkKit';
import { avSession } from '@kit.AVSessionKit';

export class DrmLicenseHandler {
  private castController: avSession.AVCastController | null = null;
  private drmLicenseUrl: string = '';

  constructor(controller: avSession.AVCastController, licenseUrl: string) {
    this.castController = controller;
    this.drmLicenseUrl = licenseUrl;
    this.registerKeyRequestCallback();
  }

  // 注册DRM秘钥请求的回调。
  registerKeyRequestCallback() {
    this.castController?.on('keyRequest', this.handleKeyRequest.bind(this));
    console.info('KeyRequest callback registered');
  }

  // 处理DRM许可证请求事件
  async handleKeyRequest(assetId: string, requestData: Uint8Array) {
    console.info(`KeyRequest received for assetId: ${assetId}`);
    
    try {
      // 从服务器获取许可证，具体实现可参考附录。
      let licenseResponse = await this.fetchLicenseFromServer(this.drmLicenseUrl, requestData);
      
      if (licenseResponse) {
        // 处理DRM许可证响应
        await this.castController?.processMediaKeyResponse(assetId, licenseResponse);
        console.info('DRM license processed successfully');
      } else {
        console.error('Failed to fetch DRM license from server');
      }
    } catch (error) {
      console.error(`Handle key request failed: ${error}`);
    }
  }

  // 获取DRM许可证, 仅做参考，需要结合实际资源和服务地址进行获取。
  async fetchLicenseFromServer(drmUrl: string, requestData: Uint8Array): Promise<Uint8Array | undefined> {
    let licenseRequestStr = this.uint8ArrayToString(requestData);
    let httpRequest = http.createHttp();

    try {
      let response = await httpRequest.request(drmUrl, {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Accept-Encoding': 'gzip, deflate',
        },
        extraData: licenseRequestStr,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 60000,
        readTimeout: 60000,
      });

      if (response?.responseCode === http.ResponseCode.OK) {
        if (typeof response.result === 'string') {
          let licenseResponseStr = response.result;
          console.info(`DRM license fetched successfully, length: ${licenseResponseStr.length}`);
          httpRequest.destroy();
          return this.stringToUint8Array(licenseResponseStr);
        }
      } else {
        console.error(`DRM license request failed with response code: ${response?.responseCode}`);
      }

      httpRequest.destroy();
    } catch (error) {
      console.error(`Fetch DRM license failed: ${error}`);
      httpRequest.destroy();
      return undefined;
    }

    return undefined;
  }

  uint8ArrayToString(arr: Uint8Array): string {
    let str = '';
    for (let i = 0; i < arr.length; i++) {
      let binaryStr = arr[i].toString(2);
      let matchArray = binaryStr.match(/^1+?(?=0)/);

      if (matchArray && binaryStr.length === 8) {
        let bytesLength = matchArray[0].length;
        let store = arr[i].toString(2).slice(7 - bytesLength);

        for (let j = 1; j < bytesLength; j++) {
          store += arr[j + i].toString(2).slice(2);
        }

        str += String.fromCharCode(parseInt(store, 2));
        i += bytesLength - 1;
      } else {
        str += String.fromCharCode(arr[i]);
      }
    }
    return str;
  }

  stringToUint8Array(str: string): Uint8Array {
    let bytes: number[] = [];

    for (let i = 0; i < str.length; i++) {
      let unicode = str.charCodeAt(i);

      if (unicode >= 0x010000 && unicode <= 0x10FFFF) {
        bytes.push(((unicode >> 18) & 0x07) | 0xf0);
        bytes.push(((unicode >> 12) & 0x3F) | 0x80);
        bytes.push(((unicode >> 6) & 0x3F) | 0x80);
        bytes.push((unicode & 0x3F) | 0x80);
      } else if (unicode >= 0x000800 && unicode <= 0x00FFF) {
        bytes.push(((unicode >> 12) & 0x07) | 0xf0);
        bytes.push(((unicode >> 6) & 0x3F) | 0x80);
        bytes.push((unicode & 0x3F) | 0x80);
      } else if (unicode >= 0x000800 && unicode <= 0x0007FF) {
        bytes.push(((unicode >> 6) & 0x3F) | 0x80);
        bytes.push((unicode & 0x3F) | 0x80);
      } else {
        bytes.push(unicode & 0xFF);
      }
    }

    return new Uint8Array(bytes);
  }

  async prepareDrmResource(assetId: string, mediaUri: string, drmScheme: string) {
    let drmPlayItem: avSession.AVQueueItem = {
      itemId: 0,
      description: {
        assetId: assetId,
        title: 'DRM Protected Video',
        artist: 'DRM Content',
        mediaUri: mediaUri,
        mediaType: 'VIDEO',
        startPosition: 0,
        duration: 120000,
        // DRM资源，需要配置支持的DRM类型。
        drmScheme: drmScheme,
      }
    };

    try {
      await this.castController?.prepare(drmPlayItem);
      console.info('DRM resource prepared successfully');
      
      await this.castController?.start(drmPlayItem);
      console.info('DRM resource playback started');
    } catch (error) {
      console.error(`Prepare DRM resource failed: ${error}`);
    }
  }

  unregisterKeyRequestCallback() {
    this.castController?.off('keyRequest');
    console.info('KeyRequest callback unregistered');
  }

  destroy() {
    this.unregisterKeyRequestCallback();
    this.castController = null;
    console.info('DrmLicenseHandler destroyed');
  }
}

export async function createDrmCastController(
  session: avSession.AVSession,
  licenseServerUrl: string
): Promise<DrmLicenseHandler | undefined> {
  try {
    let castController = await session.getAVCastController();
    console.info('Cast controller obtained for DRM playback');

    let drmHandler = new DrmLicenseHandler(castController, licenseServerUrl);
    return drmHandler;
  } catch (error) {
    console.error(`Create DRM cast controller failed: ${error}`);
    return undefined;
  }
}