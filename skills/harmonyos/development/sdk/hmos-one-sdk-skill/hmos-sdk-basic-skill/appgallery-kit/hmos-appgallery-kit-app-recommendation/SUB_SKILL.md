---
name: hmos-appgallery-kit-app-recommendation
description: 提供应用市场推荐服务能力，包含展示应用详情页(loadProduct/Deep Linking/App Linking)、添加元服务卡片至桌面(loadService)、应用内快捷方式添加/删除/查询(checkPinShortcutPermitted/requestNewPinShortcut/removePinShortcut/getPinShortcutInfos)，支持Phone/Tablet/PC/2in1/TV设备，仅支持Stage模型和真机调试，适用于应用推荐下载、元服务卡片管理、桌面快捷方式管理场景
---

# 应用市场推荐服务技能

## 功能描述

本技能提供AppGallery Kit应用市场推荐服务的完整能力，通过`productViewManager`模块实现应用详情页展示、元服务卡片加桌、桌面快捷方式的添加/删除/查询。所有接口均需在Stage模型下、真机环境中调用。

**子功能一览**：

| 子功能 | 核心接口 | 起始版本 |
|--------|---------|---------|
| 展示应用详情页 | loadProduct / Deep Linking / App Linking | 4.1.0(11) |
| 添加元服务卡片至桌面 | loadService | 4.1.0(11) |
| 添加桌面快捷方式 | checkPinShortcutPermitted + requestNewPinShortcut | 5.0.2(14) |
| 删除应用内快捷方式 | removePinShortcut | 6.1.1(24) |
| 查询应用内快捷方式 | getPinShortcutInfos | 6.1.1(24) |

## 使用场景

### 触发词
- "展示应用详情页"、"loadProduct"、"拉起应用市场"
- "添加元服务卡片至桌面"、"loadService"、"卡片加桌"
- "添加桌面快捷方式"、"pin shortcut"、"快捷方式加桌"
- "删除快捷方式"、"removePinShortcut"
- "查询快捷方式"、"getPinShortcutInfos"

### 能做
- 在应用内展示应用市场应用详情页，支持传递归因数据
- 通过Deep Linking或App Linking方式拉起应用市场详情页
- 加载元服务卡片加桌页面，接收加桌结果与卡片信息
- 校验并创建桌面快捷方式（静态资源/自定义资源两种方式）
- 删除当前应用已创建的桌面快捷方式（标准/静默两种模式）
- 查询当前应用已固定在桌面的快捷方式列表

### 绝不做
- 不支持模拟器运行（所有接口均需真机调试）
- 不支持FA模型（仅支持Stage模型）
- 不支持创建超过2个快捷方式（单应用上限）
- 不绕过用户确认强制加桌或删除快捷方式
- 不删除或操作其他应用的快捷方式
- 不处理应用安装完成后的业务逻辑

### 补充
- 设备支持：Phone、Tablet、PC/2in1；TV设备从6.0.2(22)版本开始支持（loadService和requestNewPinShortcut在TV上无响应）
- 系统能力：SystemCapability.AppGalleryService.Distribution.Recommendations
- 模拟器中调用会提示"无法获取内容，请点击屏幕重试"

## 调用规范和规则

### 输入约束
- **loadProduct**：bundleName必填（长度≤64字符），skExposure可选（归因数据，各字段有严格长度限制）
- **loadService**：uri必填，格式为`store://appgallery.huawei.com/oper/addhome?referrer=xxxx&id=xxxx&installType=xxxx&s=xxxx`
- **checkPinShortcutPermitted**：shortcutId长度≤63字节；静态方式需labelResName/iconResName与module.json5的shortcuts标签一致；自定义方式label≤255字符、foregroundIcon≤100KB且仅png/webp格式
- **requestNewPinShortcut**：tid必须来自checkPinShortcutPermitted的返回值且未过期
- **removePinShortcut**：shortcutId长度≤63字节，需为当前应用创建的快捷方式
- **getPinShortcutInfos**：无需输入参数

