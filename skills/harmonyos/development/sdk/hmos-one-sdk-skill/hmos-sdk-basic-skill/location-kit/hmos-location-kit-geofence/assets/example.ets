/**
 * 端侧GNSS地理围栏完整示例代码
 * 
 * 功能：创建、监听和删除GNSS地理围栏
 * API版本：API 12+
 * 权限：ohos.permission.LOCATION, ohos.permission.APPROXIMATELY_LOCATION
 */

import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';

/**
 * 地理围栏管理类
 */
export class GeofenceManager {
  private fenceIdMap: Map<number, GeofenceConfig> = new Map();
  
  /**
   * 创建并添加GNSS地理围栏
   * @param config 围栏配置
   * @returns Promise<number> 围栏ID
   */
  async addGeofence(config: GeofenceConfig): Promise<number> {
    try {
      // 1. 创建围栏配置对象
      const geofence: geoLocationManager.Geofence = {
        latitude: config.latitude,
        longitude: config.longitude,
        radius: config.radius,
        expiration: config.expiration
      };
      
      // 2. 指定监听的围栏事件类型
      const transitionStatusList: Array<geoLocationManager.GeofenceTransitionEvent> = [
        geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER,
        geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT,
      ];
      
      // 3. 创建围栏事件通知对象
      const notificationRequestList = this.createNotificationRequests(transitionStatusList);
      
      // 4. 构造围栏请求对象
      const gnssGeofenceRequest: geoLocationManager.GnssGeofenceRequest = {
        geofence: geofence,
        monitorTransitionEvents: transitionStatusList,
        notifications: notificationRequestList,
        geofenceTransitionCallback: (err: BusinessError, transition: geoLocationManager.GeofenceTransition) => {
          this.handleGeofenceTransition(err, transition);
        }
      };
      
      // 5. 添加围栏
      const fenceId = await geoLocationManager.addGnssGeofence(gnssGeofenceRequest);
      
      // 6. 保存围栏ID和配置
      this.fenceIdMap.set(fenceId, config);
      
      console.info(`Geofence added successfully, ID: ${fenceId}`);
      return fenceId;
      
    } catch (error) {
      const err = error as BusinessError;
      this.handleAddGeofenceError(err);
      // ArkTS约束：禁止throw接口类型值(arkts-limited-throw)，用Promise.reject传递错误
      return Promise.reject(err);
    }
  }
  
  /**
   * 删除地理围栏
   * @param fenceId 围栏ID
   */
  async removeGeofence(fenceId: number): Promise<void> {
    try {
      await geoLocationManager.removeGnssGeofence(fenceId);
      
      // 从映射中移除围栏记录
      this.fenceIdMap.delete(fenceId);
      
      console.info(`Geofence removed successfully, ID: ${fenceId}`);
      
    } catch (error) {
      const err = error as BusinessError;
      this.handleRemoveGeofenceError(err);
      // ArkTS约束：禁止throw接口类型值(arkts-limited-throw)，用Promise.reject传递错误
      return Promise.reject(err);
    }
  }
  
  /**
   * 获取所有围栏ID列表
   */
  getAllFenceIds(): number[] {
    return Array.from(this.fenceIdMap.keys());
  }
  
  /**
   * 获取围栏配置
   * @param fenceId 围栏ID
   */
  getGeofenceConfig(fenceId: number): GeofenceConfig | undefined {
    return this.fenceIdMap.get(fenceId);
  }
  
