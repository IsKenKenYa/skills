---
name: hmos-remote-communication-kit-http
description: 使用HTTP协议进行网络通信+支持ArkTS/C++双语言，覆盖请求发送、会话管理(取消/关闭)、流式传输、文件上传下载、断点续传、拦截器、DNS/安全/传输/处理配置+最大1024个session实例、C++请求内容最大200MB+适用于RESTful API调用、数据提交、大文件传输、HTTPS安全通信场景
---

# 使用HTTP协议进行网络通信技能

## 功能描述

本技能提供HarmonyOS Remote Communication Kit的HTTP网络通信完整能力，支持ArkTS和C++双语言，覆盖从基础请求到高级定制的全场景需求。

### 子功能对比

| 子功能 | ArkTS API | C++ API | 起始版本 | 核心能力 |
|--------|-----------|---------|----------|----------|
| 发送HTTP请求 | session.fetch/get/post/put/head/delete | HMS_Rcp_FetchSync/HMS_Rcp_Fetch | 4.1.0(11) / 5.0.0(12) | GET/POST/PUT/HEAD/DELETE，Form/MultipartForm表单 |
| 关闭会话 | session.close() | HMS_Rcp_CloseSession | 4.1.0(11) / 5.0.0(12) | 释放系统资源，防止泄漏 |
| 取消请求 | session.cancel(request?) | HMS_Rcp_CancelRequest/CancelSession | 4.1.0(11) / 5.0.0(12) | 取消指定或全部进行中的请求 |
| 流式传输 | NetworkInputQueue/OutputQueue, uploadFromStream/downloadToStream | - | 5.0.0(12) | 基于缓冲区队列和回调函数的流式上传下载 |
| 文件上传下载 | session.downloadToFile/uploadFromFile | - | 5.0.0(12) | 结合Core File Kit实现快速文件传输 |
| 暂停恢复与断点续传 | PausePolicy, TransferRange | - | 4.1.0(11) | 发送/接收暂停策略，分段下载续传 |
| 拦截器 | rcp.Interceptor, SessionConfiguration.interceptors | - | 5.0.0(12) | 链式拦截修改请求和响应 |
| 传输配置 | TransferConfiguration | Rcp_TransferConfiguration | 4.1.0(11) | 超时、重定向、重试、TCP保活 |
| DNS配置 | DnsConfiguration | - | 4.1.0(11) | 自定义DNS服务器、静态/动态DNS、DoH |
| 安全配置 | SecurityConfiguration | Rcp_SecurityConfiguration | 4.1.0(11) | 证书校验、客户端证书、证书锁定、TLS |
| 响应校验 | ProcessingConfiguration | - | 5.0.0(12) | validateResponse回调自定义成功标准 |

## 使用场景

### 触发词

- "发送HTTP请求" / "发起网络请求" / "GET请求" / "POST请求" / "PUT请求" / "HEAD请求" / "DELETE请求"
- "C++网络请求" / "fetchsync" / "fetch异步" / "RCP C API"
- "关闭HTTP会话" / "关闭session" / "释放HTTP资源" / "清理网络连接"
- "取消网络请求" / "cancel request" / "停止请求" / "中断请求"
- "流式传输" / "流式上传" / "流式下载" / "大文件上传" / "大文件下载" / "HTTP streaming"
- "下载文件" / "上传文件" / "文件传输" / "快速上传下载"
- "暂停HTTP请求" / "恢复HTTP请求" / "断点续传" / "分段下载" / "暂停下载" / "继续下载"
- "HTTP拦截器" / "请求拦截" / "响应拦截" / "拦截器链" / "修改HTTP请求" / "修改HTTP响应"
- "HTTP超时重试" / "配置网络超时" / "TransferConfiguration" / "连接超时配置"
- "定制DNS" / "配置DNS服务器" / "自定义DNS" / "DNS over HTTPS" / "DoH配置"
- "配置证书校验" / "设置HTTPS安全" / "证书锁定" / "SecurityConfiguration" / "自定义证书校验"
- "校验HTTP响应状态码" / "验证响应是否为200" / "ProcessingConfiguration" / "响应校验"
- "Remote Communication Kit"

