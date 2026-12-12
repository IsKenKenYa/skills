---
name: hmos-enterprise-threat-protection-kit-virus-remediation
description: 提供应用目录文件扫描、威胁文件隔离、隔离文件查询、恢复、删除及威胁进程终止等病毒检测与处置全链路能力+覆盖Enterprise Threat Protection Kit病毒处置7项核心接口+需企业威胁防护权限且terminateProcess需API 26.0.0+受应用沙箱限制仅处理当前用户文件+适用于企业安全应用实时防护、威胁分析扫描、误判文件恢复、隔离区清理与应急响应场景
---

# 病毒检测与处置技能

## 功能描述

本技能提供 Enterprise Threat Protection Kit 病毒检测与处置（virusRemediation）的完整能力，覆盖从文件扫描、威胁隔离、隔离文件管理（查询/恢复/删除）到威胁进程终止的全链路处置流程。服务于企业级安全厂商，帮助其安全产品在客户端环境中实现自动化或可控的威胁清除。

**核心子功能（7项）**：
- 启动应用目录文件扫描任务（scanBundleFiles）：获取应用安装包目录与应用 el2 级别加密数据目录下的文件列表
- 打开文件（openFile）：获取指定路径文件的文件描述符 fd，用于安全扫描
- 文件隔离（isolateThreatFile）：将检测到的威胁文件转移到安全隔离区
- 隔离查询（queryIsolatedFiles）：查询当前用户下由本应用隔离的文件信息列表
- 文件隔离恢复（restoreIsolatedFile）：将指定隔离ID的文件还原至原始路径
- 文件隔离删除（removeIsolatedFile）：永久删除指定隔离ID的文件
- 威胁进程终止（terminateProcess）：终止已识别的恶意或可疑进程

**技术特点**：
- 异步接口设计（Promise / 回调模式）
- 完整的错误码与异常处理机制
- 权限控制和用户隔离保护
- 隔离ID贯穿隔离-查询-恢复-删除全生命周期

## 使用场景

### 触发词
- "扫描应用目录" / "获取应用文件列表" / "scanBundleFiles"
- "打开文件" / "获取文件描述符" / "openFile"
- "隔离威胁文件" / "isolateThreatFile"
- "查询隔离文件" / "queryIsolatedFiles"
- "恢复隔离文件" / "restoreIsolatedFile"
- "删除隔离文件" / "removeIsolatedFile"
- "终止威胁进程" / "terminateProcess"
- "病毒处置" / "威胁清除" / "Enterprise Threat Protection"

### 能做
- 扫描应用安装包目录（BUNDLE）或 el2 加密数据目录（DATA），获取文件路径列表
- 打开沙箱外文件获取 fd，用于病毒扫描和恶意软件检测
- 将威胁文件隔离到安全区域并获得唯一隔离ID
- 分批查询已隔离文件信息，获取隔离ID用于后续管理
- 根据隔离ID精确恢复误判文件至原始路径
- 根据隔离ID永久删除隔离区文件释放磁盘空间
- 终止指定PID的恶意/可疑进程实现主动防御

### 绝不做
- 不扫描未授权应用目录，不访问应用沙箱外非授权文件
- 不隔离目录或应用bundle路径下的文件（仅支持单文件）
- 不恢复或删除其他用户、其他应用隔离的文件
- 不终止系统关键进程或其他用户的进程
- 不绕过权限检查执行任何处置操作
- 不执行实际病毒检测分析（仅提供文件列表与处置能力）

### 补充
- 所有处置接口的隔离ID需通过 queryIsolatedFiles 获取
- terminateProcess 需 API 26.0.0+，其余接口需 API 12+
- 建议配合病毒检测引擎使用，先检测确认威胁后再处置
- openFile 获取的 fd 使用后必须调用 fileIo.closeSync(fd) 关闭

## 调用规范和规则

