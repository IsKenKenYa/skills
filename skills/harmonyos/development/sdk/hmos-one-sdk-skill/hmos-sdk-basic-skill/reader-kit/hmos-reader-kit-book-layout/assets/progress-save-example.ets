/**
 * 阅读进度保存和恢复示例
 * 展示如何保存用户的阅读进度，并在下次打开时恢复
 * 
 * 功能：
 * - 保存阅读进度到Preferences
 * - 从Preferences读取阅读进度
 * - 使用保存的进度打开书籍
 */

import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

export class ProgressSaveHelper {
  private context: common.UIAbilityContext;
  private preferencesStore: preferences.Preferences | null = null;
  private readonly STORE_NAME = 'reading_progress';
  
  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.initPreferences();
  }
  
  /**
   * 初始化Preferences存储
   */
  private async initPreferences(): void {
    try {
      let options: preferences.Options = { name: this.STORE_NAME };
      this.preferencesStore = await preferences.getPreferences(this.context, options);
      hilog.info(0x0000, 'ProgressSave', 'initPreferences succeeded');
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSave', 
        `initPreferences failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  /**
   * 保存阅读进度
   * @param bookId 书籍唯一标识（可以是文件名或书籍ID）
   * @param resourceIndex 章节索引
   * @param domPos 章节内位置
   * @param pageOffset 页面偏移（可选）
   */
  async saveProgress(bookId: string, resourceIndex: number, domPos: string, 
    pageOffset?: number): Promise<void> {
    if (!this.preferencesStore) {
      hilog.error(0x0000, 'ProgressSave', 'preferencesStore not initialized');
      return;
    }
    
    try {
      // 构建进度数据对象
      let progressData = {
        bookId: bookId,
        resourceIndex: resourceIndex,
        domPos: domPos,
        pageOffset: pageOffset || 0,
        timestamp: Date.now()
      };
      
      // 保存到Preferences（使用书籍ID作为key）
      let key = `progress_${bookId}`;
      await this.preferencesStore.put(key, JSON.stringify(progressData));
      
      // 刷新存储
      await this.preferencesStore.flush();
      
      hilog.info(0x0000, 'ProgressSave', 
        `saveProgress succeeded: bookId=${bookId}, resourceIndex=${resourceIndex}, domPos=${domPos}`);
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSave', 
        `saveProgress failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  /**
   * 读取阅读进度
   * @param bookId 书籍唯一标识
   * @returns 进度数据对象，如果没有保存的进度则返回null
   */
  async loadProgress(bookId: string): Promise<{
    resourceIndex: number;
    domPos: string;
    pageOffset: number;
    timestamp: number;
  } | null> {
    if (!this.preferencesStore) {
      hilog.error(0x0000, 'ProgressSave', 'preferencesStore not initialized');
      return null;
    }
    
    try {
      // 从Preferences读取进度数据
      let key = `progress_${bookId}`;
      let progressStr = await this.preferencesStore.get(key, '') as string;
      
      if (!progressStr) {
        hilog.info(0x0000, 'ProgressSave', `no saved progress for bookId: ${bookId}`);
        return null;
      }
      
      // 解析进度数据
      let progressData = JSON.parse(progressStr);
      
      hilog.info(0x0000, 'ProgressSave', 
        `loadProgress succeeded: bookId=${bookId}, resourceIndex=${progressData.resourceIndex}`);
      
      return progressData;
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSave', 
        `loadProgress failed, code: ${error.code}, message: ${error.message}`);
      return null;
    }
  }
  
  /**
   * 删除阅读进度
   * @param bookId 书籍唯一标识
   */
  async deleteProgress(bookId: string): Promise<void> {
    if (!this.preferencesStore) {
      hilog.error(0x0000, 'ProgressSave', 'preferencesStore not initialized');
      return;
    }
    
    try {
      let key = `progress_${bookId}`;
      await this.preferencesStore.delete(key);
      await this.preferencesStore.flush();
      
      hilog.info(0x0000, 'ProgressSave', `deleteProgress succeeded: bookId=${bookId}`);
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSave', 
        `deleteProgress failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  /**
   * 获取所有书籍的进度列表
   * @returns 所有书籍进度数据列表
   */
  async getAllProgress(): Promise<Array<{
    bookId: string;
    resourceIndex: number;
    domPos: string;
    pageOffset: number;
    timestamp: number;
  }>> {
    if (!this.preferencesStore) {
      hilog.error(0x0000, 'ProgressSave', 'preferencesStore not initialized');
      return [];
    }
    
    try {
      // Preferences没有直接获取所有key的方法，需要手动管理
      // 这里简化处理，实际应用中需要维护一个书籍ID列表
      
      hilog.info(0x0000, 'ProgressSave', 'getAllProgress: need to implement');
      return [];
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSave', 
        `getAllProgress failed, code: ${error.code}, message: ${error.message}`);
      return [];
    }
  }
}

/**
 * 使用示例
 * 结合Reader Kit实现完整的进度保存和恢复流程
 */
import { bookParser, ReadPageComponent, readerCore } from '@kit.ReaderKit';

@Entry
@Component
struct ProgressSaveExample {
  private readerComponentController: readerCore.ReaderComponentController = 
    new readerCore.ReaderComponentController();
  private progressHelper: ProgressSaveHelper | null = null;
  
  // 当前书籍ID（使用文件名作为ID）
  private bookId: string = 'sample.epub';
  
  @State isLoading: boolean = true;
  
  aboutToAppear(): void {
    let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.progressHelper = new ProgressSaveHelper(context);
    
    // 注册监听器
    this.registerListener();
    
    // 打开书籍（自动恢复进度）
    this.openBookWithProgress();
  }
  
  /**
   * 注册监听器，自动保存进度
   */
  private registerListener(): void {
    this.readerComponentController.on('pageShow', async (data: readerCore.PageDataInfo): void => {
      if (data.state === readerCore.PageState.PAGE_ON_SHOW) {
        this.isLoading = false;
        
        // 自动保存阅读进度（保存数据：data.resourceIndex章节索引和data.startDomPos章节内位置）
        if (this.progressHelper) {
          await this.progressHelper.saveProgress(
            this.bookId,
            data.resourceIndex,
            data.startDomPos,
            data.pageOffset
          );
        }
      }
    });
  }
  
  /**
   * 打开书籍并恢复进度
   */
  private async openBookWithProgress(): void {
    try {
      let context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      let filePath = `${context.filesDir}/${this.bookId}`;
      
      // 初始化阅读器
      await this.readerComponentController.init(context);
      
      // 解析书籍
      let bookParserHandler = await bookParser.getDefaultHandler(filePath);
      this.readerComponentController.registerBookParser(bookParserHandler);
      
      // 设置排版属性
      let readerSetting: readerCore.ReaderSetting = {
        fontName: '系统字体',
        fontPath: '',
        fontSize: 18,
        fontColor: '#000000',
        fontWeight: 400,
        lineHeight: 1.9,
        nightMode: false,
        themeColor: '#ffffff',
        themeBgImg: '',
        flipMode: '0',
        scaledDensity: 1,
        viewPortWidth: 1260,
        viewPortHeight: 2720,
      };
      this.readerComponentController.setPageConfig(readerSetting);
      
      // 查询保存的进度
      let savedProgress = null;
      if (this.progressHelper) {
        savedProgress = await this.progressHelper.loadProgress(this.bookId);
      }
      
      // 使用保存的进度或从头开始（下次打开书籍时使用保存的数据调用startPlay接口恢复进度）
      let spineIndex = savedProgress ? savedProgress.resourceIndex : 0;
      let domPos = savedProgress ? savedProgress.domPos : '';
      
      hilog.info(0x0000, 'ProgressSaveExample', 
        `openBook: spineIndex=${spineIndex}, domPos=${domPos}, hasProgress=${savedProgress !== null}`);
      
      // 打开书籍
      await this.readerComponentController.startPlay(spineIndex, domPos);
      
    } catch (err) {
      let error = err as BusinessError;
      hilog.error(0x0000, 'ProgressSaveExample', 
        `openBookWithProgress failed, code: ${error.code}, message: ${error.message}`);
    }
  }
  
  aboutToDisappear(): void {
    this.readerComponentController.off('pageShow');
    this.readerComponentController.releaseBook();
  }
  
  build() {
    Stack() {
      ReadPageComponent({
        controller: this.readerComponentController,
        readerCallback: (err: BusinessError, data: readerCore.ReaderComponentController) => {
          if (!err) {
            this.readerComponentController = data;
          }
        }
      })
      
      if (this.isLoading) {
        Row() {
          Text('加载中...')
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .backgroundColor('#ffffff')
      }
    }
    .width('100%')
    .height('100%')
  }
}
