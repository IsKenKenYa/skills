---
name: hmos-driver-development-kit-driverextensionability
description: 实现无UI界面的基础驱动开发，支持鼠标键盘等简单设备即插即用，通过DriverExtensionAbility提供生命周期管理和IPC通信能力，适用于不需要UI配置的硬件设备驱动开发场景
---

# 开发无UI界面基础驱动技能

## 功能描述

本技能提供无UI界面基础驱动的完整开发方案，通过DriverExtensionAbility实现驱动的生命周期管理和进程间通信（IPC）。适用于鼠标、键盘等不需要通过UI界面设置驱动能力的简单设备，保证设备的即插即用功能。

核心能力包括：
- 驱动生命周期管理（创建、销毁、连接、断开）
- IPC通信机制（基于rpc.RemoteObject）
- 设备绑定和解绑管理
- 驱动状态上报
- module.json5配置管理

## 使用场景

### 触发词
- "开发无UI驱动"
- "DriverExtensionAbility开发"
- "基础驱动开发"
- "鼠标驱动"
- "键盘驱动"
- "即插即用驱动"

### 能做
- 创建DriverExtensionAbility驱动扩展能力
- 实现驱动的生命周期回调（onInit、onRelease、onConnect、onDisconnect）
- 实现IPC通信处理（onRemoteMessageRequest）
- 配置驱动的module.json5元数据
- 处理设备绑定和解绑请求
- 实现简单的设备数据处理和返回

### 绝不做
- 不开发带UI界面的驱动（应使用"开发带UI界面基础驱动"技能）
- 不处理复杂的设备协议（如HID、USB、串口协议等专项驱动）
- 不直接操作硬件设备底层接口
- 不处理超出DriverExtensionAbility范围的系统服务

### 补充
- 仅支持Stage模型
- API version 10及以上版本
- 需要配置权限：ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER
- 需要配置module.json5中的extensionAbilities和metadata

## 调用规范和规则

### 输入约束
- 设备类型：USB设备（支持vid/pid配置）
- 请求码范围：建议使用1-999的整数
- 数据长度：IPC消息数据建议不超过64KB
- 文件路径：DriverExtensionAbility源码文件路径应在ets目录下

### 执行约束
- 最大编译耗时：120秒
- 最大部署耗时：60秒
- IPC通信响应时间：建议不超过500ms
- 避免在生命周期回调中执行耗时操作

### 内容约束
- 禁止在onInit中执行阻塞操作
- 禁止在onConnect中返回null对象
- 禁止使用高危函数（如eval、exec等）
- 禁止在onRemoteMessageRequest中忽略REQUEST_CODE校验
- 禁止硬编码敏感信息（如设备密钥）

### 降级约束
- IPC通信失败：记录错误日志，返回false并提示客户端重新连接
- 设备绑定失败：提示用户检查设备连接状态和权限配置
- 配置文件错误：提供配置模板和错误提示，引导用户修正
- 权限不足：明确提示缺少的权限名称和申请方法

## 调用流程和步骤

### 步骤1：环境准备和工程创建

**前置校验**：
1. 确认开发环境已安装DevEco Studio
2. 确认已配置HarmonyOS SDK（API version 10+）
3. 确认已创建HarmonyOS工程

**参数准备**：
```typescript
// 工程配置参数
const projectConfig = {
  projectName: 'DriverDemo',
  projectType: 'entry',
  deviceTypes: ['default'],
  apiVersion: 10
};
```

**操作步骤**：
1. 创建新工程或使用现有工程
2. 在ets目录下创建driverextability子目录
3. 创建DriverExtAbility.ets文件

### 步骤2：实现DriverExtensionAbility类

**导入模块**：
```typescript
import { DriverExtensionAbility } from '@kit.DriverDevelopmentKit';
import { Want } from '@kit.AbilityKit';
import { rpc } from '@kit.IPCKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const REQUEST_CODE = 99; // 与客户端约定的请求码
const LOG_TAG = 'DriverExtAbility';
const LOG_DOMAIN = 0xFF00;
```

