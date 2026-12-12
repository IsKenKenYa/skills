---
name: hmos-distributed-service-kit-devicemanager-guidelines
description: 管理分布式设备，包括设备发现、绑定、查询和监听，支持同局域网和蓝牙设备，需申请分布式数据同步权限，适用于设备协同、多设备互联场景
---

# 分布式设备管理技能

## 功能描述

本技能提供分布式设备管理能力，包括设备发现、设备绑定、设备信息查询和设备状态监听等功能。通过调用distributedDeviceManager模块的API，实现周边设备的发现与管理，建立设备间的可信关系，为分布式业务提供基础能力。

**核心功能**：
- **设备发现**：发现周边同局域网或开启蓝牙的设备，支持按类型、距离、认证状态筛选
- **设备绑定**：对不可信设备进行认证绑定，支持PIN码、碰、扫、靠等认证方式
- **设备查询**：查询本机设备信息和可信设备列表
- **状态监听**：监听设备上下线状态变化

**技术特点**：
- API版本：API 10+
- 权限要求：ohos.permission.DISTRIBUTED_DATASYNC
- 应用模型：Stage模型
- 支持设备：真机（不支持模拟器）

## 使用场景

### 触发词
- "发现设备"、"设备发现"、"发现周边设备"
- "绑定设备"、"设备绑定"、"认证设备"
- "查询设备"、"获取设备列表"、"设备信息"
- "监听设备"、"设备状态"、"设备上下线"
- "分布式设备"、"多设备互联"

### 能做
- 发现周边同局域网或蓝牙设备，支持设备筛选
- 对不可信设备进行认证绑定，建立可信关系
- 查询本机设备信息（设备名称、类型、ID等）
- 获取所有上线可信设备列表
- 监听设备上下线状态变化
- 解除设备绑定关系

### 绝不做
- 不处理设备间数据传输（需使用分布式数据管理API）
- 不实现跨设备UI流转（需使用分布式迁移API）
- 不管理设备间的应用生命周期（需使用分布式任务管理API）
- 不处理设备间的文件共享（需使用分布式文件API）
- 不实现设备间的消息通信（需使用分布式软总线API）

### 补充
- **权限要求**：必须申请ohos.permission.DISTRIBUTED_DATASYNC权限，且需要用户授权
- **网络要求**：设备需连接同一局域网或开启蓝牙
- **设备限制**：仅支持真机，不支持模拟器
- **发现时长**：设备发现持续2分钟，超过自动停止，最多发现99个设备
- **绑定方式**：支持PIN码认证（bindType=1）

## 调用规范和规则

### 输入约束
- **Bundle名称**：创建DeviceManager实例需提供应用的Bundle名称，长度1~255字符
- **设备ID**：绑定/解绑设备需提供设备ID，长度1~255字符
- **发现参数**：discoverParam必须包含discoverTargetType参数，值为1
- **筛选参数**：filterOptions可选，支持availableStatus、discoverDistance、authenticationStatus、authorizationType
- **绑定参数**：bindParam必须包含bindType（1=PIN码认证），推荐包含targetPkgName、appName

### 执行约束
- **权限检查**：执行前必须检查并申请DISTRIBUTED_DATASYNC权限
- **实例管理**：一个应用只需创建一个DeviceManager实例，使用完毕后需调用releaseDeviceManager释放
- **发现时长**：调用startDiscovering后持续2分钟，超时自动停止
- **设备数量**：最多发现99个周边设备
- **回调注册**：监听事件需在操作前注册回调，操作后及时注销

### 内容约束
- **禁止硬编码**：设备ID、网络ID等动态信息禁止硬编码
- **错误处理**：所有API调用必须包含try-catch错误处理
- **参数校验**：验证deviceId、networkId等参数长度不超过255字符
- **回调检查**：回调函数中必须检查data是否为null
- **实例检查**：调用DeviceManager方法前必须检查实例是否已创建

### 降级约束
- **权限拒绝**：用户拒绝授权时，提示用户手动开启权限设置
- **设备未发现**：未发现设备时，检查网络连接和蓝牙状态，提示用户开启
- **绑定失败**：绑定失败时，根据错误码提示用户重试或更换绑定方式
- **网络异常**：网络或蓝牙不可用时，提示用户检查连接状态
- **实例创建失败**：DeviceManager实例创建失败时，记录错误日志并提示用户

