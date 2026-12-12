import { relationalStore } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0000;
const TAG = 'BackupExample';

export class BackupRestoreExample {
  private store: relationalStore.RdbStore;
  
  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }
  
  // 在同路径下备份数据库
  async backupDatabase(backupName: string): Promise<void> {
    try {
      await this.store.backup(backupName);
      hilog.info(DOMAIN, TAG, `Database backed up to ${backupName}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to backup database. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async backupDatabaseToCustomPath(backupName: string, customPath: string): Promise<void> {
    try {
      const backupFilePath = customPath + '/' + backupName;
      await this.store.backup(backupFilePath);
      hilog.info(DOMAIN, TAG, `Database backed up to custom path: ${backupFilePath}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to backup database to custom path. Code:${err.code}, message:${err.message}`);
    }
  }
  
  // 备份数据库中恢复数据
  async restoreDatabase(backupName: string): Promise<void> {
    try {
      await this.store.restore(backupName);
      hilog.info(DOMAIN, TAG, `Database restored from ${backupName}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to restore database. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async restoreDatabaseFromCustomPath(backupName: string, customPath: string): Promise<void> {
    try {
      const backupFilePath = customPath + '/' + backupName;
      await this.store.restore(backupFilePath);
      hilog.info(DOMAIN, TAG, `Database restored from custom path: ${backupFilePath}`);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to restore database from custom path. Code:${err.code}, message:${err.message}`);
    }
  }
  
  async backupBeforeUpgrade(): Promise<void> {
    const backupName = 'PreUpgrade_Backup_' + Date.now() + '.db';
    await this.backupDatabase(backupName);
    hilog.info(DOMAIN, TAG, `Backup created before database upgrade: ${backupName}`);
  }
  
  async restoreAfterFailure(backupName: string): Promise<boolean> {
    try {
      await this.restoreDatabase(backupName);
      hilog.info(DOMAIN, TAG, 'Database restored after failure');
      return true;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to restore after failure. Code:${err.code}, message:${err.message}`);
      return false;
    }
  }
  
  async verifyBackup(backupName: string): Promise<boolean> {
    try {
      const currentData = await this.getAllEmployeeData();
      await this.backupDatabase('temp_verify.db');
      
      await this.restoreDatabase(backupName);
      const backupData = await this.getAllEmployeeData();
      
      await this.restoreDatabase('temp_verify.db');
      
      if (JSON.stringify(currentData) === JSON.stringify(backupData)) {
        hilog.info(DOMAIN, TAG, `Backup ${backupName} is valid`);
        return true;
      } else {
        hilog.warn(DOMAIN, TAG, `Backup ${backupName} data mismatch`);
        return false;
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to verify backup. Code:${err.code}, message:${err.message}`);
      return false;
    }
  }
  
  private async getAllEmployeeData(): Promise<Array<relationalStore.ValuesBucket>> {
    const employees: Array<relationalStore.ValuesBucket> = [];
    
    try {
      const predicates = new relationalStore.RdbPredicates('EMPLOYEE');
      const resultSet = await this.store.query(predicates);
      
      while (resultSet.goToNextRow()) {
        const employee: relationalStore.ValuesBucket = {
          ID: resultSet.getLong(resultSet.getColumnIndex('ID')),
          NAME: resultSet.getString(resultSet.getColumnIndex('NAME')),
          AGE: resultSet.getLong(resultSet.getColumnIndex('AGE')),
          SALARY: resultSet.getDouble(resultSet.getColumnIndex('SALARY')),
        };
        employees.push(employee);
      }
      
      resultSet.close();
      return employees;
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, `Failed to get employee data. Code:${err.code}, message:${err.message}`);
      return [];
    }
  }
  
  async createMultipleBackups(): Promise<void> {
    const timestamp = Date.now();
    await this.backupDatabase(`Backup_${timestamp}_1.db`);
    await this.backupDatabase(`Backup_${timestamp}_2.db`);
    await this.backupDatabase(`Backup_${timestamp}_3.db`);
    hilog.info(DOMAIN, TAG, 'Multiple backups created');
  }
  
  async restoreLatestBackup(backupNames: Array<string>): Promise<boolean> {
    for (const backupName of backupNames) {
      try {
        await this.restoreDatabase(backupName);
        hilog.info(DOMAIN, TAG, `Restored from latest backup: ${backupName}`);
        return true;
      } catch (error) {
        const err = error as BusinessError;
        hilog.warn(DOMAIN, TAG, `Failed to restore ${backupName}. Code:${err.code}, message:${err.message}`);
        continue;
      }
    }
    
    hilog.error(DOMAIN, TAG, 'All backup restoration attempts failed');
    return false;
  }
}