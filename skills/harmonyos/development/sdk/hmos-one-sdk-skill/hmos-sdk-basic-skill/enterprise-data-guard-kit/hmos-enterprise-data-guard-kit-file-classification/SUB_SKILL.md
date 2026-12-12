---
name: hmos-enterprise-data-guard-kit-file-classification
description: 提供企业关键信息资产(KIA)文件的识别、标签管理、策略下发、事件监听、文件操作、扫描和水印等全生命周期管控能力+涵盖Enterprise Data Guard Kit fileGuard模块全部接口+仅限企业安全管控类MDM应用使用且需申请FILE_GUARD_MANAGER或SET_FILE_GUARD_POLICY权限+适用于企业数据防泄露(DLP)、文件安全审计、KIA文件流转监控、企业合规管控等场景
---

# Enterprise Data Guard Kit 文件分级管控技能

## 功能描述

Enterprise Data Guard Kit 为企业安全管控类 MDM 应用提供统一的企业关键信息资产（KIA）文件识别和外发管控能力。通过 fileGuard 模块的系列接口，可实现文件扫描、标签管理、策略下发、事件监听、文件操作、水印设置、放通应用管理及 HDC 鉴权等全生命周期管控，保证企业数据安全。

**起始版本**：4.0.0(10)
**系统能力**：SystemCapability.PCService.FileGuard
**导入模块**：`import { fileGuard } from '@kit.EnterpriseDataGuardKit';`

### 子功能对比表

| 子功能 | 核心 API | 起始版本 | 权限 | 说明 |
|--------|----------|----------|------|------|
| 删除文件 | deleteFile | 4.0.0(10) | FILE_GUARD_MANAGER | 删除用户个人数据目录下的指定文件 |
| 文件扫描 | startFileScanTask | 4.0.0(10) | FILE_GUARD_MANAGER | 扫描公共目录或指定目录文件，分批返回 |
| 打开文件 | openFile / openFileWrite | 4.0.0(10) / 5.1.1(19) | FILE_GUARD_MANAGER | 只读/只写模式打开文件获取 fd |
| 更新策略 | updatePolicy / getPolicy | 4.0.0(10) | SET_FILE_GUARD_POLICY | 下发和获取网络/USB/蓝牙等安全管控策略 |
| 放通应用列表 | addUnrestrictedApplicationList / removeUnrestrictedApplicationList / getUnrestrictedApplicationList | 6.1.1(24) | FILE_GUARD_MANAGER | 维护不受管控策略限制的应用清单 |
| 获取文件URI | getFileUri | 4.0.0(10) | FILE_GUARD_MANAGER | 获取文件绝对路径和 URI，辅助判断 KIA |
| 查询文件标签 | queryFileTag | 4.0.0(10) | FILE_GUARD_MANAGER | 获取文件安全等级和标签信息 |
| 设置文件标签 | setFileTag / setFileCustomTag / unsetFileCustomTag | 4.0.0(10) / 5.1.1(19) | FILE_GUARD_MANAGER | 设置安全等级标签和自定义标签 |
| 设置KIA文件列表 | setKiaFilelist / isKia | 4.0.0(10) | FILE_GUARD_MANAGER | 通过路径/关键词/后缀指定 KIA 文件 |
| KIA事件订阅 | on('kiaCopy'/'kiaRename'/'kiaCompress') / off | 5.0.3(15) | FILE_GUARD_MANAGER | 监听 KIA 文件拷贝/重命名/压缩变种事件 |
| 打印服务事件 | onPrintStartup / offPrintStartup | 6.1.1(24) | FILE_GUARD_MANAGER | 订阅打印服务启动事件使能打印水印 |
| 设置KIA水印 | setKiaWatermarkImage | 5.0.3(15) | SET_FILE_GUARD_POLICY | 设置 KIA 文件水印图片和附加信息 |
| 设置HDC鉴权密钥 | setHdcAuthenticationKey | 6.1.1(24) | FILE_GUARD_MANAGER | 配置上位机/下位机 RSA 密钥对实现安全调试 |

