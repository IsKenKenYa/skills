---
name: hmos-map-kit-map-picker
description: 集成HarmonyOS Map Kit地图场景化控件(地点详情展示/地点选取/区划选择)，提供POI详情、导航打车入口、地图选点、行政区划树状选择能力，仅支持手机/平板/PC/2in1/Car设备且需Stage模型及API 4.1.0+，适用于外卖配送定位、打车寻址、地址填写、POI详情展示、行政区划选择场景
---

# Map Kit 地图Picker技能

## 功能描述

本技能提供HarmonyOS Map Kit的sceneMap命名空间下三个场景化控件的集成能力，开发者无需自行开发地图页面，即可实现地点详情展示、地点选取和区划选择功能。三个控件均封装了地图显示、位置搜索等复杂逻辑，通过异步Promise回调返回结果。

**子功能一览**：

| 子功能 | API | 起始版本 | 用途 |
|--------|-----|----------|------|
| 地点详情展示 | sceneMap.queryLocation | 4.1.0(11) | 展示POI详情，提供导航/打车入口 |
| 地点选取 | sceneMap.chooseLocation | 4.1.0(11) | 地图交互选点，返回坐标/名称/地址 |
| 区划选择 | sceneMap.selectDistrict | 5.0.0(12) | 树状结构化选择行政区划 |

**通用约束**：
- 设备支持：Phone、Tablet、PC/2in1、Car（Car从API 26.0.0开始支持），不支持Wearable
- 模型约束：仅Stage模型可用，必须在ArkUI页面上下文中调用
- 元服务：三个接口均支持在元服务中使用
- 系统能力：SystemCapability.Map.Core

## 使用场景

### 触发词
- "地点详情" / "POI详情" / "queryLocation"
- "地点选取" / "选择位置" / "地图选点" / "chooseLocation"
- "区划选择" / "选择省市区" / "选择城市" / "selectDistrict"
- "地图Picker" / "地图场景化控件"

### 能做
- 通过siteId或坐标+名称拉起地点详情展示控件，附带导航和打车服务入口
- 拉起地图地点选取界面，用户交互选择位置并获取坐标、名称、地址、POI ID
- 设置地图初始中心点、搜索控件、附近POI展示、地图快照返回
- 拉起区划选择页面，支持树状结构化选择行政区划，支持子窗模式适配宽屏
- 设置国家码限制区划范围，设置最大显示层级限制选择深度
- 自定义主题颜色（brand）、多语言、转场动效时间、关闭事件回调

### 绝不做
- 不支持Wearable设备
- 不在非Stage模型下使用，不在非ArkUI页面上下文中调用
- 不支持自定义地图样式或地图交互事件回调（缩放/拖动）
- 地点选取不支持多点选择（一次只选一个位置）
- 不使用不符合ISO 3166-1 alpha-2规则的国家码
- 不在子线程中调用，不传入无效的UIAbilityContext

### 补充
- 地点详情：siteId和location+name两组参数至少传入一组，都传时以siteId为主
- 地点选取：未设置location时使用设备当前位置，未获取到则默认以故宫博物院为中心点
- 区划选择：未设置countryCode时显示全球区划，异常值参数按默认值处理
- themeColor从5.0.3(15)开始支持，cancelCallback从5.0.3(15)开始支持
- transitionDuration从6.0.2(22)开始支持，2in1设备不显示转场动效，该配置不生效
- 区划选择maxAdminLevel从6.1.1(24)开始支持，subWindowEnabled为true时transitionDuration不生效

## 调用规范和规则

### 输入约束

**通用参数约束**：
- location：latitude范围[-90, 90]，longitude范围[-180, 180]
- language：必须为地图Picker支持的语言代码，未设置默认系统语言
- transitionDuration：取值范围[0, Number.MAX_VALUE)，默认-1，异常值按默认值处理
- context：必须为有效的UIAbilityContext（queryLocation/chooseLocation）或common.Context（selectDistrict）

**queryLocation专属参数**（LocationQueryOptions）：
- siteId：string，可选，POI ID（可从MapEventManager的poiClick事件获取）
- location：可选，无siteId时使用坐标查询
- name/address：可选，无siteId时作为location的名称/地址标注
- showBusiness：boolean，默认true，是否显示商业信息（打车），6.0.0(20)开始生效

**chooseLocation专属参数**（LocationChoosingOptions）：
- searchEnabled：boolean，默认false，是否展示搜索控件
- showNearbyPoi：boolean，默认false，是否展示附近POI
- poiTypes：Array<string>，指定展示的POI类别（HwLocationType枚举）
- snapshotEnabled：boolean，默认false，是否返回地图快照（5.0.0(12)起）

