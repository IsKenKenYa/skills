---
name: hmos-wallet-kit-carkey
description: 实现Wallet Kit数字车钥匙的云侧接入配置、端侧开通激活和ICCE蓝牙远程车控，覆盖服务参数配置、管理台地址配置、UI设计规范、车钥匙查询检查初始化添加查看全流程、车控连接状态查询监听指令发送全流程；需HarmonyOS 5.0.0(12)及以上版本、已创建Wallet Kit服务并获取JWE数据、蓝牙权限授权；适用于车主APP开通数字车钥匙并远程控制车辆开门锁门等场景
---

# 数字车钥匙全流程开发技能

## 功能描述

本技能提供Wallet Kit ICCE数字车钥匙的完整开发能力，涵盖三大子功能：

- **云侧开发准备**：配置Wallet Kit服务云侧接入参数、车钥匙管理台地址和UI设计规范，为端侧开发奠定基础
- **钥匙开通**：车主APP通过ArkTS API实现数字车钥匙的查询、检查、初始化、添加、查看完整开通激活流程
- **车控**：车主APP通过ICCE蓝牙协议远程控制车辆开门、锁门等操作，支持连接状态查询、主动连接、监听注册、指令发送、取消监听

整体交互流程包括：云侧配置 -> 钥匙开通（查询->检查->初始化->设备信息->服务器准备JWE->添加->激活->查看） -> 车控（查询连接->主动连接->注册监听->发送指令->取消监听）。

## 使用场景

### 触发词
- "数字车钥匙" / "Wallet Kit车钥匙" / "ICCE车钥匙"
- "云侧开发准备" / "配置Wallet Kit云侧服务" / "车钥匙管理台地址配置"
- "开通车钥匙" / "添加车钥匙" / "查询车钥匙" / "初始化钱包环境"
- "车控" / "远程控制车辆" / "车辆开门" / "车辆锁门" / "发送车控指令"

### 能做
- 配置Wallet Kit服务基本信息（服务类型、服务号、回调地址、用户公钥等）
- 配置NFC参数和管理台地址（registrationsUrl、requestPersonalizeTokenUrl等）
- 提供UI设计规范指导（LOGO尺寸、卡面图片尺寸、直角无白边等）
- 查询当前设备车钥匙开通情况、检查设备是否支持添加车钥匙
- 初始化钱包开通环境、查询设备类型和能力信息
- 添加车钥匙到钱包应用并激活、跳转钱包查看车钥匙详情页
- 查询车控蓝牙连接状态、主动创建蓝牙连接
- 注册/取消监听接收华为钱包发送的车控消息
- 发送车控指令（开门、锁门等）

### 绝不做
- 不替代华为开发者控制台的实际配置操作（云侧配置仅为指导）
- 不直接调用REST API进行车钥匙卡片申请（需通过车主服务器完成）
- 不处理未开通数字车钥匙的车控请求
- 不绕过蓝牙安全认证机制直接操作车辆硬件
- 不处理儿童账号或当前国家/地区不支持的场景
- 不在日志中输出完整的JWE数据和用户设备ID

### 补充
- 车钥匙开通需要先在华为AGC网站创建Wallet Kit服务并获取服务号
- 车钥匙卡片申请和JWE数据生成需要车主服务器完成
- 开通流程涉及多个步骤，建议按顺序执行
- 车控必须先完成数字车钥匙开通流程
- 卡片激活过程中钱包服务器需要和DK业务管理服务交互

## 调用规范和规则

### 输入约束
- **passType**：创建Wallet Kit服务时注册的服务号，格式hwpass.stdcarkey.xxx.xxx，总长度不超过32个英文小写字符
- **serialNumber**：申请钥匙卡片时定义的卡券唯一标识，长度16字节，只能是字母和数字（全大写）
- **targetDeviceType**：目标设备类型，取值为"phone"、"wear"或"all"
- **jweContent**：开卡签名数据包，必须由车主服务器生成，格式为JWE字符串
- **registerName**：注册监听的应用名称，一般为包名，同一passType下必须唯一
- **rkeCommand**：车控指令内容（如UNLOCK_DOOR、LOCK_DOOR）
- **encryptFlag**：加密指示位，取值0或1
- **directionFlag**：方向指示位，取值0或1
- 所有JSON参数必须使用JSON.stringify转换为字符串格式传入
- 回调地址必须使用HTTPS协议

