---
name: hmos-file-manager-service-kit-file-management
description: 获取文件类型图标、解析.hlink快捷方式URI、删除公共目录文件到回收站，覆盖同步异步图标获取、快捷方式原文件URI解析、文件回收站移除，需声明GET_FILE_ICON权限及文件读写权限，适用于文件管理器、文件列表展示、快捷方式访问、文件清理场景
---

# File Manager Service Kit 文件管理服务技能

## 功能描述

本技能封装 HarmonyOS File Manager Service Kit 的三项核心文件管理能力，通过 `fileManagerService` 模块统一提供服务。

**子功能一：获取文件图标**
- 根据文件后缀名获取 UTD-ID，再根据 UTD-ID 获取系统标准文件图标
- 支持同步（`getFileIconSync`）和异步（`getFileIcon`）两种调用方式
- 返回 Base64 编码字符串或 Resource 对象，可直接用于 Image 组件显示
- API 版本：5.0.5(17) 及以上；权限：`ohos.permission.GET_FILE_ICON`

**子功能二：解析文件快捷方式**
- 解析 `.hlink` 格式快捷方式文件，获取对应原文件的真实 URI
- 异步调用，使用 Promise 回调
- API 版本：6.1.0(23) 及以上；需对快捷方式文件具有读取权限

**子功能三：删除文件到回收站**
- 将公共目录文件移入系统回收站而非永久删除，返回回收站中的新 URI
- 异步调用，使用 Promise 回调
- API 版本：5.0.5(17) 及以上；需对目标文件具有读写权限

**通用技术信息**：
- 导入模块：`import { fileManagerService } from '@kit.FileManagerServiceKit';`
- 系统能力：`SystemCapability.FileManagement.FileManagerService.Core`
- 支持语言：ArkTS

## 使用场景

### 触发词
- "获取文件图标" / "文件类型图标" / "显示文件图标"
- "解析快捷方式" / "获取原文件URI" / "访问.hlink文件"
- "删除文件到回收站" / "移除文件到回收站" / "trash file"

### 能做
- 根据文件后缀名（如 `.txt`、`.jpg`、`.pdf`）或 UTD-ID 获取系统标准图标
- 同步或异步获取图标，返回 Base64 编码或 Resource 对象
- 解析 `.hlink` 快捷方式文件，获取原文件的 URI
- 删除公共目录（Download、Documents 等）文件到回收站，返回回收站 URI
- 支持通过 FilePicker 获取临时权限后删除文件

### 绝不做
- 不处理自定义文件图标，不修改系统图标资源
- 不获取文件内容或元数据，不支持文件类型识别（仅获取图标）
- 不解析非 `.hlink` 格式文件，不创建或修改快捷方式
- 不永久删除文件，不删除私有目录文件，不删除目录，不支持批量删除（需逐个调用）

### 补充
- 获取图标前需通过 `uniformTypeDescriptor.getUniformDataTypeByFilenameExtension` 获取 UTD-ID
- 快捷方式文件后缀必须为 `.hlink`，返回的原文件 URI 可能需要额外权限才能访问
- 删除到回收站仅支持单个文件，返回的回收站 URI 可用于后续恢复操作
- 支持的文件类型和 UTD-ID 映射详见 [图标格式说明](references/filemanagerservice-iconformat.md)

## 调用规范和规则

### 输入约束
| 子功能 | 输入参数 | 格式要求 |
|-------|---------|---------|
| 获取文件图标 | 文件后缀名（如 `.txt`）或 UTD-ID（如 `general.plain-text`） | 后缀名必须以点号开头；UTD-ID 必须符合统一类型描述规范 |
| 解析快捷方式 | 快捷方式文件 URI | 必须以 `.hlink` 结尾，符合 `file://docs/storage/...` 规范 |
| 删除到回收站 | 文件 URI | 必须为文档类 URI，符合 `file://docs/storage/Users/currentUser/...` 格式 |

### 执行约束
- 获取图标同步调用最大耗时约 100ms，异步约 1000ms，无调用频次限制
- 解析快捷方式为异步操作，建议设置 5 秒超时
- 删除到回收站为异步操作，通常 1-3 秒内完成，建议避免同时删除大量文件

### 内容约束
- 禁止生成自定义图标或修改系统图标资源
- 禁止伪造或推测 URI 格式，禁止对非 `.hlink` 文件调用 parseShortcut
- 禁止删除系统保护文件、应用私有文件、正在使用的文件或目录

### 降级约束
- 权限不足：提示用户通过 FilePicker 获取临时权限或申请相应权限
- 文件类型不支持/文件不存在：返回默认图标或提示用户确认文件路径
- 存储空间不足：提示用户清理回收站或设备存储空间
- 系统内部错误：捕获异常并提示用户稍后重试或重启设备

## 调用流程和步骤

