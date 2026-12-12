import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct WorkspaceConfigurationExample {
  @State message: string = '工作空间配置示例';

  // 设置工作空间域信息，使用Promise异步回调；domain为域名（仅企业空间有值），workspaceName为工作空间域账号名称
  async setWorkspaceDomainInfo() {
    const workspaceId: number = 100;
    const domainInfo: spaceManager.WorkspaceDomainInfo = {
      domain: 'enterprise.example.com',
      workspaceName: 'EnterpriseWorkspace',
      accountId: 'user001',
      isAuthenticated: true,
      serverConfigId: 'server001',
      enterpriseWorkspaceName: '企业空间'
    };

    try {
      await spaceManager.setWorkspaceInfo(workspaceId, domainInfo);
      this.message = '工作空间域信息设置成功';
      console.info('Succeeded in setting workspace info.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `设置失败: ${error.message}`;
      console.error(`Failed to set workspace info. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 设置工作空间资料照片；photo为由本地照片Base64拼接的JSON字符串，type仅支持0，defaultImg为Base64字符串
  async setWorkspacePhoto() {
    const workspaceId: number = 100;
    const photoBase64: string = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAAXNSR0IArs4c6QAAAARQU1BAACxjwv8YQUAAAAJcEhZcwAADsQAAA7EAZUrDhsAAAANSURBVBhXY2AAAAACAAI0ICMBgMAAACIAQi8nQAAAAASUVORK5CYII=';
    const photo: string = `{"type":0,"defaultImg":"${photoBase64}"}`;

    try {
      await spaceManager.setWorkspaceProfilePhoto(workspaceId, photo);
      this.message = '工作空间照片设置成功';
      console.info('Succeeded in setting workspace profile photo.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `设置失败: ${error.message}`;
      console.error(`Failed to set workspace profile photo. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 设置工作空间本地名称
  async setWorkspaceName() {
    const localName: string = '我的企业空间';
    const workspaceId: number = 100;

    try {
      await spaceManager.setWorkspaceLocalName(localName, workspaceId);
      this.message = '工作空间名称设置成功';
      console.info('Succeeded in setting workspace local name.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `设置失败: ${error.message}`;
      console.error(`Failed to set workspace local name. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 设置状态栏图标，需从rawfile加载white和black两个PixelMap，分别适配深色/浅色主题
  async setWorkspaceIcon() {
    const context: Context | undefined = this.getUIContext()?.getHostContext();
    if (!context) {
      this.message = '获取Context失败';
      console.error('getHostContext failed.');
      return;
    }

    const resourceMgr: resourceManager.ResourceManager = context.resourceManager;

    try {
      const whiteFileData = await resourceMgr.getRawFd('HuaweiWhite.jpg');
      const whiteImageSource: image.ImageSource = image.createImageSource(whiteFileData);
      const whitePixelMap: image.PixelMap = await whiteImageSource.createPixelMap();

      const blackFileData = await resourceMgr.getRawFd('HuaweiBlack.jpg');
      const blackImageSource: image.ImageSource = image.createImageSource(blackFileData);
      const blackPixelMap: image.PixelMap = await blackImageSource.createPixelMap();

      const icons: spaceManager.StatusBarIcon = {
        white: whitePixelMap,
        black: blackPixelMap
      };

      const workspaceId: number = 100;
      await spaceManager.setWorkspaceStatusBarIcon(icons, workspaceId);
      this.message = '状态栏图标设置成功';
      console.info('Succeeded in setting workspace status bar icon.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `设置失败: ${error.message}`;
      console.error(`Failed to set workspace status bar icon. Code: ${error.code}, message: ${error.message}`);
    }
  }

  // 配置深度冻结策略；key仅支持"lockdown"，LockdownModePolicy.OFF为关闭、EFFICIENT为效率模式（支持后台应用冻结和公共数据目录加解密）
  async configureLockdownPolicy() {
    const workspaceId: number = 100;
    const key: string = 'lockdown';

    try {
      const currentValue: number = await spaceManager.getWorkspacePolicy(key, workspaceId);
      console.info(`Current lockdown policy: ${currentValue}`);

      const newValue: spaceManager.LockdownModePolicy = currentValue === spaceManager.LockdownModePolicy.OFF
        ? spaceManager.LockdownModePolicy.EFFICIENT
        : spaceManager.LockdownModePolicy.OFF;

      await spaceManager.setWorkspacePolicy(key, newValue, workspaceId);
      this.message = `深度冻结策略已切换为: ${newValue === spaceManager.LockdownModePolicy.EFFICIENT ? '效率模式' : '关闭'}`;
      console.info('Succeeded in setting workspace policy.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `设置失败: ${error.message}`;
      console.error(`Failed to configure lockdown policy. Code: ${error.code}, message: ${error.message}`);
    }
  }

  async completeConfiguration() {
    this.message = '正在配置工作空间...';

    try {
      await this.setWorkspaceDomainInfo();
      await this.setWorkspacePhoto();
      await this.setWorkspaceName();
      await this.setWorkspaceIcon();
      await this.configureLockdownPolicy();

      this.message = '工作空间完整配置成功！';
      console.info('Complete workspace configuration succeeded.');
    } catch (err) {
      const error = err as BusinessError;
      this.message = `完整配置失败: ${error.message}`;
      console.error('Complete configuration failed.');
    }
  }

  build() {
    Column() {
      Text(this.message)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ bottom: 20 })

      Button('设置域信息')
        .width(180)
        .height(40)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.setWorkspaceDomainInfo();
        })

      Button('设置资料照片')
        .width(180)
        .height(40)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.setWorkspacePhoto();
        })

      Button('设置本地名称')
        .width(180)
        .height(40)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.setWorkspaceName();
        })

      Button('设置状态栏图标')
        .width(180)
        .height(40)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.setWorkspaceIcon();
        })

      Button('配置深度冻结策略')
        .width(180)
        .height(40)
        .margin({ bottom: 10 })
        .onClick(() => {
          this.configureLockdownPolicy();
        })

      Button('完整配置')
        .width(180)
        .height(40)
        .backgroundColor('#6366F1')
        .fontColor('#FFFFFF')
        .onClick(() => {
          this.completeConfiguration();
        })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }
}
