---
name: hmos-network-kit-socket-connection
description: 使用Network Kit的@ohos.net.socket模块进行TCP/UDP/Multicast/LocalSocket/TLS数据传输，覆盖客户端与服务端、单向与双向认证、TCP升级TLS场景，需ohos.permission.INTERNET权限，适用于自定义协议通信、进程间通信、加密传输场景
---

# 使用Socket访问网络技能

## 功能描述

本技能提供基于 HarmonyOS Network Kit 中 `@ohos.net.socket` 模块进行 Socket 数据传输的完整开发能力，支持以下协议与场景：

- **TCP/UDP Socket**：客户端通过 `TCPSocket`/`UDPSocket` 进行面向连接或无连接的数据传输
- **TCP Socket Server**：服务端通过 `TCPSocketServer` 监听并接收客户端连接
- **Multicast Socket**：基于 UDP 的多播通信，实现组内设备广播式通信
- **LocalSocket**：设备内进程间通信（IPC），无需网络，基于本地套接字文件
- **LocalSocket Server**：本地套接字服务端
- **TLS Socket**：基于 TLS 协议的加密数据传输，支持单向认证与双向认证
- **TLS Socket Server**：TLS 加密服务端
- **TCP 升级 TLS**：将已建立的 TCP 连接升级为 TLS 加密连接

所有 Socket 操作均需声明 `ohos.permission.INTERNET` 权限，建议在 Worker 或 TaskPool 线程中执行耗时网络操作以避免 UI 线程卡顿。

## 使用场景

### 触发词
- "Socket连接" / "使用Socket访问网络"
- "TCP通信" / "TCP客户端" / "TCP服务端"
- "UDP通信" / "UDP数据传输"
- "多播" / "Multicast" / "组播通信"
- "本地套接字" / "LocalSocket" / "进程间通信"
- "TLS加密" / "TLSSocket" / "加密传输"
- "TCP升级TLS" / "TCP转TLS"
- "Network Kit Socket"

### 能做
- 创建 TCP/UDP/Multicast/LocalSocket/TLS 客户端并进行数据收发
- 创建 TCP/LocalSocket/TLS 服务端并监听客户端连接
- 订阅与取消订阅 message/connect/close 等事件
- 实现 TLS 单向认证与双向认证加密通信
- 将已建立的 TCP 连接升级为 TLS 连接
- ArrayBuffer 与 string 之间的数据转换
- 基于 SocketRemoteInfo 获取对端地址、端口、协议族等信息

### 绝不做
- 不处理 WebSocket 通信（请使用 `@ohos.net.webSocket` 模块）
- 不处理 HTTP 请求（请使用 `@ohos.net.http` 模块）
- 不在 UI 主线程直接执行耗时 bind/connect/send 操作
- 不硬编码证书私钥等敏感信息到源码
- 不在应用退后台后假定 Socket 连接保持有效（需重新创建）

### 补充
- 应用退后台后 Socket 可能断开，回到前台发生通信失败时需匹配错误码并重新创建新的 Socket
- TLSSocket 需确保 `bind` 成功后再订阅事件并调用 `connect`
- LocalSocket 的套接字文件路径需使用应用沙箱目录（`context.filesDir`）
- `TCPSocketServer.close()` 从 API version 20 开始支持
- `MulticastSocket`/`LocalSocket`/`LocalSocketServer` 从 API version 11 开始支持

## 调用规范和规则

### 输入约束
- IP 地址：合法的 IPv4/IPv6 地址，端口范围 0~65535
- 绑定端口：可指定或传 0 由系统随机分配
- 连接超时：`TCPConnectOptions.timeout` 单位为毫秒，默认 5000；`LocalConnectOptions.timeout` 默认 0，建议显式设置为 5000
- TLS 证书：`ca` 最多 1000 本证书；`cert`/`key` 需配套使用（从 API 24 起 cert 支持数组）
- 多播地址：必须在 224.0.0.0 ~ 239.255.255.255 范围内
- 发送数据：`TCPSendOptions.data`/`UDPSendOptions.data` 支持 string 或 ArrayBuffer
- Multicast TTL：0~255，默认 1

### 执行约束
- 耗时操作（bind/connect/send）须在 Worker 或 TaskPool 线程执行
- 事件订阅须在对应生命周期内取消（`off`），避免内存泄漏
- 连接关闭后不得继续调用 send/getState 等接口（会返回 2301009/2301032/2301108）
- TLS 双向认证须同时提供 `key` 和 `cert`，否则进入单向认证模式
- TCP 升级 TLS 须在 TCP `connect` 成功后再调用 `constructTLSSocketInstance(tcpSocket)`

