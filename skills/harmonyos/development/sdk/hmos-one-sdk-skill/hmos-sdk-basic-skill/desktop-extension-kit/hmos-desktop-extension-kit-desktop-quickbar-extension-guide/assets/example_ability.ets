/**
 * Ability示例代码
 * 展示如何处理快捷栏任务点击后的跳转逻辑
 */

import { UIExtensionContentSession, Want, UIAbility } from '@kit.AbilityKit';

const TAG = 'QuickBarTargetAbility';

export default class QuickBarTargetAbility extends UIAbility {
  onCreate() {
    console.info(TAG, 'Ability onCreate');
  }

  /**
   * 处理快捷栏任务点击后的会话创建
   * 在这里可以接收并处理传递的参数
   */
  onSessionCreate(want: Want, session: UIExtensionContentSession) {
    console.info(TAG, `onSessionCreate called`);
    console.info(TAG, `Ability name: ${want.abilityName}`);
    console.info(TAG, `Module name: ${want.moduleName}`);

    // 解析自定义参数
    if (want.parameters) {
      const action = want.parameters['action'];
      const timestamp = want.parameters['timestamp'];
      const customKey = want.parameters['testKey'];
      
      console.info(TAG, `Received action: ${action}`);
      console.info(TAG, `Received timestamp: ${timestamp}`);
      console.info(TAG, `Received customKey: ${customKey}`);

      // 根据不同的action参数执行不同的逻辑
      if (action === 'create') {
        this.handleCreateAction(session, want.parameters);
      } else if (action === 'edit') {
        this.handleEditAction(session, want.parameters);
      } else if (action === 'view') {
        this.handleViewAction(session, want.parameters);
      } else {
        // 默认加载主页
        session.loadContent('pages/Index');
      }
    } else {
      // 没有参数时加载默认页面
      session.loadContent('pages/Index');
    }
  }

  /**
   * 处理创建动作
   */
  private handleCreateAction(session: UIExtensionContentSession, params: Record<string, Object>) {
    console.info(TAG, 'Handling create action');
    // 加载创建页面
    session.loadContent('pages/CreatePage');
  }

  /**
   * 处理编辑动作
   */
  private handleEditAction(session: UIExtensionContentSession, params: Record<string, Object>) {
    console.info(TAG, 'Handling edit action');
    // 加载编辑页面
    session.loadContent('pages/EditPage');
  }

  /**
   * 处理查看动作
   */
  private handleViewAction(session: UIExtensionContentSession, params: Record<string, Object>) {
    console.info(TAG, 'Handling view action');
    // 加载查看页面
    session.loadContent('pages/ViewPage');
  }

  onForeground() {
    console.info(TAG, 'Ability onForeground');
  }

  onBackground() {
    console.info(TAG, 'Ability onBackground');
  }

  onSessionDestroy(session: UIExtensionContentSession) {
    console.info(TAG, 'Session destroyed');
  }

  onDestroy() {
    console.info(TAG, 'Ability onDestroy');
  }
}