### 执行约束
- 所有接口仅支持主线程调用
- 必须在Stage模型下使用
- 必须在真机环境执行
- checkPinShortcutPermitted返回的tid有过期时间(expired)，过期需重新校验
- 快捷方式加桌成功后原tid失效，再次加桌需重新校验

### 降级约束
- 设备不支持：提示用户"当前设备不支持此功能"
- 模拟器环境：提示用户"请使用真机调试"
- 网络异常：提示用户检查网络连接
- tid过期：重新调用checkPinShortcutPermitted生成新tid
- 用户拒绝：提示用户已取消操作（错误码1006620007，属正常行为）

## 调用流程和步骤

### 通用导入

```typescript
import { productViewManager } from '@kit.AppGalleryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import type { common, Want } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
```

> 说明：所有接口均通过`this.getUIContext().getHostContext() as common.UIAbilityContext`获取上下文，并使用try-catch捕获异常。
> 回调接口中onAppear/onDisappear从5.0.2(14)版本开始支持。

### 子功能一：展示应用详情页

**方式1 - loadProduct接口（应用内推荐首选）**：

```typescript
@Entry
@Component
struct LoadProductView {
  build() {
    Button('拉起应用市场详情页')
      .onClick(() => {
        try {
          const uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
          const wantParam: Want = {
            parameters: {
              bundleName: 'com.huawei.hmsapp.books', // 必填：应用包名
              skExposure: { // 可选：归因数据
                adTechId: '20****e8', campaignId: '123456', destinationId: '10******',
                mmpIds: ['2f****5', '2f7***5'], serviceTag: '123***2', nonce: '123***2',
                timestamp: 1705536488, signature: 'MEQCIEQlmZ****'
              }
            }
          };
          const callback: productViewManager.ProductViewCallback = {
            onError: (error: BusinessError) => {
              hilog.error(0, 'TAG', `loadProduct onError: ${error.code}, ${error.message}`);
            },
            onAppear: () => { hilog.info(0, 'TAG', 'loadProduct onAppear.'); },
            onDisappear: () => { hilog.info(0, 'TAG', 'loadProduct onDisappear.'); }
          };
          productViewManager.loadProduct(uiContext, wantParam, callback);
        } catch (err) {
          hilog.error(0, 'TAG', `loadProduct failed: ${(err as BusinessError).code}`);
        }
      })
  }
}
```

**方式2 - Deep Linking（跨应用跳转）**：

```typescript
function startAppGalleryDetailAbility(context: common.UIAbilityContext, bundleName: string): void {
  const want: Want = {
    action: 'ohos.want.action.appdetail',
    uri: 'store://appgallery.huawei.com/app/detail?id=' + bundleName,
  };
  context.startAbility(want).catch((error: BusinessError) => {
    hilog.error(0x0001, 'TAG', `startAbility failed: ${error.code}`);
  });
}
```

**方式3 - App Linking（Web页面推荐首选）**：

```typescript
const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
const link = 'https://appgallery.huawei.com/app/detail?id=' + bundleName;
context.openLink(link, { appLinkingOnly: false })
  .catch((error: BusinessError) => { hilog.error(0x0001, 'TAG', `openLink failed: ${error.code}`); });
```

**降级处理建议**：loadProduct失败时可依次降级至Deep Linking、App Linking，最终提示用户手动搜索应用。

### 子功能二：添加元服务卡片至桌面

```typescript
@Entry
@Component
struct LoadServiceView {
  build() {
    Button('添加元服务卡片至桌面')
      .onClick(() => {
        try {
          const uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
          const wantParam: Want = {
            uri: 'store://appgallery.huawei.com/oper/addhome?referrer=xxxx&id=xxxx&installType=xxxx&s=xxxx'
          };
          const callback: productViewManager.ServiceViewCallback = {
            onReceive: (data: productViewManager.ServiceViewReceiveData) => {
              hilog.info(0x0001, 'TAG', `加桌结果: ${data.result}, 描述: ${data.msg}`);
              if (data.result === productViewManager.ReceiveDataResult.SUCCESS) {
                hilog.info(0x0001, 'TAG', `卡片信息: ${JSON.stringify(data.formInfo)}`);
              }
            },
            onError: (error: BusinessError) => {
              hilog.error(0x0001, 'TAG', `加载失败: ${error.code}, ${error.message}`);
            },
            onAppear: () => { hilog.info(0x0001, 'TAG', '加桌页面已打开'); },
            onDisappear: () => { hilog.info(0x0001, 'TAG', '加桌页面已关闭'); }
          };
          productViewManager.loadService(uiContext, wantParam, callback);
        } catch (err) {
          hilog.error(0x0001, 'TAG', `调用失败: ${(err as BusinessError).code}`);
        }
      })
  }
}
```

