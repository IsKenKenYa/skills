---
name: hmos-connectivity-kit-wlan
description: Wi-Fi扫描获取周围网络信息、STA模式建立Wi-Fi连接、P2P模式设备间点对点通信，需要WiFi开启状态和GET_WIFI_INFO权限，适用于网络发现、Wi-Fi连接和设备间直接通信场景
---

# WLAN开发技能

## 功能描述

本技能提供HarmonyOS WLAN三大核心开发能力，基于wifiManager模块实现：

- **Wi-Fi扫描**：获取周围可用Wi-Fi网络列表，提取SSID、BSSID、信号强度、加密方式等详细信息。支持主动扫描、PNO扫描和周期扫描三种模式。
- **STA模式**：设备作为站点接入无线局域网。支持查询Wi-Fi状态、添加/移除候选网络配置、连接指定网络、监听状态变化。
- **P2P模式**：两台STA设备直接建立TCP/IP连接，无需AP参与。支持创建/删除群组、发现设备、建立连接、获取群组IP。

## 使用场景

### 触发词
- "扫描Wi-Fi" / "搜索Wi-Fi" / "获取Wi-Fi列表"
- "连接Wi-Fi" / "查询Wi-Fi状态" / "Wi-Fi STA模式"
- "P2P连接" / "创建P2P群组" / "发现P2P设备"

### 能做
- 获取扫描到的所有Wi-Fi网络列表及详细信息
- 监听Wi-Fi扫描状态、开关状态、连接状态变更事件
- 添加/移除/查询候选网络配置，连接到候选网络
- 查询Wi-Fi连接信息和信号强度
- 创建/删除P2P群组（临时组或永久组），发现并连接P2P设备
- 获取P2P连接状态和群组IP地址

### 绝不做
- 不直接处理Socket通信的详细实现（P2P获取IP后路由到Socket技能）
- 不处理Wi-Fi热点创建功能（AP模式）
- 不修改系统级Wi-Fi配置（仅处理应用维度的候选网络配置）
- 不支持WEP加密类型的候选网络配置
- 不主动发起扫描操作（扫描接口已废弃，仅获取缓存结果）
- 不处理不满足权限要求或系统能力不支持的场景

### 补充
- 扫描结果为当前时间点前30秒内的缓存数据
- 前台应用2分钟内最多扫描4次，后台应用30分钟内最多扫描1次
- 候选网络配置属于应用维度，与系统网络配置相互隔离
- 永久组（netId=-2）下次连接不需要重新GO和WPS密钥协商；临时组（netId=-1）每次需重新协商
- 作为GO时不能主动发起P2P连接
- 从API version 10开始，scan接口已废弃，getScanInfoList为替代接口
- API版本差异：SDK 6.1.1(API 24)起，`P2pConnectState` 枚举成员为 `CONNECTED`（非 `P2P_CONNECTED`）；`WifiP2pDevice` 设备状态属性为 `deviceStatus`（非 `deviceState`）。低版本API请以实际SDK声明为准

## 调用规范和规则

### 输入约束
- Wi-Fi扫描：无需输入参数，直接获取缓存结果
- STA配置参数：
  - ssid：最大32字节，UTF-8编码
  - preSharedKey：最大64字节（OPEN类型为空串，PSK类型最小8字节）
  - bssid：格式如"00:11:22:33:44:55"
  - securityType：有效枚举值（0-9）
- P2P配置参数：
  - netId：-1（临时组）或-2（永久组）
  - passphrase：最小8个字符
  - groupName：非空字符串
  - goBand：0（自动）、1（2.4GHz）、2（5GHz）
- 信号强度参数：rssi通常范围-100到0，band为1（2.4GHz）或2（5GHz）

### 执行约束
- WiFi必须处于开启状态才能执行任何WLAN操作
- 应用必须在前台运行才能获取扫描结果
- P2P扫描建议不超过125秒，设备发现循环建议不超过10次
- 监听器必须在使用完成后及时取消注册，防止内存泄漏
- 必须先注册事件监听再执行连接操作

