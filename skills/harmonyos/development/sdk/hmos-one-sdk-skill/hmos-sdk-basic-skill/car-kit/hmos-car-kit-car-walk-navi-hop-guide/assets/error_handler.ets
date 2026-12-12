import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG = 'WalkNavigationErrorHandler';
const DOMAIN = 0x0000;

// 下车步行导航流转错误码定义
export enum WalkNavigationErrorCode {
  SUCCESS = 0,
  // 201 权限被拒绝：需申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
  PERMISSION_DENIED = 201,
  // 801 能力不支持：仅支持Phone设备类型
  CAPABILITY_NOT_SUPPORTED = 801,
  // 1003810001 参数值无效：目的地/途经点名字长度超出1024字节，经纬度不在有效范围
  INVALID_PARAMETER = 1003810001,
  // 1003810002 所有参数总大小超出限制：参数总大小超出200Kbytes
  SIZE_LIMIT_EXCEEDED = 1003810002,
  DEST_POI_EMPTY = 1001,
  UNSUPPORTED_COMMAND = 1002,
  UNSUPPORTED_NAVI_TYPE = 1003,
  NAVIGATION_START_FAILED = 1004,
  UNSUPPORTED_QUERY_TYPE = 1005,
  QUERY_FAILED = 1006,
  UNSUPPORTED_CMD = 1007,
  ARGS_EMPTY = 1008,
  INVALID_DEST_POI_FORMAT = 1009,
  INVALID_COORDINATE = 1010,
  LATITUDE_OUT_OF_RANGE = 1011,
  LONGITUDE_OUT_OF_RANGE = 1012
}

export interface WalkNavigationError {
  code: WalkNavigationErrorCode;
  message: string;
  data?: Record<string, Object>;
}

export class WalkNavigationErrorHandler {
  handleError(error: any, context: string): WalkNavigationError {
    let errorCode = error?.code || WalkNavigationErrorCode.NAVIGATION_START_FAILED;
    let errorMessage = error?.message || 'unknown error';
    
    hilog.error(DOMAIN, TAG, 
      `${context} error: code=${errorCode}, message=${errorMessage}`);
    
    let navigationError: WalkNavigationError = {
      code: errorCode,
      message: errorMessage,
      data: error?.data || {}
    };
    
    this.handleSpecificError(navigationError, context);
    
    return navigationError;
  }

  private handleSpecificError(error: WalkNavigationError, context: string): void {
    switch (error.code) {
      case WalkNavigationErrorCode.PERMISSION_DENIED:
        this.handlePermissionError(error, context);
        break;
      case WalkNavigationErrorCode.CAPABILITY_NOT_SUPPORTED:
        this.handleCapabilityError(error, context);
        break;
      case WalkNavigationErrorCode.INVALID_PARAMETER:
        this.handleParameterError(error, context);
        break;
      case WalkNavigationErrorCode.SIZE_LIMIT_EXCEEDED:
        this.handleSizeLimitError(error, context);
        break;
      case WalkNavigationErrorCode.DEST_POI_EMPTY:
        this.handleDestPoiEmptyError(error, context);
        break;
      case WalkNavigationErrorCode.UNSUPPORTED_NAVI_TYPE:
        this.handleUnsupportedNaviType(error, context);
        break;
      case WalkNavigationErrorCode.INVALID_DEST_POI_FORMAT:
        this.handleInvalidDestPoiFormat(error, context);
        break;
      case WalkNavigationErrorCode.INVALID_COORDINATE:
        this.handleInvalidCoordinate(error, context);
        break;
      case WalkNavigationErrorCode.LATITUDE_OUT_OF_RANGE:
        this.handleLatitudeOutOfRange(error, context);
        break;
      case WalkNavigationErrorCode.LONGITUDE_OUT_OF_RANGE:
        this.handleLongitudeOutOfRange(error, context);
        break;
      default:
        this.handleGenericError(error, context);
    }
  }