### 内容约束
- 禁止使用 eval/exec 等高危函数
- 禁止硬编码证书私钥、密码等敏感信息，应从安全存储读取
- 禁止遍历本地高权限路径
- 证书内容须做脱敏处理

### 降级约束
- 网络失败（2301100/2301101/2301110/2301113）：判定为蜂窝/弱网原因，提示用户检查网络后重新建立连接
- 连接被重置（2301104）：判定为服务端主动断开，确认服务端状态后重连
- 连接超时（2301110/2301115/2303210）：降低超时阈值或提示网络质量不佳
- 权限不足（2301013/201）：检查 module.json5 中 `ohos.permission.INTERNET` 配置
- TLS 握手失败（2303501/2303505）：检查证书匹配性与网络状态，重新建立 TLS 连接
- 端口被占用（2301098/2303198）：更换端口或等待端口释放

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认 `module.json5` 中已声明 `ohos.permission.INTERNET` 权限（参考 [module-config.json5](assets/module-config.json5)）
2. 确认导入模块：`import { socket } from '@kit.NetworkKit';`
3. 获取 `UIAbilityContext`（LocalSocket 场景需要 `context.filesDir`），参见 [获取UIAbility上下文指南](references/uiability-usage-guide.md)
4. 准备证书材料（TLS 场景）：CA 证书、客户端证书、私钥

**参数准备**：
```typescript
import { socket } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const bindAddr: socket.NetAddress = { address: '192.168.1.100', port: 1234 };
const connectOptions: socket.TCPConnectOptions = {
  address: { address: '192.168.1.200', port: 5678 },
  timeout: 6000
};
```

### 步骤2：调用API（TCP客户端为例）

```typescript
let tcpClient: socket.TCPSocket = socket.constructTCPSocketInstance();

tcpClient.on('message', (value: socket.SocketMessageInfo) => {
  const dataView = new DataView(value.message);
  let str = '';
  for (let i = 0; i < dataView.byteLength; i++) {
    str += String.fromCharCode(dataView.getUint8(i));
  }
  hilog.info(0x0000, 'testTag', `received: ${str}`);
});
tcpClient.on('connect', () => hilog.info(0x0000, 'testTag', 'connected'));
tcpClient.on('close', () => hilog.info(0x0000, 'testTag', 'closed'));

tcpClient.bind(bindAddr, (err: BusinessError) => {
  if (err) {
    hilog.error(0x0000, 'testTag', `bind fail, code: ${err.code}`);
    return;
  }
  hilog.info(0x0000, 'testTag', 'bind success');
  tcpClient.connect(connectOptions).then(() => {
    hilog.info(0x0000, 'testTag', 'connect success');
    return tcpClient.send({ data: 'Hello Server' });
  }).then(() => {
    hilog.info(0x0000, 'testTag', 'send success');
  }).catch((e: BusinessError) => {
    hilog.error(0x0000, 'testTag', `failed, code: ${e.code}, msg: ${e.message}`);
  });
});
```

完整封装实现参见 [TCP客户端示例](assets/TcpSocketClient.ets)。

### 步骤3：错误处理

```typescript
try {
  await tcpClient.connect(connectOptions);
} catch (err) {
  const e = err as BusinessError;
  switch (e.code) {
    case 2301110:
      hilog.error(0x0000, 'testTag', '连接超时，请检查网络质量');
      break;
    case 2301104:
      hilog.error(0x0000, 'testTag', '连接被对端重置，服务端可能已断开');
      break;
    case 2301111:
      hilog.error(0x0000, 'testTag', '连接被拒绝，目标服务未启动');
      break;
    case 2301013:
    case 201:
      hilog.error(0x0000, 'testTag', '权限不足，请检查INTERNET权限配置');
      break;
    default:
      hilog.error(0x0000, 'testTag', `未知错误: ${e.code} ${e.message}`);
  }
}
```

### 步骤4：降级处理

```typescript
async function connectWithFallback(client: socket.TCPSocket, options: socket.TCPConnectOptions): Promise<boolean> {
  try {
    await client.connect(options);
    return true;
  } catch (err) {
    const e = err as BusinessError;
    if ([2301100, 2301101, 2301110, 2301113].includes(e.code)) {
      hilog.warn(0x0000, 'testTag', '网络不可用，等待网络恢复后重试');
      await new Promise(resolve => setTimeout(resolve, 3000));
      const newClient = socket.constructTCPSocketInstance();
      return connectWithFallback(newClient, options);
    }
    throw err;
  }
}
```

### 各场景调用流程索引

