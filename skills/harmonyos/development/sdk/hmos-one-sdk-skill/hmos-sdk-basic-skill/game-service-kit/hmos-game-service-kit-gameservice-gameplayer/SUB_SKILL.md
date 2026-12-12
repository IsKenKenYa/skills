---
name: hmos-game-service-kit-gameservice-gameplayer
description: 实现HarmonyOS网络游戏华为账号登录，包含初始化、联合登录、玩家信息核验、合规校验、角色上报等功能，支持HarmonyOS 5.0及以上系统，适用于网络游戏账号体系接入场景
---

# 使用华为账号登录技能

## 功能描述

本技能提供HarmonyOS网络游戏华为账号登录的完整实现方案。通过Game Service Kit（游戏服务）实现玩家身份认证、账号资产互通、实名认证、未成年人防沉迷等合规功能。支持HarmonyOS 5.0及以上游戏与HarmonyOS 4及以下游戏的账号数据互通，确保玩家在不同系统版本间的游戏体验一致性。

**核心功能**：
- 游戏服务初始化与隐私协议确认
- 华为账号联合登录与玩家标识获取
- 玩家信息服务端核验（防篡改）
- 实名认证与未成年人防沉迷合规校验
- 玩家角色信息上报
- 玩家账号切换事件监听

**适用场景**：网络游戏必须接入华为账号登录，实现账号资产互通和合规管控。

## 使用场景

### 触发词
- "华为账号登录"
- "游戏登录"
- "网络游戏登录"
- "玩家认证"
- "账号互通"
- "实名认证"
- "防沉迷"
- "gamePlayer"
- "unionLogin"
- "verifyLocalPlayer"

### 能做
- 实现华为账号快速登录，获取玩家标识gamePlayerId
- 实现HarmonyOS 5.0与HarmonyOS 4游戏账号资产互通
- 校验玩家实名认证状态和未成年人防沉迷合规性
- 上报玩家角色、区服信息到华为游戏服务器
- 监听玩家账号切换事件并自动处理登录状态
- 在服务端核验玩家信息防止gamePlayerId被篡改
- 支持游戏官方账号与华为账号联合登录

### 绝不做
- 不适用于单机游戏或无需账号系统的游戏
- 不处理非华为账号的登录逻辑（如第三方社交账号）
- 不替代游戏自身的账号管理系统
- 不处理支付相关功能（由IAP Kit实现）
- 不处理游戏内容审核或版号申请流程

### 补充
- 必须在AppGallery Connect配置APP ID和Client ID
- 必须配置签名证书指纹
- 需要申请版署实名认证并配置bizID
- 需要配置HarmonyOS 5.0与HarmonyOS 4游戏的APP ID映射关系
- Authorization Code有效期5分钟且仅能使用一次
- Access Token有效期60分钟，Refresh Token有效期180天

## 调用规范和规则

### 输入约束
- gamePlayerId：最大长度256个字符
- teamPlayerId：最大长度256个字符
- thirdOpenId：最大长度128个字符
- roleId：最大长度128个字符，无角色系统传"0"，不能传""或null
- roleName：最大长度128个字符，无角色系统传"default"，不能传""或null
- accountName：最大长度19个字符
- accountIdentifier：最大长度32个字符
- accountIcon：总和最大支持35KB（仅支持media目录下图片）
- serverId/serverName：最大长度128个字符

### 执行约束
- 必须在onWindowStageCreate生命周期页面加载成功后调用init
- 必须先调用init成功后再调用其他接口
- Authorization Code只能使用一次，不能复用
- 建议使用session缓存登录状态
- 玩家标识严格区分大小写（gamePlayerId=xxx与gamePlayerId=XXX是不同玩家）
- 使用TLS 1.2或以上版本协议调用REST API

### 内容约束
- 禁止使用eval、exec等高危函数
- 禁止硬编码Client ID、Client Secret等敏感信息
- 禁止跳过实名认证和防沉迷校验
- 禁止在代码中记录或传输用户敏感信息（如身份证号）
- 禁止修改或伪造gamePlayerId

