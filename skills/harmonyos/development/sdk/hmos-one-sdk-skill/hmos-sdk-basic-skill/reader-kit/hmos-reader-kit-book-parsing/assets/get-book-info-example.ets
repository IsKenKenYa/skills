import { common } from '@kit.AbilityKit';
import { bookParser } from '@kit.ReaderKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { image } from '@kit.ImageKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct BookInfoExample {
  private defaultHandler: bookParser.BookParserHandler | null = null;
  
  @State bookCover: image.PixelMap | null = null;
  @State bookTitle: string = '加载中...';
  @State author: string = '加载中...';
  @State bookLanguage: string = '';
  @State bookType: string = '';
  @State loadStatus: string = '正在解析书籍...';
  @State errorMessage: string = '';
  
  aboutToAppear(): void {
    this.loadBookInfo();
  }
  
  async loadBookInfo(): Promise<void> {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      let filePath: string = `${context.filesDir}/abc.epub`;
      
      hilog.info(0x0000, 'BookInfo', `Book file path: ${filePath}`);
      
      await this.initBookParser(filePath);
      
      if (this.defaultHandler) {
        await this.getBookInfo();
        await this.getBookCover();
        this.loadStatus = '书籍信息加载完成';
      } else {
        this.loadStatus = '解析器初始化失败';
        this.errorMessage = '请检查书籍文件是否存在';
      }
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'BookInfo', `Load book info failed: Code=${err.code}, Message=${err.message}`);
      this.loadStatus = '加载失败';
      this.errorMessage = `错误码: ${err.code}, 错误信息: ${err.message}`;
    }
  }
  
  // 初始化书籍解析器（必须先调用getDefaultHandler初始化解析器，再调用其他方法）
  // 注意：禁止对相同路径的书籍文件并发调用getDefaultHandler
  async initBookParser(filePath: string): Promise<void> {
    try {
      // getDefaultHandler为Promise异步调用，初始化BookParserHandler
      this.defaultHandler = await bookParser.getDefaultHandler(filePath);
      hilog.info(0x0000, 'BookInfo', 'Book parser initialized successfully');
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'BookInfo', `getDefaultHandler failed: Code=${err.code}, Message=${err.message}`);
      
      switch (err.code) {
        // 1017010003: 书籍文件格式不支持（仅支持txt/epub/mobi/azw/azw3）
        case 1017010003:
          this.errorMessage = '书籍文件格式不支持(仅支持txt/epub/mobi/azw/azw3)';
          break;
        // 1017010004: 文件不存在，需先导入书籍到应用沙箱目录
        case 1017010004:
          this.errorMessage = '书籍文件不存在,请先导入书籍到应用沙箱目录';
          break;
        // 401: 参数错误，文件路径无效
        case 401:
          this.errorMessage = '参数错误: 文件路径无效';
          break;
        default:
          this.errorMessage = `未知错误: ${err.message}`;
      }
      
      this.defaultHandler = null;
    }
  }
  
  // 获取书籍基本信息：提取书名(bookTitle)、作者(bookCreator)、语言(bookLanguage)、格式(bookType)
  async getBookInfo(): Promise<void> {
    if (!this.defaultHandler) {
      hilog.error(0x0000, 'BookInfo', 'Book parser is not initialized');
      this.errorMessage = '解析器未初始化';
      return;
    }
    
    try {
      // getBookInfo为同步调用，提取书籍元数据
      let bookInfo: bookParser.BookInfo = this.defaultHandler.getBookInfo();
      
      this.bookTitle = bookInfo.bookTitle || '未知书名';
      this.author = bookInfo.bookCreator || '未知作者';
      this.bookLanguage = bookInfo.bookLanguage || 'zh';
      this.bookType = bookInfo.bookType || 'unknown';
      
      hilog.info(0x0000, 'BookInfo', `Book info retrieved: Title=${this.bookTitle}, Author=${this.author}, Type=${this.bookType}`);
      
      hilog.info(0x0000, 'BookInfo', 'Book info: ' + JSON.stringify(bookInfo));
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'BookInfo', `getBookInfo failed: Code=${err.code}, Message=${err.message}`);
      
      if (err.code === 1017000001) {
        this.errorMessage = '书籍解析器未初始化';
      } else if (err.code === 1017010002) {
        this.errorMessage = '无效请求';
      }
    }
  }
  
  // 获取书籍封面图片：调用getResourceContent，spineIndex传-1获取书封二进制数据，再转为PixelMap展示
  async getBookCover(): Promise<void> {
    if (!this.defaultHandler) {
      hilog.error(0x0000, 'BookInfo', 'Book parser is not initialized');
      return;
    }
    
    try {
      let bookInfo: bookParser.BookInfo = this.defaultHandler.getBookInfo();
      
      if (bookInfo.bookCoverImage && bookInfo.bookCoverImage.trim() !== '') {
        hilog.info(0x0000, 'BookInfo', `Book cover image path: ${bookInfo.bookCoverImage}`);
        
        // spineIndex传-1表示获取书封，不需要指定具体章节索引
        let buffer: ArrayBuffer = this.defaultHandler.getResourceContent(-1, bookInfo.bookCoverImage);
        hilog.info(0x0000, 'BookInfo', `Cover buffer size: ${buffer.byteLength} bytes`);
        
        // 将书封二进制数据转为PixelMap展示
        let imageSource: image.ImageSource = image.createImageSource(buffer);
        this.bookCover = await imageSource.createPixelMap();
        imageSource.release();
        
        hilog.info(0x0000, 'BookInfo', 'Book cover loaded successfully');
      } else {
        hilog.warn(0x0000, 'BookInfo', 'No book cover image found, using placeholder');
        this.bookCover = null;
      }
    } catch (error) {
      let err = error as BusinessError;
      hilog.error(0x0000, 'BookInfo', `getBookCover failed: Code=${err.code}, Message=${err.message}`);
      
      // 1017010001: 无效的书脊项索引
      if (err.code === 1017010001) {
        this.errorMessage = '无效的书脊项索引';
      } else if (err.code === 1017010002) {
        // 1017010002: 无效请求，封面图片路径错误
        this.errorMessage = '无效请求: 封面图片路径错误';
      }
      
      // 降级处理：封面图片获取失败时使用默认封面或跳过封面展示
      this.bookCover = null;
    }
  }
  
  build() {
    Scroll() {
      Column() {
        Text(this.loadStatus)
          .fontSize(18)
          .fontColor('#333333')
          .margin({ top: 20, bottom: 10 })
        
        if (this.errorMessage && this.errorMessage.trim() !== '') {
          Text(this.errorMessage)
            .fontSize(16)
            .fontColor('#FF0000')
            .margin({ bottom: 20 })
        }
        
        if (this.bookCover) {
          Image(this.bookCover)
            .width(200)
            .aspectRatio(3 / 4)
            .borderRadius(8)
            .margin({ top: 20, bottom: 20 })
            .shadow({ radius: 10, color: '#CCCCCC', offsetX: 2, offsetY: 4 })
        } else {
          Column() {
            Text('暂无书封')
              .fontSize(16)
              .fontColor('#999999')
          }
          .width(200)
          .height(267)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .justifyContent(FlexAlign.Center)
          .margin({ top: 20, bottom: 20 })
        }
        
        Column() {
          Row() {
            Text('书名：')
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .fontColor('#666666')
            
            Text(this.bookTitle)
              .fontSize(18)
              .fontColor('#333333')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .margin({ top: 10 })
          
          Row() {
            Text('作者：')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor('#666666')
            
            Text(this.author)
              .fontSize(16)
              .fontColor('#333333')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .margin({ top: 8 })
          
          if (this.bookLanguage && this.bookLanguage.trim() !== '') {
            Row() {
              Text('语言：')
                .fontSize(14)
                .fontColor('#666666')
              
              Text(this.bookLanguage)
                .fontSize(14)
                .fontColor('#999999')
            }
            .width('100%')
            .margin({ top: 6 })
          }
          
          if (this.bookType && this.bookType.trim() !== '') {
            Row() {
              Text('格式：')
                .fontSize(14)
                .fontColor('#666666')
              
              Text(this.bookType)
                .fontSize(14)
                .fontColor('#999999')
            }
            .width('100%')
            .margin({ top: 4 })
          }
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 40 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}