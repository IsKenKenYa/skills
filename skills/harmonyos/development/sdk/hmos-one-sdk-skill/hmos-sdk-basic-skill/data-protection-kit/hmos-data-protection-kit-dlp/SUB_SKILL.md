---
name: hmos-data-protection-kit-dlp
description: 实现HarmonyOS数据防泄漏服务开发能力，支持DLP文件访问、权限管理、沙箱环境适配、配置信息共享，需要域账号环境和Stage模型，适用于企业文档安全防护、敏感数据访问控制场景
---

# 数据防泄漏服务开发指导(ArkTS)技能

## 功能描述

本技能提供HarmonyOS数据防泄漏（DLP）服务的完整开发指导，包括DLP文件访问、权限管理、沙箱环境适配、配置信息共享等核心能力。DLP是系统级的数据防泄漏解决方案，通过端云协同认证实现文件的权限管理、加密存储和授权访问。

### 核心能力
- **DLP文件识别与访问**：判断文件是否为DLP文件，访问FUSE文件内容
- **权限管理**：查询和设置DLP文件的访问权限（只读、编辑、完全控制）
- **沙箱环境适配**：判断是否在沙箱环境，根据权限类型适配UI界面
- **配置信息共享**：实现原应用与DLP沙箱分身之间的配置信息共享
- **文件访问记录**：获取和管理DLP文件访问记录
- **保留沙箱管理**：设置和取消沙箱保留状态

### 支持的文件类型
DLP支持的文件格式包括：
```
.doc, .docm, .docx, .dot, .dotm, .dotx, .odp, .odt, .pdf, .pot, .potm, .potx, .ppa,
.ppam, .pps, .ppsm, .ppsx, .ppt, .pptm, .pptx, .rtf, .txt, .wps, .xla, .xlam, .xls,
.xlsb, .xlsm, .xlsx, .xlt, .xltm, .xltx, .xlw, .xml, .xps
```

## 使用场景

### 触发词
- "打开DLP文件"
- "判断DLP文件"
- "查询DLP权限"
- "适配沙箱环境"
- "设置DLP权限"
- "数据防泄漏"
- "DLP沙箱适配"
- "保留沙箱"
- "DLP配置共享"

### 能做
- 判断文件是否为DLP文件
- 获取DLP文件的原始文件名和扩展名
- 查询当前应用的权限信息（用户权限和操作权限）
- 判断当前应用是否在DLP沙箱环境中
- 打开和访问DLP文件的FUSE文件内容
- 根据权限类型适配UI界面（按钮置灰、功能限制）
- 实现原应用与沙箱分身的配置信息共享
- 管理DLP文件访问记录
- 设置和取消沙箱保留状态
- 查询支持DLP的文件类型列表

### 绝不做
- 不处理非DLP文件的加密和权限管理
- 不在非沙箱环境中调用沙箱专用API（如setRetentionState）
- 不在沙箱环境中调用非沙箱专用API（如cleanSandboxAppConfig）
- 不处理超出支持的文件类型列表的文件
- 不绕过权限限制进行违规操作（如只读权限下进行编辑）

### 补充
- 需要设备具备域账号环境
- 仅支持Stage模型
- DLP沙箱会限制网络、剪切板、截屏、录屏、蓝牙等权限
- 沙箱应用之间相互隔离，关闭后自动卸载

## 调用规范和规则

### 输入约束
- **文件URI**：必须是有效的DLP文件URI，格式为`file://docs/storage/Users/currentUser/Desktop/xxx.dlp`
- **文件名长度**：不超过255字节（getOriginalFileName）
- **配置信息长度**：小于4MB（setSandboxAppConfig）
- **bundleName长度**：7-128字节（getRetentionSandboxList）
- **文件描述符**：必须是有效的文件fd（isDLPFile）