### 能做

- 发送各种HTTP方法请求（GET/POST/PUT/HEAD/DELETE），支持ArkTS和C++双语言
- 创建HTTP会话并管理请求生命周期（创建、取消、关闭）
- 配置请求参数（URL、method、headers、content、cookies）
- 发送表单数据（Form和MultipartForm），支持指定key发送顺序
- 取消指定或全部正在进行的请求
- 实现基于缓冲区队列和基于回调函数的流式上传下载
- 快速下载文件到本地文件夹或指定路径，上传本地文件到服务器
- 实现请求暂停与恢复（PausePolicy）和基于TransferRange的断点续传
- 创建实现Interceptor接口的自定义拦截器，配置拦截器链
- 配置超时参数和自动重试机制
- 配置自定义DNS服务器、静态/动态DNS规则、DNS over HTTPS
- 配置证书校验（系统默认/自定义CA/自定义回调）、客户端证书（PEM/DER/P12）、证书锁定
- 自定义HTTP响应成功判断标准（validateResponse回调）

### 绝不做

- 不处理WebSocket通信（需使用WebSocket API）
- 不处理TCP/UDP原始socket通信（需使用Socket API）
- 不处理蓝牙/NFC等近场通信（需使用相应Kit）
- 不处理FTP协议（仅支持HTTP/HTTPS）
- 不实现HTTP服务器功能（仅作为客户端）
- 不处理超出1024个session实例的并发请求
- C++不发送超过200MB的文件内容
- 不处理跨域CORS问题（服务端问题）
- 不直接修改系统DNS设置（仅作为定制补充）
- 不处理证书生成和签发（仅配置证书校验）
- 不在请求过程中关闭会话（会中断正在进行的请求）
- 不在拦截器中执行耗时超过10秒的操作
- 不在重试逻辑中使用无限循环

### 补充

- 支持Phone、2in1、Tablet、Wearable设备（4.1.0(11)起），TV（5.1.1(19)起），Car（6.1.0(23)起）
- 需要ohos.permission.INTERNET权限，使用蜂窝网络还需ohos.permission.GET_NETWORK_INFO
- ArkTS API起始版本4.1.0(11)，C++ API起始版本5.0.0(12)，C++需链接librcp_c.so
- 从5.1.0(18)起session实例从16增至1024个；拦截器、证书锁定、自定义证书校验从5.0.0(12)起支持
- happyEyeballOnDnsRule从6.0.0(20)起支持；静态DNS优先级高于动态DNS，动态高于自定义DNS服务器
- 应用应及时关闭session，保证资源合理利用

## 调用规范和规则

### 输入约束

- URL格式：必须为有效的HTTP/HTTPS URL字符串或URL对象，C++最大2048字符
- HTTP方法：必须为'GET'、'POST'、'PUT'、'HEAD'、'DELETE'、'PATCH'、'OPTIONS'之一
- Session数量：最大1024个并发session实例（5.1.0(18)起，之前为16个）
- C++请求内容大小：最大200MB
- C++请求头数量：最多100个，单个请求头值最大8192字符
- 超时时间：connectMs/transferMs建议范围[1000, 60000]毫秒
- 重试次数：建议不超过5次
- DNS端口：范围[0, 65535]，默认53
- TLS版本：必须在TLS 1.0-1.3范围内
- 公钥哈希值：必须是SHA256哈希值的BASE64编码
- 拦截器数量：建议不超过10个

### 执行约束

- 最大耗时：由transfer.timeout配置决定（默认连接5秒，传输10秒）
- 最大重定向次数：默认50次，最大2147483647次
- 并发连接数：单主机最大6个，总最大64个TCP连接
- Session生命周期：需手动创建和关闭
- 异步回调：ArkTS使用Promise异步模式，C++支持同步(HMS_Rcp_FetchSync)和异步(HMS_Rcp_Fetch)
- 拦截器链总执行时间：10秒，单个拦截器最大3秒
- DNS配置必须在创建Session或Request时设置，不能在请求过程中动态修改
- C++资源清理：必须在请求完成后按顺序清理request、response、session

### 内容约束