**定义Stub类（IPC通信处理）**：
```typescript
class StubTest extends rpc.RemoteObject {
  constructor(descriptor: string) {
    super(descriptor);
  }

  onRemoteMessageRequest(code: number, data: rpc.MessageSequence, reply: rpc.MessageSequence,
    option: rpc.MessageOption): boolean {
    try {
      if (code === REQUEST_CODE) {
        // 接收客户端传递的数据
        let requestData: string = data.readString();
        hilog.info(LOG_DOMAIN, LOG_TAG, `Received data: ${requestData}`);
        
        // 处理数据并返回结果
        let responseData = `${requestData} World`;
        reply.writeString(responseData);
        hilog.info(LOG_DOMAIN, LOG_TAG, `Reply data: ${responseData}`);
        
        return true;
      } else {
        hilog.warn(LOG_DOMAIN, LOG_TAG, `Invalid request code: ${code}`);
        return false;
      }
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `IPC communication error: ${error.message}`);
      return false;
    }
  }
}
```

**实现DriverExtensionAbility生命周期**：
```typescript
export default class DriverExtAbility extends DriverExtensionAbility {
  onInit(want: Want): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `onInit, ability: ${want.abilityName}`);
      // 执行初始化操作，如资源准备、配置加载等
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `onInit error: ${error.message}`);
    }
  }

  onRelease(): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, 'onRelease');
      // 执行资源清理操作，如释放内存、关闭连接等
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `onRelease error: ${error.message}`);
    }
  }

  onConnect(want: Want): rpc.RemoteObject {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `onConnect, ability: ${want.abilityName}`);
      // 返回Stub对象用于IPC通信
      return new StubTest('DriverStub');
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `onConnect error: ${error.message}`);
      // 错误情况下也必须返回有效的RemoteObject
      return new StubTest('ErrorStub');
    }
  }

  onDisconnect(want: Want): void {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `onDisconnect, ability: ${want.abilityName}`);
      // 执行断开连接后的清理操作
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `onDisconnect error: ${error.message}`);
    }
  }

  onDump(params: Array<string>): Array<string> {
    try {
      hilog.info(LOG_DOMAIN, LOG_TAG, `onDump, params: ${JSON.stringify(params)}`);
      // 返回诊断信息
      return ['Driver status: normal', 'Connected devices: 0'];
    } catch (error) {
      hilog.error(LOG_DOMAIN, LOG_TAG, `onDump error: ${error.message}`);
      return ['Error occurred'];
    }
  }
}
```

### 步骤3：配置module.json5

**配置extensionAbilities**：
```json
{
  "module": {
    "name": "entry",
    "type": "entry",
    "description": "$string:module_desc",
    "mainElement": "EntryAbility",
    "deviceTypes": ["default"],
    "requestPermissions": [
      {
        "name": "ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER"
      }
    ],
    "deliveryWithInstall": true,
    "installationFree": false,
    "pages": "$profile:main_pages",
    "extensionAbilities": [
      {
        "name": "DriverExtAbility",
        "icon": "$media:startIcon",
        "description": "Driver Extension Ability",
        "type": "driver",
        "exported": true,
        "srcEntry": "./ets/driverextability/DriverExtAbility.ets",
        "metadata": [
          {
            "name": "bus",
            "value": "USB"
          },
          {
            "name": "desc",
            "value": "Sample Driver Extension Ability"
          },
          {
            "name": "vendor",
            "value": "SampleVendor"
          },
          {
            "name": "vid",
            "value": "0x12D1"
          },
          {
            "name": "pid",
            "value": "0x10A2"
          },
          {
            "name": "launchOnBind",
            "value": "true"
          },
          {
            "name": "ohos.permission.ACCESS_DDK_ALLOWED",
            "value": "true"
          }
        ]
      }
    ]
  }
}
```

**metadata字段说明**：
- `bus`: 必填，设备总线类型（如USB）
- `desc`: 选填，驱动描述信息
- `vendor`: 选填，驱动厂商名称
- `vid`: USB Vendor ID（16进制）
- `pid`: USB Product ID（16进制）
- `launchOnBind`: 是否延迟拉起（true/false）
- `ohos.permission.ACCESS_DDK_ALLOWED`: 是否允许应用访问（true/false）