### 子功能三：添加桌面快捷方式

**流程**：先调用checkPinShortcutPermitted校验获取tid，用户点击后再调用requestNewPinShortcut创建。

> 重要：HarmonyOS 6.1.1(24) 的 module.json5 schema 校验器**不接受**模块级 `shortcuts` 标签（报错 `00303038 Schema validate failed ... property name must be valid`）。静态资源方式在运行时仍依赖 shortcuts 标签配置与 labelResName/iconResName 一致，但编译期该标签会被 schema 拒绝。两种应对策略：
> - 策略A（推荐用于演示/编译验证）：移除 module.json5 中的 `shortcuts` 标签，仅保留 API 调用代码；真机运行时静态校验会返回 1006620005，可据此提示开发者补充配置。
> - 策略B（真机可用）：若目标设备/系统版本支持 shortcuts 标签，按官方文档配置；否则改用"自定义资源方式"（传 label/foregroundIcon/backgroundIcon），无需 shortcuts 标签。

**步骤1 - 校验快捷方式（静态资源方式）**：

```typescript
const uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
const shortcutId = 'id_test1'; // 对应shortcuts标签中的shortcutId
const labelResName = 'shortcut'; // 对应shortcuts标签中的label资源索引名称
const iconResName = 'aa_icon'; // 对应shortcuts标签中的icon资源索引名称
const want: Want = {
  bundleName: 'com.example.appgallery.kit.demo',
  moduleName: 'entry', abilityName: 'EntryAbility',
  parameters: { testKey: 'testValue' }
};
productViewManager.checkPinShortcutPermitted(uiContext, shortcutId, want, labelResName, iconResName)
  .then((result: productViewManager.CheckShortcutResult) => {
    // 保存tid用于后续创建快捷方式
    const tid = result.tid; // 校验token
    const expired = result.expired; // 过期时间(ms)
    const code = result.code; // 0表示校验成功
    const limit = result.limit; // 允许添加数量
  }).catch((error: BusinessError) => {
    hilog.error(0x0001, 'TAG', `校验失败: ${error.code}, ${error.message}`);
  });
```

**自定义资源方式校验**（参数不同）：传入label(≤255字符)、foregroundIcon(沙箱路径,≤100KB)、backgroundIcon(空字符串)：
```typescript
productViewManager.checkPinShortcutPermitted(uiContext, shortcutId, want, label, foregroundIcon, backgroundIcon)
```

**步骤2 - 创建快捷方式**（用户点击添加按钮后调用）：

```typescript
const tid = checkShortcutResult.tid;
// 检查tid是否过期
if (Date.now() >= checkShortcutResult.expired) {
  // 需重新调用checkPinShortcutPermitted
  return;
}
productViewManager.requestNewPinShortcut(uiContext, tid)
  .then(() => {
    hilog.info(0x0001, 'TAG', '快捷方式创建成功');
    // 加桌成功后原tid失效，再次加桌需重新校验
  }).catch((error: BusinessError) => {
    hilog.error(0x0001, 'TAG', `创建失败: ${error.code}, ${error.message}`);
  });
```

### 子功能四：删除应用内快捷方式

```typescript
@Entry
@Component
struct RemoveShortcutView {
  private shortcutId: string = 'id_test1';
  build() {
    Button('删除快捷方式')
      .onClick(async () => {
        try {
          const uiContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
          await productViewManager.removePinShortcut(uiContext, this.shortcutId);
          hilog.info(0x0001, 'TAG', '快捷方式删除成功');
        } catch (error) {
          const err = error as BusinessError;
          if (err.code === 1006620007) {
            hilog.info(0x0001, 'TAG', '用户取消删除操作');
          } else {
            hilog.error(0x0001, 'TAG', `删除失败: ${err.code}, ${err.message}`);
          }
        }
      })
  }
}
```

