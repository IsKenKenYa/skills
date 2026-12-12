import { abilityAccessCtrl, bundleManager, common, PermissionRequestResult, Permissions } from '@kit.AbilityKit';
import { BusinessError, AsyncCallback } from '@kit.BasicServicesKit';
import { MapComponent, mapCommon, map } from '@kit.MapKit';
import { geoLocationManager } from '@kit.LocationKit';

@Entry
@Component
struct MapLocationDemo {
  private TAG = 'MapLocationDemo';
  private mapOptions?: mapCommon.MapOptions;
  private mapController?: map.MapComponentController;
  private callback?: AsyncCallback<map.MapComponentController>;
  private mapEventManager?: map.MapEventManager;

  aboutToAppear(): void {
    // 地图初始化参数，设置地图中心点坐标及层级
    this.mapOptions = {
      position: {
        target: { latitude: 39.9, longitude: 116.4 },
        zoom: 10
      }
    };

    // 地图初始化的回调
    this.callback = async (err, mapController) => {
      if (!err) {
        // 获取地图的控制器类，用来操作地图
        this.mapController = mapController;
        this.mapEventManager = this.mapController.getEventManager();

        console.info(this.TAG, 'Map initialized successfully');

        let hasPermission = await this.checkPermissions();
        if (!hasPermission) {
          this.requestPermissions();
          // 启用我的位置按钮
          this.mapController?.setMyLocationControlsEnabled(true);
        }

        this.setupLocationButtonListener();
      } else {
        console.error(this.TAG, `Map init failed: ${err.code}, ${err.message}`);
      }
    };
  }

  // 校验应用是否被授予定位权限
  async checkPermissions(): Promise<boolean> {
    const permissions: Permissions[] = ['ohos.permission.LOCATION', 'ohos.permission.APPROXIMATELY_LOCATION'];
    
    for (let permission of permissions) {
      let grantStatus = await this.checkAccessToken(permission);
      if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
        // 启用我的位置图层，默认使用系统的连续定位能力显示用户位置
        this.mapController?.setMyLocationEnabled(true);
        // 启用我的位置按钮
        this.mapController?.setMyLocationControlsEnabled(true);
        console.info(this.TAG, 'Location permission granted');
        return true;
      }
    }
    
    console.warn(this.TAG, 'Location permission not granted');
    return false;
  }

  async checkAccessToken(permission: Permissions): Promise<abilityAccessCtrl.GrantStatus> {
    let atManager = abilityAccessCtrl.createAtManager();
    let bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
    // 获取应用程序的accessTokenID
    let tokenId = bundleInfo.appInfo.accessTokenId;
    // 校验应用是否被授予权限
    return await atManager.checkAccessToken(tokenId, permission);
  }

  // 如果没有被授予定位权限，动态向用户申请授权
  requestPermissions(): void {
    let atManager = abilityAccessCtrl.createAtManager();
    atManager.requestPermissionsFromUser(
      this.getUIContext().getHostContext() as common.UIAbilityContext,
      ['ohos.permission.LOCATION', 'ohos.permission.APPROXIMATELY_LOCATION']
    ).then((data: PermissionRequestResult) => {
      if (data.authResults[0] === 0) {
        // 启用我的位置图层
        this.mapController?.setMyLocationEnabled(true);
        console.info(this.TAG, 'Location permission granted by user');
      } else {
        console.warn(this.TAG, 'Location permission denied by user');
      }
    }).catch((err: BusinessError) => {
      console.error(this.TAG, `Permission request failed: ${err.code}, ${err.message}`);
    });
  }

  setupLocationButtonListener(): void {
    let callback = () => {
      console.info(this.TAG, 'My location button clicked - custom handler');
      this.setCustomLocation();
    };

    // 监听"我的位置"按钮点击事件，设置监听后点击事件自定义，不设置则执行默认事件（地图移动到当前用户位置）
    this.mapEventManager?.on('myLocationButtonClick', callback);
  }

  async setCustomLocation(): Promise<void> {
    try {
      // 获取用户位置坐标（WGS84坐标系）
      let location = await geoLocationManager.getCurrentLocation();
      // 设置用户的位置
      this.mapController?.setMyLocation(location);
      console.info(this.TAG, `Location set: ${location.latitude}, ${location.longitude}`);
    } catch (error) {
      console.error(this.TAG, 'Failed to get location:', error);
    }
  }

  async customizeLocationIcon(): Promise<void> {
    let style: mapCommon.MyLocationStyle = {
      anchorU: 0.5,
      anchorV: 0.5,
      radiusFillColor: 0x66FF0000,
      // icon为自定义图标资源，图标存放在resources/rawfile目录下，传入rawfile文件夹下的相对路径
      icon: 'custom_location.png'
    };

    await this.mapController?.setMyLocationStyle(style);
    console.info(this.TAG, 'Location icon customized');
  }

  changeLocationLayerOrder(): void {
    // true：我的位置图层位于覆盖物之下，起始版本6.0.1(21)
    this.mapController?.changeMyLocationLayerOrder(true);
    console.info(this.TAG, 'Location layer order changed');
  }

  hideLocationButton(): void {
    // 隐藏"我的位置"按钮
    this.mapController?.setMyLocationControlsEnabled(false);
    console.info(this.TAG, 'Location button hidden');
  }

  build() {
    Stack() {
      // 调用MapComponent组件初始化地图
      MapComponent({ mapOptions: this.mapOptions, mapCallback: this.callback })
        .width('100%')
        .height('100%');
      
      Column() {
        Button('自定义图标')
          .onClick(() => this.customizeLocationIcon());
        Button('改变图层顺序')
          .onClick(() => this.changeLocationLayerOrder());
        Button('隐藏位置按钮')
          .onClick(() => this.hideLocationButton());
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
      .alignItems(HorizontalAlign.End)
      .padding(10);
    }
    .height('100%');
  }
}