### 降级约束
- 网络失败：提示用户检查网络并重试
- 实名认证取消：返回错误码1002000004，禁止进入游戏
- 未成年非游戏时间：返回错误码1002000006，强制退出游戏
- 账号未登录：引导用户登录华为账号（forceLogin=true）
- 玩家信息核验失败：强制退出游戏
- Authorization Code过期：重新获取Authorization Code

## 调用流程和步骤

### 步骤1：开发准备与配置

**前置配置**：
1. 在AppGallery Connect创建游戏类应用
2. 申请版署实名认证获取bizID并配置到AGC
3. 申请游戏备案
4. 生成签名证书并配置SHA256指纹到AGC
5. 获取APP ID和Client ID并配置到module.json5
6. 配置HarmonyOS 5.0与HarmonyOS 4游戏的APP ID映射关系

**module.json5配置示例**：
```typescript
"module": {
  "name": "entry",
  "type": "xxx",
  "description": "xxxx",
  "mainElement": "xxxx",
  "deviceTypes": [],
  "pages": "xxxx",
  "abilities": [],
  "metadata": [
    {
      "name": "client_id",
      "value": "xxxxxx" // 配置Client ID
    },
    {
      "name": "app_id",
      "value": "xxxxxx" // 配置APP ID
    }
  ],
  "requestPermissions": [
    {
      "name": "ohos.permission.INTERNET" // 网络权限
    }
  ]
}
```

### 步骤2：初始化Game Service Kit

**导入模块**：
```typescript
import { authentication } from '@kit.AccountKit';
import { gamePlayer } from '@kit.GameServiceKit';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Callback, BusinessError } from '@kit.BasicServicesKit';
import { window } from '@kit.ArkUI';
import { util } from '@kit.ArkTS';
```

**初始化代码**：
```typescript
export default class EntryAbility extends UIAbility {
  onWindowStageCreate(windowStage: window.WindowStage) {
    windowStage.loadContent('pages/index', (err, data) => {
      try {
        gamePlayer.init(this.context, () => {
          hilog.info(0x0000, 'testTag', 'Succeeded in initializing.');
        });
      } catch (error) {
        let err = error as BusinessError;
        hilog.error(0x0000, 'testTag', `Failed to init. Code: ${err.code}, message: ${err.message}`);
      }
    });
  }
}
```

**说明**：
- 初始化后会弹出华为隐私协议窗口
- 用户同意协议后才能继续执行
- 必须在页面加载成功后调用init

### 步骤3：注册玩家账号切换事件监听

**事件监听代码**：
```typescript
private onPlayerChangedEventCallback(result: gamePlayer.PlayerChangedResult) {
  if (result.event === gamePlayer.PlayerChangedEvent.SWITCH_GAME_ACCOUNT) {
    // 游戏号已切换，清理本地缓存
    this.clearLocalCache();
    // 重新调用unionLogin，showLoginDialog设置为true
    this.callUnionLogin(true);
  }
}

try {
  gamePlayer.on('playerChanged', this.onPlayerChangedEventCallback);
  hilog.info(0x0000, 'testTag', 'Succeeded in registering.');
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0000, 'testTag', `Failed to register. Code: ${err.code}, message: ${err.message}`);
}
```

**监听场景**：
- 用户在欢迎横幅中切换游戏账号
- 用户在设备上切换华为账号后游戏重启

### 步骤4：调用联合登录接口

**联合登录代码**：
```typescript
let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;

// 配置游戏官方账号信息（如无官包或无官方账号体系，请传空数组）
let thirdAccountInfo1: gamePlayer.ThirdAccountInfo = {
  'accountName': '游友账号登录', // 显示名称
  'accountIcon': $r('app.media.icon'), // 图标资源（总和≤35KB）
  'accountIdentifier': 'youyou_account', // 唯一标识符
  'isOnTop': true // 置顶显示
};

let request: gamePlayer.UnionLoginParam = {
  showLoginDialog: false, // false：优先使用上次选择；true：强制弹出面板
  thirdAccountInfos: [thirdAccountInfo1] // 空数组表示仅华为账号登录
};

try {
  gamePlayer.unionLogin(context, request).then((result: gamePlayer.UnionLoginResult) => {
    hilog.info(0x0000, 'testTag', `Succeeded in logging in: ${result?.accountName}`);
    // 获取玩家标识
    let gamePlayerId = result.localPlayer.gamePlayerId;
    // 处理登录结果
  }).catch((error: BusinessError) => {
    hilog.error(0x0000, 'testTag', `Failed to login. Code: ${error.code}, message: ${error.message}`);
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0000, 'testTag', `Failed to login. Code: ${err.code}, message: ${err.message}`);
}
```

