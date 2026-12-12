import { navigationInfoMgr, smartMobilityCommon } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { abilityAccessCtrl, common } from '@kit.AbilityKit';

const TAG = 'NavigationHop';
const LOG_DOMAIN = 0x0000;

export class NavigationHopManager {
  private navController: navigationInfoMgr.NavigationController | null = null;
  private awareness: smartMobilityCommon.SmartMobilityAwareness | null = null;
  private smartMobilityCallback: (event: smartMobilityCommon.SmartMobilityEvent) => void;
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
    this.smartMobilityCallback = this.handleSmartMobilityEvent.bind(this);
  }

  async initialize(): Promise<void> {
    try {
      await this.checkPermissions();
      // 获取NavigationController实例
      this.navController = navigationInfoMgr.getNavigationController();
      // 获取SmartMobilityAwareness实例
      this.awareness = smartMobilityCommon.getSmartMobilityAwareness();
      this.registerNavigationListener();
      this.registerSmartMobilityEvent();
      hilog.info(LOG_DOMAIN, TAG, 'NavigationHopManager initialized successfully');
    } catch (error) {
      hilog.error(LOG_DOMAIN, TAG, `Initialize failed: ${error?.code}`);
      throw error;
    }
  }

  private async checkPermissions(): Promise<void> {
    const permissions = [
      'ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO',
      'ohos.permission.ACCESS_CAR_DISTRIBUTED_ENGINE'
    ];

    const atManager = abilityAccessCtrl.createAtManager();
    for (const permission of permissions) {
      const grantStatus = await atManager.checkAccessToken(
        this.context.applicationInfo.accessTokenId,
        permission
      );
      if (grantStatus !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
        hilog.warn(LOG_DOMAIN, TAG, `Permission ${permission} not granted`);
      }
    }
  }

  private registerNavigationListener(): void {
    const listener = new NavigationListenerImpl();
    try {
      if (this.navController) {
        // 注册监听系统导航信息和指令
        this.navController.registerSystemNavigationListener(listener);
        hilog.info(LOG_DOMAIN, TAG, 'Navigation listener registered');
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, TAG, `Register navigation listener failed: ${error?.code}`);
    }
  }

  private registerSmartMobilityEvent(): void {
    try {
      if (this.awareness) {
        // 业务类型
        const types: smartMobilityCommon.SmartMobilityType[] = [
          smartMobilityCommon.SmartMobilityType.CAR_HOP
        ];
        // 注册智慧出行业务的事件监听
        this.awareness.on('smartMobilityEvent', types, this.smartMobilityCallback);
        hilog.info(LOG_DOMAIN, TAG, 'Smart mobility event listener registered');
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, TAG, `Register smart mobility event failed: ${error?.code}`);
    }
  }

  // 智慧出行业务的事件回调函数
  private handleSmartMobilityEvent(event: smartMobilityCommon.SmartMobilityEvent): void {
    hilog.info(LOG_DOMAIN, TAG, `Received smart mobility event: ${JSON.stringify(event)}`);

    if (event.eventName === 'hopSucceeded' && 
        event.type === smartMobilityCommon.SmartMobilityType.CAR_HOP) {
      // 处理流转成功事件
      hilog.info(LOG_DOMAIN, TAG, 'Navigation hop succeeded, handle business logic');
      this.handleHopSuccess();
    }
  }

  private handleHopSuccess(): void {
    hilog.info(LOG_DOMAIN, TAG, 'Navigation data transferred to car successfully');
  }

  updateNavigationStatus(
    status: navigationInfoMgr.MapStatus,
    naviType: navigationInfoMgr.NaviType,
    destLocation: navigationInfoMgr.Location,
    passPoints?: navigationInfoMgr.Location[],
    routeIndex?: number,
    routePreference?: navigationInfoMgr.RoutePreference[],
    theme?: navigationInfoMgr.ThemeType
  ): void {
    // 设置导航状态属性
    const navigationStatus: navigationInfoMgr.NavigationStatus = {
      status: status,
      naviType: naviType,
      destLocation: destLocation,
      passPoint: passPoints || [],
      routeIndex: routeIndex || 0,
      customData: '',
      routePreference: routePreference || [navigationInfoMgr.RoutePreference.TIME_FIRST],
      theme: theme || navigationInfoMgr.ThemeType.LIGHT
    };

    try {
      if (this.navController) {
        this.navController.updateNavigationStatus(navigationStatus);
        hilog.info(LOG_DOMAIN, TAG, 'Navigation status updated successfully');
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, TAG, `Update navigation status failed: ${error?.code}`);
    }
  }

  cleanup(): void {
    try {
      if (this.navController) {
        // 取消注册监听系统导航信息和指令
        this.navController.unregisterSystemNavigationListener();
        hilog.info(LOG_DOMAIN, TAG, 'Navigation listener unregistered');
      }

      if (this.awareness) {
        // 业务类型
        const types: smartMobilityCommon.SmartMobilityType[] = [
          smartMobilityCommon.SmartMobilityType.CAR_HOP
        ];
        // 解注册智慧出行业务的事件监听
        this.awareness.off('smartMobilityEvent', types);
        hilog.info(LOG_DOMAIN, TAG, 'Smart mobility event unregistered');
      }

      hilog.info(LOG_DOMAIN, TAG, 'Cleanup completed successfully');
    } catch (error) {
      hilog.error(LOG_DOMAIN, TAG, `Cleanup failed: ${error?.code}`);
    }
  }
}

