---
name: hmos-service-support-kit-device-detection
description: 检测设备核心硬件（屏幕/电池/主板）一致性校验，获取正品检测结果，需联网及ohos.permission.DETECT_DEVICE受限权限，仅对持有回收资质及DSA协议的二手设备回收企业开放，适用于以旧换新估价与回收决策场景
---

# 设备硬件一致性检测技能

## 功能描述

本技能提供HarmonyOS设备核心部件（屏幕、电池、主板）的正品一致性检测能力。通过调用`deviceDetection.getDeviceComponentVerificationDetails()`接口，异步获取设备各硬件的校验结果（通过/不通过/无数据/无法确定），检测结果可直接作为旧机估价与回收决策的关键依据。

**核心特性**：
- 支持三类核心硬件检测：主板（MOTHERBOARD）、电池（BATTERY）、屏幕（SCREEN）
- 异步Promise回调，返回结构化校验结果
- 起始版本：26.0.0
- 仅支持Stage模型
- 系统能力：SystemCapability.HiViewDFX.DeviceDetection

## 使用场景

### 触发词
- "检测设备硬件一致性"
- "设备硬件检测"
- "以旧换新检测"
- "旧机硬件校验"
- "设备正品检测"
- "deviceDetection"
- "getDeviceComponentVerificationDetails"

### 能做
- 获取设备主板、电池、屏幕的硬件一致性校验结果
- 返回每类硬件的校验状态（PASS/FAIL/NO_DATA/UNSURE）
- 支持Promise异步调用方式
- 适用于二手设备回收场景的自动化硬件检测

### 绝不做
- 不支持非Stage模型应用调用
- 不对非合作企业开放（需持有二手电子设备回收资质及DSA协议）
- 不在离线状态下保证结果准确性（检测过程需保持联网）
- 不处理非核心硬件（如摄像头、传感器等）的检测
- 不生成估价报告（仅提供硬件一致性原始校验数据）

### 补充
- 调用前需确保用户已在"我的华为 -> 服务 -> 快捷服务 -> 智能检测"中同意隐私声明
- 权限`ohos.permission.DETECT_DEVICE`为受限开放权限，需通过AGC申请权限证书
- 应用上架时需为每个受限权限项填写权限说明并上传使用场景视频

## 调用规范和规则

### 输入约束
- 无入参，接口不接受任何参数
- 调用前需确保设备处于联网状态
- 调用前需确保应用已获取`ohos.permission.DETECT_DEVICE`权限

### 执行约束
- 最大调用频次：受限于系统服务，建议间隔>1秒
- 网络超时：依赖系统默认网络超时机制
- 仅可在Stage模型下使用

### 内容约束
- 禁止伪造或篡改校验结果
- 禁止将检测数据用于非回收业务场景
- 禁止绕过权限申请直接调用

### 降级约束
- 网络失败（1029600301）：提示用户检查网络后重试
- 隐私声明未同意（1029600302）：引导用户前往"我的华为 -> 服务 -> 快捷服务 -> 智能检测"同意隐私声明
- 内存不足（1029600001）：提示关闭其他应用后重试
- 服务异常（1029600101）：提示重启设备或升级系统后重试
- 权限不足（201）：引导用户检查权限配置并重新申请

## 调用流程和步骤

### 步骤1：准备阶段

**前置校验**：
1. 确认应用已申请并获取`ohos.permission.DETECT_DEVICE`受限权限证书
2. 确认设备处于联网状态
3. 确认应用运行在Stage模型下
4. 确认HarmonyOS版本 >= 26.0.0

**权限声明**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.DETECT_DEVICE",
        "reason": "$string:reason_detect_device",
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
import { BusinessError } from "@kit.BasicServicesKit";
import { deviceDetection } from "@kit.ServiceSupportKit";
```

### 步骤2：调用API获取校验结果

```typescript
// 创建初始化结果对象
let result: deviceDetection.DeviceComponentVerificationResult = {
  componentDetails: []
};

