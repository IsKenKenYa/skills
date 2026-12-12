---
name: hmos-vision-kit-interactive-liveness
description: 实现人脸活体检测功能，支持动作活体检测模式，通过用户配合完成指定动作（眨眼、张嘴、摇头、点头等）验证真实活体身份，可有效抵御照片、视频、面具等攻击手段，适用于考勤打卡、辅助登录、实名认证等身份验证场景，需要CAMERA权限，仅支持竖屏检测
---

# 人脸活体检测技能

## 功能描述

本技能用于实现HarmonyOS应用中的人脸活体检测功能，通过VisionKit提供的interactiveLiveness模块，实现动作活体检测。支持用户配合完成眨眼、张嘴、摇头、点头等动作组合来验证真实活体身份，有效防止照片、视频、面具、屏幕翻拍等攻击手段。

**核心特性**：
- 支持动作活体检测模式（INTERACTIVE_MODE）
- 支持3或4个动作随机组合检测
- 支持两种路由跳转模式：replace（跳转到成功/失败页面）和back（返回上一页）
- 返回检测结果和活体特征图片
- 支持安全摄像头场景（需开通Device Security服务）
- 通过CFCA权威认证（增强级）

**适用场景**：
- 考勤打卡
- 辅助登录
- 实名认证
- 低风险身份验证场景

## 使用场景

### 触发词
- "人脸活体检测"
- "动作活体检测"
- "活体验证"
- "人脸识别验证"
- "防止人脸攻击"
- "身份验证"
- "VisionKit活体检测"
- "interactiveLiveness"

### 能做
- 实现动作活体检测功能，验证用户真实活体身份
- 配置检测动作数量（3或4个）
- 配置检测成功/失败后的页面跳转
- 获取检测结果和活体特征图片
- 支持隐私模式和安全摄像头场景
- 支持语音播报开关控制

### 绝不做
- 不支持静默活体检测模式（SILENT_MODE暂未支持）
- 不支持1或2个动作检测（暂未支持）
- 不支持横屏、分屏进行检测
- 不支持平板横屏检测
- 不支持大折叠屏展开时检测
- 不支持小折叠屏折叠时检测
- 不处理高风险支付场景（建议配合其他风控策略）

### 补充
- 平板仅支持竖屏检测，大折叠屏仅支持折叠时使用，小折叠屏仅支持展开时使用
- 支持的文本语种：简体中文、繁体中文、英文、维吾尔文、藏文
- 支持的播报语种：简体中文、英文
- 需要申请ohos.permission.CAMERA权限
- 隐私模式需要申请ohos.permission.PRIVACY_WINDOW权限
- 安全摄像头场景需要开通Device Security服务
- API版本要求：5.0.0(12)及以上

## 调用规范和规则

### 输入约束
- **权限要求**：必须申请并获得ohos.permission.CAMERA权限授权
- **系统版本**：HarmonyOS 5.0.0(12)及以上
- **系统能力**：SystemCapability.AI.Component.LivenessDetect
- **动作数量**：支持3（THREE_ACTION）或4（FOUR_ACTION）个动作
- **路由URL**：successfulRouteUrl和failedRouteUrl必须是有效的页面路径
- **挑战值（challenge）**：用于安全摄像头场景，长度范围[16, 128]

### 执行约束
- **检测模式**：仅支持动作活体检测模式（INTERACTIVE_MODE）
- **屏幕方向**：仅支持竖屏检测，不支持横屏或分屏
- **设备限制**：平板竖屏、大折叠屏折叠状态、小折叠屏展开状态
- **检测超时**：用户需在规定时间内完成动作，否则检测超时
- **API调用顺序**：先调用startLivenessDetection启动检测，检测完成后调用getInteractiveLivenessResult获取结果
- **最大重试次数**：建议配置重试机制，最多3次

### 内容约束
- **禁止伪造检测**：不得尝试绕过活体检测机制
- **禁止录制攻击**：不得使用照片、视频、面具等手段攻击
- **禁止高危场景**：不适用于高风险支付、金融交易场景（需额外风控措施）
- **禁止并发检测**：同一时间只能进行一次活体检测
- **禁止修改系统UI**：不得修改活体检测的系统界面