### 执行约束
- 所有API调用均为异步Promise模式，不支持多线程调用，必须在主线程执行
- 蓝牙连接操作最大耗时30秒，发送车控指令间隔不低于500ms
- API调用失败时应根据错误码判断下一步操作
- 蓝牙连接需在距离车辆10米范围内
- 必须先检查钱包环境是否准备好，未准备好时调用initWalletEnvironment

### 内容约束
- 禁止使用eval、exec等高危函数
- 禁止硬编码敏感信息（passType、serialNumber等应从服务器获取）
- 禁止跳过错误处理直接执行下一步
- 禁止发送未授权的车控指令
- 禁止在未连接状态下发送车控指令
- 禁止使用HTTP协议的回调地址
- 禁止使用不符合命名规范的服务号

### 降级约束
- 网络失败：提示用户检查网络连接，支持离线查询已开通车钥匙
- 钱包App未安装：提示用户安装钱包应用，提供下载链接
- 环境未准备：调用initWalletEnvironment引导用户完成初始化
- 设备不支持：提示用户当前设备不支持数字车钥匙功能
- 卡片已存在：提示用户车钥匙已开通，引导查看详情页
- 蓝牙连接失败：提示用户靠近车辆并重试
- 权限未授权：引导用户到设置页面授权蓝牙权限
- 卡券不存在：提示用户先开通数字车钥匙

## 调用流程和步骤

### 子功能一：云侧开发准备

#### 步骤1：Wallet Kit服务云侧接入基本信息配置

**前置校验**：确认已完成Wallet Kit服务创建、已生成用户公钥、商户服务器已部署且支持HTTPS。

**参数配置清单**：

| 参数名称 | 参数值说明 | 示例 |
| --- | --- | --- |
| 服务类型 | 固定值：钥匙 | 钥匙 |
| 服务项目 | ICCE车钥匙 | ICCE车钥匙 |
| 服务名称 | xxx数字车钥匙服务 | 华为数字车钥匙服务 |
| 服务号 | hwpass.stdcarkey.xxx.xxx（总长度不超过32个英文小写字符） | hwpass.stdcarkey.huawei.demo |
| 接入方式 | 云端接入 | 云端接入 |
| 回调地址 | HTTPS地址，用于用户添加/删除卡券时回调通知 | https://merchant.example.com/v1/passes/nfccallback |
| 用户公钥 | 按创建Wallet Kit服务步骤5生成 | 公钥内容字符串 |

NFC参数：是否支持跨设备移动同步推荐"是"，是否开通NFC能力推荐"是"（支持蓝牙功能必须选是）。

**配置示例**：

```json
{
  "serviceConfig": {
    "serviceType": "钥匙",
    "serviceProject": "ICCE车钥匙",
    "serviceName": "华为数字车钥匙服务",
    "serviceNumber": "hwpass.stdcarkey.huawei.demo",
    "accessMode": "云端接入",
    "callbackUrl": "https://merchant.example.com/v1/passes/nfccallback",
    "userPublicKey": "-----BEGIN PUBLIC KEY-----\n...\n-----END PUBLIC KEY-----"
  },
  "nfcConfig": { "supportCrossDeviceSync": true, "enableNfcCapability": true }
}
```

#### 步骤2：配置车钥匙管理台地址和UI设计规范

在车钥匙开通激活阶段，钱包云服务器需要向DK业务管理服务请求数据，需将以下4个地址配置进钱包云服务器：

```json
{
  "managementAddresses": {
    "registrationsUrl": "https://商户服务器地址/v1/passes/registrations",
    "requestPersonalizeTokenUrl": "https://商户服务器地址/v1/passes/requestPersonalizeToken",
    "requestPersonalizeUrl": "https://商户服务器地址/v1/passes/requestPersonalize",
    "spNfcOperCallBackUrl": "https://商户服务器地址/v1/passes/nfccallback"
  }
}
```

