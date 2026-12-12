---
name: hmos-confidential-space-kit-run-data-app
description: 在HarmonyOS机密空间中加载运行动态库(.so)形式的数据应用(DA)，通过socket双向通信完成隐私数据的安全计算与结果回传，单次运行限5秒/DA输出限4比特/日调用限20次，适用于隐私数据加密计算、可信执行环境数据处理、敏感信息隔离运算场景
---

# 运行数据应用处理数据技能

## 功能描述

本技能提供 HarmonyOS Confidential Space Kit（机密空间服务）的数据应用运行能力。通过机密空间 API 加载以动态库（.so 文件）形式存在的数据应用（Data Application，简称 DA），在对外隔离的机密计算环境中处理隐私数据，并通过 socket 双向通信完成数据的安全交换。

**核心能力**：
- 在机密空间中启动数据应用（`confidentialSpace.runApp`）
- 向数据应用发送数据（`DataAppHandle.sendData`）
- 注册回调接收数据应用返回的计算结果（`DataAppHandle.onReceiveData`）
- 注册回调处理通信过程中的错误（`DataAppHandle.onReceiveDataError`）
- 取消已注册的回调（`offReceiveData` / `offReceiveDataError`）
- 停止数据应用并释放资源（`DataAppHandle.stop`）

**API 版本**：起始版本 26.0.0（HarmonyOS 6.0）
**系统能力**：SystemCapability.Security.ConfidentialSpace
**模型约束**：仅可在 Stage 模型下使用

## 使用场景

### 触发词
- "机密空间运行数据应用"
- "confidential space runApp"
- "加载DA动态库"
- "隐私数据安全计算"
- "机密空间处理数据"
- "ConfidentialSpaceKit"
- "数据应用DA运行"
- "可信执行环境数据处理"

### 能做
- 在机密空间中加载并运行 `.so` 格式的数据应用
- 通过 `sendData` 向数据应用发送待处理数据（最大 16MB）
- 通过 `onReceiveData` 回调接收数据应用返回的计算结果
- 通过 `onReceiveDataError` 回调捕获通信错误并获取数据应用原始错误码
- 支持多段数据的交替收发通信
- 在完成计算后通过 `stop` 安全释放数据应用资源

### 绝不做
- 不提供数据应用（DA）侧的开发指导（DA 以 C/C++ 动态库形式独立开发）
- 不处理机密空间签名文件和配置文件的生成（签名/配置需通过配套工具完成）
- 不支持在 FA 模型下使用（仅 Stage 模型）
- 不支持从非应用沙箱目录加载数据应用文件
- 不直接处理超出 5 秒运行时长的长任务（超时实例会被强制结束）
- 不替代通用加密能力（机密空间由系统保障隔离性，非应用层加密）

### 补充
- 数据应用文件必须打包进 HAP 包，放置在应用沙箱 `libs` 目录下
- 数据应用文件同目录需放置签名文件（文件名 = DA 完整名 + `.sig`）
- 每个应用同时最多开启 1 个数据应用会话，不可并发运行多个 DA 实例
- DA 单次运行最多向外部发送总计 4 比特数据（长度为 1 的数组，元素范围 [0, 15]）
- `runApp` 为异步接口，使用 Promise 回调；`sendData` 为异步接口，使用 Promise 回调

## 调用规范和规则

### 输入约束
- **runApp 调用频率**：同一应用一天内最多调用 20 次 `runApp`
- **appPath 长度**：最大 256 字符，不能为空，必须为应用沙箱内绝对路径（以 `/data/storage/el1/bundle/` 开头）
- **argv 数量**：最大 64 个元素
- **argv 字符串总长度**：参数字符串长度之和不超过 32768
- **sendData 数据大小**：单次最大 16777216 字节（16MB）
- **DA 运行时长**：单次不得超过 5 秒，超时实例将被强制结束
- **DA 输出数据量**：单次运行最多发送总计 4 比特（长度为 1 的数组，元素范围 [0, 15]）
- **会话并发**：每个应用同时最多 1 个 DA 会话