### 降级约束
- **设备不支持**：检测canIUse('SystemCapability.AI.Component.LivenessDetect')返回false，提示用户设备不支持
- **权限被拒绝**：引导用户到设置页面授权CAMERA权限
- **检测失败**：提供重试机制，记录失败原因（超时、动作错误、连续性失败等）
- **系统异常**：捕获错误码，记录日志，提示用户稍后重试
- **服务异常**：底层能力绑定失败时，建议提单反馈华为技术支持

## 调用流程和步骤

### 步骤1：环境准备与权限申请

**前置校验**：
1. 检查设备系统版本是否≥5.0.0(12)
2. 检查设备是否支持活体检测能力：`canIUse('SystemCapability.AI.Component.LivenessDetect')`
3. 在module.json5中声明CAMERA权限

**权限声明**（module.json5）：
```json
{
  "module": {
    "requestPermissions": [
      {
        "name": "ohos.permission.CAMERA",
        "reason": "$string:camera_desc",
        "usedScene": {
          "abilities": [
            "EntryAbility"
          ],
          "when": "inuse"
        }
      },
      {
        "name": "ohos.permission.PRIVACY_WINDOW",
        "reason": "$string:privacy_window_desc",
        "usedScene": {
          "abilities": [
            "EntryAbility"
          ],
          "when": "inuse"
        }
      }
    ]
  }
}
```
> 说明：`reason` 必须为 `$string:xxx` 资源引用并在 `string.json` 中声明；`usedScene.abilities` 填写实际使用权限的 UIAbility 名称（非空数组更规范）；`when` 取值 `inuse`（使用时）或 `always`（始终）。CAMERA 为 `user_grant` 权限，`reason` 与 `usedScene` 必填；PRIVACY_WINDOW 为系统授权权限，仅隐私模式（isPrivacyMode=true）时需要。

**参数准备**：
```typescript
import { common, abilityAccessCtrl, Permissions } from '@kit.AbilityKit';
import { interactiveLiveness } from '@kit.VisionKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { image } from '@kit.ImageKit'; // 显示检测结果图片 mPixelMap 时需要

private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext;
private permissions: Array<Permissions> = ['ohos.permission.CAMERA'];
```
> 提示：`@kit.*` 模块由 HarmonyOS SDK 提供，无需在 `oh-package.json5` 中声明依赖。`context` 必须在 `@Component` 结构体内通过 `this.getUIContext().getHostContext()` 获取（`UIAbilityContext` 类型），不能在页面外或全局直接持有。

### 步骤2：请求CAMERA权限

**示例代码**：
```typescript
private startDetection() {
  abilityAccessCtrl.createAtManager().requestPermissionsFromUser(this.context, this.array).then((res) => {
    for (let i = 0; i < res.permissions.length; i++) {
      if (res.permissions[i] === 'ohos.permission.CAMERA' && res.authResults[i] === 0) {
        this.routerLibrary();
      }
    }
  }).catch((err: BusinessError) => {
    hilog.error(0x0001, 'LivenessDetection', 
      `Failed to request permissions from user. Code is ${err.code}, message is ${err.message}`);
  });
}
```

### 步骤3：配置活体检测参数

**配置说明**：
```typescript
let routerOptions: interactiveLiveness.InteractiveLivenessConfig = {
  isSilentMode: "INTERACTIVE_MODE" as interactiveLiveness.DetectionMode, // 动作活体检测模式
  routeMode: "replace" as interactiveLiveness.RouteRedirectionMode, // 路由跳转模式
  actionsNum: 3 as interactiveLiveness.ActionsNumber, // 动作数量：3或4
  successfulRouteUrl: "pages/SuccessPage", // 成功页面路径（可选）
  failedRouteUrl: "pages/FailPage", // 失败页面路径（可选）
  speechSwitch: true, // 语音播报开关（可选，默认true）
  isPrivacyMode: false, // 隐私模式（可选，默认false）
  challenge: "" // 安全摄像头挑战值（可选，长度16-128）
};
```

