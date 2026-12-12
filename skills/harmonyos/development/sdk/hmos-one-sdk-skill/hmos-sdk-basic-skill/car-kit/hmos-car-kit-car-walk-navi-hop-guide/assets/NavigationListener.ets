import { navigationInfoMgr } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@ohos.base';

const TAG = 'NavigationListener';
const DOMAIN = 0x0000;

let navInfoController: navigationInfoMgr.NavigationController | null = null;

class NavigationListenerImpl implements navigationInfoMgr.SystemNavigationListener {
  // 实现onQueryNavigationInfo方法
  onQueryNavigationInfo(query: navigationInfoMgr.QueryType,
    args: Record<string, Object>): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, 'onQueryNavigationInfo called, query: %{public}s', 
      query.toString());
    
    // 返回导航信息给系统
    return new Promise(resolve => {
      let ret: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'query success',
        data: args
      };
      resolve(ret);
    });
  }

  // 实现onReceiveNavigationCmd方法
  onReceiveNavigationCmd(command: navigationInfoMgr.CommandType,
    args: Record<string, Object>): Promise<navigationInfoMgr.ResultData> {
    hilog.info(DOMAIN, TAG, 'onReceiveNavigationCmd called, command: %{public}s', 
      command.toString());
    
    return new Promise(async resolve => {
      let ret: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'command success',
        data: args
      };
      
      try {
        if (command === navigationInfoMgr.CommandType.START_NAVIGATION) {
          if (args !== undefined && args !== null) {
            // 获取导航类型
            const naviType: navigationInfoMgr.NaviType = args['naviType'] as navigationInfoMgr.NaviType;
            
            hilog.info(DOMAIN, TAG, 'Received START_NAVIGATION command, naviType: %{public}d', naviType);
            
            // 如果是步行导航
            if (naviType === navigationInfoMgr.NaviType.WALKING) {
              const destPoi: string = args['destPoi'] as string;
              // 获取目的地名
              const destName: string = args['destName'] as string;
              
              hilog.info(DOMAIN, TAG, 'Walking navigation to %{public}s', destName);
              
              if (destPoi) {
                const coordinates = destPoi.split(',');
                if (coordinates.length >= 2) {
                  // 获取目的地纬度
                  const destLatitude: string = coordinates[0];
                  // 获取目的地经度
                  const destLongitude: string = coordinates[1];
                  
                  hilog.info(DOMAIN, TAG, 
                    'Destination: %{public}s, Latitude: %{public}s, Longitude: %{public}s',
                    destName, destLatitude, destLongitude);
                  
                  await this.startWalkingNavigation(destLatitude, destLongitude, destName);
                } else {
                  hilog.error(DOMAIN, TAG, 'Invalid destPoi format: %{public}s', destPoi);
                  ret.code = -1;
                  ret.message = 'Invalid destination coordinates format';
                }
              } else {
                hilog.error(DOMAIN, TAG, 'destPoi is null or undefined');
                ret.code = -1;
                ret.message = 'Missing destination information';
              }
            } else {
              hilog.info(DOMAIN, TAG, 'Not walking navigation type, ignoring');
            }
          } else {
            hilog.error(DOMAIN, TAG, 'args is null or undefined');
            ret.code = -1;
            ret.message = 'Missing command arguments';
          }
        }
        
        resolve(ret);
      } catch (error) {
        const err = error as BusinessError;
        hilog.error(DOMAIN, TAG, 'Handle navigation command failed, error: %{public}s',
          JSON.stringify(err));
        ret.code = err.code ?? -1;
        ret.message = err.message ?? 'unknown error';
        resolve(ret);
      }
    });
  }
  
  // 发起步行导航的示例方法（需要根据实际地图应用实现）
  private async startWalkingNavigation(latitude: string, longitude: string, name: string): Promise<void> {
    hilog.info(DOMAIN, TAG, 'Starting walking navigation to %{public}s at (%{public}s, %{public}s)',
      name, latitude, longitude);
    
    // TODO: 根据实际使用的地图应用SDK实现步行导航功能
    // 示例：调用地图应用的导航接口
    // 示例代码仅供参考，实际实现需要根据具体地图应用SDK调整
    
    try {
      const lat = parseFloat(latitude);
      const lon = parseFloat(longitude);
      
      if (isNaN(lat) || isNaN(lon)) {
        hilog.error(DOMAIN, TAG, 'Invalid latitude or longitude value');
        return;
      }
      
      // 验证经纬度范围
      if (lat < -90 || lat > 90) {
        hilog.error(DOMAIN, TAG, 'Latitude out of range: %{public}f', lat);
        return;
      }
      
      if (lon < -180 || lon > 180) {
        hilog.error(DOMAIN, TAG, 'Longitude out of range: %{public}f', lon);
        return;
      }
      
      // 调用地图应用发起步行导航
      // 实际实现需要根据地图应用API文档调整
      hilog.info(DOMAIN, TAG, 'Walking navigation started successfully');
      
    } catch (error) {
      hilog.error(DOMAIN, TAG, 'Failed to start walking navigation: %{public}s',
        JSON.stringify(error));
    }
  }
}

export async function registerNavigationListener(): Promise<void> {
  try {
    // 获取NavigationController实例
    navInfoController = navigationInfoMgr.getNavigationController();
    const listener = new NavigationListenerImpl();
    // 注册监听系统导航信息和指令
    navInfoController.registerSystemNavigationListener(listener);
    hilog.info(DOMAIN, TAG, 'Register system navigation listener success');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      'Register system navigation listener failed, error code: %{public}d, message: %{public}s',
      err.code, err.message);
    
    switch (err.code) {
      case 201:
        hilog.error(DOMAIN, TAG, 
          'Permission denied. Please grant ACCESS_SERVICE_NAVIGATION_INFO permission');
        break;
      case 801:
        hilog.error(DOMAIN, TAG, 
          'Capability not supported on this device. This feature only supports Phone devices');
        break;
      case 1003810001:
        hilog.error(DOMAIN, TAG, 'Invalid parameter value');
        break;
      default:
        hilog.error(DOMAIN, TAG, 'Unknown error: %{public}d', err.code);
    }
  }
}

export function unregisterNavigationListener(): void {
  try {
    if (navInfoController) {
      // 取消注册监听系统导航信息和指令
      navInfoController.unregisterSystemNavigationListener();
      navInfoController = null;
      hilog.info(DOMAIN, TAG, 'Unregister system navigation listener success');
    } else {
      hilog.warn(DOMAIN, TAG, 'Navigation controller is null, no need to unregister');
    }
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(DOMAIN, TAG, 
      'Unregister system navigation listener failed, error code: %{public}d, message: %{public}s',
      err.code, err.message);
  }
}