### 执行约束
- **最大运行耗时**：5 秒（从 `runApp` 被调用起计时）
- **日调用上限**：20 次 `runApp`/天/应用
- **通信模式**：异步 Promise（`runApp`、`sendData`）+ callback 回调（`onReceiveData`、`onReceiveDataError`）
- **资源释放**：无论 DA 正常退出还是被强制结束，都必须手动调用 `stop` 释放资源
- **回调管理**：注册的回调需在适当时机通过 `offReceiveData` / `offReceiveDataError` 取消，避免内存泄漏

### 内容约束
- 禁止硬编码数据应用路径以外的沙箱路径
- 禁止复用已调用 `stop` 后的 `DataAppHandle` 句柄
- 禁止在 `onReceiveData` 回调中执行阻塞操作（会影响后续消息接收）
- 禁止同时运行两个数据应用会话（会触发 1028700020）
- 数据应用文件不得在签名完成后被修改（哈希值变化会触发 1028700018）

### 降级约束
- **调用次数耗尽（1028700006）**：提示用户减少每日调用次数，或缓存计算结果避免重复调用
- **操作超时（1028700007）**：提示用户重试或重启设备后重试
- **DA 已停止运行（1028700008）**：缩短交互时间窗口，在 DA 启动后尽快完成通信
- **消息过长（1028700011）**：将大数据拆分为多次发送/接收，单次控制在 16MB 以内
- **通信失败（1028700009/1028700010）**：降低 `sendData` 调用频率，避免高频发送
- **签名/配置错误（1028700017-1028700030）**：提示用户检查签名文件和配置文件，重新生成

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认数据应用 `.so` 文件已打包进 HAP，路径为 `/data/storage/el1/bundle/libs/arm64/` 目录下
2. 确认签名文件（`.so.sig`）已放置在数据应用文件同目录
3. 确认当日 `runApp` 调用次数未超过 20 次
4. 确认当前没有正在运行的 DA 会话（每个应用同时仅允许 1 个会话）
5. 确认工程基于 Stage 模型开发

**导入模块**：
```typescript
import { confidentialSpace } from '@kit.ConfidentialSpaceKit';
import { buffer } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

**参数准备**：
```typescript
const TAG = 'ConfidentialSpace';
const DOMAIN = 0x0000;

// 数据应用路径（应用沙箱内绝对路径）
const DA_PATH = '/data/storage/el1/bundle/libs/arm64/libdemo_da.so';
// 命令行参数（最多64个元素，总长度不超过32768）
const ARGV: string[] = [];
// 待发送的消息
const MESSAGE = 'ECHO:hello';
```

### 步骤2：启动数据应用

调用 `confidentialSpace.runApp` 异步启动 DA，获取 `DataAppHandle` 句柄。

**判定条件**：
- `appPath` 非空且长度 ≤ 256
- `argv` 元素数 ≤ 64，字符串总长度 ≤ 32768
- 返回的 `handle` 不为 `undefined`

**示例代码**：
```typescript
let handle: confidentialSpace.DataAppHandle;
try {
  handle = await confidentialSpace.runApp(DA_PATH, ARGV);
  hilog.info(DOMAIN, TAG, 'runApp succeeded');
} catch (e) {
  let err = e as BusinessError;
  hilog.error(DOMAIN, TAG, `Failed to run app. code=${err.code}, message=${err.message}`);
  // 根据 err.code 进行降级处理
  return;
}
```

### 步骤3：注册回调

在 `sendData` 之前注册 `onReceiveData` 和 `onReceiveDataError` 回调，确保不遗漏 DA 返回的数据。

**判定条件**：
- `onReceiveData` 回调必须注册（否则无法接收 DA 返回结果）
- `onReceiveDataError` 回调建议注册（用于捕获通信错误和 DA 内部错误）

**示例代码**：
```typescript
// 注册消息接收回调
handle.onReceiveData((data: Uint8Array) => {
  hilog.info(DOMAIN, TAG, `Received data, length=${data.length}`);
  // 处理接收到的数据...
  // 处理完成后停止 DA 并清理回调
  handle.stop();
  handle.offReceiveData();
  handle.offReceiveDataError();
});