**参数说明**：
- `isSilentMode`：检测模式，目前仅支持INTERACTIVE_MODE
- `routeMode`：路由跳转模式，back（返回上一页）或replace（跳转成功/失败页面）
- `actionsNum`：动作数量，3（THREE_ACTION）或4（FOUR_ACTION），默认3
- `successfulRouteUrl`：成功后跳转页面路径（routeMode为replace时生效）
- `failedRouteUrl`：失败后跳转页面路径（routeMode为replace时生效）
- `speechSwitch`：语音播报开关，默认true
- `isPrivacyMode`：隐私模式，需要PRIVACY_WINDOW权限，默认false
- `challenge`：安全摄像头挑战值，长度16-128字符

### 步骤4：启动活体检测

**方式一：使用Promise获取跳转结果**
```typescript
private routerLibrary() {
  // 检查设备是否支持
  if (canIUse('SystemCapability.AI.Component.LivenessDetect')) {
    let routerOptions: interactiveLiveness.InteractiveLivenessConfig = {
      isSilentMode: "INTERACTIVE_MODE" as interactiveLiveness.DetectionMode,
      routeMode: "replace" as interactiveLiveness.RouteRedirectionMode,
      actionsNum: 3 as interactiveLiveness.ActionsNumber
    };
    
    interactiveLiveness.startLivenessDetection(routerOptions).then((isSuccess) => {
      if (isSuccess) {
        hilog.info(0x0001, 'LivenessDetection', 'Succeeded in jumping.');
      } else {
        hilog.info(0x0001, 'LivenessDetection', 'Redirection failed.');
      }
    }).catch((err: BusinessError) => {
      hilog.error(0x0001, 'LivenessDetection', 
        `Failed to jump. Code: ${err.code}, message: ${err.message}`);
    });
  } else {
    hilog.error(0x0001, 'LivenessDetection', 
      'This api is not supported on this device');
  }
}
```

**方式二：使用回调获取检测结果（仅BACK_MODE）**
```typescript
private startLivenessWithCallback() {
  if (canIUse('SystemCapability.AI.Component.LivenessDetect')) {
    let routerOptions: interactiveLiveness.InteractiveLivenessConfig = {
      isSilentMode: "INTERACTIVE_MODE" as interactiveLiveness.DetectionMode,
      routeMode: "back" as interactiveLiveness.RouteRedirectionMode,
      actionsNum: 3 as interactiveLiveness.ActionsNumber
    };
    
    void interactiveLiveness.startLivenessDetection(routerOptions, 
      (err: BusinessError, result: interactiveLiveness.InteractiveLivenessResult | undefined) => {
        if (err.code !== 0 && !result) {
          hilog.error(0x0001, 'LivenessDetection', 
            `Failed to detect. Code: ${err.code}, message: ${err.message}`);
          return;
        }
        hilog.info(0x0001, 'LivenessDetection', 
          `Succeeded in detecting result: ${JSON.stringify(result)}`);
      });
  }
}
```

### 步骤5：获取检测结果

**获取结果示例**：
```typescript
@State resultInfo: interactiveLiveness.InteractiveLivenessResult = {
  livenessType: 0
};

private getDetectionResultInfo() {
  // getInteractiveLivenessResult接口调用完会释放资源
  if (canIUse('SystemCapability.AI.Component.LivenessDetect')) {
    interactiveLiveness.getInteractiveLivenessResult().then(data => {
      this.resultInfo = data;
      hilog.info(0x0001, 'LivenessDetection', 
        `Detection succeeded. Type: ${data.livenessType}`);
      
      // 检查活体类型
      if (data.livenessType === interactiveLiveness.LivenessType.INTERACTIVE_LIVENESS) {
        hilog.info(0x0001, 'LivenessDetection', 'Interactive liveness detection passed');
        // 获取活体特征图片
        if (data.mPixelMap) {
          // 处理图片
        }
      }
    }).catch((err: BusinessError) => {
      hilog.error(0x0001, 'LivenessDetection', 
        `Failed to get result. Code: ${err.code}, message: ${err.message}`);
    });
  } else {
    hilog.error(0x0001, 'LivenessDetection', 
      'This api is not supported on this device');
  }
}
```

**结果参数说明**：
- `livenessType`：活体检测模式（0-动作活体，1-静默活体暂未支持，2-非活体）
- `mPixelMap`：检测成功后返回的最具活体特征的图片
- `securedImageBuffer`：安全摄像头场景返回的安全流
- `certificate`：安全摄像头场景返回的证书链

