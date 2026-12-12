import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = '[UnifiedDataChannel_Consumer]';
const LOG_DOMAIN = 0xFF00;

export class UnifiedDataConsumer {
  async queryAllData(): Promise<void> {
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `Succeeded in querying data. size = ${data.length}`);
          
          for (let i = 0; i < data.length; i++) {
            let records = data[i].getRecords();
            hilog.info(LOG_DOMAIN, TAG, `UnifiedData ${i + 1} has ${records.length} records`);
            
            for (let j = 0; j < records.length; j++) {
              // 根据业务需要从记录中获取样式数据
              let types = records[j].getTypes();
              hilog.info(LOG_DOMAIN, TAG, `Record ${j + 1} types: ${types.join(', ')}`);
              
              this.processRecordData(records[j], i, j);
            }
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `Failed to query data. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Query data throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private processRecordData(record: unifiedDataChannel.UnifiedRecord, dataIndex: number, recordIndex: number): void {
    let types = record.getTypes();

    if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
      let text = record.getEntry(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
      ) as uniformDataStruct.PlainText;
      
      hilog.info(LOG_DOMAIN, TAG, 
        `Data ${dataIndex + 1}, Record ${recordIndex + 1}, PlainText: ${text.textContent}`);
      
      if (text.abstract) {
        hilog.info(LOG_DOMAIN, TAG, `Abstract: ${text.abstract}`);
      }
      
      if (text.details) {
        let details = text.details as Record<string, string>;
        for (let [key, value] of Object.entries(details)) {
          hilog.info(LOG_DOMAIN, TAG, `Detail ${key}: ${value}`);
        }
      }
    }

    if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
      let html = record.getEntry(
        uniformTypeDescriptor.UniformDataType.HTML
      ) as uniformDataStruct.HTML;
      
      hilog.info(LOG_DOMAIN, TAG, 
        `Data ${dataIndex + 1}, Record ${recordIndex + 1}, HTML: ${html.htmlContent}`);
      
      if (html.plainContent) {
        hilog.info(LOG_DOMAIN, TAG, `Plain content: ${html.plainContent}`);
      }
      
      if (html.details) {
        let details = html.details as Record<string, string>;
        for (let [key, value] of Object.entries(details)) {
          hilog.info(LOG_DOMAIN, TAG, `Detail ${key}: ${value}`);
        }
      }
    }

    if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
      let pixelMap = record.getEntry(
        uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP
      ) as uniformDataStruct.PixelMap;
      
      hilog.info(LOG_DOMAIN, TAG, 
        `Data ${dataIndex + 1}, Record ${recordIndex + 1}, PixelMap available`);
      
      if (pixelMap.details) {
        let details = pixelMap.details as Record<string, number | string | Uint8Array>;
        for (let [key, value] of Object.entries(details)) {
          hilog.info(LOG_DOMAIN, TAG, `Detail ${key}: ${typeof value === 'object' ? 'Uint8Array' : value}`);
        }
      }
    }
  }

  async querySpecificData(key: string): Promise<void> {
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        key: key
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `Succeeded in querying specific data. size = ${data.length}`);
          
          if (data.length > 0) {
            let records = data[0].getRecords();
            hilog.info(LOG_DOMAIN, TAG, `Specific data has ${records.length} records`);
            
            for (let j = 0; j < records.length; j++) {
              this.processRecordData(records[j], 0, j);
            }
          } else {
            hilog.warn(LOG_DOMAIN, TAG, 'No data found with the specified key');
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `Failed to query specific data. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Query specific data throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  async checkDataTypes(): Promise<void> {
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, 'Checking data types in DATA_HUB');
          
          let typeSet = new Set<string>();
          
          for (let i = 0; i < data.length; i++) {
            let records = data[i].getRecords();
            
            for (let j = 0; j < records.length; j++) {
              // 根据业务需要从记录中获取样式数据
              let types = records[j].getTypes();
              types.forEach(type => typeSet.add(type));
            }
          }
          
          hilog.info(LOG_DOMAIN, TAG, `Available types: ${Array.from(typeSet).join(', ')}`);
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `Failed to check data types. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Check data types throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }
}