**selectDistrict专属参数**（DistrictSelectOptions）：
- countryCode：string，必须符合ISO 3166-1 alpha-2（如"CN"代表中国）
- address：string，指定地址查询，长度不超过200字符
- subWindowEnabled：boolean，默认false，是否子窗显示（5.0.3(15)起）
- maxAdminLevel：number，取值1-5，最大显示层级（6.1.1(24)起）

### 执行约束
- 调用方式：异步Promise，需用then/catch或async/await处理
- 必须在UI主线程调用
- 调用次数无限制，但建议避免短时间内频繁调用
- selectDistrict最大耗时约10秒

### 内容约束
- 禁止使用无效的国家码（selectDistrict会返回1002600012错误）
- 禁止对chooseLocation返回的PixelMap进行未经授权的持久化存储
- 必须处理BusinessError，不能忽略错误处理

### 降级约束
- 设备不支持（801）：提示用户设备不支持，提供自定义替代UI
- 网络失败（1002600002）：提示检查网络，提供重试或离线数据
- 权限未开启（1002600004）：引导用户在设置中开启地图权限
- 认证失败（1002600003）：检查应用配置、签名证书、API Key
- 参数无效（401）：校验参数类型和取值范围后重试

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认设备类型（仅phone/tablet/2in1/Car，不支持Wearable）
2. 确认API版本（queryLocation/chooseLocation >= 4.1.0(11)，selectDistrict >= 5.0.0(12)）
3. 确认在Stage模型下运行
4. 确认在ArkUI页面上下文中调用
5. 确认Map Kit服务已开通且应用已完成认证

**模块导入**：
```typescript
import { sceneMap } from '@kit.MapKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
```

### 步骤2：调用地点详情展示API（queryLocation）

方式一：通过siteId查询（siteId可从MapEventManager的poiClick事件获取）：
```typescript
let queryLocationOptions: sceneMap.LocationQueryOptions = {
  siteId: "922207154068557824"
};

sceneMap.queryLocation(
  this.getUIContext().getHostContext() as common.UIAbilityContext,
  queryLocationOptions
).then(() => {
  console.info("QueryLocation", "Succeeded in querying location.");
}).catch((err: BusinessError) => {
  console.error("QueryLocation", `Failed, code: ${err.code}, message: ${err.message}`);
});
```

方式二：通过坐标+名称查询（无siteId时使用），并可附加可选参数：
```typescript
let queryLocationOptions: sceneMap.LocationQueryOptions = {
  location: { latitude: 39.9175, longitude: 116.3972 },
  name: '故宫博物院',
  address: '北京市东城区景山前街4号',
  language: "zh",
  showBusiness: true,
  cancelCallback: () => {
    console.info("QueryLocation", "Location details control closed");
  },
  transitionDuration: 300
};

sceneMap.queryLocation(
  this.getUIContext().getHostContext() as common.UIAbilityContext,
  queryLocationOptions
).then(() => {
  console.info("QueryLocation", "Succeeded in querying location.");
}).catch((err: BusinessError) => {
  console.error("QueryLocation", `Failed, code: ${err.code}, message: ${err.message}`);
});
```

### 步骤3：调用地点选取API（chooseLocation）

拉起地图选点界面，返回用户选中位置的详细信息（坐标、名称、地址、POI ID等）：
```typescript
let locationChoosingOptions: sceneMap.LocationChoosingOptions = {
  location: { latitude: 39.91804051376904, longitude: 116.3970536796932 },
  searchEnabled: true,
  showNearbyPoi: true,
  language: 'zh',
  poiTypes: ['RESTAURANT', 'HOTEL'],
  snapshotEnabled: false
};

async function chooseLocation(
  context: common.UIAbilityContext,
  options: sceneMap.LocationChoosingOptions
): Promise<sceneMap.LocationChoosingResult | null> {
  try {
    if (!context) {
      throw new Error('UIAbilityContext不能为空');
    }
    const result = await sceneMap.chooseLocation(context, options);
    console.info('ChooseLocation', `选中地点: ${result.name}, 地址: ${result.address}`);
    console.info('ChooseLocation', `坐标: ${result.location.latitude}, ${result.location.longitude}`);
    return result;
  } catch (error) {
    const err = error as BusinessError;
    console.error('ChooseLocation', `失败，错误码: ${err.code}，信息: ${err.message}`);
    return null;
  }
}

// 在UI组件中调用
Button('选择地点')
  .onClick(async () => {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const result = await chooseLocation(context, locationChoosingOptions);
    if (result) {
      // 处理选中结果：result.siteId / result.name / result.address / result.location
    }
  });
```