### 内容约束
- 禁止使用已废弃的API（scan、getScanResults等），使用getScanInfoList替代
- 禁止使用WEP加密类型的候选网络配置
- 禁止在没有权限的情况下尝试获取真实BSSID
- 必须校验Wi-Fi是否开启、权限是否获取、参数格式是否正确
- 必须正确处理空扫描结果和各类错误码

### 降级约束
- WiFi未开启：提示用户打开WiFi开关，P2P操作需提示开启Wi-Fi
- 无扫描结果：返回空数组，提示当前无可用网络
- 权限不足：使用随机BSSID或提示用户授予权限
- 系统能力不支持：明确告知用户设备不支持该功能
- 连接失败：提供重试机制或提示检查网络配置和设备状态

## 调用流程和步骤

### 一、Wi-Fi扫描

#### 步骤1：准备与权限配置

前置校验：检查应用是否在前台、验证WiFi是否已开启、检查ohos.permission.GET_WIFI_INFO权限。

权限配置（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.GET_WIFI_INFO" }
    ]
  }
}
```

#### 步骤2：注册扫描事件并获取结果

注册wifiScanStateChange事件监听，扫描成功后通过getScanInfoList获取缓存结果：
```typescript
import { wifiManager } from '@kit.ConnectivityKit';

let scanStateCallback = (result: number) => {
  if (result === 1) {
    console.info("Wi-Fi扫描成功");
    getWifiScanResults();
  } else {
    console.error("Wi-Fi扫描失败");
  }
};

try {
  wifiManager.on("wifiScanStateChange", scanStateCallback);
} catch (error) {
  console.error(`注册扫描事件失败: ${error.message}`);
}

function getWifiScanResults(): void {
  try {
    if (!wifiManager.isWifiActive()) {
      console.error("WiFi未开启");
      return;
    }
    let scanInfoList = wifiManager.getScanInfoList();
    console.info(`扫描到 ${scanInfoList.length} 个Wi-Fi网络`);
    for (let i = 0; i < scanInfoList.length; i++) {
      let info = scanInfoList[i];
      console.info(`SSID: ${info.ssid}, BSSID: ${info.bssid}, RSSI: ${info.rssi}, band: ${info.band}`);
    }
  } catch (error) {
    console.error(`获取扫描结果失败: ${error.message}`);
  }
}
```

业务退出时取消注册：
```typescript
wifiManager.off("wifiScanStateChange", scanStateCallback);
```

### 二、STA模式

#### 步骤1：监听Wi-Fi状态

注册wifiStateChange和wifiConnectionChange事件监听Wi-Fi开关和连接状态变化：
```typescript
import { wifiManager } from '@kit.ConnectivityKit';

let recvPowerNotifyFunc = (result: number) => {
  let stateMap = ['DISABLED', 'ENABLED', 'ENABLING', 'DISABLING'];
  console.info(`Wi-Fi state: ${stateMap[result] || 'UNKNOWN'}`);
};

try {
  wifiManager.on("wifiStateChange", recvPowerNotifyFunc);
  let isWifiActive = wifiManager.isWifiActive();
  console.info(`Wi-Fi enabled: ${isWifiActive}`);
} catch (error) {
  console.error(`Monitor failed: ${error.message}`);
}
```

#### 步骤2：添加候选配置并连接

配置WifiDeviceConfig，通过addCandidateConfig添加候选网络，再调用connectToCandidateConfig连接：
```typescript
import { wifiManager } from '@kit.ConnectivityKit';

let recvWifiConnectionChangeFunc = (result: number) => {
  console.info(`Connection state changed: ${result}`);
};

let config: wifiManager.WifiDeviceConfig = {
  ssid: "your_network_ssid",
  preSharedKey: "your_password",
  securityType: wifiManager.WifiSecurityType.WIFI_SEC_TYPE_PSK
};

