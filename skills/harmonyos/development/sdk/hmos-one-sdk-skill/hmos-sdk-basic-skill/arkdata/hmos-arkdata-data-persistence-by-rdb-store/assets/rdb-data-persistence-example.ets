/**
 * 关系型数据库(RDB)数据持久化完整示例
 * 功能:演示数据库创建、增删改查、事务管理、全文检索、备份恢复等完整流程
 * 适用:HarmonyOS API version 9及以上
 */

import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { common } from '@kit.AbilityKit';

const DOMAIN = 0x0000;
const TAG = 'RdbDataPersistence';

/**
 * 数据库管理类
 * 提供完整的数据库操作功能
 */
export class RdbDataManager {
  private store: relationalStore.RdbStore | undefined = undefined;
  private context: common.Context;
  private dbName: string = 'RdbTest.db';
  private tokenTypeSupported: boolean = false;

  constructor(context: common.Context) {
    this.context = context;
  }

  /**
   * 步骤1: 创建数据库和表
   * 包含分词器检查、版本管理、建表等操作
   */
  async createDatabase(): Promise<void> {
    try {
      // 检查分词器支持
      let tokenType = relationalStore.Tokenizer.ICU_TOKENIZER;
      this.tokenTypeSupported = relationalStore.isTokenizerSupported(tokenType);
      if (!this.tokenTypeSupported) {
        tokenType = relationalStore.Tokenizer.NONE_TOKENIZER;
        hilog.warn(DOMAIN, TAG, 'ICU_TOKENIZER not supported, using NONE_TOKENIZER');
      }

      // 数据库配置
      const STORE_CONFIG: relationalStore.StoreConfig = {
        name: this.dbName,
        securityLevel: relationalStore.SecurityLevel.S3,
        encrypt: false,
        isReadOnly: false,
        tokenizer: tokenType
      };

      // 获取RdbStore实例
      this.store = await relationalStore.getRdbStore(this.context, STORE_CONFIG);
      hilog.info(DOMAIN, TAG, 'Succeeded in getting RdbStore');

      // 建表SQL
      const SQL_CREATE_TABLE = 
        'CREATE TABLE IF NOT EXISTS EMPLOYEE (' +
        'ID INTEGER PRIMARY KEY AUTOINCREMENT, ' +
        'NAME TEXT NOT NULL, ' +
        'AGE INTEGER, ' +
        'SALARY REAL, ' +
        'CODES BLOB, ' +
        'IDENTITY UNLIMITED INT)';

      // 使用事务管理版本升级
      if (this.store) {
        const transaction = await this.store.createTransaction({});
        try {
          const version = await transaction.execute('PRAGMA user_version');
          
          if (version === 0) {
            await transaction.execute(SQL_CREATE_TABLE);
            await transaction.execute('PRAGMA user_version = 1');
            hilog.info(DOMAIN, TAG, 'Database created, version set to 1');
          }

          // 提交事务
          await transaction.commit();
          hilog.info(DOMAIN, TAG, 'Database initialization complete');
        } catch (error) {
          // 执行失败回滚事务
          await transaction.rollback();
          const err = error as BusinessError;
          hilog.error(DOMAIN, TAG, `Transaction failed: ${err.code}, ${err.message}`);
          throw error;
        }
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create database: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤2: 插入数据
   */
  async insertData(
    name: string,
    age: number,
    salary: number,
    codes: Uint8Array,
    identity: bigint
  ): Promise<number> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return -1;
    }

    try {
      const valueBucket: relationalStore.ValuesBucket = {
        NAME: name,
        AGE: age,
        SALARY: salary,
        CODES: codes,
        IDENTITY: identity
      };

      const rowId = await this.store.insert('EMPLOYEE', valueBucket);
      hilog.info(DOMAIN, TAG, `Data inserted successfully, rowId: ${rowId}`);
      return rowId;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Insert failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤3: 查询数据
   */
  async queryData(name: string): Promise<Array<Record<string, relationalStore.ValueType>>> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return [];
    }

    try {
      const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
      predicates.equalTo('NAME', name);

      const resultSet = await this.store.query(predicates, 
        ['ID', 'NAME', 'AGE', 'SALARY', 'CODES', 'IDENTITY']);

      const results: Array<Record<string, relationalStore.ValueType>> = [];

      // resultSet是一个数据集合的游标，默认指向第-1个记录，有效的数据从0开始。
      while (resultSet.goToNextRow()) {
        const row: Record<string, relationalStore.ValueType> = {
          ID: resultSet.getLong(resultSet.getColumnIndex('ID')),
          NAME: resultSet.getString(resultSet.getColumnIndex('NAME')),
          AGE: resultSet.getLong(resultSet.getColumnIndex('AGE')),
          SALARY: resultSet.getDouble(resultSet.getColumnIndex('SALARY')),
          CODES: resultSet.getValue(resultSet.getColumnIndex('CODES')),
          IDENTITY: resultSet.getValue(resultSet.getColumnIndex('IDENTITY'))
        };
        results.push(row);
      }

      // 查询完成后必须关闭结果集，防止内存泄漏
      resultSet.close();
      hilog.info(DOMAIN, TAG, `Query completed, found ${results.length} rows`);
      return results;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Query failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤4: 更新数据
   */
  async updateData(
    oldName: string,
    newName: string,
    newAge: number,
    newSalary: number
  ): Promise<number> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return -1;
    }

    try {
      const valueBucket: relationalStore.ValuesBucket = {
        NAME: newName,
        AGE: newAge,
        SALARY: newSalary
      };

      const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
      predicates.equalTo('NAME', oldName);

      const rows = await this.store.update(valueBucket, predicates);
      hilog.info(DOMAIN, TAG, `Update completed, ${rows} rows affected`);
      return rows;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Update failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤5: 删除数据
   */
  async deleteData(name: string): Promise<number> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return -1;
    }

    try {
      const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
      predicates.equalTo('NAME', name);

      const rows = await this.store.delete(predicates);
      hilog.info(DOMAIN, TAG, `Delete completed, ${rows} rows deleted`);
      return rows;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Delete failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤6: 使用事务批量操作
   */
  async transactionBatchOperations(): Promise<void> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return;
    }

    try {
      const transaction = await this.store.createTransaction();
      try {
        // 批量插入
        await transaction.insert('EMPLOYEE', 
          { NAME: 'Lisa', AGE: 18, SALARY: 100.5 },
          relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
        );

        await transaction.insert('EMPLOYEE',
          { NAME: 'Rose', AGE: 22, SALARY: 200.5 },
          relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
        );

        // 批量更新
        const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
        predicates.equalTo('NAME', 'Lisa');
        await transaction.update({ AGE: 19 }, predicates);

        // 批量删除
        await transaction.execute('DELETE FROM EMPLOYEE WHERE AGE < 20');

        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, 'Transaction batch operations completed');
      } catch (error) {
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, 'Transaction rolled back');
        throw error;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Transaction failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤7: 全文检索(FTS)
   */
  async createFTSTableAndSearch(keyword: string): Promise<Array<string>> {
    if (!this.store || !this.tokenTypeSupported) {
      hilog.error(DOMAIN, TAG, 'FTS not supported or store not initialized');
      return [];
    }

    try {
      // 创建全文检索虚拟表
      const SQL_CREATE_FTS_TABLE = 
        'CREATE VIRTUAL TABLE IF NOT EXISTS docs USING fts4(title, content, tokenize=icu zh_CN)';
      await this.store.execute(SQL_CREATE_FTS_TABLE);

      // 插入测试数据
      await this.store.execute('INSERT INTO docs VALUES(?, ?)', ['标题测试', '这是一段测试内容']);
      await this.store.execute('INSERT INTO docs VALUES(?, ?)', ['另一个标题', '包含关键词的文本']);

      // 执行全文检索
      const resultSet = await this.store.querySql(
        'SELECT title FROM docs WHERE docs MATCH ?',
        [keyword]
      );

      const results: Array<string> = [];
      while (resultSet.goToNextRow()) {
        const title = resultSet.getString(resultSet.getColumnIndex('title'));
        results.push(title);
      }

      resultSet.close();
      hilog.info(DOMAIN, TAG, `FTS search completed, found ${results.length} results`);
      return results;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `FTS operation failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤8: 数据库备份
   */
  async backupDatabase(backupName: string): Promise<void> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return;
    }

    try {
      await this.store.backup(backupName);
      hilog.info(DOMAIN, TAG, `Database backed up to ${backupName}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Backup failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤9: 数据库恢复
   */
  async restoreDatabase(backupName: string): Promise<void> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return;
    }

    try {
      await this.store.restore(backupName);
      hilog.info(DOMAIN, TAG, `Database restored from ${backupName}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Restore failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 步骤10: 删除数据库
   */
  async deleteDatabase(): Promise<void> {
    try {
      await relationalStore.deleteRdbStore(this.context, this.dbName);
      this.store = undefined;
      hilog.info(DOMAIN, TAG, 'Database deleted successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Delete database failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }

  /**
   * 执行自定义SQL查询
   */
  async executeSqlQuery(sql: string, args?: Array<relationalStore.ValueType>): Promise<void> {
    if (!this.store) {
      hilog.error(DOMAIN, TAG, 'RdbStore not initialized');
      return;
    }

    try {
      await this.store.execute(sql, args);
      hilog.info(DOMAIN, TAG, 'SQL executed successfully');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `SQL execution failed: ${err.code}, ${err.message}`);
      throw error;
    }
  }
}

/**
 * 使用示例
 */
export async function exampleUsage(context: common.Context): Promise<void> {
  const manager = new RdbDataManager(context);

  try {
    // 1. 创建数据库
    await manager.createDatabase();

    // 2. 插入数据
    const rowId = await manager.insertData(
      'Lisa',
      18,
      100.5,
      new Uint8Array([1, 2, 3, 4, 5]),
      BigInt('15822401018187971961171')
    );

    // 3. 查询数据
    const results = await manager.queryData('Lisa');
    hilog.info(DOMAIN, TAG, `Query results: ${JSON.stringify(results)}`);

    // 4. 更新数据
    await manager.updateData('Lisa', 'Rose', 22, 200.5);

    // 5. 删除数据
    await manager.deleteData('Rose');

    // 6. 事务批量操作
    await manager.transactionBatchOperations();

    // 7. 全文检索(如果支持)
    if (manager.tokenTypeSupported) {
      const ftsResults = await manager.createFTSTableAndSearch('测试');
      hilog.info(DOMAIN, TAG, `FTS results: ${ftsResults.join(', ')}`);
    }

    // 8. 备份数据库
    await manager.backupDatabase('Backup.db');

    // 9. 恢复数据库
    await manager.restoreDatabase('Backup.db');

    // 10. 删除数据库(清理)
    await manager.deleteDatabase();

  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, `Example usage failed: ${err.code}, ${err.message}`);
  }
}