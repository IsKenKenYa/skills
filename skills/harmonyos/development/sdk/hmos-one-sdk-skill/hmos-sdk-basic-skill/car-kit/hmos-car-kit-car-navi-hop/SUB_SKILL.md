---
name: hmos-car-kit-car-navi-hop
description: 实现手机导航数据流转至车机，支持碰一碰流转/上车自动流转/车内自动流转三种场景，需要配置carHopCapability能力元数据，适用于车机导航流转场景
---

# 导航流转至车机技能

## 功能描述

实现手机地图应用的导航数据流转至车机系统，包括导航目的地、途经点、路线信息等。支持三种流转场景：
- **碰一碰导航流转**：手机地图在选点/规划路线/导航页面，与车机中控屏碰一碰后流转
- **上车导航自动流转**：手机发起导航后上车，自动流转至车机
- **车内导航自动流转**：车内使用手机发起导航，自动流转至车机

地图应用需监听系统导航指令、设置导航状态、监听流转事件，完成导航数据的同步和流转。

## 使用场景

### 触发词
- "导航流转至车机"
- "碰一碰导航流转"
- "上车导航自动流转"
- "车内导航自动流转"
- "carHopNavi"
- "getOnCarNavi"
- "insideCarNavi"

### 能做
- 注册监听系统导航信息和指令（查询导航状态、接收导航指令）
- 设置导航状态（目的地、途经点、路线偏好、主题等）
- 监听智慧出行业务流转成功事件
- 处理系统导航指令（发起导航、停止导航、搜索POI等）
- 取消注册监听

### 绝不做
- 不处理非Car Kit相关的导航功能
- 不支持非手机设备的导航流转（仅支持Phone设备）
- 不处理超出导航流转范围的请求

### 补充
- 需要配置metadata能力：carHopCapability（value根据场景取carHopNavi/getOnCarNavi/insideCarNavi）
- 需申请权限：ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO、ohos.permission.ACCESS_CAR_DISTRIBUTED_ENGINE
- 仅支持Phone设备，在其他设备返回801错误码
- API版本要求：navigationInfoMgr从4.1.0(11)开始，smartMobilityCommon从5.0.0(12)开始，searchPOI指令从5.1.0(18)开始

## 调用规范和规则

### 输入约束
- 导航状态参数必填：status、naviType、destLocation、passPoint、routeIndex、routePreference、theme
- Location参数必填：name（长度[0,1024]字节）、coordType、longitude（[-180,180]）、latitude（[-90,90]）、altitude
- routeIndex：大于等于0的整数
- passPoint数组：途经点数量限制
- 监听类型数组大小：不超过255

### 执行约束
- 最大耗时：API调用应同步返回，监听回调异步执行
- 监听注册顺序：先注册SystemNavigationListener，再注册smartMobilityEvent监听
- API调用频次：导航状态变更时需及时调用updateNavigationStatus
- 应用退出时必须取消所有监听

### 内容约束
- 禁止使用无效的MapStatus值（必须使用枚举值IDLE/NAVIGATION/CRUISE/POI/ROUTE/UNAVAILABLE）
- 禁止使用无效的NaviType值（必须使用枚举值DRIVING/MOTORCYCLE/CYCLING/WALKING）
- 禁止使用无效的LocationCoordType值（必须使用GCJ02/WGS84）
- 禁止传递超过长度限制的字符串（name最大1024字节）

### 降级约束
- 权限不足：捕获201错误码，提示用户申请权限
- 设备不支持：捕获801错误码，提示仅在Phone设备可用
- 参数无效：捕获1003810001错误码，检查参数值
- 参数超限：捕获1003810002错误码，减少参数大小

## 调用流程和步骤

### 步骤1：能力配置

**前置校验**：
1. 检查应用是否已配置carHopCapability能力元数据
2. 检查是否已申请必要权限
3. 检查设备类型是否为Phone

**参数准备**：
在module.json5中配置metadata：
```json
{
  "module": {
    "abilities": [{
      "metadata": [{
        "name": "carHopCapability",
        "value": "carHopNavi"  // 或 getOnCarNavi / insideCarNavi
      }]
    }]
  }
}
```

**权限配置**：
```json
{
  "requestPermissions": [
    {"name": "ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO"},
    {"name": "ohos.permission.ACCESS_CAR_DISTRIBUTED_ENGINE"}
  ]
}
```

### 步骤2：导入模块

