---
name: hmos-map-kit-map-presenting
description: 在HarmonyOS应用中创建地图组件并管理地图类型切换与我的位置显示，支持地图初始化渲染、五种地图类型动态切换(标准/空/地形/卫星/混合)、我的位置图层启用与图标自定义，仅支持Stage模型且需4.1.0(11)及以上API，我的位置功能需位置权限，适用于地图导航、位置共享、地理信息展示场景
---

# 创建地图技能

## 功能描述

本技能实现在HarmonyOS应用中创建和呈现地图，涵盖三个核心子功能：显示地图、切换地图类型、显示我的位置。通过MapComponent组件和MapComponentController控制器，实现地图初始化渲染、地图类型动态切换、用户位置图层管理及图标自定义。

**核心子功能**：
- 显示地图：初始化MapComponent，设置中心点坐标、缩放级别、手势控件，管理前后台生命周期，支持3D建筑、深色模式、室内图、3D地球等高级属性
- 切换地图类型：支持STANDARD(标准)、NONE(空)、TERRAIN(地形)、SATELLITE(卫星)、HYBRID(混合)五种类型，可在初始化时配置或运行时动态切换
- 显示我的位置：启用/禁用我的位置图层和按钮，集成Location Kit获取自定义定位，设置图标样式，监听按钮点击，调整图层压盖顺序

**技术特点**：
- 仅支持Stage模型
- 基础功能起始版本：4.1.0(11)
- 卫星图和混合地图起始版本：6.0.0(20)
- 我的位置图层顺序调整起始版本：6.0.1(21)
- 使用WGS84坐标系
- 支持元服务API（从4.1.0(11)开始）

## 使用场景

### 触发词
- "显示地图" / "创建地图组件" / "初始化地图" / "MapComponent"
- "切换地图类型" / "显示卫星图" / "显示地形图" / "设置标准地图"
- "显示我的位置" / "地图定位" / "自定义位置图标" / "我的位置按钮"

### 能做
- 在HarmonyOS应用中渲染地图组件并设置中心点、缩放级别、地图类型
- 开启3D建筑图层、深色模式、室内图、3D地球、Logo缩放等高级功能
- 在初始化时通过MapOptions或运行时通过setMapType切换五种地图类型
- 查询当前地图类型，处理地形图缩放层级最佳范围
- 启用/禁用我的位置图层和位置按钮，设置自定义位置图标样式
- 集成Location Kit获取自定义定位结果并显示在地图上
- 监听我的位置按钮点击事件并自定义处理逻辑
- 调整我的位置图层相对于覆盖物的压盖顺序

### 绝不做
- 不处理地图搜索功能（需使用Site Kit）
- 不处理地图导航功能（需使用Navigation Kit）
- 不处理地图覆盖物（Marker、Circle等）的添加管理
- 不处理地理编码和逆地理编码功能
- 不支持地形图在智能表设备上显示效果
- 不支持卫星图和混合地图在API版本低于6.0.0(20)的环境
- 不直接处理地图相机移动和视角控制（需使用animateCamera等API）

### 补充
- 地形图仅在缩放层级大于5且小于14时才能看到效果
- 卫星图只支持中国区域
- 3D建筑需缩放至16级或以上才能看到效果
- 室内图需缩放至17级或以上才能看到室内图和楼层调节控件
- 3D地球需缩放至4级以下才能清晰看到效果
- Logo缩放比例范围为[0.8, 1]，默认值为1
- Map Kit默认使用系统连续定位能力显示用户位置，如需定制频率或精度需集成Location Kit

## 调用规范和规则

### 输入约束
- 地图中心点坐标：latitude范围[-90, 90]，longitude范围[-180, 180)
- 缩放级别：有效范围[2, 20]，默认值为10
- 地图类型：必须为mapCommon.MapType枚举值之一
- 位置坐标：使用WGS84坐标系
- 位置样式参数：
  - 图标文件：支持常见图片格式(png, jpg等)，存放在resources/rawfile目录
  - 锚点值：anchorU和anchorV范围为[0, 1]
  - 精度圆填充色：32位ARGB颜色值(0xAARRGGBB)
