import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'RdbExample';

let store: relationalStore.RdbStore | undefined = undefined;

export class RdbExample {
  private context: Context;
  
  constructor(context: Context) {
    this.context = context;
  }
  
  async initializeDatabase(): Promise<void> {
    const tokenType = relationalStore.Tokenizer.ICU_TOKENIZER;
    const tokenTypeSupported = relationalStore.isTokenizerSupported(tokenType);
    
    const STORE_CONFIG: relationalStore.StoreConfig = {
      name: 'RdbTest.db',
      securityLevel: relationalStore.SecurityLevel.S3,
      encrypt: false,
      tokenizer: tokenTypeSupported ? tokenType : relationalStore.Tokenizer.NONE_TOKENIZER,
    };
    
    try {
      store = await relationalStore.getRdbStore(this.context, STORE_CONFIG);
      hilog.info(DOMAIN, TAG, 'Succeeded in getting RdbStore.');
      
      await this.createTableWithVersionManagement();
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to get RdbStore. Code:${err.code}, message:${err.message}`);
    }
  }
  
  private async createTableWithVersionManagement(): Promise<void> {
    if (store === undefined) {
      return;
    }
    
    const SQL_CREATE_TABLE = 
      'CREATE TABLE IF NOT EXISTS EMPLOYEE (ID INTEGER PRIMARY KEY AUTOINCREMENT, NAME TEXT NOT NULL, AGE INTEGER, SALARY REAL, CODES BLOB, ADDRESS TEXT)';
    
    // 创建事务对象
    const transaction = await store.createTransaction({});
    let storeVersion = await transaction.execute('PRAGMA user_version');
    
    try {
      // 当数据库创建时，数据库默认版本为0
      if (storeVersion === 0) {
        await transaction.execute(SQL_CREATE_TABLE);
        storeVersion = 1;
        hilog.info(DOMAIN, TAG, 'Database created, version upgraded to 1.');
      }
      
      // 当前数据库存在并且版本为1，数据库需要从1版本升级到2版本
      if (storeVersion === 1) {
        await transaction.execute('ALTER TABLE EMPLOYEE ADD COLUMN IDENTITY UNLIMITED INT');
        storeVersion = 2;
        hilog.info(DOMAIN, TAG, 'Database upgraded to version 2.');
      }
      
      // 当前数据库存在并且版本为2，数据库需要从2版本升级到3版本
      if (storeVersion === 2) {
        await transaction.execute('ALTER TABLE EMPLOYEE DROP COLUMN ADDRESS');
        await transaction.execute('PRAGMA user_version = 3');
        hilog.info(DOMAIN, TAG, 'Database upgraded to version 3.');
      }
      
      // 提交事务
      await transaction.commit();
      hilog.info(DOMAIN, TAG, 'Database version management completed.');
    } catch (error) {
      const err = error as BusinessError;
      // 执行失败回滚事务
      await transaction.rollback();
      hilog.error(DOMAIN, TAG, `Database upgrade failed. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async insertEmployee(name: string, age: number, salary: number): Promise<number> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return -1;
    }
    
    const valueBucket: relationalStore.ValuesBucket = {
      NAME: name,
      AGE: age,
      SALARY: salary,
      CODES: new Uint8Array([1, 2, 3, 4, 5]),
      IDENTITY: BigInt('15822401018187971961171'),
    };
    
    try {
      const rowId = await store.insert('EMPLOYEE', valueBucket);
      hilog.info(DOMAIN, TAG, `Inserted employee: ${name}, rowId:${rowId}`);
      return rowId;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to insert data. Code:${err.code}, message:${err.message}`);
      return -1;
    }
  }
  
  async queryEmployeesByName(name: string): Promise<Array<relationalStore.ValuesBucket>> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return [];
    }
    
    const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
    predicates.equalTo('NAME', name);
    
    try {
      const resultSet = await store.query(predicates, ['ID', 'NAME', 'AGE', 'SALARY']);
      const employees: Array<relationalStore.ValuesBucket> = [];
      
      // resultSet是一个数据集合的游标，默认指向第-1个记录，有效的数据从0开始。
      while (resultSet.goToNextRow()) {
        const employee: relationalStore.ValuesBucket = {
          ID: resultSet.getLong(resultSet.getColumnIndex('ID')),
          NAME: resultSet.getString(resultSet.getColumnIndex('NAME')),
          AGE: resultSet.getLong(resultSet.getColumnIndex('AGE')),
          SALARY: resultSet.getDouble(resultSet.getColumnIndex('SALARY')),
        };
        employees.push(employee);
      }
      
      // 释放数据集的内存
      resultSet.close();
      hilog.info(DOMAIN, TAG, `Found ${employees.length} employees with name ${name}`);
      return employees;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to query data. Code:${err.code}, message:${err.message}`);
      return [];
    }
  }
  
  async updateEmployeeSalary(name: string, newSalary: number): Promise<number> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return -1;
    }
    
    const valueBucket: relationalStore.ValuesBucket = {
      SALARY: newSalary,
    };
    
    const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
    predicates.equalTo('NAME', name);
    
    try {
      const rows = await store.update(valueBucket, predicates);
      hilog.info(DOMAIN, TAG, `Updated ${rows} employees' salary to ${newSalary}`);
      return rows;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to update data. Code:${err.code}, message:${err.message}`);
      return -1;
    }
  }
  
  async deleteEmployeeByName(name: string): Promise<number> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return -1;
    }
    
    const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
    predicates.equalTo('NAME', name);
    
    try {
      const rows = await store.delete(predicates);
      hilog.info(DOMAIN, TAG, `Deleted ${rows} employees with name ${name}`);
      return rows;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to delete data. Code:${err.code}, message:${err.message}`);
      return -1;
    }
  }
  
  // 在同路径下备份数据库
  async backupDatabase(): Promise<void> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return;
    }
    
    try {
      await store.backup('Backup.db');
      hilog.info(DOMAIN, TAG, 'Database backed up successfully.');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to backup database. Code:${err.code}, message:${err.message}`);
    }
  }
  
  // 备份数据库中恢复数据
  async restoreDatabase(): Promise<void> {
    if (store === undefined) {
      hilog.error(DOMAIN, TAG, 'Database not initialized.');
      return;
    }
    
    try {
      await store.restore('Backup.db');
      hilog.info(DOMAIN, TAG, 'Database restored successfully.');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to restore database. Code:${err.code}, message:${err.message}`);
    }
  }
  
  // 删除数据库
  async closeDatabase(): Promise<void> {
    try {
      await relationalStore.deleteRdbStore(this.context, 'RdbTest.db');
      hilog.info(DOMAIN, TAG, 'Database deleted successfully.');
      store = undefined;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to delete database. Code:${err.code}, message:${err.message}`);
    }
  }
}