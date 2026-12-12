import { navigationInfoMgr, smartMobilityCommon } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'CarNaviHop';
const DOMAIN = 0x0000;

class SystemNavigationListenerImpl implements navigationInfoMgr.SystemNavigationListener {
  onQueryNavigationInfo(
    query: navigationInfoMgr.QueryType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, `Query navigation info: ${query}`);
    
    // 返回导航信息给系统
    return new Promise(resolve => {
      let result: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'Query success',
        data: args
      };
      
      if (query === navigationInfoMgr.QueryType.NAVIGATION_STATUS) {
        result.data = { 
          status: 'NAVIGATION',
          timestamp: Date.now()
        };
      } else if (query === navigationInfoMgr.QueryType.NAVIGATION_METADATA) {
        result.data = {
          metadata: 'current navigation metadata'
        };
      }
      
      resolve(result);
    });
  }
  
  onReceiveNavigationCmd(
    command: navigationInfoMgr.CommandType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, `Receive navigation command: ${command}`);
    
    // 接收并处理系统导航指令
    return new Promise(resolve => {
      let result: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'Command executed',
        data: args
      };
      
      // 处理导航指令
      switch (command) {
        case navigationInfoMgr.CommandType.START_NAVIGATION:
          // 处理发起导航指令
          hilog.info(DOMAIN, TAG, 'Starting navigation');
          const destLocation = args['destLocation'] as navigationInfoMgr.Location;
          if (destLocation) {
            hilog.info(DOMAIN, TAG, 
              `Destination: ${destLocation.name}, lat: ${destLocation.latitude}, lon: ${destLocation.longitude}`);
          }
          break;
          
        case navigationInfoMgr.CommandType.STOP_NAVIGATION:
          // 处理停止导航指令
          hilog.info(DOMAIN, TAG, 'Stopping navigation');
          break;
          
        case navigationInfoMgr.CommandType.GO_HOME:
          hilog.info(DOMAIN, TAG, 'Navigating to home');
          break;
          
        case navigationInfoMgr.CommandType.GO_TO_COMPANY:
          hilog.info(DOMAIN, TAG, 'Navigating to company');
          break;
          
        case navigationInfoMgr.CommandType.SEARCH_POI:
          // 处理POI搜索指令（5.1.0(18)新增）
          hilog.info(DOMAIN, TAG, 'Searching POI');
          const address = args['address'] as string;
          if (address) {
            hilog.info(DOMAIN, TAG, `Search address: ${address}`);
          }
          break;
          
        case navigationInfoMgr.CommandType.START_MAP_LAYER:
          hilog.info(DOMAIN, TAG, 'Starting map layer');
          break;
          
        case navigationInfoMgr.CommandType.STOP_MAP_LAYER:
          hilog.info(DOMAIN, TAG, 'Stopping map layer');
          break;
          
        case navigationInfoMgr.CommandType.CHANGE_THEME:
          hilog.info(DOMAIN, TAG, 'Changing theme');
          break;
          
        default:
          hilog.info(DOMAIN, TAG, `Unknown command: ${command}`);
      }
      
      resolve(result);
    });
  }
}

let smartMobilityCallback: (event: smartMobilityCommon.SmartMobilityEvent) => void;

export class CarNaviHopManager {
  private navInfoController: navigationInfoMgr.NavigationController | null = null;
  private awareness: smartMobilityCommon.SmartMobilityAwareness | null = null;
  private isListeningRegistered: boolean = false;
  private isEventRegistered: boolean = false;
  
  async initialize(): Promise<void> {
    try {
      // 获取NavigationController实例
      this.navInfoController = navigationInfoMgr.getNavigationController();
      hilog.info(DOMAIN, TAG, 'NavigationController initialized');
      
      // 获取SmartMobilityAwareness实例
      this.awareness = smartMobilityCommon.getSmartMobilityAwareness();
      hilog.info(DOMAIN, TAG, 'SmartMobilityAwareness initialized');
      
      await this.registerListeners();
    } catch (e) {
      hilog.error(DOMAIN, TAG, `Initialize failed, error code: ${e?.code}`);
      throw e;
    }
  }
  
  async registerListeners(): Promise<void> {
    if (!this.navInfoController) {
      hilog.error(DOMAIN, TAG, 'NavigationController not initialized');
      return;
    }
    
    try {
      const listener = new SystemNavigationListenerImpl();
      // 注册监听系统导航信息和指令
      this.navInfoController.registerSystemNavigationListener(listener);
      this.isListeningRegistered = true;
      hilog.info(DOMAIN, TAG, 'System navigation listener registered');
    } catch (e) {
      hilog.error(DOMAIN, TAG, 
        `Register system navigation listener failed, error code: ${e?.code}`);
      throw e;
    }
    
    if (!this.awareness) {
      hilog.error(DOMAIN, TAG, 'SmartMobilityAwareness not initialized');
      return;
    }
    
    try {
      // 业务类型
      const types: smartMobilityCommon.SmartMobilityType[] = 
        [smartMobilityCommon.SmartMobilityType.CAR_HOP];
      
      // 智慧出行业务的事件回调函数
      smartMobilityCallback = (event: smartMobilityCommon.SmartMobilityEvent) => {
        hilog.info(DOMAIN, TAG, 
          `Received smart mobility event: ${JSON.stringify(event)}`);
        
        if (event.eventName === 'hopSucceeded' && 
            event.type === smartMobilityCommon.SmartMobilityType.CAR_HOP) {
          // 处理流转成功事件
          hilog.info(DOMAIN, TAG, 'Navigation hop succeeded');
          this.handleHopSucceeded(event);
        }
      };
      
      // 注册智慧出行业务的事件监听
      this.awareness.on('smartMobilityEvent', types, smartMobilityCallback);
      this.isEventRegistered = true;
      hilog.info(DOMAIN, TAG, 'Smart mobility event listener registered');
    } catch (e) {
      hilog.error(DOMAIN, TAG, 
        `Register smart mobility event listener failed, error code: ${e?.code}`);
      throw e;
    }
  }
  
