import { unifiedDataChannel, uniformTypeDescriptor, uniformDataStruct } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { image } from '@kit.ImageKit';

export class MultiTypeDataExample {
  private static readonly DOMAIN = 0xFF00;
  private static readonly TAG = '[MultiTypeData]';
  
  public createPlainTextWithDetails(): uniformDataStruct.PlainText {
    let plainTextDetails: Record<string, string> = {
      'title': 'Document Title',
      'author': 'Author Name',
      'created': '2026-07-02',
      'version': '1.0'
    };
    
    // 准备PlainText文本数据内容
    let plainText: uniformDataStruct.PlainText = {
      uniformDataType: 'general.plain-text',
      textContent: 'This is a multi-type data example demonstrating PlainText with detailed attributes.',
      abstract: 'Demonstration of PlainText with details',
      details: plainTextDetails
    };
    
    return plainText;
  }
  
  public createHTMLWithStyles(): uniformDataStruct.HTML {
    let htmlDetails: Record<string, string> = {
      'stylesheet': 'custom.css',
      'language': 'zh-CN',
      'encoding': 'UTF-8'
    };
    
    // 准备HTML数据内容
    let html: uniformDataStruct.HTML = {
      uniformDataType: 'general.html',
      htmlContent: `
        <!DOCTYPE html>
        <html lang="zh-CN">
        <head>
          <meta charset="UTF-8">
          <title>Multi-Type Data Example</title>
        </head>
        <body>
          <h1>Multi-Type Data Example</h1>
          <p>This is a comprehensive example demonstrating HTML data with styles.</p>
          <div class="content">
            <p>Content paragraph with rich formatting.</p>
          </div>
        </body>
        </html>
      `,
      plainContent: 'Multi-Type Data Example: This is a comprehensive example demonstrating HTML data with styles.',
      details: htmlDetails
    };
    
    return html;
  }
  
  public createHyperlinkData(): uniformDataStruct.Hyperlink {
    let hyperlinkDetails: Record<string, string> = {
      'category': 'documentation',
      'tags': 'harmonyos,udmf,example',
      'lastUpdated': '2026-07-02'
    };
    
    let hyperlink: uniformDataStruct.Hyperlink = {
      uniformDataType: 'general.hyperlink',
      url: 'https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/unified-data-channels',
      description: 'HarmonyOS UDMF Official Documentation',
      details: hyperlinkDetails
    };
    
    return hyperlink;
  }
  
  public createPixelMapData(): uniformDataStruct.PixelMap {
    let arrayBuffer = new ArrayBuffer(4 * 300 * 300);
    
    let pixelMapDetails: Record<string, number | string | Uint8Array> = {
      'width': 300,
      'height': 300,
      'format': 'RGBA_8888',
      'colorSpace': 'sRGB'
    };
    
    let opt: image.InitializationOptions = {
      editable: true,
      pixelFormat: 3,
      size: { height: 300, width: 300 },
      alphaType: 3
    };
    
    // 准备PixelMap数据内容
    let pixelMap: uniformDataStruct.PixelMap = {
      uniformDataType: 'openharmony.pixel-map',
      pixelMap: image.createPixelMapSync(arrayBuffer, opt),
      details: pixelMapDetails
    };
    
    return pixelMap;
  }
  
  public async insertMultiTypeUnifiedData(): Promise<string | null> {
    try {
      let plainText = this.createPlainTextWithDetails();
      let html = this.createHTMLWithStyles();
      let hyperlink = this.createHyperlinkData();
      let pixelMap = this.createPixelMapData();
      
      let plainTextRecord = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.PLAIN_TEXT,
        plainText
      );
      
      // 为该记录增加一种样式，两种样式存储的是同一个数据，为不同表达形式
      plainTextRecord.addEntry(uniformTypeDescriptor.UniformDataType.HTML, html);
      
      let hyperlinkRecord = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.HYPERLINK,
        hyperlink
      );
      
      let pixelMapRecord = new unifiedDataChannel.UnifiedRecord(
        uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP,
        pixelMap
      );
      
      let unifiedData = new unifiedDataChannel.UnifiedData();
      unifiedData.addRecord(plainTextRecord);
      unifiedData.addRecord(hyperlinkRecord);
      unifiedData.addRecord(pixelMapRecord);
      
      // 指定要插入数据的数据通路枚举类型
      let options: unifiedDataChannel.Options = {
        intention: unifiedDataChannel.Intention.DATA_HUB
      };
      
      return new Promise<string | null>((resolve) => {
        unifiedDataChannel.insertData(options, unifiedData, (err, key) => {
          if (err === undefined) {
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `Succeeded in inserting multi-type data. key = ${key}`);
            resolve(key);
          } else {
            hilog.error(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `Failed to insert multi-type data. code is ${err.code}, message is ${err.message}`);
            resolve(null);
          }
        });
      });
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
        `Insert multi-type data throws an exception. code is ${error.code}, message is ${error.message}`);
      return null;
    }
  }
  
  public displayAllDataTypes(data: unifiedDataChannel.UnifiedData): void {
    try {
      let records = data.getRecords();
      
      hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
        `Total records: ${records.length}`);
      
      for (let i = 0; i < records.length; i++) {
        let types = records[i].getTypes();
        
        hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
          `Record ${i + 1} has ${types.length} types: ${types.join(', ')}`);
        
        // 根据业务需要从记录中获取样式数据
        for (let type of types) {
          let entry = records[i].getEntry(type);
          
          if (type === uniformTypeDescriptor.UniformDataType.PLAIN_TEXT) {
            let plainText = entry as uniformDataStruct.PlainText;
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `PlainText content: ${plainText.textContent.substring(0, 50)}...`);
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `PlainText abstract: ${plainText.abstract}`);
          }
          
          if (type === uniformTypeDescriptor.UniformDataType.HTML) {
            let html = entry as uniformDataStruct.HTML;
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `HTML content length: ${html.htmlContent.length} characters`);
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `Plain content: ${html.plainContent}`);
          }
          
          if (type === uniformTypeDescriptor.UniformDataType.HYPERLINK) {
            let hyperlink = entry as uniformDataStruct.Hyperlink;
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `Hyperlink URL: ${hyperlink.url}`);
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `Hyperlink description: ${hyperlink.description}`);
          }
          
          if (type === uniformTypeDescriptor.UniformDataType.OPENHARMONY_PIXEL_MAP) {
            let pixelMap = entry as uniformDataStruct.PixelMap;
            hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
              `PixelMap data exists`);
            if (pixelMap.details != undefined) {
              let details = pixelMap.details as Record<string, number | string | Uint8Array>;
              hilog.info(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
                `PixelMap details: ${JSON.stringify(details)}`);
            }
          }
        }
      }
    } catch (e) {
      let error: BusinessError = e as BusinessError;
      hilog.error(MultiTypeDataExample.DOMAIN, MultiTypeDataExample.TAG,
        `Display data throws an exception. code is ${error.code}, message is ${error.message}`);
    }
  }
}