| 场景 | 核心API调用顺序 | 完整示例 |
|------|----------------|----------|
| TCP/UDP客户端 | constructTCPSocketInstance → on → bind → connect → send → close | [TcpSocketClient.ets](assets/TcpSocketClient.ets) |
| TCP服务端 | constructTCPSocketServerInstance → listen → on('connect') → client.on/send → close | [TcpSocketServer.ets](assets/TcpSocketServer.ets) |
| Multicast多播 | constructMulticastSocketInstance → on('message') → addMembership → send → dropMembership | [MulticastSocketExample.ets](assets/MulticastSocketExample.ets) |
| LocalSocket客户端 | constructLocalSocketInstance → on → connect → send → close | [LocalSocketClient.ets](assets/LocalSocketClient.ets) |
| LocalSocket服务端 | constructLocalSocketServerInstance → listen → on('connect') → connection.on/send → close | [LocalSocketServer.ets](assets/LocalSocketServer.ets) |
| TLS客户端（双向/单向） | constructTLSSocketInstance → bind → on → connect(TLSConnectOptions) → send → close | [TlsSocketClient.ets](assets/TlsSocketClient.ets) |
| TLS服务端 | constructTLSSocketServerInstance → listen(TLSConnectOptions) → on('connect') → client.on/send → close | [TlsSocketServer.ets](assets/TlsSocketServer.ets) |
| TCP升级TLS | constructTCPSocketInstance → bind → connect → constructTLSSocketInstance(tcpSocket) → connect → close | [TcpUpgradeTls.ets](assets/TcpUpgradeTls.ets) |

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 检查 module.json5 中 `ohos.permission.INTERNET` 权限声明 |
| 401 | 参数错误 | 检查 IP 地址、端口、Socket 选项取值是否合法 |
| 2300002 | 系统内部错误 | 检查内存空间，清理后重试或重启设备 |
| 2301009 | 错误文件描述符 | Socket 已关闭或未正确创建，重新创建 Socket 实例 |
| 2301011 | 操作将阻塞 | 等待 Socket 可写后重试，检查缓冲区状态 |
| 2301013 | 权限不足 | 配置 `ohos.permission.INTERNET`，通过日志关键词 "Permission denied" 定位 |
| 2301022 | 参数无效 | 检查 IP 地址、端口、Socket 选项格式 |
| 2301032 | 连接已断开仍发送数据 | 停止发送，重新建立连接后再发送 |
| 2301088 | 非套接字的套接字操作 | 检查 Socket 是否正确创建且未被关闭 |
| 2301098 | 网络地址已被使用 | 更换绑定的地址或端口，等待端口释放 |
| 2301099 | 不能分配请求的地址 | 检查绑定 IP 是否为本机地址，更换可用地址 |
| 2301100 | 网络已关闭 | 蜂窝/网络断开，检查网络连接状态后重连 |
| 2301101 | 网络不可达 | 蜂窝数据不可用，检查网络路由后重连 |
| 2301104 | 连接被对端重置 | 服务端主动断开，确认服务端状态后重连 |
| 2301108 | 连接已关闭仍发送数据 | 本地关闭后不再调用 send，检查代码流程 |
| 2301110 | 连接超时 | 弱网导致超时，检查网络质量后重连 |
| 2301111 | 连接被拒绝 | 目标服务未启动，确认服务端监听端口与防火墙 |
| 2301113 | 主机不可达 | 路由不可达，检查目标主机可达性 |
| 2301115 | 连接正在进行或失败 | 等待 connect 回调后再操作，或检查网络重连 |
| 2303207 | 套接字未连接 | 先建立连接再执行操作，检查连接状态 |
| 2303501 | SSL为空 | 确保 `TLSSocket.connect` 成功调用后再执行其他操作 |
| 2303504 | 查找x509时出错 | 检查本地 CA 根证书与服务器证书是否匹配 |
| 2303505 | TLS系统调用错误 | 检查网络连接状态，重新建立 TLS 连接 |
| 2303506 | 关闭TLS连接失败 | 尝试重新发起连接 |

完整错误码说明参见 [Socket错误码参考](references/socket-error-codes.md)。

## 编译和修复问题

### 依赖声明
- 导入模块：`import { socket } from '@kit.NetworkKit';`
- 错误类型：`import { BusinessError } from '@kit.BasicServicesKit';`
- 日志模块：`import { hilog } from '@kit.PerformanceAnalysisKit';`
- 上下文类型：`import { common } from '@kit.AbilityKit';`
- 权限配置：在 `module.json5` 的 `requestPermissions` 中声明 `ohos.permission.INTERNET`，参见 [module-config.json5](assets/module-config.json5)