### 步骤4：实现客户端绑定（可选参考）

**客户端绑定示例**：
```typescript
import { deviceManager } from '@kit.DriverDevelopmentKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function bindDriver(): Promise<void> {
  try {
    // 查询设备列表
    let devices = deviceManager.queryDevices(deviceManager.BusType.USB);
    if (devices.length === 0) {
      console.error('No devices found');
      return;
    }
    
    // 获取设备ID
    let deviceId = devices[0].deviceId;
    
    // 绑定驱动
    deviceManager.bindDriverWithDeviceId(deviceId, (error: BusinessError, data: number) => {
      if (error) {
        console.error(`Device disconnected: ${error.message}`);
      } else {
        console.info(`Device unbound: ${data}`);
      }
    }).then((remoteDriver: deviceManager.RemoteDeviceDriver) => {
      console.info(`Driver bound successfully, deviceId: ${remoteDriver.deviceId}`);
      // 可以通过remoteDriver.remote进行IPC通信
    }).catch((error: BusinessError) => {
      console.error(`Bind driver failed: ${error.code}, ${error.message}`);
    });
  } catch (error) {
    let e: BusinessError = error as BusinessError;
    console.error(`Exception: ${e.code}, ${e.message}`);
  }
}
```

### 步骤5：编译和部署

**编译命令**：
```bash
# 在DevEco Studio中执行编译
hvigorw assembleHap --mode module -p module=entry@default -p product=default
```

**部署验证**：
1. 连接真机设备
2. 安装HAP：`hdc install entry-default-signed.hap`
3. 检查驱动状态：`hdc shell ps -ef | grep driver`
4. 测试IPC通信：通过客户端应用发起请求

### 步骤6：错误处理和日志记录

**全局错误处理**：
```typescript
// 在DriverExtAbility中统一错误处理
private handleError(methodName: string, error: Error): void {
  hilog.error(LOG_DOMAIN, LOG_TAG, `${methodName} failed: ${error.message}`);
  // 根据错误类型采取不同的处理策略
  if (error.message.includes('permission')) {
    // 权限错误，提示检查配置
    hilog.error(LOG_DOMAIN, LOG_TAG, 'Please check permission configuration');
  } else if (error.message.includes('IPC')) {
    // IPC通信错误，记录并尝试恢复
    hilog.error(LOG_DOMAIN, LOG_TAG, 'IPC communication failed, please reconnect');
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限检查失败 | 在module.json5中添加ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER权限 |
| 401 | 参数错误 | 检查参数类型和取值范围，确保必填参数已指定 |
| 1900001 | mmap系统调用失败 | 检查内存分配，减少数据大小或重启应用 |
| 1900007 | IPC通信失败 | 检查RemoteObject状态，重新建立连接 |
| 1900008 | RemoteObject无效 | 确保返回有效的RemoteObject对象，检查对象序列化 |
| 1900009 | 写入MessageSequence失败 | 检查数据格式和大小，确保不超过容量限制 |
| 1900010 | 读取MessageSequence失败 | 检查数据写入顺序，确保读写操作匹配 |
| 22900001 | ExternalDeviceManager服务异常 | 检查系统服务状态，重启设备或重新安装驱动 |
| 26300001 | ExternalDeviceManager服务异常 | 检查驱动服务配置和系统状态 |
| 26300002 | 驱动服务不允许客户端绑定 | 检查metadata中的ohos.permission.ACCESS_DDK_ALLOWED配置 |
| 26300003 | 没有绑定关系 | 先执行bindDriver操作后再尝试unbind |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DriverDevelopmentKit": "^10.0.0",
    "@kit.AbilityKit": "^10.0.0",
    "@kit.IPCKit": "^10.0.0",
    "@kit.PerformanceAnalysisKit": "^10.0.0"
  }
}
```

