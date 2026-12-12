import { common } from '@kit.AbilityKit';
import { bookParser } from '@kit.ReaderKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

class BookParserErrorHandler {
  private defaultHandler: bookParser.BookParserHandler | null = null;
  
  async initWithErrorHandling(filePath: string): Promise<boolean> {
    try {
      if (!filePath || filePath.trim() === '') {
        hilog.error(0x0000, 'ErrorHandler', 'File path is empty');
        return false;
      }
      
      if (!filePath.includes('/filesDir/') && !filePath.includes('/cacheDir/')) {
        hilog.warn(0x0000, 'ErrorHandler', 'File path may not be in sandbox directory');
      }
      
      // getDefaultHandler初始化解析器（禁止对相同路径书籍文件并发调用）
      this.defaultHandler = await bookParser.getDefaultHandler(filePath);
      hilog.info(0x0000, 'ErrorHandler', 'Parser initialized successfully');
      return true;
      
    } catch (error) {
      let err = error as BusinessError;
      
      switch (err.code) {
        case 401:
          hilog.error(0x0000, 'ErrorHandler', 'Parameter error: Invalid file path type or range');
          console.error('解决方案: 检查filePath参数是否为string类型,路径是否合法');
          break;
          
        case 1017000001:
          hilog.error(0x0000, 'ErrorHandler', 'Book parser not initialized');
          console.error('解决方案: 确保先调用getDefaultHandler成功');
          break;
          
        case 1017000999:
          hilog.error(0x0000, 'ErrorHandler', 'Other error: ' + err.message);
          console.error('解决方案: 查看详细错误信息,检查书籍文件完整性');
          break;
          
        case 1017010001:
          hilog.error(0x0000, 'ErrorHandler', 'Invalid spine item');
          console.error('解决方案: 检查spineIndex参数是否在有效范围(0到spineList.length-1)');
          break;
          
        case 1017010002:
          hilog.error(0x0000, 'ErrorHandler', 'Invalid request');
          console.error('解决方案: 检查API调用参数是否符合规范');
          break;
          
        case 1017010003:
          hilog.error(0x0000, 'ErrorHandler', 'Book file format unexpected');
          console.error('解决方案: 确认书籍格式为txt/epub/mobi/azw/azw3,不支持PDF');
          console.error('降级方案: 提示用户选择支持的格式书籍');
          break;
          
        case 1017010004:
          hilog.error(0x0000, 'ErrorHandler', 'File not exist');
          console.error('解决方案: 检查书籍文件路径,确认文件已导入沙箱目录');
          console.error('降级方案: 提示用户重新导入书籍文件');
          break;
          
        default:
          hilog.error(0x0000, 'ErrorHandler', `Unknown error code: ${err.code}, message: ${err.message}`);
          console.error('解决方案: 查看官方文档错误码说明,联系技术支持');
      }
      
      return false;
    }
  }
  
  async getBookInfoSafe(): Promise<bookParser.BookInfo | null> {
    if (!this.defaultHandler) {
      hilog.error(0x0000, 'ErrorHandler', 'Cannot get book info: parser not initialized');
      return null;
    }
    
    try {
      let bookInfo: bookParser.BookInfo = this.defaultHandler.getBookInfo();
      
      if (!bookInfo.bookTitle) {
        hilog.warn(0x0000, 'ErrorHandler', 'Book title is empty, using placeholder');
        bookInfo.bookTitle = '未知书名';
      }
      
      if (!bookInfo.bookCreator) {
        hilog.warn(0x0000, 'ErrorHandler', 'Book creator is empty, using placeholder');
        bookInfo.bookCreator = '未知作者';
      }
      
      hilog.info(0x0000, 'ErrorHandler', 'Book info retrieved successfully');
      return bookInfo;
      
    } catch (error) {
      let err = error as BusinessError;
      
      if (err.code === 1017000001) {
        hilog.error(0x0000, 'ErrorHandler', 'Book parser not initialized, re-initialize required');
      } else {
        hilog.error(0x0000, 'ErrorHandler', `getBookInfo error: Code=${err.code}, Message=${err.message}`);
      }
      
      return null;
    }
  }
  