// 注册错误回调
handle.onReceiveDataError((e: BusinessError<confidentialSpace.DataAppErrorInfo>) => {
  hilog.error(DOMAIN, TAG, `Failed to receive data. code=${e.code}, message=${e.message}`);
  // 1028700014 表示数据应用自身产生的错误，可获取原始错误码
  if (e.code === 1028700014) {
    hilog.error(DOMAIN, TAG, `DA raw error code=${e.data?.dataAppErrorCode}`);
  }
  handle.stop();
  handle.offReceiveData();
  handle.offReceiveDataError();
});
```

### 步骤4：发送数据

调用 `handle.sendData` 向 DA 发送待处理数据。

**判定条件**：
- `data` 为 `Uint8Array` 类型
- `data.length` ≤ 16777216（16MB）
- `handle` 未被 `stop` 回收

**示例代码**：
```typescript
// 将字符串转换为 Uint8Array
let payload = new Uint8Array(buffer.from(MESSAGE, 'utf-8').buffer);

try {
  await handle.sendData(payload);
  hilog.info(DOMAIN, TAG, `sendData succeeded, sent ${payload.length} bytes`);
} catch (e) {
  let err = e as BusinessError;
  hilog.error(DOMAIN, TAG, `Failed to send data. code=${err.code}, message=${err.message}`);
  handle.stop();
  handle.offReceiveData();
  handle.offReceiveDataError();
}
```

### 步骤5：停止数据应用并释放资源

无论 DA 正常退出还是异常退出，都必须调用 `stop` 释放资源。

**终止条件**：
- 收到 DA 返回数据后（`onReceiveData` 触发）
- 发生通信错误后（`onReceiveDataError` 触发）
- DA 运行超时（5 秒）被系统强制结束后
- 应用主动终止 DA 运行

**示例代码**：
```typescript
// 停止 DA 并清理所有回调
handle.stop();
handle.offReceiveData();      // 取消所有接收回调
handle.offReceiveDataError(); // 取消所有错误回调
```

## 错误码说明

| 错误码 | 说明 | 触发接口 | 解决方法 |
|-------|------|---------|---------|
| 1028700001 | 参数不合法 | runApp / sendData | 确认路径以 `/data/storage/el1/bundle/` 开头；避免复用已 stop 的句柄 |
| 1028700002 | 签名文件不存在 | runApp | 确认 `.sig` 文件已打包进 HAP，放置在 DA 文件同目录 |
| 1028700003 | 启动机密空间失败 | runApp | 重试或重启设备 |
| 1028700004 | 数据应用启动失败 | runApp | 重试或重启设备 |
| 1028700005 | 访问被拒绝 | runApp | 申请 Kit 调用权限 |
| 1028700006 | 已达到调用次数上限 | runApp | 减少每日 runApp 调用次数（上限 20 次/天） |
| 1028700007 | 操作超时 | runApp | 重试或重启设备 |
| 1028700008 | 数据应用已停止运行 | sendData | 缩短交互时间窗口，避免复用已停止的句柄 |
| 1028700009 | 应用与数据管理服务间通信失败 | runApp / sendData | 重试；sendData 时降低发送频率 |
| 1028700010 | 数据管理服务与数据应用间通信失败 | sendData / onReceiveDataError | 调试数据应用，避免 socket 异常 |
| 1028700011 | 消息过长 | sendData / onReceiveDataError | 单次通信控制在 16MB 以内，大数据拆分发送 |
| 1028700012 | 配置文件包含非法配置项 | runApp | 检查数据应用配置文件 |
| 1028700013 | 接收的数据签名失败 | onReceiveDataError | 在联网条件下重试 |
| 1028700014 | 数据应用错误 | onReceiveDataError | 通过 `e.data?.dataAppErrorCode` 获取 DA 原始错误码 |
| 1028700015 | 应用侧内部错误 | runApp | 重试 → 重启应用 → 重启设备 |
| 1028700016 | 机密空间管理服务内部错误 | runApp | 重试或重启设备 |
| 1028700017 | 签名文件的证书无效 | runApp | 检查证书链，确保根证书为机密空间根证书 |
| 1028700018 | 签名文件哈希值不匹配 | runApp | 确保签名后 DA 文件哈希值无变化 |
| 1028700019 | 签名文件格式不合法 | runApp | 重新生成签名文件 |
| 1028700020 | 数据应用会话数超过上限 | runApp | 不要同时运行两个 DA 会话 |
| 1028700021 | 数据应用数量超过上限 | runApp | 重试或重启设备 |
| 1028700022 | 数据应用入口缺失或无效 | runApp | 确保 DA 包含 `g_da_entry` 结构体且 handler 不为空 |
| 1028700023 | 动态库加载失败 | runApp | 避免依赖机密空间内部不可用的库 |
| 1028700024 | 机密空间内存超过上限 | runApp | 重试或重启设备 |
| 1028700025 | 当前设备没有调试授权 | runApp | 将设备 udid 添加进授权列表 |
| 1028700026 | 配置文件不在有效期内 | runApp | 修改配置文件有效期配置 |
| 1028700027 | 无法解析配置文件 | runApp | 检查配置文件格式，重新获取签名配置文件 |
| 1028700028 | 配置文件验签失败 | runApp | 重新获取合法签名的配置文件 |
| 1028700029 | 配置文件的证书链无效 | runApp | 检查证书链，确保根证书为机密空间根证书 |
| 1028700030 | 签名文件验签失败 | runApp | 重新生成签名文件 |

## 编译和修复问题

### 依赖声明

**oh-package.json5**：
```json5
{
  "name": "confidentialspace-demo",
  "version": "1.0.0",
  "compatibleSdkVersion": "6.0.0(26)",
  "apiVersion": 26
}
```

无需额外 ohpm 依赖，机密空间能力通过系统 Kit 提供：
- `@kit.ConfidentialSpaceKit` — 机密空间核心模块
- `@kit.ArkTS` — buffer 文本转二进制能力
- `@kit.PerformanceAnalysisKit` — hilog 日志
- `@kit.BasicServicesKit` — BusinessError 类型

### 环境要求
- HarmonyOS SDK：6.0.0 (API 26) 及以上
- 设备类型：default / tablet
- 开发模型：Stage 模型（FA 模型不支持）
- 设备需支持 SystemCapability.Security.ConfidentialSpace 系统能力

### 常见编译问题

**问题1：找不到 @kit.ConfidentialSpaceKit**
```
Error: Cannot find module '@kit.ConfidentialSpaceKit'
```
**解决方法**：确认 `compatibleSdkVersion` 设置为 `6.0.0(26)` 及以上，并确认设备/模拟器支持 ConfidentialSpace 系统能力。

**问题2：BusinessError 类型未定义**
```
Error: Cannot find name 'BusinessError'
```
**解决方法**：添加 `import { BusinessError } from '@kit.BasicServicesKit';`

**问题3：buffer 模块导入错误**
```
Error: Cannot find module '@kit.ArkTS'
```
**解决方法**：使用 `import { buffer } from '@kit.ArkTS';` 导入，而非 `@ohos.buffer`（旧版导入方式已废弃）。

**问题4：DataAppHandle 类型引用错误**
```
Error: Property 'DataAppHandle' does not exist on type 'typeof confidentialSpace'
```
**解决方法**：使用命名空间引用 `confidentialSpace.DataAppHandle`，而非单独导入类型。

## 常见问题与解决方法

### Q1：runApp 返回 1028700001（参数不合法）
**原因**：数据应用文件未包含在 HAP 包中，或传入路径不以 `/data/storage/el1/bundle/` 开头。
**解决方法**：
- 确认 `.so` 文件已打包进 HAP 的 `libs/arm64/` 目录
- 确认 `runApp` 传入路径为 `/data/storage/el1/bundle/libs/arm64/libxxx.so` 格式
- 确认路径长度不超过 256 字符

### Q2：runApp 返回 1028700002（签名文件不存在）
**原因**：数据应用签名文件未包含在 HAP 包中。
**解决方法**：
- 使用配套签名工具生成 `.sig` 文件
- 将签名文件放置在数据应用文件相同目录
- 签名文件命名规则：DA 完整文件名 + `.sig`（如 `libdemo_da.so.sig`）

### Q3：runApp 返回 1028700006（已达到调用次数上限）
**原因**：当日 `runApp` 调用次数已达到 20 次上限。
**解决方法**：
- 缓存计算结果，避免重复调用
- 将多次计算合并为一次 DA 调用
- 等待次日配额刷新

### Q4：sendData 返回 1028700011（消息过长）
**原因**：单次发送数据超过 16MB（16777216 字节）。
**解决方法**：
- 将大数据拆分为多个小于 16MB 的片段分次发送
- 在 `onReceiveData` 回调中接收分片结果后再发送下一片
- 使用 `offReceiveData` + `onReceiveData` 切换回调实现多段通信

### Q5：onReceiveDataError 回调收到 1028700014（数据应用错误）
**原因**：数据应用内部产生了业务层面错误。
**解决方法**：
- 通过 `e.data?.dataAppErrorCode` 获取 DA 原始错误码（取值范围 [1, 32]）
- 根据 DA 原始错误码排查数据应用内部逻辑
- 调用 `handle.stop()` 释放资源后重新启动 DA

### Q6：DA 运行超时被强制结束
**原因**：DA 单次运行时长超过 5 秒。
**解决方法**：
- 优化 DA 内部计算逻辑，确保 5 秒内完成
- 在 DA 启动后尽快调用 `sendData` 完成通信
- 缩短交互时间窗口，减少不必要的等待

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failure",
  "daPath": "/data/storage/el1/bundle/libs/arm64/libdemo_da.so",
  "runAppResult": "handle acquired | error code",
  "sendDataBytes": 0,
  "receivedDataBytes": 0,
  "receivedData": "base64 encoded result",
  "errorCode": 0,
  "daRawErrorCode": 0,
  "elapsedMs": 0,
  "apiUsed": [
    "confidentialSpace.runApp",
    "DataAppHandle.onReceiveData",
    "DataAppHandle.onReceiveDataError",
    "DataAppHandle.sendData",
    "DataAppHandle.offReceiveData",
    "DataAppHandle.offReceiveDataError",
    "DataAppHandle.stop"
  ]
}
```

## 参考文档

- [API开发指南 - 运行数据应用处理数据](references/api-guide.md)
- [API参考 - @hms.security.confidentialSpace (机密空间服务)](references/api-reference.md)
- [ArkTS API错误码](references/error-codes.md)

## 完整示例代码

- [完整生命周期示例（ArkTS）](assets/run_data_app_full_example.ets) — 启动 DA、注册回调、发送数据、接收结果、释放资源的完整流程
- [多段数据交互示例（ArkTS）](assets/da_multi_segment_echo.ets) — 演示多轮 send/receive 交替通信
- [模块配置示例](assets/module.json5) — Stage 模型 module.json5 配置参考
- [工程配置示例](assets/oh-package.json5) — oh-package.json5 依赖与 SDK 版本配置参考
