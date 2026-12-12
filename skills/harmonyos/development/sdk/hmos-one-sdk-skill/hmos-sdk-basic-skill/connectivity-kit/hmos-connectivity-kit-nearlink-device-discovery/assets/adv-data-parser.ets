/**
 * 星闪广播数据解析器
 * 功能: 解析星闪设备的广播数据ArrayBuffer,提取发现等级、服务数据、UUID、设备名称、厂商数据等信息
 * API版本: 5.0.1(13)
 */

import { util } from '@kit.ArkTS';

// 广播数据类型定义
export enum AdvDataType {
  DISCOVERY_LEVEL = 0x01,
  SERVICE_DATA_16BIT_UUID = 0x03,
  SERVICE_DATA_128BIT_UUID = 0x04,
  COMPLETE_LIST_16BIT_SERVICE_UUIDS = 0x05,
  COMPLETE_LIST_128BIT_SERVICE_UUIDS = 0x06,
  INCOMPLETE_LIST_16BIT_SERVICE_UUIDS = 0x07,
  INCOMPLETE_LIST_128BIT_SERVICE_UUIDS = 0x08,
  SHORTENED_LOCAL_NAME = 0x0A,
  COMPLETE_LOCAL_NAME = 0x0B,
  MANUFACTURER_SPECIFIC_DATA = 0xFF
}

// UUID长度常量
const UUID_16_BIT_LENGTH = 2;
const UUID_128_BIT_LENGTH = 16;
const MANUFACTURE_ID_LENGTH = 2;

/**
 * 广播数据解析结果
 */
export interface AdvDataParseResult {
  discoveryLevel: number;
  serviceData: Record<string, Uint8Array>;
  standardUuids: string[];
  specificUuids: string[];
  localName: string;
  manufactureData: Record<number, Uint8Array>;
  rawData: Uint8Array;
}

/**
 * 广播数据解析器类
 */
export class AdvDataParser {
  /**
   * 解析广播数据
   * @param data 广播数据ArrayBuffer
   * @returns 解析结果对象
   */
  static parse(data: ArrayBuffer): AdvDataParseResult {
    let advData = new Uint8Array(data);
    
    if (advData.byteLength === 0) {
      console.warn('Advertisement data length is 0');
      return {
        discoveryLevel: -1,
        serviceData: {},
        standardUuids: [],
        specificUuids: [],
        localName: '',
        manufactureData: {},
        rawData: advData
      };
    }

    console.info('Parsing advertisement data: ' + JSON.stringify(advData));

    let result: AdvDataParseResult = {
      discoveryLevel: -1,
      serviceData: {},
      standardUuids: [],
      specificUuids: [],
      localName: '',
      manufactureData: {},
      rawData: advData
    };

    let curPos: number = 0;
    while (curPos < advData.byteLength) {
      let advDataType: number = advData[curPos++];
      let advDataLength: number = advData[curPos++];

      if (advDataLength === 0) {
        break;
      }

      this.parseAdvDataField(advDataType, curPos, advDataLength, advData, result);

      curPos += advDataLength;
    }

    return result;
  }

  /**
   * 解析广播数据字段
   */
  private static parseAdvDataField(advDataType: number, curPos: number, advDataLength: number,
                                    advData: Uint8Array, result: AdvDataParseResult): void {
    switch (advDataType) {
      case AdvDataType.DISCOVERY_LEVEL:
        result.discoveryLevel = advData[curPos];
        console.info('Discovery level: ' + result.discoveryLevel);
        break;

      case AdvDataType.SERVICE_DATA_16BIT_UUID:
        this.parseServiceData(UUID_16_BIT_LENGTH, curPos, advDataLength, advData, result.serviceData);
        break;

      case AdvDataType.SERVICE_DATA_128BIT_UUID:
        this.parseServiceData(UUID_128_BIT_LENGTH, curPos, advDataLength, advData, result.serviceData);
        break;

      case AdvDataType.COMPLETE_LIST_16BIT_SERVICE_UUIDS:
      case AdvDataType.INCOMPLETE_LIST_16BIT_SERVICE_UUIDS:
        this.parseServiceUuid(UUID_16_BIT_LENGTH, curPos, advDataLength, advData, result.standardUuids);
        break;

      case AdvDataType.COMPLETE_LIST_128BIT_SERVICE_UUIDS:
      case AdvDataType.INCOMPLETE_LIST_128BIT_SERVICE_UUIDS:
        this.parseServiceUuid(UUID_128_BIT_LENGTH, curPos, advDataLength, advData, result.specificUuids);
        break;

      case AdvDataType.SHORTENED_LOCAL_NAME:
      case AdvDataType.COMPLETE_LOCAL_NAME:
        result.localName = this.parseLocalName(curPos, advDataLength, advData);
        console.info('Local name: ' + result.localName);
        break;

      case AdvDataType.MANUFACTURER_SPECIFIC_DATA:
        this.parseManufactureData(curPos, advDataLength, advData, result.manufactureData);
        break;

      default:
        console.warn('Unknown advertisement data type: ' + advDataType);
        break;
    }
  }

