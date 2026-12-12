---
name: hmos-enterprise-space-kit-workspace-management
description: 管理HarmonyOS企业数字空间的工作空间全生命周期、显示属性配置、进程访问限制、空间事件订阅、企业账号认证和深度冻结豁免策略，基于EnterpriseSpaceKit的spaceManager模块，仅支持Stage模型且需企业空间已使能及相应权限，适用于企业设备管控、多空间数据隔离、域账号认证和企业数据安全场景
---

# 企业数字空间管理技能

## 功能描述

本技能提供HarmonyOS Enterprise Space Kit的完整空间管理能力，覆盖工作空间从创建到安全管控的全链路操作。通过`spaceManager`模块，企业可实现双空间特性管理、工作空间属性定制、系统服务进程访问限制、空间切换事件订阅、企业域账号认证以及深度冻结安全策略配置。

**六大核心子功能**：

| 子功能 | 关键API | 起始版本 |
|--------|---------|----------|
| 工作空间生命周期管理 | enableWorkspace / createWorkspace / queryWorkspace / removeWorkspace | 6.0.0(20) |
| 工作空间显示属性配置 | setWorkspaceInfo / setWorkspaceProfilePhoto / setWorkspaceLocalName / setWorkspaceStatusBarIcon / setWorkspacePolicy / getWorkspacePolicy | 6.0.0(20) |
| 进程访问限制 | setRestrictedAccessBackgroundUserdata / getRestrictedAccessBackgroundUserdataStatus / addRestrictedAccessBackgroundUserdataProcessList / deleteRestrictedAccessBackgroundUserdataProcessList / getRestrictedAccessBackgroundUserdataProcessList | 6.0.1(21) |
| 空间事件订阅 | subscribeEvent / unsubscribeEvent | 6.0.0(20) |
| 企业账号认证 | authenticate / getAccessToken | 6.1.0(23) |
| 深度冻结豁免应用 | setLockdownExemptionApps / getLockdownExemptionApps | 6.0.2(22) |

**技术特点**：
- 双空间架构：企业空间（受企业管控的通用办公空间）+ 个人空间（对外交流、开源开发）
- 工作空间ID从100开始递增，首个空间ID固定为100且不可删除
- 所有接口仅支持Stage模型，使用Promise或callback异步回调
- 需要企业空间已通过enableWorkspace使能后方可调用大部分API

## 使用场景

### 触发词
- "管理工作空间" / "创建工作空间" / "查询工作空间" / "删除工作空间"
- "使能双空间" / "企业空间管理" / "工作空间生命周期"
- "配置工作空间" / "设置企业空间信息" / "设置工作空间照片" / "配置状态栏图标"
- "设置工作空间策略" / "查询工作空间策略" / "深度冻结策略"
- "进程访问限制" / "后台用户数据访问管控" / "设置进程不可访问路径"
- "订阅空间事件" / "空间切换监听" / "取消订阅空间事件"
- "企业账号认证" / "获取企业应用令牌" / "AD认证" / "LDAP认证" / "IDaaS认证"
- "设置冻结豁免应用" / "查询豁免应用名单"

### 能做
- 使能/禁用设备双空间特性，创建管理员工作空间，查询/移除工作空间，查询设备双空间状态与空间类型
- 设置工作空间域账号信息、资料照片（Base64）、本地显示名称、状态栏图标（白/黑双主题）、深度冻结策略
- 设置系统服务进程对后台用户数据的访问管控，查询管控状态，增删查不可访问进程列表
- 订阅/取消订阅工作空间切换事件，在空间切换时接收通知并执行自定义业务逻辑
- 通过AD/LDAP/IDaaS域服务器实现企业账号认证，获取企业应用一次性访问令牌
- 设置和查询深度冻结豁免应用名单，使关键应用在深度冻结模式下后台正常运行

