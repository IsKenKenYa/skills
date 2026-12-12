---
name: hmos-car-kit-car-walk-navi-hop-guide
description: 实现车机导航到手机步行导航的流转能力，支持监听系统导航指令、获取目的地信息、发起步行导航，适用于用户下车后继续步行导航场景
---

# 下车步行导航流转技能

## 功能描述

本技能实现HarmonyOS车机导航到手机步行导航的流转功能。当用户下车前车机地图应用导航还未结束时，可将车机上的导航数据流转至手机，发起步行导航。通过注册系统导航监听器，接收系统发送的START_NAVIGATION指令，获取目的地信息（目的地名称、经纬度），并在手机上发起步行导航任务。

**核心能力**：
- 注册/注销系统导航监听器
- 监听系统导航信息和指令
- 接收START_NAVIGATION指令并获取目的地信息
- 根据目的地信息发起步行导航

**技术特点**：
- 基于Car Kit的navigationInfoMgr模块
- 异步回调机制处理导航指令
- 支持多种导航类型（驾车、摩托车、骑行、步行）
- 需要申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限

## 使用场景

### 触发词
- "下车步行导航"
- "导航流转"
- "车机到手机导航"
- "步行导航续播"
- "Car Kit导航流转"

### 能做
- 注册系统导航监听器，接收系统发送的导航指令
- 监听用户下车事件，获取系统发送的START_NAVIGATION指令
- 解析导航指令参数，获取目的地名称、经纬度信息
- 在手机地图应用中发起步行导航任务
- 在应用退出时取消监听，释放系统资源

### 绝不做
- 不处理驾车导航、摩托车导航、骑行导航等其他导航类型（仅处理步行导航）
- 不主动发起导航请求（仅响应系统指令）
- 不处理导航路线规划（由地图应用负责）
- 不处理地图显示和渲染

### 补充
- 仅支持在手机设备上调用，其他设备返回801错误码
- 需要在module.json5中配置carHopCapability能力，value为"getOffCarNavi"
- 需要申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
- 应用启动时需要注册监听器，应用退出时需要取消监听

## 调用规范和规则

### 输入约束
- 配置文件：module.json5中必须配置carHopCapability，value为"getOffCarNavi"
- 权限声明：必须申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
- 设备限制：仅支持Phone设备类型
- API版本：需要API 11（4.1.0）及以上版本

### 执行约束
- 监听器注册时机：应用启动时注册
- 监听器注销时机：应用退出时注销
- 回调处理时长：单个回调处理时长不超过5秒
- 导航类型校验：必须校验naviType为WALKING类型

### 内容约束
- 禁止在回调中执行耗时操作（如网络请求、文件IO等）
- 禁止阻塞回调线程
- 禁止忽略错误码处理
- 禁止在未申请权限的情况下调用API

### 降级约束
- 权限未授予：提示用户授予导航权限，降级为手动输入目的地
- 设备不支持：提示设备不支持该功能，引导用户手动操作
- 回调处理失败：记录错误日志，不阻塞主线程
- 导航数据异常：使用默认值或提示用户重新选择目的地

## 调用流程和步骤

### 步骤1：配置能力和权限

**前置校验**：
1. 检查module.json5文件是否存在
2. 检查是否配置了carHopCapability能力
3. 检查是否申请了必要权限

**配置示例**：
```typescript
// module.json5 配置
{
  "module": {
    "abilities": [
      {
        "name": "EntryAbility",
        "metadata": [
          {
            "name": "carHopCapability",
            "value": "getOffCarNavi"
          }
        ],
        "requestPermissions": [
          {
            "name": "ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO"
          }
        ]
      }
    ]
  }
}
```

### 步骤2：导入必要模块

```typescript
import { navigationInfoMgr } from '@kit.CarKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
```

### 步骤3：实现SystemNavigationListener接口