**返回结果**：
- accountName："hw_account"（华为账号）或自定义账号名
- accountIdentifier："hw_account"或自定义标识符
- localPlayer.gamePlayerId：玩家标识（HarmonyOS 5.0）
- localPlayer.teamPlayerId：团队玩家标识（绑定场景）
- needBinding：是否需要绑定游戏官方账号

### 步骤5：获取Authorization Code并服务端核验

**客户端获取Authorization Code**：
```typescript
let loginRequest = new authentication.HuaweiIDProvider().createLoginWithHuaweiIDRequest();
loginRequest.state = util.generateRandomUUID(); // 防跨站攻击

let controller = new authentication.AuthenticationController(this.getUIContext()?.getHostContext());
controller.executeRequest(loginRequest, (err, data) => {
  if (err) {
    hilog.error(0x0000, 'testTag', `Failed to login. Code: ${err.code}, message: ${err.message}`);
    return;
  }
  
  let loginWithHuaweiIDResponse = data as authentication.LoginWithHuaweiIDResponse;
  let state = loginWithHuaweiIDResponse.state;
  if (state != undefined && loginRequest.state != state) {
    hilog.error(0x0000, 'testTag', 'Failed to login. State is different.');
    return;
  }
  
  let loginWithHuaweiIDCredential = loginWithHuaweiIDResponse.data!;
  let authorizationCode = loginWithHuaweiIDCredential.authorizationCode; // 有效期5分钟
  
  // 上传Authorization Code和gamePlayerId到开发者服务器进行核验
  this.uploadToServerForVerification(authorizationCode, gamePlayerId);
});
```

**服务端获取Access Token**（Java示例）：
```java
// 请求URL: https://oauth-login.cloud.huawei.com/oauth2/v3/token
// 请求方式: POST
// Content-Type: application/x-www-form-urlencoded

String url = "https://oauth-login.cloud.huawei.com/oauth2/v3/token";
Map<String, String> params = new HashMap<>();
params.put("grant_type", "authorization_code");
params.put("code", authorizationCode); // 从客户端获取
params.put("client_id", clientId); // AGC配置的Client ID
params.put("client_secret", clientSecret); // AGC配置的Client Secret

// 发送POST请求获取Access Token
String response = sendPostRequest(url, params);
JSONObject jsonObject = JSONObject.parseObject(response);
String accessToken = jsonObject.getString("access_token"); // 有效期60分钟
String refreshToken = jsonObject.getString("refresh_token"); // 有效期180天
```

**服务端获取玩家标识并核验**：
```java
// 请求URL: https://jos-open-api.cloud.huawei.com/gameservice/api/gbClientApi
// 请求方式: POST
// Content-Type: application/x-www-form-urlencoded

String url = "https://jos-open-api.cloud.huawei.com/gameservice/api/gbClientApi";
Map<String, String> params = new HashMap<>();
params.put("method", "external.hms.gs.getPlayerInfo");
params.put("accessToken", accessToken);

String response = sendPostRequest(url, params);
JSONObject result = JSONObject.parseObject(response);
int rtnCode = result.getInteger("rtnCode");

if (rtnCode == 0) {
  JSONObject acctInfo = result.getJSONObject("acctInfo");
  JSONObject gamePlayerAcct = acctInfo.getJSONObject("gamePlayerAcct");
  String serverGamePlayerId = gamePlayerAcct.getString("id"); // 服务端gamePlayerId
  
  // 核验客户端gamePlayerId与服务端gamePlayerId一致性
  if (serverGamePlayerId.equals(clientGamePlayerId)) {
    // 核验通过，允许进入游戏
  } else {
    // 核验失败，强制退出游戏
  }
} else {
  // 获取失败，处理错误
}
```

### 步骤6：合规校验

