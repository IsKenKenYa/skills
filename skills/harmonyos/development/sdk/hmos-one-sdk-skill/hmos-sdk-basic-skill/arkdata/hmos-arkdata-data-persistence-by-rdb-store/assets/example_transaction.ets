import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'TransactionExample';

export class TransactionExample {
  private store: relationalStore.RdbStore;
  
  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }
  
  async executeBatchInsertWithTransaction(employees: Array<{name: string, age: number, salary: number}>): Promise<number> {
    let successCount = 0;
    
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction();
      
      try {
        for (const employee of employees) {
          const valueBucket: relationalStore.ValuesBucket = {
            NAME: employee.name,
            AGE: employee.age,
            SALARY: employee.salary,
            CODES: new Uint8Array([1, 2, 3, 4, 5]),
          };
          
          const rowId = await transaction.insert(
            'EMPLOYEE',
            valueBucket,
            relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
          );
          
          hilog.info(DOMAIN, TAG, `Inserted employee ${employee.name}, rowId: ${rowId}`);
          successCount++;
        }
        
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, `Transaction committed. Total inserted: ${successCount}`);
        return successCount;
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `Transaction failed, rolled back. Code:${err.code}, message:${err.message}`);
        return 0;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create transaction. Code:${err.code}, message:${err.message}`);
      return 0;
    }
  }
  
  async executeBatchUpdateWithTransaction(updates: Array<{name: string, newSalary: number}>): Promise<number> {
    let successCount = 0;
    
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction();
      
      try {
        for (const update of updates) {
          const valueBucket: relationalStore.ValuesBucket = {
            SALARY: update.newSalary,
          };
          
          const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
          predicates.equalTo('NAME', update.name);
          
          const rows = await transaction.update(
            valueBucket,
            predicates,
            relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
          );
          
          hilog.info(DOMAIN, TAG, `Updated employee ${update.name}, rows: ${rows}`);
          if (rows > 0) {
            successCount++;
          }
        }
        
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, `Transaction committed. Total updated: ${successCount}`);
        return successCount;
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `Transaction failed, rolled back. Code:${err.code}, message:${err.message}`);
        return 0;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create transaction. Code:${err.code}, message:${err.message}`);
      return 0;
    }
  }
  
  async executeComplexTransaction(): Promise<void> {
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction();
      
      try {
        const insertRowId = await transaction.insert(
          'EMPLOYEE',
          {
            NAME: 'Alice',
            AGE: 25,
            SALARY: 150.5,
            CODES: new Uint8Array([1, 2, 3]),
          }
        );
        hilog.info(DOMAIN, TAG, `Step 1: Inserted Alice, rowId=${insertRowId}`);
        
        await transaction.execute(
          'UPDATE EMPLOYEE SET AGE = AGE + 1 WHERE NAME = ?',
          ['Alice']
        );
        hilog.info(DOMAIN, TAG, 'Step 2: Updated Alice\'s age');
        
        await transaction.execute(
          'DELETE FROM EMPLOYEE WHERE AGE < ?',
          [20]
        );
        hilog.info(DOMAIN, TAG, 'Step 3: Deleted employees with age < 20');
        
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, 'Complex transaction committed successfully');
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `Complex transaction failed, rolled back. Code:${err.code}, message:${err.message}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create transaction. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async executeDeferredTransaction(): Promise<void> {
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction({
        type: relationalStore.TransactionType.DEFERRED,
      });
      
      hilog.info(DOMAIN, TAG, 'Created DEFERRED transaction');
      
      try {
        await transaction.execute('SELECT * FROM EMPLOYEE');
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, 'DEFERRED transaction committed');
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `DEFERRED transaction failed. Code:${err.code}, message:${err.message}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create DEFERRED transaction. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async executeImmediateTransaction(): Promise<void> {
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction({
        type: relationalStore.TransactionType.IMMEDIATE,
      });
      
      hilog.info(DOMAIN, TAG, 'Created IMMEDIATE transaction');
      
      try {
        await transaction.insert('EMPLOYEE', {
          NAME: 'Bob',
          AGE: 30,
          SALARY: 200.0,
        });
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, 'IMMEDIATE transaction committed');
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `IMMEDIATE transaction failed. Code:${err.code}, message:${err.message}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create IMMEDIATE transaction. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async executeExclusiveTransaction(): Promise<void> {
    try {
      // 创建事务对象
      const transaction = await this.store.createTransaction({
        type: relationalStore.TransactionType.EXCLUSIVE,
      });
      
      hilog.info(DOMAIN, TAG, 'Created EXCLUSIVE transaction');
      
      try {
        await transaction.execute('DROP TABLE IF EXISTS TEMP_TABLE');
        await transaction.execute('CREATE TABLE TEMP_TABLE (ID INTEGER, DATA TEXT)');
        // 提交事务
        await transaction.commit();
        hilog.info(DOMAIN, TAG, 'EXCLUSIVE transaction committed');
      } catch (error) {
        const err = error as BusinessError;
        // 执行失败回滚事务
        await transaction.rollback();
        hilog.error(DOMAIN, TAG, `EXCLUSIVE transaction failed. Code:${err.code}, message:${err.message}`);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to create EXCLUSIVE transaction. Code:${err.code}, message:${err.message}`);
    }
  }
}