  /**
   * 解析服务数据信息
   */
  private static parseServiceData(uuidLength: number, curPos: number, advDataLength: number,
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
  private static parseServiceUuid(uuidLength: number, curPos: number, advDataLength: number,
                                   advData: Uint8Array, serviceUuids: string[]): void {
    let remainingLength = advDataLength;
    while (remainingLength > 0) {
      let tmpData: Uint8Array = advData.slice(curPos, curPos + uuidLength);
      serviceUuids.push(this.getUuidFromUint8Array(uuidLength, tmpData));
      remainingLength -= uuidLength;
      curPos += uuidLength;
    }
    console.info('Service UUIDs parsed: ' + JSON.stringify(serviceUuids));
  }

  /**
   * 解析设备本地名称
   */
  private static parseLocalName(curPos: number, advDataLength: number, advData: Uint8Array): string {
    let tmpName: Uint8Array = advData.slice(curPos, curPos + advDataLength);
    let decoder = util.TextDecoder.create('utf-8');
    return decoder.decodeToString(new Uint8Array(tmpName));
  }

  /**
   * 解析厂商自定义信息
   */
  private static parseManufactureData(curPos: number, advDataLength: number,
                                       advData: Uint8Array, manufactureData: Record<number, Uint8Array>): void {
    // 厂商ID为2字节,小端模式
    let manufactureId: number = (advData[curPos + 1] << 8) + advData[curPos];
    let tmpValue: Uint8Array = advData.slice(curPos + MANUFACTURE_ID_LENGTH, curPos + advDataLength);
    manufactureData[manufactureId] = tmpValue;
    console.info('Manufacture data parsed for ID: ' + manufactureId);
  }

  /**
   * 从Uint8Array生成UUID字符串
   * @param uuidLength UUID长度(2字节或16字节)
   * @param uuidData UUID数据
   * @returns UUID字符串
   */
  private static getUuidFromUint8Array(uuidLength: number, uuidData: Uint8Array): string {
    let temp: string = '';
    // 小端模式,反向读取
    for (let i = uuidLength - 1; i > -1; i--) {
      temp += uuidData[i].toString(16).padStart(2, '0');
    }

    let uuid: string = '';
    switch (uuidLength) {
      case UUID_16_BIT_LENGTH:
        // 16位UUID转换为标准128位UUID格式
        uuid = `37BEA880-FC70-11EA-B720-00000000${temp}`;
        break;
      case UUID_128_BIT_LENGTH:
        // 128位UUID转换为标准格式
        uuid = `${temp.substring(0, 8)}-${temp.substring(8, 12)}-${temp.substring(12, 16)}-${temp.substring(16, 20)}-${temp.substring(20, 32)}`;
        break;
      default:
        console.warn('Unsupported UUID length: ' + uuidLength);
        break;
    }

    return uuid;
  }

  /**
   * 打印解析结果
   * @param result 解析结果对象
   */
  static printParseResult(result: AdvDataParseResult): void {
    console.info('=== Advertisement Data Parse Result ===');
    console.info('Discovery Level: ' + result.discoveryLevel);
    console.info('Local Name: ' + result.localName);
    console.info('Standard UUIDs: ' + JSON.stringify(result.standardUuids));
    console.info('Specific UUIDs: ' + JSON.stringify(result.specificUuids));
    console.info('Service Data: ' + JSON.stringify(Object.keys(result.serviceData)));
    console.info('Manufacture Data IDs: ' + JSON.stringify(Object.keys(result.manufactureData)));
    console.info('Raw Data Length: ' + result.rawData.byteLength);
    console.info('========================================');
  }
}

/**
 * 使用示例
 */
export function advDataParserExample(): void {
  // 模拟广播数据
  let mockAdvData = new Uint8Array([
    0x01, 0x01, 0x03, // 发现等级: 0x03
    0x0B, 0x05, 0x48, 0x65, 0x6C, 0x6C, 0x6F, // 设备名称: "Hello"
    0xFF, 0x04, 0x34, 0x12, 0x01, 0x02 // 厂商数据: ID=0x1234, Data=0102
  ]);
  
  let dataBuffer = mockAdvData.buffer;
  
  // 解析广播数据
  let result = AdvDataParser.parse(dataBuffer);
  
  // 打印解析结果
  AdvDataParser.printParseResult(result);
  
  // 输出:
  // Discovery Level: 3
  // Local Name: Hello
  // Manufacture Data IDs: ["1234"]
}