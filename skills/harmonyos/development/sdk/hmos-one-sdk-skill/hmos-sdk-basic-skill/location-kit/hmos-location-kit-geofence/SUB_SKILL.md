---
name: hmos-location-kit-geofence
description: 创建和管理HarmonyOS地理围栏（端侧GNSS圆形围栏创建/监听/删除与云侧FenceExtensionAbility事件接收），支持进入/退出/徘徊事件通知；端侧依赖GNSS芯片仅室外开阔区域准确最大1000围栏API 12+，云侧需AGC平台配置围栏策略API 14+仅Stage模型；适用于企业区域提醒、商圈营销、POI推送、位置打卡场景
---

# HarmonyOS 地理围栏开发指导技能

## 功能描述

本技能提供HarmonyOS地理围栏的完整开发指导，涵盖端侧GNSS地理围栏和云侧围栏扩展能力两条技术路线。端侧通过`geoLocationManager.addGnssGeofence`创建圆形围栏并监听进出事件；云侧通过继承`FenceExtensionAbility`接收AGC平台推送的围栏事件通知。

### 核心能力

- **端侧GNSS围栏**：创建圆形地理围栏（圆心坐标+半径+存活时间），监听进入/退出/徘徊事件
- **云侧围栏扩展**：继承FenceExtensionAbility接收系统围栏事件，执行业务逻辑并推送通知
- **围栏事件处理**：系统通知或应用回调两种处理方式，支持异步业务处理
- **围栏生命周期管理**：添加返回围栏ID，删除取消订阅，存活时间到期自动失效

### 技术限制

| 维度 | 端侧GNSS围栏 | 云侧围栏扩展 |
|------|-------------|-------------|
| 围栏形状 | 仅圆形 | AGC平台配置（商圈/景点等） |
| 依赖条件 | GNSS芯片支持，室外开阔区域 | AGC平台开通定位服务并配置围栏策略 |
| 最大围栏数 | 1000个 | 由AGC平台管理 |
| 监听事件 | 最多3种（ENTER/EXIT/DWELL） | 由围栏策略决定 |
| API版本 | API 12+ | API 14+ |
| 模型要求 | Stage模型 | 仅Stage模型 |
| 权限 | LOCATION + APPROXIMATELY_LOCATION | APPROXIMATELY_LOCATION + NOTIFICATION_CONTROLLER |
| 回调耗时 | 无硬性限制 | onFenceStatusChange不超过5秒 |

## 使用场景

### 触发词
- "创建地理围栏" / "GNSS围栏" / "圆形围栏" - 端侧GNSS围栏创建
- "添加围栏" / "删除围栏" - 围栏管理操作
- "监听围栏事件" - 围栏进出事件监听
- "云侧围栏" / "FenceExtensionAbility" / "围栏扩展" - 云侧围栏事件接收
- "企业围栏提醒" / "商圈营销" / "POI推送" / "位置打卡" - 典型应用场景

### 能做
- 创建端侧GNSS圆形围栏，指定圆心坐标（纬度、经度）、半径和存活时间
- 监听端侧围栏事件：进入（ENTER）、退出（EXIT）、徘徊（DWELL）
- 配置围栏事件触发的系统通知或应用回调
- 添加围栏获取围栏ID，使用围栏ID删除围栏
- 继承FenceExtensionAbility接收云侧围栏事件通知
- 在云侧围栏回调中解析围栏ID、事件类型、POI附加信息
- 云侧围栏事件中发送本地通知并启动指定Ability

### 绝不做
- 不创建非圆形围栏（多边形、矩形等端侧不支持）
- 不处理室内或非开阔区域的端侧围栏事件（GNSS信号弱不准确）
- 不在端侧创建或修改云侧围栏配置（围栏由AGC平台管理）
- 不在onFenceStatusChange回调中执行超过5秒的同步耗时操作
- 不在云侧围栏回调中执行文件IO、同步网络请求等阻塞操作
- 不手动创建FenceExtensionAbility实例（由系统管理生命周期）
- 不处理设备不支持GNSS围栏功能的情况（返回错误码801，需降级提示）