  handleHopSucceeded(event: smartMobilityCommon.SmartMobilityEvent): void {
    hilog.info(DOMAIN, TAG, 'Processing hop succeeded event');
    
    const eventData = event.data;
    if (eventData) {
      const timestamp = eventData['timestamp'];
      const targetDevice = eventData['targetDevice'];
      hilog.info(DOMAIN, TAG, 
        `Hop time: ${timestamp}, target: ${targetDevice}`);
    }
  }
  
  updateNavigationStatus(
    destName: string,
    destLongitude: number,
    destLatitude: number,
    naviType: navigationInfoMgr.NaviType = navigationInfoMgr.NaviType.DRIVING,
    passPoints?: Array<{
      name: string;
      longitude: number;
      latitude: number;
      coordType?: navigationInfoMgr.LocationCoordType;
    }>
  ): void {
    if (!this.navInfoController) {
      hilog.error(DOMAIN, TAG, 'NavigationController not initialized');
      return;
    }
    
    // 设置目的地
    const destLocation: navigationInfoMgr.Location = {
      name: destName,
      coordType: navigationInfoMgr.LocationCoordType.GCJ02,
      longitude: destLongitude,
      latitude: destLatitude,
      altitude: 0
    };
    
    // 设置途经点（可选）
    let passPointLocations: navigationInfoMgr.Location[] = [];
    if (passPoints && passPoints.length > 0) {
      passPointLocations = passPoints.map(point => ({
        name: point.name,
        coordType: point.coordType || navigationInfoMgr.LocationCoordType.GCJ02,
        longitude: point.longitude,
        latitude: point.latitude,
        altitude: 0
      }));
    }
    
    // 设置导航状态属性
    const navigationStatus: navigationInfoMgr.NavigationStatus = {
      status: navigationInfoMgr.MapStatus.NAVIGATION,
      naviType: naviType,
      destLocation: destLocation,
      passPoint: passPointLocations,
      routeIndex: 0,
      customData: JSON.stringify({ 
        timestamp: Date.now(),
        source: 'phone_navigation'
      }),
      routePreference: [
        navigationInfoMgr.RoutePreference.TIME_FIRST,
        navigationInfoMgr.RoutePreference.MAIN_ROAD_FIRST
      ],
      theme: navigationInfoMgr.ThemeType.LIGHT
    };
    
    try {
      this.navInfoController.updateNavigationStatus(navigationStatus);
      hilog.info(DOMAIN, TAG, 
        `Navigation status updated: dest=${destName}, lat=${destLatitude}, lon=${destLongitude}`);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 
        `Update navigation status failed, error code: ${e?.code}`);
      throw e;
    }
  }
  
  setRouteMode(status: navigationInfoMgr.MapStatus): void {
    if (!this.navInfoController) {
      hilog.error(DOMAIN, TAG, 'NavigationController not initialized');
      return;
    }
    
    const idleStatus: navigationInfoMgr.NavigationStatus = {
      status: status,
      naviType: navigationInfoMgr.NaviType.DRIVING,
      destLocation: {
        name: '',
        coordType: navigationInfoMgr.LocationCoordType.GCJ02,
        longitude: 0,
        latitude: 0,
        altitude: 0
      },
      passPoint: [],
      routeIndex: 0,
      customData: '',
      routePreference: [],
      theme: navigationInfoMgr.ThemeType.LIGHT
    };
    
    try {
      this.navInfoController.updateNavigationStatus(idleStatus);
      hilog.info(DOMAIN, TAG, `Map status changed to: ${status}`);
    } catch (e) {
      hilog.error(DOMAIN, TAG, 
        `Set route mode failed, error code: ${e?.code}`);
    }
  }
  
  async unregisterListeners(): Promise<void> {
    if (this.isListeningRegistered && this.navInfoController) {
      try {
        // 取消注册监听系统导航信息和指令
        this.navInfoController.unregisterSystemNavigationListener();
        this.isListeningRegistered = false;
        hilog.info(DOMAIN, TAG, 'System navigation listener unregistered');
      } catch (e) {
        hilog.error(DOMAIN, TAG, 
          `Unregister system navigation listener failed, error code: ${e?.code}`);
      }
    }
    
    if (this.isEventRegistered && this.awareness) {
      try {
        // 业务类型
        const types: smartMobilityCommon.SmartMobilityType[] = 
          [smartMobilityCommon.SmartMobilityType.CAR_HOP];
        
        if (smartMobilityCallback) {
          // 解注册智慧出行业务的事件监听，callback为步骤4中定义的callback
          this.awareness.off('smartMobilityEvent', types, smartMobilityCallback);
        } else {
          // 解注册智慧出行业务的事件监听
          this.awareness.off('smartMobilityEvent', types);
        }
        
        this.isEventRegistered = false;
        hilog.info(DOMAIN, TAG, 'Smart mobility event listener unregistered');
      } catch (e) {
        hilog.error(DOMAIN, TAG, 
          `Unregister smart mobility event listener failed, error code: ${e?.code}`);
      }
    }
  }
  
  async cleanup(): Promise<void> {
    await this.unregisterListeners();
    this.navInfoController = null;
    this.awareness = null;
    hilog.info(DOMAIN, TAG, 'CarNaviHopManager cleaned up');
  }
}

export function createCarNaviHopManager(): CarNaviHopManager {
  return new CarNaviHopManager();
}