- 权限配置：module.json5中必须声明位置权限（我的位置功能）

### 执行约束
- 必须在aboutToAppear生命周期中初始化mapOptions和callback
- 必须在onPageShow中调用mapController.show()，在onPageHide中调用mapController.hide()
- 地图初始化回调中必须处理error情况
- 地图组件必须在build方法中渲染
- setMapType方法为同步执行，无返回值
- setMyLocationStyle返回Promise，需使用await或then处理
- 最大定位超时：5000毫秒（单次定位）
- 必须在MapComponent初始化回调成功后才能调用MapComponentController的方法
- `abilityAccessCtrl.checkAccessToken`、`requestPermissionsFromUser`、`bundleManager.getBundleInfoForSelf` 等可能抛异常的接口必须用 `try/catch` 包裹（`.then().catch()` 不能消除 ArkTS addTryCatch 告警），catch 中返回安全默认值
- 自定义位置图标的 `MyLocationStyle.icon` 文件必须放置在 `entry/src/main/resources/rawfile/` 目录下（该目录默认不存在，需手动创建）

### 内容约束
- 禁止在地图初始化前调用MapComponentController的方法
- 禁止使用无效的坐标值（超出范围的latitude/longitude）
- 禁止在回调函数外直接操作mapController
- 禁止省略mapOptions的必填参数（position）
- 禁止使用非法的MapType值
- 禁止在未授权位置权限的情况下强制启用位置功能
- 禁止使用非WGS84坐标系的坐标数据
- 禁止在高频循环中调用setMyLocation（建议间隔≥1秒）

### 降级约束
- API版本低于6.0.0(20)时，不支持SATELLITE和HYBRID类型，降级使用STANDARD类型
- 地形图在缩放层级不在5-14范围时无法看到地形效果，但仍会切换为TERRAIN类型
- 智能表设备上地形图不显示效果时，建议使用STANDARD或SATELLITE类型
- 权限被拒绝：提示用户位置功能不可用，提供手动设置引导
- 定位失败：显示默认位置或提示定位失败，不阻塞地图其他功能
- 图标资源加载失败：使用默认位置图标样式
- 地图加载失败：记录错误日志，提示用户检查网络和权限

## 调用流程和步骤

### 子功能一：显示地图

#### 步骤1：导入模块并初始化参数

```typescript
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
      maxZoom: 20
    };

    this.callback = async (err, mapController) => {
      if (!err) {
        this.mapController = mapController;
        this.mapEventManager = this.mapController.getEventManager();
        this.mapEventManager.on('mapLoad', () => {
          console.info(this.TAG, 'on-mapLoad');
        });
        this.mapController.setBuildingEnabled(true);
      } else {
        console.error(`Failed to initialize the map, code is: ${err.code}, message is ${err.message}`);
      }
    };
  }
}
```

#### 步骤2：渲染组件与生命周期管理

```typescript
  onPageShow(): void {
    if (this.mapController) {
      this.mapController.show();
    }
  }

  onPageHide(): void {
    if (this.mapController) {
      this.mapController.hide();
    }
  }

  build() {
    Stack() {
      MapComponent({ mapOptions: this.mapOptions, mapCallback: this.callback })
        .width('100%')
        .height('100%');
    }
    .height('100%');
  }
}
```

#### 步骤3：设置高级属性（可选）

```typescript
// 深色模式（初始化或运行时）
this.mapOptions = { position: { target: { latitude: 39.9, longitude: 116.4 }, zoom: 10 }, dayNightMode: mapCommon.DayNightMode.NIGHT };
this.mapController.setDayNightMode(mapCommon.DayNightMode.AUTO);

// 室内图（需17级及以上）
this.mapController.setIndoorMapEnabled(true);
this.mapController.setFloorControlsPosition({ positionX: 500, positionY: 500 });

// 3D地球（需4级以下清晰可见）
this.mapController.setSphereEnabled(true);

// Logo缩放（范围[0.8, 1]）
this.mapController.setLogoScale(0.9);
```

