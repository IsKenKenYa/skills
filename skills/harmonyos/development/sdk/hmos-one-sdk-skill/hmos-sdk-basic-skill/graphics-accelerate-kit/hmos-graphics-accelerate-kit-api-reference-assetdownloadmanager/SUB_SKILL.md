---
name: hmos-graphics-accelerate-kit-api-reference-assetdownloadmanager
description: 实现extension系统托管下载资源包功能，支持安装、更新、空闲三种触发场景，最多200条下载任务，需配置域名白名单和存储空间检查，适用于游戏资源包后台自动下载场景
---

# extension系统托管下载技能

## 功能描述

本技能用于实现HarmonyOS游戏资源加速服务的extension系统托管下载功能。当用户在应用市场安装或更新游戏后，或在设备满足闲时条件时，系统会自动唤醒ExtensionAbility进程，通过调用相关接口获取资源包下载任务列表，并自动执行后台下载。

**核心能力**：
- 自动响应安装、更新、空闲三种触发场景
- 系统托管下载，无需应用主动调用
- 支持华为CDN和三方CDN资源下载
- 提供下载成功/失败/终止的回调通知
- 自动管理下载任务生命周期

**技术特点**：
- ExtensionAbility为轻量、独立的子进程，不允许唤醒主进程
- 支持域名白名单校验，保障下载安全
- 自动检查存储空间（需大于资源大小的三倍）
- 最多返回200条下载任务配置

## 使用场景

### 触发词
- "extension系统托管下载"
- "游戏资源包后台下载"
- "系统自动下载资源"
- "AssetAccelerationExtensionAbility"
- "后台资源加速"

### 能做
- 实现extension系统托管下载的完整流程
- 配置ExtensionAbility并实现生命周期回调方法
- 处理安装、更新、空闲三种触发场景
- 生成资源包下载任务配置列表（最多200条）
- 接收并处理下载成功/失败/终止通知
- 实现资源文件的转移、解压等后续处理逻辑

### 绝不做
- 不在ExtensionAbility中执行耗时操作（会阻塞系统下载流程）
- 不在ExtensionAbility中唤醒主进程
- 不返回超过200条的下载任务配置
- 不使用域名白名单之外的URL（会直接失败）
- 不在存储空间不足时强制启用下载功能

### 补充
- ExtensionAbility运行在独立的轻量子进程中，与主应用进程隔离
- 系统会自动管理ExtensionAbility的生命周期，无需手动启动或停止
- 下载的临时文件存储在应用缓存目录（cache）下
- 需要在module.json5中正确配置extensionAbilities信息
- API起始版本：5.1.0(18)，仅支持Stage模型

## 调用规范和规则

### 输入约束
- **触发场景类型**：ContentRequestType枚举值（'INSTALL' | 'UPDATE' | 'IDLE'）
- **manifestUrl长度**：最大512字节（华为CDN时由系统提供，三方CDN时为空字符串）
- **下载任务数量**：最多200条AssetDownloadConfig配置
- **identifier长度**：最大64字节
- **url长度**：最大512字节，必须以http或https开头
- **groupId长度**：最大32字节
- **fileName长度**：最大128字节
- **userData长度**：最大1024字节

### 执行约束
- **存储空间要求**：用户设备剩余存储空间必须大于maxBackgroundDownloadSize的三倍
- **域名白名单**：所有下载任务的URL域名必须在domainList中配置
- **ExtensionAbility进程限制**：轻量、独立子进程，不允许唤醒主进程
- **回调方法执行时间**：避免耗时操作，建议在onExtensionWillTerminate中进行资源清理

