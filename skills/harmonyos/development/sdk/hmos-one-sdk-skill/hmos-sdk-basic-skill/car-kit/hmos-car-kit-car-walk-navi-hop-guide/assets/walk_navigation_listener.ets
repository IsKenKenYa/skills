import { navigationInfoMgr } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'WalkNavigationListener';
const DOMAIN = 0x0000;

export class WalkNavigationListener implements navigationInfoMgr.SystemNavigationListener {
  onQueryNavigationInfo(
    query: navigationInfoMgr.QueryType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, `Query navigation info: query=${query}`);
    
    // 返回导航信息给系统
    return new Promise(resolve => {
      try {
        let navigationStatus: navigationInfoMgr.NavigationStatus;
        let navigationMetadata: navigationInfoMgr.NavigationMetadata;
        
        if (query === navigationInfoMgr.QueryType.NAVIGATION_STATUS) {
          navigationStatus = this.getCurrentNavigationStatus();
          resolve({
            code: 0,
            message: 'query navigation status success',
            data: { navigationStatus }
          });
        } else if (query === navigationInfoMgr.QueryType.NAVIGATION_METADATA) {
          navigationMetadata = this.getCurrentNavigationMetadata();
          resolve({
            code: 0,
            message: 'query navigation metadata success',
            data: { navigationMetadata }
          });
        } else {
          resolve({
            code: 1005,
            message: 'unsupported query type',
            data: args
          });
        }
      } catch (error) {
        hilog.error(DOMAIN, TAG, `Query navigation info failed: ${error}`);
        resolve({
          code: 1006,
          message: 'query failed',
          data: args
        });
      }
    });
  }

  onReceiveNavigationCmd(
    command: navigationInfoMgr.CommandType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, `Receive navigation command: command=${command}`);
    
    if (command === navigationInfoMgr.CommandType.START_NAVIGATION) {
      return this.handleStartNavigation(args);
    } else if (command === navigationInfoMgr.CommandType.STOP_NAVIGATION) {
      return this.handleStopNavigation(args);
    } else {
      return new Promise(resolve => {
        resolve({
          code: 1007,
          message: `unsupported command: ${command}`,
          data: args
        });
      });
    }
  }

  private handleStartNavigation(
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    return new Promise(resolve => {
      try {
        if (!args || args === null) {
          hilog.error(DOMAIN, TAG, 'Navigation args is null or undefined');
          resolve({
            code: 1008,
            message: 'navigation args is empty',
            data: {}
          });
          return;
        }

        // 获取导航类型
        let naviType = args['naviType'] as navigationInfoMgr.NaviType;
        hilog.info(DOMAIN, TAG, `Navigation type: ${naviType}`);
        
        if (naviType !== navigationInfoMgr.NaviType.WALKING) {
          hilog.warn(DOMAIN, TAG, `Unsupported navigation type: ${naviType}, only WALKING supported`);
          resolve({
            code: 1003,
            message: `unsupported navigation type: ${naviType}, only WALKING supported`,
            data: args
          });
          return;
        }

        let destPoi = args['destPoi'] as string;
        // 获取目的地名
        let destName = args['destName'] as string;
        
        if (!destPoi || destPoi.length === 0) {
          hilog.error(DOMAIN, TAG, 'Destination POI is empty');
          resolve({
            code: 1001,
            message: 'destination poi is empty',
            data: args
          });
          return;
        }

        let poiParts = destPoi.split(',');
        if (poiParts.length !== 2) {
          hilog.error(DOMAIN, TAG, `Invalid destPoi format: ${destPoi}`);
          resolve({
            code: 1009,
            message: 'invalid destPoi format, expected "latitude,longitude"',
            data: args
          });
          return;
        }

        // 获取目的地纬度
        let destLatitudeStr = poiParts[0];
        // 获取目的地经度
        let destLongitudeStr = poiParts[1];
        
        let destLatitude = parseFloat(destLatitudeStr);
        let destLongitude = parseFloat(destLongitudeStr);
        
        if (isNaN(destLatitude) || isNaN(destLongitude)) {
          hilog.error(DOMAIN, TAG, `Invalid latitude or longitude: lat=${destLatitudeStr}, lon=${destLongitudeStr}`);
          resolve({
            code: 1010,
            message: 'invalid latitude or longitude value',
            data: args
          });
          return;
        }

        if (destLatitude < -90 || destLatitude > 90) {
          hilog.error(DOMAIN, TAG, `Latitude out of range: ${destLatitude}`);
          resolve({
            code: 1011,
            message: `latitude out of range [-90, 90]: ${destLatitude}`,
            data: args
          });
          return;
        }

        if (destLongitude < -180 || destLongitude > 180) {
          hilog.error(DOMAIN, TAG, `Longitude out of range: ${destLongitude}`);
          resolve({
            code: 1012,
            message: `longitude out of range [-180, 180]: ${destLongitude}`,
            data: args
          });
          return;
        }

        this.startWalkingNavigation(destName, destLatitude, destLongitude);
        
        hilog.info(DOMAIN, TAG, 
          `Walking navigation started successfully: name=${destName}, lat=${destLatitude}, lon=${destLongitude}`);
        
        resolve({
          code: 0,
          message: 'walking navigation started successfully',
          data: {
            destName,
            destLatitude,
            destLongitude,
            naviType
          }
        });
      } catch (error) {
        hilog.error(DOMAIN, TAG, `Handle start navigation error: ${error}`);
        resolve({
          code: 1004,
          message: `navigation start failed: ${error}`,
          data: args
        });
      }
    });
  }

  private handleStopNavigation(
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, 'Stop navigation command received');
    
    return new Promise(resolve => {
      this.stopWalkingNavigation();
      
      resolve({
        code: 0,
        message: 'navigation stopped successfully',
        data: args
      });
    });
  }

  private startWalkingNavigation(
    destName: string,
    latitude: number,
    longitude: number
  ): void {
    hilog.info(DOMAIN, TAG, 
      `Starting walking navigation to destination: ${destName} (${latitude}, ${longitude})`);
    
  }

  private stopWalkingNavigation(): void {
    hilog.info(DOMAIN, TAG, 'Stopping walking navigation');
    
  }

  private getCurrentNavigationStatus(): navigationInfoMgr.NavigationStatus {
    return {
      status: navigationInfoMgr.MapStatus.NAVIGATION,
      naviType: navigationInfoMgr.NaviType.WALKING,
      destLocation: {
        name: '',
        coordType: navigationInfoMgr.LocationCoordType.GCJ02,
        longitude: 0,
        latitude: 0,
        altitude: 0
      },
      passPoint: [],
      routeIndex: 0,
      routePreference: [],
      theme: navigationInfoMgr.ThemeType.LIGHT,
      customData: ''
    };
  }

  private getCurrentNavigationMetadata(): navigationInfoMgr.NavigationMetadata {
    return {
      naviTurnMode: 0,
      segmentLeftDis: 0,
      currentRoadName: '',
      nextRoadName: '',
      intersectionView: '',
      viewWidth: 0,
      viewHeight: 0,
      trafficLane: '',
      cameraSpeedLimitValid: false,
      cameraSpeedLimit: 0,
      naviSpeedLimitValid: false,
      naviSpeedLimit: 0,
      currentSpeed: 0,
      naviBearing: 0,
      totalLeftDis: 0,
      remainingTime: 0
    };
  }
}