## 调用流程和步骤

### 步骤1：申请权限

**前置条件**：
- 应用使用Stage模型
- module.json5中已配置权限声明

**权限配置**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.DISTRIBUTED_DATASYNC",
        "reason": "$string:distributed_permission",
        "usedScene": {
          "abilities": ["MainAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**动态申请权限**：
```typescript
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function requestDistributedPermission(context: common.UIAbilityContext): Promise<boolean> {
  const permission: Permissions = 'ohos.permission.DISTRIBUTED_DATASYNC';
  
  try {
    const atManager = abilityAccessCtrl.createAtManager();
    const grantStatus = await atManager.checkAccessToken(context.applicationInfo.accessTokenId, permission);
    
    if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
      console.info('[DeviceManager] Permission already granted');
      return true;
    }
    
    const result = await atManager.requestPermissionsFromUser(context, [permission]);
    if (result.authResults[0] === 0) {
      console.info('[DeviceManager] Permission granted by user');
      return true;
    } else {
      console.error('[DeviceManager] Permission denied by user');
      return false;
    }
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Request permission failed: ${error.message}`);
    return false;
  }
}
```

### 步骤2：创建设备管理实例

**创建实例**：
```typescript
import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

let deviceManager: distributedDeviceManager.DeviceManager | undefined = undefined;

async function createDeviceManager(bundleName: string): Promise<void> {
  if (deviceManager !== undefined) {
    console.info('[DeviceManager] Instance already exists');
    return;
  }
  
  try {
    deviceManager = distributedDeviceManager.createDeviceManager(bundleName);
    console.info('[DeviceManager] Create device manager success');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Create device manager failed: code=${error.code}, message=${error.message}`);
    throw error;
  }
}
```

**释放实例**：
```typescript
function releaseDeviceManager(): void {
  if (deviceManager === undefined) {
    console.warn('[DeviceManager] Instance not exists');
    return;
  }
  
  try {
    distributedDeviceManager.releaseDeviceManager(deviceManager);
    deviceManager = undefined;
    console.info('[DeviceManager] Release device manager success');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Release device manager failed: ${error.message}`);
  }
}
```

### 步骤3：发现设备

**注册发现回调**：
```typescript
interface DeviceBasicInfo {
  deviceId: string;
  deviceName: string;
  deviceType: string;
  networkId?: string;
}

let discoveredDevices: DeviceBasicInfo[] = [];

function registerDiscoveryCallbacks(): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    // 注册发现成功回调
    deviceManager.on('discoverSuccess', (data: { device: DeviceBasicInfo }) => {
      if (data && data.device) {
        console.info(`[DeviceManager] Device discovered: ${JSON.stringify(data.device)}`);
        discoveredDevices.push(data.device);
      }
    });
    
    // 注册发现失败回调
    deviceManager.on('discoverFailure', (data: { reason: number }) => {
      console.error(`[DeviceManager] Discovery failed: reason=${data.reason}`);
    });
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Register discovery callbacks failed: ${error.message}`);
  }
}
```

**开始发现设备**：
```typescript
function startDeviceDiscovery(): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    const discoverParam: Record<string, number> = {
      'discoverTargetType': 1 // 发现目标类型：设备
    };
    
    // 可选：设置筛选条件
    const filterOptions: Record<string, number> = {
      'availableStatus': 0, // 0-设备不可信，1-设备已在线
      'authenticationStatus': 0 // 0-设备未认证，1-设备已认证
    };
    
    deviceManager.startDiscovering(discoverParam, filterOptions);
    console.info('[DeviceManager] Start discovering devices');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Start discovery failed: code=${error.code}, message=${error.message}`);
  }
}
```

**停止发现设备**：
```typescript
function stopDeviceDiscovery(): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    deviceManager.stopDiscovering();
    deviceManager.off('discoverSuccess');
    deviceManager.off('discoverFailure');
    console.info('[DeviceManager] Stop discovering devices');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Stop discovery failed: ${error.message}`);
  }
}
```

### 步骤4：绑定设备