### 子功能二：切换地图类型

#### 步骤1：初始化时设置地图类型

通过MapOptions中的mapType属性在地图创建时指定类型：

```typescript
import { mapCommon } from '@kit.MapKit';

this.mapOptions = {
  position: {
    target: {
      latitude: 31.984410259206815,
      longitude: 118.76625379397866
    },
    zoom: 15
  },
  mapType: mapCommon.MapType.STANDARD
};
```

#### 步骤2：运行时动态切换地图类型

通过MapComponentController的setMapType方法动态切换，并可通过getMapType查询当前类型：

```typescript
async function switchMapType(mapController: map.MapComponentController, targetType: mapCommon.MapType): void {
  if (!mapController) {
    console.error('Map controller is not initialized');
    return;
  }
  mapController.setMapType(targetType);
  const currentType = mapController.getMapType();
  console.info(`Map type switched to: ${currentType}`);
}

function setTerrainMap(mapController: map.MapComponentController): void {
  const currentZoom = mapController.getCameraPosition().zoom;
  if (currentZoom >= 5 && currentZoom <= 14) {
    mapController.setMapType(mapCommon.MapType.TERRAIN);
    console.info('Terrain map enabled at optimal zoom level');
  } else {
    console.warn('Terrain map requires zoom level between 5 and 14 for best visibility');
    mapController.setMapType(mapCommon.MapType.TERRAIN);
  }
}

function safeSetMapType(mapController: map.MapComponentController, desiredType: mapCommon.MapType): void {
  const fallbackType = mapCommon.MapType.STANDARD;
  try {
    if (desiredType === mapCommon.MapType.SATELLITE || desiredType === mapCommon.MapType.HYBRID) {
      console.warn('Satellite/Hybrid map requires API 6.0.0(20)+, using STANDARD as fallback');
      mapController.setMapType(fallbackType);
    } else {
      mapController.setMapType(desiredType);
    }
  } catch (error) {
    console.error('Failed to set map type, using fallback:', error);
    mapController.setMapType(fallbackType);
  }
}
```

### 子功能三：显示我的位置

#### 步骤1：配置权限

在module.json5中声明位置权限，并在resources/base/element/string.json中添加权限说明文本：

```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.LOCATION",
        "reason": "$string:location_permission",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.APPROXIMATELY_LOCATION",
        "reason": "$string:fuzzy_location_permission",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      }
    ]
  }
}
```

#### 步骤2：初始化地图并校验权限

```typescript
import { abilityAccessCtrl, bundleManager, common, PermissionRequestResult, Permissions } from '@kit.AbilityKit';
import { BusinessError, AsyncCallback } from '@kit.BasicServicesKit';
import { MapComponent, mapCommon, map } from '@kit.MapKit';

async checkPermissions(): Promise<boolean> {
  const permissions: Permissions[] = ['ohos.permission.LOCATION', 'ohos.permission.APPROXIMATELY_LOCATION'];
  for (let permission of permissions) {
    let grantStatus = await this.checkAccessToken(permission);
    if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
      this.mapController?.setMyLocationEnabled(true);
      this.mapController?.setMyLocationControlsEnabled(true);
      return true;
    }
  }
  return false;
}

async checkAccessToken(permission: Permissions): Promise<abilityAccessCtrl.GrantStatus> {
  let atManager = abilityAccessCtrl.createAtManager();
  let bundleInfo = await bundleManager.getBundleInfoForSelf(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
  let tokenId = bundleInfo.appInfo.accessTokenId;
  return await atManager.checkAccessToken(tokenId, permission);
}
```

#### 步骤3：启用位置功能与自定义图标