### 绝不做
- 不支持创建非ADMIN类型的工作空间（WorkspaceType仅支持ADMIN）
- 不支持删除首个工作空间（ID=100）或isAllowedToBeDeleted=false的空间
- 不支持在工作空间未使能时执行创建/查询/删除/配置操作
- 不支持跨设备管理工作空间，不提供工作空间数据迁移
- 不支持订阅EVENT_WORKSPACE_SWITCHED以外的事件类型
- 不处理超出['/data/service','/data/app','/storage','/mnt']范围的路径限制
- 不直接管理用户密码，不替代域服务器的认证逻辑
- 不在深度冻结模式关闭状态下设置豁免名单，不使用虚假应用ID

### 补充
- 所有接口仅在Stage模型下可用，FA模型不可用
- 资料照片格式为JSON字符串：`{"type":0,"defaultImg":"data:image/png;base64,..."}`
- 状态栏图标需同时提供white和black两个PixelMap，适配浅色/深色主题
- 策略设置目前仅支持lockdown（深度冻结），支持OFF(0)和EFFICIENT(1)两种模式
- 订阅ID需保存用于后续取消订阅，回调函数中必须检查error参数
- 企业账号认证需先通过osAccount.DomainServerConfigManager绑定域服务器获取serverConfigId
- credential参数为员工密码的ASCII码数组（Uint8Array），最小长度8字节
- 企业应用令牌为一次性授权码，可用于与域服务器直接交互

## 调用规范和规则

### 输入约束
- **工作空间ID**：正整数，从100开始递增，禁止硬编码（应通过queryWorkspace动态获取）
- **工作空间名称(localName)**：非空字符串，建议长度≤50字符
- **查询类型(QueryType)**：枚举值ALL(0)或NON_DELETABLE(1)
- **域信息(WorkspaceDomainInfo)**：domain为域名格式（如"xx.com"），workspaceName为非空账号名称
- **资料照片**：JSON字符串，type仅支持0，defaultImg为完整Base64数据URI
- **disallowPaths**：只能为['/data/service','/data/app','/storage','/mnt']的子集
- **processName**：系统实际服务进程名称，长度不超过256字符，不可随意指定
- **appIds**：真实存在的应用包名（如"com.example.app"），建议不超过50个
- **策略参数**：key仅支持"lockdown"，value为LockdownModePolicy枚举值
- **事件类型**：EventType数组，目前仅支持EVENT_WORKSPACE_SWITCHED或[0]

### 执行约束
- 使能工作空间必须在创建工作空间之前执行
- 删除工作空间前需确认isAllowedToBeDeleted=true
- API调用为异步操作，需使用Promise或callback处理返回结果
- 单个API调用建议不超过10秒，进程访问限制类建议间隔100ms以上
- 失败重试最多3次，每次间隔1秒（仅对1020400001系统服务异常重试）

### 内容约束
- 禁止硬编码工作空间ID、密码、clientId等敏感信息
- 禁止在日志中输出认证凭据和令牌内容
- 禁止使用eval、exec等高危函数，禁止非法路径注入
- 禁止跳过错误处理直接使用API返回结果
- 禁止在工作空间未使能时执行任何配置操作

### 降级约束
- **权限不足(201)**：提示申请权限并终止操作，不重试
- **企业空间未启用(1020400007)**：先调用enableWorkspace(true)使能后重试
- **系统服务异常(1020400001)**：延迟1秒重试，最多3次，失败后记录日志
- **参数错误(1020400002)**：校验参数类型和取值范围，提示用户修正，不重试
- **无效工作空间(1020400003)**：提示先调用queryWorkspace查询有效ID
- **会话断开(1020400006)**：重新建立连接后重新订阅空间事件

## 调用流程和步骤

### 步骤0：权限配置与模块导入

**在module.json5中声明权限**：
```json
{
  "module": {
    "requestPermissions": [
      { "name": "ohos.permission.ENTERPRISE_MANAGE_LOCAL_PUBLICSPACES" },
      { "name": "ohos.permission.MANAGE_LOCAL_WORKSPACES" },
      { "name": "ohos.permission.QUERY_LOCAL_WORKSPACES" },
      { "name": "ohos.permission.ENTERPRISE_WORKSPACES_EVENT_SUBSCRIBE" }
    ]
  }
}
```