### 执行约束
- **认证耗时**：端云协同认证可能需要数秒，需要处理网络延迟
- **沙箱安装**：打开DLP文件会自动安装沙箱分身，耗时约1-3秒
- **API调用频次**：避免频繁调用getDLPPermissionInfo等查询接口
- **最大迭代次数**：权限设置流程不超过3次尝试

### 内容约束
- **禁止生成**：不生成绕过权限限制的代码
- **禁止使用高危函数**：不使用eval、exec等高危函数
- **禁止操作**：不尝试在沙箱中访问网络、剪切板等受限资源
- **权限检查**：必须在调用API前检查当前是否在沙箱环境

### 降级约束
- **网络失败**：端云协同认证失败时，提示用户检查网络和域账号状态
- **权限不足**：权限不足时，降级为只读访问或提示用户申请权限
- **沙箱卸载失败**：沙箱卸载失败时，提示用户手动清理或使用保留沙箱机制
- **文件不存在**：DLP文件不存在时，提示用户检查文件路径

## 调用流程和步骤

### 步骤1：预置操作和权限配置

**前置校验**：
1. 检查应用是否支持打开DLP支持的文件类型（.doc, .pdf等）
2. 验证module.json5中配置了`ohos.want.action.viewData`或`ohos.want.action.editData`的skills
3. 确认设备具备域账号环境
4. 检查应用是否已导入必要的模块

**module.json5配置示例**：
```json
{
  "module": {
    "abilities": [
      {
        "skills": [
          {
            "entities": [],
            "actions": [
              "ohos.want.action.viewData",
              "ohos.want.action.editData"
            ]
          }
        ]
      }
    ]
  }
}
```

**导入模块**：
```typescript
import { dlpPermission } from '@kit.DataProtectionKit';
import { fileIo } from '@kit.CoreFileKit';
import { Want, common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { util } from '@kit.ArkTS';
```

### 步骤2：判断文件是否为DLP文件

**示例代码**：
```typescript
async function checkIsDLPFile(uri: string): Promise<boolean> {
  let file: fileIo.File | undefined = undefined;
  try {
    // 打开文件获取fd
    file = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
    
    // 判断是否为DLP文件
    const isDLP: boolean = await dlpPermission.isDLPFile(file.fd);
    
    hilog.info(0x0000, 'DLP', `File ${uri} is DLP: ${isDLP}`);
    return isDLP;
  } catch (err) {
    const error = err as BusinessError;
    hilog.error(0x0000, 'DLP', `checkIsDLPFile failed: ${error.code} ${error.message}`);
    return false;
  } finally {
    if (file) {
      fileIo.closeSync(file);
    }
  }
}
```

### 步骤3：打开DLP文件并解析参数

**解析Want参数**：
```typescript
interface DLPUriObj {
  name: string
}

interface DLPWriteable {
  name: boolean
}

interface DLPNameObj {
  dateModified: string,
  displayName: string,
  relativePath: string,
}

interface DLPLinkNameObj {
  name: string
}

function parseDLPWantParams(want: Want) {
  // 接收打开DLP文件传过来的参数
  const dlpFuseUri: string = want.uri ? want.uri : '';  // FUSE文件的uri
  const dlpFuseWriteable: boolean = (want.parameters?.linkFileWriteable as DLPWriteable).name; // 对FUSE文件是否有写权限
  const dlpUri: string = (want.parameters?.dlpUri as DLPUriObj).name; // DLP文件的uri
  const dlpName: string = (want.parameters?.fileAsset as DLPNameObj).displayName; // DLP文件的文件名
  const dlpFuseName: string = (want.parameters?.linkFileName as DLPLinkNameObj).name; // FUSE文件的文件名
  
  hilog.info(0x0000, 'DLP', `DLP file opened: ${dlpName}`);
  
  return {
    dlpFuseUri,
    dlpFuseWriteable,
    dlpUri,
    dlpName,
    dlpFuseName
  };
}
```

### 步骤4：读取FUSE文件内容