### 补充
- 端侧围栏坐标使用WGS84坐标系，纬度范围-90到90，经度范围-180到180
- 端侧围栏存活时间以毫秒为单位，到期后自动失效
- 端侧围栏ID在addGnssGeofence成功后返回，需保存用于后续删除
- 云侧围栏additions参数包含poiId（围栏唯一标识）、policyType（策略类型）、policyResult（策略结果）
- 云侧围栏策略类型：'0'-普通策略，'1'-标签策略
- 云侧围栏事件由系统主动推送，应用无需主动申请定位
- FenceExtensionAbility在围栏事件触发时创建，处理完成后销毁

## 调用规范和规则

### 输入约束

**端侧GNSS围栏**：
- 围栏圆心纬度：number类型，范围-90到90（WGS84坐标系）
- 围栏圆心经度：number类型，范围-180到180（WGS84坐标系）
- 围栏半径：number类型，大于0米
- 围栏存活时间：number类型，大于0毫秒
- 监听事件类型：Array<GeofenceTransitionEvent>，最多3种
- 通知对象数量：与监听事件数量一致（可选参数）
- 回调函数：必须提供geofenceTransitionCallback

**云侧围栏扩展**：
- transition对象：必须包含geofenceId（number）和transitionEvent（GeofenceTransitionEvent枚举）
- additions参数：Record<string, string>，值字符串长度不超过1024字符
- onFenceStatusChange返回Promise<void>，支持异步处理

### 执行约束

| 约束项 | 端侧 | 云侧 |
|--------|------|------|
| 异步方式 | Promise异步回调 | async/await，回调不超过5秒 |
| 通知数量 | 与监听事件一致 | 单次事件最多1条 |
| 设备要求 | GNSS芯片支持 | API 14+设备 |
| 位置开关 | 必须开启 | 系统推送，无需主动开启 |
| 实例管理 | 应用自行管理围栏ID | 系统管理FenceExtensionAbility实例 |

### 内容约束
- 禁止使用非圆形围栏配置（端侧）
- 禁止超出坐标范围值（纬度-90~90，经度-180~180）
- 禁止设置负数半径或存活时间
- 禁止超出最大围栏数量限制（端侧1000个）
- 禁止在设备不支持时强制添加端侧围栏
- 禁止在onFenceStatusChange中执行同步耗时操作
- 禁止在云侧回调中申请敏感权限（电话、短信等）
- 通知内容不应包含敏感个人信息

### 降级约束

| 错误场景 | 错误码 | 降级策略 |
|---------|--------|---------|
| 设备不支持GNSS围栏 | 801 | 提示设备不支持，建议更换设备 |
| 权限不足 | 201 | 提示申请位置权限 |
| 参数错误 | 401 | 检查参数类型和范围 |
| 位置开关关闭 | 3301100 | 提示用户开启位置开关 |
| 位置服务不可用 | 3301000 | 增加重试机制 |
| 围栏数量超限 | 3301601 | 删除多余围栏后再添加 |
| 围栏ID错误 | 3301602 | 使用正确围栏ID |
| ExtensionAbility未注册 | 16000007 | 检查module.json5配置 |
| 通知发布失败 | 2300001 | 记录日志，不抛出异常 |
| 业务逻辑失败 | - | 捕获异常，避免影响系统回调 |

## 调用流程和步骤

### 一、端侧GNSS围栏开发

#### 步骤1：权限申请与准备

**前置校验**：
1. 检查设备是否支持GNSS地理围栏功能
2. 检查位置权限：ohos.permission.LOCATION和ohos.permission.APPROXIMATELY_LOCATION
3. 检查位置开关是否开启
4. 确认当前围栏数量未超过最大限制（1000个）

**导入模块**：
```typescript
import { geoLocationManager } from '@kit.LocationKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';
```

