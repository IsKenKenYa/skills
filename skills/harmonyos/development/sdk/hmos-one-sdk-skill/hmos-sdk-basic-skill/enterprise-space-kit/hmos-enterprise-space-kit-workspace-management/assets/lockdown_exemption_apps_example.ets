import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct LockdownExemptionAppsExample {
  @State message: string = '深度冻结豁免应用管理示例';
  @State appIds: string[] = [];
  @State workspaceId: number = 100;
  @State resultMessage: string = '';

  // 设置深度冻结豁免名单，豁免应用在后台空间可正常运行不会被冻结；appIds为应用ID数组，workspaceId未设置时默认使用调用者所在的工作空间ID
  async setLockdownExemptionApps(): Promise<void> {
    const appIdsToSet: string[] = [
      'com.example.app1',
      'com.example.app2',
      'com.example.app3'
    ];

    try {
      await spaceManager.setLockdownExemptionApps(appIdsToSet, this.workspaceId);
      this.resultMessage = `成功设置深度冻结豁免应用名单，应用数量: ${appIdsToSet.length}`;
      console.info('Succeeded in setting lockdown exemption apps.');
      this.appIds = appIdsToSet;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.resultMessage = `设置失败: Code ${error.code}, Message: ${error.message}`;
      console.error(`Failed to set lockdown exemption apps. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 查询深度冻结豁免名单
  async getLockdownExemptionApps(): Promise<void> {
    try {
      const apps: string[] = await spaceManager.getLockdownExemptionApps(this.workspaceId);
      this.resultMessage = `查询成功，豁免应用数量: ${apps.length}`;
      console.info('Succeeded in getting lockdown exemption apps. apps:' + JSON.stringify(apps));
      this.appIds = apps;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      this.resultMessage = `查询失败: Code ${error.code}, Message: ${error.message}`;
      console.error(`Failed to get lockdown exemption apps. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 设置豁免名单（带降级）：企业空间未启用(1020400007)时先调用enableWorkspace(true)使能后重试
  async setLockdownExemptionAppsWithFallback(): Promise<void> {
    const appIdsToSet: string[] = [
      'com.example.app1',
      'com.example.app2'
    ];

    try {
      await spaceManager.setLockdownExemptionApps(appIdsToSet, this.workspaceId);
      this.resultMessage = `成功设置深度冻结豁免应用名单`;
      console.info('Succeeded in setting lockdown exemption apps.');
      this.appIds = appIdsToSet;
    } catch (err) {
      const error: BusinessError = err as BusinessError;

      if (error.code === 1020400007) {
        this.resultMessage = '企业空间未启用，尝试启用...';
        console.warn('企业空间未启用，尝试启用企业空间...');
        try {
          await spaceManager.enableWorkspace(true);
          this.resultMessage = '企业空间已启用，重新尝试设置...';
          console.info('企业空间已启用，重新尝试设置豁免名单...');
          await spaceManager.setLockdownExemptionApps(appIdsToSet, this.workspaceId);
          this.resultMessage = `降级处理成功：豁免名单已设置`;
          console.info('降级处理成功：豁免名单已设置');
          this.appIds = appIdsToSet;
        } catch (fallbackErr) {
          const fallbackError: BusinessError = fallbackErr as BusinessError;
          this.resultMessage = `降级处理失败: Code ${fallbackError.code}`;
          console.error(`降级处理失败：Code: ${fallbackError.code}, message: ${fallbackError.message}`);
        }
      } else if (error.code === 201) {
        this.resultMessage = '权限不足，无法执行设置操作';
        console.warn('权限不足，无法执行设置操作');
        console.warn('请手动配置权限：ohos.permission.ENTERPRISE_MANAGE_LOCAL_PUBLICSPACES');
      } else {
        this.resultMessage = `其他错误: Code ${error.code}`;
        console.warn(`其他错误，无法降级处理：Code: ${error.code}`);
      }
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })

      Text(`工作空间ID: ${this.workspaceId}`)
        .fontSize(16)
        .margin({ bottom: 10 })

      Text(this.resultMessage)
        .fontSize(14)
        .margin({ bottom: 20 })
        .fontColor('#666666')

      Row() {
        Button('设置豁免应用名单')
          .width(180)
          .height(40)
          .backgroundColor('#6366F1')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.setLockdownExemptionApps();
          })
      }

      Row() {
        Button('查询豁免应用名单')
          .width(180)
          .height(40)
          .backgroundColor('#10B981')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.getLockdownExemptionApps();
          })
      }

      Row() {
        Button('设置豁免名单（带降级）')
          .width(180)
          .height(40)
          .backgroundColor('#F59E0B')
          .fontColor('#FFFFFF')
          .fontSize(14)
          .margin({ bottom: 10 })
          .onClick(() => {
            this.setLockdownExemptionAppsWithFallback();
          })
      }

      if (this.appIds.length > 0) {
        Text('当前豁免应用列表:')
          .fontSize(16)
          .margin({ top: 20, bottom: 10 })

        List() {
          ForEach(this.appIds, (appId: string) => {
            ListItem() {
              Text(appId)
                .fontSize(14)
                .margin({ bottom: 5 })
            }
          }, (appId: string) => appId)
        }
        .width('90%')
        .height(200)
        .margin({ top: 10 })
      }
    }
    .width('100%')
    .padding(20)
  }
}