### 步骤6：错误处理

**错误处理代码**：
```typescript
try {
  await interactiveLiveness.startLivenessDetection(routerOptions);
} catch (error) {
  const err = error as BusinessError;
  switch (err.code) {
    case 201:
      hilog.error(0x0001, 'LivenessDetection', 'Permission denied. Please grant CAMERA permission.');
      break;
    case 401:
      hilog.error(0x0001, 'LivenessDetection', 'Parameter error. Check InteractiveLivenessConfig.');
      break;
    case 1008301002:
      hilog.error(0x0001, 'LivenessDetection', 'Route switching failed. Retry later.');
      break;
    case 1008302000:
      hilog.error(0x0001, 'LivenessDetection', 'Detection algorithm initialization. Wait and retry.');
      break;
    case 1008302001:
      hilog.error(0x0001, 'LivenessDetection', 'Detection timeout. Complete actions in time.');
      break;
    case 1008302002:
      hilog.error(0x0001, 'LivenessDetection', 'Action mutual exclusion error. Follow prompts.');
      break;
    case 1008302003:
      hilog.error(0x0001, 'LivenessDetection', 'Continuity check failure. Complete actions properly.');
      break;
    case 1008302004:
      hilog.error(0x0001, 'LivenessDetection', 'Detection not complete. Do not exit during detection.');
      break;
    case 1013700002:
      hilog.error(0x0001, 'LivenessDetection', 'Service abnormal. Contact Huawei support.');
      break;
    default:
      hilog.error(0x0001, 'LivenessDetection', 
        `Unknown error. Code: ${err.code}, message: ${err.message}`);
  }
}
```

### 步骤7：降级处理

**降级方案代码**：
```typescript
private async performLivenessDetection(): Promise<void> {
  // 检查系统能力
  if (!canIUse('SystemCapability.AI.Component.LivenessDetect')) {
    this.showFallbackDialog('设备不支持', '当前设备不支持活体检测功能');
    return;
  }
  
  // 检查权限
  const hasPermission = await this.checkCameraPermission();
  if (!hasPermission) {
    this.showFallbackDialog('权限不足', '请授权相机权限后再试');
    return;
  }
  
  // 启动检测
  try {
    const routerOptions: interactiveLiveness.InteractiveLivenessConfig = {
      isSilentMode: "INTERACTIVE_MODE" as interactiveLiveness.DetectionMode,
      routeMode: "replace" as interactiveLiveness.RouteRedirectionMode,
      actionsNum: 3 as interactiveLiveness.ActionsNumber
    };
    
    const isSuccess = await interactiveLiveness.startLivenessDetection(routerOptions);
    if (!isSuccess) {
      hilog.warn(0x0001, 'LivenessDetection', 'Redirection failed, retry...');
      await this.retryDetection(routerOptions);
    }
  } catch (error) {
    const err = error as BusinessError;
    if (err.code === 1013700002) {
      // 服务异常，降级到其他验证方式
      this.showFallbackDialog('服务异常', '活体检测服务暂时不可用，请稍后重试');
    } else {
      this.showFallbackDialog('检测失败', `错误：${err.message}`);
    }
  }
}

private async retryDetection(config: interactiveLiveness.InteractiveLivenessConfig): Promise<void> {
  // 最多重试3次
  for (let i = 0; i < 3; i++) {
    try {
      const isSuccess = await interactiveLiveness.startLivenessDetection(config);
      if (isSuccess) return;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(0x0001, 'LivenessDetection', `Retry ${i + 1} failed: ${err.code}`);
    }
    await new Promise<void>(resolve => setTimeout(resolve, 1000));
  }
  this.showFallbackDialog('重试失败', '请稍后再试');
}
```

## 错误码说明