try {
  // 异步获取设备硬件一致性校验结果
  result = await deviceDetection.getDeviceComponentVerificationDetails();
  console.info('Device detection succeeded, component count: ' + result.componentDetails.length);
} catch (error) {
  const err: BusinessError = error as BusinessError;
  console.error('getDeviceComponentVerificationDetails failed, code: ' + err.code + ', message: ' + err.message);
}
```

### 步骤3：解析校验结果

```typescript
// 遍历各硬件校验详情
for (const detail of result.componentDetails) {
  const componentName = detail.componentType; // MOTHERBOARD | BATTERY | SCREEN
  const resultCode = detail.resultType;      // 0=PASS, 1=FAIL, 2=NO_DATA, 3=UNSURE

  switch (detail.resultType) {
    case deviceDetection.ResultType.PASS:
      console.info(`${componentName}: 校验通过`);
      break;
    case deviceDetection.ResultType.FAIL:
      console.info(`${componentName}: 校验不通过`);
      break;
    case deviceDetection.ResultType.NO_DATA:
      console.info(`${componentName}: 校验系统无当前硬件数据`);
      break;
    case deviceDetection.ResultType.UNSURE:
      console.info(`${componentName}: 校验结果无法确定`);
      break;
    default:
      console.info(`${componentName}: 未知结果 (${resultCode})`);
  }
}
```

### 步骤4：错误处理与降级

```typescript
try {
  result = await deviceDetection.getDeviceComponentVerificationDetails();
} catch (error) {
  const err: BusinessError = error as BusinessError;
  switch (err.code) {
    case 201:
      // 权限不足：引导用户检查权限配置
      console.error('权限校验失败，请确认已申请ohos.permission.DETECT_DEVICE权限');
      break;
    case 1029600001:
      // 内存不足：提示关闭其他应用后重试
      console.error('设备运行内存不足，请关闭其他应用后重试');
      break;
    case 1029600101:
      // 服务异常：提示重启或升级
      console.error('设备一致性校验服务异常，请重启设备或升级系统后重试');
      break;
    case 1029600301:
      // 网络异常：提示检查网络
      console.error('网络异常，请确保设备网络连接正常后重试');
      break;
    case 1029600302:
      // 隐私声明未同意：引导用户同意
      console.error('智能检测隐私声明未同意，请前往"我的华为 -> 服务 -> 快捷服务 -> 智能检测"同意隐私声明');
      break;
    default:
      console.error('未知错误，code: ' + err.code + ', message: ' + err.message);
  }
}
```

## 错误码说明

| 错误码 | 说明 | 处理步骤 |
|-------|------|---------|
| 201 | 权限校验失败，应用无权限使用该API | 检查是否已申请ohos.permission.DETECT_DEVICE受限权限证书，并在module.json5中声明权限 |
| 1029600001 | 设备运行内存不足 | 关闭其他应用后重试 |
| 1029600101 | 设备一致性校验服务异常 | 1. 重启设备后重新尝试；2. 升级系统或智能检测版本后重新尝试 |
| 1029600301 | 网络异常 | 确保设备网络连接正常，可尝试切换网络后重试 |
| 1029600302 | 智能检测隐私声明未同意 | 用户打开"我的华为 -> 服务 -> 快捷服务 -> 智能检测"，查看并同意隐私声明 |

> 通用错误码详见 [通用错误码](references/errorcode-universal.md)，Service Support Kit专有错误码详见 [ArkTS API错误码](references/errorcode-service-support-kit.md)

## 编译和修复问题

### 依赖声明
本技能依赖以下系统Kit，无需额外安装第三方依赖：
- `@kit.ServiceSupportKit` - 提供deviceDetection模块（API 26+）
- `@kit.BasicServicesKit` - 提供BusinessError类型（低版本 SDK 亦可解析）

> 当本地 SDK 低于 API 26 时，`@kit.ServiceSupportKit` 无法解析，需在工程内提供本地 `deviceDetection` 命名空间模块作为编译降级，详见「低版本 SDK 降级编译方案」。`@kit.BasicServicesKit` 不受影响。

在module.json5中声明权限：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.DETECT_DEVICE",
        "reason": "$string:reason_detect_device",
        "usedScene": {
          "abilities": ["EntryAbility"],
          "when": "inuse"
        }
      }
    ]
  }
}
```

### 环境要求
- HarmonyOS API版本：>= 26.0.0（`SystemCapability.HiViewDFX.DeviceDetection` 自 API 26 起提供）
- 应用模型：Stage模型
- 设备要求：需保持联网状态，且需在**真机**上调测（模拟器不支持硬件检测，返回 804）
- 权限要求：ohos.permission.DETECT_DEVICE（受限开放，需AGC申请权限证书）
- 编译降级：当本地安装的 SDK 低于 API 26 时，可使用「低版本 SDK 降级编译方案」使工程通过编译（见下文）

### 常见编译问题

