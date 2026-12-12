/**
 * 完整的星闪扫描示例代码
 * 演示如何启动扫描、订阅结果、解析数据、停止扫描
 * 
 * 功能：
 * 1. 启动星闪扫描
 * 2. 订阅扫描结果
 * 3. 解析广播数据
 * 4. 停止扫描
 * 5. 取消订阅
 */

import { scan } from '@kit.NearLinkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

// 广播数据类型常量
const SLE_ADV_DATA_TYPE_DISCOVERY_LEVEL = 0x01;
const SLE_ADV_DATA_TYPE_SERVICE_DATA_16BIT_UUID = 0x03;
const SLE_ADV_DATA_TYPE_SERVICE_DATA_128BIT_UUID = 0x04;
const SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_16BIT_SERVICE_UUIDS = 0x05;
const SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_128BIT_SERVICE_UUIDS = 0x06;
const SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_16BIT_SERVICE_UUIDS = 0x07;
const SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_128BIT_SERVICE_UUIDS = 0x08;
const SLE_ADV_DATA_TYPE_SHORTENED_LOCAL_NAME = 0x0A;
const SLE_ADV_DATA_TYPE_COMPLETE_LOCAL_NAME = 0x0B;
const SLE_ADV_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA = 0xFF;
const NEARLINK_UUID_16_BIT_LENGTH = 2;
const NEARLINK_UUID_128_BIT_LENGTH = 16;
const NEARLINK_MANUFACTURE_ID_LENGTH = 2;

// 扫描结果数据结构
interface ScanResultData {
  discoveryLevel: number;
  serviceData: Record<string, Uint8Array>;
  standardUuids: string[];
  specificUuids: string[];
  localName: string;
  manufactureSpecificData: Record<number, Uint8Array>;
}

// 设备信息数据结构
interface DeviceInfo {
  address: string;
  deviceName: string;
  rssi: number;
  isConnectable: boolean;
  scanResultData?: ScanResultData;
}

// 扫描管理器类
class NearLinkScanManager {
  private isScanning: boolean = false;
  private devices: Map<string, DeviceInfo> = new Map();
  private scanCallback: ((devices: DeviceInfo[]) => void) | null = null;
  private lastError: BusinessError | null = null;
  
  // 定义扫描结果回调
  private onReceiveEvent: (data: Array<scan.ScanResults>) => void = (data: Array<scan.ScanResults>) => {
    console.info('[NearLinkScan] Received scan result, count: ' + data.length);
    
    data.forEach((result) => {
      console.info('[NearLinkScan] Device found - addr: ' + result.address + 
        ', name: ' + result.deviceName + 
        ', rssi: ' + result.rssi);
      
      // 解析广播数据
      const scanResultData = this.parseScanResult(result.data);
      
      // 保存或更新设备信息
      const deviceInfo: DeviceInfo = {
        address: result.address,
        deviceName: result.deviceName,
        rssi: result.rssi,
        isConnectable: result.isConnectable,
        scanResultData: scanResultData
      };
      
      this.devices.set(result.address, deviceInfo);
    });
    
    // 通知回调
    if (this.scanCallback) {
      const list: DeviceInfo[] = [];
      this.devices.forEach((value: DeviceInfo) => {
        list.push(value);
      });
      this.scanCallback(list);
    }
  };

  // 解析扫描结果
  private parseScanResult(data: ArrayBuffer): ScanResultData {
    let advData = new Uint8Array(data);
    
    const result: ScanResultData = {
      discoveryLevel: -1,
      serviceData: {},
      standardUuids: [],
      specificUuids: [],
      localName: '',
      manufactureSpecificData: {}
    };
    
    if (advData.byteLength == 0) {
      console.info('[NearLinkScan] Adv data length is 0');
      return result;
    }
    
    console.info('[NearLinkScan] Parsing adv data, length: ' + advData.byteLength);
    
    let curPos: number = 0;
    while (curPos < advData.byteLength) {
      let advDataType: number = advData[curPos++];
      let advDataLength: number = advData[curPos++];
      
      if (advDataLength == 0) {
        break;
      }
      
      switch (advDataType) {
        case SLE_ADV_DATA_TYPE_DISCOVERY_LEVEL:
          result.discoveryLevel = advData[curPos];
          console.info('[NearLinkScan] Discovery Level: ' + result.discoveryLevel);
          break;
          
        case SLE_ADV_DATA_TYPE_SERVICE_DATA_16BIT_UUID:
          this.parseServiceData(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, result.serviceData);
          break;
          
        case SLE_ADV_DATA_TYPE_SERVICE_DATA_128BIT_UUID:
          this.parseServiceData(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, result.serviceData);
          break;
          
        case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
        case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
          this.parseServiceUuid(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, result.standardUuids);
          break;
          
        case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
        case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
          this.parseServiceUuid(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, result.specificUuids);
          break;
          
        case SLE_ADV_DATA_TYPE_SHORTENED_LOCAL_NAME:
        case SLE_ADV_DATA_TYPE_COMPLETE_LOCAL_NAME:
          let tmpName: Uint8Array = advData.slice(curPos, curPos + advDataLength);
          let decoder = util.TextDecoder.create('utf-8');
          result.localName = decoder.decodeToString(new Uint8Array(tmpName));
          console.info('[NearLinkScan] Local Name: ' + result.localName);
          break;
          
        case SLE_ADV_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA:
          this.parseManufactureData(curPos, advDataLength, advData, result.manufactureSpecificData);
          break;
          
        default:
          console.info('[NearLinkScan] Unknown adv data type: ' + advDataType);
          break;
      }
      
      curPos += advDataLength;
    }
    
    return result;
  }