  // 201 权限被拒绝：需申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
  private handlePermissionError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Permission denied. Application requires ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO`);
    this.showPermissionDialog();
  }

  // 801 能力不支持：下车步行导航流转仅支持Phone设备类型
  private handleCapabilityError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Capability not supported. Walk navigation hop is only available on Phone devices`);
    this.showCapabilityUnsupportedDialog();
  }

  // 1003810001 参数值无效：目的地名称长度超出1024字节，纬度不在[-90,90]范围，经度不在[-180,180]范围
  private handleParameterError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Invalid parameter. Destination name must be <= 1024 bytes, latitude in [-90, 90], longitude in [-180, 180]`);
    this.showInvalidParameterDialog(error.message);
  }

  // 1003810002 所有参数总大小超出限制：参数总大小超出200Kbytes
  private handleSizeLimitError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Size limit exceeded. Total parameter size must be <= 200KB. Reduce waypoint count or compress intersection view`);
    this.showSizeLimitExceededDialog();
  }

  private handleDestPoiEmptyError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Destination POI is empty. System must provide valid destination coordinates`);
    this.showDestPoiEmptyDialog();
  }

  // 必须校验naviType为WALKING类型，其他导航类型不支持步行导航流转
  private handleUnsupportedNaviType(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Unsupported navigation type. Only WALKING type is supported for walk navigation hop`);
    this.showUnsupportedNaviTypeDialog();
  }

  // 目的地POI格式应为"latitude,longitude"
  private handleInvalidDestPoiFormat(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Invalid destination POI format. Expected format: "latitude,longitude"`);
    this.showInvalidDestPoiFormatDialog();
  }

  private handleInvalidCoordinate(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Invalid coordinate value. Latitude and longitude must be valid numbers`);
    this.showInvalidCoordinateDialog();
  }

  // 纬度值的有效范围是[-90, 90]
  private handleLatitudeOutOfRange(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Latitude out of range. Latitude must be in [-90, 90]`);
    this.showLatitudeOutOfRangeDialog();
  }

  // 经度值的有效范围是[-180, 180]
  private handleLongitudeOutOfRange(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, 
      `${context}: Longitude out of range. Longitude must be in [-180, 180]`);
    this.showLongitudeOutOfRangeDialog();
  }

  private handleGenericError(error: WalkNavigationError, context: string): void {
    hilog.warn(DOMAIN, TAG, `${context}: Generic error - ${error.message}`);
    this.showGenericErrorDialog(error.message);
  }

  private showPermissionDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing permission dialog: Please grant navigation permission in system settings');
  }

  private showCapabilityUnsupportedDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing capability dialog: Walk navigation hop feature is not supported on current device');
  }

  private showInvalidParameterDialog(message: string): void {
    hilog.info(DOMAIN, TAG, 
      `Showing parameter dialog: Invalid navigation parameter - ${message}`);
  }

  private showSizeLimitExceededDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing size dialog: Navigation data size exceeds 200KB limit');
  }

  private showDestPoiEmptyDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing POI dialog: Destination coordinates not provided by system');
  }

  private showUnsupportedNaviTypeDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing navigation type dialog: Only walking navigation is supported');
  }

  private showInvalidDestPoiFormatDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing format dialog: Invalid destination POI format');
  }

  private showInvalidCoordinateDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing coordinate dialog: Invalid coordinate value');
  }

  private showLatitudeOutOfRangeDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing latitude dialog: Latitude out of valid range');
  }

  private showLongitudeOutOfRangeDialog(): void {
    hilog.info(DOMAIN, TAG, 
      'Showing longitude dialog: Longitude out of valid range');
  }

  private showGenericErrorDialog(message: string): void {
    hilog.info(DOMAIN, TAG, `Showing error dialog: ${message}`);
  }

  getErrorMessage(code: WalkNavigationErrorCode): string {
    switch (code) {
      case WalkNavigationErrorCode.SUCCESS:
        return 'Success';
      case WalkNavigationErrorCode.PERMISSION_DENIED:
        return 'Permission denied. Please grant navigation permission';
      case WalkNavigationErrorCode.CAPABILITY_NOT_SUPPORTED:
        return 'Capability not supported on this device';
      case WalkNavigationErrorCode.INVALID_PARAMETER:
        return 'Invalid parameter value';
      case WalkNavigationErrorCode.SIZE_LIMIT_EXCEEDED:
        return 'Parameter size exceeds 200KB limit';
      case WalkNavigationErrorCode.DEST_POI_EMPTY:
        return 'Destination POI is empty';
      case WalkNavigationErrorCode.UNSUPPORTED_COMMAND:
        return 'Unsupported navigation command';
      case WalkNavigationErrorCode.UNSUPPORTED_NAVI_TYPE:
        return 'Unsupported navigation type, only WALKING supported';
      case WalkNavigationErrorCode.NAVIGATION_START_FAILED:
        return 'Navigation start failed';
      case WalkNavigationErrorCode.UNSUPPORTED_QUERY_TYPE:
        return 'Unsupported query type';
      case WalkNavigationErrorCode.QUERY_FAILED:
        return 'Query navigation info failed';
      case WalkNavigationErrorCode.UNSUPPORTED_CMD:
        return 'Unsupported command type';
      case WalkNavigationErrorCode.ARGS_EMPTY:
        return 'Navigation args is empty';
      case WalkNavigationErrorCode.INVALID_DEST_POI_FORMAT:
        return 'Invalid destination POI format';
      case WalkNavigationErrorCode.INVALID_COORDINATE:
        return 'Invalid coordinate value';
      case WalkNavigationErrorCode.LATITUDE_OUT_OF_RANGE:
        return 'Latitude out of range [-90, 90]';
      case WalkNavigationErrorCode.LONGITUDE_OUT_OF_RANGE:
        return 'Longitude out of range [-180, 180]';
      default:
        return 'Unknown error';
    }
  }
}

export let errorHandler = new WalkNavigationErrorHandler();