**权限声明**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.LOCATION" },
      { "name": "ohos.permission.APPROXIMATELY_LOCATION" }
    ]
  }
}
```

#### 步骤2：创建围栏配置并添加围栏

```typescript
// 创建围栏配置对象
let geofence: geoLocationManager.Geofence = {
  latitude: 34.12,
  longitude: 124.11,
  radius: 10000.0,
  expiration: 10000.0
};

// 指定监听的围栏事件类型
let transitionStatusList: Array<geoLocationManager.GeofenceTransitionEvent> = [
  geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER,
  geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT,
];

// 构造围栏请求对象并添加
let gnssGeofenceRequest: geoLocationManager.GnssGeofenceRequest = {
  geofence: geofence,
  monitorTransitionEvents: transitionStatusList,
  geofenceTransitionCallback: (err: BusinessError, transition: geoLocationManager.GeofenceTransition) => {
    if (err) {
      console.error('geofenceTransitionCallback error: ' + JSON.stringify(err));
      return;
    }
    if (transition) {
      console.info("GeofenceTransition event: " + JSON.stringify(transition));
      handleGeofenceTransition(transition);
    }
  }
};

try {
  geoLocationManager.addGnssGeofence(gnssGeofenceRequest).then((id) => {
    console.info("addGnssGeofence success, fence id: " + id);
    let fenceId = id;
  }).catch((err: BusinessError) => {
    console.error("addGnssGeofence failed, code:" + err.code + ", msg:" + err.message);
  });
} catch(error) {
  console.error("addGnssGeofence exception:" + JSON.stringify(error));
}
```

#### 步骤3：处理围栏事件回调与删除围栏

```typescript
// 围栏事件处理
function handleGeofenceTransition(transition: geoLocationManager.GeofenceTransition): void {
  switch (transition.transitionEvent) {
    case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
      console.info("Device entered geofence " + transition.geofenceId);
      break;
    case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
      console.info("Device exited geofence " + transition.geofenceId);
      break;
    case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
      console.info("Device dwelling in geofence " + transition.geofenceId);
      break;
    default:
      console.warn("Unknown geofence event: " + transition.transitionEvent);
  }
}

// 删除围栏
let fenceId = 1;
try {
  geoLocationManager.removeGnssGeofence(fenceId).then(() => {
    console.info("removeGnssGeofence success, fenceId: " + fenceId);
  }).catch((error: BusinessError) => {
    console.error("removeGnssGeofence error: " + JSON.stringify(error));
  });
} catch(error) {
  console.error("removeGnssGeofence exception: " + JSON.stringify(error));
}
```

### 二、云侧围栏扩展开发

#### 步骤4：开发准备与权限配置

**前置条件**：
1. 已在AppGallery Connect平台创建项目和应用
2. 已开通定位服务并配置围栏策略
3. 已安装DevEco Studio，创建Stage模型项目，API >= 14

**权限配置**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.APPROXIMATELY_LOCATION",
        "reason": "用于接收地理围栏事件通知",
        "usedScene": { "abilities": ["MyFenceExtensionAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.NOTIFICATION_CONTROLLER",
        "reason": "用于发送围栏触发通知",
        "usedScene": { "abilities": ["MyFenceExtensionAbility"], "when": "inuse" }
      }
    ]
  }
}
```

> **权限说明**：
> - `ohos.permission.APPROXIMATELY_LOCATION` 和 `ohos.permission.LOCATION` 是用户授权权限（user_grant），端侧GNSS围栏必须声明，云侧FenceExtensionAbility也建议声明。
> - `ohos.permission.NOTIFICATION_CONTROLLER` 是系统授权权限（system_grant），仅系统应用可用。普通三方应用在`requestPermissions`中声明不会阻断编译，但运行时不会授予；FenceExtensionAbility运行在系统进程中，发布通知由系统框架上下文处理，普通应用可不必声明此权限。
> - `reason` 字段建议引用字符串资源（如`$string:location_permission_reason`），直接写中文在部分版本会校验失败。