| 错误码 | 错误信息 | 说明 | 解决方法 |
|-------|---------|------|---------|
| 201 | Permission denied. | 权限被拒绝 | 引导用户到设置页面授权CAMERA权限 |
| 401 | Parameter error. | 参数错误 | 检查InteractiveLivenessConfig配置是否符合要求 |
| 1008301002 | Route switching failed. | 路由跳转失败 | 检查输入参数，确认页面路径有效，稍后重试 |
| 1008302000 | Detection algorithm initialization. | 检测算法初始化未完成 | 确保活体检测完成后再获取结果 |
| 1008302001 | Detection timeout. | 检测超时 | 提示用户按提示在规定时间内完成动作 |
| 1008302002 | Action mutual exclusion error. | 动作错误 | 提示用户按提示正确完成动作 |
| 1008302003 | Continuity Check Failure. | 连续性检测失败 | 提示用户按顺序正确完成动作组合 |
| 1008302004 | The test is not complete. | 检测未完成 | 提示用户不要中途退出检测过程 |
| 1013700002 | The service is abnormal. | 服务异常 | 建议提单反馈华为技术支持 |

## 编译和修复问题

### 依赖声明
`@kit.VisionKit`、`@kit.AbilityKit`、`@kit.BasicServicesKit`、`@kit.PerformanceAnalysisKit`、`@kit.ImageKit` 均由 HarmonyOS SDK 内置提供，**无需在 `oh-package.json5` 的 `dependencies` 中声明**，直接 `import` 即可。仅需确保 `build-profile.json5` 中的 `compileSdkVersion` / `compatibleSdkVersion` ≥ 5.0.0(12)（即 API 12 及以上，本技能实测在 API 24 / HarmonyOS 6.x 下编译通过）。

项目级 `oh-package.json5` 默认依赖即可，无需额外添加：
```json
{
  "dependencies": {}
}
```

> 注意：切勿将 `@kit.VisionKit` 等以 `"@kit.VisionKit": "^5.0.0"` 形式写入 `dependencies`，否则 `ohpm install` 会因找不到该包而失败。

### 环境要求
- HarmonyOS SDK：5.0.0(12)及以上
- DevEco Studio：最新版本（实测 6.1.1）
- 目标设备：支持活体检测的HarmonyOS设备

### 实测构建记录
- 实测 API Level：24（HarmonyOS 6.x），向下兼容至 API 12
- 构建：`BUILD SUCCESSFUL in 22s`，产物 `entry/build/default/outputs/default/entry-default-unsigned.hap`
- 关键修复：`Column.minHeight` 不存在 → 改用 `.constraintSize({ minHeight: 200 })`
- 签名告警（非阻塞）：未配置 `signingConfigs` 时输出 unsigned hap，真机运行前需配置签名

### 常见编译问题

**问题1：导入模块失败**
```
Error: Cannot find module '@kit.VisionKit' or its corresponding type declarations.
```
**解决方法**：
- 确认HarmonyOS SDK版本≥5.0.0(12)
- 在build-profile.json5中配置正确的SDK版本
- 清理项目缓存并重新编译：Build > Clean Project
- 切勿将 `@kit.*` 写入 `oh-package.json5` 的 `dependencies`，SDK Kit 由系统提供

**问题2：权限声明无效**
```
Error: Permission ohos.permission.CAMERA is not granted.
```
**解决方法**：
- 在module.json5的requestPermissions中正确声明权限
- reason字段必须提供字符串资源引用，如"$string:camera_desc"
- usedScene.abilities字段必填，建议填写实际 UIAbility 名称（如 "EntryAbility"）
- usedScene.when字段建议填写 "inuse"（user_grant权限必填usedScene）

**问题3：系统能力检查失败**
```
Error: SystemCapability.AI.Component.LivenessDetect is not supported.
```
**解决方法**：
- 使用canIUse检查设备是否支持
- 在不支持设备上提供降级方案或提示用户

**问题4：路由跳转失败**
```
Error: 1008301002 Route switching failed.
```
**解决方法**：
- 检查successfulRouteUrl和failedRouteUrl路径是否正确
- 确认页面路径在路由配置中存在
- 使用replace模式时确保目标页面已注册
- 不填successfulRouteUrl/failedRouteUrl时使用系统默认成功/失败页面（推荐，避免路由配置错误）

**问题5：检测超时**
```
Error: 1008302001 Detection timeout.
```
**解决方法**：
- 提示用户在规定时间内完成动作
- 优化UI提示，确保用户清楚动作要求
- 提供重试机制