**示例代码**：
```typescript
function readFUSEFileContent(dlpFuseUri: string): string {
  let content: string = '';
  let file: fileIo.File | undefined = undefined;
  
  try {
    // 打开FUSE文件
    file = fileIo.openSync(dlpFuseUri, fileIo.OpenMode.READ_ONLY);
    
    // 读取文件内容
    const buffer = new ArrayBuffer(4096);
    const bytesRead = fileIo.readSync(file.fd, buffer);
    const actualBuffer = buffer.slice(0, bytesRead);
    
    // 解码为字符串
    content = bufferToString(actualBuffer);
    hilog.info(0x0000, 'DLP', `Read ${bytesRead} bytes from FUSE file`);
    
  } catch (err) {
    hilog.error(0x0000, 'DLP', `readFUSEFileContent failed: ${(err as BusinessError).message}`);
  } finally {
    if (file) {
      fileIo.closeSync(file);
    }
  }
  
  return content;
}

function bufferToString(buffer: ArrayBuffer): string {
  const textDecoder = new util.TextDecoder('utf-8', { ignoreBOM: true });
  return textDecoder.decodeToString(new Uint8Array(buffer), { stream: true });
}
```

### 步骤5：写入FUSE文件内容

**示例代码**：
```typescript
function writeFUSEFileContent(dlpFuseUri: string, content: string): void {
  let file: fileIo.File | undefined = undefined;
  
  try {
    // 以读写模式打开FUSE文件
    file = fileIo.openSync(dlpFuseUri, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE);
    
    // 写入内容
    const writeLen: number = fileIo.writeSync(file.fd, content);
    hilog.info(0x0000, 'DLP', `Write ${writeLen} bytes to FUSE file`);
    
  } catch (err) {
    hilog.error(0x0000, 'DLP', `writeFUSEFileContent failed: ${(err as BusinessError).message}`);
  } finally {
    if (file) {
      fileIo.closeSync(file);
    }
  }
}
```

### 步骤6：判断是否在沙箱环境并查询权限

**示例代码**：
```typescript
async function checkSandboxAndPermission(): Promise<void> {
  try {
    // 判断是否在沙箱环境
    const inSandbox: boolean = await dlpPermission.isInSandbox();
    hilog.info(0x0000, 'DLP', `Is in sandbox: ${inSandbox}`);
    
    if (inSandbox) {
      // 查询权限信息
      const permissionInfo: dlpPermission.DLPPermissionInfo = await dlpPermission.getDLPPermissionInfo();
      
      const userAccess: dlpPermission.DLPFileAccess = permissionInfo.dlpFileAccess;
      const isEditable: number = permissionInfo.flags & dlpPermission.ActionFlagType.ACTION_EDIT;
      
      hilog.info(0x0000, 'DLP', `User access: ${userAccess}, Editable: ${isEditable}`);
      
      // 根据权限适配UI
      adaptUIByPermission(userAccess, isEditable);
    }
  } catch (err) {
    hilog.error(0x0000, 'DLP', `checkSandboxAndPermission failed: ${(err as BusinessError).message}`);
  }
}

function adaptUIByPermission(userAccess: dlpPermission.DLPFileAccess, isEditable: number): void {
  // 根据权限类型适配UI界面
  switch (userAccess) {
    case dlpPermission.DLPFileAccess.READ_ONLY:
      // 只读权限：禁用保存、编辑按钮
      hilog.info(0x0000, 'DLP', 'Disable save and edit buttons');
      break;
    case dlpPermission.DLPFileAccess.CONTENT_EDIT:
      // 编辑权限：允许编辑，禁用权限修改按钮
      hilog.info(0x0000, 'DLP', 'Enable edit, disable permission change');
      break;
    case dlpPermission.DLPFileAccess.FULL_CONTROL:
      // 完全控制：允许所有操作
      hilog.info(0x0000, 'DLP', 'Enable all operations');
      break;
    default:
      hilog.warn(0x0000, 'DLP', 'No permission');
  }
}
```

### 步骤7：设置和获取配置信息