#### 步骤5：创建FenceExtensionAbility

在工程ets目录下创建`fenceextensionability/MyFenceExtensionAbility.ets`：

```typescript
import { FenceExtensionAbility, geoLocationManager } from '@kit.LocationKit';
import { Want, wantAgent } from '@kit.AbilityKit';
import { notificationManager } from '@kit.NotificationKit';
import { BusinessError } from '@kit.BasicServicesKit';

export default class MyFenceExtensionAbility extends FenceExtensionAbility {
  // 注意：返回值用 void（与API参考签名一致），不要用 async/Promise<void>，
  // 否则与基类 void 签名不一致可能引发编译问题；也不要调用 super.onFenceStatusChange
  onFenceStatusChange(
    transition: geoLocationManager.GeofenceTransition,
    additions: Record<string, string>
  ): void {
    console.info('MyFenceExtensionAbility onFenceStatusChange');
    try {
      const geofenceId: number = transition.geofenceId;
      const transitionEvent: geoLocationManager.GeofenceTransitionEvent = transition.transitionEvent;
      // Record<string, string> 取值类型为 string，直接赋值即可，不要用 !== undefined 判断
      const poiId: string = additions['poiId'];
      const policyType: string = additions['policyType'];
      const policyResult: string = additions['policyResult'];
      console.info(`geofenceId: ${geofenceId}, event: ${transitionEvent}, poiId: ${poiId}`);
      this.handleFenceEvent(transitionEvent, poiId, policyType, policyResult);
      this.sendFenceNotification(geofenceId, transitionEvent, poiId, policyType);
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to handle fence event: ${err.message}`);
    }
  }

  onDestroy(): void {
    console.info('MyFenceExtensionAbility onDestroy');
  }

  private handleFenceEvent(
    event: geoLocationManager.GeofenceTransitionEvent,
    poiId: string, policyType: string, policyResult: string
  ): void {
    switch (event) {
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
        this.onEnterFence(poiId, policyType, policyResult);
        break;
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
        this.onExitFence(poiId, policyType, policyResult);
        break;
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
        this.onDwellFence(poiId, policyType, policyResult);
        break;
      default:
        console.warn('Unknown fence event');
    }
  }

  private onEnterFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Enter fence: poiId=${poiId}, policyType=${policyType}`);
  }

  private onExitFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Exit fence: poiId=${poiId}, policyType=${policyType}`);
  }

  private onDwellFence(poiId: string, policyType: string, policyResult: string): void {
    console.info(`Dwell fence: poiId=${poiId}, policyType=${policyType}`);
  }

  // 用 .then/.catch 链处理异步，避免在 void 回调中用 await；回调总耗时不超过5秒
  private sendFenceNotification(
    geofenceId: number,
    event: geoLocationManager.GeofenceTransitionEvent,
    poiId: string, policyType: string
  ): void {
    try {
      const wantAgentInfo: wantAgent.WantAgentInfo = {
        wants: [{
          bundleName: 'com.example.myapp',
          abilityName: 'EntryAbility',
          parameters: { 'geofenceId': geofenceId, 'transitionEvent': event, 'poiId': poiId }
        } as Want],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: 100
      };
      // 注意：不要给 wantAgentObj 注解 wantAgent.WantAgent 类型（该类型未导出），由推断得到
      wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj) => {
        const eventText = this.getEventText(event);
        const notificationRequest: notificationManager.NotificationRequest = {
          id: geofenceId,
          content: {
            notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
            normal: { title: '围栏通知', text: `围栏ID: ${poiId}, 事件: ${eventText}, 策略类型: ${policyType}` }
          },
          notificationSlotType: notificationManager.SlotType.SOCIAL_COMMUNICATION,
          wantAgent: wantAgentObj
        };
        notificationManager.publish(notificationRequest).then(() => {
          console.info('Notification published successfully');
        }).catch((publishErr: BusinessError) => {
          console.error(`Failed to publish notification: ${publishErr.message}`);
        });
      }).catch((wantAgentErr: BusinessError) => {
        console.error(`Failed to get wantAgent: ${wantAgentErr.message}`);
      });
    } catch (error) {
      const err = error as BusinessError;
      console.error(`Failed to send fence notification: ${err.message}`);
    }
  }

  private getEventText(event: geoLocationManager.GeofenceTransitionEvent): string {
    switch (event) {
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER:
        return '进入围栏';
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_EXIT:
        return '退出围栏';
      case geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_DWELL:
        return '停留围栏';
      default:
        return '未知事件';
    }
  }
}
```

#### 步骤6：注册FenceExtensionAbility

在module.json5中注册（type必须为"fence"），同时声明deviceTypes与requestPermissions：

```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "deviceTypes": ["phone", "tablet", "2in1"],
    "mainElement": "EntryAbility",
    "pages": "$profile:main_pages",
    "abilities": [
      {
        "name": "EntryAbility",
        "srcEntry": "./ets/entryability/EntryAbility.ets",
        "description": "$string:EntryAbility_desc",
        "icon": "$media:layered_image",
        "label": "$string:EntryAbility_label",
        "startWindowIcon": "$media:startIcon",
        "startWindowBackground": "$color:start_window_background",
        "exported": true,
        "skills": [
          { "entities": ["entity.system.home"], "actions": ["ohos.want.action.home"] }
        ]
      }
    ],
    "extensionAbilities": [
      {
        "name": "MyFenceExtensionAbility",
        "srcEntry": "./ets/fenceextensionability/MyFenceExtensionAbility.ets",
        "description": "$string:MyFenceExtensionAbility_desc",
        "type": "fence",
        "exported": false
      }
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.LOCATION",
        "reason": "$string:location_permission_reason",
        "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
      },
      {
        "name": "ohos.permission.APPROXIMATELY_LOCATION",
        "reason": "$string:location_permission_reason",
        "usedScene": { "abilities": ["EntryAbility", "MyFenceExtensionAbility"], "when": "inuse" }
      }
    ]
  }
}
```

> **关键点**：
> - `type` 必须为 `"fence"`，否则报错 `'fence' is not a valid extension ability type`（需API 14+）
> - `srcEntry` 路径必须与实际.ets文件路径一致，否则运行时回调不被调用
> - `description` 和 `reason` 引用字符串资源，需在`resources/base/element/string.json`中定义对应名称
> - `deviceTypes` 建议包含 `phone`、`tablet`、`2in1`（默认模板可能仅含`phone`）

#### 步骤7：配置AGC平台围栏策略

1. 登录AppGallery Connect网站，选择项目和应用
2. 在左侧导航栏选择"构建 > 定位服务"
3. 点击"添加围栏组触发"创建地理围栏
4. 选择围栏类别（商圈、景点等），配置围栏参数（半径、中心点等）
5. 配置触发策略（进入、退出、停留），设置围栏有效期

#### 步骤8：测试验证

1. 构建并安装应用到设备
2. 授予位置权限和通知权限
3. 使用模拟位置工具或实际移动设备进入/退出围栏区域
4. 查看日志：`hdc shell hilog -t MyFenceExtensionAbility`
5. 观察通知是否正常弹出

## 错误码说明

### 端侧GNSS围栏错误码

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 201 | 权限验证失败，缺少LOCATION或APPROXIMATELY_LOCATION权限 | 申请位置权限 |
| 401 | 参数错误，必填参数未指定或类型错误或验证失败 | 检查纬度-90~90、经度-180~180、radius和expiration大于0 |
| 801 | 设备不支持GNSS地理围栏功能 | 提示设备不支持，建议更换设备 |
| 3301000 | 位置服务不可用 | 增加重试机制，检查位置服务状态 |
| 3301100 | 位置开关未开启 | 提示用户开启位置开关 |
| 3301601 | 围栏数量超过最大值限制（1000个） | 删除多余围栏后再添加 |
| 3301602 | 围栏ID错误，删除时ID不存在 | 使用addGnssGeofence返回的正确围栏ID |

### 云侧围栏扩展错误码

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 201 | 权限校验失败 | 检查module.json5权限声明，确保用户已授权 |
| 202 | 系统权限校验失败 | 该接口需要系统权限，普通应用无法使用 |
| 401 | 参数校验失败 | 检查transition参数是否包含geofenceId和transitionEvent |
| 16000001 | 输入参数无效 | 检查传入的参数类型和取值范围 |
| 16000003 | 连接服务失败 | 检查定位服务是否正常运行 |
| 16000007 | ExtensionAbility不存在 | 检查module.json5中是否正确注册FenceExtensionAbility |
| 16000050 | 内部错误 | 系统内部错误，记录日志并联系技术支持 |
| 2300001 | 通知发布失败 | 检查通知权限是否授予，通知内容是否符合规范 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.LocationKit": "API 12+（端侧）/ API 14+（云侧）",
    "@kit.AbilityKit": "API 14+",
    "@kit.NotificationKit": "API 12+",
    "@kit.BasicServicesKit": "API 12+"
  }
}
```

