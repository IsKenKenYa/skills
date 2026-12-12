/**
 * 完整的阅读器页面示例
 * 展示如何使用Reader Kit构建书籍阅读器
 * 
 * 功能：
 * - 初始化阅读器组件
 * - 解析书籍文件（支持txt/epub/mobi/azw/azw3）
 * - 设置排版属性
 * - 打开书籍并阅读
 * - 监听页面展示事件
 * - 手动翻页
 * - 退出时释放资源
 */

import { bookParser, ReadPageComponent, readerCore } from '@kit.ReaderKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { display } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct ReaderPageExample {
  // 组件控制器，用于调用排版相关能力
  private readerComponentController: readerCore.ReaderComponentController = 
    new readerCore.ReaderComponentController();
  
  // 默认设置项，用于初始化阅读器页面的默认属性
  private readerSetting: readerCore.ReaderSetting = {
    fontName: '系统字体',
    fontPath: '',
    fontSize: 18,
    fontColor: '#000000',
    fontWeight: 400,
    lineHeight: 1.9,
    nightMode: false,
    themeColor: 'rgba(248, 249, 250, 1)',
    themeBgImg: '',
    flipMode: '0', // '0': 仿真翻页, '1': 横滑翻页
    scaledDensity: display.getDefaultDisplaySync().scaledDensity > 0 ? 
      display.getDefaultDisplaySync().scaledDensity : 1,
    viewPortWidth: 1260, // 视口宽度，需要根据设备实际情况获取
    viewPortHeight: 2720, // 视口高度，需要根据设备实际情况获取
  };
  
  // 书籍解析器
  private bookParserHandler: bookParser.BookParserHandler | null = null;
  
  // 是否正在加载页面
  @State isLoading: boolean = true;
  
  // 是否显示菜单栏
  @State showMenu: boolean = false;
  
  // 当前阅读进度
  @State currentProgress: string = '第0章 第0页';
  
  // 书籍基本信息
  @State bookTitle: string = '';
  @State bookAuthor: string = '';
  
  // 书籍文件路径（示例）
  private bookFilePath: string = '';
  
  /**
   * 页面即将出现时的生命周期回调
   * 在此初始化阅读器
   */
  aboutToAppear(): void {
    hilog.info(0x0000, 'ReaderPage', 'aboutToAppear start');
    
    // 获取应用上下文
    let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    
    // 设置书籍文件路径（需要提前导入到沙箱目录）
    this.bookFilePath = `${context.filesDir}/sample.epub`;
    
    // 注册监听器
    this.registerListener();
    
    // 初始化并打开书籍
    this.startPlay(this.bookFilePath, 0, '');
  }
  
  /**
   * 注册监听器
   * 监听页面展示事件，获取阅读进度
   */
  private registerListener(): void {
    // 注册页面展示监听器
    this.readerComponentController.on('pageShow', (data: readerCore.PageDataInfo): void => {
      hilog.info(0x0000, 'ReaderPage', 
        `pageShow: resourceIndex=${data.resourceIndex}, pageOffset=${data.pageOffset}, state=${data.state}`);
      
      // 页面加载成功后隐藏加载提示
      if (data.state === readerCore.PageState.PAGE_ON_SHOW) {
        this.isLoading = false;
        
        // 更新当前进度显示
        this.currentProgress = `第${data.resourceIndex}章 第${data.pageOffset}页`;
        
        // 可以在此保存阅读进度到本地存储
        // 保存数据：data.resourceIndex（章节索引）和 data.startDomPos（章节内位置）
        this.saveReadingProgress(data.resourceIndex, data.startDomPos);
      } else if (data.state === readerCore.PageState.OPEN_BOOK_FAIL) {
        // 页面加载失败
        hilog.error(0x0000, 'ReaderPage', 'pageShow: page load failed');
        this.isLoading = false;
      }
    });
    
    // 注册资源请求监听器（可选，用于自定义字体）
    this.readerComponentController.on('resourceRequest', (fileName: string): ArrayBuffer => {
      hilog.info(0x0000, 'ReaderPage', `resourceRequest: fileName=${fileName}`);
      
      // 如果有自定义字体，在此返回字体文件的ArrayBuffer
      // 示例：返回空ArrayBuffer表示不使用自定义字体
      return new ArrayBuffer(0);
    });
  }
  
  /**
   * 保存阅读进度到本地存储
   * @param resourceIndex 章节索引
   * @param domPos 章节内位置
   */
  private saveReadingProgress(resourceIndex: number, domPos: string): void {
    // TODO: 实现本地存储保存逻辑
    // 可以使用Preferences API保存到本地
    hilog.info(0x0000, 'ReaderPage', 
      `saveReadingProgress: resourceIndex=${resourceIndex}, domPos=${domPos}`);
  }
  
  /**
   * 初始化阅读器并打开书籍
   * @param filePath 书籍文件路径
   * @param spineIndex 章节索引（从0开始）
   * @param domPos 章节内位置（空字符串表示从头开始）
   */
  private async startPlay(filePath: string, spineIndex: number, domPos: string): void {
    try {
      hilog.info(0x0000, 'ReaderPage', 
        `startPlay: filePath=${filePath}, spineIndex=${spineIndex}, domPos=${domPos}`);
      
      // 获取应用上下文
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      
      // 步骤1：初始化组件控制器（init必须优先于其他接口调用）
      let initPromise = this.readerComponentController.init(context);
      
      // 步骤2：初始化书籍解析器（相同路径的书籍文件禁止并发调用getDefaultHandler）
      let bookParserHandlerPromise = bookParser.getDefaultHandler(filePath);
      
      // 并行执行初始化和解析，提高效率
      let result: [bookParser.BookParserHandler, void] = 
        await Promise.all([bookParserHandlerPromise, initPromise]);
      
      this.bookParserHandler = result[0];
      
      // 获取书籍基本信息
      let bookInfo = this.bookParserHandler.getBookInfo();
      this.bookTitle = bookInfo.bookTitle;
      this.bookAuthor = bookInfo.bookCreator || '未知作者';
      
      hilog.info(0x0000, 'ReaderPage', 
        `bookInfo: title=${this.bookTitle}, author=${this.bookAuthor}, format=${bookInfo.bookType}`);
      
      // 步骤3：设置页面排版属性
      this.readerComponentController.setPageConfig(this.readerSetting);
      
      // 步骤4：注册书籍解析器到控制器（registerBookParser必须在startPlay之前调用）
      this.readerComponentController.registerBookParser(this.bookParserHandler);
      
      // 步骤5：打开书籍并跳转到指定章节（spineIndex从0开始）
      await this.readerComponentController.startPlay(spineIndex || 0, domPos);
      
      hilog.info(0x0000, 'ReaderPage', 'startPlay succeeded');
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ReaderPage', 
        `startPlay failed, code: ${error.code}, message: ${error.message}`);
      
      // 错误处理
      this.handleStartPlayError(error);
    }
  }
  
  /**
   * 处理初始化错误
   * @param error 错误对象
   */
  private handleStartPlayError(error: BusinessError): void {
    this.isLoading = false;
    
    switch (error.code) {
      case 1017010004: // 文件不存在
        hilog.error(0x0000, 'ReaderPage', '书籍文件不存在，请先导入书籍到沙箱目录');
        // TODO: 提示用户导入书籍文件
        break;
      case 1017010003: // 书籍格式异常
        hilog.error(0x0000, 'ReaderPage', '书籍格式不支持，请使用txt/epub/mobi/azw/azw3格式');
        break;
      case 1016900002: // ReadPageComponent未初始化
        hilog.error(0x0000, 'ReaderPage', '阅读器未初始化，请先调用init接口');
        break;
      case 1016910001: // 无效的spine item
        hilog.error(0x0000, 'ReaderPage', '无效的章节索引，请检查书籍内容');
        break;
      case 1017000001: // 书籍解析器未初始化
        hilog.error(0x0000, 'ReaderPage', '书籍解析器未初始化，请先调用getDefaultHandler');
        break;
      default:
        hilog.error(0x0000, 'ReaderPage', `其他错误: ${error.message}`);
        break;
    }
  }
  
  /**
   * 翻到下一页
   */
  private nextPage(): void {
    try {
      this.readerComponentController.flipPage(true);
      hilog.info(0x0000, 'ReaderPage', 'flipPage next succeeded');
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ReaderPage', 
        `flipPage failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  /**
   * 翻到上一页
   */
  private prevPage(): void {
    try {
      this.readerComponentController.flipPage(false);
      hilog.info(0x0000, 'ReaderPage', 'flipPage prev succeeded');
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ReaderPage', 
        `flipPage failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  /**
   * 显示或隐藏菜单栏
   */
  private toggleMenu(): void {
    this.showMenu = !this.showMenu;
  }
  
  /**
   * 页面即将消失时的生命周期回调
   * 在此释放资源
   */
  aboutToDisappear(): void {
    hilog.info(0x0000, 'ReaderPage', 'aboutToDisappear start');
    
    // 注销监听器
    this.readerComponentController.off('pageShow');
    this.readerComponentController.off('resourceRequest');
    
    // 释放阅读器实例和书籍资源
    try {
      this.readerComponentController.releaseBook();
      hilog.info(0x0000, 'ReaderPage', 'releaseBook succeeded');
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ReaderPage', 
        `releaseBook failed, code: ${error.code}, message: ${error.message}`);
    }
    
    // 清空解析器引用
    this.bookParserHandler = null;
  }
  
  /**
   * 构建页面UI
   */
  build() {
    Stack() {
      // 阅读页组件
      ReadPageComponent({
        controller: this.readerComponentController,
        readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
          if (err) {
            hilog.error(0x0000, 'ReaderPage', 
              `readerCallback failed, code: ${err.code}, message: ${err.message}`);
            return;
          }
          this.readerComponentController = data;
          hilog.info(0x0000, 'ReaderPage', 'readerCallback succeeded');
        }
      })
      
      // 加载提示层
      if (this.isLoading) {
        Row() {
          Column() {
            Text('加载中...')
              .fontSize(16)
              .fontColor('#999999')
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#ffffff')
      }
      
      // 菜单栏（可选）
      if (this.showMenu) {
        Column() {
          // 顶部菜单栏
          Row() {
            Text(this.bookTitle)
              .fontSize(18)
              .fontColor('#333333')
              .fontWeight(FontWeight.Bold)
            
            Blank()
            
            Text(this.bookAuthor)
              .fontSize(14)
              .fontColor('#666666')
          }
          .width('100%')
          .height(50)
          .padding({ left: 16, right: 16 })
          .backgroundColor('#ffffff')
          .shadow({ radius: 2, color: '#f0f0f0', offsetY: 2 })
          
          Blank()
          
          // 底部控制栏
          Row() {
            Button('上一页')
              .onClick(() => this.prevPage())
              .width(80)
              .height(40)
            
            Text(this.currentProgress)
              .fontSize(14)
              .fontColor('#666666')
              .margin({ left: 16, right: 16 })
            
            Button('下一页')
              .onClick(() => this.nextPage())
              .width(80)
              .height(40)
          }
          .width('100%')
          .height(60)
          .justifyContent(FlexAlign.Center)
          .backgroundColor('#ffffff')
          .shadow({ radius: 2, color: '#f0f0f0', offsetY: -2 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.SpaceBetween)
      }
    }
    .width('100%')
    .height('100%')
    .onClick(() => {
      // 点击屏幕显示/隐藏菜单栏
      this.toggleMenu();
    })
  }
}