**设置配置信息**：
```typescript
async function setSandboxConfig(configInfo: string): Promise<void> {
  try {
    await dlpPermission.setSandboxAppConfig(configInfo);
    hilog.info(0x0000, 'DLP', 'Set sandbox config successfully');
  } catch (err) {
    hilog.error(0x0000, 'DLP', `setSandboxConfig failed: ${(err as BusinessError).message}`);
  }
}
```

**获取配置信息**：
```typescript
async function getSandboxConfig(): Promise<string> {
  try {
    const configInfo: string = await dlpPermission.getSandboxAppConfig();
    hilog.info(0x0000, 'DLP', `Get sandbox config: ${configInfo}`);
    return configInfo;
  } catch (err) {
    hilog.error(0x0000, 'DLP', `getSandboxConfig failed: ${(err as BusinessError).message}`);
    return '';
  }
}
```

**清理配置信息**：
```typescript
async function cleanSandboxConfig(): Promise<void> {
  try {
    await dlpPermission.cleanSandboxAppConfig();
    hilog.info(0x0000, 'DLP', 'Clean sandbox config successfully');
  } catch (err) {
    hilog.error(0x0000, 'DLP', `cleanSandboxConfig failed: ${(err as BusinessError).message}`);
  }
}
```

### 步骤8：订阅DLP文件打开事件

**订阅事件**：
```typescript
export default class EntryAbility extends UIAbility {
  private dlpFileOpenCallback = (info: dlpPermission.AccessedDLPFileInfo) => {
    hilog.info(0x0000, 'DLP', `DLP file opened: ${info.uri}, time: ${info.lastOpenTime}`);
  };
  
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      dlpPermission.on('openDLPFile', this.dlpFileOpenCallback);
      hilog.info(0x0000, 'DLP', 'Subscribe DLP file open event');
    } catch (err) {
      hilog.error(0x0000, 'DLP', `Subscribe failed: ${(err as BusinessError).message}`);
    }
  }
  
  onDestroy(): void {
    try {
      dlpPermission.off('openDLPFile', this.dlpFileOpenCallback);
      hilog.info(0x0000, 'DLP', 'Unsubscribe DLP file open event');
    } catch (err) {
      hilog.error(0x0000, 'DLP', `Unsubscribe failed: ${(err as BusinessError).message}`);
    }
  }
}
```

### 步骤9：获取DLP文件访问记录

**示例代码**：
```typescript
async function getDLPFileRecords(): Promise<Array<dlpPermission.AccessedDLPFileInfo>> {
  try {
    const records: Array<dlpPermission.AccessedDLPFileInfo> = await dlpPermission.getDLPFileAccessRecords();
    hilog.info(0x0000, 'DLP', `Get ${records.length} DLP file access records`);
    
    for (const record of records) {
      hilog.info(0x0000, 'DLP', `Record: uri=${record.uri}, time=${record.lastOpenTime}`);
    }
    
    return records;
  } catch (err) {
    hilog.error(0x0000, 'DLP', `getDLPFileRecords failed: ${(err as BusinessError).message}`);
    return [];
  }
}
```

### 步骤10：管理保留沙箱状态

**设置保留沙箱**：
```typescript
async function setRetentionState(docUris: Array<string>): Promise<void> {
  try {
    // 检查是否在沙箱环境
    const inSandbox: boolean = await dlpPermission.isInSandbox();
    
    if (inSandbox) {
      await dlpPermission.setRetentionState(docUris);
      hilog.info(0x0000, 'DLP', `Set retention state for ${docUris.length} files`);
    } else {
      hilog.warn(0x0000, 'DLP', 'Cannot set retention state outside sandbox');
    }
  } catch (err) {
    hilog.error(0x0000, 'DLP', `setRetentionState failed: ${(err as BusinessError).message}`);
  }
}
```