### 环境要求
- HarmonyOS API版本：端侧API 12+，云侧API 14+
- DevEco Studio版本 >= 4.0
- 设备要求：端侧需支持GNSS地理围栏功能的设备；云侧需HarmonyOS NEXT及以上
- 位置开关：端侧必须开启
- 运行环境：端侧室外开阔区域可获得准确识别效果

### ArkTS编译约束（重要）

ArkTS严格模式对语法有额外限制，以下约束在端侧/云侧围栏开发中均需遵守：

**约束1：禁止 throw 接口类型值（arkts-limited-throw）**
- ArkTS中`throw`只能抛出`Error`类实例；`catch`块中`error as BusinessError`得到的是接口类型，`throw err`会报错`throw statements cannot accept values of arbitrary types`
- 解决：异步方法中改用`return Promise.reject(err)`代替`throw err`，调用方`.catch`仍可收到带`code`的BusinessError

```typescript
// ❌ 错误：arkts-limited-throw
async addGeofence(config: GeofenceConfig): Promise<number> {
  try {
    return await geoLocationManager.addGnssGeofence(request);
  } catch (error) {
    const err = error as BusinessError;
    throw err;  // 编译报错
  }
}

// ✅ 正确：用 Promise.reject 传递错误
async addGeofence(config: GeofenceConfig): Promise<number> {
  try {
    return await geoLocationManager.addGnssGeofence(request);
  } catch (error) {
    const err = error as BusinessError;
    if (this.onErrorCb) { this.onErrorCb('addGeofence', err); }
    return Promise.reject(err);  // 调用方 .catch 仍收到 BusinessError
  }
}
```