### 环境要求
- DevEco Studio：支持 HarmonyOS API version 11+（MulticastSocket/LocalSocket）
- TCPSocketServer.close()：API version 20+
- TLS Protocol.TLSv13：API version 9+
- 系统能力：SystemCapability.Communication.NetStack

### 常见编译问题

**问题1：找不到 socket 模块**
```
Cannot find module '@kit.NetworkKit' or its corresponding type declarations.
```
**解决方法**：确认工程 `oh-package.json5` 与 SDK 版本支持 Network Kit，API version ≥ 11。

**问题2：权限未声明导致运行时 201/2301013**
```
Permission denied. (code 201 / 2301013)
```
**解决方法**：在 `module.json5` 添加 `requestPermissions` 中 `ohos.permission.INTERNET`，并配置 `usedScene`。

**问题3：TLSSocket 类型不匹配**
```
Type 'string' is not assignable to type 'Protocol'.
```
**解决方法**：使用枚举 `socket.Protocol.TLSv12` 而非字符串字面量；`protocols` 字段接受 `Protocol | Array<Protocol>`。

**问题4：SocketMessageInfo / SocketInfo 类型未导出**
**解决方法**：使用 `socket.SocketMessageInfo`（含 `message: ArrayBuffer` 与 `remoteInfo: socket.SocketRemoteInfo`），或在工程内定义辅助 class。

## 常见问题与解决方法

### Q1：应用退后台后再回前台，Socket通信失败
**原因**：应用退后台后系统可能回收 Socket 连接，回到前台后连接已失效。
**解决方法**：
- 捕获 send/connect 失败错误码（2301009/2301032/2301104）
- 关闭旧 Socket 实例
- 重新创建 TCPSocket/UDPSocket 并发起连接

### Q2：TLS 单向认证与双向认证如何区分
**原因**：`TLSSecureOptions` 中 `cert` 和 `key` 是否同时提供决定认证模式。
**解决方法**：
- 双向认证：同时设置 `key` + `cert` + `ca`
- 单向认证：仅设置 `ca`（不设置 key/cert），或显式设置 `isBidirectionalAuthentication = false`

### Q3：LocalSocket 路径无效
**原因**：本地套接字文件路径不在应用沙箱目录内。
**解决方法**：
- 使用 `context.filesDir + '/testSocket'` 作为路径
- 确保 `UIAbilityContext` 正确获取（参见 [uiability-usage-guide.md](references/uiability-usage-guide.md)）

### Q4：多播收不到自己发送的消息
**原因**：环回模式（loopback）默认开启，但被手动关闭。
**解决方法**：
- 调用 `multicast.setLoopbackMode(true)` 开启环回
- 确认已调用 `addMembership` 加入多播组
- 确认 TTL 设置合理（`setMulticastTTL`）

### Q5：bind 端口被占用
**原因**：端口处于 TIME_WAIT 状态或被其他 Socket 占用。
**解决方法**：
- 更换端口
- 使用端口 0 让系统随机分配
- 等待端口释放后重试

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "scenario": "tcp-client | tcp-server | multicast | local-client | local-server | tls-client | tls-server | tcp-upgrade-tls",
  "localAddress": "绑定的本地IP与端口",
  "remoteAddress": "对端IP与端口",
  "bytesSent": "已发送字节数",
  "bytesReceived": "已接收字节数",
  "apiUsed": [
    "socket.constructTCPSocketInstance",
    "socket.NetAddress",
    "TCPSocket.bind",
    "TCPSocket.connect",
    "TCPSocket.send",
    "TCPSocket.on",
    "TCPSocket.close"
  ]
}
```

## 参考文档

- [API开发指南：使用Socket访问网络](references/socket-connection-guide.md)
- [API参考说明：@ohos.net.socket (Socket连接)](references/ohos-net-socket-api.md)
- [Socket错误码说明](references/socket-error-codes.md)
- [获取UIAbility的上下文信息](references/uiability-usage-guide.md)

## 完整示例代码

- [TCP客户端示例](assets/TcpSocketClient.ets)
- [TCP服务端示例](assets/TcpSocketServer.ets)
- [Multicast多播示例](assets/MulticastSocketExample.ets)
- [LocalSocket客户端示例](assets/LocalSocketClient.ets)
- [LocalSocket服务端示例](assets/LocalSocketServer.ets)
- [TLS客户端示例（双向/单向认证）](assets/TlsSocketClient.ets)
- [TLS服务端示例](assets/TlsSocketServer.ets)
- [TCP升级TLS示例](assets/TcpUpgradeTls.ets)
- [module.json5权限配置示例](assets/module-config.json5)