**合规校验代码**：
```typescript
let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;

// 华为账号登录时无需传入thirdUserInfo信息
let request: gamePlayer.ThirdUserInfo = {
  thirdOpenId: '', // 接入华为账号登录时传空字符串
  // 不传isRealName、isAdult、ageRange参数（华为账号合规校验由基础游戏服务实现）
};

try {
  gamePlayer.verifyLocalPlayer(context, request).then(() => {
    hilog.info(0x0000, 'testTag', 'Succeeded in verifying.');
    // 校验通过，允许进入游戏
  }).catch((error: BusinessError) => {
    hilog.error(0x0000, 'testTag', `Failed to verify. Code: ${error.code}, message: ${error.message}`);
    // 根据错误码处理
    if (error.code === 1002000004) {
      // 用户取消实名认证或未实名，禁止进入游戏
    } else if (error.code === 1002000006) {
      // 未成年且不在可游戏时间，强制退出游戏
    }
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0000, 'testTag', `Failed to verify. Code: ${err.code}, message: ${err.message}`);
}
```

**合规校验项**：
- 实名认证：未实名账号弹出实名认证窗口
- 未成年人防沉迷：仅在周五、周六、周日和法定节假日20-21时可游戏
- 未成年人支付限额：由IAP Kit实现（8周岁以下禁止付费，8-16周岁单次≤50元/月≤200元，16-18周岁单次≤100元/月≤400元）

### 步骤7：上报玩家角色信息

**角色上报代码**：
```typescript
let context = this.getUIContext()?.getHostContext() as common.UIAbilityContext;

let request: gamePlayer.GSKPlayerRole = {
  roleId: '123', // 无角色系统传"0"
  roleName: 'Jason', // 无角色系统传"default"
  serverId: '456',
  serverName: 'Zhangshan',
  gamePlayerId: '789', // 从unionLogin获取
  thirdOpenId: '' // 接入华为账号登录时不传该字段
};

try {
  gamePlayer.savePlayerRole(context, request).then(() => {
    hilog.info(0x0000, 'testTag', 'Succeeded in saving.');
  });
} catch (error) {
  let err = error as BusinessError;
  hilog.error(0x0000, 'testTag', `Failed to save. Code: ${err.code}, message: ${err.message}`);
}
```

**说明**：
- 玩家选择角色、区服后上报
- 用于后续基于角色维度的联运活动
- 无角色系统的游戏：roleId传"0"，roleName传"default"

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 1002000001 | 游戏内部通用错误 | 检查网络连接，稍后重试 |
| 1002000002 | 网络连接错误 | 检查网络状态，重新连接 |
| 1002000003 | 未查到华为账号信息 | 确认用户已登录华为账号，调用init后重试 |
| 1002000004 | 实名认证取消或未实名 | 用户取消实名认证或需要强制实名，禁止进入游戏 |
| 1002000005 | 服务地或注册地不支持 | 仅支持中国境内华为账号（港澳台除外） |
| 1002000006 | 未成年不在可游戏时间 | 周五/六/日及法定节假日20-21时以外禁止游戏 |
| 1002000008 | 华为账号在禁止名单中 | 账号被禁用，联系客服 |
| 1002000011 | 未同意隐私协议 | 用户未同意隐私协议，无法继续 |
| 1002000015 | 当前玩家信息无效 | 调用verifyLocalPlayer前未登录或账号切换，重新调用unionLogin |
| 1002000016 | 玩家取消联合登录 | 用户取消登录操作 |
| 1002000017 | 非法应用 | 检查应用签名和配置是否正确 |
| 401 | 参数错误 | 检查参数类型和格式是否正确 |
| 20152 | Authorization Code格式不正确 | 检查Code格式，确保未被篡改 |
| 20154 | Client ID不一致 | 获取Code时的Client ID必须与获取Token时一致 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.GameServiceKit": "5.0.0(12)",
    "@kit.AccountKit": "5.0.0(12)",
    "@kit.AbilityKit": "5.0.0(12)",
    "@kit.BasicServicesKit": "5.0.0(12)"
  }
}
```

### 环境要求
- HarmonyOS SDK：5.0.0(12)及以上
- DevEco Studio：5.0及以上版本
- 开发环境：Stage模型
- 运行环境：HarmonyOS 5.0及以上系统

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.GameServiceKit'
```
**解决方法**：
1. 确认HarmonyOS SDK版本≥5.0.0(12)
2. 在DevEco Studio中更新SDK
3. 检查项目配置文件中的SDK版本声明

