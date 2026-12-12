import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { osAccount, BusinessError } from '@kit.BasicServicesKit';
import { bundleManager } from '@kit.AbilityKit';

class UnrestrictedAppListManager {
  private guard: fileGuard.FileGuard;
  private accountManager: osAccount.AccountManager;

  constructor() {
    this.guard = new fileGuard.FileGuard();
    this.accountManager = osAccount.getAccountManager();
  }

  async getCurrentUserId(): Promise<number> {
    try {
      let userId: number = await this.accountManager.getOsAccountLocalId();
      console.info(`Succeeded in getting current user ID: ${userId}`);
      return userId;
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to get user ID. Code: ${error.code}, message: ${error.message}`);
      throw error;
    }
  }

  async getCurrentAppId(): Promise<string> {
    try {
      let bundleFlags = bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION |
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_SIGNATURE_INFO;
      let bundleInfo: bundleManager.BundleInfo = await bundleManager.getBundleInfoForSelf(bundleFlags);
      let appId: string = bundleInfo.signatureInfo.appId;
      console.info(`Succeeded in getting current app ID: ${appId}`);
      return appId;
    } catch (err) {
      let error = err as BusinessError;
      console.error(`Failed to get app ID. Code: ${error.code}, message: ${error.message}`);
      throw error;
    }
  }

  async addAppToUnrestrictedList(appIds: string[], userId?: number): Promise<void> {
    try {
      let targetUserId: number = userId || await this.getCurrentUserId();
      
      if (!appIds || appIds.length === 0) {
        throw new Error('appIds parameter cannot be empty');
      }

      // 添加放通应用（维护不受管控策略限制的应用清单），仅豁免网络/USB/蓝牙/星闪/Samba策略，打印管控仍生效
      await this.guard.addUnrestrictedApplicationList(appIds, targetUserId);
      console.info(`Succeeded in adding applications to unrestricted list. Count: ${appIds.length}`);
    } catch (err) {
      let error = err as BusinessError;
      this.handleAddError(error);
      throw error;
    }
  }

  async getUnrestrictedAppList(userId?: number): Promise<string[]> {
    try {
      let targetUserId: number = userId || await this.getCurrentUserId();
      
      // 查询放通应用列表
      let appIds: string[] = await this.guard.getUnrestrictedApplicationList(targetUserId);
      console.info(`Succeeded in getting unrestricted application list. Count: ${appIds.length}`);
      console.info(`Application IDs: ${appIds.join(', ')}`);
      return appIds;
    } catch (err) {
      let error = err as BusinessError;
      this.handleGetError(error);
      throw error;
    }
  }

  async removeAppFromUnrestrictedList(appIds: string[], userId?: number): Promise<void> {
    try {
      let targetUserId: number = userId || await this.getCurrentUserId();
      
      if (!appIds || appIds.length === 0) {
        throw new Error('appIds parameter cannot be empty');
      }

      // 删除放通应用
      await this.guard.removeUnrestrictedApplicationList(appIds, targetUserId);
      console.info(`Succeeded in removing applications from unrestricted list. Count: ${appIds.length}`);
    } catch (err) {
      let error = err as BusinessError;
      this.handleRemoveError(error);
      throw error;
    }
  }

  private handleAddError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        console.error(`Permission denied. The app does not have ohos.permission.FILE_GUARD_MANAGER permission.`);
        break;
      case 401:
        console.error(`Parameter check failed. Possible causes: 1. Mandatory parameters are left unspecified. 2. Incorrect parameter types. 3. Parameter verification failed.`);
        break;
      default:
        console.error(`Unknown error occurred. Code: ${error.code}, message: ${error.message}`);
        break;
    }
  }

  private handleGetError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        console.error(`Permission denied. The app does not have ohos.permission.FILE_GUARD_MANAGER permission.`);
        break;
      case 401:
        console.error(`Parameter check failed. userId parameter may be invalid.`);
        break;
      default:
        console.error(`Unknown error occurred. Code: ${error.code}, message: ${error.message}`);
        break;
    }
  }

  private handleRemoveError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        console.error(`Permission denied. The app does not have ohos.permission.FILE_GUARD_MANAGER permission.`);
        break;
      case 401:
        console.error(`Parameter check failed. Possible causes: 1. Mandatory parameters are left unspecified. 2. Incorrect parameter types. 3. Parameter verification failed.`);
        break;
      default:
        console.error(`Unknown error occurred. Code: ${error.code}, message: ${error.message}`);
        break;
    }
  }
}

async function demoUnrestrictedAppListManagement() {
  let manager = new UnrestrictedAppListManager();

  try {
    console.info('=== Unrestricted Application List Management Demo ===');

    let currentAppId: string = await manager.getCurrentAppId();
    let userId: number = await manager.getCurrentUserId();
    let appIds: string[] = [currentAppId];

    console.info('\n--- Step 1: Add application to unrestricted list ---');
    await manager.addAppToUnrestrictedList(appIds, userId);

    console.info('\n--- Step 2: Get unrestricted application list ---');
    let unrestrictedApps: string[] = await manager.getUnrestrictedAppList(userId);
    console.info(`Current unrestricted apps: ${unrestrictedApps.length}`);

    console.info('\n--- Step 3: Remove application from unrestricted list ---');
    await manager.removeAppFromUnrestrictedList(appIds, userId);

    console.info('\n--- Step 4: Verify removal ---');
    let finalApps: string[] = await manager.getUnrestrictedAppList(userId);
    console.info(`Final unrestricted apps: ${finalApps.length}`);

    console.info('\n=== Demo Completed Successfully ===');
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Demo failed. Code: ${error.code}, message: ${error.message}`);
  }
}

async function safeAddUnrestrictedApp(appIds: string[], userId?: number): Promise<boolean> {
  try {
    let manager = new UnrestrictedAppListManager();
    await manager.addAppToUnrestrictedList(appIds, userId);
    return true;
  } catch (err) {
    let error = err as BusinessError;
    console.warn(`Failed to add unrestricted app. Code: ${error.code}, message: ${error.message}`);
    return false;
  }
}

async function batchManageUnrestrictedApps(appIdsToAdd: string[], appIdsToRemove: string[], userId?: number): Promise<void> {
  let manager = new UnrestrictedAppListManager();

  try {
    if (appIdsToAdd.length > 0) {
      console.info(`Adding ${appIdsToAdd.length} applications to unrestricted list...`);
      await manager.addAppToUnrestrictedList(appIdsToAdd, userId);
    }

    if (appIdsToRemove.length > 0) {
      console.info(`Removing ${appIdsToRemove.length} applications from unrestricted list...`);
      await manager.removeAppFromUnrestrictedList(appIdsToRemove, userId);
    }

    let finalList: string[] = await manager.getUnrestrictedAppList(userId);
    console.info(`Final unrestricted application list count: ${finalList.length}`);
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Batch operation failed. Code: ${error.code}, message: ${error.message}`);
  }
}

export {
  UnrestrictedAppListManager,
  demoUnrestrictedAppListManagement,
  safeAddUnrestrictedApp,
  batchManageUnrestrictedApps
};