- 禁止生成：WebSocket、Socket、蓝牙、NFC相关代码
- 禁止高危函数：不使用eval、exec、系统命令执行
- 禁止操作：不直接操作底层网络协议
- 禁止硬编码：不在代码中硬编码敏感信息（密码、密钥、证书密码）
- 禁止跳过证书校验在生产环境（仅用于开发测试）
- 禁止使用不安全的TLS版本（TLS 1.0/1.1）
- 必须校验：URL格式、HTTP方法、参数类型
- 必须捕获：所有异步操作的异常和错误

### 降级约束

- 网络失败：捕获错误码，提供友好提示，实现重试机制
- Session超限：提示关闭已有session或等待
- 文件过大：建议分片上传或使用流式传输（C++超过200MB需分片）
- 权限不足：提示申请必要权限（INTERNET、GET_NETWORK_INFO）
- DNS解析失败/自定义DNS不可达：降级使用系统默认DNS
- 证书校验失败：记录错误日志，终止请求
- 拦截器执行失败：记录错误日志，继续执行下一个拦截器

## 调用流程和步骤

### 步骤1：发送HTTP请求（ArkTS）

```typescript
import { rcp } from '@kit.RemoteCommunicationKit';
import { BusinessError } from '@kit.BasicServicesKit';

const session = rcp.createSession();

// 使用fetch方法发送请求
const request = new rcp.Request('https://www.example.com/api', 'GET', {
  'Content-Type': 'application/json',
  'Authorization': 'Bearer token'
});

session.fetch(request).then((response: rcp.Response) => {
  console.info(`statusCode=${response.statusCode}`);
  // response.body 类型为 ArrayBuffer | undefined，需先判空再访问属性
  const body: ArrayBuffer | undefined = response.body;
  if (body) {
    console.info(`body byteLength=${body.byteLength}`);
  }
  session.close();
}).catch((err: BusinessError) => {
  // BusinessError.data 类型为 void，使用 err.message 获取错误描述
  console.error(`Request failed: code=${err.code}, message=${err.message}`);
  session.close();
});

// 发送Form表单（支持快捷方法session.get/post/put/head/delete）
const form = new rcp.Form({ 'key1': 'value1', 'key2': 'value2' });
form.keys = ['key2', 'key1']; // 指定发送顺序
const req = new rcp.Request('http://example.com');
req.content = form;
session.fetch(req).then(() => { session.close(); });
```

### 步骤2：发送HTTP请求（C++）

```cpp
#include "RemoteCommunicationKit/rcp.h"
#include <cstring>

const char *url = "https://www.example.com";
uint32_t errCode = 0;

Rcp_Request *request = HMS_Rcp_CreateRequest(url);
request->method = RCP_METHOD_GET;

Rcp_Configuration config;
memset(&config, 0, sizeof(Rcp_Configuration));
config.transferConfiguration.timeout.connectMs = 10000;
config.transferConfiguration.timeout.transferMs = 10000;
request->configuration = &config;

Rcp_Session *session = HMS_Rcp_CreateSession(NULL, &errCode);

// 同步请求
Rcp_Response *response = HMS_Rcp_FetchSync(session, request, &errCode);
if (response != NULL) {
    printf("Status: %d\n", response->statusCode);
    response->destroyResponse(response);
}

// 资源清理
HMS_Rcp_DestroyRequest(request);
HMS_Rcp_CancelSession(session);
HMS_Rcp_CloseSession(&session);
```

### 步骤3：关闭会话与取消请求

```typescript
// ArkTS - 取消请求
session.cancel(request);  // 取消指定请求
session.cancel();          // 取消所有请求

// ArkTS - 关闭会话（在请求完成后调用）
try {
  const response = await session.fetch(request);
  // 处理响应
} catch (err) {
  // 错误处理
} finally {
  session.close();  // 确保关闭
}
```

```cpp
// C++ - 取消请求与关闭会话
HMS_Rcp_CancelRequest(session, request);  // 取消指定请求
HMS_Rcp_CancelSession(session);           // 取消会话全部请求
errCode = HMS_Rcp_CloseSession(&session); // 关闭会话（指针被置空）
HMS_Rcp_DestroyRequest(request);          // 清理request
```