## 使用场景

### 触发词
- "文件分级管控" / "Enterprise Data Guard" / "fileGuard"
- "删除文件" / "扫描文件" / "打开文件" / "获取文件URI"
- "设置文件标签" / "查询文件标签" / "文件安全等级"
- "更新安全管控策略" / "获取管控策略" / "网络拦截" / "USB管控"
- "设置KIA文件列表" / "设置KIA水印" / "KIA文件"
- "订阅KIA事件" / "KIA文件拷贝" / "KIA文件重命名" / "KIA文件压缩"
- "订阅打印服务启动" / "打印水印" / "onPrintStartup"
- "放通应用列表" / "不受管控应用"
- "设置HDC鉴权密钥" / "企业设备安全调试" / "RSA密钥"

### 能做
- 扫描公共目录(媒体库/沙箱)或指定目录下的文件，分批返回文件列表
- 以只读或只写模式打开公共路径下文件并获取文件描述符(fd)
- 删除用户个人数据目录下的指定文件
- 设置/查询文件安全等级标签(EXTERNAL/INTERNAL/SECRET/CONFIDENTIAL/TOP_SECRET)和自定义标签(最多5个)
- 下发安全管控策略(网络拦截、USB管控、蓝牙/星闪管控、文件审计等)并获取当前策略
- 通过路径列表/关键词/后缀指定 KIA 文件，并检查文件是否为 KIA
- 为 KIA 文件设置水印图片和附加信息，实现数据泄露溯源
- 订阅 KIA 文件拷贝/重命名/压缩变种事件，实时监控关键文件流转
- 订阅打印服务启动事件，使能打印水印功能
- 维护放通应用列表(添加/删除/查询)，使指定应用不受网络/USB/蓝牙等策略管控(打印管控仍生效)
- 设置上位机/下位机 HDC 鉴权 RSA 密钥对，实现企业设备间安全调试
- 获取文件 URI 路径信息，辅助判断是否为 KIA 文件

### 绝不做
- 不为非 MDM 应用提供任何文件管控能力
- 不处理默认路径范围外的文件(路径必须在用户个人数据目录或默认路径范围内)
- 不支持文件标签长度超过 65536 字节或自定义标签数量超过 5 个
- 不支持非 3072 位 RSA 密钥的 HDC 鉴权配置
- 不在回调函数中执行耗时操作(网络请求、文件IO等)
- 不处理文件内容分析(仅基于路径、关键词、后缀识别 KIA 文件)
- 不替代打印服务的水印注册功能(onPrintStartup 仅作为使能标志)
- 不在未申请权限或权限被拒绝的情况下调用接口

### 补充
- 所有接口仅限企业安全管控类 MDM 应用申请权限后使用
- 文件路径必须为绝对路径且在默认路径范围内(参考 dataguard-introduction 文档)
- 路径中 `{account_id}` 为账户 ID 占位符，实际使用时需替换
- 大部分接口支持 Callback 和 Promise 两种异步方式，推荐 Promise 方式
- 放通应用列表中的应用仅豁免网络/USB/蓝牙/星闪/Samba 策略，打印管控仍生效
- 回调函数执行时间应控制在 100ms 以内，避免影响事件处理

## 调用规范和规则

### 输入约束
- **路径格式**：必须是绝对路径字符串，在默认路径范围(用户个人数据目录)内
- **路径示例**：`/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/test.txt`
- **标签约束**：文件标签长度不超过 65536 字节，自定义标签数量不超过 5 个
- **策略格式**：策略字符串必须是有效的 JSON 格式，字段名符合接口定义
- **扫描参数**：batchNum 取值 1-200，超出范围按默认值 100 处理
- **HDC 密钥**：必须为 3072 位 RSA 密钥，PEM 格式，上位机用私钥，下位机用公钥
- **事件类型**：仅支持 'kiaCopy'、'kiaRename'、'kiaCompress' 三种