try {
  wifiManager.on("wifiConnectionChange", recvWifiConnectionChangeFunc);
  wifiManager.addCandidateConfig(config).then(networkId => {
    console.info(`Config added, networkId: ${networkId}`);
    wifiManager.connectToCandidateConfig(networkId);
    if (wifiManager.isConnected()) {
      wifiManager.getLinkedInfo().then(data => {
        console.info(`Connected to: ${data.ssid}`);
        console.info(`Signal: ${wifiManager.getSignalLevel(data.rssi, data.band)}`);
      });
    }
  });
} catch (error) {
  console.error(`Connection failed: ${error.message}`);
} finally {
  wifiManager.off("wifiConnectionChange", recvWifiConnectionChangeFunc);
}
```

### 三、P2P模式

#### 步骤1：创建P2P群组

前置校验Wi-Fi是否开启，创建永久组需注册p2pPersistentGroupChange事件：
```typescript
import { wifiManager } from '@kit.ConnectivityKit';

async function createP2PGroup(): Promise<void> {
  try {
    if (!wifiManager.isWifiActive()) {
      console.error("Wi-Fi is not active, please enable Wi-Fi first");
      return;
    }
    let recvP2pPersistentGroupChangeFunc = () => {
      console.info("P2P persistent group change event received");
    };
    wifiManager.on("p2pPersistentGroupChange", recvP2pPersistentGroupChangeFunc);

    let config: wifiManager.WifiP2PConfig = {
      deviceAddress: "00:11:22:33:44:55",
      deviceAddressType: 1,
      netId: -2,
      passphrase: "12345678",
      groupName: "testGroup",
      goBand: 0
    };
    await wifiManager.createGroup(config);
    console.info("P2P group created successfully");
  } catch (error) {
    console.error(`Create group failed: ${JSON.stringify(error)}`);
  }
}
```

#### 步骤2：发现设备并建立连接

注册p2pPeerDeviceChange和p2pConnectionChange事件，发现目标设备后调用p2pConnect：
```typescript
import { wifiManager } from '@kit.ConnectivityKit';

