/**
 * 星闪扫描完整示例代码
 * 功能: 发起星闪扫描,扫描外围设备并处理扫描结果
 * API版本: 5.0.1(13)
 * 权限: ohos.permission.ACCESS_NEARLINK
 */

import { scan } from '@kit.NearLinkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';

// 广播数据类型常量定义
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

/**
 * 星闪扫描管理类
 * 封装扫描启动、停止、订阅、取消订阅等完整流程
 */
export class NearLinkScanManager {
  private scanFilters: Array<scan.ScanFilters> = [];
  private scanOptions: scan.ScanOptions = {
    scanMode: scan.ScanMode.SCAN_MODE_LOW_POWER
  };
  private isScanning: boolean = false;
  private onReceiveEvent: (data: Array<scan.ScanResults>) => void;

  constructor() {
    // 定义扫描结果回调函数
    this.onReceiveEvent = (data: Array<scan.ScanResults>) => {
      this.handleScanResult(data);
    };
  }

  /**
   * 配置扫描过滤器
   * @param filters 扫描过滤器数组
   */
  setScanFilters(filters: Array<scan.ScanFilters>): void {
    this.scanFilters = filters;
    console.info('Scan filters configured: ' + JSON.stringify(filters));
  }

  /**
   * 配置扫描选项
   * @param options 扫描选项
   */
  setScanOptions(options: scan.ScanOptions): void {
    this.scanOptions = options;
    console.info('Scan options configured: ' + JSON.stringify(options));
  }

  /**
   * 启动星闪扫描
   * 包含完整流程: 订阅回调 -> 启动扫描
   */
  async startNearLinkScan(): Promise<void> {
    try {
      // 步骤1: 订阅扫描结果回调
      await this.subscribeScanResult();
      
      // 步骤2: 启动星闪扫描
      await this.executeStartScan();
      
      this.isScanning = true;
      console.info('NearLink scan started successfully');
    } catch (err) {
      let error = err as BusinessError;
      console.error('Failed to start NearLink scan, errCode: ' + error.code + ', errMessage: ' + error.message);
      this.handleStartScanError(error.code);
      throw error;
    }
  }

  /**
   * 停止星闪扫描
   * 包含完整流程: 停止扫描 -> 取消订阅
   */
  async stopNearLinkScan(): Promise<void> {
    try {
      // 步骤1: 停止星闪扫描
      await this.executeStopScan();
      
      // 步骤2: 取消订阅扫描结果
      await this.unsubscribeScanResult();
      
      this.isScanning = false;
      console.info('NearLink scan stopped successfully');
    } catch (err) {
      let error = err as BusinessError;
      console.error('Failed to stop NearLink scan, errCode: ' + error.code + ', errMessage: ' + error.message);
      this.handleStopScanError(error.code);
      throw error;
    }
  }

  /**
   * 订阅扫描结果回调
   */
  private async subscribeScanResult(): Promise<void> {
    try {
      scan.on('deviceFound', this.onReceiveEvent);
      console.info('Scan result callback subscribed');
    } catch (err) {
      let error = err as BusinessError;
      console.error('Failed to subscribe scan result, errCode: ' + error.code);
      throw error;
    }
  }

  /**
   * 取消订阅扫描结果回调
   */
  private async unsubscribeScanResult(): Promise<void> {
    try {
      scan.off('deviceFound', this.onReceiveEvent);
      console.info('Scan result callback unsubscribed');
    } catch (err) {
      let error = err as BusinessError;
      console.error('Failed to unsubscribe scan result, errCode: ' + error.code);
      throw error;
    }
  }

  /**
   * 执行启动扫描API调用
   */
  private async executeStartScan(): Promise<void> {
    return new Promise((resolve, reject) => {
      try {
        scan.startScan(this.scanFilters, this.scanOptions).then(() => {
          console.info('startScan API called successfully');
          resolve();
        }).catch((err: BusinessError) => {
          console.error('startScan API failed, errCode: ' + err.code);
          reject(err);
        });
      } catch (err) {
        let error = err as BusinessError;
        console.error('startScan exception, errCode: ' + error.code);
        reject(error);
      }
    });
  }

