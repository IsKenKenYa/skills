import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'FTSExample';

export class FullTextSearchExample {
  private store: relationalStore.RdbStore;
  
  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }
  
  async createFTSTable(): Promise<void> {
    // 创建全文检索表
    const SQL_CREATE_FTS_TABLE = 
      'CREATE VIRTUAL TABLE IF NOT EXISTS article_fts USING fts4(title, content, tokenize=icu zh_CN)';
    
    try {
      await this.store.execute(SQL_CREATE_FTS_TABLE);
      hilog.info(DOMAIN, TAG, 'FTS table created successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create FTS table. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async insertArticle(title: string, content: string): Promise<number> {
    const valueBucket: relationalStore.ValuesBucket = {
      title: title,
      content: content,
    };
    
    try {
      const rowId = await this.store.insert('article_fts', valueBucket);
      hilog.info(DOMAIN, TAG, `Article inserted: ${title}, rowId:${rowId}`);
      return rowId;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to insert article. Code:${err.code}, message:${err.message}`);
      return -1;
    }
  }
  
  async searchByKeyword(keyword: string): Promise<Array<{title: string, content: string}>> {
    const articles: Array<{title: string, content: string}> = [];
    
    try {
      const resultSet = await this.store.querySql(
        'SELECT title, content FROM article_fts WHERE article_fts MATCH ?',
        [keyword]
      );
      
      hilog.info(DOMAIN, TAG, `Searching for keyword: ${keyword}`);
      
      while (resultSet.goToNextRow()) {
        const title = resultSet.getString(resultSet.getColumnIndex('title'));
        const content = resultSet.getString(resultSet.getColumnIndex('content'));
        articles.push({ title, content });
        hilog.info(DOMAIN, TAG, `Found article: ${title}`);
      }
      
      // 释放数据集的内存
      resultSet.close();
      hilog.info(DOMAIN, TAG, `Total found: ${articles.length} articles`);
      return articles;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to search articles. Code:${err.code}, message:${err.message}`);
      return [];
    }
  }
  
  async searchByMultipleKeywords(keywords: string): Promise<Array<{title: string, content: string}>> {
    const articles: Array<{title: string, content: string}> = [];
    
    try {
      const resultSet = await this.store.querySql(
        'SELECT title, content FROM article_fts WHERE article_fts MATCH ?',
        [keywords]
      );
      
      hilog.info(DOMAIN, TAG, `Searching for multiple keywords: ${keywords}`);
      
      while (resultSet.goToNextRow()) {
        const title = resultSet.getString(resultSet.getColumnIndex('title'));
        const content = resultSet.getString(resultSet.getColumnIndex('content'));
        articles.push({ title, content });
      }
      
      // 释放数据集的内存
      resultSet.close();
      hilog.info(DOMAIN, TAG, `Total found: ${articles.length} articles`);
      return articles;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to search articles. Code:${err.code}, message:${err.message}`);
      return [];
    }
  }
  
  async searchWithTitleAndContent(titleKeyword: string, contentKeyword: string): Promise<Array<{title: string, content: string}>> {
    const articles: Array<{title: string, content: string}> = [];
    
    try {
      const resultSet = await this.store.querySql(
        'SELECT title, content FROM article_fts WHERE title MATCH ? AND content MATCH ?',
        [titleKeyword, contentKeyword]
      );
      
      hilog.info(DOMAIN, TAG, `Searching with title: ${titleKeyword}, content: ${contentKeyword}`);
      
      while (resultSet.goToNextRow()) {
        const title = resultSet.getString(resultSet.getColumnIndex('title'));
        const content = resultSet.getString(resultSet.getColumnIndex('content'));
        articles.push({ title, content });
      }
      
      // 释放数据集的内存
      resultSet.close();
      hilog.info(DOMAIN, TAG, `Total found: ${articles.length} articles`);
      return articles;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to search articles. Code:${err.code}, message:${err.message}`);
      return [];
    }
  }
  
  async deleteArticleByTitle(title: string): Promise<number> {
    try {
      const resultSet = await this.store.querySql(
        'SELECT title, content FROM article_fts WHERE title MATCH ?',
        [title]
      );
      
      const articlesToDelete: Array<string> = [];
      while (resultSet.goToNextRow()) {
        const titleToDelete = resultSet.getString(resultSet.getColumnIndex('title'));
        articlesToDelete.push(titleToDelete);
      }
      // 释放数据集的内存
      resultSet.close();
      
      let deletedCount = 0;
      for (const titleToDelete of articlesToDelete) {
        await this.store.execute(
          'DELETE FROM article_fts WHERE title = ?',
          [titleToDelete]
        );
        deletedCount++;
        hilog.info(DOMAIN, TAG, `Deleted article: ${titleToDelete}`);
      }
      
      return deletedCount;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to delete article. Code:${err.code}, message:${err.message}`);
      return 0;
    }
  }
  
  async updateArticleContent(title: string, newContent: string): Promise<void> {
    try {
      await this.store.execute(
        'UPDATE article_fts SET content = ? WHERE title = ?',
        [newContent, title]
      );
      hilog.info(DOMAIN, TAG, `Updated article content: ${title}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to update article. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async rebuildFTSIndex(): Promise<void> {
    try {
      await this.store.execute('INSERT INTO article_fts(article_fts) VALUES("optimize")');
      hilog.info(DOMAIN, TAG, 'FTS index optimized');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to optimize FTS index. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async dropFTSTable(): Promise<void> {
    try {
      await this.store.execute('DROP TABLE IF EXISTS article_fts');
      hilog.info(DOMAIN, TAG, 'FTS table dropped');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to drop FTS table. Code:${err.code}, message:${err.message}`);
    }
  }
}