### 功能一：获取文件图标

#### 步骤1：准备阶段

**前置校验**：
1. 检查是否已声明权限 `ohos.permission.GET_FILE_ICON`
2. 验证文件后缀名格式（必须以点号开头）
3. 确认系统版本 5.0.5(17) 及以上

**权限配置**（module.json5）：
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_FILE_ICON",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

#### 步骤2：调用API（同步方式）

```typescript
import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { uniformTypeDescriptor } from '@kit.ArkData';

function getFileIconSync(filenameExtension: string): string | Resource {
  try {
    if (!filenameExtension || !filenameExtension.startsWith('.')) {
      throw new Error('文件后缀名格式错误，必须以点号开头（如.txt）');
    }
    // 1. 根据文件后缀名获取UTD-ID
    const typeId: string = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(filenameExtension);
    // 2. 根据UTD-ID获取文件图标
    const fileIcon: string | Resource = fileManagerService.getFileIconSync(typeId);
    return fileIcon;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`获取文件图标失败，错误码: ${err.code}, 错误信息: ${err.message}`);
    throw error;
  }
}
```

#### 步骤3：调用API（异步方式）

```typescript
async function getFileIconAsync(filenameExtension: string): Promise<string | Resource> {
  try {
    const typeId: string = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(filenameExtension);
    const fileIcon: string | Resource = await fileManagerService.getFileIcon(typeId);
    return fileIcon;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`获取文件图标失败，错误码: ${err.code}, 错误信息: ${err.message}`);
    // 降级：返回默认图标
    return $r('app.media.default_file_icon');
  }
}
```

#### 步骤4：ArkUI组件使用示例

```typescript
@Entry
@Component
struct FileIconExample {
  @State fileIcon: string | Resource = '';

  build() {
    RelativeContainer() {
      Column() {
        Image(this.fileIcon)
          .height(88)
          .border({ width: 1, radius: 6 })

        Button('获取txt文件图标')
          .onClick(() => {
            try {
              this.fileIcon = getFileIconSync('.txt');
            } catch (error) {
              console.error('获取图标失败');
            }
          })
      }
    }
    .height('100%')
    .width('100%')
  }
}
```

### 功能二：解析文件快捷方式

#### 步骤1：准备阶段

**前置校验**：
1. 检查 HarmonyOS 版本是否 >= 6.1.0(23)
2. 确认快捷方式文件后缀为 `.hlink`
3. 确认对快捷方式文件有读取权限
4. 准备有效的快捷方式文件 URI

```typescript
import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 准备快捷方式文件的URI（后缀必须是.hlink）
let linkUri: string = "file://docs/storage/Users/currentUser/Documents/1.jpg.hlink";
```

#### 步骤2：调用API

```typescript
async function parseShortcutAndGetTargetUri(linkUri: string): Promise<string> {
  try {
    // 校验参数
    if (!linkUri || linkUri.trim() === '') {
      throw new Error('快捷方式文件URI不能为空');
    }
    // 校验文件后缀
    if (!linkUri.endsWith('.hlink')) {
      throw new Error('快捷方式文件后缀必须为.hlink');
    }
    // 调用API解析快捷方式
    let targetUri: string = await fileManagerService.parseShortcut(linkUri);
    console.info('解析成功，原文件URI: ' + targetUri);
    return targetUri;
  } catch (err) {
    let error: BusinessError = err as BusinessError;
    console.error('解析快捷方式失败, 错误码:' + error.code + ', 错误信息:' + error.message);
    throw error;
  }
}
```

#### 步骤3：错误处理

```typescript
function handleShortcutError(error: BusinessError): void {
  switch (error.code) {
    case 401:
      console.error('参数错误：请检查参数类型和格式');
      break;
    case 1014000001:
      console.error('操作不允许：URI或path访问未授权，建议通过FilePicker获取权限');
      break;
    case 1014000002:
      console.error('文件不存在：请确认快捷方式文件路径是否存在');
      break;
    case 1014000004:
      console.error('系统内部错误：建议重启设备或提交问题反馈');
      break;
    default:
      console.error('未知错误：' + error.message);
  }
}
```

### 功能三：删除文件到回收站

#### 步骤1：准备阶段

**前置校验**：
1. 检查 API 版本是否满足要求（>= 5.0.5(17)）
2. 验证文件 URI 格式是否正确
3. 确认对目标文件具有读写权限（推荐通过 FilePicker 获取临时权限）

```typescript
import { picker } from '@kit.CoreFileKit';

// 方式1：通过FilePicker获取临时权限（推荐）
async function selectFileUri(): Promise<string | null> {
  const documentPicker = new picker.DocumentViewPicker();
  const uriResult = await documentPicker.select();
  if (uriResult && uriResult.length > 0) {
    return uriResult[0];
  }
  return null;
}

// URI格式验证
function isValidFileUri(uri: string): boolean {
  const uriPattern = /^file:\/\/docs\/storage\/Users\/currentUser\/.+/;
  return uriPattern.test(uri);
}
```

