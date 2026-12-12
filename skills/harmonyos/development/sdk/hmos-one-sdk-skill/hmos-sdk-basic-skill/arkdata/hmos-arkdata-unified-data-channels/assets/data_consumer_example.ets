import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class DataConsumerExample {
  private static readonly DOMAIN = 0xFF00;
  private static readonly TAG = '[DataConsumer]';
  
  public async queryAllData(): Promise<Array<unifiedDataChannel.UnifiedData>> {
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };
      
      return new Promise<Array<unifiedDataChannel.UnifiedData>>((resolve) => {
        unifiedDataChannel.queryData(options, (err, data) => {
          if (err === undefined) {
            hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
              `Succeeded in querying data. size = ${data.length}`);
            
            for (let i = 0; i < data.length; i++) {
              let records = data[i].getRecords();
              
              for (let j = 0; j < records.length; j++) {
                // 根据业务需要从记录中获取样式数据
                let types = records[j].getTypes();
                
                if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
                  let text = records[j].getEntry(
                    uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
                  ) as uniformDataStruct.PlainText;
                  hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
                    `PlainText ${i + 1}.${j + 1}: ${text.textContent}`);
                  
                  if (text.details != undefined) {
                    let details = text.details as Record<string, string>;
                    for (let kv of Object.entries(details)) {
                      hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
                        `Detail: ${kv[0]} = ${kv[1]}`);
                    }
                  }
                }
                
                if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
                  let html = records[j].getEntry(
                    uniformTypeDescriptor.UniformDataType.HTML
                  ) as uniformDataStruct.HTML;
                  hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
                    `HTML ${i + 1}.${j + 1}: ${html.htmlContent}`);
                  
                  if (html.plainContent != undefined) {
                    hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
                      `PlainContent: ${html.plainContent}`);
                  }
                }
                
                if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
                  let pixelMap = records[j].getEntry(
                    uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP
                  ) as uniformDataStruct.PixelMap;
                  hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
                    `PixelMap ${i + 1}.${j + 1}: PixelMap data exists`);
                }
              }
            }
            
            resolve(data);
          } else {
            hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
              `Failed to query data. code is ${err.code}, message is ${err.message}`);
            resolve([]);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
        `Query data throws an exception. code is ${error.code}, message is ${error.message}`);
      return [];
    }
  }
  
  public async queryByType(targetType: string): Promise<Array<unifiedDataChannel.UnifiedRecord>> {
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };
      
      return new Promise<Array<unifiedDataChannel.UnifiedRecord>>((resolve) => {
        unifiedDataChannel.queryData(options, (err, data) => {
          if (err === undefined) {
            let matchedRecords: Array<unifiedDataChannel.UnifiedRecord> = [];
            
            for (let i = 0; i < data.length; i++) {
              let records = data[i].getRecords();
              
              for (let j = 0; j < records.length; j++) {
                // 根据业务需要从记录中获取样式数据
                let types = records[j].getTypes();
                
                if (types.includes(targetType)) {
                  matchedRecords.push(records[j]);
                }
              }
            }
            
            hilog.info(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
              `Found ${matchedRecords.length} records of type ${targetType}`);
            resolve(matchedRecords);
          } else {
            hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
              `Failed to query data. code is ${err.code}, message is ${err.message}`);
            resolve([]);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
        `Query data throws an exception. code is ${error.code}, message is ${error.message}`);
      return [];
    }
  }
  
  public parsePlainText(record: unifiedDataChannel.UnifiedRecord): uniformDataStruct.PlainText | null {
    try {
      let types = record.getTypes();
      if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
        return record.getEntry(
          uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
        ) as uniformDataStruct.PlainText;
      }
      return null;
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
        `Parse PlainText throws an exception. code is ${error.code}, message is ${error.message}`);
      return null;
    }
  }
  
  public parseHTML(record: unifiedDataChannel.UnifiedRecord): uniformDataStruct.HTML | null {
    try {
      let types = record.getTypes();
      if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
        return record.getEntry(
          uniformTypeDescriptor.UniformDataType.HTML
        ) as uniformDataStruct.HTML;
      }
      return null;
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
        `Parse HTML throws an exception. code is ${error.code}, message is ${error.message}`);
      return null;
    }
  }
  
  public parsePixelMap(record: unifiedDataChannel.UnifiedRecord): uniformDataStruct.PixelMap | null {
    try {
      let types = record.getTypes();
      if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
        return record.getEntry(
          uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP
        ) as uniformDataStruct.PixelMap;
      }
      return null;
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataConsumerExample.DOMAIN, DataConsumerExample.TAG,
        `Parse PixelMap throws an exception. code is ${error.code}, message is ${error.message}`);
      return null;
    }
  }
}