### 内容约束
- **禁止返回超过200条下载任务配置**
- **禁止使用域名白名单之外的URL**
- **禁止在onExtensionWillTerminate中执行耗时操作**
- **禁止在ExtensionAbility中调用禁止的API**：
  - assetDownloadManager.fetchManifestUrl
  - assetDownloadManager.removeAssetDownloadTask
  - assetDownloadManager.fetchAllAssetDownloadTasks
  - assetDownloadManager.removeAllAssetDownloadTasks
  - assetDownloadManager.fetchGroupAssetDownloadTasks
  - assetDownloadManager.removeGroupAssetDownloadTasks
  - assetDownloadManager.limitDownloadTaskSpeed
  - assetDownloadManager.reportDownloadProgress

### 降级约束
- **存储空间不足**：系统自动禁用ExtensionAbility，不执行下载
- **域名不在白名单**：下载任务直接失败，触发onBackgroundDownloadFailed回调
- **manifestUrl解析失败**：可返回空的任务列表，系统会继续处理
- **ExtensionAbility执行超时**：触发onExtensionWillTerminate回调（错误码1016600005）

## 调用流程和步骤

### 步骤1：配置ExtensionAbility

**前置校验**：
1. 确认应用已配置ohos.permission.INTERNET权限
2. 确认已正确配置域名白名单（三方CDN需前往AppGallery Connect配置）
3. 确认应用使用Stage模型

**配置module.json5**：
```typescript
// 在src/main/module.json5的extensionAbilities层级中添加配置
"extensionAbilities": [
  {
    "name": "AssetAccelExtAbility", // ExtensionAbility组件名称
    "srcEntry": "./ets/extensionability/AssetAccelExtAbility.ets", // 代码路径
    "type": "assetAcceleration" // 类型固定为assetAcceleration
  }
]
```

### 步骤2：实现AssetAccelerationExtensionAbility类

**导入必要模块**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { assetDownloadManager, AssetAccelerationExtensionAbility, 
         AssetAccelerationExtensionInfo, ContentRequestType } from '@kit.GraphicsAccelerateKit';
```

**创建ExtensionAbility类**：
```typescript
export default class AssetAccelExtAbility extends AssetAccelerationExtensionAbility {
  // 实现生命周期回调方法
}
```

### 步骤3：实现onDownloadContentRequest方法

**方法说明**：
安装应用、更新应用、设备闲时，系统调用该方法获取资源包下载任务列表。

**示例代码**：
```typescript
async onDownloadContentRequest(requestType: ContentRequestType, manifestUrl: string,
  assetAccelerationExtensionInfo: AssetAccelerationExtensionInfo): Promise<assetDownloadManager.AssetDownloadConfig[]> {
  // 获取ExtensionContext上下文
  const context = this.context as common.ExtensionContext;
  console.info('AssetAccelDemo', `application file directory = ${context.filesDir}`);
  console.info('AssetAccelDemo', `onDownloadContentRequest enter, requestType: ${requestType}, manifestUrl: ${manifestUrl}.`);
  
  // 判断manifestUrl是否为空
  if (manifestUrl && manifestUrl.length > 0) {
    // manifestUrl不为空：华为CDN资源
    // 解析manifestUrl指向的资源清单文件，生成下载任务列表
    // 具体解析逻辑需根据实际manifest文件格式实现
  } else {
    // manifestUrl为空：三方CDN资源
    // 根据业务逻辑生成下载任务列表
  }
  
  // 构造下载任务配置列表（最多200条）
  let downloadConfigArr: Array<assetDownloadManager.AssetDownloadConfig> = [];
  
  // 示例：添加一个下载任务
  let downloadConfig: assetDownloadManager.AssetDownloadConfig = {
    identifier: 'resource_pack_001', // 任务唯一标识，最大64字节
    url: 'https://example.com/resource/pack001.bin', // 下载URL，最大512字节
    isEssential: true, // 是否为必需资源（优先级更高）
    groupId: 'version_1.0.0', // 组ID（版本信息），最大32字节
    fileName: 'pack001.bin', // 文件名，最大128字节
    userData: 'custom_data' // 用户自定义扩展字段，最大1024字节
  };
  
  downloadConfigArr.push(downloadConfig);
  
  // 返回任务列表（最多200条）
  return downloadConfigArr;
}
```

**参数校验**：
```typescript
// 校验identifier长度
if (downloadConfig.identifier.length > 64) {
  console.error('AssetAccelDemo', 'identifier exceeds maximum length 64 bytes');
  return [];
}