### 输入约束
- scanBundleFiles：type 必须为 ScanTargetType.BUNDLE 或 DATA；callback 必须实现 onReceive/onComplete/onError；bundleName 可选
- openFile：filePath 必须为绝对路径，目标文件必须属于当前用户
- isolateThreatFile：filePath 必须为绝对路径，仅支持单文件不支持目录
- queryIsolatedFiles：callback 必须实现 onQuery/onComplete/onError；batchNum 可选，范围1-1000
- restoreIsolatedFile / removeIsolatedFile：id 必须为通过 queryIsolatedFiles 获取的有效字符串
- terminateProcess：pid 必须为正整数（1-2147483647）

### 执行约束
- scanBundleFiles / queryIsolatedFiles：通过回调异步返回，onReceive/onQuery 会被多次调用
- openFile / isolateThreatFile / restoreIsolatedFile：最大耗时约5-10秒
- removeIsolatedFile：最大耗时约10秒，数据库错误可重试最多3次
- terminateProcess：单个进程终止不超过5秒，不建议同时终止大量进程
- 批量操作建议串行处理并间隔100ms以上

### 内容约束
- 禁止在回调中执行耗时操作或调用其他 virusRemediation API（可能引发竞态条件）
- 禁止使用相对路径、网络路径或包含非法字符的路径
- 禁止伪造隔离ID或跳过错误检查
- 必须实现所有回调方法，避免遗漏错误处理
- openFile 使用完 fd 后必须关闭，禁止资源泄漏

### 降级约束
- 权限不足：提示用户检查权限配置或联系管理员
- 文件不存在：重新查询隔离文件列表确认ID有效性，或验证文件路径
- 数据库错误（1023806001）：重试操作（递增间隔），多次失败后联系技术支持
- 无效隔离ID（1023804003）：使用 queryIsolatedFiles 重新查询有效ID
- 跨用户访问：仅处理当前用户文件/进程，跳过并记录日志

## 调用流程和步骤

### 子功能1：启动应用目录文件扫描任务

**核心步骤**：
1. 导入模块：`import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';`
2. 实现 ScanCallback 的三个回调（onReceive 累积文件、onComplete 处理结果、onError 处理错误）
3. 调用 scanBundleFiles，指定 ScanTargetType.BUNDLE 或 DATA，可选指定 bundleName

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';

function startFileScanTask() {
  const fileList: string[] = [];
  const onReceive: (paths: string[]) => void = (files: Array<string>) => {
    files.forEach((value: string) => {
      console.info(`Succeeded in getting file: ${value}.`);
    });
    fileList.concat(files);
  };
  const onComplete: () => void = () => {
    console.info(`Scan completed, total: ${fileList.length}`);
  };
  const onError: (code: number, message: string) => void = (code: number, message: string) => {
    console.error(`Scan error, error code: ${code}, message: ${message}`);
  };
  const scanFileCallback: virusRemediation.ScanCallback = {
    onReceive: onReceive, onComplete: onComplete, onError: onError
  };
  try {
    virusRemediation.scanBundleFiles(virusRemediation.ScanTargetType.BUNDLE, scanFileCallback);
  } catch (error) {
    console.error(`Failed to scan bundle files. Error: ${error}`);
  }
}
```

### 子功能2：打开文件获取文件描述符

**核心步骤**：
1. 导入 virusRemediation、fileIo、BusinessError 模块
2. 校验路径非空且为绝对路径
3. 调用 openFile 获取 fd，使用后必须调用 fileIo.closeSync(fd) 关闭

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function openFileForSecurityScan(filePath: string): Promise<number> {
  let fd: number | null = null;
  try {
    fd = await virusRemediation.openFile(filePath);
    console.info(`Succeeded in opening file. Path: ${filePath}, FD: ${fd}`);
    return fd;
  } catch (err) {
    const error = err as BusinessError;
    if (error.code === 1023803001) {
      console.error('Access denied, file does not belong to current user.');
    } else {
      console.error(`Failed to open file. Code: ${error.code}, message: ${error.message}`);
    }
    throw error;
  } finally {
    if (fd !== null) {
      fileIo.closeSync(fd);
    }
  }
}
```

### 子功能3：文件隔离