```typescript
import { navigationInfoMgr, smartMobilityCommon } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤3：注册监听系统导航信息和指令

**示例代码**：
```typescript
class Listener implements navigationInfoMgr.SystemNavigationListener {
  onQueryNavigationInfo(query: navigationInfoMgr.QueryType,
    args: Record<string, Object>): Promise<navigationInfoMgr.ResultData> {
    return new Promise(resolve => {
      let ret: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'execute success',
        data: args
      };
      resolve(ret);
    });
  }
  
  onReceiveNavigationCmd(command: navigationInfoMgr.CommandType,
    args: Record<string, Object>): Promise<navigationInfoMgr.ResultData> {
    return new Promise(resolve => {
      let ret: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'execute success',
        data: args
      };
      
      // 处理导航指令
      if (command === navigationInfoMgr.CommandType.START_NAVIGATION) {
        // 处理发起导航指令
        hilog.info(0x0000, 'testTag', 'Received START_NAVIGATION command');
      } else if (command === navigationInfoMgr.CommandType.STOP_NAVIGATION) {
        // 处理停止导航指令
        hilog.info(0x0000, 'testTag', 'Received STOP_NAVIGATION command');
      } else if (command === navigationInfoMgr.CommandType.SEARCH_POI) {
        // 处理POI搜索指令（5.1.0(18)新增）
        hilog.info(0x0000, 'testTag', 'Received SEARCH_POI command');
      }
      
      resolve(ret);
    });
  }
}