**问题2：module.json5配置错误**
```
Error: Metadata configuration invalid
```
**解决方法**：
1. 检查client_id和app_id是否正确配置
2. 确认Client ID和APP ID从AGC正确获取
3. 检查metadata配置格式是否正确

**问题3：签名证书指纹未配置**
```
Error: 1002000017 Illegal application
```
**解决方法**：
1. 在AGC配置SHA256签名证书指纹
2. 确认调试证书和发布证书指纹都已配置
3. 检查证书是否正确生成

**问题4：init调用时机错误**
```
Error: Context not available
```
**解决方法**：
1. 确保在onWindowStageCreate中页面加载成功后调用init
2. 不要在onCreate或其他生命周期提前调用
3. 检查context是否正确传递

## 常见问题与解决方法

### Q1：Authorization Code过期或已使用
**原因**：Authorization Code有效期5分钟且只能使用一次
**解决方法**：
- 客户端每次登录时重新获取Authorization Code
- 服务端收到Code后立即使用，不要缓存或复用
- 如果Code过期，提示用户重新登录

### Q2：Access Token过期
**原因**：Access Token有效期60分钟
**解决方法**：
- 使用Refresh Token刷新Access Token（有效期180天）
- 监控Token过期时间，提前刷新
- 不要长期缓存Access Token

### Q3：玩家gamePlayerId核验失败
**原因**：客户端gamePlayerId被篡改或与服务端不一致
**解决方法**：
- 必须在服务端核验gamePlayerId
- 核验失败强制退出游戏
- 不要信任客户端传递的gamePlayerId

### Q4：未成年玩家无法进入游戏
**原因**：未成年人防沉迷限制（非规定时间）
**解决方法**：
- 周五、周六、周日及法定节假日20-21时可游戏
- 其他时间禁止未成年玩家登录
- 返回错误码1002000006，提示用户

### Q5：实名认证窗口弹出但用户取消
**原因**：用户未实名认证且取消实名认证窗口
**解决方法**：
- 返回错误码1002000004
- 禁止用户进入游戏
- 提示用户需要实名认证才能继续

### Q6：账号切换后登录状态异常
**原因**：用户切换华为账号或游戏账号
**解决方法**：
- 监听playerChanged事件
- 清理本地缓存和登录状态
- 重新调用unionLogin（showLoginDialog=true）

### Q7：APP ID映射关系配置错误
**原因**：HarmonyOS 5.0与HarmonyOS 4游戏映射关系配置不正确
**解决方法**：
- 检查HAP游戏和APK游戏映射关系
- 确认玩家标识类型选择正确（playerId/openId）
- 如使用unionId需勾选"使用了unionId"并调用转换ID接口

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "loginResult": {
    "accountName": "hw_account",
    "accountIdentifier": "hw_account",
    "gamePlayerId": "B7******5E",
    "teamPlayerId": "",
    "needBinding": false
  },
  "verificationResult": "passed",
  "complianceCheck": {
    "realNameVerified": true,
    "antiAddictionPassed": true,
    "ageRange": "adult"
  },
  "roleReported": {
    "roleId": "123",
    "roleName": "Jason",
    "serverId": "456"
  },
  "apiUsed": [
    "gamePlayer.init",
    "gamePlayer.on",
    "gamePlayer.unionLogin",
    "authentication.HuaweiIDProvider.createLoginWithHuaweiIDRequest",
    "authentication.AuthenticationController.executeRequest",
    "gamePlayer.verifyLocalPlayer",
    "gamePlayer.savePlayerRole"
  ]
}
```

## 参考文档

- [API开发指南](references/gameservice-gameplayer-huawei-guide.md)
- [gamePlayer API参考](references/gameservice-gameplayer.md)
- [获取玩家标识REST API](references/gameservice-getplayerinfo.md)
- [错误码参考](references/gameservice-error-code.md)

## 完整示例代码

- [ArkTS完整示例](assets/example-huawei-account-login.ets)
