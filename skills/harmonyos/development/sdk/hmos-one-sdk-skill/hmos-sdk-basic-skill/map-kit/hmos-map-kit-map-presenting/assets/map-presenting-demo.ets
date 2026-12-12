import { MapComponent, mapCommon, map } from '@kit.MapKit';
import { AsyncCallback } from '@kit.BasicServicesKit';

@Entry
@Component
struct MapPresentingDemo {
  private TAG = 'MapPresentingDemo';
  private mapOptions?: mapCommon.MapOptions;
  private callback?: AsyncCallback<map.MapComponentController>;
  private mapController?: map.MapComponentController;
  private mapEventManager?: map.MapEventManager;

  aboutToAppear(): void {
    console.info(this.TAG, 'aboutToAppear');

    // 地图初始化参数，设置地图中心点坐标及层级
    this.mapOptions = {
      position: {
        target: {
          latitude: 39.9,
          longitude: 116.4
        },
        zoom: 10
      },
      mapType: mapCommon.MapType.STANDARD,
      rotateGesturesEnabled: true,
      scrollGesturesEnabled: true,
      zoomGesturesEnabled: true,
      tiltGesturesEnabled: true,
      zoomControlsEnabled: true,
      myLocationControlsEnabled: false,
      compassControlsEnabled: true,
      scaleControlsEnabled: false,
      minZoom: 2,
      maxZoom: 20,
      rotateGesturesEnabled: true,
      scrollGesturesEnabled: true
    };

    // 地图初始化的回调
    this.callback = async (err, mapController) => {
      if (!err) {
        console.info(this.TAG, 'Map initialized successfully');
        // 获取地图的控制器类，用来操作地图
        this.mapController = mapController;
        this.mapEventManager = this.mapController.getEventManager();

        let mapLoadCallback = () => {
          console.info(this.TAG, 'on-mapLoad');
        };
        this.mapEventManager.on('mapLoad', mapLoadCallback);

        this.customizedMethod();
      } else {
        console.error(`Failed to initialize the map, code is：${err.code}, message is ${err.message}`);
      }
    };
  }

  private customizedMethod(): void {
    console.info(this.TAG, 'customizedMethod');
    
    if (this.mapController) {
      // 开启3D建筑图层，缩放层级需调整为16级或以上才能看到效果
      this.mapController.setBuildingEnabled(true);
    }
  }

  // 页面每次显示时触发一次，建议页面切换到前台调用地图组件的show方法
  onPageShow(): void {
    console.info(this.TAG, 'onPageShow');
    if (this.mapController) {
      this.mapController.show();
    }
  }

  // 页面每次隐藏时触发一次，建议页面切换到后台调用地图组件的hide方法
  onPageHide(): void {
    console.info(this.TAG, 'onPageHide');
    if (this.mapController) {
      this.mapController.hide();
    }
  }

  build() {
    Stack() {
      // 调用MapComponent组件初始化地图
      MapComponent({ mapOptions: this.mapOptions, mapCallback: this.callback })
        .width('100%')
        .height('100%');
    }
    .height('100%');
  }
}