import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';

export class DataProviderExample {
  private static readonly DOMAIN = 0xFF00;
  private static readonly TAG = '[DataProvider]';
  
  public async insertMultiTypeData(): Promise<string | null> {
    try {
      let plainTextDetails: Record<string, string> = {
        'attr1': 'value1',
        'attr2': 'value2'
      };
      
      // 准备PlainText文本数据内容
      let plainText: uniformDataStruct.PlainText = {
        uniformDataType: 'general.plain-text',
        textContent: 'Hello world from DataProvider',
        abstract: 'This is abstract',
        details: plainTextDetails
      };
      
      let record = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
        plainText
      );
      
      let htmlDetails: Record<string, string> = {
        'title': 'HTML Title',
        'content': 'HTML Content'
      };
      
      // 准备HTML数据内容
      let html: uniformDataStruct.HTML = {
        uniformDataType: 'general.html',
        htmlContent: '<div><p>Hello world from DataProvider</p></div>',
        plainContent: 'Hello world from DataProvider',
        details: htmlDetails
      };
      
      // 为该记录增加一种样式，两种样式存储的是同一个数据，为不同表达形式
      record.addEntry(uniformTypeDescriptor.UniformDataType.HTML, html);
      
      let unifiedData = new unifiedDataChannel.UnifiedData(record);
      
      let arrayBuffer = new ArrayBuffer(4 * 200 * 200);
      let opt: image.InitializationOptions = {
        editable: true,
        pixelFormat: 3,
        size: { height: 200, width: 200 },
        alphaType: 3
      };
      
      let pixelMapDetails: Record<string, number | string | Uint8Array> = {
        'width': 200,
        'height': 200,
        'format': 'RGBA'
      };
      
      // 准备PixelMap数据内容
      let pixelMap: uniformDataStruct.PixelMap = {
        uniformDataType: 'openharmony.pixel-map',
        pixelMap: image.createPixelMapSync(arrayBuffer, opt),
        details: pixelMapDetails
      };
      
      unifiedData.addRecord(new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP,
        pixelMap
      ));
      
      // 指定要插入数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };
      
      return new Promise<string | null>((resolve) => {
        unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
          if (err === undefined) {
            hilog.info(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              `Succeeded in inserting data. key = ${key}`);
            resolve(key);
          } else {
            hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              `Failed to insert data. code is ${err.code}, message is ${err.message}`);
            resolve(null);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
        `Insert data throws an exception. code is ${error.code}, message is ${error.message}`);
      return null;
    }
  }
  
  public async updateData(key: string): Promise<boolean> {
    try {
      // 创建更新的数据对象
      let plainTextUpdate: uniformDataStruct.PlainText = {
        uniformDataType: 'general.plain-text',
        textContent: 'Updated: How are you',
        abstract: 'Updated abstract'
      };
      
      let recordUpdate = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
        plainTextUpdate
      );
      
      let htmlUpdate: uniformDataStruct.HTML = {
        uniformDataType: 'general.html',
        htmlContent: '<div><p>Updated: How are you</p></div>',
        plainContent: 'Updated: How are you'
      };
      
      recordUpdate.addEntry(uniformTypeDescriptor.UniformDataType.HTML, htmlUpdate);
      
      let unifiedDataUpdate = new unifiedDataChannel.UnifiedData(recordUpdate);
      
      // 指定要更新的统一数据对象的URI
      let optionsUpdate: unifiedDataChannel.Options = {
        key: key
      };
      
      return new Promise<boolean>((resolve) => {
        unifiedDataChannel.updateData(optionsUpdate, unifiedDataUpdate, (err) => {
          if (err === undefined) {
            hilog.info(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              'Succeeded in updating data.');
            resolve(true);
          } else {
            hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              `Failed to update data. code is ${err.code}, message is ${err.message}`);
            resolve(false);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
        `Update data throws an exception. code is ${error.code}, message is ${error.message}`);
      return false;
    }
  }
  
  public async deleteData(): Promise<number> {
    try {
      // 指定要删除数据的数据通路枚举类型
      let optionsDelete: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };
      
      return new Promise<number>((resolve) => {
        unifiedDataChannel.deleteData(optionsDelete, (err, data) => {
          if (err === undefined) {
            hilog.info(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              `Succeeded in deleting data. size = ${data.length}`);
            
            for (let i = 0; i < data.length; i++) {
              let records = data[i].getRecords();
              for (let j = 0; j < records.length; j++) {
                // 根据业务需要从记录中获取样式数据
                let types = records[j].getTypes();
                if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
                  let text = records[j].getEntry(
                    uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
                  ) as uniformDataStruct.PlainText;
                  hilog.info(DataProviderExample.DOMAIN, DataProviderExample.TAG,
                    `${i + 1}.${text.textContent}`);
                }
              }
            }
            resolve(data.length);
          } else {
            hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
              `Failed to delete data. code is ${err.code}, message is ${err.message}`);
            resolve(0);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(DataProviderExample.DOMAIN, DataProviderExample.TAG,
        `Delete data throws an exception. code is ${error.code}, message is ${error.message}`);
      return 0;
    }
  }
}