// 校验url格式和长度
if (!downloadConfig.url.startsWith('http://') && !downloadConfig.url.startsWith('https://')) {
  console.error('AssetAccelDemo', 'url must start with http or https');
  return [];
}
if (downloadConfig.url.length > 512) {
  console.error('AssetAccelDemo', 'url exceeds maximum length 512 bytes');
  return [];
}

// 校验域名是否在白名单中
const domainList = assetAccelerationExtensionInfo.domainList;
const urlDomain = extractDomain(downloadConfig.url); // 提取域名函数
if (!domainList.includes(urlDomain)) {
  console.error('AssetAccelDemo', `domain ${urlDomain} not in whitelist`);
  return [];
}
```

### 步骤4：实现onBackgroundDownloadSucceeded方法

**方法说明**：
系统后台下载任务成功时调用该方法，通知ExtensionAbility下载成功。

**示例代码**：
```typescript
async onBackgroundDownloadSucceeded(downloadTask: assetDownloadManager.AssetDownloadTask,
  filePath: string): Promise<void> {
  console.info('AssetAccelDemo', `onBackgroundDownloadSucceeded enter, taskId: ${downloadTask.taskId}, filePath: ${filePath}`);
  
  // 获取下载任务配置信息
  const config = downloadTask.config;
  console.info('AssetAccelDemo', `download identifier: ${config.identifier}, fileName: ${config.fileName}`);
  
  // 执行后续处理逻辑
  try {
    // 1. 文件转移：从缓存目录转移到应用文件目录
    const context = this.context as common.ExtensionContext;
    const targetPath = `${context.filesDir}/${config.fileName}`;
    
    // 实现文件转移逻辑（需要使用fs模块）
    // await transferFile(filePath, targetPath);
    
    // 2. 文件解压：如果资源包需要解压
    // await decompressFile(targetPath);
    
    // 3. 更新应用状态：标记资源已就绪
    // await updateResourceStatus(config.identifier, 'ready');
    
    console.info('AssetAccelDemo', `resource ${config.identifier} processed successfully`);
  } catch (error) {
    console.error('AssetAccelDemo', `failed to process resource: ${error.message}`);
  }
}
```

### 步骤5：实现onBackgroundDownloadFailed方法

**方法说明**：
系统后台下载任务失败时调用该方法，通知ExtensionAbility下载失败。

**示例代码**：
```typescript
async onBackgroundDownloadFailed(downloadTask: assetDownloadManager.AssetDownloadTask,
  fault: assetDownloadManager.DownloadFault): Promise<void> {
  console.error('AssetAccelDemo', `onBackgroundDownloadFailed enter, download url: ${downloadTask.config.url}, fault: ${fault}`);
  
  // 根据失败原因执行处理逻辑
  switch (fault) {
    case assetDownloadManager.DownloadFault.FAULT_FILE_ALREADY_EXISTS:
      // 资源包已存在，无需重新下载
      console.info('AssetAccelDemo', 'resource already exists');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_INSUFFICIENT_SPACE:
      // 存储空间不足
      console.error('AssetAccelDemo', 'insufficient storage space');
      // 可通知用户清理空间或延迟下载
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_DISCONNECT:
      // 网络连接断开
      console.error('AssetAccelDemo', 'network disconnected');
      // 可记录失败状态，等待下次触发
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_TIMEOUT:
      // 下载超时
      console.error('AssetAccelDemo', 'download timeout');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_PROTOCOL:
      // HTTP协议错误（如500、400）
      console.error('AssetAccelDemo', 'HTTP protocol error');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_DNS:
      // DNS解析失败
      console.error('AssetAccelDemo', 'DNS resolution failed');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_SSL:
      // SSL/TLS证书错误
      console.error('AssetAccelDemo', 'SSL certificate error');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_REDIRECT:
      // 重定向错误
      console.error('AssetAccelDemo', 'redirect error');
      break;
      
    case assetDownloadManager.DownloadFault.FAULT_FILE_ERROR:
      // 文件操作失败
      console.error('AssetAccelDemo', 'file operation failed');
      break;
      
    default:
      // 未知错误
      console.error('AssetAccelDemo', 'unknown download fault');
      break;
  }
  
  // 记录失败状态，可用于后续恢复或重试
  // await recordDownloadFailure(downloadTask.config.identifier, fault);
}
```

### 步骤6：实现onExtensionWillTerminate方法

**方法说明**：
ExtensionAbility生命周期即将结束时调用该方法，通知关闭资源包后台下载功能。

**示例代码**：
```typescript
async onExtensionWillTerminate(error?: BusinessError<void>): Promise<void> {
  // 避免耗时操作
  if (error) {
    console.error('AssetAccelDemo', `onExtensionWillTerminate enter, error code: ${error.code}, message: ${error.message}`);
    
    // 根据错误码处理
    if (error.code === 1016600005) {
      // ExtensionAbility方法执行超时
      console.error('AssetAccelDemo', 'ExtensionAbility method execution timeout');
    } else if (error.code === 1016600006) {
      // ExtensionAbility生命周期方法出现异常
      console.error('AssetAccelDemo', 'ExtensionAbility lifecycle method exception');
    } else if (error.code === 1016600094) {
      // 服务异常
      console.error('AssetAccelDemo', 'service error');
    } else if (error.code === 401) {
      // 参数错误
      console.error('AssetAccelDemo', 'parameter error');
    }
    
    // 异常终止时的处理逻辑
    // await cleanupResourcesOnError();
    return;
  }
  
  // 正常终止时的资源清理
  console.info('AssetAccelDemo', 'ExtensionAbility will terminate normally');
  
  // 执行资源清理（避免耗时操作）
  // 例如：保存下载状态、清理临时文件等
  // await saveDownloadStatus();
  // await cleanupTempFiles();
}
```

### 步骤7：错误处理和异常捕获

**全局错误处理**：
```typescript
export default class AssetAccelExtAbility extends AssetAccelerationExtensionAbility {
  async onDownloadContentRequest(requestType: ContentRequestType, manifestUrl: string,
    assetAccelerationExtensionInfo: AssetAccelerationExtensionInfo): Promise<assetDownloadManager.AssetDownloadConfig[]> {
    try {
      // 业务逻辑
      const downloadConfigArr = await this.generateDownloadTasks(manifestUrl, assetAccelerationExtensionInfo);
      return downloadConfigArr;
    } catch (error) {
      console.error('AssetAccelDemo', `onDownloadContentRequest error: ${error.message}`);
      // 返回空列表，避免阻塞系统流程
      return [];
    }
  }
  