### 步骤4：调用区划选择API（selectDistrict）

拉起区划选择页面，支持树状结构化选择行政区划，可通过子窗模式适配宽屏设备：
```typescript
let districtSelectOptions: sceneMap.DistrictSelectOptions = {
  countryCode: "CN",          // ISO 3166-1 alpha-2国家码
  language: "zh",            // 页面语言
  address: "河南",           // 初始地址（可选）
  subWindowEnabled: false,   // 子窗模式，宽屏设备建议true
  maxAdminLevel: 3,          // 最大显示层级1-5（6.1.1(24)起）
  transitionDuration: 300,   // 转场动效时间（6.0.2(22)起）
  cancelCallback: () => {
    console.info("SelectDistrict", "District selection cancelled");
  }
};

async function selectDistrict(
  context: common.Context,
  options: sceneMap.DistrictSelectOptions
): Promise<sceneMap.DistrictSelectResult | null> {
  try {
    const result = await sceneMap.selectDistrict(context, options);
    if (result.districts && result.districts.length > 0) {
      // districts数组按层级顺序排列（省->市->区/县->街道）
      const fullPath = result.districts.map(d => d.name).join(' ');
      const adminCodes = result.districts.map(d => d.adminCode);
      console.info("SelectDistrict", `Selected: ${fullPath}`);
      console.info("SelectDistrict", `Address: ${result.addressDescription}`);
    }
    return result;
  } catch (error) {
    const err = error as BusinessError;
    console.error("SelectDistrict", `Failed, code: ${err.code}, message: ${err.message}`);
    return null;
  }
}

// 在UI组件中调用
const result = await selectDistrict(
  this.getUIContext().getHostContext(),
  districtSelectOptions
);
```

### 步骤5：错误处理与降级

