/**
 * 地点选取功能示例代码
 * 演示如何使用Map Kit的chooseLocation接口实现地点选择
 */
import { sceneMap, mapCommon } from '@kit.MapKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { image } from '@kit.ImageKit';

/**
 * 地点选取管理类
 * 封装地点选取相关功能
 */
export class LocationChoosingManager {
  private context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /**
   * 基本地点选取
   * 使用默认参数进行地点选择
   */
  async chooseLocationBasic(): Promise<sceneMap.LocationChoosingResult | null> {
    try {
      const options: sceneMap.LocationChoosingOptions = {
        // 地图中心点坐标
        location: { latitude: 39.918, longitude: 116.397 },
        // 展示搜索控件，默认false
        searchEnabled: true,
        // 展示附近POI，默认false
        showNearbyPoi: true
      };

      // 拉起地点选取页
      const result = await sceneMap.chooseLocation(this.context, options);
      console.info('LocationChoosing', `选中地点: ${result.name}, 地址: ${result.address}`);
      return result;
    } catch (error) {
      const err = error as BusinessError;
      console.error('LocationChoosing', `错误码: ${err.code}, 错误信息: ${err.message}`);
      return null;
    }
  }

  /**
   * 自定义参数地点选取
   * 支持自定义中心点、POI类型、语言等参数
   */
  async chooseLocationWithCustomOptions(
    latitude: number,
    longitude: number,
    poiTypes?: string[]
  ): Promise<sceneMap.LocationChoosingResult | null> {
    try {
      // 参数校验
      if (latitude < -90 || latitude > 90) {
        throw new Error('纬度必须在[-90, 90]范围内');
      }
      if (longitude < -180 || longitude > 180) {
        throw new Error('经度必须在[-180, 180]范围内');
      }

      const options: sceneMap.LocationChoosingOptions = {
        // 地图中心点坐标
        location: { latitude, longitude },
        // 展示搜索控件，默认false
        searchEnabled: true,
        // 展示附近POI，默认false
        showNearbyPoi: true,
        language: 'zh',
        // 指定展示的POI类别（HwLocationType枚举）
        poiTypes: poiTypes || [],
        // 是否返回地图快照，默认false，5.0.0(12)起
        snapshotEnabled: false
      };

      const result = await sceneMap.chooseLocation(this.context, options);
      return result;
    } catch (error) {
      const err = error as BusinessError;
      console.error('LocationChoosing', `错误码: ${err.code}, 错误信息: ${err.message}`);
      return null;
    }
  }

  /**
   * 获取地图快照
   * 启用snapshotEnabled参数返回地图截图
   */
  async chooseLocationWithSnapshot(): Promise<{ result: sceneMap.LocationChoosingResult; snapshot?: image.PixelMap } | null> {
    try {
      const options: sceneMap.LocationChoosingOptions = {
        location: { latitude: 39.918, longitude: 116.397 },
        searchEnabled: true,
        showNearbyPoi: true,
        snapshotEnabled: true // 启用地图快照
      };

      const result = await sceneMap.chooseLocation(this.context, options);
      
      return {
        result: result,
        snapshot: result.snapshot
      };
    } catch (error) {
      const err = error as BusinessError;
      console.error('LocationChoosing', `错误码: ${err.code}, 错误信息: ${err.message}`);
      return null;
    }
  }

  /**
   * 错误处理封装
   * 统一处理地点选取错误
   */
  handleError(error: BusinessError): string {
    switch (error.code) {
      case 401:
        return '参数错误：输入参数无效';
      case 801:
        return '设备不支持：当前设备不支持该功能';
      case 1002600001:
        return '系统内部错误，请稍后重试';
      case 1002600002:
        return '网络错误：无法连接到地图服务';
      case 1002600003:
        return '认证失败：应用认证失败';
      case 1002600004:
        return '权限错误：地图权限未开启';
      default:
        return `未知错误: ${error.code} - ${error.message}`;
    }
  }
}

/**
 * UI组件示例
 * 在页面中集成地点选取功能
 */
