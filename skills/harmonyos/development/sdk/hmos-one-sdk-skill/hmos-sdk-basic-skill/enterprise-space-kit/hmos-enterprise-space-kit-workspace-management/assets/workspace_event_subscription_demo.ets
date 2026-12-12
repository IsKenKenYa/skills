/**
 * 空间事件订阅完整示例
 * 功能: 演示如何订阅和取消订阅工作空间切换事件
 * API: spaceManager.subscribeEvent, spaceManager.unsubscribeEvent
 * 版本: HarmonyOS 6.0.0(20)
 */

import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 工作空间事件订阅管理器
 */
class WorkspaceEventManager {
  private subscribeId: number = -1;
  private isSubscribed: boolean = false;

  /**
   * 订阅工作空间切换事件
   * @returns 订阅ID,如果失败返回-1
   */
  subscribeWorkspaceSwitchEvent(): number {
    if (this.isSubscribed) {
      console.warn('已订阅空间事件,请先取消订阅');
      return this.subscribeId;
    }

    // 订阅事件类型，EVENT_WORKSPACE_SWITCHED为工作空间切换事件
    const eventIds: spaceManager.EventType[] = [spaceManager.EventType.EVENT_WORKSPACE_SWITCHED];

    // 回调函数，当订阅成功时EventData携带事件类型和当前工作空间ID等详细信息
    const callBack = (error: BusinessError, data: spaceManager.EventData) => {
      if (error) {
        console.error(`空间切换事件回调错误: code=${error?.code}, message=${error?.message}`);
        this.handleSubscriptionError(error);
        return;
      }

      console.info(`收到空间切换事件: event=${data.event}, currentWorkspaceId=${data.currentWorkspaceId}`);
      this.handleWorkspaceSwitch(data.currentWorkspaceId);
    };

    try {
      // subscribeEvent使用callback异步回调，返回订阅ID用于后续取消订阅
      this.subscribeId = spaceManager.subscribeEvent(eventIds, callBack);
      this.isSubscribed = true;
      console.info(`订阅空间事件成功, subscribeId=${this.subscribeId}`);

      return this.subscribeId;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`订阅空间事件失败: Code=${error.code}, message=${error.message}`);
      this.handleSubscriptionError(error);
      return -1;
    }
  }

  /**
   * 取消订阅工作空间事件
   * @returns 是否成功取消订阅
   */
  unsubscribeWorkspaceEvent(): boolean {
    if (!this.isSubscribed || this.subscribeId === -1) {
      console.warn('未订阅空间事件,无需取消');
      return false;
    }

    try {
      // 取消订阅空间事件，传入订阅时获得的订阅ID
      spaceManager.unsubscribeEvent(this.subscribeId);
      console.info(`取消订阅成功, subscribeId=${this.subscribeId}`);

      this.subscribeId = -1;
      this.isSubscribed = false;

      return true;
    } catch (err) {
      const error = err as BusinessError;
      console.error(`取消订阅失败: Code=${error.code}, message=${error.message}`);
      this.handleUnsubscriptionError(error);
      return false;
    }
  }

  /**
   * 处理工作空间切换事件
   * @param currentWorkspaceId 当前工作空间ID
   */
  private handleWorkspaceSwitch(currentWorkspaceId: number): void {
    console.info(`处理空间切换: workspaceId=${currentWorkspaceId}`);

    if (currentWorkspaceId === 100) {
      console.info('当前为企业管理员空间');
      this.onEnterpriseAdminSpace();
    } else if (currentWorkspaceId === 101) {
      console.info('当前为企业普通员工空间');
      this.onEnterpriseUserSpace();
    } else if (currentWorkspaceId === 102) {
      console.info('当前为个人空间');
      this.onPersonalSpace();
    } else {
      console.info(`当前为其他空间: ID=${currentWorkspaceId}`);
      this.onOtherSpace(currentWorkspaceId);
    }
  }

  private onEnterpriseAdminSpace(): void {
    console.info('执行企业管理员空间逻辑');
  }

  private onEnterpriseUserSpace(): void {
    console.info('执行企业员工空间逻辑');
  }

  private onPersonalSpace(): void {
    console.info('执行个人空间逻辑');
  }

  private onOtherSpace(workspaceId: number): void {
    console.info(`执行其他空间逻辑: ID=${workspaceId}`);
  }

  private handleSubscriptionError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        console.error('权限不足: 需要申请ohos.permission.ENTERPRISE_WORKSPACES_EVENT_SUBSCRIBE权限');
        break;
      case 1020400001:
        console.error('系统服务异常: 请稍后重试');
        break;
      case 1020400002:
        console.error('参数错误: 请检查事件类型和回调函数');
        break;
      case 1020400006:
        console.error('会话断开: 请重新建立连接');
        break;
      case 1020400007:
        console.error('企业空间未启用: 请先调用enableWorkspace启用企业空间');
        break;
      default:
        console.error(`未知错误: code=${error.code}, message=${error.message}`);
    }
  }

  private handleUnsubscriptionError(error: BusinessError): void {
    switch (error.code) {
      case 201:
        console.error('权限不足');
        break;
      case 1020400001:
        console.error('系统服务异常');
        break;
      case 1020400002:
        console.error('订阅ID参数错误');
        break;
      case 1020400007:
        console.error('企业空间未启用');
        break;
      default:
        console.error(`未知错误: code=${error.code}, message=${error.message}`);
    }
  }

  getSubscriptionStatus(): boolean {
    return this.isSubscribed;
  }

  getSubscribeId(): number {
    return this.subscribeId;
  }
}