```typescript
import { geoLocationManager } from '@kit.LocationKit';

// 启用我的位置图层和按钮（Map Kit默认定位）
this.mapController?.setMyLocationEnabled(true);
this.mapController?.setMyLocationControlsEnabled(true);

// 使用Location Kit自定义定位
async setCustomLocation(): Promise<void> {
  let location = await geoLocationManager.getCurrentLocation();
  this.mapController?.setMyLocation(location);
}

// 自定义位置图标样式
async customizeLocationIcon(): Promise<void> {
  let style: mapCommon.MyLocationStyle = {
    anchorU: 0.5,
    anchorV: 0.5,
    radiusFillColor: 0x66FF0000,
    icon: 'custom_location.png'
  };
  await this.mapController?.setMyLocationStyle(style);
}

// 监听位置按钮点击事件
setupLocationButtonListener(): void {
  let callback = () => {
    console.info('My location button clicked');
  };
  this.mapEventManager?.on('myLocationButtonClick', callback);
}

// 调整图层顺序（API 6.0.1(21)+，true=位于覆盖物之下）
this.mapController?.changeMyLocationLayerOrder(true);

// 隐藏位置按钮
this.mapController?.setMyLocationControlsEnabled(false);
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限校验失败 | 检查module.json5中是否声明ohos.permission.LOCATION权限，并引导用户授权 |
| 401 | Invalid input parameter | 检查输入参数类型和范围，确保latitude/longitude在有效范围内，MapType为有效枚举值 |
| 801 | 该设备不支持此API | 检查设备系统版本是否满足API最低版本要求(4.1.0(11)) |
| 1002601001 | The object to be operated does not exist | 确保mapController已正确初始化，在回调中获取 |
| 1002601005 | Failed to generate the icon of the customized component | 检查自定义图标资源是否正确，确保图标文件存在于resources/rawfile目录 |
| 1900001 | 地图服务内部错误 | 检查MapComponent是否初始化成功，查看日志获取详细错误信息 |
| 1900002 | 地图服务网络错误 | 检查网络连接状态，确保设备能访问地图服务 |
| 1900003 | 地图服务未初始化 | 确保在MapComponent初始化回调成功后再调用地图API |
| 3301000 | 位置服务不可用 | 检查设备位置开关是否打开，位置服务是否正常 |
| 3301100 | 定位失败 | 检查位置权限、网络连接、GPS信号等，尝试重新定位 |

## 编译和修复问题

### 依赖声明
`@kit.MapKit`、`@kit.LocationKit`、`@kit.AbilityKit`、`@kit.BasicServicesKit` 均为 HarmonyOS 系统 Kit，通过 `import { ... } from '@kit.xxx'` 直接引用，**不需要** 也**不应**在 `oh-package.json5` 的 `dependencies` 中声明。只需在 `entry/oh-package.json5` 中保留空依赖即可编译通过：
```json5
// entry/oh-package.json5
{
  "name": "entry",
  "version": "1.0.0",
  "description": "entry module",
  "main": "",
  "author": "",
  "dependencies": {},
  "devDependencies": {
    "@ohos/hypium": "1.0.25",
    "@ohos/hamock": "1.0.0"
  }
}
```

### 实测构建命令与产物
在项目根目录（含 `build-profile.json5`）执行：
- 依赖安装与 hvigor sync 自动触发，无需单独运行 `ohpm install`。
- 构建成功后产物路径（debug，未签名）：
  `entry/build/default/outputs/default/entry-default-unsigned.hap`
- 若 `build-profile.json5` 未配置 `signingConfigs`，会输出 WARN：`Will skip sign 'hos_hap'. No signingConfigs profile is configured`，**这是预期行为**，不影响 HAP 生成，仅表示产物未签名。如需签名产物请在 `build-profile.json5` 中配置 `signingConfigs`。

### 环境要求
- HarmonyOS SDK：最低版本4.1.0(11)，卫星图和混合地图需6.0.0(20)，图层顺序调整需6.0.1(21)；实测在 `targetSdkVersion`/`compatibleSdkVersion` = `6.1.1(24)` 下全功能可用
- 设备类型：`module.json5` 的 `deviceTypes` 建议配置为 `["phone", "tablet", "2in1"]`
- 开发环境：DevEco Studio 4.0及以上
- 开发语言：ArkTS
- 仅支持Stage模型

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.MapKit'
```
解决方法：`@kit.*` 为系统 Kit，确认已安装 HarmonyOS SDK 且 `build-profile.json5` 的 `compatibleSdkVersion` ≥ `4.1.0(11)`。**不要**把 `@kit.MapKit` 写进 `oh-package.json5` 的 dependencies，系统 Kit 由 SDK 提供，无需 ohpm 安装。