**UI设计规范**：
- 车钥匙列表LOGO：64dp x 64dp
- 车钥匙详情LOGO：32dp x 32dp
- 车钥匙卡面图片：328dp x 205dp
- 所有图片直接提供直角，勿切圆角；深色模式下图片边框不要有白边

### 子功能二：钥匙开通

#### 步骤1：查询车钥匙开通情况与错误路由

调用queryPass检查当前设备车钥匙开通情况，根据错误码路由到后续步骤：

```typescript
import { common } from '@kit.AbilityKit';
import { walletPass } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';

@Entry
@Component
struct Index {
  private walletPassClient: walletPass.WalletPassClient =
    new walletPass.WalletPassClient(this.getUIContext().getHostContext() as common.UIAbilityContext);
  private passType: string = 'hwpass.stdcarkey.xxx.xxx';
  private serialNumber: string = 'XXXXXXXXXXXXXXXX';

  async queryPass() {
    let passStr = JSON.stringify({ passType: this.passType, serialNumber: this.serialNumber });
    this.walletPassClient.queryPass(passStr).then((result: string) => {
      let passInfo = JSON.parse(result);
      if (passInfo.cardStatus === 0) { console.info('车钥匙已开通且可用'); }
    }).catch((err: BusinessError) => {
      if (err.code === 1010220501) { this.canAddPass(); }           // 卡券不存在 -> 检查设备支持
      else if (err.code === 1010200003) { this.initWalletEnvironment(); } // 环境未准备 -> 初始化
      else if (err.code === 1010200001) { console.error('无权限访问Wallet APIs'); }
      else if (err.code === 1010200010) { console.error('网络连接错误'); }
    });
  }

  build() { Column() { Button('查询车钥匙').onClick(() => this.queryPass()) } }
}
```

#### 步骤2：检查设备支持与环境初始化

当queryPass返回1010220501时调用canAddPass检查设备支持（result: 0=支持, 1=ROM过低, 2=钱包过低, 3=均过低）；
当返回1010200003时调用initWalletEnvironment初始化环境。

```typescript
async canAddPass() {
  let passStr = JSON.stringify({ passType: this.passType, targetDeviceType: 'phone' });
  this.walletPassClient.canAddPass(passStr).then((result: string) => {
    let checkInfo = JSON.parse(result);
    if (checkInfo.result === 0) { console.info('设备支持添加车钥匙'); this.queryPassDeviceInfo(); }
  }).catch((err: BusinessError) => {
    if (err.code === 1010200003) { this.initWalletEnvironment(); }
  });
}

async initWalletEnvironment() {
  let passStr = JSON.stringify({ targetDeviceType: 'phone' });
  this.walletPassClient.initWalletEnvironment(passStr).then(() => {
    console.info('钱包环境初始化完成');
  }).catch((err: BusinessError) => {
    if (err.code === 1010200005) { console.error('用户取消了操作'); }
    else if (err.code === 1010200011) { console.error('初始化环境失败'); }
  });
}
```

#### 步骤3：查询设备信息与添加车钥匙

调用queryPassDeviceInfo获取设备唯一标识（passDeviceId等），用于关联云侧卡券提升安全性。
车主服务器完成预置模板、申请钥匙卡片并生成JWE数据后，调用addPass开通车钥匙：