**约束2：@Component struct 不能 implements 接口**
- ArkTS报错`Structs are not allowed to inherit from classes or implement interfaces`
- 解决：struct 不实现接口，改用独立的回调函数（type别名）注册监听，这是ArkUI的惯用模式

```typescript
// ❌ 错误：struct 不能 implement 接口
struct Index implements GeofenceEventListener { ... }

// ✅ 正确：用 type 别名定义回调，struct 通过箭头函数注册
export type FenceAddedCallback = (fenceId: number, config: GeofenceConfig) => void;
export type FenceErrorCallback = (feature: string, err: BusinessError) => void;

class GeofenceManager {
  private onFenceAddedCb: FenceAddedCallback | null = null;
  setOnFenceAdded(cb: FenceAddedCallback): void { this.onFenceAddedCb = cb; }
}

// struct 用箭头函数注册回调（箭头函数捕获 struct 的 this）
aboutToAppear(): void {
  this.geofenceManager.setOnFenceAdded((fenceId: number, config: GeofenceConfig): void => {
    this.onFenceAdded(fenceId, config);  // this 指向 struct
  });
}
```

**约束3：对象字面量不能用箭头函数属性实现接口方法（arkts-no-untyped-obj-literals）**
- 接口声明的是方法`onFenceAdded(...): void`，对象字面量用箭头函数属性`onFenceAdded: (...) => {}`不能结构匹配，编译报错
- 解决：避免对象字面量实现接口，改用约束2的独立回调函数方案