**绑定设备**：
```typescript
function bindDevice(deviceId: string, bindType: number = 1): Promise<void> {
  return new Promise((resolve, reject) => {
    if (deviceManager === undefined) {
      const error = new Error('Device manager not initialized');
      console.error(`[DeviceManager] ${error.message}`);
      reject(error);
      return;
    }
    
    const bindParam: Record<string, string | number> = {
      'bindType': bindType, // 1-PIN码认证
      'targetPkgName': 'com.example.myapp',
      'appName': 'MyApp',
      'appOperation': 'Device Binding',
      'customDescription': 'Please confirm device binding'
    };
    
    try {
      deviceManager.bindTarget(deviceId, bindParam, (err: BusinessError, data: { deviceId: string }) => {
        if (err) {
          console.error(`[DeviceManager] Bind device failed: code=${err.code}, message=${err.message}`);
          reject(err);
          return;
        }
        console.info(`[DeviceManager] Bind device success: ${data.deviceId}`);
        resolve();
      });
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      console.error(`[DeviceManager] Bind device exception: ${error.message}`);
      reject(error);
    }
  });
}
```

**解绑设备**：
```typescript
function unbindDevice(deviceId: string): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    deviceManager.unbindTarget(deviceId);
    console.info(`[DeviceManager] Unbind device success: ${deviceId}`);
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Unbind device failed: ${error.message}`);
  }
}
```

### 步骤5：查询设备信息

**获取可信设备列表**：
```typescript
function getAvailableDevices(): DeviceBasicInfo[] {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return [];
  }
  
  try {
    const deviceList = deviceManager.getAvailableDeviceListSync();
    console.info(`[DeviceManager] Get ${deviceList.length} available devices`);
    return deviceList;
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Get available devices failed: ${error.message}`);
    return [];
  }
}
```

**获取本地设备信息**：
```typescript
function getLocalDeviceInfo(): { networkId: string; deviceName: string; deviceType: number; deviceId: string } | null {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return null;
  }
  
  try {
    const networkId = deviceManager.getLocalDeviceNetworkId();
    const deviceName = deviceManager.getLocalDeviceName();
    const deviceType = deviceManager.getLocalDeviceType();
    const deviceId = deviceManager.getLocalDeviceId();
    
    console.info(`[DeviceManager] Local device: name=${deviceName}, type=${deviceType}`);
    return { networkId, deviceName, deviceType, deviceId };
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Get local device info failed: ${error.message}`);
    return null;
  }
}
```

### 步骤6：监听设备状态

**注册设备状态监听**：
```typescript
function registerDeviceStateListener(): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    deviceManager.on('deviceStateChange', (data: { action: number; device: DeviceBasicInfo }) => {
      if (data === null) {
        return;
      }
      
      console.info(`[DeviceManager] Device state changed: action=${data.action}, device=${JSON.stringify(data.device)}`);
      
      switch (data.action) {
        case distributedDeviceManager.DeviceStateChange.AVAILABLE:
          console.info(`[DeviceManager] Device online: ${data.device.deviceName}`);
          // 处理设备上线逻辑
          break;
        case distributedDeviceManager.DeviceStateChange.UNAVAILABLE:
          console.info(`[DeviceManager] Device offline: ${data.device.deviceName}`);
          // 处理设备下线逻辑
          break;
        default:
          console.info('[DeviceManager] Device state unknown');
          break;
      }
    });
    console.info('[DeviceManager] Register device state listener success');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Register device state listener failed: ${error.message}`);
  }
}
```

**注销设备状态监听**：
```typescript
function unregisterDeviceStateListener(): void {
  if (deviceManager === undefined) {
    console.error('[DeviceManager] Device manager not initialized');
    return;
  }
  
  try {
    deviceManager.off('deviceStateChange');
    console.info('[DeviceManager] Unregister device state listener success');
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`[DeviceManager] Unregister device state listener failed: ${error.message}`);
  }
}
```

### 步骤7：完整使用示例