```typescript
async addPass() {
  let jweContent = '从车主服务器获取的JWE字符串';
  let passStr = JSON.stringify({ jweContent: jweContent });
  this.walletPassClient.addPass(passStr).then((result: string) => {
    let passInfo = JSON.parse(result);
    console.info(`开通成功: ${passInfo.passType}, ${passInfo.serialNumber}, ${passInfo.passDeviceId}`);
    this.viewPass();
  }).catch((err: BusinessError) => {
    switch (err.code) {
      case 1010220401: console.error('签名验证失败'); break;
      case 1010220402: console.error('数据解密失败'); break;
      case 1010220002: console.error('卡片已存在'); this.viewPass(); break;
      case 1010200009: console.error('芯片空间已满'); break;
      case 1010200005: console.error('用户取消了操作'); break;
      default: console.error(`其他错误: ${err.message}`);
    }
  });
}

async viewPass() {
  let passStr = JSON.stringify({ passType: this.passType, serialNumber: this.serialNumber });
  try {
    await this.walletPassClient.viewPass(passStr);
    console.info('已跳转钱包查看车钥匙详情');
  } catch (err) {
    let error = err as BusinessError;
    if (error.code === 1010200002) { console.error('钱包应用未找到'); }
  }
}
```

#### 步骤4：车主服务器准备（服务器端）

此步骤由车主服务器完成，包括预置模板、申请钥匙卡片、生成JWE数据，以及卡片激活阶段的设备认证、获取个人化Token、获取个人化数据。详细实现参考 [车主服务器示例](assets/carkey-server-example.java) 和 [卡片激活示例](assets/carkey-activation-example.java)。

### 子功能三：车控

#### 步骤1：查询连接状态与主动连接

调用queryICCEConnectionState判断蓝牙链路状态，未配对时调用startICCEConnection主动创建连接：

```typescript
import { common } from '@kit.AbilityKit';
import { walletPass } from '@kit.WalletKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { rpc } from '@kit.IPCKit';

class ICCECallBack extends rpc.RemoteObject {
  constructor() { super('ICCECallBack'); }
  async onRemoteMessageRequest(code: number, data: rpc.MessageSequence, reply: rpc.MessageSequence, option: rpc.MessageOption): Promise<boolean> {
    let codeInt = data.readInt();
    let dataStr = data.readString();
    console.info(`Received message: code=${codeInt}, data=${dataStr}`);
    reply.writeInt(0);
    return true;
  }
}

@Entry
@Component
struct CarKeyControlPage {
  private walletPassClient: walletPass.WalletPassClient = new walletPass.WalletPassClient(this.getUIContext().getHostContext() as common.UIAbilityContext);
  private callback: rpc.RemoteObject | null = null;
  private passType: string = 'hwpass.stdcarkey.xxx.xxx';
  private serialNumber: string = 'CARKEY1234567890';
  private registerName: string = 'com.example.carapp';

  async queryICCEConnectionState() {
    let passStr = JSON.stringify({ passType: this.passType, serialNumber: this.serialNumber });
    this.walletPassClient.queryICCEConnectionState(passStr).then((result: string) => {
      let resultObj = JSON.parse(result);
      let state = resultObj.connectionState;
      if (state === 0 || state === 10) { this.startICCEConnection(); } // 未配对 -> 主动连接
      else if (state === 2) { console.info('已连接'); }
    }).catch((err: BusinessError) => {
      console.error(`查询失败: ${err.code}, ${err.message}`);
    });
  }

  async startICCEConnection() {
    let passStr = JSON.stringify({ passType: this.passType, serialNumber: this.serialNumber });
    this.walletPassClient.startICCEConnection(passStr).then((result: string) => {
      let resultObj = JSON.parse(result);
      if (resultObj.result === 0) { this.registerICCEListener(); }
    }).catch((err: BusinessError) => {
      if (err.code === 1010221001) { console.error('连接失败,未获取配对码'); }
      else if (err.code === 1010200010) { console.error('网络连接错误'); }
    });
  }

  build() { Column() { Button('查询连接状态').onClick(() => this.queryICCEConnectionState()) } }
}
```

#### 步骤2：注册监听与发送车控指令

连接成功后注册监听接收车控消息，然后通过sendICCERKEMessage发送开门/锁门指令：