**导入模块**：
```typescript
import { spaceManager } from '@kit.EnterpriseSpaceKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

### 子功能一：工作空间生命周期管理（6.0.0(20)+）

#### 步骤1：使能双空间并创建工作空间

使能操作必须在所有空间管理操作之前执行。首个工作空间ID固定为100，后续递增。

```typescript
async function enableAndCreateWorkspace(): Promise<void> {
  try {
    await spaceManager.enableWorkspace(true);
    console.info('Succeeded in enabling workspace');

    const localName: string = 'MyWorkspace';
    const workspaceType: spaceManager.WorkspaceType = spaceManager.WorkspaceType.ADMIN;
    const params: spaceManager.CreateWorkspaceParams = { shortName: 'MySpace' };
    const workspaceInfo: spaceManager.WorkspaceInfo =
      await spaceManager.createWorkspace(localName, workspaceType, params);
    console.info(`Created workspace. ID: ${workspaceInfo.workspaceId}`);
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Code: ${error.code}, message: ${error.message}`);
    throw error;
  }
}
```

#### 步骤2：查询、移除工作空间与状态查询

```typescript
async function queryAndRemoveWorkspace(): Promise<void> {
  try {
    const spaces: spaceManager.WorkspaceInfo[] =
      await spaceManager.queryWorkspace(spaceManager.QueryType.ALL);
    console.info(`Found ${spaces.length} workspace(s)`);

    const isEnabled: boolean = await spaceManager.isEnterpriseWorkspaceEnabled();
    const isEnterprise: boolean = await spaceManager.isEnterpriseWorkspace();
    console.info(`Enabled: ${isEnabled}, IsEnterprise: ${isEnterprise}`);

    const targetId = spaces.find(s => s.isAllowedToBeDeleted)?.workspaceId;
    if (targetId) {
      await spaceManager.removeWorkspace(targetId);
      console.info(`Removed workspace ${targetId}`);
    }
  } catch (err) {
    const error = err as BusinessError;
    console.error(`Code: ${error.code}, message: ${error.message}`);
  }
}
```

### 子功能二：工作空间显示属性配置（6.0.0(20)+）

#### 步骤3：设置域信息、资料照片与本地名称

```typescript
async function configureWorkspaceDisplay(workspaceId: number): Promise<void> {
  const domainInfo: spaceManager.WorkspaceDomainInfo = {
    domain: 'enterprise.example.com',
    workspaceName: 'EnterpriseWorkspace',
    accountId: 'user001',
    isAuthenticated: true,
    serverConfigId: 'server001',
    enterpriseWorkspaceName: '企业空间'
  };
  await spaceManager.setWorkspaceInfo(workspaceId, domainInfo);

  const photoBase64 = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ...';
  await spaceManager.setWorkspaceProfilePhoto(workspaceId, `{"type":0,"defaultImg":"${photoBase64}"}`);

  await spaceManager.setWorkspaceLocalName('我的企业空间', workspaceId);
  console.info('Workspace display configured');
}
```

#### 步骤4：设置状态栏图标与深度冻结策略

状态栏图标需从rawfile资源加载white和black两个PixelMap。策略key仅支持"lockdown"。

```typescript
async function setIconAndPolicy(workspaceId: number, context: Context): Promise<void> {
  const resourceMgr = context.resourceManager;
  const whiteFd = await resourceMgr.getRawFd('HuaweiWhite.jpg');
  const whitePm: image.PixelMap = await image.createImageSource(whiteFd).createPixelMap();
  const blackFd = await resourceMgr.getRawFd('HuaweiBlack.jpg');
  const blackPm: image.PixelMap = await image.createImageSource(blackFd).createPixelMap();

  await spaceManager.setWorkspaceStatusBarIcon({ white: whitePm, black: blackPm }, workspaceId);

  await spaceManager.setWorkspacePolicy('lockdown', spaceManager.LockdownModePolicy.EFFICIENT, workspaceId);
  const value: number = await spaceManager.getWorkspacePolicy('lockdown', workspaceId);
  console.info(`Lockdown policy: ${value}`);
}
```

### 子功能三：进程访问限制（6.0.1(21)+）

#### 步骤5：设置管控状态并管理进程访问限制列表

支持企业空间(ENTERPRISE)和个人空间(PERSONAL)两种用户类型。disallowPaths只能为允许路径的子集。

```typescript
async function manageProcessAccess(userData: spaceManager.UserDataEnum): Promise<void> {
  await spaceManager.setRestrictedAccessBackgroundUserdata(userData, true);
  const status: boolean = await spaceManager.getRestrictedAccessBackgroundUserdataStatus(userData);
  console.info(`Control status: ${status}`);

  const allowedPaths = ['/data/service', '/data/app', '/storage', '/mnt'];
  await spaceManager.addRestrictedAccessBackgroundUserdataProcessList(
    userData, 'testSa', ['/data/service', '/data/app']
  );

  const list: spaceManager.ProcessConfigInfo[] =
    await spaceManager.getRestrictedAccessBackgroundUserdataProcessList(userData);
  console.info(`Process count: ${list.length}`);

  await spaceManager.deleteRestrictedAccessBackgroundUserdataProcessList(userData, 'testSa');
}
```

### 子功能四：空间事件订阅（6.0.0(20)+）

#### 步骤6：订阅与取消订阅工作空间切换事件

使用callback异步回调，subscribeEvent返回订阅ID用于取消订阅。需先使能企业空间。

```typescript
let subscribeId: number = -1;

function subscribeWorkspaceSwitch(): void {
  const eventIds: spaceManager.EventType[] = [spaceManager.EventType.EVENT_WORKSPACE_SWITCHED];
  const callBack = (error: BusinessError, data: spaceManager.EventData) => {
    if (error) {
      console.error(`Callback error: ${error.code}, ${error.message}`);
      return;
    }
    console.info(`Switched to workspace: ${data.currentWorkspaceId}`);
  };
  try {
    subscribeId = spaceManager.subscribeEvent(eventIds, callBack);
    console.info(`Subscribed. ID: ${subscribeId}`);
  } catch (err) {
    console.error(`Subscribe failed: ${err.code}, ${err.message}`);
  }
}

function unsubscribeWorkspaceSwitch(): void {
  if (subscribeId === -1) return;
  try {
    spaceManager.unsubscribeEvent(subscribeId);
    console.info('Unsubscribed');
    subscribeId = -1;
  } catch (err) {
    console.error(`Unsubscribe failed: ${err.code}, ${err.message}`);
  }
}
```

### 子功能五：企业账号认证（6.1.0(23)+）

#### 步骤7：配置域服务器并认证获取令牌

需先通过osAccount.DomainServerConfigManager绑定域服务器（支持AD/LDAP/IDaaS），获取serverConfigId后调用authenticate。

```typescript
import { osAccount } from '@kit.BasicServicesKit';

async function authenticateAndGetToken(): Promise<void> {
  const serverConfig: Record<string, any> = {
    'authServerName': 'domainName',
    'parameters': { 'adConfig': { 'adDomain': 'domainName', 'authenMode': 'SASL' } }
  };
  await osAccount.DomainServerConfigManager.addServerConfig(serverConfig);
  const servers = await osAccount.DomainServerConfigManager.getAllServerConfigs();
  const serverConfigId = servers[servers.length - 1].id;

  const authInfo: spaceManager.WorkspaceDomainInfo = {
    domain: 'testDomain', workspaceName: 'testAccountName', serverConfigId
  };
  const credential = new Uint8Array([0, 0, 0, 0, 0, 0, 0, 0]);
  const authResult: spaceManager.AuthResult = await spaceManager.authenticate(authInfo, credential);
  console.info(`Auth result: ${JSON.stringify(authResult)}`);

  const token: Uint8Array = await spaceManager.getAccessToken({ 'clientId': 'test1' });
  console.info(`Access token obtained`);
}
```

### 子功能六：深度冻结豁免应用（6.0.2(22)+）

#### 步骤8：设置和查询深度冻结豁免名单

workspaceId可选，不传时使用调用者所在工作空间ID。豁免应用在深度冻结模式下后台可正常运行。

```typescript
async function manageLockdownExemption(workspaceId: number): Promise<void> {
  const appIds: string[] = ['com.example.app1', 'com.example.app2'];
  await spaceManager.setLockdownExemptionApps(appIds, workspaceId);

  const apps: string[] = await spaceManager.getLockdownExemptionApps(workspaceId);
  console.info(`Exemption apps: ${JSON.stringify(apps)}`);
}
```

### 步骤9：统一错误处理与降级重试

```typescript
function handleSpaceError(error: BusinessError): void {
  switch (error.code) {
    case 201:
      console.error('Permission denied. Apply for required permissions.');
      break;
    case 1020400001:
      console.error('System service exception. Retrying...');
      break;
    case 1020400002:
      console.error('Parameter error. Check input parameters.');
      break;
    case 1020400003:
      console.error('Invalid workspace. Query valid IDs first.');
      break;
    case 1020400006:
      console.error('Session disconnected. Re-subscribe events.');
      break;
    case 1020400007:
      console.error('Enterprise workspace not enabled. Call enableWorkspace first.');
      break;
    default:
      console.error(`Unknown: ${error.code}, ${error.message}`);
  }
}

async function retryOperation<T>(fn: () => Promise<T>, maxRetries = 3, delayMs = 1000): Promise<T> {
  let lastError: BusinessError | null = null;
  for (let i = 0; i < maxRetries; i++) {
    try {
      return await fn();
    } catch (err) {
      lastError = err as BusinessError;
      if (lastError.code === 1020400001 && i < maxRetries - 1) {
        console.warn(`Retry ${i + 1}/${maxRetries}...`);
        await new Promise(r => setTimeout(r, delayMs));
      } else {
        throw lastError;
      }
    }
  }
  throw lastError;
}
```

## 错误码说明

| 错误码 | 说明 | 解决方法 |
|--------|------|----------|
| 201 | 权限不足 | 在module.json5中申请ENTERPRISE_MANAGE_LOCAL_PUBLICSPACES/MANAGE_LOCAL_WORKSPACES/QUERY_LOCAL_WORKSPACES/ENTERPRISE_WORKSPACES_EVENT_SUBSCRIBE权限 |
| 1020400001 | 系统服务异常 | 延迟1秒重试，最多3次；持续失败提交工单 |
| 1020400002 | 参数错误 | 检查参数类型、格式和取值范围，修正后重新调用 |
| 1020400003 | 工作空间无效 | 确认workspaceId正确且存在，工作空间未重复创建 |
| 1020400005 | 配置未设置 | 先调用setWorkspacePolicy设置策略后再查询 |
| 1020400006 | 会话断开 | SA进程异常退出，重新订阅空间事件 |
| 1020400007 | 企业空间未启用 | 先调用enableWorkspace(true)使能企业空间 |

## 编译和修复问题

### 依赖声明
```json
{
  "dependencies": {
    "@kit.EnterpriseSpaceKit": "6.0.2(22)+",
    "@kit.BasicServicesKit": "6.0.2(22)+",
    "@kit.ImageKit": "6.0.0(20)+",
    "@kit.LocalizationKit": "6.0.0(20)+"
  }
}
```

### 环境要求
- HarmonyOS SDK：6.0.0(20)及以上（进程访问限制需6.0.1(21)+，深度冻结需6.0.2(22)+，认证需6.1.0(23)+）
- DevEco Studio：4.0及以上
- 运行环境：仅Stage模型，SystemCapability.EnterpriseSpace.ServiceManage

### 常见编译问题

**问题1：模块导入失败**
```
Error: Cannot find module '@kit.EnterpriseSpaceKit'
```
解决：确认SDK版本≥6.0.0(20)，在build-profile.json5配置正确SDK版本。

**问题2：权限未声明(201)**
解决：在module.json5的requestPermissions中声明权限，部分权限需系统应用签名。

**问题3：API版本不兼容**
```
Error: Property 'isEnterpriseWorkspaceEnabled' does not exist
```
解决：检查设备HarmonyOS版本是否支持，添加版本判断逻辑保护新API。

**问题4：PixelMap创建失败**
解决：确保资源文件存在于rawfile目录，图片格式为JPG/PNG。

## 常见问题与解决方法

### Q1：创建工作空间报错1020400007
**原因**：企业空间未使能。
**解决**：先调用`enableWorkspace(true)`使能，确认成功后再创建。

### Q2：删除工作空间失败
**原因**：工作空间不允许删除或不存在。
**解决**：查询isAllowedToBeDeleted属性，确认ID正确，首个工作空间(ID=100)不可删除。

### Q3：权限不足错误(201)
**解决**：在module.json5声明所需权限，确认应用签名类型匹配，部分权限仅系统应用可申请。

### Q4：disallowPaths参数不合法
**解决**：只能设置为['/data/service','/data/app','/storage','/mnt']的子集，不传则默认全部限制。

### Q5：订阅成功但未收到事件回调
**原因**：企业空间未启用、未实际发生空间切换、回调逻辑错误。
**解决**：先调用enableWorkspace(true)，手动切换工作空间触发事件，检查回调error和data处理。

### Q6：如何获取serverConfigId
**解决**：先调用`osAccount.DomainServerConfigManager.addServerConfig(serverConfig)`绑定域服务器，再调用`getAllServerConfigs()`提取server.id。

### Q7：设置豁免名单后立即查询为空
**原因**：API调用可能延迟或系统未及时更新状态。
**解决**：稍等后重新查询，确认深度冻结策略已启用且企业空间有效。

### Q8：资料照片格式要求
**解决**：构造JSON字符串`{"type":0,"defaultImg":"data:image/png;base64,..."}`，type仅支持0。

### Q9：状态栏图标为何需要两个
**解决**：系统状态栏有浅色/深色两种主题，white用于深色主题、black用于浅色主题，建议相同图标的不同颜色版本。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "operations": ["enableWorkspace", "createWorkspace", "setWorkspaceInfo", "setWorkspacePolicy", "setLockdownExemptionApps"],
  "workspaceInfo": {
    "workspaceId": 101,
    "localName": "MyWorkspace",
    "isActivated": false,
    "isAllowedToBeDeleted": true
  },
  "policyStatus": { "lockdown": "EFFICIENT" },
  "exemptionApps": ["com.example.app1", "com.example.app2"],
  "apiUsed": ["enableWorkspace", "createWorkspace", "setWorkspaceInfo", "setWorkspacePolicy", "getWorkspacePolicy", "setLockdownExemptionApps"],
  "errors": []
}
```

## 参考文档

- [spaceManager API参考](references/enterprisespace-spacemanager.md)：完整的spaceManager模块API说明，包含所有接口参数、返回值和错误码
- [企业账号认证开发指南](references/enterprisespace-workspace-authentication.md)：AD/LDAP/IDaaS域服务器配置和认证流程
- [ArkTS API错误码](references/enterprisespace-error-code.md)：本模块特有错误码详细说明和处理步骤

## 完整示例代码

- [工作空间生命周期管理示例](assets/workspace_lifecycle_example.ets)：使能、创建、查询、移除、状态查询完整流程
- [工作空间配置示例](assets/workspace_configuration_example.ets)：域信息、照片、名称、状态栏图标、策略配置
- [进程访问限制示例](assets/process_access_restriction_example.ets)：设置管控、查询状态、增删进程限制列表
- [空间事件订阅示例](assets/workspace_event_subscription_demo.ets)：订阅/取消订阅工作空间切换事件
- [企业账号认证示例](assets/enterprise-auth-example.ets)：AD/LDAP/IDaaS配置、认证、获取令牌
- [深度冻结豁免应用示例](assets/lockdown_exemption_apps_example.ets)：设置/查询豁免名单，含降级处理
- [权限配置示例](assets/module.json5.example)：module.json5权限声明完整配置