### 环境要求
- DevEco Studio: 3.1及以上
- HarmonyOS SDK: API version 10及以上
- Node.js: 14.19.1及以上
- hvigor: 3.0.0及以上

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.DriverDevelopmentKit'
```
**解决方法**：
- 确认SDK版本不低于API version 10
- 在DevEco Studio中下载对应的SDK包
- 检查oh-package.json5中的依赖声明

**问题2：类型定义错误**
```
Error: Property 'DriverExtensionAbility' does not exist on type 'DriverDevelopmentKit'
```
**解决方法**：
- 检查导入语句：`import { DriverExtensionAbility } from '@kit.DriverDevelopmentKit';`
- 确认API version符合要求

**问题3：权限配置错误**
```
Error: Permission ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER is not declared
```
**解决方法**：
- 在module.json5的requestPermissions中添加权限声明
- 完成后重新执行自动签名

**问题4：metadata配置错误**
```
Error: Required metadata field 'bus' is missing
```
**解决方法**：
- 确认extensionAbilities中的metadata包含必填字段：bus
- 检查metadata字段名称和格式是否符合规范

## 常见问题与解决方法

### Q1：驱动无法被客户端绑定
**原因**：
- 权限配置缺失或不正确
- metadata配置错误（vid/pid不匹配）
- 驱动服务未正确启动

**解决方法**：
- 检查module.json5中的requestPermissions是否包含必要权限
- 验证metadata中的vid和pid是否与实际设备匹配
- 查看系统日志确认驱动服务启动状态
- 检查exported字段是否设置为true

### Q2：IPC通信返回数据不正确
**原因**：
- REQUEST_CODE不匹配
- 数据读写顺序错误
- MessageSequence使用不规范

**解决方法**：
- 确认客户端和服务端使用相同的REQUEST_CODE
- 确保writeString和readString的调用顺序一致
- 检查数据是否正确写入reply对象
- 增加日志记录确认数据内容

### Q3：驱动生命周期回调未执行
**原因**：
- DriverExtensionAbility未正确注册
- srcEntry路径错误
- module.json5配置错误

**解决方法**：
- 检查module.json5中extensionAbilities的配置
- 验证srcEntry路径是否指向正确的源文件
- 确认type字段设置为"driver"
- 检查DriverExtensionAbility类的导出声明

### Q4：编译后HAP安装失败
**原因**：
- 签名配置错误
- 权限申请不完整
- 设备API版本不匹配

**解决方法**：
- 完成自动签名配置
- 在HarmonyAppProvision中配置必要的acls权限
- 确认设备支持的API version不低于10

### Q5：驱动服务异常退出
**原因**：
- 内存泄漏或资源未释放
- 异常处理不完善
- 生命周期回调中执行了阻塞操作

**解决方法**：
- 在onRelease中正确释放资源
- 添加try-catch错误处理
- 避免在生命周期回调中执行耗时操作（>500ms）
- 使用hilog记录关键操作和异常信息

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "driverName": "DriverExtAbility",
  "apiVersion": "10+",
  "permissions": [
    "ohos.permission.ACCESS_EXTENSIONAL_DEVICE_DRIVER"
  ],
  "apisUsed": [
    "DriverExtensionAbility",
    "DriverExtensionContext",
    "rpc.RemoteObject",
    "rpc.MessageSequence",
    "rpc.MessageOption",
    "Want"
  ],
  "configuration": {
    "extensionType": "driver",
    "busType": "USB",
    "metadataFields": ["bus", "desc", "vendor", "vid", "pid", "launchOnBind"]
  },
  "testStatus": {
    "ipcCommunication": "passed",
    "lifecycleCallbacks": "passed",
    "permissionCheck": "passed"
  }
}
```

## 参考文档

- [API开发指南：开发无UI界面基础驱动](references/driverextensionability.md)
- [API参考：DriverExtensionAbility](references/js-apis-app-ability-driverextensionability.md)
- [API参考：外设管理deviceManager](references/js-apis-driver-devicemanager.md)
- [API参考：DriverExtensionContext](references/js-apis-inner-application-driverextensioncontext.md)
- [API参考：RPC通信](references/js-apis-rpc.md)
- [开发指南：环境准备](references/environmental-preparation.md)

## 完整示例代码

- [DriverExtensionAbility完整实现](assets/DriverExtAbility.ets)
- [module.json5配置示例](assets/module.json5)
- [客户端绑定示例](assets/ClientBindDemo.ets)