**约束4：wantAgent.WantAgent 不可作为类型注解**
- `wantAgent`命名空间未导出`WantAgent`类型成员，`(wantAgentObj: wantAgent.WantAgent)`会报`'wantAgent' has no exported member named 'WantAgent'`
- 解决：移除类型注解，由`.then`推断类型（官方API参考示例亦不注解）

```typescript
// ❌ 错误：wantAgent.WantAgent 未导出
wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj: wantAgent.WantAgent) => { ... })

// ✅ 正确：不注解，让类型推断
wantAgent.getWantAgent(wantAgentInfo).then((wantAgentObj) => { ... })
```

### 常见编译问题

**问题1：导入模块失败 `Cannot find module '@kit.LocationKit'`**
- 确保HarmonyOS项目API版本设置正确（端侧12+，云侧14+）
- 检查module.json5中的依赖配置，执行`ohpm install`

**问题2：权限未声明 `Permission verification failed (201)`**
- 在module.json5的requestPermissions中声明LOCATION和APPROXIMATELY_LOCATION权限

**问题3：设备不支持GNSS围栏 `Capability not supported (801)`**
- 检查设备型号是否支持GNSS地理围栏功能，建议在真机上测试

**问题4：FenceExtensionAbility类型未识别 `'fence' is not a valid extension ability type`**
- 确认项目API version >= 14
- 在build-profile.json5中配置compileSdkVersion和compatibleSdkVersion为14

**问题5：GeofenceTransitionEvent枚举未定义**
- 确保导入完整的geoLocationManager：`import { geoLocationManager } from '@kit.LocationKit';`
- 使用完整枚举名：`geoLocationManager.GeofenceTransitionEvent.GEOFENCE_TRANSITION_EVENT_ENTER`

**问题6：位置服务不可用 `Location service unavailable (3301000)`**
- 检查位置服务状态，增加重试机制，确保位置开关开启

**问题7：`throw statements cannot accept values of arbitrary types (arkts-limited-throw)`**
- 原因：catch块中`error as BusinessError`是接口类型，`throw err`不被ArkTS允许
- 解决：异步方法中改用`return Promise.reject(err)`，详见上方"ArkTS编译约束-约束1"

**问题8：`Structs are not allowed to inherit from classes or implement interfaces`**
- 原因：`@Component struct` 不能`implements`接口
- 解决：移除`implements`，改用独立回调函数（type别名）+箭头函数注册，详见"约束2"

**问题9：`'wantAgent' has no exported member named 'WantAgent'`**
- 原因：`wantAgent.WantAgent`类型不可直接注解
- 解决：`.then`回调参数不注解类型，由推断得到，详见"约束4"

**问题10：`Object literal must correspond to some explicitly declared class or interface (arkts-no-untyped-obj-literals)`**
- 原因：对象字面量用箭头函数属性实现接口方法不结构匹配
- 解决：避免对象字面量实现接口，改用独立回调函数，详见"约束3"

**问题11：`The system capacity of this api 'XXX' is not supported on all devices`（警告）**
- 这是警告非错误，不阻止编译；GNSS围栏/FenceExtensionAbility相关API依赖`SystemCapability.Location.Location.Geofence`，仅支持的设备生效
- 运行时设备不支持会返回801，需做好降级处理

## 常见问题与解决方法

