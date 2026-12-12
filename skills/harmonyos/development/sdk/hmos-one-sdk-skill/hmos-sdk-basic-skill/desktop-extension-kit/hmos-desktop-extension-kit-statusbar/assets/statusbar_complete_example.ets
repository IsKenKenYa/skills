// 应用接入状态栏完整示例：添加图标、监听点击事件、更新图标/弹窗高度/菜单/hover提示、移除图标。
// 仅 PC/2in1 设备生效。点击事件监听需 5.0.2(14)+，hover 提示需 6.0.2(22)+。
import { statusBarManager } from '@kit.DeskTopExtensionKit';
import { image } from '@kit.ImageKit';
import { resourceManager } from '@kit.LocalizationKit';
import { emitter } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';

let TAG = 'StatusBarCompleteExample';

@Entry
@Component
struct StatusBarCompleteExample {
  private context: common.Context | undefined = undefined;
  // 监听状态栏图标点击事件。当 quickOperation 未指定 abilityName（传空字符串）时生效。
  // 返回信息 iconClickType 当前仅支持左键(leftClick)。
  private onStatusBarIconClick = (eventData: emitter.EventData) => {
    let data = eventData.data;
    if (data) {
      switch (data['iconClickType']) {
        case 'leftClick':
          console.info(TAG, '左键点击图标');
          break;
        default:
          break;
      }
    }
  };

  // 监听右键菜单点击事件。当 menuAction 指定 notifyOnly=true 和 menuCode 时生效。
  // 返回信息 menuCode 为点击菜单项唯一标识。
  private onRightMenuClick = (eventData: emitter.EventData) => {
    let data = eventData.data;
    if (data) {
      let menuCode = data['menuCode'] as string;
      console.info(TAG, `点击菜单项，menuCode: ${menuCode}`);
      switch (menuCode) {
        case 'menu1':
          console.info(TAG, '执行菜单项1的业务');
          break;
        case 'menu2':
          console.info(TAG, '执行菜单项2的业务');
          break;
        default:
          break;
      }
    }
  };

  async aboutToAppear() {
    // context 仅支持 UIAbilityContext、ServiceExtensionContext、FormExtensionContext
    this.context = this.getUIContext().getHostContext() as common.Context;
    if (!this.context) {
      console.error(TAG, 'getHostContext failed');
      return;
    }
  }

  // 添加应用图标到状态栏并注册点击事件监听。同一应用仅支持添加一个图标，重复添加无效。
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

      // 构建左键业务弹窗信息。abilityName 传空字符串时支持通过监听 statusBarIconClick 事件处理点击业务
      let operation: statusBarManager.QuickOperation = {
        abilityName: "",
        title: "完整示例",
        height: 300,
        moduleName: 'entry'
      };

      // 构建一级菜单项，notifyOnly=true 且提供 menuCode 时支持通过监听 rightMenuClick 事件处理点击业务
      let statusBarMenuItems: Array<statusBarManager.StatusBarMenuItem> = [];
      let menuItem1: statusBarManager.StatusBarMenuItem = {
        title: "菜单项1",
        menuAction: {
          abilityName: "EntryAbility",
          notifyOnly: true,
          menuCode: 'menu1'
        }
      };
      statusBarMenuItems.push(menuItem1);