/**
 * UI组件示例
 */
@Entry
@Component
struct WorkspaceEventSubscriptionDemo {
  private eventManager: WorkspaceEventManager = new WorkspaceEventManager();
  @State subscribeStatus: string = '未订阅';
  @State subscribeIdText: string = '无';
  @State lastEventText: string = '无事件';

  build() {
    Column() {
      Text('空间事件订阅示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      Column() {
        Row() {
          Text('订阅状态: ')
            .fontSize(16)
          Text(this.subscribeStatus)
            .fontSize(16)
            .fontColor(this.subscribeStatus === '已订阅' ? '#10B981' : '#EF4444')
        }
        .margin({ bottom: 10 })

        Row() {
          Text('订阅ID: ')
            .fontSize(16)
          Text(this.subscribeIdText)
            .fontSize(16)
        }
        .margin({ bottom: 10 })

        Row() {
          Text('最近事件: ')
            .fontSize(16)
          Text(this.lastEventText)
            .fontSize(16)
        }
        .margin({ bottom: 20 })
      }
      .width('90%')
      .padding(15)
      .backgroundColor('#F3F4F6')
      .borderRadius(10)

      Row() {
        Button('订阅空间事件')
          .width(180)
          .height(50)
          .backgroundColor('#6366F1')
          .fontColor('#FFFFFF')
          .fontSize(16)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.subscribeEvent();
          })

        Button('取消订阅')
          .width(180)
          .height(50)
          .backgroundColor('#EF4444')
          .fontColor('#FFFFFF')
          .fontSize(16)
          .margin({ left: 10, right: 10 })
          .onClick(() => {
            this.unsubscribeEvent();
          })
      }
      .margin({ top: 20, bottom: 20 })

      Column() {
        Text('使用说明:')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 10 })

        Text('1. 点击"订阅空间事件"按钮订阅工作空间切换事件')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('2. 在设备设置中切换工作空间以触发事件')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('3. 查看日志输出确认收到事件回调')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('4. 点击"取消订阅"按钮停止接收事件')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('注意事项:')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .margin({ top: 15, bottom: 10 })

        Text('• 需要申请ohos.permission.ENTERPRISE_WORKSPACES_EVENT_SUBSCRIBE权限')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('• 仅支持Stage模型')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('• 需要HarmonyOS 6.0.0(20)及以上版本')
          .fontSize(14)
          .margin({ bottom: 5 })

        Text('• 需要先启用企业空间功能(enableWorkspace)')
          .fontSize(14)
          .margin({ bottom: 5 })
      }
      .width('90%')
      .padding(15)
      .backgroundColor('#DBEAFE')
      .borderRadius(10)
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }

  private subscribeEvent(): void {
    const id = this.eventManager.subscribeWorkspaceSwitchEvent();

    if (id !== -1) {
      this.subscribeStatus = '已订阅';
      this.subscribeIdText = `${id}`;
      console.info(`UI更新: 订阅成功, ID=${id}`);
    } else {
      this.subscribeStatus = '订阅失败';
      this.subscribeIdText = '无';
      console.error('UI更新: 订阅失败');
    }
  }

  private unsubscribeEvent(): void {
    const success = this.eventManager.unsubscribeWorkspaceEvent();

    if (success) {
      this.subscribeStatus = '未订阅';
      this.subscribeIdText = '无';
      this.lastEventText = '已取消订阅';
      console.info('UI更新: 取消订阅成功');
    } else {
      console.error('UI更新: 取消订阅失败');
    }
  }
}
