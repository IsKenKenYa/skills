import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';

const TAG = '[UnifiedDataChannel_Example]';
const LOG_DOMAIN = 0xFF00;

export class UnifiedDataChannelExample {
  private dataKey: string = '';

  async runCompleteFlow(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, '=== Starting Complete Unified Data Channel Flow ===');
    
    await this.step1_CreateDataObject();
    await this.delay(100);
    
    await this.step2_InsertData();
    await this.delay(100);
    
    await this.step3_QueryData();
    await this.delay(100);
    
    await this.step4_UpdateData();
    await this.delay(100);
    
    await this.step5_QueryUpdatedData();
    await this.delay(100);
    
    await this.step6_DeleteData();
    await this.delay(100);
    
    await this.step7_QueryAfterDelete();
    
    hilog.info(LOG_DOMAIN, TAG, '=== Complete Flow Finished ===');
  }

  private async step1_CreateDataObject(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 1: Creating data object with multiple types');
    
    try {
      let plainTextDetails: Record<string, string> = {
        'source': 'example_app',
        'timestamp': new Date().toISOString()
      };

      // 准备PlainText文本数据内容
      let plainText: uniformDataStruct.PlainText = {
        uniformDataType: 'general.plain-text',
        textContent: 'Initial text content',
        abstract: 'Initial abstract',
        details: plainTextDetails
      };

      let record = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, 
        plainText
      );

      let htmlDetails: Record<string, string> = {
        'format': 'html5'
      };

      // 准备HTML数据内容
      let htmlObj: uniformDataStruct.HTML = {
        uniformDataType: 'general.html',
        htmlContent: '<div><h1>Initial HTML</h1><p>Content</p></div>',
        plainContent: 'Initial HTML Content',
        details: htmlDetails
      };

      // 为该记录增加一种样式，两种样式存储的是同一个数据，为不同表达形式
      record.addEntry(uniformTypeDescriptor.UniformDataType.HTML, htmlObj);

      let unifiedData = new unifiedDataChannel.UnifiedData(record);

      let arrayBuffer = new ArrayBuffer(4 * 10 * 10);
      let opt: image.InitializationOptions = {
        editable: true,
        pixelFormat: 3,
        size: { height: 10, width: 10 },
        alphaType: 3
      };

      let pixelMapDetails: Record<string, number | string | Uint8Array> = {
        'width': 10,
        'height': 10,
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

      hilog.info(LOG_DOMAIN, TAG, 'Data object created successfully');
      
      let summary = unifiedData.getProperties();
      hilog.info(LOG_DOMAIN, TAG, `Data properties: timestamp = ${summary.timestamp}`);
      
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 1 failed. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step2_InsertData(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 2: Inserting data into DATA_HUB');
    
    try {
      // 准备PlainText文本数据内容
      let plainText: uniformDataStruct.PlainText = {
        uniformDataType: 'general.plain-text',
        textContent: 'Initial text content',
        abstract: 'Initial abstract'
      };

      let record = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, 
        plainText
      );

      // 准备HTML数据内容
      let htmlObj: uniformDataStruct.HTML = {
        uniformDataType: 'general.html',
        htmlContent: '<div><h1>Initial HTML</h1><p>Content</p></div>',
        plainContent: 'Initial HTML Content'
      };

      // 为该记录增加一种样式，两种样式存储的是同一个数据，为不同表达形式
      record.addEntry(uniformTypeDescriptor.UniformDataType.HTML, htmlObj);

      let unifiedData = new unifiedDataChannel.UnifiedData(record);

      let arrayBuffer = new ArrayBuffer(4 * 10 * 10);
      let opt: image.InitializationOptions = {
        editable: true,
        pixelFormat: 3,
        size: { height: 10, width: 10 },
        alphaType: 3
      };

      // 准备PixelMap数据内容
      let pixelMap: uniformDataStruct.PixelMap = {
        uniformDataType: 'openharmony.pixel-map',
        pixelMap: image.createPixelMapSync(arrayBuffer, opt)
      };

      unifiedData.addRecord(new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP, 
        pixelMap
      ));

      // 指定要插入数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
        if (err === undefined) {
          this.dataKey = key;
          // key格式: udmf://DataHub/bundleName/groupId
          hilog.info(LOG_DOMAIN, TAG, `✓ Data inserted successfully. key = ${key}`);
          
          let keyParts = key.split('/');
          hilog.info(LOG_DOMAIN, TAG, `Key structure: protocol=${keyParts[0]}, intention=${keyParts[2]}, bundleName=${keyParts[3]}, groupId=${keyParts[4]}`);
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 2 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 2 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step3_QueryData(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 3: Querying all data from DATA_HUB');
    
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `✓ Query succeeded. Total data count = ${data.length}`);
          
          for (let i = 0; i < data.length; i++) {
            let records = data[i].getRecords();
            hilog.info(LOG_DOMAIN, TAG, `UnifiedData ${i + 1}: ${records.length} records`);
            
            for (let j = 0; j < records.length; j++) {
              // 根据业务需要从记录中获取样式数据
              let types = records[j].getTypes();
              hilog.info(LOG_DOMAIN, TAG, `  Record ${j + 1}: types = ${types.join(', ')}`);
              
              if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
                let text = records[j].getEntry(
                  uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
                ) as uniformDataStruct.PlainText;
                hilog.info(LOG_DOMAIN, TAG, `    PlainText: ${text.textContent}`);
              }
              
              if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
                let html = records[j].getEntry(
                  uniformTypeDescriptor.UniformDataType.HTML
                ) as uniformDataStruct.HTML;
                hilog.info(LOG_DOMAIN, TAG, `    HTML: ${html.htmlContent.substring(0, 50)}...`);
              }
              
              if (types.includes(uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP)) {
                hilog.info(LOG_DOMAIN, TAG, `    PixelMap: available`);
              }
            }
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 3 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 3 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step4_UpdateData(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 4: Updating existing data');
    
    if (!this.dataKey) {
      hilog.warn(LOG_DOMAIN, TAG, 'No data key available. Skipping update.');
      return;
    }

    try {
      // 创建更新的数据对象
      let plainTextUpdate: uniformDataStruct.PlainText = {
        uniformDataType: 'general.plain-text',
        textContent: 'Updated text content',
        abstract: 'Updated abstract'
      };

      let recordUpdate = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT, 
        plainTextUpdate
      );

      let htmlUpdate: uniformDataStruct.HTML = {
        uniformDataType: 'general.html',
        htmlContent: '<div><h1>Updated HTML</h1><p>New Content</p></div>',
        plainContent: 'Updated HTML Content'
      };

      recordUpdate.addEntry(uniformTypeDescriptor.UniformDataType.HTML, htmlUpdate);

      let unifiedDataUpdate = new unifiedDataChannel.UnifiedData(recordUpdate);

      // 指定要更新的统一数据对象的URI
      let optionsUpdate: unifiedDataChannel.Options = {
        key: this.dataKey
      };

      hilog.info(LOG_DOMAIN, TAG, `Updating data with key: ${this.dataKey}`);

      unifiedDataChannel.updateData(optionsUpdate, unifiedDataUpdate, (err) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, '✓ Data updated successfully');
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 4 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 4 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step5_QueryUpdatedData(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 5: Querying updated data');
    
    if (!this.dataKey) {
      hilog.warn(LOG_DOMAIN, TAG, 'No data key available. Skipping query.');
      return;
    }

    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        key: this.dataKey
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `✓ Query specific data succeeded. size = ${data.length}`);
          
          if (data.length > 0) {
            let records = data[0].getRecords();
            
            for (let j = 0; j < records.length; j++) {
              let types = records[j].getTypes();
              
              if (types.includes(uniformTypeDescriptor.UniformDataType.PLAIN_TEXT)) {
                let text = records[j].getEntry(
                  uniformTypeDescriptor.UniformDataType.PLAIN_TEXT
                ) as uniformDataStruct.PlainText;
                hilog.info(LOG_DOMAIN, TAG, `  Updated PlainText: ${text.textContent}`);
              }
              
              if (types.includes(uniformTypeDescriptor.UniformDataType.HTML)) {
                let html = records[j].getEntry(
                  uniformTypeDescriptor.UniformDataType.HTML
                ) as uniformDataStruct.HTML;
                hilog.info(LOG_DOMAIN, TAG, `  Updated HTML: ${html.htmlContent.substring(0, 50)}...`);
              }
            }
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 5 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 5 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step6_DeleteData(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 6: Deleting data from DATA_HUB');
    
    try {
      // 指定要删除数据的数据通路枚举类型
      let optionsDelete: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.deleteData(optionsDelete, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `✓ Delete succeeded. Deleted ${data.length} data items`);
          
          for (let i = 0; i < data.length; i++) {
            let records = data[i].getRecords();
            hilog.info(LOG_DOMAIN, TAG, `  Deleted data ${i + 1}: ${records.length} records`);
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 6 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 6 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async step7_QueryAfterDelete(): Promise<void> {
    hilog.info(LOG_DOMAIN, TAG, 'Step 7: Verifying data is deleted');
    
    try {
      // 指定要查询数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };

      unifiedDataChannel.queryData(options, (err, data) => {
        if (err === undefined) {
          hilog.info(LOG_DOMAIN, TAG, `✓ Query succeeded. Remaining data count = ${data.length}`);
          
          if (data.length === 0) {
            hilog.info(LOG_DOMAIN, TAG, '✓ All data has been deleted successfully');
          } else {
            hilog.warn(LOG_DOMAIN, TAG, `⚠ Some data still exists: ${data.length} items`);
          }
        } else {
          hilog.error(LOG_DOMAIN, TAG, 
            `✗ Step 7 failed. code: ${err.code}, message: ${err.message}`);
        }
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(LOG_DOMAIN, TAG, 
        `Step 7 throws exception. code: ${error.code}, message: ${error.message}`);
    }
  }

  private async delay(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }
}