**核心步骤**：
1. 确认文件已被安全引擎检测为威胁文件
2. 校验路径为绝对路径、非目录、非应用bundle路径
3. 调用 isolateThreatFile 获取隔离ID

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function isolateThreatFile(filePath: string): Promise<string> {
  if (!filePath || !filePath.startsWith('/')) {
    throw new Error('Invalid file path: must be absolute path');
  }
  try {
    const isolateId: string = await virusRemediation.isolateThreatFile(filePath);
    console.info(`Succeeded in isolating file. Path: ${filePath}, ID: ${isolateId}`);
    return isolateId;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    if (err.code === 1023804001) {
      console.error('Invalid file type, only single files are supported.');
    } else if (err.code === 1023804002) {
      console.error('Application bundle path detected, please uninstall the app instead.');
    } else {
      console.error(`Failed to isolate file. Code: ${err.code}, message: ${err.message}.`);
    }
    throw err;
  }
}
```

### 子功能4：隔离查询

**核心步骤**：
1. 实现 QueryCallback 的三个回调（onQuery 累积文件信息、onComplete 处理结束、onError 处理错误）
2. 调用 queryIsolatedFiles，可选指定 batchNum
3. 在 onQuery 中收集 IsolatedFileInfo（含 id 字段，用于后续恢复/删除）

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';

async function queryIsolatedFilesTask(): Promise<virusRemediation.IsolatedFileInfo[]> {
  const isolatedFiles: virusRemediation.IsolatedFileInfo[] = [];
  const onQuery: (files: virusRemediation.IsolatedFileInfo[]) => void =
    (files: virusRemediation.IsolatedFileInfo[]) => {
      files.forEach((value: virusRemediation.IsolatedFileInfo) => {
        console.info(`Succeeded in getting isolated file, file id: ${value.id}.`);
        isolatedFiles.push(value);
      });
    };
  const onComplete: () => void = () => {
    console.info(`Query completed, total files: ${isolatedFiles.length}`);
  };
  const onError: (code: number, message: string) => void =
    (code: number, message: string) => {
      console.error(`Query error, error code: ${code}, message: ${message}`);
    };
  const queryCallback: virusRemediation.QueryCallback = {
    onQuery: onQuery, onComplete: onComplete, onError: onError
  };
  try {
    virusRemediation.queryIsolatedFiles(queryCallback);
  } catch (error) {
    console.error(`Failed to query isolated files. Error: ${error}`);
  }
  return isolatedFiles;
}
```

### 子功能5：文件隔离恢复

**核心步骤**：
1. 通过 queryIsolatedFiles 获取隔离文件ID
2. 调用 restoreIsolatedFile 恢复文件，返回恢复路径
3. 处理文件不存在、路径拒绝、文件名冲突等错误

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function restoreIsolatedFile(isolatedFileId: string): Promise<string> {
  try {
    const restorePath: string = await virusRemediation.restoreIsolatedFile(isolatedFileId);
    console.info(`Succeeded in restoring file. Restore path: ${restorePath}, ID: ${isolatedFileId}`);
    return restorePath;
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    if (error.code === 1023802001) {
      console.error('Target file does not exist, please verify the file path.');
    } else if (error.code === 1023802002) {
      console.error('Path access denied, please check path permissions.');
    } else if (error.code === 1023802003) {
      console.error('File name conflict, please rename or delete the existing file.');
    } else {
      console.error(`Failed to restore file. Code: ${error.code}, message: ${error.message}.`);
    }
    throw error;
  }
}
```

### 子功能6：文件隔离删除

**核心步骤**：
1. 通过 queryIsolatedFiles 获取有效隔离ID
2. 调用 removeIsolatedFile 永久删除（不可恢复）
3. 数据库错误可重试（最多3次，递增间隔），无效ID不可重试

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function removeIsolatedFileWithRetry(isolatedFileId: string, maxRetries: number = 3): Promise<void> {
  let retryCount = 0;
  while (retryCount <= maxRetries) {
    try {
      await virusRemediation.removeIsolatedFile(isolatedFileId);
      console.info('Succeeded in removing isolated file.');
      return;
    } catch (err) {
      const error = err as BusinessError;
      if (error.code === 1023806001 && retryCount < maxRetries) {
        retryCount++;
        await new Promise(resolve => setTimeout(resolve, 1000 * retryCount));
        continue;
      } else if (error.code === 1023804003) {
        console.error('Invalid isolation ID, please use queryIsolatedFiles to get valid ID.');
      } else {
        console.error(`Failed to remove isolated file. Code: ${error.code}, message: ${error.message}.`);
      }
      throw error;
    }
  }
}
```