```typescript
class NavigationListener implements navigationInfoMgr.SystemNavigationListener {
  // 实现onQueryNavigationInfo方法
  onQueryNavigationInfo(query: navigationInfoMgr.QueryType,
    args: Record<string, Object>): Promise<navigationInfoMgr.ResultData> {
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
    return new Promise(async resolve => {
      let ret: navigationInfoMgr.ResultData = {
        code: 0,
        message: 'command success',
        data: args
      };
      
      try {
        if (command === navigationInfoMgr.CommandType.START_NAVIGATION) {
          if (args !== undefined && args !== null) {
            const naviType: navigationInfoMgr.NaviType = args['naviType'] as navigationInfoMgr.NaviType;
            
            if (naviType === navigationInfoMgr.NaviType.WALKING) {
              const destPoi: string = args['destPoi'] as string;
              const destName: string = args['destName'] as string;
              
              if (destPoi) {
                const destLatitude: string = destPoi.split(',')[0];
                const destLongitude: string = destPoi.split(',')[1];
                
                hilog.info(0x0000, 'NavigationListener', 
                  `Start walking navigation to ${destName}, lat: ${destLatitude}, lon: ${destLongitude}`);
                
                // TODO: 调用地图应用发起步行导航
                // await this.startWalkingNavigation(destLatitude, destLongitude, destName);
              }
            }
          }
        }
        
        resolve(ret);
      } catch (error) {
        hilog.error(0x0000, 'NavigationListener', `Handle navigation command failed: ${JSON.stringify(error)}`);
        ret.code = -1;
        ret.message = 'handle command failed';
        resolve(ret);
      }
    });
  }
  
  // 发起步行导航的示例方法（需要根据实际地图应用实现）
  private async startWalkingNavigation(latitude: string, longitude: string, name: string): Promise<void> {
    // TODO: 根据实际使用的地图应用SDK实现步行导航功能
    hilog.info(0x0000, 'NavigationListener', 
      `Starting walking navigation to ${name} at (${latitude}, ${longitude})`);
  }
}
```

### 步骤4：注册系统导航监听器

```typescript
let navInfoController: navigationInfoMgr.NavigationController | null = null;

async function registerNavigationListener(): Promise<void> {
  try {
    navInfoController = navigationInfoMgr.getNavigationController();
    const listener = new NavigationListener();
    navInfoController.registerSystemNavigationListener(listener);
    hilog.info(0x0000, 'NavigationTag', 'Register system navigation listener success');
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'NavigationTag', 
      `Register system navigation listener failed, error code: ${err.code}, message: ${err.message}`);
    
    switch (err.code) {
      case 201:
        hilog.error(0x0000, 'NavigationTag', 'Permission denied, please grant ACCESS_SERVICE_NAVIGATION_INFO permission');
        break;
      case 801:
        hilog.error(0x0000, 'NavigationTag', 'Capability not supported on this device');
        break;
      case 1003810001:
        hilog.error(0x0000, 'NavigationTag', 'Invalid parameter value');
        break;
      default:
        hilog.error(0x0000, 'NavigationTag', `Unknown error: ${err.code}`);
    }
  }
}
```

### 步骤5：注销系统导航监听器

```typescript
function unregisterNavigationListener(): void {
  try {
    if (navInfoController) {
      navInfoController.unregisterSystemNavigationListener();
      navInfoController = null;
      hilog.info(0x0000, 'NavigationTag', 'Unregister system navigation listener success');
    }
  } catch (error) {
    const err = error as BusinessError;
    hilog.error(0x0000, 'NavigationTag', 
      `Unregister system navigation listener failed, error code: ${err.code}, message: ${err.message}`);
  }
}
```

### 步骤6：在应用生命周期中管理监听器

```typescript
import UIAbility from '@ohos.app.ability.UIAbility';
import window from '@ohos.window';

export default class EntryAbility extends UIAbility {
  onCreate(want, launchParam) {
    hilog.info(0x0000, 'EntryAbility', 'Ability onCreate');
    
    // 应用启动时注册监听器
    registerNavigationListener();
  }

  onDestroy() {
    hilog.info(0x0000, 'EntryAbility', 'Ability onDestroy');
    
    // 应用退出时注销监听器
    unregisterNavigationListener();
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    hilog.info(0x0000, 'EntryAbility', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err, data) => {
      if (err.code) {
        hilog.error(0x0000, 'EntryAbility', 'Failed to load content. Cause: ' + JSON.stringify(err));
        return;
      }
      hilog.info(0x0000, 'EntryAbility', 'Succeeded in loading content.');
    });
  }
}
```

## 错误码说明

| 错误码ID | 错误信息 | 说明 | 解决方法 |
|---------|---------|------|---------|
| 201 | Permission denied | 权限被拒绝 | 在module.json5中申请ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限，并引导用户授权 |
| 801 | Capability not supported | 能力不支持 | 当前设备不支持该功能，仅支持Phone设备类型 |
| 1003810001 | Invalid parameter value | 参数值无效 | 检查监听器对象是否正确实现，确保实现了onQueryNavigationInfo和onReceiveNavigationCmd方法 |