### 子功能五：查询应用内快捷方式

```typescript
@Entry
@Component
struct GetShortcutInfosView {
  build() {
    Button('查询桌面快捷方式')
      .onClick(async () => {
        try {
          const result = await productViewManager.getPinShortcutInfos();
          hilog.info(0x0001, 'TAG', `查询成功，数量: ${result.length}`);
          for (const info of result) {
            hilog.info(0x0001, 'TAG', `快捷方式信息: ${JSON.stringify(info)}`);
          }
        } catch (error) {
          const err = error as BusinessError;
          hilog.error(0x0001, 'TAG', `查询失败: ${err.code}, ${err.message}`);
        }
      })
  }
}
```

## 错误码说明

### loadProduct / loadService 错误码

| 错误码 | 说明 | 解决方法 |
|-------|------|---------|
| 401 | 参数错误 | 检查bundleName/uri参数是否有效，确认context类型正确 |
| 1011 | 拉起/切前台失败 | 检查设备是否支持，确认应用市场服务可用 |
| 1012 | 切后台失败 | 系统内部错误，建议重试 |
| 1013 | 销毁失败 | 系统内部错误，建议重试 |

### loadService 加桌结果码

| 结果码 | 值 | 说明 | 处理建议 |
|-------|---|------|---------|
| SUCCESS | 1000 | 加桌成功 | 记录卡片信息，更新UI状态 |
| FAILURE | 1001 | 加桌失败 | 提示用户失败原因，提供重试选项 |
| EXCEPTION | 1002 | 加桌异常 | 记录异常信息，提示用户联系客服 |

### 快捷方式相关错误码

| 错误码 | 说明 | 涉及接口 | 解决方法 |
|-------|------|---------|---------|
| 401 | 参数错误 | 全部 | 检查参数类型、长度、格式 |
| 1006620001 | 系统内部错误 | 全部 | 稍后重试 |
| 1006620002 | 请求服务错误 | checkPinShortcutPermitted | 检查网络连接 |
| 1006620003 | shortcutId已存在 | check/request | 使用新的shortcutId |
| 1006620004 | 快捷方式数量已达上限(2) | check/request/remove | 删除现有快捷方式 |
| 1006620005 | 快捷方式校验失败 | check/request | 检查参数与shortcuts标签配置是否一致 |
| 1006620006 | 快捷方式未校验或tid已过期 | request/remove | 重新调用checkPinShortcutPermitted |
| 1006620007 | 用户拒绝操作 | request/remove | 用户主动取消，属正常行为，无需处理 |

## 编译和修复问题

### 环境要求
- HarmonyOS SDK：>=4.1.0(11)（loadProduct/loadService）；>=5.0.2(14)（快捷方式添加）；>=6.1.1(24)（快捷方式删除/查询）
- DevEco Studio：>=4.1
- 运行设备：Phone/Tablet/PC/2in1/TV（真机）
- 应用模型：Stage模型

### 命令行构建（脱离 DevEco Studio）

命令行调用 hvigorw 时，必须将 SDK 环境变量指向 **SDK 根目录**（即 `sdk` 文件夹，而非其下的 `default`），否则 sync 阶段报 `00303168 Configuration Error: SDK component missing`。这是因为 SDK 扫描器在 `root/<子目录>/sdk-pkg.json` 处查找组件元数据，`sdk-pkg.json` 实际位于 `sdk/default/sdk-pkg.json`，故扫描根必须为 `sdk`。

```powershell
# 关键环境变量（Windows PowerShell）
$env:DEVECO_SDK_HOME = "<DevEco>\sdk"          # 必须是 sdk 父目录，不可带 \default
$env:HOS_SDK_HOME    = "<DevEco>\sdk"
$env:OHOS_BASE_SDK_HOME = "<DevEco>\sdk"

# ohpm 安装依赖
& "<DevEco>\tools\ohpm\bin\ohpm.bat" install --registry "https://ohpm.openharmony.cn/ohpm/"

# hvigor 同步
& "<DevEco>\tools\node\node.exe" "<DevEco>\tools\hvigor\bin\hvigorw.js" --sync -p product=default --analyze=normal --parallel --incremental --no-daemon

# 编译 HAP（debug）
& "<DevEco>\tools\node\node.exe" "<DevEco>\tools\hvigor\bin\hvigorw.js" --mode module -p module=entry@default assembleHap -p buildMode=debug --no-daemon
```