### 步骤4：流式传输

```typescript
import { rcp } from '@kit.RemoteCommunicationKit';
import { fileIo } from '@kit.CoreFileKit';

// 基于缓冲区的同步写队列上传
const inputQueue = new rcp.NetworkInputQueue();
setInterval(() => {
  inputQueue.write('data chunk');
  if (done) { inputQueue.close(); clearInterval(id); }
}, 1000);
session.post('https://example.com/upload', inputQueue);

// 基于回调函数的流式下载到文件
class FdWriteStream implements rcp.WriteStream {
  constructor(private fd: number) {}
  async write(buffer: ArrayBuffer): Promise<number | void> {
    return fileIo.write(this.fd, buffer);
  }
}
const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
const stream = { kind: 'stream', stream: new FdWriteStream(file.fd) } as rcp.DownloadToStream;
session.downloadToStream('https://example.com/file', stream);
```

### 步骤5：文件上传下载

```typescript
import { rcp } from '@kit.RemoteCommunicationKit';
import { fileIo } from '@kit.CoreFileKit';

const session = rcp.createSession({
  requestConfiguration: {
    transfer: { timeout: { connectMs: 6000, transferMs: 6000 } },
    security: { remoteValidation: 'skip' }
  }
});

// 下载文件到文件夹
const downloadToFile: rcp.DownloadToFile = { kind: 'folder', path: context.filesDir };
await session.downloadToFile('https://example.com/file.png', downloadToFile);

// 上传文件（实现read回调）
const file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY);
class FdReadFile { constructor(private fd: number) {} async read(buf: ArrayBuffer) { return fileIo.read(this.fd, buf); } }
await session.uploadFromFile('https://example.com/upload', new rcp.UploadFromFile(new FdReadFile(file.fd)));
fileIo.closeSync(file.fd);
session.close();
```

### 步骤6：暂停恢复与断点续传

```typescript
// 断点续传下载
let lastTransferPosition = 0;
let totalSize = 0;
const request = new rcp.Request('http://example.com/file', 'GET');

// 获取文件总大小
request.transferRange = { from: 0, to: 1 };
const rep = await session.fetch(request);
const contentRange = rep.headers['content-range'];
// headers 查找结果可能为 undefined，必须判空
if (contentRange) {
  totalSize = Number(contentRange.substring(contentRange.indexOf('/') + 1));
}

// 分段下载
function downloadTransfer(from: number, to: number) {
  request.transferRange = { from, to };
  session.fetch(request).then((rep) => {
    // rep.body 类型为 ArrayBuffer | undefined，需判空再访问 byteLength
    const body: ArrayBuffer | undefined = rep.body;
    if (body) {
      lastTransferPosition += body.byteLength;
    }
    if (lastTransferPosition < totalSize) {
      downloadTransfer(lastTransferPosition, Math.min(lastTransferPosition + 100, totalSize));
    }
  });
}

// 暂停/恢复/停止
session.cancel(request);  // 暂停
downloadTransfer(lastTransferPosition, nextTo);  // 恢复
session.cancel(request); session.close();  // 停止
```

### 步骤7：拦截器配置

```typescript
import { rcp } from '@kit.RemoteCommunicationKit';
import { url } from '@kit.ArkTS';

// 自定义拦截器
class RequestUrlChangeInterceptor implements rcp.Interceptor {
  async intercept(context: rcp.RequestContext, next: rcp.RequestHandler): Promise<rcp.Response> {
    if (context.request.method === 'GET' && isSlowNetwork) {
      const parts = context.request.url.pathname.split('.');
      if (parts.length === 2) {
        const changed = url.URL.parseURL(context.request.url.href);
        changed.pathname = parts[0] + '_small.' + parts[1];
        context.request.url = changed;
      }
    }
    return next.handle(context);
  }
}

// 配置拦截器链
const session = rcp.createSession({
  interceptors: [new RequestUrlChangeInterceptor()],
  requestConfiguration: { security: { tlsOptions: { tlsVersion: 'TlsV1.3' } } }
});
```

### 步骤8：传输配置（超时重试）