> 以下问题与解决方法均在 HarmonyOS 6.1.1（API 24）SDK 实测复现并验证通过。

**问题1：找不到模块 @kit.ServiceSupportKit / Kit 无配置文件**
```
WARN: "@kit.ServiceSupportKit" is imported by "...", but could not be resolved – treating it as an external dependency.
ERROR: 10505001 Cannot find module '@kit.ServiceSupportKit' or its corresponding type declarations.
ERROR: 10311003 Kit '@kit.ServiceSupportKit' has no corresponding config file in ArkTS SDK.
```
**原因**：`@kit.ServiceSupportKit` 与 `deviceDetection` 自 API 26 起提供，低版本 SDK 的 kits 目录下无 `@kit.ServiceSupportKit.d.ts`，且 `@kit.*` 的解析由 SDK kit 配置驱动，**项目级 `declare module '@kit.ServiceSupportKit'` 声明不会被 kit 解析采纳**。

**解决方法**：
- 首选：升级 SDK 至 API 26+，直接使用官方 Kit。
- 降级：按下方「低版本 SDK 降级编译方案」在工程内提供本地 `deviceDetection` 命名空间模块，并将 `import { deviceDetection } from '@kit.ServiceSupportKit'` 改为相对路径导入本地模块；在 API 26+ 真机上再切回官方 Kit。

**问题2：权限未在 SDK 中预定义（配置错误 00303221）**
```
ERROR: 00303221 Configuration Error
The ohos.permission.DETECT_DEVICE permission under requestPermissions must be a value that is
predefined within the SDK or a custom one that you have included under definePermissions.
```
**原因**：`ohos.permission.DETECT_DEVICE` 自 API 26 起定义，低版本 SDK 权限表中不存在该权限名，构建器会拒绝 `requestPermissions` 中的未知权限。

**解决方法**：在同一个 `module.json5` 的 `definePermissions` 中声明该权限（编译期注册），即可通过配置校验：
```json5
"requestPermissions": [
  {
    "name": "ohos.permission.DETECT_DEVICE",
    "reason": "$string:reason_detect_device",
    "usedScene": { "abilities": ["EntryAbility"], "when": "inuse" }
  }
],
"definePermissions": [
  {
    "name": "ohos.permission.DETECT_DEVICE",
    "grantMode": "user_grant",
    "availableLevel": "system_basic",
    "description": "$string:reason_detect_device",
    "provisionEnable": true,
    "distributedSceneEnable": false
  }
]
```
> 说明：`definePermissions` 仅用于在低版本 SDK 通过编译期权限校验；**运行期授权仍需在 API 26+ 真机通过 AGC 申请受限权限证书**，参考 [申请受限权限](references/declare-permissions-in-acl.md)。

**问题3：ArkTS 严格模式禁止内联对象类型与无类型对象字面量**
```
ERROR: 10605040 arkts-no-obj-literals-as-types: Object literals cannot be used as type declarations
ERROR: 10605038 arkts-no-untyped-obj-literals: Object literal must correspond to some explicitly declared class or interface
```
**原因**：ArkTS 严格模式不允许把内联对象类型 `{ code: number; message: string }` 用作类型标注，也不允许无明确目标类型的对象字面量。

**解决方法**：
- 为所有对象字面量先声明 `interface`（如 `interface ErrorInfo { code: number; message: string }`），再以其作为函数返回值类型与字面量目标类型；
- `Array.map` 回调返回对象字面量时，优先改写为 `for` 循环并以已声明 `interface` 的局部变量承接，确保字面量有明确目标类型。

**问题4：`LengthMetrics.Value()` 在当前 SDK 仅作为类型存在**
```
ERROR: 10505001 'LengthMetrics' only refers to a type, but is being used as a value here.
```
**解决方法**：当前 SDK 的 `LengthMetrics` 仅为类型，无 `Value()` 构造器。间距/内边距直接使用数值（按 vp 解释）即可，例如 `.margin({ top: 8 })`、`.padding({ left: 16, right: 16 })`。

**问题5：权限声明后应用安装失败**
```
Error: Install failed due to restricted permission without certificate
```
**解决方法**：ohos.permission.DETECT_DEVICE 为受限开放权限，需先通过 AGC 申请权限证书并配置到签名 Profile。参考 [申请受限权限](references/declare-permissions-in-acl.md)。

**问题6：模拟器调用返回 804 错误**
```
Error code: 804 - The capability is not supported on the emulator
```
**解决方法**：该接口涉及硬件检测，需在真实设备上调测，模拟器不支持。