**问题6：Column 组件不支持 minHeight 属性**
```
error: Property 'minHeight' does not exist on type 'ColumnAttribute'. Did you mean 'height'?
```
**解决方法**：
- `Column` / `Row` / `Flex` 等容器组件在当前 ArkTS 版本中**没有** `minHeight` / `minWidth` 属性
- 改用 `.constraintSize({ minHeight: 200 })` 设置最小高度，内容超出时可自适应撑高
- 不要直接改用 `.height(200)`，否则会固定高度导致内容被裁剪（如检测成功后展示 200×200 的活体图片 + 文案时被截断）

**问题7：Radio onChange 签名与可选链告警**
**解决方法**：
- `Radio` 的 `onChange` 签名为 `(isChecked: boolean) => void`，务必在回调内用 `if (isChecked) { ... }` 守卫，不要直接忽略参数
- 避免在结构体字段初始化中使用可选链 `this.getUIContext()?.getHostContext()`，改为 `this.getUIContext().getHostContext()` 后再做 `as` 断言

**问题8：未配置签名导致构建告警（非阻塞）**
```
WARN: Will skip sign 'hos_hap'. No signingConfigs profile is configured.
```
**解决方法**：
- 仅为告警，不影响编译成功，会输出 `entry-default-unsigned.hap`
- 如需在真机安装运行，通过 DevEco Studio 生成调试签名，写入 `build-profile.json5` 的 `signingConfigs`

## 常见问题与解决方法

### Q1：活体检测界面无法弹出
**原因**：
1. CAMERA权限未授权
2. 设备不支持活体检测能力
3. 系统版本低于5.0.0(12)

**解决方法**：
- 使用canIUse检查系统能力
- 动态请求CAMERA权限
- 检查系统版本并提示用户升级

### Q2：检测过程中出现黑屏或闪退
**原因**：
1. 相机权限被系统回收
2. 系统内存不足
3. 底层服务异常

**解决方法**：
- 捕获异常并记录日志
- 提供友好的错误提示
- 建议用户重启应用或设备

### Q3：无法获取检测结果
**原因**：
1. 检测未完成就调用getInteractiveLivenessResult
2. 检测失败后结果已被清空
3. 使用了错误的路由模式

**解决方法**：
- 在onPageShow回调中获取结果
- 检测完成后再调用getInteractiveLivenessResult
- 使用back模式时使用callback方式获取结果

### Q4：检测超时频繁发生
**原因**：
1. 用户操作不熟练
2. 光线环境不佳
3. 动作数量设置过多

**解决方法**：
- 优化UI引导，提供清晰的动作提示
- 建议在光线充足的环境下进行检测
- 减少动作数量（从4个改为3个）

### Q5：隐私模式下无法使用
**原因**：
1. 未申请ohos.permission.PRIVACY_WINDOW权限
2. 设备不支持隐私窗口

**解决方法**：
- 在module.json5中声明PRIVACY_WINDOW权限
- 检查设备是否支持隐私窗口能力
- 在不支持设备上关闭隐私模式

### Q6：安全摄像头场景配置失败
**原因**：
1. 未开通Device Security服务
2. challenge参数长度不符合要求
3. 设备不支持安全摄像头

**解决方法**：
- 开通Device Security服务
- challenge参数长度设置在[16, 128]范围内
- 查阅安全摄像头支持设备列表

## 输出结果报告

执行完成后输出以下信息：

```json
{
  "status": "success",
  "livenessType": "INTERACTIVE_LIVENESS",
  "hasImage": true,
  "timestamp": "2026-07-02T10:30:00Z",
  "apiUsed": [
    "interactiveLiveness.startLivenessDetection",
    "interactiveLiveness.getInteractiveLivenessResult"
  ],
  "permissions": ["ohos.permission.CAMERA"],
  "detectionMode": "INTERACTIVE_MODE",
  "actionsNumber": 3
}
```

## 参考文档

- [API开发指南](references/vision-interactiveliveness.md)
- [API参考说明](references/vision-interactive-liveness.md)
- [ArkTS API错误码](references/vision-error-code.md)
- [声明权限](references/declare-permissions.md)

## 完整示例代码

- [ArkTS示例](assets/LivenessDetectionExample.ets)
- [权限配置示例](assets/module.json5)