```typescript
const session = rcp.createSession({
  requestConfiguration: {
    transfer: {
      timeout: { connectMs: 3000, transferMs: 6000 },
      autoRedirect: true
    }
  }
});

// 重试机制
async function retryRequest(url: string, maxRetry: number): Promise<rcp.Response> {
  for (let i = 0; i <= maxRetry; i++) {
    try {
      return await session.get(url);
    } catch (e) {
      const err = e as BusinessError;
      const retryable = [1007900006, 1007900007, 1007900028, 1007900035];
      if (retryable.includes(err.code) && i < maxRetry) continue;
      throw err;
    }
  }
  throw new Error('unreachable');
}
```

### 步骤9：DNS配置

```typescript
// 自定义DNS服务器（Session级别）
const session = rcp.createSession({
  requestConfiguration: {
    dns: { dnsRules: [{ ip: '8.8.8.8', port: 53 }] }
  }
});

// 静态DNS规则 + Happy Eyeball多IP竞速（Request级别，覆盖Session配置）
const request = new rcp.Request('https://example.com');
request.configuration = {
  dns: {
    dnsRules: [{ host: 'example.com', port: 443, ipAddresses: ['192.168.1.100', '192.168.1.101'] }],
    happyEyeballOnDnsRule: true  // 6.0.0(20)+
  }
};

// 动态DNS函数（返回空数组则使用系统DNS）
request.configuration = {
  dns: {
    dnsRules: (host: string, port: number): rcp.IpAddress[] => {
      return host === 'example.com' ? ['192.168.1.100'] : [];
    }
  }
};

// DNS over HTTPS（加密DNS解析）
request.configuration = {
  dns: { dnsOverHttps: { url: 'https://dns.google/dns-query', skipCertificatesValidation: false } }
};
```

### 步骤10：安全配置

```typescript
// 客户端校验服务端证书（system/skip/自定义CA内容或文件路径/自定义回调）
request.configuration = {
  security: {
    remoteValidation: 'system',  // 或 'skip'(仅测试) 或 { content: PEM_CA } 或 { filePath: '/data/.../cert.pem' }
    certificate: {  // 服务端校验客户端证书（可选，支持PEM/DER/P12）
      filePath: '/data/.../cert.pem', type: 'PEM', key: '/data/.../cert.key'
    }
  }
};

// 证书锁定（公钥SHA256哈希值验证）
request.configuration = {
  security: {
    certificatePinning: [{
      kind: 'public-key',
      publicKeyHash: 'iMMpIJdSf5VlClHaxZReyhaLxLsmZMMNAiA2pMR8/M4=',
      hashAlgorithm: 'SHA-256'
    }]
  }
};
```

### 步骤11：响应校验配置

```typescript
const processing: rcp.ProcessingConfiguration = {
  validateResponse: (response: rcp.Response): boolean => {
    if (response.statusCode !== 200) return false;
    const ct = response.headers['content-type'];
    return ct ? ct.includes('application/json') : false;
  }
};
request.configuration = { processing };
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 401 | 参数错误 | 检查请求参数格式、URL、method、headers、证书配置等 |
| 201 | 权限不足 | 在module.json5中添加ohos.permission.INTERNET权限 |
| 1007900001 | 不支持的协议 / Session内部错误 | 检查URL协议是否为HTTP/HTTPS，检查session状态 |
| 1007900002 | 初始化失败 / Session未找到 | 释放内存资源，确认session是否已关闭 |
| 1007900003 | URL格式错误 / Session已关闭 | 检查URL格式，避免重复关闭session |
| 1007900005 | 代理服务器域名解析失败 | 检查代理服务器URL和配置 |
| 1007900006 | 域名解析失败 | 检查服务器URL、网络连接、DNS配置 |
| 1007900007 | 连接服务器失败 | 检查网络连接、服务器地址和端口、防火墙 |
| 1007900028 | 操作超时 | 增加超时时间配置，检查网络状况 |
| 1007900035 | SSL连接错误 | 检查TLS版本配置和加密套件 |
| 1007900201 | HTTP明文传输被拦截 | 配置network_config.json允许明文或使用HTTPS |
| 1007900993 | Session已关闭 | 重新创建Session |
| 1007900994 | Session数量达到上限(1024) | 关闭不需要的Session，及时调用session.close() |
| 13900002 | 文件不存在 | 检查文件路径是否正确 |

## 编译和修复问题

### 依赖声明

**ArkTS（oh-package.json5）**：
```json
{
  "dependencies": {
    "@kit.RemoteCommunicationKit": "4.1.0(11)+",
    "@kit.BasicServicesKit": "4.1.0(11)+",
    "@kit.CoreFileKit": "5.0.0(12)+",
    "@kit.ArkTS": "4.1.0(11)+",
    "@kit.NetworkKit": "5.0.0(12)+"
  }
}
```

**C++（CMakeLists.txt）**：
```cmake
target_include_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/include)
target_link_directories(entry PUBLIC ${HMOS_SDK_NATIVE}/sysroot/usr/lib/aarch64-linux-ohos)
target_link_libraries(entry PUBLIC librcp_c.so)
```

**权限配置（module.json5）**：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.INTERNET" },
      { "name": "ohos.permission.GET_NETWORK_INFO" }
    ]
  }
}
```