**问题2：MapComponent未找到**
```
Error: Cannot find name 'MapComponent'
```
解决方法：确保正确导入MapComponent：`import { MapComponent, mapCommon, map } from '@kit.MapKit';`

**问题3：MapType枚举值未定义**
```
Error: 'MapType' is not defined
```
解决方法：确保导入mapCommon模块：`import { mapCommon } from '@kit.MapKit';`

**问题4：setMapType方法不存在**
```
Error: Property 'setMapType' does not exist on type 'MapComponentController'
```
解决方法：确认API版本是否为5.0.0(12)以上，setMapType方法从此版本开始支持

**问题5：权限类型错误**
```
Error: Type 'string' is not assignable to type 'Permissions'
```
解决方法：使用正确的权限类型导入：`import { Permissions } from '@kit.AbilityKit';`，并用 `Array<Permissions>` 或 `Permissions[]` 显式标注数组类型。

**问题6：Location类型不匹配**
```
Error: Type 'Location' is not assignable to parameter of type 'Location'
```
解决方法：确保使用geoLocationManager.Location类型：`import { geoLocationManager } from '@kit.LocationKit';`

**问题7：权限/AT Manager 接口缺少异常处理（ArkTS:WARN addTryCatch）**
```
WARN: ArkTS:WARN File: .../Index.ets:NN:NN
 Function may throw exceptions. Special handling is required.
```
触发接口：`abilityAccessCtrl.createAtManager().checkAccessToken`、`requestPermissionsFromUser`、`bundleManager.getBundleInfoForSelf` 等。
解决方法：将这些调用包裹在 `try { ... } catch (error) { const err = error as BusinessError; ... }` 中，并在 catch 中返回安全默认值（如 `GrantStatus.PERMISSION_DENIED`）。`.then().catch()` 仅处理 Promise reject，不能消除此告警，必须用 `try/catch` 包裹同步调用点。

**问题8：自定义位置图标资源找不到（运行期错误 1002601005）**
```
Failed to generate the icon of the customized component
```
解决方法：`MyLocationStyle.icon` 的 string 入参指向 `entry/src/main/resources/rawfile/` 下的相对路径。该 `rawfile` 目录默认不存在，需手动创建，并将图标文件（png/jpg）放入其中。传入 `custom_location.png` 时，文件须位于 `rawfile/custom_location.png`。

## 常见问题与解决方法

### Q1：地图不显示
原因：地图初始化参数设置错误、网络连接失败、权限未配置、SDK版本不兼容
解决方法：
- 检查mapOptions的position参数是否正确
- 确认网络连接正常
- 检查应用是否具有地图访问权限
- 确认SDK版本>=4.1.0(11)

### Q2：3D建筑不显示
原因：缩放级别不足、未开启3D建筑图层
解决方法：
- 确保缩放级别>=16
- 调用setBuildingEnabled(true)开启3D建筑图层
- 使用两个手指向上滑动倾斜地图

### Q3：室内图不显示
原因：缩放级别不足、未开启室内图功能、当前位置没有室内图数据
解决方法：
- 确保缩放级别>=17
- 在mapOptions中设置indoorMapEnabled: true或调用setIndoorMapEnabled(true)
- 移动到有室内图数据的建筑位置（如购物中心、博物馆）

