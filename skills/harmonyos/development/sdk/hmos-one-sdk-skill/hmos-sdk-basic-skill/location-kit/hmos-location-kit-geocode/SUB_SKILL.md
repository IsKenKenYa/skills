---
name: hmos-location-kit-geocode
description: 实现经纬度坐标与地理编码（地址描述）相互转化，支持正地理编码（地址转坐标）和逆地理编码（坐标转地址），基于@kit.LocationKit的geoLocationManager模块，需设备联网且地理编码服务可用，适用于地图标注、位置展示、地址搜索、附近POI查询等场景
---

# 正地理编码与逆地理编码技能

## 功能描述

本技能实现经纬度坐标与地理编码（地址描述）之间的相互转化，基于HarmonyOS Location Kit提供的 `@ohos.geoLocationManager` 模块。包含两个核心能力：

- **正地理编码**：将地理描述（如"上海市浦东新区xx路xx号"）转换为具体的经纬度坐标。
- **逆地理编码**：将具体的经纬度坐标转换为地理描述（包含国家、行政区划、街道、门牌号等属性）。

地理编码服务依赖后端云服务，**设备必须联网**才能正常使用。调用前应通过 `isGeocoderAvailable()` 判断服务是否可用。

> **坐标系说明**：本模块仅支持 WGS-84 坐标系。

## 使用场景

### 触发词
- "正地理编码" - 将地址描述转为经纬度坐标
- "逆地理编码" - 将经纬度坐标转为地址描述
- "地址转坐标" / "坐标转地址"
- "地理编码" / "GeoCode"
- "getAddressesFromLocation" - 逆地理编码接口
- "getAddressesFromLocationName" - 正地理编码接口
- "isGeocoderAvailable" - 查询地理编码服务可用性

### 能做
- 将经纬度坐标转化为包含国家、行政区划、街道、门牌号等属性的地理地址描述
- 将地理地址描述转化为对应的经纬度坐标
- 通过设置经纬度范围（minLatitude/minLongitude/maxLatitude/maxLongitude）缩小查询区域，提升重名地址查询准确度
- 查询地理编码与逆地理编码服务是否可用
- 设置返回结果的最大数量（maxItems）和语言（locale）

### 绝不做
- 不提供GNSS定位、网络定位等位置获取能力（需使用定位相关接口）
- 不提供地理围栏功能
- 不处理非WGS-84坐标系的数据转换
- 不在设备未联网或地理编码服务不可用时强行调用转化接口

### 补充
- X86模拟器不支持逆地理编码功能，逆地理编码需在真机验证
- 地理编码请求的 `description` 字段字符串长度不超过100
- `maxItems` 推荐值小于10
- 首批接口从 API version 9 开始支持

## 调用规范和规则

### 输入约束
- **经纬度范围**：latitude 取值 -90 到 90（正值北纬，负值南纬）；longitude 取值 -180 到 180（正值东经，负值西经）
- **地址描述长度**：`GeoCodeRequest.description` 字符串长度不超过100字符
- **maxItems**：取值范围大于等于0，推荐小于10
- **locale**：可选，"zh"代表中文，"en"代表英文，默认值从系统设置获取
- **country**（API 12+）：ISO 3166-1 alpha-2 国家码，如"CN"代表中国

### 执行约束
- 调用前必须先通过 `isGeocoderAvailable()` 判断服务可用性，不可用时禁止调用转化接口
- 设备必须联网（地理编码服务依赖后端云服务）
- 经纬度范围参数（minLatitude/minLongitude/maxLatitude/maxLongitude）需同时设置，不可部分设置

### 内容约束
- 禁止使用已废弃的 `@ohos.geolocation` 模块进行地理编码（API 9起废弃）
- 禁止假设地理编码服务一定可用，必须做可用性检查
- 禁止忽略网络异常，必须有重试或降级处理

### 降级约束
- 服务不可用：提示用户地理编码服务当前不可用，建议稍后重试或检查网络
- 查询无结果：返回空数组属正常情况，应提示用户未找到匹配结果而非报错
- 网络超时：建议增加重试机制（如重试1-2次），仍失败则提示网络异常

## 调用流程和步骤

### 步骤1：准备阶段（导入模块与可用性检查）

**前置校验**：
1. 导入 `geoLocationManager` 模块
2. 调用 `isGeocoderAvailable()` 判断地理编码服务是否可用
3. 若服务不可用，终止流程并提示用户

```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

try {
  let isAvailable: boolean = geoLocationManager.isGeocoderAvailable();
  if (!isAvailable) {
    console.error('地理编码服务不可用，请检查设备是否支持');
    return;
  }
  console.info('地理编码服务可用');
} catch (err) {
  console.error('errCode:' + (err as BusinessError).code + ', message:' + (err as BusinessError).message);
}
```

### 步骤2：逆地理编码（坐标转地址）