### 环境要求

- HarmonyOS API版本：ArkTS最低4.1.0(11)，C++最低5.0.0(12)
- 设备类型：Phone、2in1、Tablet、Wearable（4.1.0+）、TV（5.1.1+）、Car（6.1.0+）
- C++目标架构：aarch64-linux-ohos
- DevEco Studio：3.1+

### 常见编译问题

**问题1：导入模块失败** - 确保SDK版本>=4.1.0(11)，在oh-package.json5中添加依赖，运行ohpm install

**问题2：C++找不到头文件** - 确认HMOS_SDK_NATIVE环境变量已配置，检查target_include_directories路径

**问题3：C++链接librcp_c.so失败** - 检查target_link_directories路径，确认库文件存在于SDK目录

**问题4：Session创建失败(1007900994)** - 关闭不必要的session实例，及时调用session.close()，确保不超过1024个

**问题5：权限不足** - 在module.json5的requestPermissions中添加ohos.permission.INTERNET权限

**问题6：HTTP明文传输被拦截(1007900201)** - 配置network_config.json允许HTTP明文，或改用HTTPS协议

**问题7：'response.body' is possibly 'undefined'（ArkTS严格模式报错）** - `rcp.Response.body` 类型为 `ArrayBuffer | undefined`，在 ArkTS strictMode 下直接访问 `response.body.byteLength` 会编译报错。必须先用局部变量保存并做空值守卫：
```typescript
const body: ArrayBuffer | undefined = response.body;
const len: number = body ? body.byteLength : 0;
```
切勿直接写 `response.body.byteLength`。`JSON.stringify(response.body)` 不会报错但会输出 `undefined`，建议同样先判空。

**问题8：An expression of type 'void' cannot be tested for truthiness（BusinessError.data）** - `BusinessError.data` 在当前 SDK 中类型为 `void`，不能使用空值合并运算符 `err.data ?? err.message`，会编译报错。应直接使用 `err.message`（继承自 Error 接口，类型为 string）获取错误描述：
```typescript
// 错误写法：err.data ?? err.message 会报错
// 正确写法：
const msg: string = err.message;
console.error('code=' + err.code + ', message=' + err.message);
```

**问题9：'getContext' has been deprecated 警告** - 在 `@Entry` 组件的 `aboutToAppear` 中使用 `getContext(this)` 会产生废弃警告。建议改用 `UIAbilityContext` 通过组件参数传递，或在 `aboutToAppear` 中通过 `getContext(this) as common.UIAbilityContext` 显式转型（此为警告，不影响编译）。

**问题10：ohos.permission.INTERNET 权限未声明** - 使用 `rcp.createSession`/`session.fetch` 等网络 API 时，ArkTS 检查器会提示需申请 `ohos.permission.INTERNET` 权限。必须在 `module.json5` 的 `requestPermissions` 中声明该权限，否则编译期产生大量警告且运行时请求失败（错误码 201）。

## 常见问题与解决方法

### Q1：Session创建后没有及时关闭导致资源泄漏