  /**
   * 执行停止扫描API调用
   */
  private async executeStopScan(): Promise<void> {
    return new Promise((resolve, reject) => {
      try {
        scan.stopScan().then(() => {
          console.info('stopScan API called successfully');
          resolve();
        }).catch((err: BusinessError) => {
          console.error('stopScan API failed, errCode: ' + err.code);
          reject(err);
        });
      } catch (err) {
        let error = err as BusinessError;
        console.error('stopScan exception, errCode: ' + error.code);
        reject(error);
      }
    });
  }

  /**
   * 处理扫描结果
   * @param data 扫描结果数组
   */
  private handleScanResult(data: Array<scan.ScanResults>): void {
    console.info('Received scan result, devices count: ' + data.length);
    
    for (let device of data) {
      console.info('Device found - Address: ' + device.address + 
                   ', Name: ' + device.deviceName + 
                   ', RSSI: ' + device.rssi +
                   ', Connectable: ' + device.isConnectable);
      
      // 解析广播数据
      this.parseAdvertisementData(device.data);
    }
  }

  /**
   * 解析广播数据
   * @param data 广播数据ArrayBuffer
   */
  private parseAdvertisementData(data: ArrayBuffer): void {
    let advData = new Uint8Array(data);
    if (advData.byteLength === 0) {
      console.info('Advertisement data length is 0');
      return;
    }

    console.info('Advertisement data: ' + JSON.stringify(advData));
    
    let discoveryLevel: number = -1;
    let serviceData: Record<string, Uint8Array> = {};
    let standardUuids: string[] = [];
    let specificUuids: string[] = [];
    let localName: string = '';
    let manufactureSpecificData: Record<number, Uint8Array> = {};
    
    let curPos: number = 0;
    while (curPos < advData.byteLength) {
      let advDataType: number = advData[curPos++];
      let advDataLength: number = advData[curPos++];
      
      if (advDataLength === 0) {
        break;
      }

      switch (advDataType) {
        case SLE_ADV_DATA_TYPE_DISCOVERY_LEVEL:
          discoveryLevel = advData[curPos];
          console.info('Discovery level: ' + discoveryLevel);
          break;

        case SLE_ADV_DATA_TYPE_SERVICE_DATA_16BIT_UUID:
          this.parseServiceData(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, serviceData);
          break;

        case SLE_ADV_DATA_TYPE_SERVICE_DATA_128BIT_UUID:
          this.parseServiceData(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, serviceData);
          break;

        case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
        case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_16BIT_SERVICE_UUIDS:
          this.parseServiceUuid(NEARLINK_UUID_16_BIT_LENGTH, curPos, advDataLength, advData, standardUuids);
          break;

        case SLE_ADV_DATA_TYPE_COMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
        case SLE_ADV_DATA_TYPE_INCOMPLETE_LIST_OF_128BIT_SERVICE_UUIDS:
          this.parseServiceUuid(NEARLINK_UUID_128_BIT_LENGTH, curPos, advDataLength, advData, specificUuids);
          break;

        case SLE_ADV_DATA_TYPE_SHORTENED_LOCAL_NAME:
        case SLE_ADV_DATA_TYPE_COMPLETE_LOCAL_NAME:
          let tmpName: Uint8Array = advData.slice(curPos, curPos + advDataLength);
          let decoder = util.TextDecoder.create('utf-8');
          localName = decoder.decodeToString(new Uint8Array(tmpName));
          console.info('Local name: ' + localName);
          break;

        case SLE_ADV_DATA_TYPE_MANUFACTURER_SPECIFIC_DATA:
          this.parseManufactureData(curPos, advDataLength, advData, manufactureSpecificData);
          break;

        default:
          break;
      }

      curPos += advDataLength;
    }
  }