#### 步骤2：调用API

```typescript
import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';

async function deleteFileToTrash(fileUri: string): Promise<string> {
  try {
    if (!fileUri || typeof fileUri !== 'string') {
      throw new Error('Invalid fileUri parameter');
    }
    const trashUri: string = await fileManagerService.deleteToTrash(fileUri);
    console.info(`文件已移至回收站，Trash URI: ${trashUri}`);
    return trashUri;
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`删除到回收站失败，错误码: ${error.code}, 信息: ${error.message}`);
    throw error;
  }
}
```

#### 步骤3：智能降级处理

```typescript
async function smartDeleteFile(fileUri?: string): Promise<string> {
  if (fileUri) {
    try {
      const trashUri = await fileManagerService.deleteToTrash(fileUri);
      return trashUri;
    } catch (err) {
      const error: BusinessError = err as BusinessError;
      // 权限不足，降级到FilePicker
      if (error.code === 1014000001) {
        console.warn('权限不足，降级到FilePicker选择文件');
        return await deleteViaFilePicker();
      }
      throw error;
    }
  }
  return await deleteViaFilePicker();
}

async function deleteViaFilePicker(): Promise<string> {
  const documentPicker = new picker.DocumentViewPicker();
  const selectResult = await documentPicker.select();
  if (!selectResult || selectResult.length === 0) {
    throw new Error('未选择文件');
  }
  return await fileManagerService.deleteToTrash(selectResult[0]);
}
```

## 错误码说明

| 错误码 | 错误信息 | 适用子功能 | 说明 | 解决方法 |
|-------|---------|-----------|------|---------|
| 201 | Permission denied | 获取图标 | 权限被拒绝 | 在 module.json5 中声明 `ohos.permission.GET_FILE_ICON` |
| 401 | Parameter error | 全部 | 参数错误 | 检查参数类型和格式，确保 URI 格式正确 |
| 1014000001 | Operation not permitted | 解析快捷方式/删除到回收站 | 操作不允许，URI 或 path 访问未授权 | 通过 FilePicker 选择文件获取临时权限，或申请目录权限 |
| 1014000002 | No such file or directory | 解析快捷方式/删除到回收站 | 文件或目录不存在 | 确认文件路径是否存在，刷新文件列表 |
| 1014000003 | No space left on device | 删除到回收站 | 存储空间不足 | 清理设备存储空间或清空回收站 |
| 1014000004 | System inner fail | 全部 | 系统内部错误 | 重启设备或通过在线提单提交问题 |

详见 [错误码说明](references/errorcode.md)。

## 编译和修复问题

### 依赖声明

**导入模块**：
```typescript
import { fileManagerService } from '@kit.FileManagerServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { uniformTypeDescriptor } from '@kit.ArkData';  // 获取图标时需要
import { picker } from '@kit.CoreFileKit';  // FilePicker获取文件URI时需要
```

**module.json5 权限配置**：
```json5
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.GET_FILE_ICON",
        "reason": "$string:permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**字符串资源配置**（string.json）：
```json
{
  "string": [
    { "name": "permission_reason", "value": "用于显示文件类型对应的图标" }
  ]
}
```

### 环境要求
- 获取图标/删除到回收站：HarmonyOS 5.0.5(17) 及以上（API 17+）
- 解析快捷方式：HarmonyOS 6.1.0(23) 及以上（API 23+）
- 系统能力：`SystemCapability.FileManagement.FileManagerService.Core`
- 支持设备：手机、平板、2in1 设备

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.FileManagerServiceKit'
```
**解决方法**：确认 HarmonyOS SDK 版本满足要求（5.0.5(17)+），检查 SDK 配置。

**问题2：parseShortcut API 不存在**
```
Error: Property 'parseShortcut' does not exist on type 'fileManagerService'
```
**解决方法**：确认 HarmonyOS 版本 >= 6.1.0(23)，此 API 从该版本开始支持。

**问题3：权限错误**
```
Error: Permission denied
```
**解决方法**：检查 module.json5 中是否声明了 `ohos.permission.GET_FILE_ICON` 权限；删除到回收站时使用 FilePicker 获取临时权限。

**问题4：UTD-ID 获取失败**
```
Error: Failed to get uniform data type by filename extension
```
**解决方法**：检查文件后缀名格式（必须以点号开头），确认该文件类型在支持列表中。

## 常见问题与解决方法

### Q1：获取文件图标时提示权限不足（错误码201）？
**原因**：未在 module.json5 中声明 `ohos.permission.GET_FILE_ICON` 权限。
**解决方法**：在 module.json5 的 requestPermissions 中添加权限声明，配置权限使用原因和场景，重新编译运行。