try {
  let navInfoController: navigationInfoMgr.NavigationController = 
    navigationInfoMgr.getNavigationController();
  navInfoController.registerSystemNavigationListener(new Listener());
  hilog.info(0x0000, 'testTag', 'Register system navigation listener success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `register system navigation listener error, error code: ${e?.code}`);
}
```

### 步骤4：注册智慧出行业务事件监听（可选）

**示例代码**：
```typescript
const callBack = (event: smartMobilityCommon.SmartMobilityEvent) => {
  hilog.info(0x0000, 'testTag', 
    'Received smart mobility event: ', JSON.stringify(event));
  
  if (event.eventName === 'hopSucceeded' && 
      event.type === smartMobilityCommon.SmartMobilityType.CAR_HOP) {
    // 处理流转成功事件
    hilog.info(0x0000, 'testTag', 'Hop succeeded, navigation transferred');
  }
};

try {
  let types: smartMobilityCommon.SmartMobilityType[] = 
    [smartMobilityCommon.SmartMobilityType.CAR_HOP];
  let awareness: smartMobilityCommon.SmartMobilityAwareness = 
    smartMobilityCommon.getSmartMobilityAwareness();
  awareness.on('smartMobilityEvent', types, callBack);
  hilog.info(0x0000, 'testTag', 'Register smart mobility event listener success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `register smart mobility event listener error, error code: ${e?.code}`);
}
```

### 步骤5：设置导航状态

**示例代码**：
```typescript
let location: navigationInfoMgr.Location = {
  name: '目的地名称',
  coordType: navigationInfoMgr.LocationCoordType.GCJ02,
  longitude: 116.397428,
  latitude: 39.90923,
  altitude: 0
};

let passPoint0: navigationInfoMgr.Location = {
  name: '途经点1',
  coordType: navigationInfoMgr.LocationCoordType.GCJ02,
  longitude: 116.407428,
  latitude: 39.91923,
  altitude: 0
};

let passPoint1: navigationInfoMgr.Location = {
  name: '途经点2',
  coordType: navigationInfoMgr.LocationCoordType.WGS84,
  longitude: 116.417428,
  latitude: 39.92923,
  altitude: 0
};

let navigationStatus: navigationInfoMgr.NavigationStatus = {
  status: navigationInfoMgr.MapStatus.NAVIGATION,
  naviType: navigationInfoMgr.NaviType.DRIVING,
  destLocation: location,
  passPoint: [passPoint0, passPoint1],
  routeIndex: 0,
  customData: 'custom navigation data',
  routePreference: [
    navigationInfoMgr.RoutePreference.TIME_FIRST,
    navigationInfoMgr.RoutePreference.MAIN_ROAD_FIRST
  ],
  theme: navigationInfoMgr.ThemeType.LIGHT
};

try {
  let navInfoController: navigationInfoMgr.NavigationController = 
    navigationInfoMgr.getNavigationController();
  navInfoController.updateNavigationStatus(navigationStatus);
  hilog.info(0x0000, 'testTag', 'Update navigation status success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `update navigation status error, error code: ${e?.code}`);
}
```

### 步骤6：取消监听

**取消系统导航监听**：
```typescript
try {
  let navInfoController: navigationInfoMgr.NavigationController = 
    navigationInfoMgr.getNavigationController();
  navInfoController.unregisterSystemNavigationListener();
  hilog.info(0x0000, 'testTag', 'Unregister system navigation listener success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `unregister system navigation listener error, error code: ${e?.code}`);
}
```

**取消智慧出行事件监听（方法1 - 不传callback）**：
```typescript
try {
  let types: smartMobilityCommon.SmartMobilityType[] = 
    [smartMobilityCommon.SmartMobilityType.CAR_HOP];
  let awareness: smartMobilityCommon.SmartMobilityAwareness = 
    smartMobilityCommon.getSmartMobilityAwareness();
  awareness.off('smartMobilityEvent', types);
  hilog.info(0x0000, 'testTag', 'Unregister smart mobility event listener success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `unregister smart mobility event listener error, error code: ${e?.code}`);
}
```

**取消智慧出行事件监听（方法2 - 传callback）**：
```typescript
try {
  let types: smartMobilityCommon.SmartMobilityType[] = 
    [smartMobilityCommon.SmartMobilityType.CAR_HOP];
  let awareness: smartMobilityCommon.SmartMobilityAwareness = 
    smartMobilityCommon.getSmartMobilityAwareness();
  awareness.off('smartMobilityEvent', types, callBack);
  hilog.info(0x0000, 'testTag', 'Unregister smart mobility event listener success');
} catch (e) {
  hilog.error(0x0000, 'testTag', 
    `unregister smart mobility event listener error, error code: ${e?.code}`);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | Permission denied | 申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO或ACCESS_CAR_DISTRIBUTED_ENGINE权限 |
| 401 | Parameter error | 检查参数类型、必填参数是否缺失、参数验证是否通过、数组大小是否超过255 |
| 801 | Capability not supported | 仅在Phone设备可用，检查设备类型 |
| 1003810001 | Invalid parameter value | 检查参数值是否有效，如MapStatus/NaviType枚举值 |
| 1003810002 | The total size of all parameters exceeds the limit | 减少参数大小，如name长度、passPoint数量 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.CarKit": "API 11+",
    "@kit.PerformanceAnalysisKit": "API 11+"
  }
}
```

### 环境要求
- HarmonyOS API版本：navigationInfoMgr需要4.1.0(11)+，smartMobilityCommon需要5.0.0(12)+，searchPOI指令需要5.1.0(18)+
- 设备类型：仅支持Phone设备
- DevEco Studio版本：建议使用最新版本

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.CarKit' or its corresponding type declarations.
```
**解决方法**：确保HarmonyOS SDK版本不低于API 11，检查module.json5配置正确

**问题2：权限未配置**
```
Error: Permission denied. (error code: 201)
```
**解决方法**：在module.json5的requestPermissions中添加必要权限

**问题3：设备不支持**
```
Error: Capability not supported. (error code: 801)
```
**解决方法**：仅在Phone设备上调用该API，其他设备类型不支持

## 常见问题与解决方法

### Q1：导航流转失败，车机未收到导航数据
**原因**：未正确设置导航状态或监听未注册
**解决方法**：
- 确保已调用registerSystemNavigationListener注册监听
- 在用户选择目的地/途经点后立即调用updateNavigationStatus
- 检查NavigationStatus参数是否完整有效

### Q2：未收到流转成功事件
**原因**：未注册smartMobilityEvent监听或事件名不匹配
**解决方法**：
- 调用awareness.on('smartMobilityEvent', types, callBack)注册监听
- 检查event.eventName是否为'hopSucceeded'
- 检查event.type是否为SmartMobilityType.CAR_HOP

### Q3：应用退出后监听未取消导致资源泄漏
**原因**：应用退出时未调用unregister方法
**解决方法**：
- 在应用退出时调用unregisterSystemNavigationListener()
- 调用awareness.off('smartMobilityEvent', types)取消监听
- 建议在页面aboutToAppear中注册监听，在aboutToDisappear中取消监听

### Q4：不同流转场景如何配置
**原因**：metadata的value取值不同
**解决方法**：
- 碰一碰导航流转：value取"carHopNavi"
- 上车导航自动流转：value取"getOnCarNavi"
- 车内导航自动流转：value取"insideCarNavi"

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "navigationTransferred": true,
  "destLocation": {
    "name": "目的地名称",
    "longitude": 116.397428,
    "latitude": 39.90923
  },
  "passPoints": 2,
  "routeIndex": 0,
  "hopEventReceived": true,
  "apiUsed": [
    "registerSystemNavigationListener",
    "on('smartMobilityEvent')",
    "updateNavigationStatus",
    "unregisterSystemNavigationListener",
    "off('smartMobilityEvent')"
  ]
}
```

## 参考文档

- [导航流转至车机开发指南](references/car-navi-hop.md)
- [配置能力开发准备](references/car-preparations.md)
- [navigationInfoMgr API参考](references/car-navigationinfomgr.md)
- [smartMobilityCommon API参考](references/car-smartmobilitycommon.md)
- [ArkTS API错误码](references/car-error-code.md)

## 完整示例代码

- [ArkTS示例代码](assets/car_navi_hop_example.ets)
- [配置文件示例](assets/module.json5)