### 低版本 SDK 降级编译方案

当本地 SDK 低于 API 26 时，按以下步骤即可让工程通过编译（已在本技能示例工程验证）：

1. **本地 deviceDetection 命名空间模块**：在 `entry/src/main/ets/utils/DeviceDetection.ets` 内用 `export namespace deviceDetection` 复刻官方命名空间形态——`ComponentType` / `ResultType` 枚举、`ComponentVerificationDetail` / `DeviceComponentVerificationResult` 接口、`getDeviceComponentVerificationDetails()` 函数。函数体返回示例数据用于 UI 联调，并标注「API 26+ 真机切回官方 Kit」。
2. **页面导入切换**：将 `import { deviceDetection } from '@kit.ServiceSupportKit'` 临时改为 `import { deviceDetection } from '../utils/DeviceDetection'`，业务代码（`deviceDetection.ComponentType`、`deviceDetection.ResultType`、`deviceDetection.getDeviceComponentVerificationDetails()` 等）无需改动。
3. **权限降级注册**：按「问题2」在 `module.json5` 的 `definePermissions` 中声明 `ohos.permission.DETECT_DEVICE`。
4. **`BusinessError` 不受影响**：`@kit.BasicServicesKit` 在低版本 SDK 中已存在，`BusinessError` 可正常导入。
5. **切回官方 Kit**：升级到 API 26+ SDK 后，删除本地 `DeviceDetection.ets` 与 `definePermissions`，恢复 `@kit.ServiceSupportKit` 导入即可。

> 该降级方案仅解决编译问题，运行期检测能力必须依赖 API 26+ 真机与官方 `@kit.ServiceSupportKit` 实现。

## 常见问题与解决方法

### Q1：调用接口直接返回201权限错误
**原因**：应用未申请ohos.permission.DETECT_DEVICE受限权限证书，或未在module.json5中正确声明权限。
**解决方法**：
- 通过AGC申请受限权限证书（参考 [申请受限权限](references/declare-permissions-in-acl.md)）
- 在module.json5的requestPermissions中声明ohos.permission.DETECT_DEVICE
- 确保权限证书的Profile已正确配置到应用签名中

### Q2：调用返回1029600302隐私声明未同意
**原因**：用户尚未在系统中同意智能检测隐私声明。
**解决方法**：
- 引导用户打开"我的华为 -> 服务 -> 快捷服务 -> 智能检测"
- 查看并同意隐私声明后重新调用

### Q3：调用返回1029600301网络异常
**原因**：设备未联网或网络不稳定。
**解决方法**：
- 检查设备网络连接状态
- 尝试切换Wi-Fi/移动数据网络后重试
- 确保检测过程中网络保持稳定

### Q4：检测结果中某硬件返回NO_DATA(2)
**原因**：校验系统无当前硬件的对比数据。
**解决方法**：
- 该结果表示系统数据库中缺少该硬件的基准数据，非检测失败
- 可引导用户稍后重试或联系技术支持

### Q5：检测结果中某硬件返回UNSURE(3)
**原因**：校验结果无法确定，可能因硬件版本较新或数据不完整。
**解决方法**：
- 建议结合其他检测手段辅助判断
- 可引导用户升级系统后重新检测

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success | failed",
  "componentCount": 3,
  "components": [
    {
      "componentType": "MOTHERBOARD",
      "resultType": 0,
      "resultDescription": "校验通过"
    },
    {
      "componentType": "BATTERY",
      "resultType": 0,
      "resultDescription": "校验通过"
    },
    {
      "componentType": "SCREEN",
      "resultType": 1,
      "resultDescription": "校验不通过"
    }
  ],
  "apiUsed": [
    "deviceDetection.getDeviceComponentVerificationDetails()"
  ],
  "errorCode": null,
  "errorMessage": null
}
```

## 参考文档

- [API开发指南 - 检测设备硬件一致性](references/service-support-devicedetection.md)
- [API参考说明 - deviceDetection (设备硬件一致性检测)](references/servicesupport-api-devicedetection.md)
- [ArkTS API错误码](references/errorcode-service-support-kit.md)
- [通用错误码](references/errorcode-universal.md)
- [申请受限权限](references/declare-permissions-in-acl.md)

## 完整示例代码

- [ArkTS完整示例代码](assets/example_device_detection.ets) — 接口调用流程参考片段（按官方 Kit 编写，需 API 26+ SDK）