产物路径：`entry/build/default/outputs/default/entry-default-unsigned.hap`（未配置 signingConfigs 时输出 unsigned 包，属正常现象）。

### 常见编译问题

**问题1：导入模块失败**
```
Cannot find module '@kit.AppGalleryKit'
```
**解决方法**：确保HarmonyOS SDK版本满足对应接口起始版本要求，在DevEco Studio中更新SDK。

**问题2：接口不存在**
```
Property 'checkPinShortcutPermitted' does not exist on type 'productViewManager'
```
**解决方法**：确认API版本>=5.0.2(14)；removePinShortcut/getPinShortcutInfos需>=6.1.1(24)。

**问题3：类型错误**
```
Type 'UIAbilityContext' is not assignable to type 'common.UIAbilityContext'
```
**解决方法**：使用`import type { common } from '@kit.AbilityKit'`，通过`this.getUIContext().getHostContext() as common.UIAbilityContext`获取context。

**问题4：模拟器运行报错**
```
无法获取内容，请点击屏幕重试
```
**解决方法**：应用市场推荐服务不支持模拟器，必须使用真机调试。

**问题5：静态资源方式校验失败（1006620005）**
**解决方法**：检查shortcutId、labelResName、iconResName与module.json5中shortcuts标签配置是否完全一致。

**问题6：module.json5 schema 拒绝 `shortcuts` 标签（00303038）**
```
Error Message: Schema validate failed
params: { propertyName: 'shortcuts' }
message: 'property name must be valid'
```
**原因**：HarmonyOS 6.1.1(24) 的 module.json5 schema 的 `module` 级属性枚举不包含 `shortcuts`（允许值仅 name/type/srcEntry/description/mainElement/deviceTypes/.../abilities/extensionAbilities/metadata 等）。
**解决方法**：移除 module.json5 中的 `shortcuts` 数组（保留 string/media 资源即可），改用自定义资源方式校验，或在真机环境按目标系统版本配置。详见上文"子功能三"的 schema 说明。

**问题7：sync 报 SDK component missing（00303168）**
```
Error Message: SDK component missing.
```
**原因**：命令行构建时 `DEVECO_SDK_HOME` 指向了 `...\sdk\default`，导致 SDK 扫描器找不到 `sdk-pkg.json`（该文件位于 `sdk/default/sdk-pkg.json`，扫描根必须是 `sdk`）。
**解决方法**：将 `DEVECO_SDK_HOME`、`HOS_SDK_HOME`、`OHOS_BASE_SDK_HOME` 均指向 `<DevEco>\sdk`（不含 `\default`）。DevEco Studio 内构建会自动设置正确环境，命令行须手动设置。

**问题8：ArkTS 类型守卫与可选字段赋值（10605096 / 10605999）**
```
arkts-no-is: Type guarding is supported with "instanceof" and "as"
10605999: Type 'string | undefined' is not assignable to type 'string'
```
**原因**：ArkTS 禁止 `typeof x === 'number'` 形式的类型守卫，仅允许 `instanceof` 与 `as`；`CheckShortcutResult` 的 `tid/expired/code/limit` 均为可选字段（`string | undefined` / `number | undefined`），直接赋给 `@State` 强类型字段会报错。
**解决方法**：移除 typeof 类型守卫逻辑；对可选字段使用空值合并赋默认值：
```typescript
this.tid = result.tid ?? '';
this.expired = result.expired ?? 0;
this.code = result.code ?? -1;
this.limit = result.limit ?? 0;
```

## 常见问题与解决方法

### Q1：模拟器提示无法获取内容
**原因**：应用市场推荐服务不支持模拟器。
**解决方法**：使用真机进行调试，确认设备类型为Phone/Tablet/PC/2in1/TV。