### 执行约束
- **权限要求**：FILE_GUARD_MANAGER 用于文件操作/扫描/标签/KIA/事件/放通应用/HDC；SET_FILE_GUARD_POLICY 用于策略更新和水印设置
- **应用类型**：仅限企业安全管控类 MDM 应用
- **异步调用**：所有 API 均为异步操作，使用 Callback 或 Promise 方式
- **资源释放**：打开文件获取 fd 后需及时关闭；事件监听需在应用退出前取消订阅
- **错误处理**：必须捕获并处理 BusinessError 错误对象

### 内容约束
- 禁止对系统关键文件设置标签或删除
- 禁止使用相对路径，必须使用绝对路径
- 禁止在回调函数中修改 UI 或抛出未捕获异常
- 禁止硬编码 user_id，必须通过 osAccount.getAccountManager().getOsAccountLocalId() 动态获取
- 禁止在策略中硬编码敏感信息

### 降级约束
- 权限不足(201)：提示用户申请对应权限并检查应用是否为 MDM 类型
- 参数错误(401)：检查路径格式、标签数量、策略 JSON 格式等
- 文件不存在(1001700103)：检查文件路径是否正确
- API 版本不支持：提示用户升级系统版本
- 策略更新失败：最多重试 3 次，每次间隔 1 秒

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用为企业安全管控类 MDM 应用
2. 在 module.json5 中申请所需权限
3. 确认 HarmonyOS API 版本满足接口起始版本要求
4. 准备有效的文件路径(绝对路径，在默认路径范围内)

**权限配置(module.json5)**：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.FILE_GUARD_MANAGER",
        "reason": "$string:file_guard_permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.SET_FILE_GUARD_POLICY",
        "reason": "$string:policy_permission_reason",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

**导入模块**：
```typescript
import { fileGuard } from '@kit.EnterpriseDataGuardKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { osAccount } from '@kit.BasicServicesKit';

let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
```

### 步骤2：文件扫描与文件操作

**启动文件扫描任务**：
```typescript
function startFileScanTask() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let onReceiveFileList: (files: string[]) => void = (files: Array<string>) => {
    console.info(`Received ${files.length} files in this batch.`);
    files.forEach((filePath: string) => {
      console.info(`File: ${filePath}`);
    });
  };
  let onTaskCompleted: (count: number) => void = (count: number) => {
    console.info(`Scan completed. Total files: ${count}.`);
  };
  let scanFileCallback: fileGuard.ScanFileCallback = {
    onReceiveFileList: onReceiveFileList,
    onTaskCompleted: onTaskCompleted
  };
  // 方式1：扫描公共目录(媒体库)
  guard.startFileScanTask(fileGuard.CommonDirScanType.MEDIA_ONLY, scanFileCallback);
  // 方式2：扫描指定目录
  // guard.startFileScanTask('/data/service/el2/test', scanFileCallback);
}
```