```typescript
  async registerICCEListener() {
    let passStr = JSON.stringify({ passType: this.passType, registerName: this.registerName });
    this.callback = new ICCECallBack();
    this.walletPassClient.registerICCEListener(passStr, this.callback).then((result: string) => {
      let resultObj = JSON.parse(result);
      if (resultObj.result === 0) { console.info('监听注册成功'); }
    }).catch((err: BusinessError) => {
      if (err.code === 1010221101) { console.error('注册失败,registerName重复'); }
    });
  }

  async sendICCERKEMessage(command: string) {
    let passStr = JSON.stringify({
      passType: this.passType, serialNumber: this.serialNumber,
      rkeCommand: command, encryptFlag: '0', directionFlag: '1'
    });
    this.walletPassClient.sendICCERKEMessage(passStr).then((result: string) => {
      let resultObj = JSON.parse(result);
      if (resultObj.result === 0) { console.info(`指令发送成功: ${command}`); }
    }).catch((err: BusinessError) => {
      if (err.code === 1010221301) { console.error('发送失败,连接失败'); }
      else if (err.code === 1010221302) { console.error('发送失败,认证失败'); }
      else if (err.code === 1010220006) { console.error('蓝牙权限未授权'); }
    });
  }

  async unregisterICCEListener() {
    let passStr = JSON.stringify({ passType: this.passType, registerName: this.registerName });
    this.walletPassClient.unregisterICCEListener(passStr).then(() => {
      this.callback = null;
      console.info('监听已取消');
    }).catch((err: BusinessError) => {
      if (err.code === 1010221201) { console.warn('监听可能已提前取消'); }
    });
  }
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误，必填参数未指定 | 检查passType、serialNumber等必填参数是否有效 |
| 1010200001 | 没有权限访问Wallet APIs | 确认已在AGC网站申请Wallet Kit服务权限 |
| 1010200002 | 钱包应用未找到 | 提示用户安装钱包应用，提供下载链接 |
| 1010200003 | 访问钱包的前置环境没有准备好 | 调用initWalletEnvironment初始化环境 |
| 1010200004 | 设备不支持此卡片 | 提示用户当前设备不支持数字车钥匙 |
| 1010200005 | 用户取消了操作 | 提示用户重新发起操作 |
| 1010200006 | 设备远程配对的穿戴无法连接/蓝牙权限未授权 | 检查穿戴设备连接状态/引导用户授权蓝牙权限 |
| 1010200009 | 芯片空间已满 | 提示用户删除其他卡片释放空间 |
| 1010200010 | 网络连接错误 | 检查网络连接后重试 |
| 1010200011 | 初始化环境失败 | 提示用户重新初始化或联系客服 |
| 1010200012 | 重复请求 | 避免短时间内重复调用同一接口 |
| 1010200013 | 内部错误 | 重试操作，如持续失败联系技术支持 |
| 1010200014 | Wallet APIs只能被设备拥有者调用 | 确认当前登录账号为设备所有者 |
| 1010200015 | 此卡片对儿童账号不可用 | 提示需使用成人账号 |
| 1010200016 | 此卡片对当前国家或地区不可用 | 提示当前地区不支持此功能 |
| 1010200017 | 钱包应用被用户关闭 | 提示用户重新打开钱包应用 |
| 1010220002 | 卡片已存在于指定设备中 | 提示车钥匙已开通，调用viewPass查看详情 |
| 1010220004 | 卡片不存在于指定设备中 | 需先开通车钥匙 |
| 1010220005 | 卡片数量已达上限 | 提示用户删除其他卡片 |
| 1010220401 | 签名验证失败 | 检查JWE数据是否正确生成 |
| 1010220402 | 数据解密失败 | 检查JWE数据格式是否正确 |
| 1010220403 | 实例ID不存在 | 检查serialNumber是否正确 |
| 1010220404 | 实例ID已使用 | 需使用新的serialNumber |
| 1010220501 | 查询卡券不存在 | 需先开通车钥匙，调用canAddPass检查支持 |
| 1010221001 | 连接失败,未获取配对码 | 重新尝试连接操作 |
| 1010221101 | 注册失败,registerName重复 | 使用唯一的registerName |
| 1010221201 | 监听可能已提前取消 | 检查监听状态，必要时重新注册 |
| 1010221301 | 发送失败,连接失败 | 确认蓝牙连接状态正常后再发送指令 |
| 1010221302 | 发送失败,认证失败 | 重新进行蓝牙认证流程 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.WalletKit": "^5.0.0",
    "@kit.AbilityKit": "^5.0.0",
    "@kit.BasicServicesKit": "^5.0.0",
    "@kit.IPCKit": "^5.0.0"
  }
}
```