### Q2：同步方法和异步方法如何选择？
**解决方法**：
- 同步方法（`getFileIconSync`）：适用于快速获取图标、UI 线程非阻塞场景
- 异步方法（`getFileIcon`）：适用于批量获取图标、需要等待结果的场景
- 推荐使用异步方法避免阻塞主线程

### Q3：如何批量获取多个文件的图标？
```typescript
async function batchGetFileIcons(extensions: string[]): Promise<Map<string, string | Resource>> {
  const iconMap = new Map<string, string | Resource>();
  for (const extension of extensions) {
    try {
      const typeId = uniformTypeDescriptor.getUniformDataTypeByFilenameExtension(extension);
      const icon = await fileManagerService.getFileIcon(typeId);
      iconMap.set(extension, icon);
    } catch (error) {
      iconMap.set(extension, $r('app.media.default_file_icon'));
    }
  }
  return iconMap;
}
```

### Q4：解析快捷方式时提示"操作不允许"（错误码1014000001）？
**原因**：没有对快捷方式文件的访问权限。
**解决方法**：通过 FilePicker 选择文件获取临时权限，或在 module.json5 中声明必要权限。

### Q5：解析后的原文件 URI 无法访问？
**原因**：原文件可能需要额外权限或文件已移动/删除。
**解决方法**：检查是否有原文件的访问权限，确认原文件是否存在，必要时通过 FilePicker 重新选择。

### Q6：如何获取要删除的文件 URI？
**解决方法**：
- 方法1（推荐）：使用 FilePicker 选择文件，自动获得临时权限
- 方法2：使用标准化路径构建 URI（如 `file://docs/storage/Users/currentUser/Download/filename.txt`）

### Q7：删除文件时提示权限不足（错误码1014000001）？
**解决方法**：使用 FilePicker 让用户选择文件自动获得临时权限，或在 module.json5 中申请相应目录权限（如 `ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY`）。

### Q8：回收站空间不足（错误码1014000003）？
**解决方法**：提示用户清理设备存储空间，提供清空回收站功能（需使用其他 API），建议用户删除不需要的文件。

### Q9：如何判断文件是否成功删除到回收站？
**解决方法**：检查返回的 trashUri 是否有效，通过 try-catch 捕获异常确保错误处理完善。返回的 trashUri 可用于后续恢复操作。

## 输出结果报告

### 获取文件图标
```json
{
  "status": "success",
  "fileType": ".txt",
  "utdId": "general.plain-text",
  "iconFormat": "Base64编码或Resource对象",
  "iconSize": "< 50KB",
  "apiUsed": "fileManagerService.getFileIconSync 或 fileManagerService.getFileIcon",
  "permissions": ["ohos.permission.GET_FILE_ICON"],
  "apiVersion": "5.0.5(17)"
}
```

### 解析文件快捷方式
```json
{
  "status": "success",
  "originalUri": "file://docs/storage/Users/currentUser/Documents/1.jpg.hlink",
  "targetUri": "file://docs/storage/Users/currentUser/Documents/1.jpg",
  "apiUsed": "fileManagerService.parseShortcut",
  "apiVersion": "6.1.0(23)"
}
```

### 删除文件到回收站
```json
{
  "status": "success",
  "operation": "deleteToTrash",
  "originalUri": "file://docs/storage/Users/currentUser/Download/example.txt",
  "trashUri": "file://docs/storage/Users/currentUser/Trash/example.txt",
  "apiUsed": "fileManagerService.deleteToTrash",
  "message": "文件已成功移至回收站"
}
```

## 参考文档

- [获取文件图标开发指南](references/getfileicon-api-guide.md) - getFileIcon/getFileIconSync 开发指南
- [API参考说明](references/api-reference.md) - fileManagerService API 参考（deleteToTrash、getFileIconSync、getFileIcon）
- [图标格式说明](references/filemanagerservice-iconformat.md) - 支持的文件类型和 UTD-ID 映射表
- [解析快捷方式开发指南](references/parse-shortcut-api-guide.md) - parseShortcut 开发指南
- [错误码说明](references/errorcode.md) - ArkTS API 错误码详细说明

## 完整示例代码

- [获取文件图标同步示例](assets/getfileicon-example-sync.ets) - 使用 getFileIconSync 获取文件图标
- [权限配置示例](assets/getfileicon-module.json5) - module.json5 权限配置
- [快捷方式解析完整示例](assets/parse-shortcut-example.ets) - parseShortcut 完整 ArkUI 组件示例
- [删除到回收站基础示例](assets/delete-to-trash-basic.ets) - deleteToTrash 基础用法
- [删除到回收站智能降级示例](assets/delete-to-trash-smart.ets) - 带降级方案的智能删除示例