**打开文件(只读/只写)**：
```typescript
async function openFileExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  try {
    // 只读模式打开(默认路径范围)
    let fd: number = await guard.openFile(path);
    console.info(`Succeeded in opening file. fd: ${fd}.`);
    // 只写模式打开(用户个人数据目录)，API 5.1.1(19)+
    // let writeFd: number = await guard.openFileWrite(path);
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Failed to open file. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**删除文件**：
```typescript
async function deleteFileExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/test.txt';
  try {
    await guard.deleteFile(path);
    console.info('Succeeded in deleting file.');
  } catch (err) {
    let error = err as BusinessError;
    console.error(`Failed to delete file. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**获取文件URI**：
```typescript
async function getFileUriExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/{account_id}/hmdfs/account/files/test/test.txt';
  try {
    const data: fileGuard.FilePathInfo = await guard.getFileUri(path);
    console.info(`File absolute path: ${data.absolutePath}`);
    console.info(`File URI: ${data.uri}`);
  } catch (err) {
    const error: BusinessError = err as BusinessError;
    console.error(`Failed to get file uri. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤3：文件标签管理

**设置文件安全等级标签**：
```typescript
async function setFileTagExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  let tag: string = 'confidential';
  try {
    await guard.setFileTag(path, fileGuard.SecurityLevel.SECRET, tag);
    console.info('Succeeded in setting file tag.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed to set file tag. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**设置/取消自定义标签(API 5.1.1(19)+)**：
```typescript
async function setFileCustomTagExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  let tagList: string[] = ['project-a', 'department-finance'];
  try {
    await guard.setFileCustomTag(path, tagList);
    console.info('Succeeded in setting file custom tag.');
    // 取消自定义标签
    // await guard.unsetFileCustomTag(path, ['project-a']);
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**查询文件标签**：
```typescript
async function queryFileTagExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let path: string = '/data/service/el2/test/test.txt';
  try {
    const data: fileGuard.FileTagInfo = await guard.queryFileTag(path);
    console.info(`Security Level: ${data.securityLevel}`);
    console.info(`Tag: ${data.tag}`);
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed to query file tag. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤4：安全管控策略

**更新安全管控策略**：
```typescript
async function updatePolicyExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let policy: string = '{' +
    '"net_intercept_toggle":1,"default_policy":1,"net_reject_cache_time":30,' +
    '"boundary":["10.0.0.0-10.255.255.255","172.16.0.0-172.31.255.255"],' +
    '"netsegment_trustlist":["10.0.0.0-10.255.255.255"],' +
    '"netsegment_blocklist":["172.16.0.0-172.31.255.255"],' +
    '"usb_intercept_toggle":1,"smb_client_intercept_toggle":1,"smb_server_intercept_toggle":1,' +
    '"new_file_audit_toggle":1,"kia_variant_toggle":1,"audit_filter_toggle":1,' +
    '"print_intercept_toggle":0,"bluetooth_intercept_toggle":["bt_socket","bt_ble","bt_opp"],' +
    '"bluetooth_intercept_time":30,"kia_file_access_toggle":0' +
  '}';
  try {
    await guard.updatePolicy(policy);
    console.info('Succeeded in updating policy.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed to update policy. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**获取当前策略**：
```typescript
async function getPolicyExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  try {
    let policy: string | null = await guard.getPolicy();
    if (policy === null) {
      console.info('The obtained policy is null.');
      return;
    }
    console.info(`Succeeded in getting policy. length: ${policy.length}`);
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed to get policy. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤5：KIA文件管理

**设置KIA文件列表**：
```typescript
async function setKiaFilelistExample() {
  let accountManager: osAccount.AccountManager = osAccount.getAccountManager();
  let userId: number = await accountManager.getOsAccountLocalId();
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let fileListStr: string = JSON.stringify({
    kia_filelist: ['/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/1.txt'],
    kia_keyword: ['key1', 'key2'],
    kia_suffix: ['.docx', '.pdf'],
    compress_suffix: ['.rar', '.zip'],
    user_id: userId,
    kia_update_type: 0
  });
  try {
    await guard.setKiaFilelist(fileListStr);
    console.info('Succeeded in setting the list of KIA file.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

**检查文件是否为KIA文件**：
```typescript
function checkIsKia(path: string): boolean {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let isKIA: boolean = guard.isKia(path);
  console.info(`File: ${path}, isKIA: ${isKIA}`);
  return isKIA;
}
```

**设置KIA文件水印图片**：
```typescript
import { fileIo } from '@kit.CoreFileKit';

async function setKiaWatermarkExample() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let imagePath: string = '/data/service/el2/{account_id}/hmdfs/account/files/Docs/Documents/watermark.png';
  try {
    let fd: number = await guard.openFile(imagePath);
    let stat: fileIo.Stat = fileIo.statSync(fd);
    let buffer: ArrayBuffer = new ArrayBuffer(stat.size);
    fileIo.readSync(fd, buffer);
    let image: Uint8Array = new Uint8Array(buffer);
    let info: string = new Date().toLocaleString();
    await guard.setKiaWatermarkImage(image, info);
    console.info('Succeeded in setting the watermark image for KIA file.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤6：事件订阅与取消

**订阅KIA文件拷贝/重命名/压缩事件**：
```typescript
function subscribeKiaEvents() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let onKiaCopyCallback = (eventData: string) => {
    console.info(`KIA Copy Event: ${eventData}`);
  };
  let onKiaRenameCallback = (eventData: string) => {
    console.info(`KIA Rename Event: ${eventData}`);
  };
  let onKiaCompressCallback = (eventData: string) => {
    console.info(`KIA Compress Event: ${eventData}`);
  };
  try {
    guard.on('kiaCopy', onKiaCopyCallback);
    guard.on('kiaRename', onKiaRenameCallback);
    guard.on('kiaCompress', onKiaCompressCallback);
    console.info('Successfully subscribed to KIA events.');
  } catch (e) {
    console.error(`Failed to subscribe KIA events. Code: ${e.code}, message: ${e.message}.`);
  }
}
```

**取消订阅KIA事件**：
```typescript
function unsubscribeKiaEvents() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  try {
    guard.off('kiaCopy');
    guard.off('kiaRename');
    guard.off('kiaCompress');
    console.info('Successfully unsubscribed from all KIA events.');
  } catch (e) {
    console.error(`Failed to unsubscribe. Code: ${e.code}, message: ${e.message}.`);
  }
}
```

**订阅/取消订阅打印服务启动事件(API 6.1.1(24)+)**：
```typescript
function subscribePrintStartup() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  guard.onPrintStartup(() => {
    console.info('Succeeded in listening print-startup.');
    // 在此处向打印服务注册水印回调
  });
}

function unsubscribePrintStartup() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  guard.offPrintStartup();
  console.info('Print startup event unsubscribed.');
}
```

### 步骤7：放通应用列表管理(API 6.1.1(24)+)

**添加/查询/删除放通应用**：
```typescript
import { bundleManager } from '@kit.AbilityKit';

async function manageUnrestrictedAppList() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  let accountManager: osAccount.AccountManager = osAccount.getAccountManager();
  let userId: number = await accountManager.getOsAccountLocalId();
  let bundleFlags = bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION |
    bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_SIGNATURE_INFO;
  let bundleInfo = await bundleManager.getBundleInfoForSelf(bundleFlags);
  let appId: string = bundleInfo.signatureInfo.appId;
  let appIds: string[] = [appId];

  try {
    // 添加放通应用
    await guard.addUnrestrictedApplicationList(appIds, userId);
    console.info('Succeeded in adding application to unrestricted list.');
    // 查询放通应用列表
    let list: string[] = await guard.getUnrestrictedApplicationList(userId);
    console.info(`Unrestricted applications: ${list.join(', ')}`);
    // 删除放通应用
    await guard.removeUnrestrictedApplicationList(appIds, userId);
    console.info('Succeeded in removing application from unrestricted list.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤8：设置HDC鉴权密钥(API 6.1.1(24)+)

**生成RSA密钥对(OpenSSL)**：
```bash
openssl genpkey -algorithm RSA -out private_key_3072.pem -pkeyopt rsa_keygen_bits:3072
openssl rsa -in private_key_3072.pem -pubout -out public_key_3072.pem
```

**设置上位机私钥/下位机公钥**：
```typescript
async function setHdcAuthenticationKey() {
  let guard: fileGuard.FileGuard = new fileGuard.FileGuard();
  // 读取密钥文件并转为 Uint8Array(省略读取逻辑)
  let keyData: Uint8Array = new Uint8Array();
  try {
    // 上位机设置私钥
    await guard.setHdcAuthenticationKey(
      fileGuard.AuthenticateDeviceType.UPPER,
      fileGuard.AuthenticateKeyType.PRIVATE_KEY,
      keyData
    );
    // 下位机设置公钥
    // await guard.setHdcAuthenticationKey(
    //   fileGuard.AuthenticateDeviceType.LOWER,
    //   fileGuard.AuthenticateKeyType.PUBLIC_KEY,
    //   keyData
    // );
    console.info('Succeeded in setting the HDC authentication key.');
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Failed. Code: ${error.code}, message: ${error.message}.`);
  }
}
```

### 步骤9：统一错误处理

```typescript
function handleFileGuardError(err: BusinessError): void {
  switch (err.code) {
    case 201:
      console.error('Permission denied. Please apply for FILE_GUARD_MANAGER or SET_FILE_GUARD_POLICY permission.');
      break;
    case 401:
      console.error('Parameter check failed. Please check path format, tag count, or policy JSON format.');
      break;
    case 1001700103:
      console.error('The path is not exist. Please verify file path.');
      break;
    case 1001700104:
      console.error('The tag list check failed. Custom tags must not exceed 5.');
      break;
    default:
      console.error(`Unknown error. Code: ${err.code}, message: ${err.message}.`);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 201 | Permission denied. 权限被拒绝 | 在 module.json5 中申请 FILE_GUARD_MANAGER 或 SET_FILE_GUARD_POLICY 权限，确认应用为 MDM 类型 |
| 401 | The parameter check failed. 参数校验失败 | 检查路径格式是否为绝对路径、标签数量是否超5个、策略 JSON 是否有效、batchNum 是否在 1-200 之间 |
| 1001700101 | FileGuard service not available. 服务不可用 | 检查系统是否支持 FileGuard 服务，确认 API 版本符合要求 |
| 1001700103 | The path is not exist. 文件路径不存在 | 验证文件路径是否正确，确保文件已创建且在默认路径范围内 |
| 1001700104 | The tag list check failed. 标签列表校验失败 | 确认自定义标签数量不超过 5 个，标签格式符合要求 |
| 1014400201 | Invalid device type. 无效设备类型 | 确认当前设备为企业设备，参考 MDM Kit 开发指南 |
| 1014400001 | System service exception. 系统内部错误 | 尝试重试操作或通过在线提单提交问题 |

## 编译和修复问题

### 依赖声明
- `@kit.EnterpriseDataGuardKit`：系统 Kit，HarmonyOS SDK 4.0.0(10) 及以上
- `@kit.BasicServicesKit`：用于 BusinessError 类型
- `@kit.CoreFileKit`：用于 fileIo 文件读取(setKiaWatermarkImage 需要)
- `@kit.AbilityKit`：用于 bundleManager 获取 appId(放通应用列表需要)

### 环境要求
- HarmonyOS SDK：4.0.0(10) 及以上(部分接口需 5.0.3(15)/5.1.1(19)/6.1.1(24))
- DevEco Studio：3.1 及以上
- 应用类型：企业安全管控类 MDM 应用
- 系统能力：SystemCapability.PCService.FileGuard

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.EnterpriseDataGuardKit'
```
解决方法：确保 HarmonyOS SDK 版本不低于 4.0.0(10)，在 build-profile.json5 中配置正确的 SDK 版本，执行 ohpm install。

**问题2：权限未声明**
```
Error: Permission denied. Code: 201
```
解决方法：在 module.json5 的 requestPermissions 中添加 FILE_GUARD_MANAGER 或 SET_FILE_GUARD_POLICY 权限声明，确认应用为 MDM 类型。

**问题3：API 不存在**
```
Error: Property 'onPrintStartup' does not exist on type 'FileGuard'
```
解决方法：检查 compileSdkVersion 是否满足接口起始版本(如 onPrintStartup 需 6.1.1(24))，升级 HarmonyOS SDK。

**问题4：类型错误**
```
Error: Type 'string' is not assignable to type 'CommonDirScanType'
```
解决方法：使用正确的枚举值 fileGuard.CommonDirScanType.MEDIA_ONLY 或 MEDIA_AND_SANDBOX，不要使用字符串。

## 常见问题与解决方法

### Q1：如何确认应用是企业安全管控类 MDM 应用？
Enterprise Data Guard Kit 仅限企业安全管控类 MDM 应用使用。需检查应用类型配置、确认应用声明为 MDM 应用、在 module.json5 中配置应用类型和相关权限、检查应用签名证书是否包含 MDM 权限标识。参考 MDM Kit 开发文档了解 MDM 应用要求。

### Q2：路径格式应该怎么写？默认路径范围是什么？
所有接口要求路径为用户个人数据目录下的绝对路径。标准路径格式为 `/data/service/el2/{account_id}/hmdfs/account/files/...`。`{account_id}` 为账户 ID 占位符，实际使用时需替换为具体账户 ID。确保路径在默认路径范围内(参考 dataguard-introduction 文档)。

### Q3：Callback 和 Promise 方式如何选择？
大部分接口支持两种异步方式。Promise 方式使用 async/await 语法，代码更简洁易读，推荐使用。Callback 方式适合传统回调风格代码，便于兼容旧代码。根据项目代码风格和个人偏好选择。

### Q4：放通应用列表添加成功但应用仍受管控？
放通应用列表仅豁免网络、USB、蓝牙、星闪、Samba 策略，打印管控策略仍会生效。需检查具体受管控的策略类型，确认是否为打印管控策略生效，根据实际需求调整管控策略配置。

### Q5：事件订阅回调未被触发？
可能原因：未正确注册监听、应用不在前台、回调函数中抛出了异常。需确认已成功调用 on() 方法注册监听、检查应用是否为 MDM 类型、在回调函数中添加 try-catch 异常捕获、查看系统日志确认事件是否触发。取消监听时需传递与注册时相同的回调函数引用。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "operation": "deleteFile | startFileScanTask | openFile | updatePolicy | setFileTag | queryFileTag | setKiaFilelist | setKiaWatermarkImage | on | off | onPrintStartup | offPrintStartup | addUnrestrictedApplicationList | removeUnrestrictedApplicationList | getUnrestrictedApplicationList | getFileUri | setHdcAuthenticationKey",
  "resultCode": 0,
  "message": "操作结果描述信息",
  "apiUsed": [
    "fileGuard.FileGuard.constructor",
    "fileGuard.FileGuard.<called_api>"
  ],
  "timestamp": "2024-01-01T12:00:00Z"
}
```

**错误情况输出**：
```json
{
  "status": "failed",
  "operation": "<operation_name>",
  "errorCode": 201,
  "errorMessage": "Permission denied.",
  "apiUsed": [
    "fileGuard.FileGuard.constructor",
    "fileGuard.FileGuard.<called_api>"
  ],
  "timestamp": "2024-01-01T12:00:00Z",
  "suggestion": "Please apply for FILE_GUARD_MANAGER permission."
}
```

## 参考文档

- [fileGuard API 参考](references/dataguard-fileguard.md)：fileGuard 模块完整 API 说明，涵盖所有接口、枚举和数据结构
- [ArkTS API 错误码](references/dataguard-error-code.md)：Enterprise Data Guard Kit 错误码详细说明
- [更新安全管控策略开发指南](references/fileguard-update-policy-guide.md)：安全管控策略字段说明和开发步骤

## 完整示例代码

- [删除文件示例(Promise)](assets/delete_file_promise.ets)：使用 Promise 方式删除指定路径下文件
- [文件扫描示例](assets/filescan_common_dir.ets)：扫描公共目录并分批返回文件列表
- [打开文件示例](assets/openfile_readonly_example.ets)：只读模式打开公共路径下文件获取 fd
- [更新策略示例](assets/update_policy_promise.ets)：使用 Promise 方式更新安全管控策略
- [放通应用列表示例](assets/unrestricted_app_list_example.ets)：添加/查询/删除放通应用
- [查询文件标签示例](assets/query-file-tag-promise.ets)：使用 Promise 方式查询文件安全等级和标签
- [设置文件标签示例](assets/set_file_tag_promise.ets)：设置文件安全等级标签和自定义标签
- [KIA事件监听示例](assets/kia-event-monitor.ets)：订阅/取消订阅 KIA 文件拷贝/重命名/压缩事件
- [设置KIA文件列表示例](assets/set_kia_filelist_promise.ets)：通过路径/关键词/后缀指定 KIA 文件
- [设置KIA水印示例](assets/set_kia_watermark_example.ets)：设置 KIA 文件水印图片和附加信息