**取消保留沙箱**：
```typescript
async function cancelRetentionState(docUris: Array<string>): Promise<void> {
  try {
    await dlpPermission.cancelRetentionState(docUris);
    hilog.info(0x0000, 'DLP', `Cancel retention state for ${docUris.length} files`);
  } catch (err) {
    hilog.error(0x0000, 'DLP', `cancelRetentionState failed: ${(err as BusinessError).message}`);
  }
}
```

**获取保留沙箱列表**：
```typescript
async function getRetentionSandboxList(): Promise<Array<dlpPermission.RetentionSandboxInfo>> {
  try {
    const sandboxList: Array<dlpPermission.RetentionSandboxInfo> = await dlpPermission.getRetentionSandboxList();
    hilog.info(0x0000, 'DLP', `Get ${sandboxList.length} retention sandbox info`);
    
    for (const sandbox of sandboxList) {
      hilog.info(0x0000, 'DLP', `Sandbox: appIndex=${sandbox.appIndex}, bundleName=${sandbox.bundleName}`);
    }
    
    return sandboxList;
  } catch (err) {
    hilog.error(0x0000, 'DLP', `getRetentionSandboxList failed: ${(err as BusinessError).message}`);
    return [];
  }
}
```

### 步骤11：打开DLP权限管理应用

> **⚠️ 重要提示**：不能使用 `new UIContext().getHostContext()` 获取上下文。`UIContext` 不可通过 `new` 直接构造，否则编译报错。正确做法：
> - 在 UIAbility 中：直接使用 `this.context`（已经是 `UIAbilityContext` 类型）
> - 在 ArkUI 组件中：使用 `getContext(this) as common.UIAbilityContext`
> - 在工具类中：通过构造函数参数传入 `common.UIAbilityContext`

**示例代码**：
```typescript
async function openDLPManager(context: common.UIAbilityContext, fileUri: string, fileName: string): Promise<void> {
  try {
    const want: Want = {
      'uri': fileUri,
      'parameters': {
        'displayName': fileName
      }
    };
    
    const result: dlpPermission.DLPManagerResult = await dlpPermission.startDLPManagerForResult(context, want);
    
    hilog.info(0x0000, 'DLP', `DLP manager result: code=${result.resultCode}`);
    
    if (result.want) {
      hilog.info(0x0000, 'DLP', `DLP file created: ${JSON.stringify(result.want)}`);
    }
  } catch (err) {
    hilog.error(0x0000, 'DLP', `openDLPManager failed: ${(err as BusinessError).message}`);
  }
}
```

### 步骤12：错误处理和降级方案