class NavigationListenerImpl implements navigationInfoMgr.SystemNavigationListener {
  onQueryNavigationInfo(
    query: navigationInfoMgr.QueryType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(LOG_DOMAIN, TAG, `Received query: ${query}`);

    // 返回导航信息给系统
    return new Promise(resolve => {
      const result: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'Query handled successfully',
        data: args
      };
      resolve(result);
    });
  }

  onReceiveNavigationCmd(
    command: navigationInfoMgr.CommandType,
    args: Record<string, Object>
  ): Promise<navigationInfoMgr.ResultData> {
    hilog.info(LOG_DOMAIN, TAG, `Received command: ${command}`);

    // 接收并处理系统导航指令
    return new Promise(resolve => {
      this.handleNavigationCommand(command, args);
      
      const result: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'Command executed successfully',
        data: args
      };
      resolve(result);
    });
  }

  private handleNavigationCommand(
    command: navigationInfoMgr.CommandType,
    args: Record<string, Object>
  ): void {
    // 处理导航指令
    switch (command) {
      case navigationInfoMgr.CommandType.STOP_NAVIGATION:
        // 处理停止导航指令
        hilog.info(LOG_DOMAIN, TAG, 'Handle stop navigation command');
        break;
      case navigationInfoMgr CommandType.START_NAVIGATION:
        // 处理发起导航指令
        hilog.info(LOG_DOMAIN, TAG, 'Handle start navigation command');
        break;
      case navigationInfoMgr.CommandType.GO_HOME:
        hilog.info(LOG_DOMAIN, TAG, 'Handle go home command');
        break;
      case navigationInfoMgr.CommandType.GO_TO_COMPANY:
        hilog.info(LOG_DOMAIN, TAG, 'Handle go to company command');
        break;
      default:
        hilog.info(LOG_DOMAIN, TAG, `Handle unknown command: ${command}`);
    }
  }
}

export function createNavigationDestination(
  name: string,
  longitude: number,
  latitude: number,
  coordType: navigationInfoMgr.LocationCoordType = navigationInfoMgr.LocationCoordType.GCJ02
): navigationInfoMgr.Location {
  return {
    name: name,
    coordType: coordType,
    longitude: longitude,
    latitude: latitude,
    altitude: 0
  };
}

export function createPassPoint(
  name: string,
  longitude: number,
  latitude: number,
  coordType: navigationInfoMgr.LocationCoordType = navigationInfoMgr.LocationCoordType.GCJ02
): navigationInfoMgr.Location {
  return {
    name: name,
    coordType: coordType,
    longitude: longitude,
    latitude: latitude,
    altitude: 0
  };
}

export function demonstrateNavigationHop(context: common.UIAbilityContext): void {
  const manager = new NavigationHopManager(context);

  manager.initialize().then(() => {
    const destination = createNavigationDestination(
      '华为总部',
      116.397128,
      39.916527
    );

    const passPoint1 = createPassPoint(
      '途经点1',
      116.407128,
      39.926527
    );

    const passPoint2 = createPassPoint(
      '途经点2',
      116.417128,
      39.936527
    );

    manager.updateNavigationStatus(
      navigationInfoMgr.MapStatus.NAVIGATION,
      navigationInfoMgr.NaviType.DRIVING,
      destination,
      [passPoint1, passPoint2],
      0,
      [
        navigationInfoMgr.RoutePreference.TIME_FIRST,
        navigationInfoMgr.RoutePreference.MAIN_ROAD_FIRST
      ],
      navigationInfoMgr.ThemeType.LIGHT
    );

    hilog.info(LOG_DOMAIN, TAG, 'Navigation hop demonstration completed');
  }).catch((error) => {
    hilog.error(LOG_DOMAIN, TAG, `Demonstration failed: ${error?.code}`);
  });
}