export class WalkNavigationManager {
  private navInfoController: navigationInfoMgr.NavigationController | null = null;
  private listener: WalkNavigationListener | null = null;
  private isRegistered: boolean = false;

  registerListener(): boolean {
    if (this.isRegistered) {
      hilog.warn(DOMAIN, TAG, 'Listener already registered');
      return true;
    }

    try {
      // 获取NavigationController实例
      this.navInfoController = navigationInfoMgr.getNavigationController();
      this.listener = new WalkNavigationListener();
      // 注册监听系统导航信息和指令
      this.navInfoController.registerSystemNavigationListener(this.listener);
      
      this.isRegistered = true;
      hilog.info(DOMAIN, TAG, 'Walk navigation listener registered successfully');
      return true;
    } catch (error) {
      let errorCode = error?.code;
      hilog.error(DOMAIN, TAG, 
        `Register listener failed, error code: ${errorCode}, message: ${error?.message}`);
      
      this.handleRegisterError(errorCode);
      return false;
    }
  }

  unregisterListener(): boolean {
    if (!this.isRegistered) {
      hilog.warn(DOMAIN, TAG, 'Listener not registered, no need to unregister');
      return true;
    }

    try {
      if (this.navInfoController) {
        // 取消注册监听系统导航信息和指令
        this.navInfoController.unregisterSystemNavigationListener();
        
        this.isRegistered = false;
        this.navInfoController = null;
        this.listener = null;
        
        hilog.info(DOMAIN, TAG, 'Walk navigation listener unregistered successfully');
        return true;
      } else {
        hilog.warn(DOMAIN, TAG, 'Navigation controller is null, cannot unregister');
        return false;
      }
    } catch (error) {
      let errorCode = error?.code;
      hilog.error(DOMAIN, TAG, 
        `Unregister listener failed, error code: ${errorCode}, message: ${error?.message}`);
      return false;
    }
  }

  isListenerRegistered(): boolean {
    return this.isRegistered;
  }

  private handleRegisterError(errorCode: number): void {
    switch (errorCode) {
      case 201:
        hilog.error(DOMAIN, TAG, 
          'Permission denied. Please grant ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO');
        break;
      case 801:
        hilog.error(DOMAIN, TAG, 
          'Capability not supported. Walk navigation hop requires Phone device');
        break;
      case 1003810001:
        hilog.error(DOMAIN, TAG, 
          'Invalid parameter. Check SystemNavigationListener implementation');
        break;
      default:
        hilog.error(DOMAIN, TAG, `Unknown error: ${errorCode}`);
    }
  }
}

let walkNavigationManager: WalkNavigationManager | null = null;

export function initWalkNavigationManager(): WalkNavigationManager {
  if (!walkNavigationManager) {
    walkNavigationManager = new WalkNavigationManager();
  }
  return walkNavigationManager;
}

export function getWalkNavigationManager(): WalkNavigationManager | null {
  return walkNavigationManager;
}