```typescript
import { distributedDeviceManager } from '@kit.DistributedServiceKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

class DeviceManagerHelper {
  private deviceManager: distributedDeviceManager.DeviceManager | undefined = undefined;
  private discoveredDevices: distributedDeviceManager.DeviceBasicInfo[] = [];
  
  // 初始化设备管理
  async initialize(context: common.UIAbilityContext): Promise<boolean> {
    // 1. 申请权限
    const hasPermission = await this.requestPermission(context);
    if (!hasPermission) {
      console.error('[DeviceManager] Permission denied');
      return false;
    }
    
    // 2. 创建实例
    try {
      this.deviceManager = distributedDeviceManager.createDeviceManager(context.abilityInfo.bundleName);
      console.info('[DeviceManager] Initialize success');
      return true;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      console.error(`[DeviceManager] Initialize failed: ${error.message}`);
      return false;
    }
  }
  
  // 申请权限
  private async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    const permission: Permissions = 'ohos.permission.DISTRIBUTED_DATASYNC';
    const atManager = abilityAccessCtrl.createAtManager();
    
    try {
      const grantStatus = await atManager.checkAccessToken(
        context.applicationInfo.accessTokenId,
        permission
      );
      
      if (grantStatus === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
        return true;
      }
      
      const result = await atManager.requestPermissionsFromUser(context, [permission]);
      return result.authResults[0] === 0;
    } catch (err) {
      console.error(`[DeviceManager] Check permission failed: ${err}`);
      return false;
    }
  }
  
  // 发现设备
  startDiscovery(): void {
    if (!this.deviceManager) {
      console.error('[DeviceManager] Not initialized');
      return;
    }
    
    // 注册回调
    this.deviceManager.on('discoverSuccess', (data) => {
      if (data && data.device) {
        console.info(`[DeviceManager] Found device: ${data.device.deviceName}`);
        this.discoveredDevices.push(data.device);
      }
    });
    
    this.deviceManager.on('discoverFailure', (data) => {
      console.error(`[DeviceManager] Discovery failed: ${data.reason}`);
    });
    
    // 开始发现
    const discoverParam: Record<string, number> = { 'discoverTargetType': 1 };
    this.deviceManager.startDiscovering(discoverParam);
  }
  
  // 停止发现
  stopDiscovery(): void {
    if (!this.deviceManager) return;
    
    this.deviceManager.stopDiscovering();
    this.deviceManager.off('discoverSuccess');
    this.deviceManager.off('discoverFailure');
  }
  
  // 绑定设备
  async bindDevice(deviceId: string): Promise<boolean> {
    if (!this.deviceManager) return false;
    
    return new Promise((resolve) => {
      const bindParam: Record<string, string | number> = {
        'bindType': 1,
        'targetPkgName': 'com.example.myapp',
        'appName': 'MyApp'
      };
      
      this.deviceManager!.bindTarget(deviceId, bindParam, (err, data) => {
        if (err) {
          console.error(`[DeviceManager] Bind failed: ${err.message}`);
          resolve(false);
        } else {
          console.info(`[DeviceManager] Bind success: ${data.deviceId}`);
          resolve(true);
        }
      });
    });
  }
  
  // 获取可信设备列表
  getAvailableDevices(): distributedDeviceManager.DeviceBasicInfo[] {
    if (!this.deviceManager) return [];
    
    try {
      return this.deviceManager.getAvailableDeviceListSync();
    } catch (err) {
      console.error(`[DeviceManager] Get devices failed: ${err}`);
      return [];
    }
  }
  
  // 监听设备状态
  registerStateListener(): void {
    if (!this.deviceManager) return;
    
    this.deviceManager.on('deviceStateChange', (data) => {
      if (!data) return;
      
      if (data.action === distributedDeviceManager.DeviceStateChange.AVAILABLE) {
        console.info(`[DeviceManager] Device online: ${data.device.deviceName}`);
      } else if (data.action === distributedDeviceManager.DeviceStateChange.UNAVAILABLE) {
        console.info(`[DeviceManager] Device offline: ${data.device.deviceName}`);
      }
    });
  }
  
  // 释放资源
  release(): void {
    this.stopDiscovery();
    this.unregisterStateListener();
    
    if (this.deviceManager) {
      distributedDeviceManager.releaseDeviceManager(this.deviceManager);
      this.deviceManager = undefined;
    }
  }
  
  private unregisterStateListener(): void {
    if (this.deviceManager) {
      this.deviceManager.off('deviceStateChange');
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限验证失败，应用缺少调用API所需的权限 | 在module.json5中声明ohos.permission.DISTRIBUTED_DATASYNC权限，并动态申请用户授权 |
| 401 | 参数错误，可能原因：必填参数未指定、参数类型错误、参数验证失败、参数长度超过255字符 | 检查参数是否完整、类型是否正确、长度是否符合要求 |
| 11600101 | 功能执行失败 | 检查设备管理实例是否正确创建，检查网络或蓝牙连接状态 |
| 11600103 | 认证不可用 | 检查设备是否支持该认证方式，确认认证参数是否正确 |
| 11600104 | 发现不可用 | 检查网络连接或蓝牙是否开启，确认已申请权限 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DistributedServiceKit": "^1.0.0",
    "@kit.AbilityKit": "^1.0.0",
    "@kit.BasicServicesKit": "^1.0.0"
  }
}
```