**完整错误处理**：
```typescript
async function handleDLPOperation(uri: string): Promise<void> {
  try {
    // 步骤1: 判断文件是否存在
    if (!await checkFileExists(uri)) {
      hilog.warn(0x0000, 'DLP', 'File not found, fallback to file picker');
      // 降级：使用文件选择器
      return;
    }
    
    // 步骤2: 判断是否为DLP文件
    const isDLP = await checkIsDLPFile(uri);
    
    if (!isDLP) {
      hilog.info(0x0000, 'DLP', 'Not a DLP file, open as normal file');
      // 降级：作为普通文件打开
      return;
    }
    
    // 步骤3: 检查沙箱环境
    const inSandbox = await dlpPermission.isInSandbox();
    
    if (!inSandbox) {
      hilog.warn(0x0000, 'DLP', 'Not in sandbox, may need authentication');
      // 降级：提示用户需要域账号认证
      return;
    }
    
    // 步骤4: 查询权限
    const permissionInfo = await dlpPermission.getDLPPermissionInfo();
    
    if (permissionInfo.dlpFileAccess === dlpPermission.DLPFileAccess.NO_PERMISSION) {
      hilog.error(0x0000, 'DLP', 'No permission to access DLP file');
      // 降级：提示用户申请权限
      return;
    }
    
    // 步骤5: 执行正常操作
    await performDLPOperation(uri, permissionInfo);
    
  } catch (err) {
    const error = err as BusinessError;
    
    // 根据错误码进行不同的降级处理
    switch (error.code) {
      case 19100001:
        hilog.error(0x0000, 'DLP', 'Invalid parameter, check file path');
        break;
      case 19100006:
        hilog.error(0x0000, 'DLP', 'API only available in sandbox');
        break;
      case 19100011:
        hilog.error(0x0000, 'DLP', 'System ability abnormal, try again later');
        break;
      case 19100014:
        hilog.error(0x0000, 'DLP', 'Account not logged in, please login domain account');
        break;
      default:
        hilog.error(0x0000, 'DLP', `Unknown error: ${error.code} ${error.message}`);
    }
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误。可能原因：必填参数未指定、参数类型错误 | 检查参数类型和必填参数是否正确 |
| 19100001 | 无效的参数值 | 检查文件路径、文件名长度、配置信息长度是否符合要求 |
| 19100002 | 凭证服务忙，任务过多或重复任务 | 等待一段时间后重试，避免重复调用 |
| 19100003 | 凭证任务超时 | 检查网络连接，增加超时等待时间 |
| 19100004 | 凭证服务错误 | 重启应用或设备，联系系统管理员 |
| 19100005 | 凭证认证服务器错误 | 检查域账号服务器状态，联系管理员 |
| 19100006 | 无权限调用此API，仅DLP沙箱应用可用 | 检查是否在沙箱环境，使用isInSandbox确认 |
| 19100007 | 无权限调用此API，仅非DLP沙箱应用可用 | 检查是否在非沙箱环境（原应用） |
| 19100009 | DLP文件操作失败 | 检查文件是否损坏，重新生成DLP文件 |
| 19100011 | 系统能力工作异常 | 重启应用或设备，检查系统服务状态 |
| 19100014 | 账号未登录 | 提示用户登录域账号 |
| 19100016 | Want参数中缺少uri字段 | 补充uri字段到Want参数 |
| 19100017 | Want参数中缺少displayName字段 | 补充displayName字段到Want参数 |
| 19100018 | 应用未授权 | 检查应用权限配置，申请必要权限 |
| 19100021 | 设置企业策略失败 | 检查企业策略格式和内容 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.DataProtectionKit": "最新版本",
    "@kit.CoreFileKit": "最新版本",
    "@kit.AbilityKit": "最新版本",
    "@kit.BasicServicesKit": "最新版本",
    "@kit.PerformanceAnalysisKit": "最新版本",
    "@kit.ArkUI": "最新版本",
    "@kit.ArkTS": "最新版本"
  }
}
```

### 环境要求
- **HarmonyOS版本**：API version 10及以上
- **开发模型**：Stage模型（不支持FA模型）
- **域账号环境**：设备必须具备域账号环境
- **设备类型**：支持手机、平板等设备

### ArkTS编译注意事项
> 以下约束在编译时必须遵守，否则会导致编译失败或告警：

1. **禁止 `new UIContext()`**：`UIContext` 不能通过 `new` 关键字直接实例化。获取上下文的正确方式：
   - UIAbility 中：`this.context`（已是 `UIAbilityContext` 类型）
   - ArkUI 组件中：`getContext(this) as common.UIAbilityContext`
   - 工具类中：通过构造函数参数传入 `common.UIAbilityContext`

2. **async方法返回值**：`async` 方法必须返回 `Promise<T>`，不能标注为 `: void`。例如 `async function foo(): void` 是错误的，应为 `async function foo(): Promise<void>`。

3. **禁止 `any` 类型**：ArkTS 中不应使用 `any` 类型，需使用具体类型（如 `string`、`boolean`、`Object` 或自定义接口类型）。

4. **类型断言**：使用 `as` 进行类型断言时，确保目标类型兼容，如 `err as BusinessError`。

5. **fileIo 异常处理**：`fileIo.openSync`、`fileIo.readSync`、`fileIo.writeSync` 等文件操作可能抛出异常，必须包裹在 `try-catch` 中，并在 `finally` 中关闭文件描述符。