### Q4：地形图显示不出来
原因：缩放层级不在最佳范围(5-14)，或设备为智能表
解决方法：
- 调整地图缩放层级至5-14之间
- 检查设备类型，智能表不支持地形图效果
- 使用其他地图类型替代

### Q5：切换到卫星图时报错
原因：API版本低于6.0.0(20)，卫星图和混合地图从此版本开始支持
解决方法：
- 升级HarmonyOS API版本至6.0.0(20)以上
- 使用标准地图或地形图作为替代方案
- 注意卫星图只支持中国区域

### Q6：地图上不显示我的位置图标
原因：未授予位置权限、未调用setMyLocationEnabled(true)、地图初始化失败
解决方法：
- 检查module.json5中是否声明位置权限
- 在运行时向用户申请权限
- 确认MapComponent初始化回调成功后再启用位置功能

### Q7：点击我的位置按钮无反应
原因：未启用我的位置图层、位置按钮未显示、定位服务未开启
解决方法：
- 确保调用setMyLocationEnabled(true)和setMyLocationControlsEnabled(true)
- 检查设备位置服务是否开启
- 检查是否设置了myLocationButtonClick监听（会覆盖默认行为）

### Q8：自定义位置图标不显示
原因：图标文件路径错误、图标文件未放在resources/rawfile目录
解决方法：
- 确认图标文件已正确放置在resources/rawfile目录
- 检查icon参数是否为相对于rawfile的路径（不含rawfile前缀）
- 使用常见的图片格式(png, jpg)

### Q9：位置权限申请被拒绝
原因：用户拒绝了权限申请、reason字段未配置或配置不正确
解决方法：
- 在module.json5中正确配置reason字段
- 在resources/base/element/string.json中添加权限说明文本
- 在申请权限前向用户解释为何需要位置权限
- 引导用户到设置页面手动授予权限

### Q10：我的位置图层被其他覆盖物遮挡
原因：默认情况下我的位置图层在其他覆盖物之上，从API 6.0.1(21)开始可调整
解决方法：
```typescript
this.mapController?.changeMyLocationLayerOrder(true);
```

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "subfunctions": ["map_presenting", "map_type_switch", "my_location"],
  "component": "MapComponent",
  "controller": "MapComponentController",
  "mapOptions": {
    "position": { "latitude": 39.9, "longitude": 116.4, "zoom": 10 },
    "mapType": "STANDARD"
  },
  "apis_used": [
    "MapComponent", "MapComponentController", "MapOptions", "MapEventManager",
    "setMapType", "getMapType",
    "setMyLocationEnabled", "setMyLocationControlsEnabled", "setMyLocation",
    "setMyLocationStyle", "changeMyLocationLayerOrder",
    "MapEventManager.on('myLocationButtonClick')",
    "geoLocationManager.getCurrentLocation"
  ],
  "permissions_required": ["ohos.permission.LOCATION", "ohos.permission.APPROXIMATELY_LOCATION"],
  "min_api_version": "4.1.0(11)",
  "coordinate_system": "WGS84"
}
```

## 参考文档

- [API开发指南 - 显示地图](references/map-presenting.md)
- [API开发指南 - 切换地图类型](references/map-type.md)
- [API开发指南 - 显示我的位置](references/map-location-guide.md)
- [API参考说明 - mapCommon](references/map-common.md)
- [API参考说明 - MapComponentController](references/map-map-mapcomponentcontroller.md)

## 完整示例代码

- [ArkTS示例 - 显示地图](assets/map-presenting-demo.ets)
- [ArkTS示例 - 动态切换地图类型](assets/map_type_switch_example.ets)
- [配置文件示例 - 地图类型配置](assets/map_config.json)
- [ArkTS示例 - 显示我的位置](assets/map-location-demo.ets)
- [权限配置示例 - module.json5](assets/module.json5示例)
- [字符串资源配置 - string.json](assets/string.json示例)
