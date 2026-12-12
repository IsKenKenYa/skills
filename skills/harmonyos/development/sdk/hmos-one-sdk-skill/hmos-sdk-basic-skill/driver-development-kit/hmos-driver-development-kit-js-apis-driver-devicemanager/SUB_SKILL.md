---
name: hmos-driver-development-kit-js-apis-driver-devicemanager
description: 开发带UI界面的基础驱动，支持查询绑定扩展外设并实现IPC通信，需要配置权限ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER和ohos.permission.ACCESS_DDK_DRIVERS，适用于开发带侧键鼠标、手写板、身份证读卡器等复合设备驱动场景
---

# 开发带UI界面基础驱动技能

## 功能描述

本技能用于开发带UI界面的基础驱动应用，适用于需要通过UI界面设置独特驱动能力或展示设备信息的复合设备。开发者可以通过扩展外设管理API查询、绑定扩展外设，并与驱动服务端进行IPC通信。

主要功能包括：
- 查询USB扩展外设列表
- 绑定指定设备驱动
- 通过IPC与驱动服务端通信
- 实现带UI界面的驱动客户端应用
- 配置必要的权限和签名

## 使用场景

### 触发词
- "开发带UI界面驱动"
- "扩展外设驱动开发"
- "带UI的驱动客户端"
- "复合设备驱动开发"
- "USB设备驱动UI应用"

### 能做
- 查询已接入的扩展外设（USB设备）
- 根据设备productId和vendorId绑定目标设备
- 通过IPC通信与驱动服务端交互
- 开发带UI界面的驱动客户端应用
- 配置驱动客户端所需权限和签名

### 绝不做
- 不开发驱动服务端代码（请参考开发无UI界面基础驱动）
- 不直接操作硬件设备底层
- 不处理非USB总线类型设备
- 不实现驱动核心逻辑

### 补充
- 本技能适用于API version 18及以上版本；其中`bindDriverWithDeviceId`和`unbindDriverWithDeviceId`从API version 19开始支持，API 18需使用已废弃的`bindDeviceDriver`和`unbindDevice`替代
- 仅支持PC/2in1产品形态，module.json5的deviceTypes需包含"2in1"
- 需要同时配置ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER和ohos.permission.ACCESS_DDK_DRIVERS权限
- 需要提前准备驱动服务端bundleName用于权限申请

## 调用规范和规则

### 输入约束
- productId和vendorId必须为有效的USB设备标识
- 自定义通信Code必须为数值类型
- 设备必须已物理接入主设备
- 需要明确驱动服务端的bundleName

### 执行约束
- 最大查询耗时：5秒
- 最大绑定耗时：10秒
- IPC通信超时：3秒
- 必须按顺序执行：查询 -> 绑定 -> 通信

### 内容约束
- 禁止使用硬编码的deviceId（必须通过queryDevices获取）
- 禁止跳过权限配置步骤
- 禁止在未绑定设备时进行IPC通信
- 必须实现错误处理和异常捕获

### 降级约束
- 设备查询失败：提示用户检查设备连接
- 设备绑定失败：提示用户检查驱动服务端配置
- IPC通信失败：提供重试机制和错误日志

## 调用流程和步骤

### 步骤1：创建工程和配置权限

**前置校验**：
1. 选择Empty Ability模板创建HarmonyOS工程（驱动客户端）
2. 确认产品形态为PC/2in1
3. 确认API version >= 18（使用`bindDriverWithDeviceId`需API version >= 19）

**build-profile.json5配置**（确认SDK版本）：
```json5
{
  "app": {
    "products": [
      {
        "name": "default",
        "targetSdkVersion": "5.1.0(18)",
        "compatibleSdkVersion": "5.1.0(18)",
        "runtimeOS": "HarmonyOS"
      }
    ]
  }
}
```
> 若需使用`bindDriverWithDeviceId`（API 19+），需将SDK版本调整为对应的API 19+版本（如`5.1.1(19)`）。

