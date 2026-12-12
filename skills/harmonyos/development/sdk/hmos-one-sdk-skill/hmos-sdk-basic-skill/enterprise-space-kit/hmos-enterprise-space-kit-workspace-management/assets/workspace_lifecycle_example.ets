import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct WorkspaceLifecycleExample {
  @State workspaceList: spaceManager.WorkspaceInfo[] = [];
  @State message: string = '';
  @State isEnabled: boolean = false;

  // 使能双空间特性（企业空间为受企业管控的通用办公空间，个人空间为对外交流用途）；须在所有空间管理操作之前执行，首个工作空间ID固定为100，后续递增
  async enableWorkspace(): Promise<void> {
    const enable: boolean = true;
    try {
      await spaceManager.enableWorkspace(enable);
      this.message = '工作空间已使能';
      console.info('Succeeded in enabling workspace');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `使能失败: ${error.message}`;
      console.error(`Failed to enable workspace. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 创建工作空间，使用Promise异步回调；WorkspaceType.ADMIN为管理员工作空间，workspaceId从100开始逐一递增
  async createWorkspace(): Promise<void> {
    const localName: string = 'TestWorkspace';
    const workspaceType: spaceManager.WorkspaceType = spaceManager.WorkspaceType.ADMIN;
    const params: spaceManager.CreateWorkspaceParams = {
      shortName: 'TestSpace'
    };

    try {
      const workspaceInfo: spaceManager.WorkspaceInfo =
        await spaceManager.createWorkspace(localName, workspaceType, params);
      this.message = `创建成功, ID: ${workspaceInfo.workspaceId}`;
      console.info(`Succeeded in creating workspace, workspaceInfo:` + JSON.stringify(workspaceInfo));
    } catch (err) {
      const error = err as BusinessError;
      this.message = `创建失败: ${error.message}`;
      console.error(`Failed to create workspace. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 查询工作空间，使用Promise异步回调；QueryType.ALL查询所有工作空间
  async queryWorkspace(): Promise<void> {
    const queryType: spaceManager.QueryType = spaceManager.QueryType.ALL;
    try {
      const spaces: spaceManager.WorkspaceInfo[] = await spaceManager.queryWorkspace(queryType);
      this.workspaceList = spaces;
      this.message = `查询成功, 共${spaces.length}个工作空间`;
      console.info(`Succeeded in querying workspace` + JSON.stringify(spaces));
    } catch (err) {
      const error = err as BusinessError;
      this.message = `查询失败: ${error.message}`;
      console.error(`Failed to query workspace. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 移除工作空间，使用Promise异步回调；首个工作空间ID为100不可删除，删除前需确认isAllowedToBeDeleted为true
  async removeWorkspace(workspaceId: number): Promise<void> {
    try {
      await spaceManager.removeWorkspace(workspaceId);
      this.message = `工作空间${workspaceId}已移除`;
      console.info(`Succeeded in removing workspace.`);
      await this.queryWorkspace();
    } catch (err) {
      const error = err as BusinessError;
      this.message = `移除失败: ${error.message}`;
      console.error(`Failed to remove workspace. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 查询设备双空间特性是否使能
  async checkEnterpriseWorkspaceEnabled(): Promise<void> {
    try {
      const status = await spaceManager.isEnterpriseWorkspaceEnabled();
      this.isEnabled = status;
      this.message = `双空间状态: ${status ? '已开启' : '未开启'}`;
      console.info(`Succeeded in getting enterprise workspace enabled. enabled: ${status}`);
    } catch (err) {
      const error = err as BusinessError;
      this.message = `查询失败: ${error.message}`;
      console.error(`Failed to get enterprise workspace enabled. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 查询当前空间是否为企业空间
  async checkIsEnterpriseWorkspace(): Promise<void> {
    try {
      const isEnterprise = await spaceManager.isEnterpriseWorkspace();
      this.message = `当前空间类型: ${isEnterprise ? '企业空间' : '个人空间'}`;
      console.info(`Succeeded in getting enterprise workspace. isEnterprise: ${isEnterprise}`);
    } catch (err) {
      const error = err as BusinessError;
      this.message = `查询失败: ${error.message}`;
      console.error(`Failed to get enterprise workspace. Code: ${error.code}, message: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('工作空间管理示例')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 10 })

      Text(this.message)
        .fontSize(16)
        .margin({ bottom: 10 })
        .width('90%')

      Button('查询双空间状态')
        .width('90%')
        .height(40)
        .margin({ bottom: 5 })
        .onClick(() => this.checkEnterpriseWorkspaceEnabled())

      Button('使能工作空间')
        .width('90%')
        .height(40)
        .margin({ bottom: 5 })
        .onClick(() => this.enableWorkspace())

      Button('创建工作空间')
        .width('90%')
        .height(40)
        .margin({ bottom: 5 })
        .onClick(() => this.createWorkspace())

      Button('查询工作空间')
        .width('90%')
        .height(40)
        .margin({ bottom: 5 })
        .onClick(() => this.queryWorkspace())

      Button('查询当前空间类型')
        .width('90%')
        .height(40)
        .margin({ bottom: 5 })
        .onClick(() => this.checkIsEnterpriseWorkspace())

      List() {
        ForEach(this.workspaceList, (space: spaceManager.WorkspaceInfo) => {
          ListItem() {
            Row() {
              Text(`ID: ${space.workspaceId}`)
                .fontSize(14)
                .width('30%')
              Text(`名称: ${space.localName}`)
                .fontSize(14)
                .width('40%')
              Button('删除')
                .fontSize(12)
                .height(30)
                .onClick(() => this.removeWorkspace(space.workspaceId))
            }
            .width('90%')
            .justifyContent(FlexAlign.SpaceBetween)
            .padding(10)
          }
        }, (space: spaceManager.WorkspaceInfo) => space.workspaceId.toString())
      }
      .width('90%')
      .height('40%')
      .margin({ top: 10 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}