### 子功能7：威胁进程终止

**核心步骤**：
1. 确认 API 版本满足 26.0.0+，确认应用具备企业威胁防护权限
2. 校验 pid 为有效正整数
3. 调用 terminateProcess，处理进程未找到、权限拒绝、跨用户等错误

```typescript
import { virusRemediation } from '@kit.EnterpriseThreatProtectionKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function terminateThreatProcess(pid: number): Promise<void> {
  if (pid === undefined || pid === null || pid <= 0) {
    console.error('Invalid PID: PID must be a positive number.');
    return;
  }
  try {
    await virusRemediation.terminateProcess(pid);
    console.info(`Succeeded in terminating process with PID: ${pid}`);
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    if (err.code === 1023807001) {
      console.error(`Process not found. PID: ${pid}`);
    } else if (err.code === 1023807002) {
      console.error(`Access and disposal are denied for process with PID: ${pid}`);
    } else if (err.code === 1023807003) {
      console.error(`Access to other users' processes is not allowed. PID: ${pid}`);
    } else {
      console.error(`Failed to terminate process. Code: ${err.code}, message: ${err.message}. PID: ${pid}`);
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 触发接口 | 解决方法 |
|-------|------|---------|---------|
| 201 | 权限被拒绝 | scanBundleFiles | 检查应用是否具有系统授权的安全防护权限 |
| 401 | 参数错误 | scanBundleFiles | 检查 type/callback/bundleName 参数 |
| 801 | 设备不支持 | scanBundleFiles | 提示用户升级或更换设备 |
| 1023803001 | 访问被拒绝 | openFile | 确认文件归属当前用户 |
| 1023803002 | 文件不存在 | openFile | 验证文件路径正确性 |
| 1023803003 | 路径格式错误 | openFile | 使用以'/'开头的绝对路径 |
| 1023803004 | 文件被占用 | openFile | 稍后重试或选择其他文件 |
| 1023804001 | 无效文件类型 | isolateThreatFile | 检查路径指向文件而非目录 |
| 1023804002 | 应用bundle路径 | isolateThreatFile | 卸载应用或禁用运行 |
| 1023804003 | 隔离ID不存在 | queryIsolatedFiles/restore/remove | 重新查询确认ID有效 |
| 1023806001 | 数据库错误 | query/remove | 稍后重试或联系技术支持 |
| 1023802001 | 目标文件不存在 | restoreIsolatedFile | 重新查询隔离文件列表 |
| 1023802002 | 路径访问被拒绝 | restoreIsolatedFile | 检查应用写入权限配置 |
| 1023802003 | 文件名冲突 | restoreIsolatedFile | 手动重命名或删除冲突文件 |
| 1023807001 | 进程未找到 | terminateProcess | 重新检测或从威胁列表移除 |
| 1023807002 | 访问处置被拒绝 | terminateProcess | 检查应用权限配置 |
| 1023807003 | 不允许访问其他用户进程 | terminateProcess | 仅处理当前用户的进程 |

## 编译和修复问题

### 依赖声明

```json
{
  "dependencies": {
    "@kit.EnterpriseThreatProtectionKit": "harmonyos",
    "@kit.BasicServicesKit": "harmonyos",
    "@kit.CoreFileKit": "harmonyos"
  }
}
```

### 权限配置（module.json5）

```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.ENTERPRISE_THREAT_PROTECTION",
        "reason": "用于企业威胁防护，执行病毒扫描与处置",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS API 版本：12及以上（terminateProcess 需 26.0.0+）
- 开发工具：DevEco Studio 4.0及以上
- 设备要求：支持企业威胁防护功能的企业设备
- 应用类型：企业安全类应用，需系统签名

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.EnterpriseThreatProtectionKit'
```
解决方法：确认 API 版本为12+（terminateProcess 需26+），在 build-profile.json5 配置 SDK 版本，运行 ohpm install。

**问题2：权限未声明**
```
Error: Permission denied: ohos.permission.ENTERPRISE_THREAT_PROTECTION
```
解决方法：在 module.json5 声明权限，确认应用为系统应用或具备相应签名。

**问题3：回调接口未实现所有方法**
```
Error: Type 'ScanCallback' is missing properties: onReceive, onComplete, onError
```
解决方法：确保 ScanCallback/QueryCallback 对象实现了全部回调方法且签名正确。

**问题4：类型错误**
```
Error: Property 'terminateProcess' does not exist on type 'typeof virusRemediation'
```
解决方法：检查 SDK 版本是否支持该接口（terminateProcess 需 API 26+），更新 SDK。

## 常见问题与解决方法

### Q1：scanBundleFiles 没有触发任何回调
原因：应用未授权、目标应用无文件或系统内部错误。
解决方法：检查安全防护权限；添加超时机制避免无限等待；查看系统日志确认错误。

### Q2：onReceive/onQuery 回调被多次调用，如何判断完成
原因：文件列表分批返回。
解决方法：在 onReceive/onQuery 中累积文件列表，在 onComplete 中处理最终结果，不要假设回调只调用一次。

### Q3：如何获取隔离文件的ID
原因：恢复和删除操作均需有效隔离ID。
解决方法：调用 queryIsolatedFiles 查询隔离文件列表，从 IsolatedFileInfo.id 获取ID，确认ID未被恢复或删除失效。

### Q4：恢复文件时提示文件名冲突怎么办
原因：原始路径已存在同名文件。
解决方法：手动重命名或删除原始路径同名文件后重试；或确认是否真的需要恢复该文件。

### Q5：terminateProcess 返回权限拒绝
原因：应用未获得企业威胁防护权限或进程属于其他用户。
解决方法：声明 ohos.permission.ENTERPRISE_THREAT_PROTECTION 权限；确保应用为系统应用；仅处理当前用户的进程。

### Q6：如何避免误隔离正常文件
原因：隔离接口不区分威胁文件和正常文件。
解决方法：必须先使用检测引擎确认文件威胁性；建立隔离审核流程；提供文件恢复机制应对误操作。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "virus_remediation",
  "subFunctions": ["scanBundleFiles", "isolateThreatFile", "queryIsolatedFiles"],
  "totalFiles": 150,
  "isolatedCount": 10,
  "restoredCount": 2,
  "removedCount": 3,
  "terminatedProcesses": [1234],
  "apiUsed": [
    "virusRemediation.scanBundleFiles",
    "virusRemediation.isolateThreatFile",
    "virusRemediation.queryIsolatedFiles",
    "virusRemediation.restoreIsolatedFile",
    "virusRemediation.removeIsolatedFile",
    "virusRemediation.terminateProcess"
  ],
  "kit": "EnterpriseThreatProtectionKit",
  "apiVersion": "12+ (terminateProcess: 26+)"
}
```

## 参考文档

- [综合API参考说明](references/api-reference.md) - virusRemediation全部接口签名、数据结构与错误码
- [启动应用目录文件扫描任务开发指南](references/api-guide-scan.md) - scanBundleFiles 官方开发指南
- [威胁进程终止开发指南](references/api-guide-terminate.md) - terminateProcess 官方开发指南（含26.0.0+版本说明）
- [API接口说明（官网）](references/enterprisethreatprotection-virusremediation-interface.md)
- [Enterprise Threat Protection Kit简介](references/enterprisethreatprotection-introduction.md)

## 完整示例代码

- [扫描器完整类实现](assets/file_scanner.ets) - FileScanner 类，含状态管理与进度回调
- [威胁进程终止示例](assets/terminate_process_example.ets) - ThreatProcessTerminator 完整实现
- [打开文件示例](assets/example_open_file.ets) - 获取fd与资源管理完整流程
- [文件隔离示例](assets/isolate_example.ets) - FileIsolationService 含前置校验与降级
- [文件隔离删除示例](assets/remove_example.ets) - IsolatedFileRemover 含重试机制
- [批量恢复隔离文件示例](assets/batch_restore.ets) - 批量恢复与进度统计
- [隔离查询示例](assets/query_isolated_files.ets) - IsolatedFilesQueryManager 完整实现