6. **位运算结果**：`flags & dlpPermission.ActionFlagType.ACTION_EDIT` 的结果为 `number` 类型，判断是否非零需用 `!== 0` 而非直接作为布尔值使用。

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.DataProtectionKit'
```
**解决方法**：
- 确认HarmonyOS版本不低于API version 10
- 检查项目配置文件中的依赖声明
- 使用DevEco Studio更新SDK版本

**问题2：沙箱API调用权限错误**
```
No permission to call this API, which is available only for DLP sandbox applications
```
**解决方法**：
- 使用isInSandbox()判断当前环境
- 在沙箱环境调用setRetentionState等沙箱专用API
- 在非沙箱环境调用cleanSandboxAppConfig等非沙箱专用API

**问题3：文件打开失败**
```
File operation failed: permission denied
```
**解决方法**：
- 检查文件路径是否正确
- 确认应用是否有文件访问权限
- 使用正确的OpenMode（READ_ONLY或READ_WRITE）

**问题4：域账号认证失败**
```
Account not logged in
```
**解决方法**：
- 提示用户登录域账号
- 检查设备是否在企业环境中
- 确认域账号服务器是否可用

## 常见问题与解决方法

### Q1：应用无法打开DLP文件
**原因**：
- 应用未配置`ohos.want.action.viewData`的skills
- 不支持DLP支持的文件类型
- 设备无域账号环境

**解决方法**：
- 在module.json5中添加skills配置
- 确认应用支持的文件类型在DLP支持列表中
- 配置域账号环境或使用企业设备

### Q2：DLP沙箱分身无法访问网络
**原因**：
DLP沙箱环境限制网络访问权限

**解决方法**：
- 在沙箱环境中禁用网络相关功能
- 提示用户网络功能受限
- 在非沙箱环境中处理网络请求

### Q3：配置信息无法共享
**原因**：
- 配置信息长度超过4MB限制
- 在读取文件后设置配置信息
- 在沙箱环境中调用cleanSandboxAppConfig

**解决方法**：
- 控制配置信息长度小于4MB
- 在读取文件前设置配置信息
- 仅在非沙箱环境调用清理接口

### Q4：保留沙箱功能失效
**原因**：
- 在非沙箱环境调用setRetentionState
- DLP文件关闭后自动卸载沙箱

**解决方法**：
- 使用isInSandbox()确认当前环境
- 在沙箱环境中调用setRetentionState
- 关闭文件前设置保留状态

### Q5：权限查询返回错误
**原因**：
- 当前不在沙箱环境
- 系统服务异常
- 参数类型错误

**解决方法**：
- 使用isInSandbox()确认环境
- 重试查询操作
- 检查参数类型和格式

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "dlpFileUri": "file://docs/storage/Users/currentUser/Desktop/test.txt.dlp",
  "isDLPFile": true,
  "inSandbox": true,
  "userPermission": "READ_ONLY",
  "operationFlags": ["ACTION_VIEW", "ACTION_COPY"],
  "fuseFileUri": "file://fuse/dlp/test.txt",
  "configInfo": "user_config_data",
  "accessRecords": [
    {
      "uri": "file://docs/storage/Users/currentUser/Desktop/test.txt.dlp",
      "lastOpenTime": 1234567890
    }
  ],
  "apiUsed": [
    "isDLPFile",
    "isInSandbox",
    "getDLPPermissionInfo",
    "getSandboxAppConfig",
    "getDLPFileAccessRecords"
  ],
  "errors": []
}
```

## 参考文档

- [数据防泄漏服务开发指导](references/dlp-guidelines.md)
- [dlpPermission API参考](references/js-apis-dlppermission.md)
- [DLP服务错误码](references/errorcode-dlp.md)

## 完整示例代码

- [ArkTS完整示例](assets/dlp_example.ets)
- [UIAbility示例](assets/dlp_ability.ets)
- [配置文件示例](assets/module.json5)