  // 解析服务数据信息
  private parseServiceData(uuidLength: number, curPos: number, advDataLength: number,
    advData: Uint8Array, serviceData: Record<string, Uint8Array>) {
    let tmpUuid: Uint8Array = advData.slice(curPos, curPos + uuidLength);
    let uuid = this.getUuidFromUint8Array(uuidLength, tmpUuid);
    let tmpValue: Uint8Array = advData.slice(curPos + uuidLength, curPos + advDataLength);
    serviceData[uuid] = tmpValue;
    console.info('[NearLinkScan] Service UUID: ' + uuid + ', Data length: ' + tmpValue.length);
  }

  // 解析服务标识列表
  private parseServiceUuid(uuidLength: number, curPos: number, advDataLength: number,
    advData: Uint8Array, serviceUuids: string[]) {
    while (advDataLength > 0) {
      let tmpData: Uint8Array = advData.slice(curPos, curPos + uuidLength);
      serviceUuids.push(this.getUuidFromUint8Array(uuidLength, tmpData));
      advDataLength -= uuidLength;
      curPos += uuidLength;
    }
  }

  // 解析厂商自定义信息
  private parseManufactureData(curPos: number, advDataLength: number,
    advData: Uint8Array, manufactureSpecificData: Record<number, Uint8Array>) {
    let manufactureId: number = (advData[curPos + 1] << 8) + advData[curPos];
    let tmpValue: Uint8Array = advData.slice(curPos + NEARLINK_MANUFACTURE_ID_LENGTH, curPos + advDataLength);
    manufactureSpecificData[manufactureId] = tmpValue;
    console.info('[NearLinkScan] Manufacturer ID: ' + manufactureId + ', Data length: ' + tmpValue.length);
  }

  // 解析UUID
  private getUuidFromUint8Array(uuidLength: number, uuidData: Uint8Array): string {
    let uuid: string = '';
    let temp: string = '';
    for (let i = uuidLength - 1; i > -1; i--) {
      temp += uuidData[i].toString(16).padStart(2, '0');
    }
    switch (uuidLength) {
      case NEARLINK_UUID_16_BIT_LENGTH:
        uuid = `37BEA880-FC70-11EA-B720-00000000${temp}`;
        break;
      case NEARLINK_UUID_128_BIT_LENGTH:
        uuid = `${temp.substring(0, 8)}-${temp.substring(8, 12)}-${temp.substring(12, 16)}-${temp.substring(16, 20)}-${temp.substring(20, 32)}`;
        break;
      default:
        break;
    }
    return uuid;
  }

  // 错误处理
  private handleScanError(error: BusinessError): void {
    console.error('[NearLinkScan] Error occurred, code: ' + error.code + ', message: ' + error.message);
    
    switch (error.code) {
      case 201:
        console.error('[NearLinkScan] Permission denied. Please grant ACCESS_NEARLINK permission.');
        break;
      case 401:
        console.error('[NearLinkScan] Invalid parameter. Please check scan filters and options.');
        break;
      case 801:
        console.error('[NearLinkScan] Capability not supported. This device does not support NearLink.');
        break;
      case 1009700003:
        console.error('[NearLinkScan] NearLink is off. Please turn on NearLink in Settings.');
        break;
      case 1009700099:
        console.error('[NearLinkScan] Operation failed. Please retry or check device status.');
        break;
      default:
        console.error('[NearLinkScan] Unknown error: ' + error.code);
        break;
    }
  }