@Entry
@Component
struct LocationPickerPage {
  @State selectedLocation: string = '未选择';
  @State selectedAddress: string = '';
  @State latitude: number = 0;
  @State longitude: number = 0;
  private locationManager?: LocationChoosingManager;

  aboutToAppear() {
    // 初始化地点选取管理器
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    this.locationManager = new LocationChoosingManager(context);
  }

  /**
   * 基本地点选取
   */
  async handleBasicChoose() {
    try {
      const result = await this.locationManager?.chooseLocationBasic();
      if (result) {
        this.selectedLocation = result.name || '标记点';
        this.selectedAddress = result.address;
        this.latitude = result.location.latitude;
        this.longitude = result.location.longitude;
      }
    } catch (error) {
      console.error('地点选取失败:', error);
    }
  }

  /**
   * 自定义参数地点选取
   */
  async handleCustomChoose() {
    try {
      // 北京市中心坐标
      const result = await this.locationManager?.chooseLocationWithCustomOptions(
        39.9042,
        116.4074,
        ['RESTAURANT', 'HOTEL'] // 过滤餐厅和酒店
      );
      
      if (result) {
        this.selectedLocation = result.name || '标记点';
        this.selectedAddress = result.address;
        this.latitude = result.location.latitude;
        this.longitude = result.location.longitude;
      }
    } catch (error) {
      console.error('地点选取失败:', error);
    }
  }

  /**
   * 带快照的地点选取
   */
  async handleChooseWithSnapshot() {
    try {
      const data = await this.locationManager?.chooseLocationWithSnapshot();
      if (data) {
        this.selectedLocation = data.result.name || '标记点';
        this.selectedAddress = data.result.address;
        this.latitude = data.result.location.latitude;
        this.longitude = data.result.location.longitude;
        
        // 处理地图快照
        if (data.snapshot) {
          console.info('获取到地图快照');
          // 可以将快照保存或显示在界面上
        }
      }
    } catch (error) {
      console.error('地点选取失败:', error);
    }
  }

  build() {
    Column() {
      // 标题
      Text('地点选取示例')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 20, bottom: 20 })

      // 选中地点信息
      Column() {
        Text('选中地点:')
          .fontSize(16)
          .margin({ bottom: 10 })
        
        Text(this.selectedLocation)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 10 })
        
        Text(`地址: ${this.selectedAddress}`)
          .fontSize(14)
          .fontColor('#666666')
          .margin({ bottom: 10 })
        
        Text(`坐标: ${this.latitude.toFixed(6)}, ${this.longitude.toFixed(6)}`)
          .fontSize(14)
          .fontColor('#666666')
      }
      .width('90%')
      .padding(20)
      .backgroundColor('#F5F5F5')
      .borderRadius(10)
      .margin({ bottom: 20 })

      // 按钮区域
      Column({ space: 15 }) {
        Button('基本地点选取')
          .width('80%')
          .height(50)
          .onClick(() => this.handleBasicChoose())

        Button('自定义参数选取')
          .width('80%')
          .height(50)
          .onClick(() => this.handleCustomChoose())

        Button('带快照选取')
          .width('80%')
          .height(50)
          .onClick(() => this.handleChooseWithSnapshot())
      }
      .width('100%')
      .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#FFFFFF')
  }
}

/**
 * 使用示例
 */
export async function locationChoosingExample() {
  // 在UIAbility中获取context
  const context = getContext(this) as common.UIAbilityContext;
  
  // 创建管理器实例
  const manager = new LocationChoosingManager(context);
  
  // 基本使用
  const result1 = await manager.chooseLocationBasic();
  if (result1) {
    console.info('选中的地点:', result1.name);
    console.info('地址:', result1.address);
    console.info('坐标:', result1.location);
  }
  
  // 自定义参数
  const result2 = await manager.chooseLocationWithCustomOptions(
    31.2304, // 上海纬度
    121.4737, // 上海经度
    ['RESTAURANT'] // 只显示餐厅
  );
  if (result2) {
    console.info('选中的餐厅:', result2.name);
  }
  
  // 获取快照
  const result3 = await manager.chooseLocationWithSnapshot();
  if (result3 && result3.snapshot) {
    console.info('获取到地图快照');
    // 处理快照图片
  }
}