async function discoverAndConnect(targetAddress: string): Promise<void> {
  let recvP2pConnectionChangeFunc = (result: wifiManager.WifiP2pLinkedInfo) => {
    wifiManager.getP2pLinkedInfo((err, data) => {
      if (!err && data.connectState === wifiManager.P2pConnectState.CONNECTED) {
        console.info("P2P connected");
        wifiManager.getCurrentGroup().then(group => {
          console.info(`Group owner IP: ${group.goIpAddress}`);
        });
      }
    });
  };

  let recvP2pPeerDeviceChangeFunc = (result: wifiManager.WifiP2pDevice[]) => {
    wifiManager.getP2pPeerDevices((err, data) => {
      if (err) return;
      for (let device of data) {
        if (device.deviceAddress === targetAddress) {
          let config: wifiManager.WifiP2PConfig = {
            deviceAddress: device.deviceAddress,
            deviceAddressType: 1,
            netId: -2,
            passphrase: "",
            groupName: "",
            goBand: 0
          };
          wifiManager.p2pConnect(config);
          break;
        }
      }
    });
  };

  wifiManager.on("p2pConnectionChange", recvP2pConnectionChangeFunc);
  wifiManager.on("p2pPeerDeviceChange", recvP2pPeerDeviceChangeFunc);
  wifiManager.startDiscoverDevices();

  setTimeout(() => {
    wifiManager.off("p2pConnectionChange", recvP2pConnectionChangeFunc);
    wifiManager.off("p2pPeerDeviceChange", recvP2pPeerDeviceChangeFunc);
  }, 125 * 1000);
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 201 | 权限被拒绝 | 检查并申请ohos.permission.GET_WIFI_INFO等权限 |
| 401 | 参数校验失败 | 检查ssid、preSharedKey长度和securityType有效性 |
| 801 | 系统能力不支持 | 设备不支持WiFi STA/P2P功能，提示用户 |
| 2501000 | STA内部异常 | 重新关闭及打开WiFi开关，或重启设备 |
| 2501001 | Wi-Fi STA未打开 | 使用enableWifi()开启Wi-Fi功能 |
| 2501003 | 服务打开失败 | 服务正在关闭，等待后重新执行打开操作 |
| 2501004 | 服务关闭失败 | 服务正在打开，等待后重新执行关闭操作 |
| 2501005 | 用户未响应连接请求 | 用户10s内未点击连接或取消，需用户同意 |
| 2501006 | 用户拒绝连接请求 | 用户点击取消，需用户同意 |
| 2801000 | P2P模块异常 | 重新关闭及打开WiFi开关，或重启设备 |
| 2801001 | Wi-Fi STA未打开（P2P） | 先使用enableWifi()开启Wi-Fi |

详细错误码参考：[WIFI错误码](references/errorcode-wifi.md)

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.ConnectivityKit": "系统Kit，无需额外安装"
  }
}
```

### 环境要求
- HarmonyOS API version 9及以上（getScanInfoList从API 10开始）
- 系统能力：SystemCapability.Communication.WiFi.STA / WiFi.P2P
- 开发环境：DevEco Studio 3.1及以上
- 推荐使用 SDK 6.1.1(API 24) 及以上版本编译，低版本API枚举/属性命名可能不同

### 构建环境配置
命令行使用 hvigorw 构建前需配置环境变量（DevEco Studio 内构建无需手动配置）：
```powershell
$env:DEVECO_HOME     = "<DevEco Studio 安装目录>"   # 如 D:\...\DevEco Studio
$env:DEVECO_SDK_HOME = "$env:DEVECO_HOME\sdk"
$env:HOS_SDK_HOME    = "$env:DEVECO_HOME\sdk"
# 1. 安装依赖
ohpm install
# 2. 构建 HAP（debug，不签名）
hvigorw --mode module -p product=default -p buildMode=debug --no-daemon assembleHap
```
构建产物路径：`entry/build/default/outputs/default/entry-default-unsigned.hap`。
未配置 signingConfigs 时仅生成未签名 HAP（构建仍成功），发布需在 `build-profile.json5` 中配置签名。

### 权限配置
在module.json5中声明权限：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.GET_WIFI_INFO" },
      { "name": "ohos.permission.SET_WIFI_INFO" }
    ]
  }
}
```
获取真实BSSID需额外申请ohos.permission.GET_WIFI_PEERS_MAC权限。
requestPermissions 中的 reason 字段需在 `resources/base/element/string.json` 中声明对应字符串资源，否则编译报错。

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.ConnectivityKit'
```
解决：确保HarmonyOS SDK版本 >= API 9，在DevEco Studio中同步项目，检查import语句：`import { wifiManager } from '@kit.ConnectivityKit';`

**问题2：权限不足（错误码201）**
解决：在module.json5的requestPermissions中添加ohos.permission.GET_WIFI_INFO和ohos.permission.SET_WIFI_INFO。

**问题3：系统能力不支持（错误码801）**
解决：检查设备是否支持SystemCapability.Communication.WiFi.STA/P2P，在代码中动态判断。

**问题4：API不存在**
```
wifiManager.getScanInfoList is not a function
```
解决：确认API版本 >= 10，scan/getScanResults已废弃，使用getScanInfoList替代。

**问题5：P2pConnectState 枚举名不存在（ArkTS: 10505001）**
```
Property 'P2P_CONNECTED' does not exist on type 'typeof P2pConnectState'. Did you mean 'CONNECTED'?
```
原因：旧文档/示例使用 `wifiManager.P2pConnectState.P2P_CONNECTED`，在 API 24(SDK 6.1.1) 及以上该枚举成员已重命名为 `CONNECTED`。
解决：使用 `wifiManager.P2pConnectState.CONNECTED` 判断连接状态：
```typescript
if (data.connectState === wifiManager.P2pConnectState.CONNECTED) { ... }
```

**问题6：WifiP2pDevice 属性名不存在（ArkTS: 10505001）**
```
Property 'deviceState' does not exist on type 'WifiP2pDevice'. Did you mean 'deviceStatus'?
```
原因：`WifiP2pDevice` 的设备状态属性在新版SDK中命名为 `deviceStatus`，而非 `deviceState`。
解决：使用 `device.deviceStatus` 获取设备状态，对应 P2pDeviceStatus 枚举（0=已连接/1=已邀请/2=可用/3=不可用）。

**问题7：requestPermissions reason 资源未定义**
```
Resource not found: $string:reason_xxx
```
解决：在 `entry/src/main/resources/base/element/string.json` 中补充 reason 引用的字符串资源。

## 常见问题与解决方法

### Q1：扫描结果为空怎么办？
原因：WiFi未开启、周围无可用网络、缓存过期（超30秒）、系统扫描被管控。
解决：检查WiFi状态、提示周围无网络、等待系统自动扫描周期后重试。

### Q2：如何获取真实的BSSID？
默认BSSID为随机设备地址。申请ohos.permission.GET_WIFI_PEERS_MAC权限后返回真实地址。注意此权限可能需系统应用授权。

### Q3：STA连接失败或超时怎么办？
原因：WiFi未使能、ssid/密码不匹配、信号弱、加密类型不匹配。
解决：用isWifiActive()检查状态、验证参数、用getSignalLevel()检查信号、确认securityType与热点匹配、增加重试机制。

### Q4：P2P连接总是失败怎么办？
原因：WiFi未开启、权限未获取、设备距离过远、目标设备不支持P2P。
解决：检查WiFi和权限、确认目标设备支持P2P、缩短设备间距离（建议10米内）、重启两台设备WiFi。

### Q5：如何获取P2P对端IP进行Socket通信？
确保P2P连接状态为 `P2pConnectState.CONNECTED`（注意：API 24起枚举成员名为 `CONNECTED`，非 `P2P_CONNECTED`），使用getCurrentGroup()获取群组信息，从WifiP2pGroupInfo中获取goIpAddress，参考Socket通信技能进行后续开发。

### Q6：永久组和临时组有什么区别？
永久组（netId=-2）：下次连接不需重新GO和WPS密钥协商，适合长期固定设备连接。临时组（netId=-1）：每次连接需重新协商，适合临时性连接。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "wifiState": "ENABLED",
  "scanResultCount": 10,
  "connected": true,
  "ssid": "connected_network_name",
  "signalLevel": 4,
  "rssi": -50,
  "p2pConnected": false,
  "groupOwnerIP": null,
  "apiUsed": [
    "wifiManager.isWifiActive",
    "wifiManager.getScanInfoList",
    "wifiManager.addCandidateConfig",
    "wifiManager.connectToCandidateConfig",
    "wifiManager.isConnected",
    "wifiManager.getLinkedInfo",
    "wifiManager.getSignalLevel",
    "wifiManager.on",
    "wifiManager.off"
  ],
  "permissions": [
    "ohos.permission.GET_WIFI_INFO",
    "ohos.permission.SET_WIFI_INFO"
  ]
}
```

## 参考文档

- [Wi-Fi扫描开发指南](references/scan-development-guide.md)
- [STA模式开发指南](references/sta-development-guide.md)
- [P2P模式开发指南](references/p2p-development-guide.md)
- [WLAN API参考](references/js-apis-wifimanager.md)
- [WIFI错误码](references/errorcode-wifi.md)
- [完整API参考](references/js-apis-wifimanager.md)
- [错误码详情](references/errorcode-wifi.md)

## 完整示例代码

### Wi-Fi扫描
- [ArkTS完整扫描示例](assets/wifi_scan_example.ets)
- [权限配置示例](assets/module.json5)

### STA模式
- [建立Wi-Fi连接示例](assets/wifi_connect.ets)
- [Wi-Fi状态监控示例](assets/wifi_state_monitor.ets)

### P2P模式
- [创建P2P群组示例](assets/p2p-create-group.ets)
- [建立P2P连接示例](assets/p2p-connect.ets)
- [完整P2P开发示例](assets/p2p-complete-example.ets)
