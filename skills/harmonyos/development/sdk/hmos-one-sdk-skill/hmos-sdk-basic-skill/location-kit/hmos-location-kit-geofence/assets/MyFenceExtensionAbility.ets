import { FenceExtensionAbility, geoLocationManager } from '@kit.LocationKit';
import { Want, wantAgent } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 云侧围栏扩展能力完整示例
 *
 * 编译约束（ArkTS严格模式）：
 * 1. onFenceStatusChange 返回 void（与API参考一致），不要用 async/Promise<void>，也不要调用 super
 * 2. Record<string, string> 取值类型为 string，直接赋值，不要做 !== undefined 判断
 * 3. wantAgent.WantAgent 类型未导出，.then 回调参数不注解类型，由推断得到
 * 4. wants 数组元素用 as Want 显式转换，避免对象字面量类型不匹配
 * 5. 用 .then/.catch 链处理异步，避免在 void 回调中用 await；回调总耗时不超过5秒
 */
export default class MyFenceExtensionAbility extends FenceExtensionAbility {
  onFenceStatusChange(
    transition: geoLocationManager.GeofenceTransition,
    additions: Record<string, string>
  ): void {
    console.info('MyFenceExtensionAbility onFenceStatusChange');

    try {
      const geofenceId: number = transition.geofenceId;
      const transitionEvent: geoLocationManager.GeofenceTransitionEvent = transition.transitionEvent;

      const poiId: string = additions['poiId'];
      const policyType: string = additions['policyType'];
      const policyResult: string = additions['policyResult'];

      console.info(`geofenceId: ${geofenceId}, event: ${transitionEvent}, poiId: ${poiId}`);

      this.handleFenceEvent(transitionEvent, poiId, policyType, policyResult);
      this.sendFenceNotification(geofenceId, transitionEvent, poiId, policyType);
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to handle fence event: ${err.message}`);
    }
  }

  onDestroy(): void {
    console.info('MyFenceExtensionAbility onDestroy');
  }

  private handleFenceEvent(
    event: geoLocationManager.GeofenceTransitionEvent,
    poiId: string,
    policyType: string,
    policyResult: string
  ): void {
    switch (event) {
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
        console.info('Enter fence event');
        this.onEnterFence(poiId, policyType, policyResult);
        break;
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
        console.info('Exit fence event');
        this.onExitFence(poiId, policyType, policyResult);
        break;
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
        console.info('Dwell fence event');
        this.onDwellFence(poiId, policyType, policyResult);
        break;
      default:
        console.warn('Unknown fence event');
        break;
    }
  }

  private onEnterFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Enter fence: poiId=${poiId}, policyType=${policyType}`);
  }

  private onExitFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Exit fence: poiId=${poiId}, policyType=${policyType}`);
  }

  private onDwellFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Dwell fence: poiId=${poiId}, policyType=${policyType}`);
  }

  private sendFenceNotification(
    geofenceId: number,
    event: geoLocationManager.GeofenceTransitionEvent,
    poiId: string,
    policyType: string
  ): void {
    try {
      const wantAgentInfo: wantAgent.WantAgentInfo = {
        wants: [
          {
            bundleName: 'com.example.myapp',
            abilityName: 'EntryAbility',
            parameters: {
              'geofenceId': geofenceId,
              'transitionEvent': event,
              'poiId': poiId
            }
          } as Want
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 100
      };

      wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj) => {
        const eventText = this.getEventText(event);
        const notificationRequest: notificationManager.NotificationRequest = {
          id: geofenceId,
          content: {
            notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
            normal: {
              title: '围栏通知',
              text: `围栏ID: ${poiId}, 事件: ${eventText}, 策略类型: ${policyType}`
            }
          },
          notificationSlotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
          wantAgent: wantAgentObj
        };

        notificationManager.publish(notificationRequest).then(() => {
          console.info('Notification published successfully');
        }).catch((publishErr: BusinessError) => {
          console.error(`Failed to publish notification: ${publishErr.message}`);
        });
      }).catch((wantAgentErr: BusinessError) => {
        console.error(`Failed to get wantAgent: ${wantAgentErr.message}`);
      });
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to send fence notification: ${err.message}`);
    }
  }

  private getEventText(event: geoLocationManager.GeofenceTransitionEvent): string {
    switch (event) {
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
        return '进入围栏';
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
        return '退出围栏';
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
        return '停留围栏';
      default:
        return '未知事件';
    }
  }
}