      let menuItem2: statusBarManager.StatusBarMenuItem = {
        title: "菜单项2",
        menuAction: {
          abilityName: "EntryAbility",
          notifyOnly: true,
          menuCode: 'menu2'
        }
      };
      statusBarMenuItems.push(menuItem2);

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
      // 监听状态栏图标点击事件和右键菜单点击事件
      statusBarManager.on('statusBarIconClick', this.onStatusBarIconClick);
      statusBarManager.on('rightMenuClick', this.onRightMenuClick);
      console.info(TAG, 'addToStatusBar success');
    } catch (error) {
      console.error(TAG, `addToStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  // 移除状态栏对应图标。必须在前台窗口调用，应用退后台调用会报错 1010710004。
  // 注销监听时需传入与 on 相同的回调对象，否则会导致回调未成功注销、内存泄漏。
  removeFromStatusBar() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    try {
      statusBarManager.off('statusBarIconClick', this.onStatusBarIconClick);
      statusBarManager.off('rightMenuClick', this.onRightMenuClick);
      statusBarManager.removeFromStatusBar(this.context);
      console.info(TAG, 'removeFromStatusBar success');
    } catch (error) {
      console.error(TAG, `removeFromStatusBar failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  // 更新接入状态栏的图标。错误码：401 参数校验失败，1010710001 图片尺寸不符，1010710003 API调用频繁。
  async updateStatusBarIcon() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    try {
      const resourceMgr: resourceManager.ResourceManager = this.context.resourceManager;

      const whiteFileData = resourceMgr.getRawFileContentSync('testWhite2.png');
      const whiteBuffer = whiteFileData.buffer;
      const whiteImageSource = image.createImageSource(whiteBuffer);
      let whitePixelMap = await whiteImageSource.createPixelMap();

      const blackFileData = resourceMgr.getRawFileContentSync('testBlack2.png');
      const blackBuffer = blackFileData.buffer;
      const blackImageSource = image.createImageSource(blackBuffer);
      let blackPixelMap = await blackImageSource.createPixelMap();

      let icons: statusBarManager.StatusBarIcon = {
        white: whitePixelMap,
        black: blackPixelMap
      };

      statusBarManager.updateStatusBarIcon(this.context, icons);
      console.info(TAG, 'updateStatusBarIcon success');
    } catch (error) {
      console.error(TAG, `updateStatusBarIcon failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  // 更新左键弹窗应用定制区域高度，单位 vp，取值需大于0。错误码：401 参数校验失败，1010710003 API调用频繁。
  updateQuickOperationHeight() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    let height = 200;
    statusBarManager.updateQuickOperationHeight(this.context, height);
    console.info(TAG, 'updateQuickOperationHeight success');
  }

  // 更新右键菜单内容。所有分组下一级菜单项总和不可超过20个；一级菜单项 menuAction 和 subMenu 不可同时缺省。
  // 错误码：401 参数校验失败，1010710002 菜单项数量超限，1010710003 API调用频繁，1010720001 菜单项数据不满足要求。
  updateStatusBarMenu() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    let statusBarMenuItems: Array<statusBarManager.StatusBarMenuItem> = [];
    let menuItem: statusBarManager.StatusBarMenuItem = {
      title: "更新后的菜单项",
      menuAction: {
        abilityName: "EntryAbility",
        notifyOnly: true,
        menuCode: 'menu3'
      }
    };
    statusBarMenuItems.push(menuItem);

    let statusBarGroupMenus: Array<statusBarManager.StatusBarGroupMenu> = [];
    statusBarGroupMenus.push(statusBarMenuItems);

    try {
      statusBarManager.updateStatusBarMenu(this.context, statusBarGroupMenus);
      console.info(TAG, 'updateStatusBarMenu success');
    } catch (error) {
      console.error(TAG, `updateStatusBarMenu failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  // 更新状态栏图标 hover 时显示内容。字符串长度范围 1-128。需 6.0.2(22)+ 版本。
  // 错误码：1010710003 API调用频繁，1010710005 字符串长度超阈值。
  async updateStatusBarHoverTips() {
    if (!this.context) {
      console.error(TAG, 'context is null');
      return;
    }

    let hoverTips: string = '状态栏图标hover提示';
    try {
      await statusBarManager.updateStatusBarHoverTips(this.context, hoverTips);
      console.info(TAG, 'updateStatusBarHoverTips success');
    } catch (error) {
      console.error(TAG, `updateStatusBarHoverTips failed. error code: ${error.code}, error message: ${error.message}`);
    }
  }

  build() {
    Column() {
      Text('状态栏完整示例')
        .fontSize(24)
        .margin(20);

      Button('添加状态栏图标（监听事件）')
        .onClick(() => {
          this.addToStatusBar();
        })
        .margin(10);

      Button('更新状态栏图标')
        .onClick(() => {
          this.updateStatusBarIcon();
        })
        .margin(10);

      Button('更新弹窗高度')
        .onClick(() => {
          this.updateQuickOperationHeight();
        })
        .margin(10);

      Button('更新右键菜单')
        .onClick(() => {
          this.updateStatusBarMenu();
        })
        .margin(10);

      Button('更新hover提示')
        .onClick(() => {
          this.updateStatusBarHoverTips();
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