调用 `getAddressesFromLocation()`，将经纬度坐标转化为地理编码地址信息列表。

```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function reverseGeocode(latitude: number, longitude: number, maxItems: number = 1): Promise<void> {
  let reverseGeocodeRequest: geoLocationManager.ReverseGeoCodeRequest = {
    latitude: latitude,
    longitude: longitude,
    maxItems: maxItems
  };
  try {
    const data: Array<geoLocationManager.GeoAddress> =
      await geoLocationManager.getAddressesFromLocation(reverseGeocodeRequest);
    console.info('逆地理编码结果: ' + JSON.stringify(data));
  } catch (err) {
    let error = err as BusinessError;
    console.error('逆地理编码失败, errCode: ' + error.code + ', message: ' + error.message);
  }
}
```

### 步骤3：正地理编码（地址转坐标）

调用 `getAddressesFromLocationName()`，将地理描述转化为经纬度坐标。对于可能重名的地址，可设置经纬度范围以缩小查询区域。

```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function forwardGeocode(description: string, maxItems: number = 1): Promise<void> {
  let geocodeRequest: geoLocationManager.GeoCodeRequest = {
    description: description,
    maxItems: maxItems
  };
  try {
    const data: Array<geoLocationManager.GeoAddress> =
      await geoLocationManager.getAddressesFromLocationName(geocodeRequest);
    console.info('正地理编码结果: ' + JSON.stringify(data));
  } catch (err) {
    let error = err as BusinessError;
    console.error('正地理编码失败, errCode: ' + error.code + ', message: ' + error.message);
  }
}
```

### 步骤4：正地理编码（带经纬度范围，用于重名地址精准查询）

```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function forwardGeocodeWithRange(description: string): Promise<void> {
  let geocodeRequest: geoLocationManager.GeoCodeRequest = {
    description: description,
    maxItems: 5,
    minLatitude: 30.0,
    minLongitude: 120.0,
    maxLatitude: 32.0,
    maxLongitude: 122.0
  };
  try {
    const data: Array<geoLocationManager.GeoAddress> =
      await geoLocationManager.getAddressesFromLocationName(geocodeRequest);
    if (data.length === 0) {
      console.warn('未找到匹配的地址信息');
      return;
    }
    console.info('精准查询结果: ' + JSON.stringify(data));
  } catch (err) {
    let error = err as BusinessError;
    console.error('查询失败, errCode: ' + error.code + ', message: ' + error.message);
  }
}
```

### 步骤5：错误处理与降级

