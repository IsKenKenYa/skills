// 状态栏图标左键业务弹窗对应的扩展 Ability。
// 需在 module.json5 中配置 extensionAbilities（type: "statusBarView"），仅 PC/2in1 设备生效。
import { StatusBarViewExtensionAbility } from '@kit.DeskTopExtensionKit';
import { UIExtensionContentSession, Want } from '@kit.AbilityKit';

let TAG = 'MyStatusBarViewExtAbility';

export default class MyStatusBarViewAbility extends StatusBarViewExtensionAbility {
  onCreate(): void {
    console.info(TAG, `onCreate`);
  }

  // 会话创建时加载状态栏图标左键业务弹窗显示的页面
  onSessionCreate(want: Want, session: UIExtensionContentSession): void {
    console.info(TAG, `onSessionCreate, want: ${want.abilityName}`);
    // pages/StatusBarPage 为状态栏图标左键业务弹窗显示的页面
    session.loadContent('pages/StatusBarPage');
  }

  onForeground(): void {
    console.info(TAG, `onForeground`);
  }

  onBackground(): void {
    console.info(TAG, `onBackground`);
  }

  onSessionDestroy(session: UIExtensionContentSession): void {
    console.info(TAG, `onSessionDestroy`);
  }

  onDestroy(): void {
    console.info(TAG, `onDestroy`);
  }
}