  // 订阅扫描结果（返回 boolean，错误通过 getLastError 获取，避免 throw BusinessError 触发 arkts-limited-throw）
  public async subscribeScanResult(callback: (devices: DeviceInfo[]) => void): Promise<boolean> {
    try {
      this.scanCallback = callback;
      scan.on('deviceFound', this.onReceiveEvent);
      console.info('[NearLinkScan] Subscribe scan result success');
      return true;
    } catch (err) {
      let error = err as BusinessError;
      this.handleScanError(error);
      this.lastError = error;
      return false;
    }
  }

  // 启动扫描
  public async startScan(filters: Array<scan.ScanFilters>, options?: scan.ScanOptions): Promise<boolean> {
    try {
      const scanOptions: scan.ScanOptions = options !== undefined ? options : {
        scanMode: scan.ScanMode.SCAN_MODE_LOW_POWER,
        duration: 30
      };
      await scan.startScan(filters, scanOptions);
      this.isScanning = true;
      console.info('[NearLinkScan] Start scan success');
      return true;
    } catch (err) {
      let error = err as BusinessError;
      this.handleScanError(error);
      this.lastError = error;
      return false;
    }
  }

  // 停止扫描
  public async stopScan(): Promise<boolean> {
    try {
      await scan.stopScan();
      this.isScanning = false;
      console.info('[NearLinkScan] Stop scan success');
      return true;
    } catch (err) {
      let error = err as BusinessError;
      this.handleScanError(error);
      this.lastError = error;
      return false;
    }
  }

  // 取消订阅
  public async unsubscribeScanResult(): Promise<boolean> {
    try {
      scan.off('deviceFound', this.onReceiveEvent);
      this.scanCallback = null;
      console.info('[NearLinkScan] Unsubscribe scan result success');
      return true;
    } catch (err) {
      let error = err as BusinessError;
      this.handleScanError(error);
      this.lastError = error;
      return false;
    }
  }

  // 获取最近一次错误（配合 Promise<boolean> 使用，无需 throw 即可传递错误码）
  public getLastError(): BusinessError | null {
    return this.lastError;
  }

  // 获取扫描到的设备列表
  public getDiscoveredDevices(): DeviceInfo[] {
    const list: DeviceInfo[] = [];
    this.devices.forEach((value: DeviceInfo) => {
      list.push(value);
    });
    return list;
  }

  // 清空设备列表
  public clearDevices(): void {
    this.devices.clear();
    console.info('[NearLinkScan] Cleared device list');
  }

  // 获取扫描状态
  public isScanningNow(): boolean {
    return this.isScanning;
  }
}

// 导出扫描管理器
export { NearLinkScanManager, DeviceInfo, ScanResultData };

// 使用示例（请勿在模块加载时直接调用，应在页面/Ability 的交互回调中触发）
async function exampleUsage(): Promise<void> {
  const scanManager = new NearLinkScanManager();

  // 1. 订阅扫描结果（返回 boolean，失败时用 getLastError 取错误码）
  const subscribed = await scanManager.subscribeScanResult((devices: DeviceInfo[]) => {
    console.info('[Example] Found ' + devices.length + ' devices');
    devices.forEach((device) => {
      console.info('[Example] Device: ' + device.deviceName + ' (' + device.address + ')');
    });
  });
  if (!subscribed) {
    const err = scanManager.getLastError();
    console.error('[Example] Subscribe failed, code: ' + (err?.code ?? -1));
    return;
  }

  // 2. 配置扫描过滤器（至少一个真实过滤条件，否则返回错误码 401）
  const scanFilters: Array<scan.ScanFilters> = [
    {
      address: '11:22:33:44:AA:BB',
      deviceName: 'MyDevice'
    }
  ];

  // 3. 配置扫描选项
  const scanOptions: scan.ScanOptions = {
    scanMode: scan.ScanMode.SCAN_MODE_LOW_POWER,
    duration: 30
  };

  // 4. 启动扫描
  const started = await scanManager.startScan(scanFilters, scanOptions);
  if (!started) {
    const err = scanManager.getLastError();
    console.error('[Example] Start scan failed, code: ' + (err?.code ?? -1));
    await scanManager.unsubscribeScanResult();
    return;
  }

  // 5. 扫描30秒后停止（实际应在页面 aboutToDisappear 或按钮回调中调用）
  setTimeout(async () => {
    await scanManager.stopScan();
    const devices = scanManager.getDiscoveredDevices();
    console.info('[Example] Total found ' + devices.length + ' devices');
    await scanManager.unsubscribeScanResult();
  }, 30000);
}