### 环境要求
- HarmonyOS SDK: API 10+
- 开发环境: DevEco Studio 3.1+
- 运行设备: 真机（不支持模拟器）

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.DistributedServiceKit'
```
**解决方法**：
- 确认HarmonyOS SDK版本为API 10或更高
- 在build-profile.json5中配置正确的SDK版本
- 同步项目依赖：`ohpm install`

**问题2：权限声明无效**
```
Error: Permission denied
```
**解决方法**：
- 确认module.json5中已正确声明权限
- 确认已调用requestPermissionsFromUser动态申请权限
- 检查用户是否已授权

**问题3：实例创建失败**
```
Error: createDeviceManager failed
```
**解决方法**：
- 确认传入的bundleName正确（与app.json5中的bundleName一致）
- 检查是否已申请DISTRIBUTED_DATASYNC权限
- 确认未重复创建DeviceManager实例

**问题4：设备发现无结果**
```
设备列表为空
```
**解决方法**：
- 确认设备已连接同一局域网或开启蓝牙
- 检查是否已注册discoverSuccess回调
- 确认发现状态持续2分钟，等待超时
- 检查filterOptions筛选条件是否过于严格

## 常见问题与解决方法

### Q1：如何处理用户拒绝授权？
**原因**：用户在权限申请弹窗中点击"禁止"
**解决方法**：
- 检查requestPermissionsFromUser返回值，authResults为-1表示拒绝
- 提示用户手动开启权限：引导用户进入"设置 > 应用 > 权限管理"
- 在使用设备管理功能前，先调用checkAccessToken检查权限状态

### Q2：设备发现2分钟后自动停止，如何持续发现？
**原因**：API设计限制，发现状态仅持续2分钟
**解决方法**：
- 在discoverFailure回调中检测到超时后，重新调用startDiscovering
- 实现定时器机制，每2分钟重新启动发现
- 注意：频繁重启发现可能影响性能和电量

### Q3：绑定设备时提示"认证不可用"错误？
**原因**：设备不支持当前的认证方式或参数错误
**解决方法**：
- 确认bindType参数正确（1=PIN码认证）
- 检查targetPkgName和appName参数是否正确
- 确认目标设备支持PIN码认证
- 尝试其他认证方式（如果支持）

### Q4：如何判断设备是否在线？
**原因**：设备状态有多种，需要正确区分
**解决方法**：
- 监听deviceStateChange事件，action为AVAILABLE表示在线
- 调用getAvailableDeviceListSync获取在线可信设备列表
- 检查availableStatus字段：0-设备离线，1-设备已在线

### Q5：多设备场景下如何管理DeviceManager实例？
**原因**：DeviceManager实例管理不当可能导致内存泄漏
**解决方法**：
- 应用级别只创建一个DeviceManager实例
- 在Ability的onCreate中创建实例，onDestroy中释放实例
- 使用单例模式管理DeviceManager实例
- 确保在releaseDeviceManager之前注销所有监听回调

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "deviceManagerCreated": true,
  "permissionGranted": true,
  "discoveredDevices": 3,
  "availableDevices": 2,
  "boundDevice": "device-xxx",
  "localDeviceInfo": {
    "networkId": "network-xxx",
    "deviceName": "MyDevice",
    "deviceType": 14,
    "deviceId": "device-local"
  },
  "apiUsed": [
    "createDeviceManager",
    "requestPermissionsFromUser",
    "startDiscovering",
    "bindTarget",
    "getAvailableDeviceListSync",
    "getLocalDeviceNetworkId",
    "getLocalDeviceName",
    "getLocalDeviceType",
    "getLocalDeviceId",
    "on('deviceStateChange')",
    "off('deviceStateChange')",
    "releaseDeviceManager"
  ]
}
```

## 参考文档

- [分布式设备管理开发指南](references/devicemanager-guidelines.md)
- [设备管理API参考](references/js-apis-distributeddevicemanager.md)

## 完整示例代码

- [ArkTS示例](./assets/device-manager-example.ets)
- [配置文件示例](./assets/module-config.json)