**原因**：Session数量有限（最大1024），不及时关闭会占用资源
**解决方法**：
- 在请求完成后调用session.close()
- 使用try-finally确保session关闭
- C++中按顺序清理：先cancel，再close session，最后destroy request

### Q2：如何选择流式传输方式？

**原因**：两种流式方式各有适用场景
**解决方法**：
- 基于缓冲区的同步队列（NetworkInputQueue/OutputQueue）：适用于实时数据流、数据分片明确的场景
- 基于回调函数的流（uploadFromStream/downloadToStream）：适用于文件上传下载、需要自定义流处理的场景
- 对于大文件（>50MB），使用downloadToFile直接下载到文件避免内存溢出

### Q3：请求频繁超时怎么办？

**原因**：网络不稳定、服务器响应慢、超时设置过短
**解决方法**：
- 增加超时时间（connectMs和transferMs）
- 实现重试机制：可重试错误包括1007900006、1007900007、1007900028、1007900035；不可重试：1007900003、1007900994、401
- 使用降级方案：尝试不同超时配置

### Q4：如何判断服务器是否支持Range请求（断点续传）？

**原因**：不是所有服务器都支持HTTP Range请求头
**解决方法**：先发送小范围请求（from:0, to:1），检查响应状态码是否为206 Partial Content且响应头包含Content-Range字段。如果状态码为200且无Content-Range，改用完整下载。

### Q5：HTTPS证书校验失败怎么办？

**原因**：CA证书不匹配、自签名证书、证书过期
**解决方法**：使用系统默认证书（remoteValidation: 'system'），配置正确的CA证书。测试环境可使用'skip'跳过（不推荐生产环境）。证书锁定失败时重新计算公钥SHA256哈希值。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed | timeout | error",
  "statusCode": 200,
  "headers": { "Content-Type": "application/json" },
  "body": "响应体数据",
  "errorCode": 0,
  "errorMessage": "",
  "apiUsed": ["rcp.createSession", "rcp.Request", "session.fetch", "session.close"],
  "sessionClosed": true,
  "requestDuration": 150
}
```

## 参考文档

- [ArkTS API参考 - rcp模块](references/remote-communication-rcp.md) - 完整ArkTS API定义（Session、Request、Response、各Configuration等）
- [ArkTS API错误码](references/api-error-code.md) - Remote Communication Kit错误码详细说明
- [C API参考 - RemoteCommunication](references/remote-communication-overview.md) - 完整C API结构体和函数定义
- [发送网络请求开发指南(ArkTS)](references/remote-communication-netsend-arkts.md) - fetch/get/post/put/head/delete使用方法
- [发送网络请求开发指南(C++)](references/remote-communication-netsend-c.md) - HMS_Rcp_FetchSync/Fetch使用方法
- [流式传输开发指南](references/remote-communication-syncstreamreq.md) - 基于缓冲区和回调的流式传输
- [拦截器定制能力开发指南](references/remote-communication-interceptconfig.md) - Interceptor接口和拦截器链
- [TransferConfiguration开发指南](references/remote-communication-customtranferconfig.md) - 超时重试传输配置
- [SecurityConfiguration开发指南](references/remote-communication-customsecurityconfig.md) - 证书校验和证书锁定
- [快速实现上传下载开发指南](references/remote-communication-file-transfer-guide.md) - downloadToFile/uploadFromFile

## 完整示例代码

- [基础HTTP请求示例(ArkTS)](assets/basic_http_request.ets) - GET/POST/PUT/HEAD/DELETE完整实现
- [同步GET请求示例(C++)](assets/example_sync_get.cpp) - HMS_Rcp_FetchSync完整流程
- [文件下载示例](assets/download-file-example.ets) - downloadToFile实现
- [流式上传队列示例](assets/network_input_queue_example.ets) - NetworkInputQueue实现
- [请求URL修改拦截器示例](assets/request-url-change-interceptor.ets) - Interceptor完整实现
- [断点续传下载示例](assets/resumable_download_example.ets) - TransferRange分段下载
- [DNS服务器配置示例](assets/custom_dns_server.ets) - 自定义DNS和降级方案
- [证书锁定示例](assets/certificate-pinning.ets) - SecurityConfiguration证书锁定