  /**
   * 解析服务数据信息
   */
  private parseServiceData(uuidLength: number, curPos: number, advDataLength: number,
                           advData: Uint8Array, serviceData: Record<string, Uint8Array>): void {
    let tmpUuid: Uint8Array = advData.slice(curPos, curPos + uuidLength);
    let uuid = this.getUuidFromUint8Array(uuidLength, tmpUuid);
    let tmpValue: Uint8Array = advData.slice(curPos + uuidLength, curPos + advDataLength);
    serviceData[uuid] = tmpValue;
    console.info('Service data parsed for UUID: ' + uuid);
  }

  /**
   * 解析服务标识列表
   */
  private parseServiceUuid(uuidLength: number, curPos: number, advDataLength: number,
                           advData: Uint8Array, serviceUuids: string[]): void {
    while (advDataLength > 0) {
      let tmpData: Uint8Array = advData.slice(curPos, curPos + uuidLength);
      serviceUuids.push(this.getUuidFromUint8Array(uuidLength, tmpData));
      advDataLength -= uuidLength;
      curPos += uuidLength;
    }
    console.info('Service UUIDs parsed: ' + JSON.stringify(serviceUuids));
  }

  /**
   * 解析厂商自定义信息
   */
  private parseManufactureData(curPos: number, advDataLength: number,
                                advData: Uint8Array, manufactureSpecificData: Record<number, Uint8Array>): void {
    let manufactureId: number = (advData[curPos + 1] << 8) + advData[curPos];
    let tmpValue: Uint8Array = advData.slice(curPos + NEARLINK_MANUFACTURE_ID_LENGTH, curPos + advDataLength);
    manufactureSpecificData[manufactureId] = tmpValue;
    console.info('Manufacture data parsed for ID: ' + manufactureId);
  }

  /**
   * 解析UUID
   */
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

  /**
   * 处理启动扫描错误
   */
  private handleStartScanError(errorCode: number): void {
    switch (errorCode) {
      case 201:
        console.error('Permission denied. Please apply for ohos.permission.ACCESS_NEARLINK in module.json5');
        break;
      case 401:
        console.error('Invalid parameter. Please check scan filters configuration');
        break;
      case 801:
        console.error('Capability not supported. Current device does not support NearLink');
        break;
      case 1009700003:
        console.error('NearLink is off. Please enable NearLink in Settings > Multi-device collaboration > NearLink');
        break;
      case 1009700099:
        console.error('Operation failed. Please retry or check NearLink status');
        break;
      default:
        console.error('Unknown error occurred');
    }
  }

  /**
   * 处理停止扫描错误
   */
  private handleStopScanError(errorCode: number): void {
    switch (errorCode) {
      case 201:
        console.error('Permission denied');
        break;
      case 801:
        console.error('Capability not supported');
        break;
      case 1009700003:
        console.error('NearLink is off');
        break;
      case 1009700099:
        console.error('Operation failed');
        break;
      default:
        console.error('Unknown error occurred');
    }
  }

  /**
   * 获取扫描状态
   */
  getScanState(): boolean {
    return this.isScanning;
  }
}

/**
 * 使用示例
 */
export function nearlinkScanExample(): void {
  let scanManager = new NearLinkScanManager();
  
  // 配置扫描过滤器
  let scanFilter1: scan.ScanFilters = {
    address: '11:22:33:44:AA:BB',
    deviceName: 'deviceName1'
  };
  
  let scanFilter2: scan.ScanFilters = {
    address: '22:33:44:AB:CD:EF',
    deviceName: 'deviceName2'
  };
  
  scanManager.setScanFilters([scanFilter1, scanFilter2]);
  
  // 配置扫描选项
  let scanOptions: scan.ScanOptions = {
    scanMode: scan.ScanMode.SCAN_MODE_LOW_POWER,
    duration: 30
  };
  
  scanManager.setScanOptions(scanOptions);
  
  // 启动扫描
  scanManager.startNearLinkScan().then(() => {
    console.info('Scan started');
    
    // 30秒后停止扫描
    setTimeout(() => {
      scanManager.stopNearLinkScan().then(() => {
        console.info('Scan stopped');
      }).catch((err) => {
        console.error('Failed to stop scan');
      });
    }, 30000);
  }).catch((err) => {
    console.error('Failed to start scan');
  });
}