### Q1：添加端侧围栏失败返回801
设备GNSS芯片不支持地理围栏功能。检查设备型号是否支持，建议在支持GNSS围栏的真机上测试，不支持时提示用户降级处理。

### Q2：端侧围栏事件不准确，室内无法触发
GNSS围栏依赖室外GNSS信号，室内或遮挡区域信号弱导致不准确。提示用户移动至室外开阔区域，降低准确性预期，建议配合网络定位作为补充。

### Q3：端侧围栏添加失败返回3301601
系统中围栏数量超过最大限制（1000个）。检查当前围栏数量，删除不再使用的围栏后再添加，实现围栏生命周期管理策略。

### Q4：删除端侧围栏失败返回3301602
传入的围栏ID不存在或不正确。使用addGnssGeofence成功后返回的正确围栏ID，保存围栏ID用于后续删除操作。

### Q5：云侧围栏事件未触发
- 未在AGC平台配置围栏策略：登录AGC平台确认围栏策略已配置并生效
- 设备位置权限未授予或GPS未开启：在设置中授予权限并开启GPS
- 设备API版本低于14：检查设备系统版本

### Q6：onFenceStatusChange回调未被调用
- FenceExtensionAbility未正确注册：检查module.json5中extensionAbilities配置
- type字段不为"fence"：确认type字段值为"fence"
- srcEntry路径错误：确认srcEntry指向正确的.ets文件路径

### Q7：云侧通知无法显示
- 未申请通知权限：在module.json5中声明NOTIFICATION_CONTROLLER权限
- 通知渠道配置错误：使用正确的notificationSlotType
- 通知内容为空：确保通知title和text不为空

### Q8：云侧应用崩溃或ANR
onFenceStatusChange回调中执行耗时同步操作导致。将耗时操作改为异步处理（async/await），避免超过5秒，在onDestroy中清理资源，使用Worker线程处理复杂业务。

### Q9：如何保存和管理多个端侧围栏ID
使用Map<number, GeofenceConfig>存储围栏ID与配置的映射关系，添加围栏成功后保存ID和配置，删除围栏时从映射中移除记录，实现围栏生命周期管理。

## 输出结果报告

### 端侧GNSS围栏输出
```json
{
  "status": "success",
  "geofenceId": "number",
  "geofenceConfig": { "latitude": "number", "longitude": "number", "radius": "number", "expiration": "number" },
  "monitorEvents": ["ENTER", "EXIT", "DWELL"],
  "apiUsed": ["geoLocationManager.addGnssGeofence", "geoLocationManager.removeGnssGeofence"],
  "permissionsRequired": ["ohos.permission.LOCATION", "ohos.permission.APPROXIMATELY_LOCATION"],
  "deviceSupport": "boolean",
  "locationSwitchEnabled": "boolean"
}
```

### 云侧围栏扩展输出
```json
{
  "status": "success",
  "fenceEventHandled": true,
  "geofenceId": 12345,
  "transitionEvent": "GEOFENCE_TRANSITION_EVENT_ENTER",
  "poiId": "999287512272780934",
  "policyType": "0",
  "notificationSent": true,
  "apiUsed": ["FenceExtensionAbility.onFenceStatusChange", "notificationManager.publish", "wantAgent.getWantAgent"]
}
```

## 参考文档

- [端侧GNSS围栏开发指导](references/geofence-guidelines.md)
- [云侧围栏开发指导](references/fenceextensionability.md)
- [FenceExtensionAbility API参考](references/js-apis-app-ability-fenceextensionability.md)
- [geoLocationManager API参考](references/js-apis-geolocationmanager.md)

## 完整示例代码

- [端侧GNSS围栏管理示例](assets/example.ets) - GeofenceManager类完整实现，含创建/监听/删除/错误处理
- [云侧FenceExtensionAbility示例](assets/MyFenceExtensionAbility.ets) - 围栏事件接收/业务处理/通知推送完整实现
- [云侧module.json5配置示例](assets/module.json5) - FenceExtensionAbility注册与权限配置
