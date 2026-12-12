// 应用接入状态栏基础示例：添加图标、配置左键弹窗、右键菜单、移除图标。
// 仅 PC/2in1 设备生效。应用退出时状态栏图标随应用进程销毁自动消失。
import { statusBarManager } from '@kit.DeskTopExtensionKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
import { common } from '@kit.AbilityKit';

let TAG = 'StatusBarBasicExample';

@Entry
@Component
struct StatusBarBasicExample {
  private context: common.Context | undefined = undefined;

  async aboutToAppear() {
    // context 仅支持 UIAbilityContext、ServiceExtensionContext、FormExtensionContext
    this.context = this.getUIContext().getHostContext() as common.Context;
    if (!this.context) {
      console.error(TAG, 'getHostContext failed');
      return;
    }
    await this.addToStatusBar();
  }

  // 添加应用图标到状态栏。同一应用仅支持添加一个图标，重复添加无效。
  // 错误码：401 参数校验失败，1010710001 图片尺寸不符，1010710002 菜单项数量超限，
  // 1010710003 API调用频繁（间隔需≥20ms），1010710005 字符串长度超阈值，1010720001 一级菜单项 menuAction 和 subMenu 不可同时缺省。
  async addToStatusBar() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    try {
      const resourceMgr: resourceManager.ResourceManager = this.context.resourceManager;

      // white：深色壁纸下展示的图标（建议纯白色，24vp*24vp），需在 rawfile 目录预置
      const whiteFileData = resourceMgr.getRawFileContentSync('testWhite.png');
      const whiteBuffer = whiteFileData.buffer;
      const whiteImageSource = image.createImageSource(whiteBuffer);
      let whitePixelMap = await whiteImageSource.createPixelMap();

      // black：浅色壁纸下展示的图标（建议纯黑色，24vp*24vp），需在 rawfile 目录预置
      const blackFileData = resourceMgr.getRawFileContentSync('testBlack.png');
      const blackBuffer = blackFileData.buffer;
      const blackImageSource = image.createImageSource(blackBuffer);
      let blackPixelMap = await blackImageSource.createPixelMap();

      // 构建图标信息
      let icon: statusBarManager.StatusBarIcon = {
        white: whitePixelMap,
        black: blackPixelMap
      };

      // 构建左键业务弹窗信息。abilityName 为 module.json5 中配置的 StatusBarViewExtensionAbility 名称；
      // abilityName 传空字符串时支持通过监听 statusBarIconClick 事件处理点击业务；height 必须大于0，单位 vp。
      let operation: statusBarManager.QuickOperation = {
        abilityName: "MyStatusBarViewAbility",
        title: "基础示例",
        height: 300,
        moduleName: 'entry'
      };

      // 构建二级菜单项，menuAction 当前仅支持拉起 UIAbility
      let subMenus: Array<statusBarManager.StatusBarSubMenuItem> = [];
      let subMenuItemAction: statusBarManager.StatusBarMenuAction = {
        abilityName: "EntryAbility"
      };
      let subMenu: statusBarManager.StatusBarSubMenuItem = {
        subTitle: "打开应用",
        menuAction: subMenuItemAction
      };
      subMenus.push(subMenu);

      // 构建一级菜单项，一级菜单项的 menuAction 和 subMenu 不可同时缺省；单个一级菜单项最多支持20个二级菜单项
      let statusBarMenuItems: Array<statusBarManager.StatusBarMenuItem> = [];
      let menuItem: statusBarManager.StatusBarMenuItem = {
        title: "菜单项",
        subMenu: subMenus
      };
      statusBarMenuItems.push(menuItem);

      // 构建菜单分组，所有分组下一级菜单项总和不可超过20个
      let statusBarGroupMenus: Array<statusBarManager.StatusBarGroupMenu> = [];
      statusBarGroupMenus.push(statusBarMenuItems);

      // 构建添加到状态栏的图标详细信息，statusBarGroupMenu 为可选参数
      let item: statusBarManager.StatusBarItem = {
        icons: icon,
        quickOperation: operation,
        statusBarGroupMenu: statusBarGroupMenus
      };

      statusBarManager.addToStatusBar(this.context, item);
      console.info(TAG, 'addToStatusBar success');
    } catch (error) {
      console.error(TAG, `addToStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  // 移除状态栏对应图标。必须在前台窗口调用，应用退后台调用会报错 1010710004。
  removeFromStatusBar() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    try {
      statusBarManager.removeFromStatusBar(this.context);
      console.info(TAG, 'removeFromStatusBar success');
    } catch (error) {
      console.error(TAG, `removeFromStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('状态栏基础示例')
        .fontSize(24)
        .margin(20);

      Button('添加状态栏图标')
        .onClick(() => {
          this.addToStatusBar();
        })
        .margin(10);

      Button('移除状态栏图标')
        .onClick(() => {
          this.removeFromStatusBar();
        })
        .margin(10);
    }
    .width('100%')
    .height('100%');
  }
}