## 编译和修复问题

### 依赖声明
```json
{
  "name": "entry",
  "version": "1.0.0",
  "description": "Car Navigation Hop Demo",
  "main": "",
  "author": "",
  "license": "ISC",
  "dependencies": {
    "@kit.CarKit": "^4.1.0",
    "@kit.PerformanceAnalysisKit": "^4.1.0"
  }
}
```

### 环境要求
- HarmonyOS SDK: API 11 (4.1.0) 及以上
- DevEco Studio: 4.0及以上版本
- 设备类型: Phone
- 系统能力: SystemCapability.CarService.NavigationInfo

### 常见编译问题

**问题1：找不到@kit.CarKit模块**
```
Error: Cannot find module '@kit.CarKit'
```
**解决方法**：
- 确保HarmonyOS SDK版本为API 11 (4.1.0)及以上
- 在oh-package.json5中添加依赖声明
- 同步项目依赖：运行`ohpm install`

**问题2：权限未授予导致运行时错误**
```
Error: Permission denied (code: 201)
```
**解决方法**：
- 检查module.json5中是否配置了ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
- 引导用户在系统设置中授予应用权限

**问题3：设备不支持该功能**
```
Error: Capability not supported (code: 801)
```
**解决方法**：
- 该功能仅支持Phone设备类型
- 在代码中添加设备类型检查逻辑
- 提供降级方案，引导用户手动输入目的地

## 常见问题与解决方法

### Q1：注册监听器时返回201权限错误
**原因**：未申请或未授予ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO权限
**解决方法**：
- 在module.json5的requestPermissions中添加权限声明
- 在应用启动时请求用户授权
- 引导用户在系统设置中手动授予权限

### Q2：收到START_NAVIGATION指令但没有目的地信息
**原因**：args参数为空或未包含目的地信息
**解决方法**：
- 添加args参数的空值检查
- 校验args中是否包含destPoi和destName字段
- 如果数据异常，记录错误日志并返回错误码

### Q3：如何区分步行导航和其他导航类型
**原因**：系统可能发送多种导航类型的指令
**解决方法**：
- 在onReceiveNavigationCmd回调中校验naviType字段
- 只有naviType为WALKING时才处理步行导航逻辑
- 其他导航类型直接返回成功，由相应的导航应用处理

### Q4：监听器回调中能否执行网络请求
**原因**：回调方法不应执行耗时操作
**解决方法**：
- 回调方法应快速返回，不应执行网络请求、文件IO等耗时操作
- 如需执行耗时任务，应将任务放入任务队列或使用异步机制处理
- 回调方法返回后，由后台任务处理实际的导航逻辑

### Q5：应用切换到后台时监听器是否仍有效
**原因**：监听器的生命周期管理
**解决方法**：
- 监听器注册后，在应用运行期间持续有效
- 建议在应用的onCreate中注册监听器，在onDestroy中注销监听器
- 应用切换到后台但未销毁时，监听器仍可接收系统指令

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "function": "下车步行导航流转",
  "apiUsed": [
    "navigationInfoMgr.getNavigationController",
    "NavigationController.registerSystemNavigationListener",
    "NavigationController.unregisterSystemNavigationListener",
    "SystemNavigationListener.onQueryNavigationInfo",
    "SystemNavigationListener.onReceiveNavigationCmd"
  ],
  "permissions": [
    "ohos.permission.ACCESS_SERVICE_NAVIGATION_INFO"
  ],
  "capabilities": [
    "SystemCapability.CarService.NavigationInfo"
  ],
  "metadata": [
    {
      "name": "carHopCapability",
      "value": "getOffCarNavi"
    }
  ],
  "supportedDevices": ["Phone"],
  "minAPIVersion": "11 (4.1.0)"
}
```

## 参考文档

- [API开发指南 - 下车步行导航流转](references/car-walk-navi-hop-guide.md)
- [API参考说明 - navigationInfoMgr](references/car-navigationinfomgr.md)
- [错误码说明](references/car-error-code.md)

## 完整示例代码

- [ArkTS示例 - 应用入口](assets/EntryAbility.ets)
- [ArkTS示例 - 导航监听器实现](assets/NavigationListener.ets)
- [配置文件示例](assets/module.json5)