  /**
   * 创建围栏事件通知对象
   * @param transitionStatusList 监听事件列表
   * @returns 通知对象数组
   */
  private createNotificationRequests(
    transitionStatusList: Array<geoLocationManager.GeofenceTransitionEvent>
  ): Array<notificationManager.NotificationRequest> {
    const notificationRequestList: Array<notificationManager.NotificationRequest> = [];
    
    transitionStatusList.forEach((event, index) => {
      let text: string;
      switch (event) {
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
          text = "围栏进入";
          break;
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
          text = "围栏退出";
          break;
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
          text = "围栏徘徊";
          break;
        default:
          text = "围栏事件";
      }
      
      const notificationRequest: notificationManager.NotificationRequest = {
        id: index + 1,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: "地理围栏通知",
            text: text,
            additionalText: ""
          }
        }
      };
      
      notificationRequestList.push(notificationRequest);
    });
    
    return notificationRequestList;
  }
  
  /**
   * 处理围栏事件回调
   * @param err 错误信息
   * @param transition 围栏事件信息
   */
  private handleGeofenceTransition(
    err: BusinessError, 
    transition: geoLocationManager.GeofenceTransition
  ): void {
    if (err) {
      console.error(`Geofence transition callback error: ${JSON.stringify(err)}`);
      return;
    }
    
    if (transition) {
      console.info(`Geofence transition: ${JSON.stringify(transition)}`);
      
      const config = this.fenceIdMap.get(transition.geofenceId);
      
      switch (transition.transitionEvent) {
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
          this.onGeofenceEnter(transition.geofenceId, config);
          break;
          
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
          this.onGeofenceExit(transition.geofenceId, config);
          break;
          
        case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
          this.onGeofenceDwell(transition.geofenceId, config);
          break;
          
        default:
          console.warn(`Unknown geofence event: ${transition.transitionEvent}`);
      }
    }
  }
  
  /**
   * 进入围栏事件处理
   * @param fenceId 围栏ID
   * @param config 围栏配置
   */
  private onGeofenceEnter(fenceId: number, config?: GeofenceConfig): void {
    console.info(`Entered geofence ${fenceId}`);
    if (config) {
      console.info(`Geofence location: lat=${config.latitude}, lon=${config.longitude}, radius=${config.radius}m`);
    }
    // 执行进入围栏的业务逻辑
  }
  
  /**
   * 退出围栏事件处理
   * @param fenceId 围栏ID
   * @param config 围栏配置
   */
  private onGeofenceExit(fenceId: number, config?: GeofenceConfig): void {
    console.info(`Exited geofence ${fenceId}`);
    // 执行退出围栏的业务逻辑
  }
  
  /**
   * 徘徊事件处理
   * @param fenceId 围栏ID
   * @param config 围栏配置
   */
  private onGeofenceDwell(fenceId: number, config?: GeofenceConfig): void {
    console.info(`Dwelling in geofence ${fenceId}`);
    // 执行徘徊事件的业务逻辑（在围栏内持续超过10秒）
  }
  
  /**
   * 处理添加围栏错误
   * @param err 错误对象
   */
  private handleAddGeofenceError(err: BusinessError): void {
    console.error(`Add geofence failed: code=${err.code}, message=${err.message}`);
    
    switch (err.code) {
      case 201:
        console.error("Permission verification failed. Please apply for LOCATION and APPROXIMATELY_LOCATION permissions.");
        break;
        
      case 401:
        console.error("Parameter error. Check geofence parameters.");
        break;
        
      case 801:
        console.error("Capability not supported. Device does not support GNSS geofence feature.");
        break;
        
      case 3301000:
        console.error("Location service unavailable. Please retry.");
        break;
        
      case 3301100:
        console.error("Location switch is off. Please turn on location switch.");
        break;
        
      case 3301601:
        console.error("Number of geofences exceeds maximum (1000). Please delete excess geofences first.");
        break;
        
      default:
        console.error(`Unknown error: ${err.code}`);
    }
  }
  
  /**
   * 处理删除围栏错误
   * @param err 错误对象
   */
  private handleRemoveGeofenceError(err: BusinessError): void {
    console.error(`Remove geofence failed: code=${err.code}, message=${err.message}`);
    
    switch (err.code) {
      case 201:
        console.error("Permission verification failed.");
        break;
        
      case 401:
        console.error("Parameter error. Check geofenceId parameter.");
        break;
        
      case 801:
        console.error("Capability not supported.");
        break;
        
      case 3301000:
        console.error("Location service unavailable.");
        break;
        
      case 3301602:
        console.error("Failed to delete geofence due to incorrect ID.");
        break;
        
      default:
        console.error(`Unknown error: ${err.code}`);
    }
  }
}

/**
 * 围栏配置接口
 */
export interface GeofenceConfig {
  latitude: number;      // 纬度：-90到90
  longitude: number;     // 经度：-180到180
  radius: number;        // 半径：大于0米
  expiration: number;    // 存活时间：大于0毫秒
}

/**
 * 使用示例
 */
async function geofenceExample() {
  const geofenceManager = new GeofenceManager();
  
  try {
    // 创建围栏配置：企业周围的区域围栏
    const config: GeofenceConfig = {
      latitude: 34.12,       // 企业位置纬度
      longitude: 124.11,     // 企业位置经度
      radius: 10000.0,       // 围栏半径10公里
      expiration: 10000.0    // 围栏存活时间10秒（示例）
    };
    
    // 添加围栏
    const fenceId = await geofenceManager.addGeofence(config);
    console.info(`Geofence created, ID: ${fenceId}`);
    
    // 查询所有围栏
    const allFenceIds = geofenceManager.getAllFenceIds();
    console.info(`Total geofences: ${allFenceIds.length}`);
    
    // 获取围栏配置
    const fenceConfig = geofenceManager.getGeofenceConfig(fenceId);
    if (fenceConfig) {
      console.info(`Fence ${fenceId} config: lat=${fenceConfig.latitude}, lon=${fenceConfig.longitude}`);
    }
    
    // 一段时间后删除围栏
    setTimeout(async () => {
      await geofenceManager.removeGeofence(fenceId);
      console.info(`Geofence ${fenceId} removed`);
    }, 15000);
    
  } catch (error) {
    console.error(`Geofence example failed: ${JSON.stringify(error)}`);
  }
}

// 调用示例
geofenceExample();