```typescript
function handleMapPickerError(err: BusinessError, feature: string): void {
  switch (err.code) {
    case 401:
      console.error(`[${feature}]`, "Invalid input parameter. 检查参数类型和取值范围");
      break;
    case 801:
      console.error(`[${feature}]`, "Capability not supported. 设备不支持，提供降级UI");
      break;
    case 1002600001:
      console.error(`[${feature}]`, "System internal error. 稍后重试");
      break;
    case 1002600002:
      console.error(`[${feature}]`, "Failed to connect to Map Kit server. 检查网络连接");
      break;
    case 1002600003:
      console.error(`[${feature}]`, "App authentication failed. 检查应用配置和API Key");
      break;
    case 1002600004:
      console.error(`[${feature}]`, "Map permission not enabled. 引导用户开启权限");
      break;
    case 1002600012:
      console.error(`[${feature}]`, "Country code not supported. 使用支持的country code");
      break;
    default:
      console.error(`[${feature}]`, `Unknown error: ${err.code}, ${err.message}`);
  }
}

// 降级方案：设备不支持时提供自定义替代UI
async function selectDistrictWithFallback(
  context: common.Context,
  options: sceneMap.DistrictSelectOptions
): Promise<sceneMap.DistrictSelectResult | null> {
  try {
    return await sceneMap.selectDistrict(context, options);
  } catch (error) {
    const err = error as BusinessError;
    if (err.code === 801) {
      console.warn("Device not supported, using fallback selector");
      return null; // 由调用者提供省市区三级联动列表等替代方案
    }
    if (err.code === 1002600002) {
      console.warn("Network error, using offline data");
      return null; // 从本地数据库加载区划数据
    }
    throw error;
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 401 | Invalid input parameter. 输入参数无效 | 检查参数类型和取值范围，latitude在[-90,90]，longitude在[-180,180]，countryCode符合ISO 3166-1 alpha-2 |
| 801 | Capability not supported. 设备能力不支持 | 检查设备类型，仅支持phone/tablet/2in1/Car，不支持Wearable，提供降级方案 |
| 1002600001 | System internal error. 系统内部错误 | 重试操作，持续失败联系技术支持 |
| 1002600002 | Failed to connect to Map Kit server. 连接地图服务器失败 | 检查网络连接，确保设备可访问互联网 |
| 1002600003 | App authentication failed. 应用认证失败 | 检查应用签名、证书、API Key配置，确保已在AppGallery Connect注册 |
| 1002600004 | The Map permission is not enabled. 地图权限未开启 | 引导用户在系统设置中开启地图权限 |
| 1002600012 | The country code is not supported. 不支持的国家码 | 使用符合ISO 3166-1 alpha-2标准的country code（仅selectDistrict） |

## 编译和修复问题

### 依赖声明

**module.json5权限配置**（可编译）：
```json5
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": ["phone", "tablet", "2in1"],
    "requestPermissions": [
      {
        "name": "ohos.permission.INTERNET",
        "reason": "$string:internet_permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```
> 说明：`reason` 字段引用的字符串资源必须在 `resources/base/element/string.json` 中定义（如 `internet_permission_reason`），否则编译期资源检查报错。Car 设备需在 `deviceTypes` 中追加 `"car"`（API 26.0.0+）。

**build-profile.json5 关键配置**（6.1.1(24) 可编译）：
```json5
{
  "app": {
    "products": [
      {
        "name": "default",
        "targetSdkVersion": "6.1.1(24)",
        "compatibleSdkVersion": "6.1.1(24)",
        "runtimeOS": "HarmonyOS",
        "buildOption": {
          "strictMode": {
            "caseSensitiveCheck": true,
            "useNormalizedOHMUrl": true
          }
        }
      }
    ]
  }
}
```
> 说明：`compatibleSdkVersion` 必须 >= 5.0.0(12) 才能 selectDistrict 编译通过；推荐使用 6.1.1(24) 以获得 maxAdminLevel/transitionDuration 等新参数支持。

### 环境要求
- HarmonyOS SDK：queryLocation/chooseLocation >= 4.1.0(11)，selectDistrict >= 5.0.0(12)（推荐 6.1.1(24)）
- DevEco Studio：最新版本（内置 hvigor + ohpm 工具链）
- 开发语言：ArkTS（Stage 模型）
- 运行模型：Stage模型
- 设备类型：Phone、Tablet、PC/2in1、Car（从26.0.0开始）

### 编译流程

**步骤1：静态语法检查**（编辑后执行一次，比完整构建更快定位问题）
```bash
# 在项目根目录执行，--fix 可自动修复高置信度错误
```
- 通过标志：`No errors found in N file(s).`
- 如有错误，按 P0(语法/类型)→P1(废弃API)→P2(警告) 优先级修复后重新检查

**步骤2：构建项目**
```bash
# 在项目根目录执行，默认 debug 模式
```
- 通过标志：`BUILD SUCCESSFUL` + `Build completed successfully`
- 首次构建约 2~3 分钟（含 hvigor daemon 启动 + ohpm install）
- 增量构建：未改动源码时任务显示 `UP-TO-DATE`，秒级完成

**步骤3：构建产物路径**
```
entry/build/default/outputs/default/entry-default-unsigned.hap   # 单模块 HAP（未签名）
entry/build/default/outputs/default/app/entry-default.hap        # 合并后的 HAP
build/outputs/default/MapPicker-default-unsigned.app             # 整 App 包（未签名）
```
> 说明：未配置 signingConfigs 时产物为 `*-unsigned.*`，属预期警告非错误。

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.MapKit' or its corresponding type declarations.
```
解决：确认HarmonyOS SDK版本满足要求，在build-profile.json5中配置正确的API版本（`compatibleSdkVersion >= 5.0.0(12)`），执行 `ohpm install` 同步依赖。

**问题2：API不存在**
```
Error: Property 'selectDistrict' does not exist on type 'typeof sceneMap'.
```
解决：确认SDK版本（selectDistrict需5.0.0(12)+），检查import语句`import { sceneMap } from '@kit.MapKit'`，清理项目重新编译。

**问题3：Context类型错误**
```
Error: Type 'Context' is not assignable to parameter of type 'UIAbilityContext'.
```
解决：queryLocation/chooseLocation需用`this.getUIContext().getHostContext() as common.UIAbilityContext`；selectDistrict用`this.getUIContext().getHostContext()`（参数类型为common.Context）。

**问题4：权限未开启（运行期错误）**
```
Error: The Map permission is not enabled (1002600004).
```
解决：在module.json5中声明ohos.permission.INTERNET权限，在AppGallery Connect开通Map Kit服务并配置API Key。

**问题5：签名配置警告（非错误，不阻断编译）**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured in current project.
```
解决：此为警告，构建仍会成功并产出 `*-unsigned.hap`。

**问题6：资源引用缺失**
```
Error: The resource name 'internet_permission_reason' does not exist.
```
解决：module.json5 中 `reason`/`description` 引用的字符串必须在 `entry/src/main/resources/base/element/string.json` 中定义，且 key 完全一致（区分大小写）。

## 常见问题与解决方法

### Q1：控件无法拉起
原因：UIAbilityContext无效或为空、设备不支持、未在ArkUI页面上下文中调用。
解决：确保在UI组件中通过`this.getUIContext().getHostContext()`获取上下文，检查设备类型和API版本。

### Q2：地图显示为空白
原因：网络连接失败、地图权限未开启、应用认证失败。
解决：检查设备网络连接状态，在系统设置中开启地图权限，检查应用签名和AppGallery Connect配置。

### Q3：selectDistrict返回的国家码不支持（1002600012）
原因：countryCode格式错误或不在支持列表中。
解决：使用符合ISO 3166-1 alpha-2标准的国家码（2位字母，如"CN"、"US"），参考地图Picker支持语言文档。

### Q4：如何在宽屏设备上使用子窗模式
解决：设置`subWindowEnabled: true`启用子窗模式，适配宽屏设备。注意当subWindowEnabled为true时，transitionDuration配置不生效。

### Q5：如何限制区划选择深度
解决：从API 6.1.1(24)起，通过maxAdminLevel参数设置（取值1-5），如maxAdminLevel: 3限制到区/县级。

### Q6：如何获取完整行政区划路径
解决：result.districts数组按层级顺序排列，通过`result.districts.map(d => d.name).join(' ')`获取完整路径，也可获取d.adminCode行政区划码。

### Q7：transitionDuration不生效
原因：2in1设备不显示转场动效；subWindowEnabled为true时该配置不生效；异常值按默认-1处理。
解决：确认设备类型和参数组合，2in1设备上该配置为预期行为。

## 输出结果报告

执行成功后，各子功能输出信息如下：

**queryLocation**（Promise<void>，无返回数据，仅拉起控件）：
```json
{
  "status": "success",
  "feature": "Location details displayed",
  "apiUsed": "sceneMap.queryLocation",
  "controls": { "navigation": "available", "taxiService": "available if showBusiness is true" }
}
```

**chooseLocation**（Promise<LocationChoosingResult>）：
```typescript
interface LocationChoosingResult {
  siteId?: string;            // 选点地点ID（非POI则不返回）
  location: { latitude: number; longitude: number };  // 必填
  name?: string;              // POI名称（非POI返回"标记点"）
  address: string;            // 必填
  addressComponent?: { province?: string; city?: string; district?: string; street?: string; streetNumber?: string };
  zoom?: number;              // 缩放层级[2,20]（5.0.0(12)起）
  snapshot?: image.PixelMap;  // 地图快照（5.0.0(12)起）
}
```

**selectDistrict**（Promise<DistrictSelectResult>）：
```json
{
  "status": "success",
  "selectedDistricts": [
    { "name": "北京市", "adminLevel": "ADMINISTRATIVE_AREA_LEVEL_1", "adminCode": "110000", "cityCode": "010", "countryCode": "CN" },
    { "name": "朝阳区", "adminLevel": "ADMINISTRATIVE_AREA_LEVEL_3", "adminCode": "110105", "cityCode": "010", "countryCode": "CN" }
  ],
  "addressDescription": "北京市朝阳区",
  "apiUsed": "sceneMap.selectDistrict"
}
```

District的adminLevel取值：COUNTRY（国家）、ADMINISTRATIVE_AREA_LEVEL_1（省份）、ADMINISTRATIVE_AREA_LEVEL_2（城市）、ADMINISTRATIVE_AREA_LEVEL_3（区/县）、ADMINISTRATIVE_AREA_LEVEL_4（街道）。

## 参考文档

- [sceneMap API参考](references/map-scenemap.md) - sceneMap命名空间完整API参考（queryLocation/chooseLocation/selectDistrict及参数类型）
- [地点详情开发指南](references/map-location-details.md) - queryLocation场景介绍与开发步骤
- [地点选取开发指南](references/map-location-selecting-guide.md) - chooseLocation场景介绍与开发步骤
- [区划选择开发指南](references/map-location-division-guide.md) - selectDistrict场景介绍与开发步骤

## 完整示例代码

- [地点详情展示示例](assets/location_details_example.ets) - queryLocation完整示例（siteId查询、坐标查询、全参数、校验、重试）
- [地点选取示例](assets/location_choosing_example.ets) - chooseLocation完整示例（基本选取、自定义参数、地图快照）
- [区划选择完整示例](assets/district-select-complete.ets) - selectDistrict完整示例（基础、限层级、指定地址、子窗模式）
- [区划选择子窗模式示例](assets/district-select-subwindow.ets) - selectDistrict子窗模式与设备类型判断