  private async generateDownloadTasks(manifestUrl: string, info: AssetAccelerationExtensionInfo): 
    Promise<assetDownloadManager.AssetDownloadConfig[]> {
    // 实现具体的任务生成逻辑
    return [];
  }
}
```

## 错误码说明

### ExtensionAbility生命周期错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误 | 检查传入参数类型和长度是否符合要求 |
| 1016600005 | ExtensionAbility方法执行超时 | 优化方法执行逻辑，避免耗时操作 |
| 1016600006 | ExtensionAbility生命周期方法出现异常 | 检查生命周期方法实现，增加异常捕获 |
| 1016600094 | 服务异常 | 检查系统服务状态，等待服务恢复 |

### 下载任务错误码（DownloadFault）

| 错误码值 | 错误类型 | 说明 | 解决方法 |
|---------|---------|------|---------|
| 0 | FAULT_FILE_ALREADY_EXISTS | 资源包已存在 | 检查文件是否已下载，可跳过重复下载 |
| 1 | FAULT_FILE_ERROR | 文件操作失败 | 检查文件权限和存储状态 |
| 2 | FAULT_INSUFFICIENT_SPACE | 存储空间不足 | 提示用户清理空间，或减少资源大小 |
| 3 | FAULT_DISCONNECT | 网络连接断开 | 等待网络恢复后重新触发下载 |
| 4 | FAULT_TIMEOUT | 下载超时 | 检查网络状态，增加超时时间或分片下载 |
| 5 | FAULT_PROTOCOL | HTTP协议错误 | 检查服务器状态，验证URL有效性 |
| 6 | FAULT_DNS | DNS解析失败 | 检查域名配置，验证网络DNS设置 |
| 7 | FAULT_SSL | SSL/TLS证书错误 | 检查证书配置，验证HTTPS证书有效性 |
| 8 | FAULT_REDIRECT | 重定向错误 | 检查重定向URL配置，避免过多重定向 |
| 9 | FAULT_UNKNOWN | 未知错误 | 记录错误日志，联系技术支持 |

## 编译和修复问题

### 依赖声明

**module.json5权限配置**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.INTERNET",
        "reason": "用于游戏资源包下载",
        "usedScene": {
          "abilities": ["AssetAccelExtAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**导入依赖**：
```typescript
import { BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { assetDownloadManager, AssetAccelerationExtensionAbility, 
         AssetAccelerationExtensionInfo, ContentRequestType } from '@kit.GraphicsAccelerateKit';
```

### 环境要求
- **HarmonyOS API版本**：5.1.0(18)及以上
- **应用模型**：Stage模型（不支持FA模型）
- **系统能力**：SystemCapability.GraphicsGame.AssetAcceleration

### 常见编译问题

**问题1：ExtensionAbility类型配置错误**
```
Error: ExtensionAbility type 'assetAcceleration' is not supported
```
**解决方法**：
- 确认使用HarmonyOS API 5.1.0(18)及以上版本
- 检查module.json5中type字段是否正确设置为"assetAcceleration"

**问题2：导入模块失败**
```
Error: Cannot find module '@kit.GraphicsAccelerateKit'
```
**解决方法**：
- 确认DevEco Studio版本支持GraphicsAccelerateKit
- 检查项目SDK版本配置，确保使用API 5.1.0(18)及以上

**问题3：权限配置缺失**
```
Error: Permission ohos.permission.INTERNET is required
```
**解决方法**：
- 在module.json5中添加ohos.permission.INTERNET权限配置

**问题4：参数类型错误**
```
Error: Parameter type mismatch for 'identifier'
```
**解决方法**：
- 检查AssetDownloadConfig各字段类型是否符合定义
- identifier必须为string类型，最大64字节

**问题5：域名白名单未配置**
```
Error: The domain name is not in the domain name trustlist (1016600001)
```
**解决方法**：
- 三方CDN：前往AppGallery Connect配置域名白名单
- 华为CDN：系统自动配置，无需手动设置

## 常见问题与解决方法

### Q1：ExtensionAbility未被系统唤醒
**原因**：
- 未正确配置module.json5中的extensionAbilities信息
- 应用未安装在应用市场，或未触发安装/更新/空闲场景
- 设备存储空间不足（小于maxBackgroundDownloadSize的三倍）

**解决方法**：
- 检查module.json5配置：name、srcEntry、type字段是否正确
- 通过应用市场安装或更新应用，触发系统唤醒
- 检查设备存储空间，确保有足够空间
- 查看系统日志，确认ExtensionAbility是否被调用

### Q2：下载任务配置返回空列表
**原因**：
- manifestUrl解析失败或格式错误
- 业务逻辑判断无需下载资源
- 参数校验失败导致提前返回

**解决方法**：
- 检查manifestUrl格式和内容，确保可正确解析
- 验证业务逻辑，确认是否需要生成下载任务
- 检查参数校验逻辑，避免过度校验导致返回空列表

### Q3：下载任务直接失败（域名不在白名单）
**原因**：
- AssetDownloadConfig中的URL域名未在domainList中配置
- 三方CDN域名未在AppGallery Connect中配置白名单

**解决方法**：
- 检查AssetAccelerationExtensionInfo中的domainList配置
- 三方CDN：前往AppGallery Connect配置域名白名单
- 华为CDN：系统自动配置域名白名单，无需手动设置

### Q4：ExtensionAbility执行超时
**原因**：
- onDownloadContentRequest方法执行耗时过长
- 在回调方法中进行了复杂的计算或IO操作

**解决方法**：
- 优化方法执行逻辑，避免耗时操作
- 将复杂逻辑下沉到应用主进程（但注意不能唤醒主进程）
- 使用异步处理，避免阻塞主流程
- 设置方法执行超时监控，记录超时原因

### Q5：下载文件无法找到或访问
**原因**：
- filePath路径不正确或文件已被清理
- 缓存目录权限不足

**解决方法**：
- 检查filePath路径，确认文件存在：`/data/storage/el2/base/haps/entry/cache/asset_acceleration/`
- 使用ExtensionContext获取正确的文件路径
- 及时处理下载成功的文件，避免被系统清理

### Q6：ExtensionAbility生命周期异常终止
**原因**：
- 系统服务异常（错误码1016600094）
- ExtensionAbility方法执行异常（错误码1016600006）
- 参数错误（错误码401）

**解决方法**：
- 检查系统日志，确认异常原因
- 在onExtensionWillTerminate中实现异常处理逻辑
- 优化ExtensionAbility实现，避免异常和错误
- 增加异常捕获和降级处理

### Q7：如何区分华为CDN和三方CDN
**判断方法**：
- manifestUrl不为空：华为CDN托管资源，系统提供manifestUrl
- manifestUrl为空：三方CDN托管资源，应用自行生成下载任务

**处理差异**：
- 华为CDN：解析manifestUrl指向的资源清单文件，域名白名单自动配置
- 三方CDN：根据业务逻辑生成下载任务，需手动配置域名白名单

## 输出结果报告

执行extension系统托管下载后，应输出以下信息：

```json
{
  "status": "success",
  "triggerType": "INSTALL | UPDATE | IDLE",
  "manifestUrl": "华为CDN时返回URL，三方CDN时为空",
  "downloadTaskCount": "返回的下载任务数量（最多200条）",
  "storageSpaceRequired": "所需存储空间（字节）",
  "domainWhitelist": ["example.com", "cdn.example.com"],
  "downloadResults": [
    {
      "taskId": "系统生成的任务ID",
      "identifier": "资源标识",
      "state": "FINISHED | FAILED",
      "filePath": "下载成功时的文件路径",
      "fault": "下载失败时的错误类型"
    }
  ],
  "apiUsed": [
    "AssetAccelerationExtensionAbility.onDownloadContentRequest",
    "AssetAccelerationExtensionAbility.onBackgroundDownloadSucceeded",
    "AssetAccelerationExtensionAbility.onBackgroundDownloadFailed",
    "AssetAccelerationExtensionAbility.onExtensionWillTerminate"
  ]
}
```

## 参考文档

- [extension系统托管下载开发指南](references/graphics-accelerate-assetdownload-back-system.md)
- [AssetAccelerationExtensionAbility API参考](references/graphics-accelerate-extensionability.md)
- [assetDownloadManager API参考](references/graphics-accelerate-assetdownloadmanager.md)
- [发布资源包下载任务](references/graphics-accelerate-assetdownload-release.md)

## 完整示例代码

- [ArkTS完整示例](assets/AssetAccelExtAbility.ets) - 包含ExtensionAbility完整实现
- [配置文件示例](assets/module.json5) - module.json5配置示例
- [资源清单解析示例](assets/manifest_parser.ets) - manifest文件解析逻辑