### 环境要求
- HarmonyOS API版本：5.0.0(12)及以上
- 设备类型：支持NFC/BLE/UWB/SLE能力的手机/穿戴设备
- 已安装华为钱包应用（支持数字车钥匙功能）
- 已开通数字车钥匙服务（车控功能前置条件）
- 权限要求：需授予钱包访问权限、蓝牙权限
- 工程声明：车控功能需在 `entry/src/main/module.json5` 的 `requestPermissions` 中声明 `ohos.permission.ACCESS_BLUETOOTH`，并配置 `reason` 资源与 `usedScene`（abilities、when:"inuse"），否则发送车控指令时返回 1010200006 蓝牙权限未授权

### 常见编译问题

**问题1：导入模块失败**（Cannot find module '@kit.WalletKit'）
确保HarmonyOS API版本 >= 5.0.0(12)，Wallet Kit从该版本开始提供。

**问题2：WalletPassClient构造失败**（Cannot read property 'getHostContext' of undefined）
确保在UIAbilityContext可用时创建实例，使用`this.getUIContext().getHostContext()`。

**问题3：rpc.RemoteObject继承错误**
确保正确实现`onRemoteMessageRequest`方法，参数类型使用rpc.MessageSequence和rpc.MessageOption。方法体内 `data.readInt()`、`reply.writeInt()` 等IPC读写操作可能抛出异常，建议整体包裹 try-catch 并在异常分支 `reply.writeInt(-1); return false;`，避免触发"Function may throw exceptions. Special handling is required"静态告警。

**问题4：参数类型错误**（Mandatory parameters are left unspecified）
确保所有参数使用JSON.stringify转换为字符串格式传入，检查必填参数是否有效。

**问题5：JSON.parse结果属性访问报错**（Property 'xxx' does not exist on type 'Object'）
ArkTS严格模式下 `JSON.parse` 返回 `Object`，无法直接访问自定义属性。需为每个返回结果定义interface并通过 `as` 断言，例如：
```typescript
interface PassInfoResult { passType?: string; serialNumber?: string; passDeviceId?: string; cardStatus?: number; }
const passInfo = JSON.parse(result) as PassInfoResult;
if (passInfo.cardStatus === 0) { console.info('车钥匙已开通且可用'); }
```
同理 `canAddPass` 的 `{ result: number }`、`queryPassDeviceInfo` 的 `{ deviceType, passDeviceId, deviceModel, passCapabilityVersion, deviceCapabilities }`、`queryICCEConnectionState` 的 `{ connectionState, authState }`、`startICCEConnection`/`registerICCEListener`/`sendICCERKEMessage` 的 `{ result, connectionState?, reasonCode? }` 均需定义对应interface。

**问题6：catch子句变量无法访问code/message**（Property 'code' does not exist on type 'unknown'）
ArkTS严格模式下 try-catch 的 `err` 为 `unknown`，需先断言为 `BusinessError` 再使用：`const error = err as BusinessError;` 然后访问 `error.code`、`error.message`。

**问题7：自定义组件private成员无法通过构造函数初始化**（Property 'xxx' is private and can not be initialized through the component constructor）
ArkUI中通过 `ComponentName({ param: value })` 方式传递的参数不能声明为 `private`，需使用普通成员变量或状态装饰器（@State/@Prop/@Link）；`private` 仅用于组件内部不对外暴露的状态。

**问题8：WalletPassClient字段初始化时机**
`new walletPass.WalletPassClient(this.getUIContext().getHostContext() as common.UIAbilityContext)` 作为 `@Component` 字段初始化器可用，但需确保页面已挂载到 UIAbility；若在 aboutToAppear 之前使用出现上下文为空，可改为在方法内按需创建并缓存实例。