  // getResourceContent获取书籍内容资源（ArrayBuffer格式，可用于书封/图片等）
  async getResourceContentSafe(spineIndex: number, filePath: string): Promise<ArrayBuffer | null> {
    if (!this.defaultHandler) {
      hilog.error(0x0000, 'ErrorHandler', 'Cannot get resource: parser not initialized');
      return null;
    }
    
    if (!filePath || filePath.trim() === '') {
      hilog.error(0x0000, 'ErrorHandler', 'Resource file path is empty');
      return null;
    }
    
    try {
      // 获取书封时spineIndex传-1；获取章节资源时传具体的SpineItem.index值
      let buffer: ArrayBuffer = this.defaultHandler.getResourceContent(spineIndex, filePath);
      
      if (buffer.byteLength === 0) {
        hilog.warn(0x0000, 'ErrorHandler', 'Resource buffer is empty');
        return null;
      }
      
      hilog.info(0x0000, 'ErrorHandler', `Resource content retrieved: ${buffer.byteLength} bytes`);
      return buffer;
      
    } catch (error) {
      let err = error as BusinessError;
      
      switch (err.code) {
        case 401:
          hilog.error(0x0000, 'ErrorHandler', 'Parameter error: spineIndex or filePath invalid');
          break;
          
        case 1017010001:
          hilog.error(0x0000, 'ErrorHandler', 'Invalid spine item: index out of range');
          break;
          
        case 1017010002:
          hilog.error(0x0000, 'ErrorHandler', 'Invalid request: resource path not found in book');
          break;
          
        default:
          hilog.error(0x0000, 'ErrorHandler', `getResourceContent error: Code=${err.code}`);
      }
      
      return null;
    }
  }
  
  // 错误降级处理：根据错误码执行对应的降级方案
  handleErrorWithFallback(errorCode: number, fallbackAction: () => void): void {
    hilog.error(0x0000, 'ErrorHandler', `Handling error code: ${errorCode}`);
    
    switch (errorCode) {
      // 1017010003: 格式不支持，提示用户选择其他格式书籍
      case 1017010003:
        console.error('格式不支持降级: 提示用户选择其他格式书籍');
        fallbackAction();
        break;
        
      // 1017010004: 文件不存在，提示用户重新导入书籍
      case 1017010004:
        console.error('文件不存在降级: 提示用户重新导入书籍');
        fallbackAction();
        break;
        
      // 1017000001: 解析器未初始化，重新初始化或跳过解析
      case 1017000001:
        console.error('解析器未初始化降级: 重新初始化或跳过解析');
        fallbackAction();
        break;
        
      default:
        console.error('其他错误降级: 显示错误信息并提供重试选项');
        fallbackAction();
    }
  }
}

async function demonstrateErrorHandling(context: common.UIAbilityContext): Promise<void> {
  let errorHandler = new BookParserErrorHandler();
  
  let filePath1 = `${context.filesDir}/nonexistent.epub`;
  let success1 = await errorHandler.initWithErrorHandling(filePath1);
  if (!success1) {
    errorHandler.handleErrorWithFallback(1017010004, () => {
      console.log('执行降级方案: 提示用户文件不存在');
    });
  }
  
  let filePath2 = `${context.filesDir}/invalid.pdf`;
  let success2 = await errorHandler.initWithErrorHandling(filePath2);
  if (!success2) {
    errorHandler.handleErrorWithFallback(1017010003, () => {
      console.log('执行降级方案: 提示用户格式不支持');
    });
  }
  
  let filePath3 = '';
  let success3 = await errorHandler.initWithErrorHandling(filePath3);
  if (!success3) {
    console.log('参数校验失败: 文件路径为空');
  }
}