```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function geocodeWithFallback(request: geoLocationManager.ReverseGeoCodeRequest): Promise<void> {
  const MAX_RETRY = 2;
  for (let i = 0; i < MAX_RETRY; i++) {
    try {
      const data: Array<geoLocationManager.GeoAddress> =
        await geoLocationManager.getAddressesFromLocation(request);
      if (data.length > 0) {
        console.info('查询成功: ' + JSON.stringify(data));
        return;
      }
    } catch (err) {
      let error = err as BusinessError;
      if (error.code === 3301000) {
        console.error('位置服务不可用，停止重试');
        return;
      }
      console.warn('第' + (i + 1) + '次查询失败: ' + error.message);
    }
  }
  console.warn('重试次数已达上限，地理编码服务暂不可用，请检查网络后重试');
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误（必填参数未指定、参数类型错误、参数校验失败） | 检查请求参数类型和取值范围，确保必填参数已设置 |
| 801 | 设备能力不支持（设备无地理编码芯片或能力） | 通过 `isGeocoderAvailable()` 提前判断，不支持时降级处理 |
| 3301000 | 位置服务不可用 | 检查位置服务是否启动正常，建议增加重试机制 |
| 3301300 | 逆地理编码查询失败 | 检查网络连接是否正常；X86模拟器不支持，建议真机验证 |
| 3301400 | 地理编码查询失败 | 检查请求参数是否正确，或检查网络状态后重试 |

> 通用错误码请参考 [位置服务错误码](references/errorcode-geolocationmanager.md)。

## 编译和修复问题

### 依赖声明

**module.json5 权限配置**：
地理编码与逆地理编码本身不需要位置权限（区别于GNSS/网络定位），但由于地理编码服务依赖后端云服务，应用必须声明网络访问权限 `ohos.permission.INTERNET`，否则在真机上调用转化接口会因网络不可达而失败。详细位置权限申请请参考 [申请位置权限开发指导](references/location-permission-guidelines.md)。

```json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "requestPermissions": [
      {
        // 地理编码依赖后端云服务，必须声明网络权限
        "name": "ohos.permission.INTERNET",
        "reason": "$string:reason_internet",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "always"
        }
      }
    ],
    "abilities": [
      {
        "name": "EntryAbility",
        "srcEntry": "./ets/entryability/EntryAbility.ets",
        "startWindowIcon": "$media:startIcon",
        "startWindowBackground": "$color:start_window_background"
      }
    ]
  }
}
```

> **说明**：`ohos.permission.INTERNET` 为 system_grant 级别权限，无需用户动态授权，声明后系统自动授予。

### 环境要求
- HarmonyOS API version 9 及以上
- SystemCapability.Location.Location.Geocoder 系统能力
- 设备需联网（地理编码服务依赖后端云服务）
- X86模拟器不支持逆地理编码，需真机验证

### 常见编译问题

**问题1：导入模块报错 "Cannot find module '@kit.LocationKit'"**
```
Error: Cannot find module '@kit.LocationKit' or its corresponding type declarations.
```
**解决方法**：确保项目 SDK 版本支持 API 9+，检查 `oh-package.json5` 中 HarmonyOS SDK 版本配置。

**问题2：类型 "ReverseGeoCodeRequest" 不存在**
```
Error: Property 'ReverseGeoCodeRequest' does not exist on type...
```
**解决方法**：确保导入语句为 `import { geoLocationManager } from '@kit.LocationKit';`，类型通过 `geoLocationManager.ReverseGeoCodeRequest` 访问。

**问题3：服务类示例无法直接运行**
```
assets/geocode_example.ets 中的 GeocodeService 是一个独立类，导出形式为 export { GeocodeService, main }，
直接放入工程不会在启动页面显示，需要由 ArkUI @Entry 页面调用。
```
**解决方法**：将 `GeocodeService` 作为工具类引入，在 `@Entry @Component` 页面的按钮回调中调用其异步方法，并通过 `@State` 变量展示结果。完整 ArkUI 页面集成示例见 [ArkUI 页面集成示例](assets/geocode_page_example.ets)。

**问题4：真机调用报网络错误（编译通过但运行失败）**
```
编译通过，但 getAddressesFromLocation / getAddressesFromLocationName 在真机上报 3301300 / 3301400。
```
**解决方法**：在 `module.json5` 的 `requestPermissions` 中声明 `ohos.permission.INTERNET`（system_grant，自动授予），并确认设备已联网。X86 模拟器不支持逆地理编码，须真机验证。

## 常见问题与解决方法

### Q1：`isGeocoderAvailable()` 返回 false
**原因**：设备不支持地理编码能力，或位置服务未正常启动。
**解决方法**：
- 检查设备是否具备 `SystemCapability.Location.Location.Geocoder` 能力
- 确认设备位置服务开关已开启
- X86模拟器可能不支持该能力，建议使用真机

### Q2：逆地理编码返回错误码 3301300
**原因**：网络不可用，或使用 X86 模拟器调试（模拟器不支持逆地理编码）。
**解决方法**：
- 检查设备网络连接是否正常
- 切换到真机进行验证
- 增加重试机制

### Q3：正地理编码返回错误码 3301400
**原因**：请求参数有误，或根据参数无法查到结果，或网络卡顿。
**解决方法**：
- 检查 `description` 字段是否合法（长度不超过100）
- 检查网络状态后重试
- 尝试设置经纬度范围缩小查询区域

### Q4：`minLatitude` 等范围参数设置后报错
**原因**：经纬度范围参数必须同时设置，不能只设置部分。
**解决方法**：
- `minLatitude`、`minLongitude`、`maxLatitude`、`maxLongitude` 四个参数需同时设置
- 如果 `minLatitude` 有值，则其余三个参数必填

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "geocodeType": "reverse | forward",
  "resultCount": 1,
  "addresses": [
    {
      "latitude": 31.12,
      "longitude": 121.11,
      "placeName": "地址描述",
      "countryName": "中国",
      "administrativeArea": "上海市",
      "locality": "上海市",
      "subLocality": "浦东新区"
    }
  ],
  "apiUsed": [
    "geoLocationManager.isGeocoderAvailable",
    "geoLocationManager.getAddressesFromLocation",
    "geoLocationManager.getAddressesFromLocationName"
  ]
}
```

## 参考文档

- [正地理编码与逆地理编码开发指导](references/geocode-guidelines.md)
- [@ohos.geoLocationManager (位置服务) API参考](references/js-apis-geoLocationManager.md)
- [位置服务错误码](references/errorcode-geolocationmanager.md)
- [申请位置权限开发指导](references/location-permission-guidelines.md)

## 完整示例代码

- [ArkTS 服务类示例（Promise异步，含重试与降级）](assets/geocode_example.ets)
- [ArkUI 页面集成示例（@Entry 页面调用服务类并展示结果）](assets/geocode_page_example.ets)

> **使用建议**：`geocode_example.ets` 提供可复用的 `GeocodeService` 工具类；`geocode_page_example.ets` 演示如何在 `@Entry @Component` 页面中引入该服务并通过按钮触发正/逆地理编码、用 `@State` 展示结果。两者配合即可作为可运行工程入口。