## 常见问题与解决方法

### Q1：调用API时返回1010200003错误
**原因**：钱包环境未准备好（未登录账号或未同意协议）。
**解决方法**：调用initWalletEnvironment接口初始化环境，引导用户跳转钱包App完成应用初始化，完成后再重新调用查询或添加接口。

### Q2：调用addPass时返回1010220401签名验证失败
**原因**：JWE数据签名验证失败。
**解决方法**：检查车主服务器生成的私钥是否正确，确认创建Wallet Kit服务时生成的公钥私钥匹配，检查JWE数据生成流程是否正确。

### Q3：查询连接状态返回connectionState为0或10
**原因**：车钥匙蓝牙链路未建立或未配对。
**解决方法**：调用startICCEConnection主动创建连接，确保手机靠近车辆（10米范围内），确认车辆蓝牙模块已开启。

### Q4：发送车控指令失败
**原因**：连接状态异常、认证失败或权限不足。
**解决方法**：先查询连接状态确认已连接（connectionState=2），检查蓝牙权限是否已授权，确认车钥匙已成功开通和激活。

### Q5：监听注册失败提示registerName重复
**原因**：同一个passType下registerName必须唯一。
**解决方法**：使用应用包名作为registerName，在取消监听后重新注册，避免多次重复注册。

### Q6：车控指令发送成功但车辆未响应
**原因**：指令内容错误、车辆未识别或车辆系统异常。
**解决方法**：确认rkeCommand指令格式符合车辆厂商规范，检查车辆系统是否正常工作，联系车辆厂商确认指令协议。

### Q7：服务号命名有什么要求
**原因**：服务号用于唯一标识发卡机构。
**解决方法**：格式hwpass.stdcarkey.xxx.xxx，xxx可为公司/产品名称，只能包含英文小写字符，总长度不超过32个字符。

### Q8：如何确保车钥匙开通的安全性
**解决方法**：调用queryPassDeviceInfo获取设备唯一标识，在开卡过程中指定目标设备标识（passDeviceId），确保JWE数据由车主服务器安全生成，使用公钥私钥进行签名验证。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operation": "carkey_full_flow",
  "passType": "hwpass.stdcarkey.xxx.xxx",
  "serialNumber": "XXXXXXXXXXXXXXXX",
  "deviceType": "phone",
  "passDeviceId": "账号/设备联合标识符",
  "cardStatus": 0,
  "connectionState": "2",
  "message": "车钥匙开通并车控成功",
  "apiUsed": [
    "queryPass", "canAddPass", "initWalletEnvironment", "queryPassDeviceInfo",
    "addPass", "viewPass",
    "queryICCEConnectionState", "startICCEConnection",
    "registerICCEListener", "sendICCERKEMessage", "unregisterICCEListener"
  ]
}
```

## 参考文档

- [云侧开发准备原始文档](references/wallet-carkey-cloud.md)
- [车控开发指南](references/wallet-carkey-control-api-guide.md)
- [钥匙开通开发指南](references/wallet-carkey-operation.md)
- [ArkTS API参考 - walletPass](references/wallet-walletpass.md)
- [REST API参考 - 数字车钥匙接口](references/wallet-rest-api-carkey.md)
- [REST API参考 - 公共接口](references/wallet-rest-api-public.md)
- [创建Wallet Kit服务](references/wallet-preparations.md)
- [Wallet Kit错误码](references/wallet-error-code.md)

## 完整示例代码

- [云侧配置示例JSON](assets/config_example.json)
- [车钥匙开通完整示例](assets/carkey-operation-complete.ets)
- [车控完整示例](assets/carkey_control_complete.ets)
- [车控配置文件](assets/carkey_config.json)
- [ICCE监听回调示例](assets/icce_callback.ets)
- [车主服务器示例 - 预置模板和申请卡片](assets/carkey-server-example.java)
- [车主服务器示例 - 卡片激活](assets/carkey-activation-example.java)