**权限配置**（module.json5）：
```json5
{
  "module": {
    "deviceTypes": [
      "default",
      "tablet",
      "2in1"
    ],
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER",
        "reason": "$string:permission_reason_ext_device_driver",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.ACCESS_DDK_DRIVERS",
        "reason": "$string:permission_reason_ddk_drivers",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**字符串资源配置**（resources/base/element/string.json）：
```json
{
  "string": [
    { "name": "permission_reason_ext_device_driver", "value": "用于查询和绑定扩展外设" },
    { "name": "permission_reason_ddk_drivers", "value": "用于绑定驱动服务端并进行IPC通信" }
  ]
}
```


### 步骤2：导入模块和定义常量

**示例代码**：
```typescript
import { hilog } from '@kit.PerformanceAnalysisKit';
import { deviceManager } from '@kit.DriverDevelopmentKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';

const REQUEST_CODE: number = 99; // 自定义通信Code
const productId: number = 4258;  // USB设备productId
const vendorId: number = 4817;   // USB设备vendorId
const DOMAIN = 0x0000;
```

### 步骤3：定义状态变量

**示例代码**：
```typescript
@State message: string = 'Hello';
private remote: rpc.IRemoteObject | null = null;
```

### 步骤4：查询目标设备

**示例代码**：
```typescript
private async queryTargetDeviceId(): Promise<number> {
  try {
    const devices: deviceManager.Device[] = deviceManager.queryDevices(deviceManager.BusType.USB);
    const index = devices.findIndex((item: deviceManager.Device) => {
      let usbDevice = item as deviceManager.USBDevice;
      hilog.info(DOMAIN, 'testTag', `usbDevice.productId = ${usbDevice.productId}, usbDevice.vendorId = ${usbDevice.vendorId}`);
      return usbDevice.productId === productId && usbDevice.vendorId === vendorId;
    });
    hilog.info(DOMAIN, 'testTag', `queryTargetDeviceId index = ${index}, deviceId = ${devices[index].deviceId}`);
    if (index < 0) {
      hilog.error(DOMAIN, 'testTag', 'can not find device');
      return -1;
    }
    return devices[index].deviceId;
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `queryDevice failed, err: ${JSON.stringify(error)}`);
  }
  return -1;
}
```

### 步骤5：绑定设备驱动

> **API版本说明**：`bindDriverWithDeviceId`从API 19开始支持；API 18需使用`bindDeviceDriver`（API 11起支持，API 19起废弃）。两者参数和返回值类型一致。

**示例代码（API 19+，推荐）**：
```typescript
private async getDriverRemote(deviceId: number): Promise<rpc.IRemoteObject | null> {
  try {
    let remoteDeviceDriver: deviceManager.RemoteDeviceDriver = await deviceManager.bindDriverWithDeviceId(deviceId,
      (err: BusinessError, id: number) => {
        hilog.info(DOMAIN, 'testTag', `device[${id}] id disconnect, err: ${JSON.stringify(err)}`);
      });
    return remoteDeviceDriver.remote;
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `bindDriverWithDeviceId failed, err: ${JSON.stringify(error)}`);
  }
  return null;
}
```

**示例代码（API 18，使用已废弃接口）**：
```typescript
private async getDriverRemote(deviceId: number): Promise<rpc.IRemoteObject | null> {
  try {
    let remoteDeviceDriver: deviceManager.RemoteDeviceDriver = await deviceManager.bindDeviceDriver(deviceId,
      (err: BusinessError, id: number) => {
        hilog.info(DOMAIN, 'testTag', `device[${id}] id disconnect, err: ${JSON.stringify(err)}`);
      });
    return remoteDeviceDriver.remote;
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `bindDeviceDriver failed, err: ${JSON.stringify(error)}`);
  }
  return null;
}
```

### 步骤6：与驱动服务端通信

**示例代码**：
```typescript
private async communicateWithRemote(): Promise<void> {
  const deviceId: number = await this.queryTargetDeviceId();
  hilog.info(DOMAIN, 'testTag', `queryTargetDeviceId, deviceId=${deviceId}`);
  if (deviceId < 0) {
    hilog.error(DOMAIN, 'testTag', 'can not find target device');
    return;
  }
  this.remote = await this.getDriverRemote(deviceId);
  if (this.remote === null) {
    hilog.error(DOMAIN, 'testTag', `getDriverRemote failed`);
    return;
  }
  let option = new rpc.MessageOption();
  let data = new rpc.MessageSequence();
  let reply = new rpc.MessageSequence();
  hilog.info(DOMAIN, 'testTag', `communicateWithRemote, message=${this.message}`);
  data.writeString(this.message);
  try {
    await this.remote.sendMessageRequest(REQUEST_CODE, data, reply, option);
    this.message = reply.readString();
    hilog.info(DOMAIN, 'testTag', `sendMessageRequest, message: ${this.message}`);
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `sendMessageRequest failed, err: ${JSON.stringify(error)}`);
  }
}
```

### 步骤7：解除设备绑定

> **API版本说明**：`unbindDriverWithDeviceId`从API 19开始支持；API 18需使用`unbindDevice`（API 10起支持，API 19起废弃）。

**示例代码（API 19+）**：
```typescript
private async unbindDevice(deviceId: number): Promise<void> {
  try {
    await deviceManager.unbindDriverWithDeviceId(deviceId);
    hilog.info(DOMAIN, 'testTag', `device unbound, deviceId=${deviceId}`);
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `unbindDriverWithDeviceId failed, err: ${JSON.stringify(error)}`);
  }
}
```

**示例代码（API 18）**：
```typescript
private async unbindDevice(deviceId: number): Promise<void> {
  try {
    await deviceManager.unbindDevice(deviceId);
    hilog.info(DOMAIN, 'testTag', `device unbound, deviceId=${deviceId}`);
  } catch (error) {
    hilog.error(DOMAIN, 'testTag', `unbindDevice failed, err: ${JSON.stringify(error)}`);
  }
}
```

### 步骤8：构建UI界面

**示例代码**：
```typescript
build() {
  Row() {
    Column() {
      Text(this.message)
        .fontSize($r('app.float.page_text_font_size'))
        .fontWeight(FontWeight.Bold)
        .onClick(() => {
          this.communicateWithRemote();
        })
    }
    .width('100%')
  }
  .height('100%')
}
```


### 步骤9：开发驱动服务端

**说明**：
驱动客户端完成后，需要开发对应的驱动服务端，请参考[开发无UI界面基础驱动](references/driverextensionability.md)。

### 步骤10：应用签名配置

**前置条件**：
1. 完成权限配置
2. 在AGC网站申请profile文件时，选择受限权限"ohos.permission.ACCESS_DDK_DRIVERS"
3. 在权限输入框填写驱动服务端的bundleName（多个以逗号分隔）

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限检查失败 | 确认已配置ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER和ohos.permission.ACCESS_DDK_DRIVERS权限，并在AGC网站申请profile时配置正确的bundleName |
| 22900001 | 扩展外设驱动服务异常或busType参数错误 | 1. 确认产品形态为PC/2in1；2. 重启设备；3. 检查busType参数是否为有效枚举值 |
| 26300001 | 扩展外设驱动服务异常 | 1. 确认产品形态为PC/2in1；2. 重启设备或提交问题单 |
| 26300002 | 驱动服务端不允许客户端绑定 | 检查驱动服务端module.json5中metadata的"ohos.permission.ACCESS_DDK_ALLOWED"值是否为"true" |
| 26300003 | 驱动客户端未绑定任何驱动服务端 | 先调用bindDriverWithDeviceId（API 19+）或bindDeviceDriver（API 18）成功后再调用对应的unbind接口 |
| 401 | 参数错误 | 检查必填参数是否指定、参数类型是否正确、参数校验是否通过 |

## 编译和修复问题

### 依赖声明
> HarmonyOS Kit通过import直接导入，无需在oh-package.json5中声明依赖。

| Kit名称 | 导入语句 | 最低API版本 |
|---------|---------|------------|
| DriverDevelopmentKit | `import { deviceManager } from '@kit.DriverDevelopmentKit'` | API 10 |
| IPCKit | `import { rpc } from '@kit.IPCKit'` | API 10 |
| PerformanceAnalysisKit | `import { hilog } from '@kit.PerformanceAnalysisKit'` | API 10 |
| BasicServicesKit | `import { BusinessError } from '@kit.BasicServicesKit'` | API 10 |

**接口版本说明**：
| 接口 | 起始API版本 | 废弃API版本 | 替代接口 |
|------|-----------|------------|---------|
| `queryDevices` | API 10 | - | - |
| `bindDeviceDriver` | API 11 | API 19 | `bindDriverWithDeviceId` |
| `unbindDevice` | API 10 | API 19 | `unbindDriverWithDeviceId` |
| `bindDriverWithDeviceId` | API 19 | - | - |
| `unbindDriverWithDeviceId` | API 19 | - | - |

### 环境要求
- HarmonyOS API version: 18及以上（使用`bindDriverWithDeviceId`需API 19+）
- 产品形态: PC/2in1
- DevEco Studio: 最新版本

### 编译命令
> 注意：首次编译会执行ohpm依赖安装和hvigor守护进程启动，耗时较长（约2-3分钟）。后续增量编译会快很多。

### 常见编译问题

**问题1：权限未配置导致编译失败**
```
Error: Permission ohos.permission.ACCESS_DDK_DRIVERS not declared
```
**解决方法**：在module.json5的requestPermissions中添加权限声明，并在HarmonyAppProvision配置文件的acls字段中申请受限权限。

**问题2：Kit导入失败**
```
Error: Cannot find module '@kit.DriverDevelopmentKit'
```
**解决方法**：确认API version >= 18，检查工程配置的compileSdkVersion。

**问题3：使用API 19+接口在API 18工程中编译报错**
```
Error: Property 'bindDriverWithDeviceId' does not exist on type 'typeof deviceManager'
```
**解决方法**：`bindDriverWithDeviceId`和`unbindDriverWithDeviceId`从API 19开始支持。API 18工程需改用`bindDeviceDriver`和`unbindDevice`（已废弃但可用），或将build-profile.json5的compatibleSdkVersion提升至API 19+。

**问题4：API设备能力告警（非错误，可忽略）**
```
WARN: The system capacity of this api 'deviceManager' is not supported on all devices
```
**说明**：此为预期告警，因为DriverDevelopmentKit仅在PC/2in1设备上支持。确保module.json5的deviceTypes包含"2in1"即可。

**问题5：使用已废弃接口告警（非错误，可忽略）**
```
WARN: 'bindDeviceDriver' has been deprecated.
WARN: 'unbindDevice' has been deprecated.
```
**说明**：API 18工程使用`bindDeviceDriver`/`unbindDevice`会产生废弃告警，属正常现象。API 19+工程应使用`bindDriverWithDeviceId`/`unbindDriverWithDeviceId`替代。

**问题6：异常处理告警（非错误，需修复）**
```
WARN: Function may throw exceptions. Special handling is required.
```
**解决方法**：对可能抛出异常的API调用（如`sendMessageRequest`）使用try-catch包裹。

**问题7：设备查询返回空列表**
```
devices.length = 0
```
**解决方法**：
1. 确认USB设备已物理连接
2. 确认产品形态为PC/2in1
3. 检查驱动服务端是否正常运行

**问题8：编译挂起或超时**
**解决方法**：
1. 确认build-profile.json5中的SDK版本与本地安装的SDK匹配（不要随意修改为未安装的API版本）
2. 清理后重新编译
3. 首次编译ohpm安装和hvigor守护进程启动较慢，需耐心等待

## 常见问题与解决方法

### Q1：如何获取USB设备的productId和vendorId？
**原因**：开发前需要知道目标设备的标识信息
**解决方法**：
- 先不设置过滤条件，查询所有USB设备
- 通过日志查看每个设备的productId和vendorId
- 找到目标设备后，记录其标识信息用于后续绑定

### Q2：绑定设备失败怎么办？
**原因**：可能是驱动服务端配置错误或权限不足
**解决方法**：
- 检查驱动服务端module.json5中"ohos.permission.ACCESS_DDK_ALLOWED"是否为"true"
- 确认已申请ohos.permission.ACCESS_DDK_DRIVERS权限
- 在AGC网站profile申请时填写正确的服务端bundleName
- 查看错误日志，根据错误码进行针对性处理

### Q3：IPC通信失败如何排查？
**原因**：可能是通信Code不匹配或数据格式错误
**解决方法**：
- 确认客户端和服务端使用相同的REQUEST_CODE
- 检查数据写入和读取的格式是否一致（如writeString对应readString）
- 确认驱动服务端已正确实现消息处理逻辑
- 查看服务端和客户端日志，定位具体错误位置

### Q4：应用签名失败怎么办？
**原因**：权限配置或profile文件申请不正确
**解决方法**：
- 先配置权限，再进行自动签名
- 确认在AGC网站申请profile时选择了"ohos.permission.ACCESS_DDK_DRIVERS"权限
- 在权限输入框填写了正确的服务端bundleName
- 多个服务端bundleName用逗号分隔

### Q5：如何在真机上测试？
**原因**：需要完整的开发和调试流程
**解决方法**：
- 完成客户端和服务端开发
- 配置权限和签名
- 在真机上同时安装客户端和服务端应用
- 连接USB设备进行测试

### Q6：API 18和API 19+应该使用哪套接口？
**原因**：`bindDriverWithDeviceId`/`unbindDriverWithDeviceId`从API 19开始支持，API 18仅支持已废弃的`bindDeviceDriver`/`unbindDevice`
**解决方法**：
- API 19+工程：使用`bindDriverWithDeviceId`和`unbindDriverWithDeviceId`（推荐）
- API 18工程：使用`bindDeviceDriver`和`unbindDevice`（会有废弃告警，功能正常）
- 两套接口参数签名和返回值类型一致，切换时仅需替换方法名

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "deviceId": "查询到的设备ID",
  "bindStatus": "设备绑定状态",
  "communicationResult": "IPC通信结果",
  "apiUsed": [
    "deviceManager.queryDevices",
    "deviceManager.bindDriverWithDeviceId (API 19+) 或 deviceManager.bindDeviceDriver (API 18)",
    "deviceManager.unbindDriverWithDeviceId (API 19+) 或 deviceManager.unbindDevice (API 18)",
    "rpc.IRemoteObject.sendMessageRequest"
  ]
}
```

## 参考文档

- [API开发指南](references/externaldevice-guidelines.md)
- [API参考说明](references/js-apis-driver-devicemanager.md)
- [驱动错误码](references/errorcode-devicemanager.md)
- [环境准备](references/environmental-preparation.md)
- [开发无UI界面基础驱动](references/driverextensionability.md)

## 完整示例代码

- [ArkTS示例代码（增强版）](assets/ui_driver_client_example.ets) - 包含查询、绑定、通信、解绑完整流程
- [ArkTS示例代码（原始版）](assets/Index.ets) - 官方文档原始示例
- [module.json5配置模板](assets/module_template.json5) - 含deviceTypes和权限配置
- [module.json5完整配置](assets/module.json5.json) - 含权限reason和usedScene

### 验证结果
- 编译环境：API 18（5.1.0(18)），HarmonyOS
- 编译结果：BUILD SUCCESSFUL，HAP产物155KB
- 使用接口：`queryDevices` + `bindDeviceDriver`（API 18）+ `sendMessageRequest` + `unbindDevice`
- 预期告警：deprecated（API 18使用废弃接口）、system capacity（PC/2in1专用API）