### Q2：loadProduct/loadService调用后无响应
**原因**：可能是应用市场未安装或网络问题。
**解决方法**：检查设备是否安装应用市场、网络连接是否正常，查看onError回调中的错误码。

### Q3：快捷方式数量限制
**原因**：单个应用最多可添加2个快捷方式。
**解决方法**：校验结果CheckShortcutResult的limit字段表示允许添加数量；如已达上限需先删除现有快捷方式。

### Q4：tid过期处理
**原因**：checkPinShortcutPermitted返回的tid有过期时间(expired字段，单位ms)。
**解决方法**：调用requestNewPinShortcut前检查tid是否过期，过期则重新校验。加桌成功后原tid也会失效。

### Q5：用户拒绝添加/删除快捷方式（1006620007）
**原因**：用户在确认弹窗中选择拒绝。
**解决方法**：这是用户主动取消，不属于异常情况，提示用户已取消即可，不强制重新操作。

### Q6：TV设备支持情况
**原因**：TV设备支持情况随版本变化。
**解决方法**：6.0.2(22)之前不支持TV；6.0.2(22)之后loadService和requestNewPinShortcut在TV上无响应，checkPinShortcutPermitted返回错误码。建议TV设备不使用快捷方式功能。

### Q7：标准删除与静默删除的区别
**原因**：删除快捷方式支持两种模式。
**解决方法**：标准删除弹出系统确认框，用户确认后删除；静默删除需在AppGallery Connect申请"静默删除桌面快捷方式"权限，无需用户确认直接删除。

### Q8：如何获取要删除的shortcutId
**原因**：删除快捷方式需要shortcutId参数。
**解决方法**：通过checkPinShortcutPermitted创建快捷方式时定义的shortcutId，或通过getPinShortcutInfos查询已添加的快捷方式列表获取。

### Q9：归因数据传递失败
**原因**：skExposure格式不正确或签名验证失败。
**解决方法**：检查归因数据各字段是否符合格式要求（adTechId固定8字符、nonce固定32字符），确认时间戳偏差不超过10分钟，验证签名值是否正确计算。

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "completed",
  "subFeature": "loadProduct | loadService | addShortcut | removeShortcut | getShortcutInfos",
  "result": "SUCCESS | FAILURE | EXCEPTION",
  "message": "操作结果描述",
  "apiUsed": ["productViewManager.loadProduct"],
  "deviceType": "Phone | Tablet | PC/2in1 | TV",
  "apiVersion": "4.1.0(11) | 5.0.2(14) | 6.1.1(24)"
}
```

**快捷方式加桌额外字段**：
```json
{
  "shortcutId": "id_test1",
  "shortcutType": "static | custom",
  "tid": "xxx",
  "expired": 3600000,
  "code": 0,
  "limit": 2
}
```

**元服务卡片加桌额外字段**：
```json
{
  "formInfo": {
    "bundleName": "元服务包名",
    "name": "卡片名称",
    "abilityName": "Ability名称",
    "moduleName": "模块名",
    "defaultDimension": "卡片尺寸"
  }
}
```

## 参考文档

- [添加元服务卡片至桌面开发指南](references/appgallery-productview-loadservice.md)
- [展示应用详情页面开发指南](references/appgallery-productview-loadproduct-guide.md)
- [删除应用内快捷方式开发指南](references/appgallery-productview-removeshortcut.md)
- [productViewManager API参考（loadProduct/loadService/快捷方式类型）](references/store-productviewmanager.md)
- [productViewManager API参考（removePinShortcut）](references/store-productviewmanager-remove.md)
- [productViewManager完整API参考](references/store-productviewmanager.md)
- [ArkTS API错误码](references/store-error-code.md)


## 示例代码

- [添加元服务卡片至桌面示例](assets/loadservice_example.ets)
- [展示应用详情页示例](assets/loadproduct_example.ets)
- [静态资源方式添加快捷方式示例](assets/example_static_shortcut.ets)
- [删除快捷方式示例](assets/remove-shortcut-example.ets)
- [查询快捷方式示例](assets/getshortcut_example.ets)
